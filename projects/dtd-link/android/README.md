# DTD LINK for Android

Target: Android 8+ initially; confirm minimum SDK after testing.

Planned stack:
- Kotlin
- Jetpack Compose
- Android Network APIs for local device communication
- Android Keystore for credentials
- NotificationListenerService for optional notification relay

First implementation tasks:
1. Create the Android app shell and permissions education screens.
2. Implement QR scanning and user-confirmed pairing.
3. Implement encrypted local transport.
4. Add Android share-sheet and file-picker integration.
5. Add notification relay only after the user enables Notification Access.

SMS, call control, notification replies, and screen capture are restricted by Android version, default-app status, manufacturer behavior, and explicit user permissions. They must not be advertised as universally available.
