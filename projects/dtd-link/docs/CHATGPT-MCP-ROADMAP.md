# DTD LINK ↔ ChatGPT integration roadmap

## Goal
Let the owner use ChatGPT as a control surface for their own paired DTD LINK devices, without replacing the existing Android or macOS apps.

## Architecture
- Android and macOS native apps remain the trusted device agents.
- Local Wi-Fi remains the preferred fast path for nearby devices.
- A Cloudflare Worker exposes a remote Streamable HTTP MCP endpoint.
- A Durable Object coordinates device presence and queued commands.
- Remote relay is a later feature and must use authenticated encryption end-to-end.
- ChatGPT only receives the minimum data needed for each requested action.

## Milestone A — Cloud MCP foundation
- [x] Create an isolated implementation branch.
- [x] Add Worker project scaffold and MCP JSON-RPC endpoint.
- [x] Add read-only status/device tools and a guarded status request.
- [x] Add Durable Object hub scaffold.
- [ ] Install dependencies and run TypeScript checks.
- [ ] Deploy to Cloudflare and verify HTTPS endpoint.
- [ ] Configure supported ChatGPT authentication and connect the private MCP plugin.

## Milestone B — Device identity and pairing
- [ ] QR pairing challenge with short expiry and one-time use.
- [ ] Confirm the same short verification code on both devices.
- [ ] Device-specific random credentials stored in Android Keystore / macOS Keychain.
- [ ] Pairing revocation and device rename.
- [ ] Heartbeats and online/offline state.

## Milestone C — Device agent bridge
- [ ] Android background-safe heartbeat and command polling.
- [ ] macOS background agent and command polling.
- [ ] Signed commands, replay protection, rate limits, and audit history.
- [ ] Explicit user approval for any file, clipboard, notification, or control action.

## Milestone D — User-approved features
- [ ] Request device status.
- [ ] Send a user-selected file with a visible confirmation on the source device.
- [ ] Receive a user-selected file with destination confirmation.
- [ ] Clipboard sharing only after explicit action or opt-in.
- [ ] Notification relay only after the user grants Android Notification Access and selects allowed apps.

## Milestone E — Secure remote relay
- [ ] End-to-end encryption; cloud relay must not be able to decrypt file contents.
- [ ] Transfer expiry, size limits, cancellation, retries, and audit trail.
- [ ] Abuse protection and per-account quotas.
- [ ] Penetration test and release checklist.

## ChatGPT availability note
Custom MCP server connections are currently created from ChatGPT on the web and require an eligible plan/workspace. Mobile ChatGPT cannot directly create the custom MCP connection today. The cloud endpoint is designed to remain available for supported ChatGPT clients and future account eligibility.

## Security gates
- Never expose the current local port 45821 to the public internet.
- Never reuse the local six-digit upload code as a cloud credential.
- Never store access tokens in source control or plain-text app preferences.
- No filesystem browsing, silent transfers, continuous clipboard monitoring, or remote commands without explicit user consent.
