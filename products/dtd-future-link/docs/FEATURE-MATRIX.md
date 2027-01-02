# Feature and platform matrix
| Feature | macOS | Windows | Android companion | Status |
|---|---|---|---|---|
| DTD desktop shell | Source | Source | N/A | First milestone |
| Native capability manifest | Tauri command | Tauri command | Tauri + Android bridge | Implemented; status-only, not feature parity |
| Local discovery / QR pairing | Planned | Planned | Planned | Not implemented |
| Encrypted local sessions | Planned | Planned | Planned | Security gate |
| File and folder transfer | Planned | Planned | Planned | Not implemented |
| Photos / videos / backup | Planned | Planned | Planned | Not implemented |
| Clipboard sync | Planned | Planned | Planned | Not implemented |
| Notifications / quick replies | Permission dependent | Permission dependent | Permission dependent | Research |
| SMS / contacts / calls | Platform dependent | Platform dependent | Android roles / permissions | Research |
| Screen mirroring / control | Planned | Planned | MediaProjection / ADB restrictions | Research |
| Local AI | Optional on-device runtime | Optional on-device runtime | Device dependent | Planned |
| Cloud relay / sync | Excluded | Excluded | Excluded | Out of scope |

Android features must respect runtime permissions, default-role requirements, accessibility policy, MediaProjection consent and Play policy. No root access is assumed. Local AI must not send content to remote APIs.


> This short matrix is a high-level summary only. The complete TwinDesk feature-by-feature parity inventory, current verified baseline, platform notes and implementation phases are maintained in [TWINDESK-PARITY-ROADMAP.md](TWINDESK-PARITY-ROADMAP.md). Do not treat planned or visible UI controls as completed features.

> This short matrix is a high-level summary only. The complete TwinDesk feature-by-feature parity inventory, current verified baseline, platform notes and implementation phases are maintained in [TWINDESK-PARITY-ROADMAP.md](TWINDESK-PARITY-ROADMAP.md). Do not treat planned or visible UI controls as completed features.
