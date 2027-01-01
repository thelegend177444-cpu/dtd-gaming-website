# DTD FUTURE LINK — Video-Matched UI Direction

The user-provided 28.5-second motion-graphics video is the visual reference for DTD FUTURE LINK. Reproduce its overall visual language and motion grammar in the product UI while keeping all product behavior and feature scope native to DTD.

## Visual language from the reference
- Near-black, high-contrast command-centre canvas.
- Cyan / teal luminous technical lines and rings, with golden-yellow highlights.
- Layered HUD panels, fine grid lines, tiny labels, diagnostic readouts and waveform-like detail.
- Central radar / energy-ring motif, scanning sweep, orbital motion and a globe / network visualization where it communicates real device state.
- Cinematic depth, parallax, controlled camera-like transitions and restrained glow.
- Dense technical information hierarchy rather than rounded consumer-app cards.
- Responsive composition for desktop and mobile; preserve legibility and touch targets.

## Product adaptation
- The video is a visual reference, not a source of functionality, fake telemetry, copy, logos, credits or music.
- Replace the video's generic data with actual DTD device state, real transfer state, permission state and feature status.
- Do not display fabricated device counts, IPs, network strength, speeds, transfer percentages, geographic location or "connected" states.
- If a native capability is unsupported or not implemented, show a truthful unavailable / permission-required / in-development state.
- Keep the full TwinDesk parity feature inventory and DTD native features. UI redesign must never delete, hide or simplify product capabilities.
- Keep existing accessibility behavior, keyboard navigation, reduced-motion support and mobile layouts.

## Animation grammar
- Radar ring rotation and sweep.
- Slow energy pulse around the DTD core.
- Gentle parallax / depth shifts on panel focus and page transition.
- Scanline / grid ambience kept subtle so text remains readable.
- Real-time activity animation only when backed by real events (discovery, authenticated connection, transfer, clipboard sync, screen stream, etc.).
- Respect `prefers-reduced-motion`; provide a low-motion experience.

## Implementation notes
- The first visual pass is CSS-only and keeps the existing app logic and native bridge unchanged.
- The same stylesheet must be shipped to the Tauri desktop shell and Android WebView assets.
- Future iterations can add richer SVG / Canvas / WebGL visualizations, but they must visualize actual DTD state and must not replace native feature implementations.
- Do not copy the original motion designer's logo, watermark, exact text, music or branded assets.
