# DTD FUTURE LINK
A Quality Product of DTD Gaming · DTD Group.

This source drop establishes a Tauri 2 desktop shell for macOS and Windows, DTD branding, architecture and feature roadmap. It is an early development build, not a complete phone-link product. Pairing, discovery, encrypted networking, file transfer, notifications, SMS/calls, screen mirroring and local AI remain unimplemented and must be tested before production release.

## Run
Requirements: Node.js 20+, Rust stable and Tauri 2 platform prerequisites.
```sh
npm install
npm run tauri dev
npm run tauri build
```

Approved product direction: local Wi-Fi / USB only; no cloud relay, cloud sync, analytics endpoint or remote AI API. Network services must require explicit consent, mutual authentication, encrypted transport and user-approved file destinations.
