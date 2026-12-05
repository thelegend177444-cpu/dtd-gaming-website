# DTD Gaming — Official App Hub

Static website for the DTD Gaming app portal. Preserves NEXORA Business OS and MIRA AI Assistant and adds directory cards for DTD AI Video Studio and JARVIS AI CLIPS.

## Cloudflare Pages deployment

This repository is configured to deploy the static site to the existing Pages project named `dtdgaming` through GitHub Actions and Wrangler. This approach also works with a Cloudflare Pages Direct Upload project, which cannot be converted into a Git-integrated Pages project.

- Production branch: `main`
- Static files: repository root
- Build step: none
- Workflow: `.github/workflows/pages-deployment.yml`
- Workflow stages the required site files into `.pages-output` and deploys that directory.

### Required GitHub Actions secrets

In GitHub, open **Settings → Secrets and variables → Actions → New repository secret** and add:

1. `CLOUDFLARE_API_TOKEN` — create a Cloudflare custom API token with **Account → Cloudflare Pages → Edit** permission.
2. `CLOUDFLARE_ACCOUNT_ID` — copy the Account ID from the Cloudflare dashboard.

Do not paste either secret into chat or commit them to the repository. Once both secrets are added, every push to `main` triggers deployment to `dtdgaming.pages.dev`.

## Site content

`index.html` is the entry point. Static assets are in `img/`; release metadata is in `site-data.json`, `version.json` and `mira-version.json`.

DTD AI Video Studio and JARVIS AI CLIPS download controls remain disabled until public release packages and URLs are ready. Existing NEXORA and MIRA download URLs are retained.

## Local preview

Run `python3 -m http.server 8080` in this folder and open http://localhost:8080/.

Do not commit `.env` files, API keys, credentials, `node_modules`, build caches or private user data.
