# FIA&CO Browser MCP (Cloudflare)

Remote MCP bridge for Cloudflare Browser Run + `@cloudflare/playwright`.

## Current scope

- Stateless Streamable HTTP MCP endpoint at `/mcp`.
- One isolated ephemeral browser context per tool call.
- `browser_inspect` for read-only inspection.
- `browser_interact` for bounded, explicitly requested visible interactions.
- HTTPS host allowlist, blocked off-host subresources/navigation, no persisted cookies/storage, no downloads.
- Bearer authentication. The token must be stored as a Worker secret, never in source control.

## Local verification

```sh
npm install
npm test
npm run dev
```

Set a local secret before exercising the authenticated MCP endpoint:

```sh
npx wrangler secret put MCP_BEARER_TOKEN
```

## Deployment gate

Do not deploy until all of these are true:

1. Cloudflare account and Browser Run availability have been checked.
2. A dedicated, narrowly scoped Worker secret is configured.
3. Allowed hosts have been reviewed and narrowed to the exact preview/test sites needed.
4. MCP Inspector tests pass for authentication, tool discovery, URL restrictions, blocked actions and browser cleanup.
5. The ChatGPT remote MCP connector's supported authentication mode has been verified. This Worker currently uses bearer auth; do not assume the ChatGPT connector accepts arbitrary bearer tokens.
6. Cost/usage limits have been checked in the Cloudflare dashboard.

No Supabase binding is required for browser control. Browser automation must not receive Supabase service-role credentials. Use the existing GitHub integration for repository work and CI.

## Security notes

The browser is stateless and unauthenticated to target websites by default. It cannot access private FIA&CO pages that require a login. Adding an authenticated target session requires a separate design with explicit user approval, isolated identity, short retention and auditable secret handling.

Sensitive UI actions are blocked by visible-name heuristics, but this is not a substitute for application-level authorization. Never use this bridge to authorize financial actions, change production data, or bypass a site's access controls.
