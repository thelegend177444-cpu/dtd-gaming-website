# DTD FUTURE LINK
A Quality Product of DTD Gaming · DTD Group.

## Connection architecture
- Local-first and cloud-free. No cloud relay, remote AI API or account service.
- Android companion uses the native Android Wi-Fi Direct (Wi-Fi P2P) API for nearby peer discovery. It does not require the devices to join the same router.
- Windows desktop support will use the Windows Wi-Fi Direct APIs.
- macOS does not expose the same Windows/Android Wi-Fi Direct API. The Mac companion will use Apple's native peer-to-peer connectivity (Multipeer Connectivity / AWDL) for a direct local link. This is direct device-to-device communication, but it is not branded as Wi-Fi Direct by Apple.
- The current milestone is discovery only on Android. Secure pairing, desktop peer adapters, encrypted sessions and file transfer are not complete or hardware-validated.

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
