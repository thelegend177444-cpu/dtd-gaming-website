# DTD FUTURE LINK — TwinDesk Feature Parity Roadmap

**Product rule:** Preserve the full TwinDesk feature experience as the functional reference. DTD's futuristic visual system is a presentation layer only; it must not remove, hide, simplify, or replace capabilities.

**Target platforms:** Android, macOS (including Intel Macs), and Windows x64. The same feature should have a consistent DTD workflow on all supported platforms where the operating system permits it. Platform-only capabilities must be clearly identified rather than simulated.

**Reference:** https://github.com/InukaAsith/TwinDesk  
TwinDesk is licensed under GNU GPL-3.0. This document records feature requirements, not permission to copy source code.

## Current verified DTD baseline

| Area | Verified state on `feat/future-link-premium-ui` |
|---|---|
| Shared dashboard / Send Files / Devices / Settings shell | UI exists; not a complete feature set |
| Android nearby peer discovery | Native Wi-Fi Direct discovery and peer listing exist; no authenticated connection |
| Device identity | P-256 identity and signature primitives exist on desktop and Android |
| Capability reporting | Versioned Rust manifest exposed to Tauri desktop/Android and displayed in shared UI; does not imply feature availability |
| Trusted pairing / trusted peer storage | Not implemented |
| macOS peer discovery / Windows Wi-Fi Direct adapter | Not implemented |
| Encrypted authenticated sessions | Not implemented |
| Real file transfer | Not implemented; queue is UI only |
| Other TwinDesk capabilities below | Not implemented unless explicitly marked otherwise |

A versioned native capability manifest now reports each feature as available, permission-required or planned; it is a status contract, not evidence that a planned feature works. A visible control, mock state, placeholder, or planned API is not evidence that a feature works. Never display fake connected states, transfer progress, completion, trust, or device capability.

## Feature parity inventory

Status values: **Foundation** = prerequisite exists; **Not started** = no working DTD implementation verified; **Research** = OS capability / policy design required. These are baseline statuses, not claims of completion.

| TwinDesk capability | Android | macOS | Windows | DTD baseline / implementation notes |
|---|---|---|---|---|
| Device discovery and direct connections | Foundation | Not started | Not started | Android Wi-Fi Direct discovery only; add native Mac peer-to-peer and Windows Wi-Fi Direct / compatible direct-link discovery |
| Mutual identity, QR pairing and trust approval | Foundation | Foundation | Foundation | P-256 primitives exist; pairing protocol, QR exchange, user approval and durable trust are missing |
| Trusted-device reconnect | Not started | Not started | Not started | Secure reconnect with revocation and device rename |
| Mesh / many devices at once | Not started | Not started | Not started | Multi-peer topology, routing, conflict and permission model |
| Flick / quick send to the next device | Not started | Not started | Not started | Share sheet, drag/drop and nearby-device quick target |
| File sending and receiving | Not started | Not started | Not started | Real encrypted transfer, integrity checks, cancellation and resume |
| Shared folders / folder browsing / mount | Not started | Not started | Not started | Explicit folder grants, read/write scope, revoke and safe filesystem boundaries |
| Photos, videos and phone backup | Not started | Not started | Not started | Media browsing, selective backup, restore and storage controls |
| Transfer history, search and activity | Not started | Not started | Not started | Persistent history, status, filters, retry and cleanup |
| ReZume / continue on another device | Not started | Not started | Not started | Handoff of supported tabs, files, media and work context with consent |
| Shared clipboard | Not started | Not started | Not started | Text first; images/files subject to OS limits and user settings |
| One mouse and keyboard across computers | Not started | Not started | Not started | Low-latency input routing, edge crossing, hotkeys and emergency stop |
| Mouse / keyboard control of Android | Not started | Not started | Not started | Android input/accessibility/ADB restrictions must be respected |
| Move windows between computers | Not started | Not started | Not started | Window discovery, placement, restore and platform-specific limitations |
| Remote computer apps in local windows | Not started | Not started | Not started | App streaming / remote window architecture; not a visual mock |
| Screen sharing / remote screen | Not started | Not started | Not started | Capture consent, encoding, transport, viewer and session stop |
| Extended display / tablet as second screen | Not started | Not started | Not started | Virtual display drivers / platform APIs; capability and driver requirements disclosed |
| Remote control / Deck / gamepad | Not started | Not started | Not started | Input mapping, controller support and permission boundaries |
| Phone calls on computer | Research | Research | Research | Android call-role / companion permissions and OS-specific desktop integration |
| SMS / messages and quick replies | Research | Research | Research | Android default-role / notification permissions; no silent message access |
| Notifications and notification actions | Research | Research | Research | Explicit notification listener permission and per-app controls |
| Unlock phone from computer | Research | Research | Research | Security-sensitive; only supported OS-approved authentication flows |
| Camera sharing / phone camera as webcam | Not started | Not started | Not started | Camera permission, stream transport and virtual-camera integration |
| Microphone sharing | Not started | Not started | Not started | Explicit capture consent, routing and mute indicator |
| Sound / media / now-playing controls | Not started | Not started | Not started | Playback metadata, control and audio transport where supported |
| Wake-on-LAN | Not started | Not started | Not started | Network interface support, configuration and user-controlled wake |
| Browser peer / every page | Not started | Not started | Not started | Browser companion is a future extension; do not assume it is part of the first desktop/mobile release |
| Plugins / extensions / themes / custom arrangement | Not started | Not started | Not started | Permissioned plugin model, signed packages, settings and consistent UI |
| AirPlay receiver | Research | Research | Research | Separate protocol / licensing / compatibility assessment before implementation |
| Speed engine / parallel transfer / low-latency input | Not started | Not started | Not started | Benchmarked protocol, congestion handling and platform-aware acceleration |
| Portable / professional editions and advanced system integration | Research | Research | Research | Product-tier decision and privileged-operation security review required |

## Cross-platform behavior requirements

1. Keep the feature information architecture consistent across Android, macOS and Windows.
2. Keep the futuristic DTD design (dark navy, cyan accents, glass-like surfaces, restrained motion) separate from feature logic.
3. Show a capability as available only after the native platform adapter reports support and the required permission is granted.
4. Where an OS does not support a TwinDesk capability, show a clear explanation and an alternative only if one genuinely works.
5. Use native OS integrations for discovery, input, screen capture, calls, notifications, camera, audio, virtual display and Wake-on-LAN.
6. Keep local-first operation: no mandatory account, cloud relay, telemetry or remote AI service. Any optional network path must be explicitly designed and approved.
7. Security baseline: mutual authentication, explicit trust approval, encrypted sessions, least-privilege permissions, revocation, integrity verification and safe update signing.
8. Build real automated tests and hardware tests for each capability. UI tests alone do not establish feature parity.

## Recommended implementation sequence

- **Phase 0 — Baseline and license:** preserve current branches and changes; map each TwinDesk feature to DTD modules and platform APIs; document GPL-3.0 obligations before considering any source reuse.
- **Phase 1 — Secure connectivity:** protocol and threat model, QR pairing, mutual approval, trusted-peer storage, native discovery on Android/macOS/Windows, encrypted session and reconnect.
- **Phase 2 — Core sharing:** Flick, real file transfer, folder access, resume, integrity verification, history and clipboard.
- **Phase 3 — Cross-device control:** mouse/keyboard, window movement, screen sharing, remote control, gamepad and extended display.
- **Phase 4 — Phone companion:** notifications, messages, calls, photos, camera, microphone, media, sound and Wake-on-LAN where supported.
- **Phase 5 — Power features:** Mesh, ReZume, plugins, customization, browser peer and AirPlay assessment.
- **Phase 6 — Release hardening:** accessibility, localization, performance, permissions, signed installers, upgrade/rollback and real-device QA.

## GPL-3.0 source-reuse gate

TwinDesk's repository identifies GPL-3.0 as its license. Before copying, adapting or linking any TwinDesk source into DTD:

- Review the exact source file's copyright and license notices and any third-party dependencies.
- Determine whether the intended use creates a derivative/combined work and what corresponding-source, notice, license and distribution obligations apply.
- Confirm compatibility with DTD's intended distribution model and all bundled dependencies.
- Keep provenance and modifications documented.
- Do not copy source code until this review is complete. Independent implementations based on observed behavior and documented protocols should also avoid copying protected expression.

## Definition of done

A feature is complete only when its native implementation, permission flow, failure handling, security checks, UI integration, automated tests and relevant real-device tests pass on each platform claimed as supported. The DTD UI may look futuristic, but feature behavior must remain complete and truthful.
