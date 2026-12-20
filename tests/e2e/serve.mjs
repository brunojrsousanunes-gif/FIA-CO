import http from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../frontend');
const host = '127.0.0.1';
const port = 4173;
const supabaseUrl = process.env.SUPABASE_URL;
const publishableKey = process.env.SUPABASE_PUBLISHABLE_KEY;

if (supabaseUrl !== 'http://127.0.0.1:54321') {
  throw new Error('E2E_SUPABASE_URL_MUST_BE_LOCAL');
}
if (!publishableKey || publishableKey.length < 20) {
  throw new Error('E2E_LOCAL_PUBLISHABLE_KEY_REQUIRED');
}

const contentTypes = {
  '.css': 'text/css; charset=utf-8',
  '.html': 'text/html; charset=utf-8',
  '.ico': 'image/x-icon',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp'
};

const server = http.createServer(async (request, response) => {
  try {
    const requestUrl = new URL(request.url || '/', 'http://' + host + ':' + port);
    let pathname = decodeURIComponent(requestUrl.pathname);
    if (pathname === '/') pathname = '/operation-center-private.html';

    const target = path.resolve(root, '.' + pathname);
    if (!target.startsWith(root + path.sep)) {
      response.writeHead(403).end('Forbidden');
      return;
    }

    let body = await readFile(target);
    if (pathname === '/js/supabase-test-config.js') {
      body = Buffer.from(
        'export const SUPABASE_URL = ' + JSON.stringify(supabaseUrl) + ';\n' +
        'export const SUPABASE_PUBLISHABLE_KEY = ' + JSON.stringify(publishableKey) + ';\n'
      );
    } else if (pathname === '/js/supabase-browser-client.js') {
      const source = body.toString('utf8');
      const originalValidation = "if(parsed.protocol!=='https:'||!parsed.hostname.endsWith('.supabase.co'))throw new Error('SUPABASE_URL_INVALID');";
      const localE2EValidation = "if(!((parsed.protocol==='https:'&&parsed.hostname.endsWith('.supabase.co'))||(parsed.protocol==='http:'&&parsed.origin==='http://127.0.0.1:54321'&&!parsed.username&&!parsed.password)))throw new Error('SUPABASE_URL_INVALID');";
      if (source.split(originalValidation).length !== 2) {
        throw new Error('E2E_BROWSER_CLIENT_VALIDATION_SHAPE_UNEXPECTED');
      }
      body = Buffer.from(source.replace(originalValidation, localE2EValidation));
    } else if (pathname === '/operation-center-private.html') {
      const html = body.toString('utf8');
      const rewritten = html.replace(
        /(<meta http-equiv="Content-Security-Policy" content=")([^"]+)(">)/i,
        (_match, prefix, policy, suffix) => {
          const localPolicy = policy.replace(
            /connect-src\s+[^;]+/i,
            'connect-src http://127.0.0.1:54321'
          );
          if (localPolicy === policy) throw new Error('E2E_CSP_CONNECT_SRC_NOT_FOUND');
          return prefix + localPolicy + suffix;
        }
      );
      if (rewritten === html) throw new Error('E2E_CSP_META_NOT_FOUND');
      body = Buffer.from(rewritten);
    }

    response.writeHead(200, {
      'Cache-Control': 'no-store',
      'Content-Length': body.length,
      'Content-Type': contentTypes[path.extname(target)] || 'application/octet-stream',
      'X-Content-Type-Options': 'nosniff'
    });
    response.end(body);
  } catch (error) {
    response.writeHead(error.code === 'ENOENT' ? 404 : 500, {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'no-store'
    });
    response.end(error.code === 'ENOENT' ? 'Not found' : 'E2E_STATIC_SERVER_ERROR');
    if (error.code !== 'ENOENT') process.stderr.write(String(error.stack || error) + '\n');
  }
});

server.listen(port, host, () => {
  process.stdout.write('FIA&CO local E2E frontend listening on http://' + host + ':' + port + '\n');
});

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.on(signal, () => server.close(() => process.exit(0)));
}
