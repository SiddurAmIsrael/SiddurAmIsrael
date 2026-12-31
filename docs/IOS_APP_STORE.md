# Publishing Siddur Am Israel to the Apple App Store (from Windows)

You are on Windows, and Apple's build/upload toolchain (Xcode) runs only on macOS.
This project therefore ships through **Codemagic**, a cloud CI that builds on macOS
machines, signs the app, and uploads it to App Store Connect — no Mac required.

The pipeline is defined in [`codemagic.yaml`](../codemagic.yaml).

---

## Prerequisites

- [x] Apple Developer Program membership (paid, $99/yr) — you have this.
- [x] Code hosted on GitHub (`github.com/SiddurAmIsrael/SiddurAmIsrael`).
- [x] App icon at `assets/images/app_icon.png` (1024×1024, opaque PNG) — rendered from `assets/images/app_icon.svg`.
- [ ] Screenshots (generated later from the running app — see the final section).

---

## One-time setup

### 1. Decide & lock the Bundle ID

The bundle identifier is **permanent** once registered and must be identical in three places:
- `codemagic.yaml` → `BUNDLE_ID` and `ios_signing.bundle_identifier`
- the App ID you register in the Apple Developer portal
- the app record in App Store Connect

Default in this repo: **`com.sidduramisrael.app`**. Change it everywhere if you prefer
another (e.g. `com.igintech.smartsiddur`). It does not need to match a domain you own.

### 2. Register the App ID

Apple Developer portal → <https://developer.apple.com/account> → **Certificates, IDs & Profiles**
→ **Identifiers** → **+** → **App IDs** → **App** →
- Description: `Siddur Am Israel`
- Bundle ID: **Explicit** → `com.sidduramisrael.app`
- Capabilities: leave all **off**; only the [widget](#home-screen-widget) needs one.

> Codemagic can also auto-create this for you (`--create` flag in the signing step),
> but creating it manually first is clearer.

### 3. Create an App Store Connect API key

App Store Connect → <https://appstoreconnect.apple.com> → **Users and Access** →
**Integrations** tab → **App Store Connect API** → **+** →
- Access: **App Manager** (or Admin)
- **Generate**, then **Download** the `.p8` file (you can only download it once).
- Note the **Issuer ID** (top of the page) and the **Key ID** (next to your key).

### 4. Create the app record

App Store Connect → **Apps** → **+** → **New App** →
- Platform: **iOS**
- Name: `Siddur Am Israel` (must be unique across the whole App Store — adjust if taken)
- Primary language: **Hebrew**
- Bundle ID: select `com.sidduramisrael.app`
- SKU: any internal string, e.g. `smart-siddur-001`
- User access: Full Access

### 5. Connect Codemagic

1. Sign up at <https://codemagic.io> with your GitHub account.
2. **Add application** → pick `SiddurAmIsrael/SiddurAmIsrael` → framework **Flutter**.
   Codemagic detects `codemagic.yaml` automatically.
3. Codemagic → **Teams/User settings → Integrations → App Store Connect → Connect**:
   - Name the integration **exactly** `SmartSiddur_ASC` (the YAML references this name).
   - Paste the **Issuer ID** and **Key ID**, upload the **`.p8`** file.

### 6. Push the deployment config

The icon (`assets/images/app_icon.png`) and all CI config are already in the repo on the
`feature/ios-app-store-deployment` branch. Merge it to `main` (or your release branch)
and push so Codemagic can build it:

```powershell
git push -u origin feature/ios-app-store-deployment
# then open a PR and merge to main, or merge locally
```

---

## Build & upload

1. Codemagic → your app → **Start new build** → workflow **iOS — App Store** → **Start**.
2. The pipeline generates the iOS project, sets the bundle ID / Hebrew localization,
   adds the privacy manifest, generates icons & code, runs analyze + tests, signs,
   builds the `.ipa`, and uploads it to **TestFlight**.
3. First upload reaches App Store Connect → **TestFlight** after ~10–30 min of processing.

---

## Finish the store listing & submit for review

In App Store Connect → your app → **App Store** tab:

1. **Screenshots** — the app is **iPhone-only** (`TARGETED_DEVICE_FAMILY = "1"`), so
   you only need the **iPhone 6.9" (1320×2868)** set; Apple scales it for smaller
   iPhones. **No iPad screenshots required.** Must be RGB with **no alpha channel**.
2. **Description, keywords, support URL, marketing info** (Hebrew + optionally English).
3. **App Privacy** → answer the questionnaire: **"Data Not Collected"** (matches the
   privacy manifest). No tracking.
4. **Age rating** questionnaire.
5. **Pricing** → Free (or your choice).
6. Under **Build**, select the build that came from TestFlight.
7. **Add for Review** → **Submit**.

Apple review typically takes 24–48 hours.

---

## Home-screen widget

The widget is a separate extension that shares data with the app through an App Group.
Apple requires both to be registered once. This is already done for this app; the steps are
kept for a new account. With `ENABLE_IOS_WIDGET: "false"` the builds leave the widget out.

1. Developer portal → **Identifiers** → **+** → **App Groups** →
   `group.com.sidduramisrael.app`.
2. **Identifiers** → `com.sidduramisrael.app` → turn on **App Groups** → **Configure** →
   choose the group → **Save**.
3. **Identifiers** → **+** → **App IDs** → **App** → bundle ID
   `com.sidduramisrael.app.ZmanimWidget`, with **App Groups** on and the same group.
4. **Profiles** → delete the App Store profile of `com.sidduramisrael.app`, so that
   Codemagic creates a new one that includes the group.
5. Keep `ENABLE_IOS_WIDGET: "true"` in the iOS workflows of `codemagic.yaml`.

---

## Updating the app later

1. Bump the version in `pubspec.yaml` (e.g. `version: 1.0.1+2`).
2. `git commit` + `git push`.
3. Start a new Codemagic build. The build number auto-increments (`$PROJECT_BUILD_NUMBER`).
4. In App Store Connect, create a new version, select the new build, submit.

---

## Notes / troubleshooting

- **`flutter: 3.50.4` not found** → change it to `stable` in `codemagic.yaml`.
- **Bundle ID mismatch errors** → ensure `BUNDLE_ID` in `codemagic.yaml`, the
  `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj`, the App ID,
  and the App Store Connect record all match (`com.sidduramisrael.app`).
- **`ITMS-91053` (missing API declaration) email** → the privacy manifest
  (`ios/Runner/PrivacyInfo.xcprivacy`) already covers UserDefaults; add any new
  required-reason API there if a new plugin needs one.
- **Build minutes** → the `Static analysis & tests` step is the slowest; remove it from
  `codemagic.yaml` once you trust the pipeline, to conserve free-tier minutes.
- The `ios/` project is **committed** in the repo. Bundle id, app name, the localized
  home-screen name (one `.lproj` folder per language), and the privacy manifest are configured in
  `ios/` + wired in by `ci/configure_ios.rb` at build time.
- **App name**: home-screen label is localized — `Siddur Am Israel` (English / default)
  and `סידור עם ישראל` (Hebrew devices). Set both names again per-language in the App
  Store **listing** (App Store Connect → your app → add Hebrew + English localizations).
