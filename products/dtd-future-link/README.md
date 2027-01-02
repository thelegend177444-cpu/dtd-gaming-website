# DTD FUTURE LINK
A Quality Product of DTD Gaming · DTD Group.

## TwinDesk feature parity
The complete functional target and verified implementation status are tracked in [docs/TWINDESK-PARITY-ROADMAP.md](docs/TWINDESK-PARITY-ROADMAP.md). The upstream-to-DTD module mapping and staged porting gates are in [docs/TWINDESK-SOURCE-MAP.md](docs/TWINDESK-SOURCE-MAP.md). The proposed security handshake and transport design are in [docs/PAIRING-AND-TRANSPORT-DESIGN.md](docs/PAIRING-AND-TRANSPORT-DESIGN.md). TwinDesk is the feature reference; the futuristic DTD UI must not remove or simplify its capabilities. These documents are requirements/design only, not a claim that the listed features are already implemented.

## Connection architecture
- Local-first and cloud-free. No cloud relay, remote AI API or account service.
- Android companion uses the native Android Wi-Fi Direct (Wi-Fi P2P) API for nearby peer discovery. It does not require the devices to join the same router.
- Windows desktop support will use the Windows Wi-Fi Direct APIs.
- macOS does not expose the same Windows/Android Wi-Fi Direct API. The Mac companion will use Apple's native peer-to-peer connectivity (Multipeer Connectivity / AWDL) for a direct local link. This is direct device-to-device communication, but it is not branded as Wi-Fi Direct by Apple.
- The premium dashboard, transfer queue UI, device manager and settings are shared across the Tauri desktop frontend and Android WebView. Android retains native Wi-Fi Direct peer discovery through a small WebView bridge.
- Native identity foundation: the desktop app creates a stable P-256 signing identity in the OS credential store (macOS Keychain / Windows Credential Manager through `keyring`); Android creates a P-256 key in Android Keystore. Both expose a SHA-256-derived device fingerprint and challenge-signing primitives. Private keys are not exposed to the WebView/UI.
- The desktop app exposes commands to create/read its identity, sign a 32–256 byte challenge and verify a peer signature. Android exposes matching identity and signing bridge methods. This is cryptographic groundwork only: a full authenticated pairing exchange, explicit trust approval and trusted-peer persistence are not yet wired to a transport.
- This milestone does not complete Mac/Windows peer discovery adapters, mutual pairing, encrypted sessions, automatic reconnection or actual file transfer. The UI intentionally does not fake transfer progress or mark a device trusted.

## Android
Requirements: JDK 17, Android SDK 35, Gradle 8.9+.
Open `android/` in Android Studio, or run:
```sh
gradle assembleDebug
```
Install the debug APK on two Wi-Fi Direct-capable Android devices to test peer discovery. Wi-Fi must be enabled and the app needs the nearby-devices permission (or location permission on older Android versions).

## Desktop
Tauri 2 shell for macOS and Windows.
Requirements: Node.js 20+, Rust stable and platform-specific Tauri prerequisites.
```sh
npm install
npm run tauri dev
npm run tauri build
```
Desktop direct-connect adapters are still under development; the current desktop shell must not be treated as a working Wi-Fi Direct peer.

## Security gates before file transfer
1. QR-based pairing with explicit approval on both devices.
2. Mutual device identity verification.
3. Encrypted authenticated local transport.
4. User-selected files only, resumable transfer and integrity verification.
5. Permission and disconnect tests on real devices.

No file service is exposed until these gates pass.

## Version updates and product credit
- Every public release must use a monotonically increasing app version and publish matching release notes and platform-specific installers.
- The desktop app should check the DTD website's version manifest on launch and on demand, then show a clear **New version available** notice with the latest version, feature highlights, and an Update action. Downloads must come from a verified, signed release; do not install unsigned or mismatched packages.
- Android should show the same update notice and release notes, then direct the user to the official DTD website APK download and Android's normal package-installer confirmation. Android installation is user-approved; do not silently sideload.
- Keep the website's Software Hub and the app's version manifest in sync with each release. Never announce an update until the matching installer is published and verified.
- Display the product credit in the app UI (About/footer): **A quality product of DTD Group**.
- Desktop auto-update requires signed updater artifacts and platform-specific validation. Android update delivery follows Android package signing/version rules.
