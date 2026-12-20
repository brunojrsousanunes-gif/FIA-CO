import { test, expect } from '@playwright/test';
import { randomBytes, randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';

const supabaseUrl = process.env.SUPABASE_URL;
const publishableKey = process.env.SUPABASE_PUBLISHABLE_KEY;
const mailpitUrl = 'http://127.0.0.1:54324';

const accessDiagnosticPaths = new Set([
  '/rest/v1/rpc/request_pilot_access',
  '/rest/v1/operations',
  '/rest/v1/organization_members',
  '/rest/v1/pilot_access_requests',
  '/rest/v1/organizations'
]);

function captureAccessDiagnostics(page) {
  const pending = [];
  page.on('response', response => {
    let pathname;
    try {
      pathname = new URL(response.url()).pathname;
    } catch {
      return;
    }
    if (!accessDiagnosticPaths.has(pathname)) return;
    pending.push((async () => {
      const raw = await response.text().catch(() => '');
      let body = null;
      try { body = raw ? JSON.parse(raw) : null; } catch { body = null; }
      const result = { path: pathname, status: response.status(), ok: response.ok() };
      if (pathname.endsWith('/rpc/request_pilot_access')) {
        const row = Array.isArray(body) ? body[0] : body;
        result.rpcResult = row && typeof row === 'object'
          ? { id: row.id || null, status: row.status || null }
          : { responseType: body === null ? 'empty-or-non-json' : typeof body };
      } else if (!response.ok()) {
        result.error = {
          code: body?.code || body?.error_code || null,
          message: body?.message || body?.error_description || raw.slice(0, 300) || null
        };
      } else if (Array.isArray(body)) {
        result.rowCount = body.length;
      }
      return result;
    })());
  });
  return async () => Promise.all(pending);
}

async function inspectPilotAccessRequests(accessToken) {
  const url = new URL(supabaseUrl + '/rest/v1/pilot_access_requests');
  url.searchParams.set('select', 'id,status,created_at,updated_at,organization_id');
  url.searchParams.set('order', 'created_at.desc');
  url.searchParams.set('limit', '5');
  const response = await fetch(url, {
    headers: {
      apikey: publishableKey,
      Authorization: 'Bearer ' + accessToken,
      Accept: 'application/json'
    }
  });
  const raw = await response.text();
  let body = null;
  try { body = raw ? JSON.parse(raw) : null; } catch { body = null; }
  if (!response.ok) {
    return {
      status: response.status,
      ok: false,
      error: {
        code: body?.code || body?.error_code || null,
        message: body?.message || body?.error_description || raw.slice(0, 300) || null
      }
    };
  }
  return {
    status: response.status,
    ok: true,
    rows: Array.isArray(body) ? body.map(row => ({ id: row.id, status: row.status })) : null,
    responseType: Array.isArray(body) ? 'array' : typeof body
  };
}

function inspectPilotAccessRequestsInDatabase(email) {
  const sql = `
    select coalesce(
      json_agg(json_build_object('id', r.id, 'status', r.status) order by r.created_at desc),
      '[]'::json
    )::text
    from public.pilot_access_requests r
    join auth.users u on u.id = r.user_id
    where lower(u.email) = lower(:'target_email');
  `;
  try {
    const raw = execFileSync('psql', [
      '-h', '127.0.0.1', '-p', '54322', '-U', 'postgres', '-d', 'postgres',
      '-v', 'ON_ERROR_STOP=1', '-v', 'target_email=' + email,
      '-qAt', '-c', sql
    ], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'pipe'],
      env: { ...process.env, PGPASSWORD: 'postgres' }
    }).trim();
    const rows = JSON.parse(raw || '[]');
    return { ok: true, rows: rows.map(row => ({ id: row.id, status: row.status })) };
  } catch (error) {
    return {
      ok: false,
      error: String(error.stderr || error.message || 'LOCAL_DATABASE_QUERY_FAILED').slice(0, 300)
    };
  }
}

function localTargetGuard() {
  if (supabaseUrl !== 'http://127.0.0.1:54321') throw new Error('E2E_REMOTE_SUPABASE_FORBIDDEN');
  if (!process.env.SUPABASE_DB_URL?.includes('127.0.0.1:54322')) {
    throw new Error('E2E_REMOTE_DATABASE_FORBIDDEN');
  }
}

async function waitForConfirmationEmail(email) {
  const deadline = Date.now() + 30_000;
  while (Date.now() < deadline) {
    const listResponse = await fetch(mailpitUrl + '/api/v1/messages?limit=50');
    if (!listResponse.ok) throw new Error('MAILPIT_LIST_FAILED_' + listResponse.status);
    const list = await listResponse.json();
    for (const message of list.messages || []) {
      const recipients = (Array.isArray(message.To) ? message.To : []).map(item =>
        String(typeof item === 'string' ? item : item.Address || '').toLowerCase()
      );
      if (!recipients.includes(email.toLowerCase())) continue;
      const messageId = message.ID || message.id;
      if (!messageId) continue;
      const detailResponse = await fetch(mailpitUrl + '/api/v1/message/' + encodeURIComponent(messageId));
      if (!detailResponse.ok) continue;
      const detail = await detailResponse.json();
      const content = String(detail.HTML || '') + '\n' + String(detail.Text || '');
      const decodedContent = content.replaceAll('&amp;', '&');
      const match = decodedContent.match(/https?:\/\/[^\s"'<>]+\/auth\/v1\/verify\?[^\s"'<>]+/i);
      if (match) return match[0];
    }
    await new Promise(resolve => setTimeout(resolve, 300));
  }
  throw new Error('MAILPIT_CONFIRMATION_EMAIL_NOT_FOUND_' + email);
}

async function createAuthenticatedSession(browser, { email, demoCode, displayName }) {
  const context = await browser.newContext();
  const page = await context.newPage();
  const readAccessDiagnostics = captureAccessDiagnostics(page);
  const password = randomBytes(32).toString('base64url') + 'Aa1!';
  await page.goto('/operation-center-private.html');
  await page.locator('details:has([data-register-form]) > summary').click();
  await page.locator('[data-register-name]').fill(displayName);
  await page.locator('[data-register-email]').fill(email);
  await page.locator('[data-register-password]').fill(password);
  await page.locator('[data-register-company]').selectOption(demoCode);
  await page.locator('[data-register-form] button[type="submit"]').click();
  await expect(page.locator('[data-private-message]')).toContainText('Revisa tu correo para confirmarla');

  const confirmationUrl = await waitForConfirmationEmail(email);
  await page.goto(confirmationUrl);
  await expect(page).toHaveURL(/operation-center-private\.html/);

  await page.locator('[data-email]').fill(email);
  await page.locator('[data-password]').fill(password);
  const accessTokenResponse = page.waitForResponse(response =>
    response.url().includes('/auth/v1/token?grant_type=password') && response.ok(),
    { timeout: 10_000 }
  );
  await page.locator('[data-login-form] button[type="submit"]').click();
  await expect(page.locator('[data-private-app]')).toBeVisible();
  const authPayload = await (await accessTokenResponse).json();
  if (!authPayload.access_token) throw new Error('AUTH_ACCESS_TOKEN_NOT_CAPTURED');
  const accessToken = authPayload.access_token;
  const accessState = page.locator('[data-access-state]');
  const pendingState = accessState.getByText('Solicitud pendiente de revisión');
  if (!(await pendingState.isVisible().catch(() => false))) {
    const requestForm = page.locator('[data-access-request-form]');
    await expect(requestForm).toBeVisible();
    await page.locator('[data-access-name]').fill(displayName);
    await page.locator('[data-access-company]').selectOption(demoCode);
    const requestResponsePromise = page.waitForResponse(response =>
      response.url().includes('/rest/v1/rpc/request_pilot_access'),
      { timeout: 10_000 }
    );
    await requestForm.locator('button[type="submit"]').click();
    const requestResponse = await requestResponsePromise;
    if (!requestResponse.ok()) {
      const diagnostics = await readAccessDiagnostics();
      const database = await inspectPilotAccessRequests(accessToken);
      const persisted = inspectPilotAccessRequestsInDatabase(email);
      throw new Error('PILOT_ACCESS_RPC_HTTP_FAILURE ' + JSON.stringify({
        requestStatus: requestResponse.status(), database, persisted, network: diagnostics
      }));
    }
  }

  let uiError = null;
  try {
    await expect(accessState).toContainText('Solicitud pendiente de revisión', { timeout: 5_000 });
  } catch (error) {
    uiError = error.message.split('\n').slice(0, 8).join('\n');
  }
  const database = await inspectPilotAccessRequests(accessToken);
  const persisted = inspectPilotAccessRequestsInDatabase(email);
  const network = await readAccessDiagnostics();
  if (
    uiError ||
    !database.ok ||
    !database.rows?.some(row => row.status === 'pending') ||
    !persisted.ok ||
    !persisted.rows?.some(row => row.status === 'pending')
  ) {
    throw new Error('PILOT_ACCESS_DIAGNOSTIC ' + JSON.stringify({
      uiState: (await accessState.textContent().catch(() => '')).trim(),
      uiError,
      database,
      persisted,
      network
    }));
  }
  return { context, page, email, password, accessToken };
}

async function apiGet(accessToken, resource, filters = {}) {
  const url = new URL(supabaseUrl + '/rest/v1/' + resource);
  for (const [key, value] of Object.entries(filters)) url.searchParams.set(key, value);
  const response = await fetch(url, {
    headers: {
      apikey: publishableKey,
      Authorization: 'Bearer ' + accessToken,
      Accept: 'application/json'
    }
  });
  if (!response.ok) throw new Error('SUPABASE_REST_' + resource + '_FAILED_' + response.status);
  return response.json();
}

async function approvePilotRequests(buyerEmail, sellerEmail) {
  execFileSync('psql', [
    '-h', '127.0.0.1', '-p', '54322', '-U', 'postgres', '-d', 'postgres',
    '-v', 'ON_ERROR_STOP=1',
    '-v', 'buyer_email=' + buyerEmail,
    '-v', 'seller_email=' + sellerEmail,
    '-f', 'tests/e2e/approve-pilot-users.sql'
  ], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, PGPASSWORD: 'postgres' } });
}

async function createDraft(session, { ownerCode, counterpartyName, role, item }) {
  const { page } = session;
  await page.locator('[data-refresh]').click();
  await expect(page.locator('[data-create-operation]')).toBeVisible();

  const ownerSelect = page.locator('[data-draft-owner]');
  const ownerOptions = await ownerSelect.locator('option').evaluateAll(options =>
    options.map(option => ({ value: option.value, label: option.textContent || '' }))
  );
  const owner = ownerOptions.find(option => option.label.toLowerCase().includes(ownerCode.toLowerCase()));
  if (!owner) throw new Error('INITIATOR_ORGANIZATION_NOT_FOUND_' + ownerCode);
  await ownerSelect.selectOption(owner.value);

  const counterpartySelect = page.locator('[data-draft-counterparty]');
  await expect(counterpartySelect.locator('option')).not.toHaveCount(0);
  const counterpartyOptions = await counterpartySelect.locator('option').evaluateAll(options =>
    options.map(option => ({ value: option.value, label: option.textContent || '' }))
  );
  const counterparty = counterpartyOptions.find(option => option.label.toLowerCase().includes(counterpartyName.toLowerCase()));
  if (!counterparty) throw new Error('COUNTERPARTY_ORGANIZATION_NOT_FOUND_' + counterpartyName);
  await counterpartySelect.selectOption(counterparty.value);

  await page.locator('[data-draft-role]').selectOption(role);
  await page.locator('[data-draft-item]').fill(item);
  await page.locator('[data-draft-quantity]').fill('2');
  await page.locator('[data-draft-unit]').fill('unidades');
  await page.locator('[data-draft-location]').fill('Almacén E2E local');
  await page.locator('[data-draft-confirm]').check();
  await page.locator('[data-draft-submit]').click();
  await expect(page.locator('[data-private-message]')).toContainText('Expediente BORRADOR creado');

  const operations = await apiGet(session.accessToken, 'operations', {
    select: 'id,reference,status,item_description,owner_organization_id,counterparty_organization_id,initiator_role,counterparty_role',
    item_description: 'eq.' + item
  });
  expect(operations).toHaveLength(1);
  expect(operations[0].status).toBe('draft');
  return { ...operations[0], ownerOrganizationId: owner.value, counterpartyOrganizationId: counterparty.value };
}

test('buyer and seller use independent Auth sessions; unsent drafts remain private to the initiator', async ({ browser }) => {
  localTargetGuard();
  const runId = randomUUID().slice(0, 8);
  const buyer = await createAuthenticatedSession(browser, {
    email: 'fia-buyer-' + runId + '@example.com',
    demoCode: 'SYN-NARINO',
    displayName: 'Comprador E2E'
  });
  const seller = await createAuthenticatedSession(browser, {
    email: 'fia-seller-' + runId + '@example.com',
    demoCode: 'SYN-RECALVO',
    displayName: 'Vendedor E2E'
  });

  try {
    await approvePilotRequests(buyer.email, seller.email);
    await buyer.page.locator('[data-refresh]').click();
    await seller.page.locator('[data-refresh]').click();
    await expect(buyer.page.locator('[data-create-operation]')).toBeVisible();
    await expect(seller.page.locator('[data-create-operation]')).toBeVisible();

    const buyerItem = 'Maquinaria E2E ' + runId;
    const buyerDraft = await createDraft(buyer, {
      ownerCode: 'Nariño', counterpartyName: 'Recalvo', role: 'buyer', item: buyerItem
    });

    expect(buyerDraft.initiator_role).toBe('buyer');
    const buyerParticipants = await apiGet(buyer.accessToken, 'operation_participants', {
      select: 'organization_id,participant_role,status',
      operation_id: 'eq.' + buyerDraft.id
    });
    expect(buyerParticipants).toHaveLength(1);
    expect(buyerParticipants[0].organization_id).toBe(buyerDraft.ownerOrganizationId);

    const buyerAudit = await apiGet(buyer.accessToken, 'operation_audit_timeline', {
      select: 'id,event_type,created_at',
      operation_id: 'eq.' + buyerDraft.id
    });
    expect(buyerAudit.some(event => event.event_type === 'operation.created')).toBeTruthy();

    const sellerCannotReadBuyerDraft = await apiGet(seller.accessToken, 'operations', {
      select: 'id', id: 'eq.' + buyerDraft.id
    });
    const sellerCannotReadBuyerParticipants = await apiGet(seller.accessToken, 'operation_participants', {
      select: 'operation_id', operation_id: 'eq.' + buyerDraft.id
    });
    expect(sellerCannotReadBuyerDraft).toEqual([]);
    expect(sellerCannotReadBuyerParticipants).toEqual([]);
    const sellerCannotReadBuyerAudit = await apiGet(seller.accessToken, 'operation_audit_timeline', {
      select: 'id', operation_id: 'eq.' + buyerDraft.id
    });
    expect(sellerCannotReadBuyerAudit).toEqual([]);

    const sellerItem = 'Piezas E2E ' + runId;
    const sellerDraft = await createDraft(seller, {
      ownerCode: 'Recalvo', counterpartyName: 'Nariño', role: 'seller', item: sellerItem
    });

    expect(sellerDraft.initiator_role).toBe('seller');
    const sellerParticipants = await apiGet(seller.accessToken, 'operation_participants', {
      select: 'organization_id,participant_role,status',
      operation_id: 'eq.' + sellerDraft.id
    });
    expect(sellerParticipants).toHaveLength(1);
    expect(sellerParticipants[0].organization_id).toBe(sellerDraft.ownerOrganizationId);

    const buyerCannotReadSellerDraft = await apiGet(buyer.accessToken, 'operations', {
      select: 'id', id: 'eq.' + sellerDraft.id
    });
    const buyerCannotReadSellerParticipants = await apiGet(buyer.accessToken, 'operation_participants', {
      select: 'operation_id', operation_id: 'eq.' + sellerDraft.id
    });
    expect(buyerCannotReadSellerDraft).toEqual([]);
    expect(buyerCannotReadSellerParticipants).toEqual([]);
    const buyerCannotReadSellerAudit = await apiGet(buyer.accessToken, 'operation_audit_timeline', {
      select: 'operation_id', operation_id: 'eq.' + sellerDraft.id
    });
    expect(buyerCannotReadSellerAudit).toEqual([]);

    await buyer.page.locator('[data-logout]').click();
    await seller.page.locator('[data-logout]').click();
    await expect(buyer.page.locator('[data-auth]')).toBeVisible();
    await expect(seller.page.locator('[data-auth]')).toBeVisible();
  } finally {
    await buyer.context.close();
    await seller.context.close();
  }
});
