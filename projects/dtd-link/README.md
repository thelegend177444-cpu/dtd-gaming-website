# DTD LINK — Current build status

## Implemented in source (Milestone 1A)
- macOS SwiftUI dashboard and local TCP/HTTP receive server on port 45821.
- A temporary six-digit pairing code gates each upload.
- Android Compose dashboard, file picker, and HTTP upload client.
- Android → Mac file transfer over the same Wi-Fi.
- Files are saved to `~/Downloads/DTD LINK Received` on Mac.
- 100 MB per-file limit.

## Important security note
This first transfer milestone is intended for a trusted private Wi-Fi network. The six-digit code is a basic local pairing gate, **not end-to-end encryption**. Do not expose port 45821 to the public internet or use it on untrusted networks. The next security milestone must add a cryptographic challenge-response handshake and TLS before remote transfer or sensitive use.

## Not implemented yet
- QR pairing / automatic discovery.
- Mac → Android transfer.
- Notification relay, clipboard sync, screen mirroring, calls/SMS.
- Internet relay, end-to-end encrypted remote connection.
- Production signing, release installers, and device QA.

## Build
- Android: `cd android && gradle assembleDebug`
- macOS: `cd macos && swift build`

GitHub Actions builds the Android debug APK and compiles the macOS package on each project change.
