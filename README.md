# DTD Gaming — Official App Hub

Static website for the DTD Gaming app portal. Preserves NEXORA Business OS and MIRA AI Assistant and adds directory cards for DTD AI Video Studio and JARVIS AI CLIPS.

## Cloudflare Pages
- Framework preset: None (static HTML)
- Build command: leave empty
- Build output directory: `/` (repository root)
- Production branch: `main`
- No Node build step is required.

`index.html` is the entry point. Static assets are in `img/`; release metadata is in `site-data.json`, `version.json` and `mira-version.json`.

DTD AI Video Studio and JARVIS AI CLIPS download controls remain disabled until public release packages and URLs are ready. Existing NEXORA and MIRA download URLs are retained.

Do not commit `.env` files, API keys, credentials, `node_modules`, build caches or private user data.
