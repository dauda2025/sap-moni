# Deploy Sap Moni to Vercel

The `landing/` folder is a static site:

- `landing/index.html` — Sap Moni landing page
- `landing/app/` — the compiled Flutter **web app** (served at `/app/`), so Sap Moni
  runs on any phone browser without installation.

The GitHub repo is `https://github.com/dauda2025/sap-moni` (branch `main`).

## Steps

1. https://vercel.com/new → **Import Git Repository** → `dauda2025/sap-moni`.
2. Configure Project:
   - **Root Directory:** `landing` (click "Edit" next to Root Directory)
   - **Framework Preset:** Other
   - Build Command / Output Directory: leave empty (static files are served as-is).
3. **Deploy**. You get a URL like `https://sap-moni.vercel.app`.

Open that URL on your phone:

- Tap **Open Sap Moni** → uses the app in the browser.
- Browser menu → **Add to Home screen** for an app-like icon.

## Updating

- Web app change: `flutter build web --release --base-href /app/`, copy
  `build/web` to `landing/app` (delete `landing/app/canvaskit` first), commit, push.
  Vercel redeploys automatically.
- Landing page change: edit `landing/index.html`, commit, push.

## The Android APK

`SapMoni.apk` (signed release) is built locally at
`build\app\outputs\flutter-apk\app-release.apk` and is intentionally **not** in
the repo (GitHub pushes of the 55 MB file time out on this connection; the
keystore and `key.properties` are gitignored too). Install it on a phone via
USB or by serving the folder from the PC, e.g. `npx serve` inside `landing/`
after copying the APK there, then opening `http://<PC-IP>:3000/SapMoni.apk`
on the phone (same Wi-Fi).
