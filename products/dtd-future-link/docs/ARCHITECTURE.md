# Architecture
- Desktop shell: Tauri 2 + Rust native host.
- UI: Vite frontend; no cloud backend.
- Targets: macOS Apple Silicon, macOS Intel and Windows x64.
- Local protocol roadmap: mDNS/DNS-SD discovery, QR pairing, mutual device trust, TLS 1.3 with pinned identities, resumable chunked file transfer and local transfer history.
- Security: no public listener or internet relay; no inbound file writes without user approval; no broad filesystem access by default; no remote shell execution.
- Android: Kotlin companion app in a later phase, with runtime permissions and OS capability checks.
- AI: optional on-device runtime only; hardware-aware model selection and opt-out required.
Network services remain disabled until a threat model, security review and cross-platform integration tests pass.
