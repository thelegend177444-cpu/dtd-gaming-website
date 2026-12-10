# DTD LINK for macOS

Target: macOS 13+ (initial target; verify deployment target before release).

Planned stack:
- Swift 5+
- SwiftUI
- Network.framework for local TCP connections and discovery
- CryptoKit for cryptographic primitives
- Keychain for paired-device secrets

First implementation tasks:
1. Create the SwiftUI app shell and navigation.
2. Add a pairing screen with a short-lived QR challenge.
3. Implement authenticated encrypted transport.
4. Add a user-selected file sender and receiver.
5. Add connection state and transfer progress UI.

No release binary is included yet. Build and test on a real Mac before publishing an installer.
