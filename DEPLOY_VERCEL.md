# Deploy Sap Moni to Vercel (APK download page)

Vercel hosts websites — it cannot install an APK for you, but it can host a
page whose button downloads `SapMoni.apk` to your phone. The static site is
in `landing/` (`index.html` + `SapMoni.apk`). Local git repo is initialized
and committed (branch `master`); the signing key (`android/upload-keystore.jks`)
and `android/key.properties` are gitignored and never pushed.

## 1. Create the GitHub repository (get the Repository URL)

1. Go to https://github.com/new
2. Repository name: `sap-moni` — **do not** tick/README, .gitignore or license
   (the repo must start completely empty, we already have history locally).
3. Create repository. Its URL looks like:
   `https://github.com/YOUR-USERNAME/sap-moni.git`  ← this is the
   "Repository URL" Vercel asks for.

## 2. Push Sap Moni to GitHub

In PowerShell:

```powershell
cd C:\Users\PC\Downloads\icons\sap_moni
git remote add origin https://github.com/YOUR-USERNAME/sap-moni.git
git branch -M main
git push -u origin main
```

The first push opens a GitHub sign-in (browser or credential prompt). The
`landing/SapMoni.apk` (~55 MB) is included — GitHub allows files up to 100 MB.

## 3. Import into Vercel

1. https://vercel.com/new → **Import Git Repository** → paste/select
   `YOUR-USERNAME/sap-moni`.
2. Configure Project:
   - **Root Directory:** `landing`
   - **Framework Preset:** Other
   - Build Command / Output Directory: leave defaults (none / detected).
3. **Deploy**. You get a URL like `https://sap-moni.vercel.app`.

## 4. Install on your phone

1. Open the Vercel URL in your phone browser.
2. Tap **Download Sap Moni for Android** → wait for `SapMoni.apk`.
3. Open the download → **Install** (allow “install via this source” if prompted).
4. Open Sap Moni → tap **Demo Publisher** to try it.

## Alternative: deploy without GitHub (Vercel CLI)

```powershell
cd C:\Users\PC\Downloads\icons\sap_moni\landing
npx vercel --prod
```

Sign in via the browser prompt it opens; no repository URL needed.

## Updating the APK later

Rebuild release, replace `landing/SapMoni.apk`, then:

```powershell
cd C:\Users\PC\Downloads\icons\sap_moni
git add landing/SapMoni.apk
git commit -m "Update Android APK"
git push
```

Vercel redeploys automatically on push.
