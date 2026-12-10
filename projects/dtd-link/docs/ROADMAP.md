# DTD LINK — Implementation Roadmap

## Milestone 0 — Foundation
- [x] Establish a separate project folder in the DTD website repository.
- [x] Document product scope and platform constraints.
- [ ] Add native app shells and shared protocol.
- [ ] Add CI checks and automated tests.

## Milestone 1 — Secure local pairing
- QR code contains a short-lived pairing challenge, not a permanent secret.
- Both devices show the same short verification code.
- User confirms pairing on both devices.
- Generate and store device credentials securely (Keychain on macOS; Android Keystore on Android).
- Provide revoke/unpair controls.

## Milestone 2 — Core connection
- Discover devices on the same Wi-Fi network.
- Use an authenticated encrypted connection.
- Show online/offline state and reconnect safely.
- Do not assume local network discovery works without platform permissions.

## Milestone 3 — File transfer
- Send and receive user-selected files and photos.
- Show transfer progress, cancel, and retry.
- Use temporary storage and clean up incomplete transfers.
- Never silently browse the phone or Mac filesystem.

## Milestone 4 — Clipboard and device status
- Share text only after a user action or an explicitly enabled setting.
- Show battery level and connection quality where available.
- Avoid continuous clipboard monitoring by default.

## Milestone 5 — Notifications
- Android uses the system Notification Listener permission, granted manually by the user.
- Let the user choose which apps may relay notifications.
- macOS notification display and reply behavior is subject to macOS APIs and permissions.
- Notification replies are not universally supported.

## Milestone 6 — Advanced features
- Screen mirroring: investigate supported Android capture APIs and user-visible capture consent.
- Calls and SMS: support only documented Android APIs, default-handler requirements, carrier/region constraints, and explicit permissions.
- Remote connection: design relay infrastructure, device authentication, rate limits, and end-to-end encryption before enabling it.

## Milestone 7 — Release
- Automated tests on supported Android versions and macOS versions.
- Build and sign installers.
- Publish verified releases and SHA-256 checksums.
- Add update notifications to the DTD website and app.

## Important platform limits
- Android restricts background access, notification reading, SMS/call functions, and screen capture.
- macOS requires user-granted permissions for local network access and certain automation or notification behaviors.
- Wi-Fi Direct support and behavior differ by device and operating-system version.
- Windows support is a later target, not part of the first release.
