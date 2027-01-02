# TwinDesk Source-to-DTD Architecture Map

**Status:** Repository reconnaissance; no TwinDesk source code copied or adapted in this change.
**Reference:** https://github.com/InukaAsith/TwinDesk (GPL-3.0; inspect LICENSE and THIRD_PARTY_NOTICES before any reuse).
**DTD target:** `products/dtd-future-link/` on `feat/future-link-pairing-hardening`.

## What the repository actually contains

TwinDesk is not just a file-transfer utility. Its repository separates platform shells, shared session logic, native performance engines, phone integrations, media, mesh networking and plugins. The current upstream README and docs describe these feature families:

- Pairing, trusted peers, local discovery and direct transports (same LAN, Bluetooth, USB/ADB, Wi-Fi Direct/hotspot and optional Tailscale).
- One-to-one and multi-device Mesh sessions; pooled clipboard/notifications and selected-device routing.
- Flick/share-sheet/drag-drop file sending, file shelf, folder browsing/mounting, fast parallel range transfers (fx2), resume/ReZume and transfer history.
- Clipboard sync, notifications, calls, SMS/messages, contacts, photos/backup and phone state/control.
- KVM: shared mouse/keyboard, edge crossing, gestures, window movement and emergency return.
- Screen share/remote screen, extended/virtual display, remote apps/windows, camera, microphone, audio/media and gamepad.
- Terminal/SSH integration, Wake-on-LAN, browser peer, AirPlay receiver and phone unlock (each subject to OS and security limits).
- Plugin/module store, command palette, themes, animations, automations and Notchie/HUD-style widgets.

A feature is not considered present in DTD merely because a page, button or placeholder exists.

## Upstream module map (inspection targets)

| TwinDesk area | Upstream locations | DTD destination / current state |
|---|---|---|
| Shared wire protocol and capabilities | `shared/protocol.js`, `docs/protocol.md`, `docs/capabilities.md` | Versioned Rust capability manifest exposed to Tauri desktop and Android WebView; full peer wire/session protocol remains unimplemented |
| Session, pairing and peer sync | `mac/pairsync.js`, `windows/pairsync.js`, `docs/protocol.md` | Android and desktop P-256 identity primitives only; no authenticated session/trust store |
| Mesh | `mac/mesh/`, `windows/mesh/`, `docs/mesh.md`, `docs/multi-device.md` | Not implemented |
| Fast input/KVM | `core/tdfast/`, `mac/ui-cursor.js`, `windows/ui-cursor.js`, platform helpers | Not implemented |
| Fast file engine | `core/engine/`, `core/tdfast/`, upstream fx/fx2 docs and tests | Not implemented; DTD transfer queue is UI only |
| Screen streaming | `core/tdstream/`, `core/tdrtc/`, `core/screen/`, `docs/tdstream.md` | Not implemented |
| Phone integration | `android/`, `mac/ui-phone.js`, `windows/ui-phone.js`, `core/adb-relay/` | Android discovery only; no paired phone services |
| Clipboard and notifications | `mac/ui-clipboard.js`, `windows/ui-clipboard.js`, shared session modules | Not implemented |
| Flick / ReZume | `docs/flick.md`, `docs/rezume.md`, platform UI modules | Not implemented |
| Plugins and HUD | `plugins/README.md`, `docs/plugins.md`, `mac/hud-*`, `windows/hud-*` | Not implemented |
| Native platform adapters | `mac/`, `windows/`, `android/`, `core/` | DTD has Tauri Rust shell and Android WebView bridge; native peer adapters absent |

DTD currently has a compact Tauri app (`src/app.js`, `src/styles.css`, `src-tauri/src/`) and Android bridge (`MainActivity.kt`). Upstream is a mature, multi-platform application with separate macOS, Windows, Android and Rust subsystems. A wholesale directory copy would not integrate cleanly and would import a large GPL-3.0 codebase plus third-party obligations.

## Porting rules

1. **License gate:** before copying/adapting any upstream file, inspect its file header, upstream LICENSE, `THIRD_PARTY_NOTICES`, dependency license and the intended distribution model. Record provenance and required notices. Do not import upstream files or binaries as a shortcut.
2. **Independent implementation is preferred where practical:** use observable behavior and documented protocol/API requirements, not copied source expression. Do not copy upstream UI assets, artwork, text or branding.
3. **Security before convenience:** no discovery result is a trusted peer. No connection, transfer, screen, clipboard or remote-input service starts until mutual authentication, explicit approval, scoped permissions and an encrypted session are complete.
4. **Platform truth:** capability availability is determined by native adapter + OS permission + peer capability negotiation. Never fake support on macOS Intel/Apple Silicon, Windows or Android.
5. **Local-first:** no mandatory account, cloud relay, telemetry or remote service. Any optional network feature needs a separate privacy/security review and explicit user choice.
6. **Keep DTD identity:** futuristic dark-navy/cyan HUD is the presentation layer; feature workflows and capability depth must not be removed to make the UI simpler.
7. **Preserve existing work:** work only on this dedicated feature branch; do not change `main`, production deployment or unrelated routes/files.

## Implementation sequence and gates

### Phase A — Secure connection foundation
- Compare maintained TLS 1.3 mutual-auth/pinned identity and reviewed Noise implementations across Android, macOS Intel/Apple Silicon and Windows.
- Implement QR/code bootstrap, mutual transcript authentication, approval on both devices, protected trust records, revoke, re-authenticated reconnect and native discovery adapters.
- Exit gate: cross-platform handshake tests, spoof/replay/downgrade/revocation tests and real hardware pair tests.

### Phase B — Core sharing
- Real file send/receive, drag/drop/Flick, folder grants, integrity hashes, cancellation, resumable/parallel transfer, history and clipboard.
- Exit gate: interruption/restart/resume, large and many-small-file tests, permission and path-traversal tests on real devices.

### Phase C — Multi-device and productivity
- Mesh roster/topology, per-device routing, pooled clipboard/notifications, ReZume, terminal and plugins.
- Exit gate: multi-peer reconnect, deduplication, permissions, plugin signing/isolation and failure tests.

### Phase D — KVM and media
- Mouse/keyboard, screen/window sharing, extended display, camera/mic/audio and gamepad.
- Exit gate: native permission UX, emergency stop, latency/throughput benchmarks and OS-specific support matrix.

### Phase E — Phone companion and release
- Calls/messages/notifications/photos/device state/Wake-on-LAN and advanced integrations where public OS APIs permit.
- Signed installers, update verification, accessibility, localization and full hardware matrix.

## Current scope truth

At this checkpoint, DTD has its UI shell, Android Wi-Fi Direct peer listing, P-256 identity/signature primitives, and a versioned native capability manifest displayed in the shared UI. The manifest reports planned features truthfully; it is not a transport/session implementation. Pairing, trust persistence, macOS/Windows discovery, encrypted transport, reconnect, file transfer and all other TwinDesk feature families remain unimplemented unless a later test report explicitly verifies them.

This document is a source map and implementation plan, not a claim of feature parity or a legal opinion on GPL compatibility.
