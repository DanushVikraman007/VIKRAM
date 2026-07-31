# Portfolio Studio

A Flutter shell around `danushvikraman`'s portfolio website. The website is unchanged and does the actual editing/theming/résumé work; this app is the project manager, local server, and native chrome around it. Full reasoning: `PORTFOLIO_STUDIO_ARCHITECTURE.md`.

**This is a Phase 0–2 slice** (per the architecture doc's roadmap, §11): Dashboard, the local-server/WebView rendering engine, the Editor shell, plus Assets, Version History, and a Custom Domain Settings field. Multi-template Résumé Studio, multi-target publishing beyond GitHub, theme presets, and the Plugin System are Phase 3+ and not built yet. Nothing here has been compiled or run — it was written without a Flutter SDK available, so **step 0 below matters**.

## Setup

### 0. Prerequisites
Install the Flutter SDK (`flutter --version` should work in your terminal) and, per platform:
- **Windows**: Visual Studio 2022 with the "Desktop development with C++" workload.
- **macOS**: Xcode + `xcode-select --install`.
- **Linux**: `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`.
- **Android**: Android Studio + an SDK/emulator.
- **iOS**: Xcode + a simulator or a signed device.

Run `flutter doctor` and resolve anything it flags before continuing.

### 1. Add platform folders
This project was handed to you as `pubspec.yaml` + `lib/` + `test/` only — no `android/`, `ios/`, `windows/`, `linux/`, `macos/` folders, since generating those correctly needs the Flutter toolchain itself. From inside this `portfolio_studio/` directory (ideally after `git init && git add -A && git commit` so you can review the diff):

```bash
flutter create --platforms=windows,linux,macos,android,ios --org com.yourname .
```

This is Flutter's standard "add platform support to an existing project" mode — it fills in the missing platform folders without touching the `pubspec.yaml`/`lib/` already here. If it ever prompts about overwriting `pubspec.yaml`, say **no** and re-run with `--platforms=` only (it shouldn't need to touch it).

### 2. Add the third-party packages
`pubspec.yaml` intentionally ships without pinned versions for these — this was written without pub.dev access, and a guessed version number would be worse than none. Run:

```bash
flutter pub add flutter_riverpod path path_provider file_picker shelf shelf_static http
flutter pub add webview_flutter webview_flutter_android webview_flutter_wkwebview
```

Then, per the architecture doc §14.2, evaluate Windows/Linux WebView support (this is a genuine open question in the current Flutter ecosystem, not settled by this codebase):

```bash
flutter pub add webview_all webview_all_windows webview_all_linux webview_all_web
```

If that doesn't work well on your machine, `flutter_inappwebview` is the documented fallback (architecture doc §13) — swapping it in only touches `lib/data/webview/rendering_host_impl.dart`, by design.

### 3. Get and run
```bash
flutter pub get
flutter run -d macos      # or windows / linux / chrome is NOT supported (no web target) / a device id for android|ios
```

## Try it

On first launch, click **Create Project** (no email field — see `lib/presentation/dashboard/widgets/create_project_dialog.dart`) to scaffold a new portfolio from the bundled reference site, or **Open Project** and point it at the sibling `sample_project/` folder included alongside this one — that's the actual analyzed portfolio, already laid out in the project structure from architecture doc §5.2.

Once open, the Editor screen embeds the real site. The ✎ / ⌘ / Publish / Export buttons in the app bar simulate clicks on the site's own existing buttons (`lib/data/publish_targets/site_publish_bridge.dart`) — they don't reimplement anything. The **⋮ More** menu opens three native-only screens: **Assets** (import/browse/delete files under `website/assets/`), **Version History** (snapshots, diff-against-current, restore — auto-snapshots before every publish too), and **Settings** (Custom Domain → `website/CNAME`).

## What to verify first (architecture doc §14 has the full list)

- **WebView package on Windows/Linux** (§14.2) — the ecosystem is genuinely fragmented; `lib/data/webview/rendering_host_impl.dart` is the one file to touch if you switch packages.
- **HTML5 drag-and-drop on a real touch device** (§14.5) — the site's admin console reorder uses native HTML5 DnD, which is known to be unreliable on mobile WebViews. The site already has an up/down-button fallback if this turns out to be a problem.
- **Download/blob-URL handling** for the résumé PDF, `.tex`, and `resume.json` exports — behavior varies by WebView engine and platform.

## Project structure

```
lib/
  domain/        pure Dart — entities, repository interfaces, use-cases, services (json_diff_engine)
  data/          concrete implementations (filesystem, local server, webview, publish)
  presentation/  Dashboard, Editor, Assets, History, Settings screens + controllers
  app/           DI wiring (di.dart) + the app's own MaterialApp shell (app.dart)
assets/reference_website/   the bundled starter site, copied into every new project
test/domain/     real, IO-free unit tests (PortfolioProject round-trip, JsonDiffEngine)
```

## Not built yet (see architecture doc §11–§12 for the full phased plan)

The 5-template Résumé Studio, Cloudflare/Netlify/Vercel status, custom theme presets, SEO/Analytics Settings fields, and the Plugin System. Each has a clearly scoped design already written in `PORTFOLIO_STUDIO_ARCHITECTURE.md` §7 — building any of them means adding a new `presentation/<module>/` folder plus whatever `domain/usecases` and `data/` classes it needs, following the same pattern as `assets/`, `history/`, and `settings/` here.
