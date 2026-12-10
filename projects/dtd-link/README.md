# DTD LINK

**Connect Everything. Seamlessly.**  
A DTD Group cross-device companion for Android and macOS, with Windows planned later.

> This is the initial source-code foundation and implementation plan. It is not yet a finished or installable app. No Phone Link or Samsung Flow proprietary source code is copied.

## Project goals

- Pair an Android phone with a Mac using a QR-based, user-approved pairing flow.
- Transfer files and photos over the local network.
- Share clipboard text with explicit user action.
- Display phone battery and connection status.
- Add notification relay, screen mirroring, and call/SMS integration only where platform APIs and user permissions allow.
- Design for secure remote connections as a later milestone.

## Repository layout

- `macos/` — native macOS SwiftUI app foundation.
- `android/` — Android app foundation (Kotlin).
- `docs/ROADMAP.md` — milestones, permissions, security and platform limits.

## Current status

**Milestone 0 — project foundation:** source layout and platform implementation notes.

The macOS and Android apps still need implementation, device testing, signing, and release builds. The user's Mac was last reported offline, so native builds cannot be verified on that Mac yet.

## Development principles

1. Pair devices only after a user confirms the pairing code.
2. Never expose file transfer or remote actions to an unpaired device.
3. Use encrypted transport for pairing and data exchange.
4. Ask for Android notification, nearby-device, and other permissions only when the related feature is enabled.
5. Keep the app useful when optional permissions are declined.

## Branding

**A quality product of DTD Group**
