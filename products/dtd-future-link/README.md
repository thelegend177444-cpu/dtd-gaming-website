# DTD FUTURE LINK
A Quality Product of DTD Gaming · DTD Group.

## Current milestone
- Tauri 2 desktop shell for macOS and Windows.
- Android companion source (native Kotlin Activity).
- Local UDP discovery prototype on port 39871. Both apps must be on the same Wi-Fi/LAN.
- Discovery only: no pairing, authentication, encrypted session or file transfer yet. Discovery does not grant access to files.

## Desktop
Requirements: Node.js 20+, Rust stable and Tauri 2 platform prerequisites.
```sh
npm install
npm run tauri dev
npm run tauri build
```

## Android
Open `android/` in Android Studio (JDK 17, Android SDK 35, Gradle 8.9+). Build the debug APK from Android Studio or run `gradle assembleDebug` with a compatible Gradle installation.

## Local-only security requirements
No cloud relay, cloud sync, analytics endpoint or remote AI API. Next milestones: QR pairing, mutual device authentication, encrypted local transport, then user-approved resumable file transfer. Do not expose file services before the security gate passes.
