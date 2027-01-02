# Architecture
- Desktop shell: Tauri 2 + Rust native host.
- Android companion: Kotlin native host with a shared WebView UI and Android Wi-Fi Direct peer discovery foundation.
- UI: Vite frontend shared by the Tauri desktop app and Android WebView; visual redesign must not alter or remove functional capabilities.
- Targets: Android, macOS Apple Silicon, macOS Intel and Windows x64.
- Local connectivity: Android Wi-Fi Direct; planned native macOS peer-to-peer (Apple Multipeer Connectivity / AWDL) and Windows Wi-Fi Direct adapters. The discovery and transport APIs are platform-specific behind one shared device/session model.
- Security roadmap: device identity, QR pairing, mutual trust approval, encrypted authenticated sessions, revocation, secure reconnect and signed updates.
- Transfer roadmap: user-approved file/folder grants, encrypted chunked transfer, resume, integrity verification, history and explicit cancellation.
- Security: no public listener or internet relay; no inbound file writes without user approval; no broad filesystem access by default; no remote shell execution.
- Feature parity: see [TWINDESK-PARITY-ROADMAP.md](TWINDESK-PARITY-ROADMAP.md) for the full TwinDesk feature inventory and platform-by-platform requirements.
- AI: optional on-device runtime only; hardware-aware model selection and opt-out required. No remote AI API or cloud service.

Network services and file transfer remain disabled until the threat model, security review, authenticated transport and cross-platform integration tests pass. A feature is complete only after native implementation and real-device validation; UI placeholders do not count.
