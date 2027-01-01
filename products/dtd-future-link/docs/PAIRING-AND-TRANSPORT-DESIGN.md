# DTD FUTURE LINK — Secure Pairing and Local Transport Design

**Status:** Design proposal; not an implemented protocol. No network service should be enabled from this document alone.

## Goals

- Pair Android, macOS and Windows devices locally, without a mandatory account, cloud relay or remote service.
- Require an explicit approval action on both devices before creating trust.
- Authenticate both device identities and prevent replay, reflection, downgrade and peer-substitution attacks.
- Keep long-term private keys inside Android Keystore or the desktop OS credential store.
- Establish an authenticated encrypted session before exposing transfer, clipboard, remote-control or other services.
- Make transport and discovery replaceable platform adapters behind a shared session API.

## Verified starting point

- Desktop stores a P-256 signing key through the OS credential-store abstraction and exposes identity, sign-challenge and verify-signature commands.
- Android stores a P-256 signing key in Android Keystore and exposes matching identity/sign/verify methods through its WebView bridge.
- Android currently discovers Wi-Fi Direct peers and lists them. Discovery does not establish a connected peer or authenticated session.
- macOS and Windows direct-link discovery/transport adapters are not yet implemented.
- Current identity fingerprint is derived from SHA-256 of the public key and truncated to 16 bytes for the displayed device ID. The pairing protocol must compare the full public key or full SHA-256 digest; the short ID is display/discovery metadata only.

## Protocol selection gate

Do not invent a custom encryption or key-exchange protocol. Before implementation, run a cross-platform proof of concept comparing:

1. TLS 1.3 with mutual authentication and pinned device identity.
2. A reviewed Noise handshake pattern with mutual static identity authentication and ephemeral session keys.

Select one reviewed, maintained implementation that works on Android, macOS Intel/Apple Silicon and Windows. Record library versions, security review, interoperability tests and key-format conversion. The existing ECDSA signing identity must not be assumed to be a valid transport encryption key.

## Pairing lifecycle

1. **Discover:** platform adapter reports a candidate peer and transport endpoint. Discovery metadata is untrusted.
2. **Initiate:** one device creates a short-lived pairing session with a cryptographically random nonce and ephemeral key material.
3. **Exchange:** peers exchange protocol version, supported cipher suites, ephemeral keys, full identity public keys, nonces and transport binding.
4. **Authenticate:** each device signs/verifies the same canonical transcript. The transcript binds both identities, both ephemeral keys, both nonces, protocol version, roles and selected transport. Reject unknown versions, duplicate fields, malformed keys, invalid signatures and expired sessions.
5. **Human approval:** show each device's name, platform and a short authentication code derived from the complete transcript. Require the user to approve on both devices. QR is a bootstrap/verification carrier, not a substitute for mutual authentication.
6. **Persist trust:** only after both approvals and successful cryptographic authentication, save the peer's full public identity, full fingerprint, user-approved display name, platform, permissions and creation/revocation metadata in protected local storage.
7. **Establish session:** complete the selected authenticated key exchange and derive fresh directional session keys. Never reuse long-term signing keys as traffic keys.
8. **Authorize services:** start only the explicitly approved services and permissions. File receive, clipboard, input control, camera, microphone, screen capture and notifications have separate grants.
9. **Reconnect:** reconnect only to a previously trusted identity. Re-authenticate the peer and establish fresh ephemeral session keys each time. Do not trust an IP address, device name, Bluetooth name or remembered UI preference.
10. **Revoke:** user can revoke a peer at any time. Stop sessions, invalidate pending pairing attempts and remove local trust material. Revocation must take effect before reconnect.

## Message and session requirements

- Use canonical, versioned serialization with strict size limits and rejection of unknown critical fields.
- Include unique session IDs, fresh nonces, expiry timestamps and replay protection.
- Bind the handshake to the actual transport and intended peer identities to prevent cross-transport and reflection attacks.
- Use forward-secret ephemeral key exchange and authenticated encryption from the selected reviewed protocol.
- Use separate directional keys and authenticated sequence numbers; reject duplicate, reordered or replayed records where the protocol requires ordering.
- Never send private keys, keychain contents or Android Keystore material to the UI or across the network.
- Do not accept file paths from a peer. File writes require a user-selected destination or previously granted folder capability.
- Keep pairing and transfer services closed until authentication and explicit trust approval succeed.
- Fail closed on key-store errors, identity mismatch, permission denial, expired pairing, malformed messages or interrupted handshakes.

## Trust data model (proposal)

- Stable peer identity: full public key bytes and full SHA-256 fingerprint.
- Display metadata: user-approved device name, platform and last-seen timestamp.
- Trust metadata: approval timestamp, approved-by-local-user marker, protocol version and revocation state.
- Permission grants: separate booleans/scopes for file receive, shared folders, clipboard, remote input, screen, camera, microphone, notifications and other sensitive capabilities.
- No trust decision may be stored in browser localStorage or inferred from discovery.

## Platform adapter contract (proposal)

Every adapter must report truthful capability and lifecycle events through the same interface:

- `discover()`, `stop_discovery()`
- `connect(candidate)`, `disconnect(session_id)`
- `send(session_id, encrypted_record)`, `receive(session_id)`
- `capabilities()`, `permission_status()`

The adapter must expose explicit states such as unavailable, permission-required, discovering, candidate-found, connecting, authenticated, disconnected and failed. It must not report authenticated/connected merely because discovery found a device.

## Required tests before enabling pairing

- Valid pair succeeds only after both devices approve.
- Wrong key, changed transcript, changed transport, invalid signature and mismatched identity are rejected.
- Replay, expired QR/session, duplicate nonce and downgrade attempts are rejected.
- Device name/IP changes do not impersonate a trusted identity.
- Revoked peers cannot reconnect without a new pairing.
- Permission denial and key-store failure leave the device unpaired.
- Disconnect during handshake or transfer leaves no half-trusted record.
- Cross-platform interoperability: Android ↔ macOS Intel, Android ↔ macOS Apple Silicon, Android ↔ Windows, macOS ↔ Windows.
- Hardware tests verify Wi-Fi Direct on supported Android/Windows devices and Apple peer-to-peer transport on supported Macs.

## Implementation gate

This design must be reviewed against the chosen protocol library and platform APIs before writing transport code. Add interoperability tests first. Keep the existing UI honest and keep all transfer/remote services disabled until the authenticated session passes the security tests.
