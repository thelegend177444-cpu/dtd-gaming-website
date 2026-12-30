# DTD FUTURE LINK — TwinDesk-Inspired Architecture Plan

Status: Architecture baseline (Phase 0)
Branch: `feat/future-link-architecture`
Reference project: TwinDesk (GPL-3.0) — architecture study only; no TwinDesk source code copied.

## 1. Non-negotiable project constraints

- Preserve the existing `feat/future-link-premium-ui` branch and draft PR #2 unchanged.
- Build this architecture on a separate branch created from the verified feature-branch head.
- Do not rewrite, delete, or reformat unrelated files or existing user work.
- No cloud relay, mandatory account, telemetry, or remote AI dependency.
- Never report a device as trusted/connected or a transfer as successful without native cryptographic and transport confirmation.
- Keep platform capabilities explicit; unsupported features remain disabled with an honest explanation.
- No code reuse from TwinDesk until GPL-3.0 compatibility has been reviewed and approved.

## 2. Current verified baseline

The existing application is a Tauri 2 + Rust desktop shell with a Vite/JavaScript shared UI and an Android Kotlin/WebView companion. The feature branch already contains:

- P-256 device signing identity primitives on desktop, stored through the OS credential store.
- Android P-256 identity generation in Android Keystore.
- Matching public-key fingerprint and challenge-signing/verification primitives.
- Android Wi-Fi Direct peer discovery bridge.
- Shared dashboard, transfer queue, device and settings screens.

Not yet implemented end-to-end:

- A mutually authenticated pairing protocol and two-sided user approval.
- Persistent trusted-peer records and revocation.
- A working macOS/Windows/Android transport adapter set.
- Authenticated encrypted sessions and automatic reconnect.
- A real file-transfer engine with integrity verification and resume.

The current UI intentionally blocks sending and does not mark devices trusted. Keep that safety behavior until the relevant backend milestone passes.

## 3. Target architecture

```text
                  DTD FUTURE LINK
       Shared Vite UI (Desktop + Android WebView)
                         |
               typed command/event bridge
                         |
       Rust Core — protocol, trust, session, transfer
             /             |              \
     Discovery         Security         Transfer
     mDNS/DNS-SD       Pairing           Chunk engine
     LAN / P2P         Device identity   Resume + hash
             \             |              /
                 Transport interface
               /          |           \
         macOS adapter  Windows      Android
         Swift/Network  Wi-Fi Direct  Kotlin/Wi-Fi P2P
         Bonjour        / LAN         / LAN
```

### Responsibility boundaries

1. **Shared UI (Vite):** presentation, file selection, queue display, explicit approval prompts and user settings. It must not own private keys, trust decisions, network sockets or cryptographic secrets.
2. **Rust core:** versioned protocol, handshake state machine, peer trust model, session lifecycle, transport-independent transfer engine, validation and typed events.
3. **Platform adapters:** discovery, OS permissions, secure key storage, native networking and lifecycle integration. Adapters expose a narrow interface to the Rust core.
4. **Android host:** Kotlin owns Android Keystore, Wi-Fi P2P APIs, runtime permissions and WebView bridge. Never export private key material to JavaScript.
5. **Desktop host:** Tauri/Rust owns the core. macOS and Windows adapters implement their platform-specific discovery and network capabilities without changing protocol semantics.

## 4. Protocol and security design

### 4.1 Device identity

- Retain the existing P-256 identity foundation as the initial identity format.
- Device ID is derived from a canonical public-key encoding; display fingerprints are identifiers, not secrets.
- Private keys remain in macOS Keychain/OS credential storage or Android Keystore.
- Define a versioned identity record and migration path before changing algorithms.

### 4.2 Discovery

- Primary interoperable discovery: mDNS/DNS-SD on the local network.
- Android Wi-Fi Direct discovery is an optional transport path, not a separate trust system.
- Windows Wi-Fi Direct and macOS native peer-to-peer capabilities are platform adapters behind one interface.
- Discovery advertisements contain only protocol version, ephemeral endpoint metadata, device ID and public-key fingerprint; no private information.
- Discovery is never proof of trust. Every discovered peer remains untrusted until pairing succeeds.

### 4.3 One-time mutual pairing

1. User explicitly starts pairing on both devices, or scans a short-lived QR invitation.
2. Peers exchange protocol versions, public identities, fresh nonces and ephemeral session key material.
3. Both sides derive the same short authentication code from the complete transcript; neither side may choose the code after seeing the other side's contribution.
4. Both devices display the code and require explicit local user approval.
5. Each side signs the transcript with its persistent identity key and verifies the peer's signature.
6. The protocol rejects expired invitations, replayed nonces, mismatched versions, invalid signatures and repeated failed attempts.
7. Only after both approvals and both signature checks succeed may the peer be persisted as trusted.

QR data must be short-lived and must not contain a reusable private credential or long-lived session token.

### 4.4 Trusted devices and reconnect

- Persist peer public key, stable device ID, protocol version, pairing timestamp, approved capabilities and a revocation marker.
- Store records in an OS-protected location; keep secrets out of localStorage and WebView storage.
- Reconnect only to a peer whose public key matches the stored identity and whose authenticated handshake succeeds.
- Reconnect uses fresh ephemeral session keys and fresh nonces; it never reuses an old session key.
- Retry with bounded exponential backoff and jitter; stop on explicit forget/revoke, identity mismatch or user-disabled auto-reconnect.
- A device rename or IP change must not silently change the trusted identity.

### 4.5 Encrypted sessions

- Use TLS 1.3 with strict peer identity pinning, or an equivalently reviewed authenticated channel.
- Bind the authenticated channel to the trusted device identity and negotiated protocol version.
- Do not invent a custom cipher or custom key exchange.
- Separate discovery, session control and bulk transfer logically; negotiate capabilities before enabling a feature.
- Reject downgrade attempts and unknown critical protocol fields.

## 5. File-transfer engine

- User-selected files only; no broad filesystem access or background folder scanning by default.
- Validate destination paths and reject traversal, symlink escapes, invalid names and size overflows.
- Stream bounded chunks with backpressure; support pause/cancel and resumable transfer metadata.
- Verify chunk and whole-file SHA-256 before marking a transfer complete.
- Write to a random temporary file and atomically rename only after verification.
- Expose progress from bytes actually accepted/written, not UI timers.
- A disconnect leaves a resumable/failed state; it must never be shown as completed.
- Keep transfer history local and allow users to clear it.

## 6. Connection and capability state machine

The backend owns the canonical states:

`offline → discovered → pairing → awaiting_local_approval → verifying_peer → trusted → connecting → authenticated → transferring → completed`

Failure and recovery states include `rejected`, `expired`, `auth_failed`, `reconnecting`, `interrupted` and `revoked`.

The UI renders backend events and cannot promote a state itself. A transport connection without authenticated identity is not a trusted connection.

## 7. Phased implementation and acceptance gates

| Phase | Scope | Acceptance gate |
|---|---|---|
| 0 | Architecture, threat model, licensing and dependency inventory | Decisions documented; no code reuse ambiguity |
| 1 | Typed protocol models and pairing state machine | Deterministic tests for valid, expired, replayed, mismatched and rejected handshakes |
| 2 | Mutual QR/code pairing and explicit two-sided approval | Two real devices become trusted only after both verify and approve |
| 3 | Trusted-peer persistence and revoke/forget | Restart-safe trust; identity mismatch blocks reconnect |
| 4 | LAN discovery and authenticated session | Android ↔ Mac and Android ↔ Windows connect on same LAN; no trust bypass |
| 5 | Wi-Fi Direct / platform direct-link adapters | Adapter tests and real-device interoperability; fallback to LAN |
| 6 | Encrypted resumable file transfer | Progress, pause/cancel, reconnect/resume, hash verification and path-safety tests |
| 7 | Clipboard and other opt-in capabilities | Each feature separately permission-gated and negotiated |
| 8 | Release hardening | Intel Mac, Apple Silicon, Windows and Android builds; security review and hardware tests |

A phase is not complete merely because it compiles. The acceptance gate must pass, and hardware-dependent claims require real-device evidence.

## 8. TwinDesk GPL-3.0 reuse policy

TwinDesk is published under GPL-3.0. The DTD repository currently has no root `LICENSE` or `COPYING` file, and the FUTURE LINK package does not declare a project license. Therefore, compatibility is unresolved.

Until a deliberate project-license decision and compatibility review are complete:

- Do not copy, adapt, translate, port or paste TwinDesk source code into DTD.
- Do not import TwinDesk-specific implementation files or code snippets.
- Use public documentation only to study high-level architecture, protocols and user-visible behavior.
- Implement independently from a clean-room specification and keep provenance notes for design decisions.
- Inventory every third-party dependency and its license before adding it.
- If code reuse is later proposed, record the exact file/component, copyright holder, license, modifications, distribution model and resulting source/notice obligations; obtain legal review before merging.

GPL-3.0 reuse may impose obligations on a combined/distributed derivative work, including GPL licensing and corresponding-source availability. Do not assume that DTD's current licensing or distribution model is compatible.

## 9. Test strategy

- Rust unit tests: transcript canonicalization, nonce freshness, signature verification, state transitions, retry limits and transfer metadata.
- Protocol integration tests: two independent peers, version negotiation, malformed messages, disconnects and replay attempts.
- Android instrumentation: Keystore persistence, permission denial/regrant, Wi-Fi P2P lifecycle and WebView bridge boundaries.
- Desktop integration: Keychain/credential store, mDNS discovery, firewall changes, sleep/wake and network changes.
- File tests: empty/large files, many small files, interrupted chunks, duplicate names, malicious paths, hash mismatch and disk-full behavior.
- Hardware matrix: Android ↔ Intel Mac, Android ↔ Apple Silicon Mac, Android ↔ Windows, then same-platform pairs.
- CI success is necessary but not a substitute for real-device validation.

## 10. Phase 1 implementation status and next task

Phase 1 baseline is now present on the architecture branch:

- `src-tauri/src/protocol.rs` defines a versioned device hello, typed pairing states/errors, bounded invitation expiry, local approval and a crate-private gate for cryptographically verified peer approval.
- Unit tests cover two-sided approval, peer-only approval, self-pairing, wrong peer identity, malformed key/nonce, unsupported protocol version, expiry, duplicate hello and invalid TTL.
- `lib.rs` registers the transport-independent protocol module.

This is a state-machine foundation, not a complete secure pairing implementation. The next task is to define and test canonical transcript encoding, fresh nonce generation/replay protection and signature verification integration with the existing P-256 identity service. Keep network listeners, trusted-peer persistence and file sending disabled until their own gates pass. Do not change the existing UI branch or unrelated website files.
