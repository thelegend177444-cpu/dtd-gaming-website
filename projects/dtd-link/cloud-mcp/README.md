# DTD LINK Cloud MCP (foundation)

This folder is the first cloud-side integration layer for connecting DTD LINK to ChatGPT through a remote Streamable HTTP MCP endpoint.

## Current scope

- `GET /health`: deployment health check.
- `POST /mcp`: JSON-RPC MCP endpoint.
- Tools: `get_link_status`, `list_connected_devices`, and a guarded read-only `request_device_status`.
- Durable Object storage for paired-device metadata and queued status requests.
- Bearer-token gate for the initial private test environment.

## Important: not a live device bridge yet

The existing Android/macOS app source currently implements Android-to-Mac file transfer on a trusted local Wi-Fi network. It does not yet implement cloud enrollment, device heartbeats, command polling, or remote relay. Therefore the device list will remain empty and status requests cannot reach a phone or Mac until the device-agent milestone is implemented.

No file transfer, clipboard, notification, screen capture, or remote-control tool is exposed by this initial MCP server.

## Local development

1. Install Node.js 20+ and npm.
2. Run `npm install`.
3. Set a local secret: `npx wrangler secret put MCP_BEARER_TOKEN`.
4. Run `npm run dev`.
5. Check `GET /health` and use an MCP client to initialize `POST /mcp`.

## Cloudflare deployment

The Worker needs:
- a Cloudflare account with Workers enabled;
- `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` configured as GitHub Actions secrets;
- a strong `MCP_BEARER_TOKEN` configured as a Worker secret.

Do not put any of these values in source code or commit them to GitHub. The initial bearer gate is for private integration testing; before general distribution, implement and verify OAuth 2.1 / supported ChatGPT authorization rather than sharing a static token.

## Next milestones

1. Secure QR pairing and device-specific credentials (Android Keystore / macOS Keychain).
2. Heartbeat and command polling from both native apps.
3. Per-device authorization and revocation.
4. ChatGPT-compatible OAuth and deployment verification.
5. Encrypted relay for remote file transfer, with user confirmation and size limits.
