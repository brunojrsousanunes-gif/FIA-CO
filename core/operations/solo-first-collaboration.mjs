import crypto from 'node:crypto';

const ROLES = Object.freeze(['seller', 'carrier', 'buyer']);
const MAX_INVITE_TTL_SECONDS = 7 * 24 * 60 * 60;
const DEFAULT_INVITE_TTL_SECONDS = 72 * 60 * 60;
const MAX_PIN_ATTEMPTS = 5;

function required(value, code, max = 180) {
  const result = String(value ?? '').trim();
  if (!result || result.length > max) throw new Error(code);
  return result;
}

function validDate(value, code) {
  const date = new Date(value);
  if (!Number.isFinite(date.getTime())) throw new Error(code);
  return date;
}

function secretKey(secret) {
  const value = String(secret ?? '');
  if (Buffer.byteLength(value, 'utf8') < 32) throw new Error('COLLABORATION_SECRET_TOO_SHORT');
  return value;
}

function digest(value, secret) {
  return crypto.createHmac('sha256', secretKey(secret)).update(value).digest('hex');
}

function safeEqual(left, right) {
  const a = Buffer.from(String(left ?? ''), 'hex');
  const b = Buffer.from(String(right ?? ''), 'hex');
  return a.length === b.length && a.length > 0 && crypto.timingSafeEqual(a, b);
}

function normalizeRole(role) {
  const value = String(role ?? '').trim().toLowerCase();
  if (!ROLES.includes(value)) throw new Error('INVALID_PARTICIPANT_ROLE');
  return value;
}

export function createSoloFirstDraft(input = {}) {
  const operationId = required(input.operationId, 'OPERATION_ID_REQUIRED', 80);
  const ownerOrganizationId = required(input.ownerOrganizationId, 'OWNER_ORGANIZATION_REQUIRED', 80);
  const actorId = required(input.actorId, 'ACTOR_REQUIRED', 80);
  const ownerRole = normalizeRole(input.ownerRole);
  const title = required(input.title, 'OPERATION_TITLE_REQUIRED', 180);
  if (title.length < 3) throw new Error('INVALID_OPERATION_TITLE');
  const createdAt = validDate(input.createdAt || new Date().toISOString(), 'INVALID_CREATED_AT').toISOString();

  return Object.freeze({
    schemaVersion: 'solo-first-operation.v1',
    operationId,
    title,
    status: 'draft',
    ownerOrganizationId,
    createdBy: actorId,
    collaborationMode: 'SOLO_FIRST',
    participants: Object.freeze([
      Object.freeze({ role: ownerRole, organizationId: ownerOrganizationId, status: 'active', actorId })
    ]),
    pendingRoles: Object.freeze(ROLES.filter(role => role !== ownerRole)),
    createdAt,
    externalActionsTaken: false,
    requiresServerAuthorization: true
  });
}

export function createCollaborationInvitation(input = {}, options = {}) {
  const inviteId = required(input.inviteId, 'INVITE_ID_REQUIRED', 80);
  const operationId = required(input.operationId, 'OPERATION_ID_REQUIRED', 80);
  const invitedBy = required(input.invitedBy, 'INVITER_REQUIRED', 80);
  const role = normalizeRole(input.role);
  const now = validDate(options.now || new Date().toISOString(), 'INVALID_INVITE_NOW');
  const requestedTtl = Number(options.ttlSeconds) || DEFAULT_INVITE_TTL_SECONDS;
  const ttlSeconds = Math.max(300, Math.min(requestedTtl, MAX_INVITE_TTL_SECONDS));
  const expiresAt = new Date(now.getTime() + ttlSeconds * 1000).toISOString();
  const baseUrl = required(options.baseUrl, 'INVITE_BASE_URL_REQUIRED', 500);
  const parsedBase = new URL(baseUrl);
  if (parsedBase.protocol !== 'https:' && parsedBase.hostname !== 'localhost') {
    throw new Error('INVITE_BASE_URL_MUST_USE_HTTPS');
  }
  const allowedOrigins = Array.isArray(options.allowedOrigins) ? options.allowedOrigins.map(value => new URL(value).origin) : [];
  if (!allowedOrigins.includes(parsedBase.origin)) throw new Error('INVITE_BASE_URL_NOT_ALLOWED');

  const token = crypto.randomBytes(32).toString('base64url');
  const pin = String(crypto.randomInt(0, 100000000)).padStart(8, '0');
  const secret = secretKey(options.secret);
  const tokenHash = digest(`token:${inviteId}:${token}`, secret);
  const pinHash = digest(`pin:${inviteId}:${pin}`, secret);
  const url = new URL('/collaborate', parsedBase);
  url.hash = `invite=${encodeURIComponent(token)}`;

  return Object.freeze({
    invite: Object.freeze({
      schemaVersion: 'collaboration-invite.v1',
      inviteId,
      operationId,
      role,
      invitedBy,
      tokenHash,
      pinHash,
      status: 'PENDING',
      attempts: 0,
      maxAttempts: MAX_PIN_ATTEMPTS,
      createdAt: now.toISOString(),
      expiresAt,
      acceptedBy: null,
      acceptedOrganizationId: null
    }),
    share: Object.freeze({
      url: url.toString(),
      pin,
      pinMustBeSharedSeparately: true
    })
  });
}

export function verifyCollaborationInvitation(invite, credentials = {}, options = {}) {
  if (!invite || invite.schemaVersion !== 'collaboration-invite.v1') throw new Error('INVALID_INVITE_RECORD');
  const now = validDate(options.now || new Date().toISOString(), 'INVALID_INVITE_NOW');
  if (invite.status !== 'PENDING') return Object.freeze({ verified: false, reason: 'INVITE_NOT_PENDING', invite });
  if (Number(invite.attempts) >= Number(invite.maxAttempts || MAX_PIN_ATTEMPTS)) {
    return Object.freeze({ verified: false, reason: 'INVITE_LOCKED', invite: Object.freeze({ ...invite, status: 'LOCKED' }) });
  }
  if (validDate(invite.expiresAt, 'INVALID_INVITE_EXPIRY') <= now) {
    return Object.freeze({ verified: false, reason: 'INVITE_EXPIRED', invite: Object.freeze({ ...invite, status: 'EXPIRED' }) });
  }

  const secret = secretKey(options.secret);
  const tokenHash = digest(`token:${invite.inviteId}:${String(credentials.token ?? '')}`, secret);
  const pinHash = digest(`pin:${invite.inviteId}:${String(credentials.pin ?? '')}`, secret);
  const valid = safeEqual(tokenHash, invite.tokenHash) && safeEqual(pinHash, invite.pinHash);
  if (!valid) {
    const attempts = Number(invite.attempts || 0) + 1;
    return Object.freeze({
      verified: false,
      reason: attempts >= Number(invite.maxAttempts || MAX_PIN_ATTEMPTS) ? 'INVITE_LOCKED' : 'INVITE_CREDENTIALS_INVALID',
      invite: Object.freeze({ ...invite, attempts, status: attempts >= Number(invite.maxAttempts || MAX_PIN_ATTEMPTS) ? 'LOCKED' : 'PENDING' })
    });
  }

  return Object.freeze({
    verified: true,
    reason: 'INVITE_VERIFIED',
    nextStep: 'BIND_AUTHENTICATED_USER_AND_ACTIVE_ORGANIZATION',
    invite: Object.freeze({ ...invite, status: 'VERIFIED_PENDING_BINDING' })
  });
}

export function revokeCollaborationInvitation(invite, input = {}) {
  if (!invite || invite.schemaVersion !== 'collaboration-invite.v1') throw new Error('INVALID_INVITE_RECORD');
  required(input.actorId, 'REVOCATION_ACTOR_REQUIRED', 80);
  if (invite.status !== 'PENDING' && invite.status !== 'VERIFIED_PENDING_BINDING') {
    throw new Error('INVITE_CANNOT_BE_REVOKED');
  }
  return Object.freeze({ ...invite, status: 'REVOKED', revokedBy: String(input.actorId), revokedAt: validDate(input.revokedAt || new Date().toISOString(), 'INVALID_REVOCATION_TIME').toISOString() });
}
