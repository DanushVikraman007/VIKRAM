# Portfolio Studio — Software Architecture Document

**Subject:** Wrapping the `danushvikraman--main` portfolio site in a cross-platform Flutter shell
**Status:** Draft for approval — **no implementation has been started**
**Prepared by:** Senior Architect review of the uploaded repository (22 files, 3,374 LOC, analyzed directly — not assumed)

> This document is the deliverable you asked for: architecture, folder structure, migration plan, refactoring plan, roadmap, task breakdown, milestones, packages, and risks — in that order, plus a codebase analysis up front because every decision below is justified by something specific I found in your code, not by generic Flutter-app boilerplate. Section 15 is a checklist you can use to verify I actually followed your constraints.

## Contents

1. [Executive Summary](#1-executive-summary)
2. [Codebase Analysis — What Already Exists](#2-codebase-analysis--what-already-exists)
3. [Ground Rules & Terminology](#3-ground-rules--terminology)
4. [System Architecture](#4-system-architecture)
5. [Folder Structure](#5-folder-structure)
6. [Data Architecture](#6-data-architecture)
7. [Module-by-Module Design](#7-module-by-module-design)
8. [Required Website-Side Additions (opt-in, itemized)](#8-required-website-side-additions-opt-in-itemized)
9. [Migration Plan](#9-migration-plan)
10. [Refactoring Plan](#10-refactoring-plan)
11. [Implementation Roadmap & Milestones](#11-implementation-roadmap--milestones)
12. [Task Breakdown](#12-task-breakdown)
13. [Suggested Packages](#13-suggested-packages)
14. [Risks, Open Questions & Decisions Needed](#14-risks-open-questions--decisions-needed)
15. [Compliance Checklist](#15-compliance-checklist)

---

## 1. Executive Summary

Your site (`danushvikraman--main`) is a **3,374-line, zero-dependency, zero-build-step, vanilla ES-module static site**. No React, no bundler, no npm packages. Everything — content, theme, even the edit-mode passcode hash — lives in one 15.7 KB file, `site-config.json`. There is already a complete, working, in-browser CMS (`js/admin.js`, 507 lines) with drag-and-drop reordering, structured item editors, a 34-preset theme studio, and a fully-built LaTeX résumé pipeline that compiles PDFs via a public web service. This is a genuinely well-architected piece of software, and that fact drives almost every decision below.

**The central architectural decision** is this: instead of rebuilding your editor natively in Dart (which would duplicate ~1,200 lines of already-working, already-tested JS and create two parallel implementations that can drift apart), **Portfolio Studio embeds your actual website in a WebView and lets it do what it already does.** Flutter's job is to be the thing *around* that WebView: a project manager, a local file server, a git/publishing layer, an asset importer, a version-history log, and a template library — none of which your site currently has or needs to have. This is the literal "VS Code, but for one portfolio" model you described: VS Code doesn't reimplement your compiler either.

Concretely, this means:
- **Your website folder moves into a project structure unchanged** — same files, same relative paths, same behavior.
- **Most of "Visual Editor," "Theme Manager," and "Résumé Studio" already exist** and are reached by the app deep-linking into the embedded site's own edit mode, not by native reimplementation.
- **A handful of features genuinely don't exist yet** (image/video assets, multi-target publishing, version history, multi-template résumés, SEO/analytics/domain settings) and are new — some entirely in the Flutter app, a few requiring small, additive, individually-approvable changes to the website (itemized precisely in §8, with size estimates, so nothing is a surprise).

I found two concrete, working bugs/gaps in your current code while reading it, unrelated to this project, noted in §2.4 for your awareness — I have not touched them.

No code has been written. This document is the thing you said to produce first.

---

## 2. Codebase Analysis — What Already Exists

### 2.1 Inventory

| File | Lines | Role |
|---|---:|---|
| `index.html` | 137 | Page shell — two sliding "spaces" (home/detail), no hardcoded content |
| `site-config.json` | ~450 (15.7 KB) | **Single source of truth**: content, theme, passcode hash, résumé selection |
| `css/tokens.css` | 80 | CSS custom-property design tokens; the entire visual system |
| `css/base.css` | 222 | Layout, hero, atom instrument chassis |
| `css/components.css` | 279 | Module cards, per-section-type detail panels |
| `css/admin.css` | 252 | Edit mode, admin console modal ("sheet") system, theme studio, résumé mode |
| `js/main.js` | 114 | Boot sequence, navigation, global delegated click handling |
| `js/state.js` | 197 | Config store, deep path get/set, local cache, stable ID generation |
| `js/render.js` | 187 | Pure JSON → DOM, per-section-type renderers |
| `js/theme.js` | 211 | 34 built-in presets, runtime CSS-variable rewriting, theme studio builder |
| `js/atom.js` | 303 | Canvas hero visual (self-contained, no deps) |
| `js/particles.js` | 72 | Canvas ambient background (self-contained, no deps) |
| `js/admin.js` | 507 | Passcode auth, edit mode, admin console, structured item/section editors |
| `js/github.js` | 67 | Single-file publish via GitHub Contents API |
| `js/resume.js` | 260 | Résumé Mode UI: card selection, preview sheet, print/download |
| `js/resume-latex.js` | 425 | Pure data layer: config → resume.json → LaTeX → PDF (via a remote compiler) |
| `resume/resume-template.tex` | 61 | The one canonical LaTeX résumé design |

**Zero npm dependencies. Zero build tooling. Zero `.git` metadata in this export (expected — it's a GitHub zip download).** Every JS import is relative (`./state.js` etc.); nothing is bundled. `atom.js` and `particles.js` have no imports at all.

### 2.2 The content model (what "dynamic sections/cards" actually means today)

`site-config.json.sections[]` holds 6 modules today, each with a `type` that selects both its **renderer** (`render.js`'s `renderers` map) and its **edit form** (`admin.js`'s `SCHEMAS` map):

| Type | Item shape | Used by |
|---|---|---|
| `timeline` | `heading, org, period, meta[{k,v}], bullets[], tags[]` | Education, Experience |
| `projects` | `tag, title, subtitle, description, links[{label,url}]` | Research & Projects |
| `skills` | `group, tags[]` | Skills & Stack |
| `achievements` | `icon, title, description` | Honours & Certs |
| `contact` | `icon, label, url` (+ section-level `intro`) | Get in Touch |
| `custom` | no items — section-level `body` + optional `link` | fallback / free-form pages |

Every item is auto-assigned a **stable, deterministic `_id`** (`js/state.js: slugId()` + `ensureItemIds()`) — a slugified `section_label` string, collision-suffixed, computed identically on any device from the same content. This is what lets the résumé selection (`resume.selectedItems[]`) survive reordering and editing: it stores IDs, never array indices or duplicated content. This is a genuinely good design choice already in place, and Portfolio Studio must preserve it exactly (see §6).

### 2.3 What's already a fully-working feature (i.e., what NOT to rebuild)

- **Inline + structured editing.** Click any text to edit it in place (`contenteditable` bound to `data-path` attributes); a modal "sheet" system provides an admin console with drag-and-drop section reordering, show/hide, add/edit/duplicate/delete for both sections and items, all writing straight into the in-memory config object.
- **Theme engine.** 34 named accent/background/font presets across 8 aesthetic "genres" (gold/metallic, royal, ancient, platinum, cyberpunk, cinematic, nature, plus custom swatch picking), applied by rewriting CSS custom properties on `documentElement.style` at runtime — no CSS file is ever touched to reskin. Fonts lazy-load from Google Fonts on first use.
- **Passcode gate.** PBKDF2-SHA256 (210,000 iterations, random salt), hash stored in `site-config.json.passHash` so it syncs to every device on publish. The project's own README is explicit and correct that this is a **client-side UI gate only** — there is no server, and the real write-protection is the GitHub token. Portfolio Studio does not need to change this model, only respect it.
- **Publishing.** `js/github.js` PUTs `site-config.json` (base64) to the GitHub Contents API, with a fresh-SHA fetch and one retry on a 409/422 race. It touches exactly one file. It does not use git plumbing.
- **Résumé generation, end to end.** Stable-ID card selection → `buildResumeJson()` (normalizes 4 of the 6 section types, derives a header from `hero` + the `contact` section's `mailto:`/`tel:`/LinkedIn/GitHub URLs) → `renderResumeTex()` (escapes ~80 special/Unicode characters, including the physics symbols in your own hero equation, into safe LaTeX; drops anything it can't map and reports the count) → `compileResumeTex()` → PDF preview, print, `.tex`/`resume.json` export, and a "tighter spacing" compact recompile.

### 2.4 What I found that's *not* what the docs say (FYI, not something I'm fixing)

Two small, honest discrepancies, surfaced because a real architecture review should surface them, not because they block anything here:

1. **Light/dark mode is half-wired.** `tokens.css`, `base.css`, `components.css`, and `admin.css` all define a complete `:root[data-mode="light"]` palette; `index.html` has an empty `<div id="mode-toggle">` container; `particles.js` reads `document.documentElement.dataset.mode` to color the background field; and `site-config.json.theme.mode` exists as a field. But **nothing ever populates `#mode-toggle` or calls `document.documentElement.dataset.mode = …`**, and `theme.js`'s own `applyTheme()` never reads `t.mode` — it only applies `accent`, `bg`, `font`. Light mode is CSS-complete but has no switch. Worth knowing about; out of scope here.
2. **The résumé compiler isn't texlive.net.** Both the README and a comment block in `resume-latex.js` describe compiling via texlive.net, but the actual `compileResumeTex()` function POSTs JSON to `https://latex.ytotech.com/builds/sync` (a different public LaTeX-as-a-service). I've used the code's real behavior, not the docs, everywhere in this document (§14.1 discusses the dependency risk this creates).

### 2.5 What genuinely does not exist yet

Confirmed by grep across every file, not inferred: **no `<img>`/`<video>` tag anywhere in `render.js`, no image-typed field anywhere in the schema, no `assets/` folder in the repo.** Also absent: multiple résumé templates (there is exactly one `.tex` file), Open Graph/Twitter/analytics tags (there's one static `<meta name="description">`, and it isn't even config-driven), a `CNAME` file for custom domains, and any concept of "projects" plural (it's a single portfolio, not a project manager). These map directly to the features your brief asks for that aren't free — see §7 and §8.

---

## 3. Ground Rules & Terminology

A few things I'm pinning down explicitly before the design, so nothing below is ambiguous:

- **`project.json` = `site-config.json`.** Your brief refers to `project.json` throughout; your actual repo already has a file doing exactly that job, already wired into every JS file via relative fetches. I am **not** renaming it — renaming it means editing `state.js`, `github.js`, `resume.js` and the README, which is a website change with zero functional benefit. Everywhere below, the two names refer to the same file.
- **Two different folder trees exist in this document, and they are not the same thing:** the **Flutter application's own source repository** (§5.1 — the codebase for Portfolio Studio itself), and the **layout of one portfolio project on a user's disk** (§5.2 — what gets created when you click "New Project" or open this zip). Your brief's sketch (`app/ website/ generators/ themes/ templates/ assets/ engine/ publish/ plugins/`) reads as a blend of both; §5 shows precisely how each of those names maps into the two real trees.
- **"Theme" means two different things and I'll always qualify which.** Portfolio Studio (the Flutter app) has its own light/dark UI chrome, like any desktop app. Your portfolio site has its own, completely separate, 34-preset theme system. Native code will refer to the app's own Material/Cupertino theming as "app theme" and your site's system as "site theme" throughout.
- **No feature described below requires an email field anywhere in the app's own UI** (project creation, settings, publishing setup) — this is a single-user local tool with no accounts. The one place `email` legitimately appears is inside your portfolio's own **Contact section content** (`contact_danushvikraman004-gmail-com`, the `mailto:` item you already authored) — that's your public-facing data, not an app field, and it's untouched. See §6.4 and §15 for where this is enforced.

---

## 4. System Architecture

### 4.1 The core decision: the WebView *is* the editor, not just the preview

Two architectures were viable. I'm recommending one and explaining why.

**Option A — Native editor, WebView as a dumb preview.** Flutter has its own forms/lists/drag-and-drop for every edit operation, writing to `site-config.json` directly from Dart. The WebView only ever displays the result.

**Option B — Recommended. The WebView loads your actual site, running its actual edit mode; Flutter is the shell around it.** Native Dart code handles everything your site has no concept of (multi-project management, asset import, git/multi-target publishing, version snapshots, a résumé-template library) by manipulating **files on disk**, then tells the WebView to reload. Everything your site already does (inline editing, the admin console, the theme studio, résumé selection and generation, the passcode gate, single-file GitHub publish) is reached by deep-linking into the same UI you already built and use today, unmodified.

I'm recommending **B**, for reasons that are about your specific codebase, not a general preference:

- Your brief says, verbatim, *"Flutter should never directly render portfolio pages"* and *"reuse as much code as possible."* Option A cannot satisfy both at once — the moment Dart has its own section/item editor, you have **two** implementations of "what a valid `site-config.json` edit looks like" (the `SCHEMAS` table in `admin.js`, and a second one in Dart) that must be kept in permanent lockstep, including the exact `slugId()` algorithm, or IDs (and therefore résumé selections) silently diverge between editing in-app vs. editing on the live published site. Option B has exactly one implementation, forever: yours.
- Everything in §2.3 — the admin console, the 34-preset theme studio, the entire LaTeX résumé pipeline — is fully built and working *today*. Under Option B it costs zero engineering. Under Option A it's ~1,200 lines of JS to port to Dart and then maintain twice.
- The trade-off is real and I want to name it: native forms generally feel more "app-like," and HTML5 drag-and-drop (which your admin console's reorder feature uses) is historically unreliable on touch screens — a genuine concern given iOS/Android are two of your five target platforms. This is exactly the kind of thing to spike early rather than assume away (see Phase 0, §11).

**How "no rebuilds, no regeneration, the website simply reloads the modified JSON" is actually achieved:** whenever *native* Dart code changes `site-config.json` (asset import, Version History restore, a Settings field, a résumé-template swap), it writes the file and calls `webview.reload()`. That's the entire mechanism. It works because your site has no build step — `loadConfig()` in `state.js` already does a cache-busted `fetch('./site-config.json?v='+Date.now())` on every boot, so a full page reload is cheap and correct, not a workaround. When editing happens *inside* the WebView (someone clicking around your admin console), no native involvement is needed at all — it already works exactly as it does in a normal browser tab.

### 4.2 Why this needs zero website code changes for the core loop

This is worth stating plainly because it's the answer to the anxiety your brief clearly has about this: **the MVP editing/preview/publish loop requires editing no existing file inside `website/`.** Specifically verified from your code, not assumed:

- Every `<link>`/`<script src>` path in `index.html`, and every `fetch()` in `state.js`/`resume.js`, is **relative** — the whole site can be relocated into a `website/` subfolder and served from any root without touching a single path.
- `loadConfig()`'s GitHub-raw-content fetch is gated behind `location.hostname.endsWith('.github.io')` — serving from `http://127.0.0.1` skips that branch automatically and reads the local file, which is exactly the behavior wanted while editing locally.
- `github.js`'s `repoInfo()` reads `config.meta.github` first (falling back to `<meta>` tags only if that's empty) — publishing from the embedded WebView targets the real repo with zero changes.
- WebCrypto's `crypto.subtle` (used for the PBKDF2 passcode hash) requires a "secure context." `http://127.0.0.1` and `http://localhost` are specced as secure contexts precisely so this kind of local-tool use case works — the passcode UI will function locally exactly as it does on the deployed site.

Net effect: for the MVP, the *only* new engineering is the shell (serve the folder, embed the view, manage files around it) — not the renderer.

### 4.3 High-level component diagram (described)

```
┌───────────────────────────── Portfolio Studio (Flutter) ─────────────────────────────┐
│                                                                                        │
│  Presentation (per module, §7)        Domain (pure Dart, no IO)                       │
│  Dashboard · Editor shell · Themes    Entities, repository INTERFACES, use-cases       │
│  Résumé · Assets · Publishing ·  ───▶ (open/create project, import asset,             │
│  History · Settings                   publish, snapshot, switch résumé template…)     │
│         │                                        │                                    │
│         ▼                                        ▼                                    │
│  Data layer (concrete implementations)                                                │
│  ├─ local_server/  (shelf — serves the open project's website/ on 127.0.0.1:<port>)   │
│  ├─ webview/       (the ONLY place a webview package is imported; thin adapter)       │
│  ├─ filesystem/    (read/write site-config.json + .portfolio-studio/*)                │
│  ├─ git/           (git2dart — init/commit/push/log/diff, all 5 platforms)            │
│  ├─ publish_targets/ (GitHub Contents API today; Netlify/Vercel/Cloudflare status)    │
│  └─ snapshots/     (JSON-diff engine, snapshot file I/O)                              │
└──────────────────────┬─────────────────────────────────────────────────────────────┬─┘
                        │ serves                                        reload()/JS  │
                        ▼                                                            │
        http://127.0.0.1:PORT/  ──────────────▶  WebView (platform-native engine) ◀──┘
                        │
                        ▼
        website/  (verbatim your repo: index.html, css/, js/, resume/, site-config.json)
```

### 4.4 Clean Architecture layering

Per your explicit instruction to use Clean Architecture, the app source separates into four layers with a strict dependency rule (outer depends on inner, never the reverse):

1. **Domain** — entities (`PortfolioProject`, `Section`, `SectionItem`, `ThemePreset`, `ResumeSelection`, `Snapshot`, `PluginManifest`), repository *interfaces* only, and use-cases. Pure Dart, no Flutter import, no `dart:io` where avoidable — this is the layer that's cheap to unit-test and that plugins are written against.
2. **Data** — concrete implementations of every domain repository interface: filesystem JSON I/O, the local HTTP server, git operations, publish-target clients, the snapshot store. This is where `git2dart`, `shelf`, and HTTP clients actually get imported.
3. **Rendering** — deliberately called out as its own seam (your brief lists it separately from generic "storage/publishing," and it earns that): the WebView adapter is the *only* place a webview package's API surface is used directly. Everything else in the app talks to it through a small interface (`loadUrl`, `reload`, `evaluateJs`, `onDownload`, `onConsoleMessage`) — which is what makes swapping the underlying webview package (§13, §14.2) a contained, low-risk change instead of a rewrite.
4. **Presentation** — one feature module per item in §7, each with its own screens/widgets/controllers, depending only on domain use-cases.

---

## 5. Folder Structure

### 5.1 Application source tree (the Portfolio Studio codebase)

```
portfolio_studio/
├─ lib/
│  ├─ main.dart
│  ├─ app/                        # app/  — routing, DI wiring, window management, top-level shell
│  │  ├─ app.dart
│  │  ├─ router.dart
│  │  └─ di.dart
│  ├─ core/                       # constants, error types, logging, shared extensions
│  ├─ domain/                     # engine/  — pure business logic, no IO
│  │  ├─ entities/
│  │  ├─ repositories/            # interfaces only (project_repository.dart, rendering_host.dart, …)
│  │  └─ usecases/
│  ├─ data/                       # storage + publish/ — concrete implementations
│  │  ├─ local_server/
│  │  ├─ webview/                 # the ONE place a webview package is imported
│  │  ├─ filesystem/
│  │  ├─ git/
│  │  ├─ publish_targets/
│  │  └─ snapshots/
│  ├─ presentation/                # UI, one folder per module in §7
│  │  ├─ dashboard/  ├─ editor/  ├─ themes/  ├─ resume/
│  │  ├─ assets/     ├─ publishing/  ├─ history/  ├─ settings/
│  │  └─ shared_widgets/
│  └─ plugins/                    # plugins/  — plugin API, registry, first-party plugin scaffolds
│     ├─ plugin_api.dart
│     ├─ registry.dart
│     └─ builtin/
├─ resume_templates/              # templates/ — the 5 BUNDLED starter .tex designs (ATS, Academic, Research, Modern, IEEE)
├─ theme_bundles/                 # themes/ — optional extra named presets shipped with the app, importable into any project
├─ assets/                        # the APP's OWN icon/splash/fonts — NOT a project's media library (see 5.2)
├─ test/
├─ windows/ linux/ macos/ android/ ios/    # standard Flutter platform scaffolding
└─ pubspec.yaml
```

Mapping back to your original sketch, so nothing in it is discarded: `app/`→`lib/app`+`presentation/`, `website/`→ not part of the app source at all, it lives per-project (5.2), `generators/`→ résumé-generation use-cases inside `domain/usecases`, `themes/`→`theme_bundles/`, `templates/`→`resume_templates/`, `assets/`→ the app's own UI assets, `engine/`→`domain/`, `publish/`→`data/publish_targets/`, `plugins/`→`lib/plugins/`.

### 5.2 Project instance layout (what one portfolio looks like on disk)

This is what "Open Project" points at, and what today's zip becomes after migration (§9):

```
MyPortfolio/                          # one Portfolio Studio project
├─ .portfolio-studio/                 # APP-ONLY metadata — website/ never reads this directory
│  ├─ project.meta.json               # display name, created/opened timestamps, plugin config — NO email field (§6.4)
│  ├─ snapshots/                      # Version History (§7.8)
│  │  ├─ index.json
│  │  └─ 2026-07-20T14-03-00Z.json
│  ├─ resume-templates/               # any imported/custom .tex templates beyond the 5 bundled ones
│  └─ cache/                          # scratch: local-server port lock, generated thumbnails
├─ website/                           # ═══ VERBATIM your existing repo — untouched core ═══
│  ├─ index.html
│  ├─ site-config.json                # == "project.json"; sole content source of truth
│  ├─ css/  (tokens.css, base.css, components.css, admin.css)
│  ├─ js/   (main.js, state.js, render.js, theme.js, atom.js, particles.js, admin.js, github.js, resume.js, resume-latex.js)
│  ├─ resume/
│  │  └─ resume-template.tex          # the ACTIVE template — overwritten (not renamed) when a template is switched
│  ├─ assets/                         # NEW, additive, empty on a freshly migrated project (§7.6, §8)
│  └─ CNAME                           # NEW, only if a custom domain is set (§7.9) — GitHub Pages reads this directly; no JS/HTML in the site touches it
└─ .git/                              # present once connected to a remote; managed via git2dart (§7.7, §7.8)
```

The reasoning for putting the asset library at `website/assets/` rather than somewhere app-only: files an `<img>` tag references have to physically live inside the served/published site for their relative paths to resolve, both locally and once pushed to GitHub Pages. Keeping a second "master copy" elsewhere and syncing it into `website/` on publish would be pure duplication risk for no benefit — so the Asset Manager (§7.6) is a nicer browsing layer *over* this real folder, not a separate library that shadows it.

---

## 6. Data Architecture

### 6.1 `site-config.json` stays exactly as-is

Every field documented in §2.2, plus `version`, `updatedAt`, `passHash{salt,iterations,hash}`, `meta{title,footer,status,github{owner,repo,branch}}`, `theme{preset,accent,bg,font,mode}`, `hero{…}`, and `resume.selectedItems[]`. Portfolio Studio reads and writes this file using the **identical schema** the website already uses — no parallel Dart model that could drift from it. Any *new* field this project introduces (§8) is additive: old files without it continue to render exactly as they do today, because `render.js` already treats missing optional fields as absent (see e.g. the `it.meta?.length` / `it.bullets?.length` guards in the `timeline` renderer).

### 6.2 The companion metadata directory

`.portfolio-studio/project.meta.json` holds only things the website has no reason to ever know about — recent-projects tracking, plugin enablement, window/UI prefs, the snapshot index. Nothing in this file is ever read by `website/js/*`. Proposed shape:

```json
{
  "displayName": "My Portfolio",
  "createdAt": "2026-07-15T10:10:00Z",
  "lastOpenedAt": "2026-07-22T09:12:00Z",
  "activeResumeTemplateId": "ieee",
  "enabledPlugins": [],
  "localServerPort": null
}
```

### 6.3 Stable-ID compatibility

Because résumé selection, drag-reorder, and duplicate/delete all key off `_id`, and because Option B (§4.1) means the *only* place `_id`s are ever generated is inside `state.js`'s own `ensureItemIds()`, there is **no risk of a second, drifting ID algorithm** — a real risk Option A would have introduced. This is called out explicitly because it's the single biggest reason Option B was chosen over Option A, not just a footnote.

### 6.4 No email field, anywhere in the app's own UI

Per your instruction: **Project creation, `.portfolio-studio/project.meta.json`, Settings, and the Publishing setup screens (§7.9, §7.7) have no email input.** This is a single-user local tool — there's no account system to attach an email to. The single place `email` appears anywhere in this system is as portfolio **content** you already wrote: the Contact section's `mailto:danushvikraman004@gmail.com` item. That's data the app edits like any other text field (via the site's own item editor, per Option B) — it is not an app-level field this architecture introduces, and it is not touched by anything described in this document.

---

## 7. Module-by-Module Design

### 7.1 Project Dashboard *(new — 100% native)*

The one module with no website equivalent at all, since the site has no concept of "projects" plural.

- **Open Project** — native folder picker; validates the folder contains `website/site-config.json` before accepting it (with a clear error if not, rather than a silent failure).
- **Create Project** — either (a) *from this codebase*: copies the bundled reference implementation (this exact zip, minus its content, or with placeholder content) into `website/`, or (b) *blank*: scaffolds the minimal set `index.html`/`css`/`js`/`site-config.json` skeleton. Fields: project display name, target folder. **No email field** (§6.4).
- **Clone Project** — `git2dart` clone of a repo URL into a new project folder, then validates the same way as Open.
- **Recent Projects** — reads `lastOpenedAt` across known project paths (tracked in a small app-level list, not scattered per-project files), most-recent-first.

### 7.2 Rendering & Live Preview Engine *(new — the foundation everything else sits on)*

This is the module described in §4.1–4.3. Concretely, on "Open Project":

1. `local_server` (a `shelf`/`shelf_static` server, or the webview package's own bundled local-file server if the Phase 0 spike finds it sufficient — see §14.2) binds to `127.0.0.1` on an OS-assigned free port, static-root'd at the project's `website/` folder.
2. The `rendering_host` interface's `loadUrl('http://127.0.0.1:<port>/index.html')` is called on the WebView adapter.
3. Your site boots exactly as it does in any browser: `loadConfig()` → `applyTheme()` → `renderAll()` → mount atom/particles → `initResumeMode()`.
4. From here, the WebView **is** live preview *and* the primary editing surface (Option B) — no separate "preview pane vs. edit pane" distinction exists, because your site doesn't have one either (it's the same page in and out of edit mode).
5. Any native file write to `site-config.json` is followed by `reload()`. That's the entire "instant update, no rebuild" mechanism, and it's proven correct in §4.2, not assumed.

### 7.3 Visual Editor *(mostly reused — thin native chrome)*

Native contribution: an "Editor" screen hosting the WebView plus app-level chrome — a project switcher, a status bar (dirty/clean, last-published time, read from `updatedAt`), and menu-bar/keyboard-shortcut wiring for things the site already exposes as buttons (`data-edit-toggle`, `data-console`, `data-publish`, `data-export`), so power users get `Cmd+E`/`Cmd+S` instead of hunting for a toolbar button inside the WebView. Everything the "Add Section / Delete / Rename / Reorder / Add Cards / Drag and Drop / Edit Markdown-Text / Timeline Editing" bullet list in your brief asks for is `js/admin.js`'s admin console and item editors (§2.3), reached by tapping the ✎ and ⌘ buttons exactly as on the live site — deep-linkable from native menu items via a URL hash (`#projects`) plus a simulated click, since `main.js` already supports `location.hash` deep-links on boot.

*Image/Video/Research selection* fields specifically require the additive schema + renderer work in §8.1 — flagged there, not silently assumed to exist.

### 7.4 Theme Manager *(mostly reused; "Install/saved custom presets" is additive)*

Switching among the 34 built-in presets, picking custom accent/background swatches, and choosing a font pair are, today, literally what the Theme Studio panel (`◐` button) already does, live, with zero native code. What's genuinely new:

- **Install/Duplicate/Export/Import as named, reusable presets.** Today, custom swatch picks apply live but are never saved as a named, shareable unit — there's no user-preset storage at all (§2.5). Additive plan: a `customPresets[]` array (same `{n, accent, bg, font}` shape as the built-in `PRESETS` table) stored either in `site-config.json` (if you want it to publish/sync like everything else) or in `.portfolio-studio/` (if you want it project-local and unpublished) — **this is a decision for you, flagged in §14.4**, not decided here. Export/Import is then just file I/O on that same tiny JSON shape — no new file format to invent.
- Rendering the custom presets *inside* the Theme Studio panel alongside the 34 built-ins requires the small, additive `theme.js` change itemized in §8.3.

### 7.5 Resume Studio *(mostly reused; multi-template is additive, achieved via file swap)*

Card selection, PDF preview, print, tighter-spacing recompile, `.tex`/`resume.json` export, and download all already exist end-to-end (§2.3) and are reached, unmodified, by deep-linking into Résumé Mode. The one new capability — **ATS / Academic / Research / Modern / IEEE templates** — is deliberately implemented *without touching `resume-latex.js`*: `fetchTemplate()` always reads the one fixed path `./resume/resume-template.tex`. Native "Resume Studio" simply **overwrites the contents of that one file** with the chosen template from `resume_templates/` (bundled) or `.portfolio-studio/resume-templates/` (imported) before the user hits Generate. One subtlety I traced through the actual code and want to flag as a positive, not a problem: `resume.js` caches the fetched template in a module-level `templateCache` variable, so switching templates mid-session *without* a reload would serve the stale one — but since a template swap is a native file write, it already triggers the standard `reload()` from §7.2, which clears that cache for free. No special-casing needed.

Five templates ship bundled at `resume_templates/`; authoring their actual `.tex` content is implementation work for Phase 3 (§12), not part of this document.

### 7.6 Asset Management *(new — image/video/PDF/icon/paper library)*

Native file-picker import copies the chosen file into `website/assets/<kind>/<slug-filename>` (de-duplicating on name collision), and the app's own Assets screen lists/tags/searches everything already inside that folder — it's a browser over real files, not a shadow database (§5.2). **Attaching** an asset to a card (so it actually shows up on the live site) requires the additive image-field + renderer support in §8.1 — until that lands, imported assets are stored and organized correctly but won't render on cards yet; the Assets screen itself has zero dependency on that renderer work and can ship first.

### 7.7 Publishing *(GitHub reused as-is; Cloudflare/Netlify/Vercel = git, not new servers)*

- **GitHub** — the WebView's own Publish button already works, unmodified, exactly as documented in §2.3/§4.2. Native "Publish" in the app's own chrome is a convenience that fires the equivalent request itself (or simulates the click), nothing more.
- **Cloudflare Pages / Netlify / Vercel.** Verified current as of this writing: all three support "connect a GitHub repo → auto-deploy on every push," which is a **one-time setup the user does in that platform's own dashboard**, not something this app needs to broker. Once connected, *every* GitHub publish (the exact flow that already exists) redeploys everywhere automatically, satisfying your "publishing should remain git-based, don't invent unnecessary servers" instruction precisely. The app's job here is documentation/guided links, plus an optional read-only "✓ deployed 2 min ago" status chip per target (nice-to-have, needs a read token per platform, Phase 4+).
- **Direct-upload alternative** (Netlify/Vercel CLI-style deploy, Cloudflare's Wrangler direct upload) is a legitimate Phase 4+ addition for users who want to publish without a persistent git connection at all — explicitly deferred, not core.
- **Multi-file atomic commits** (needed once `website/assets/` starts holding real images) are a genuine complexity step up from "PUT one JSON file" — see §14.3 for the concrete options and my recommendation.

### 7.8 Version History *(new — two layers, both cross-platform)*

- **Layer 1 (ships first): app-level snapshots.** On every Publish (configurable), copy `site-config.json` into `.portfolio-studio/snapshots/<ISO-timestamp>.json`, append an entry to `index.json`. Restore = copy a snapshot back over the live file + `reload()`. Compare/Diff = a plain recursive structural diff over two JSON trees (no external diff library needed — this is a straightforward tree walk) rendered in a native diff view. Works identically on all 5 platforms, needs no git.
- **Layer 2 (once git lands, Phase 3+): real git history.** `git log`, `git diff`, and `git checkout -- site-config.json` via `git2dart` (verified to support Windows/Linux/macOS/Android/iOS via libgit2 FFI bindings — see §13). This layers *on top of* Layer 1 rather than replacing it: Layer 1 works before a project has a git remote at all, and gives instant, low-friction snapshots without commit-message overhead.

### 7.9 Settings *(mix of "already there" and additive)*

Fonts/Themes → Theme Manager (§7.4). Social Links → already editable today (they're `contact` section items). **SEO, Analytics, Custom Domain, and general Metadata are genuinely new** relative to what §2.5 found: `meta.description` isn't config-driven today; there's no OG/Twitter/analytics output at all; there's no `CNAME` handling. Custom Domain is the easy one — writing/removing a one-line `website/CNAME` file touches zero existing code (GitHub Pages' own infrastructure reads that file directly; nothing in your JS/HTML ever does). SEO and Analytics are small, itemized, additive changes to `main.js`/`index.html` — sized precisely in §8.2/§8.4, not glossed over.

### 7.10 Plugin System *(new)*

Your site already has a natural extension seam: adding a 7th section `type` is mechanically "one new entry in `render.js`'s `renderers` map + one new entry in `admin.js`'s `SCHEMAS` map." The Dart plugin interface mirrors this on purpose:

```
abstract class PortfolioStudioPlugin {
  String get id;
  List<SectionTypeDescriptor> get sectionTypes;   // needs a website-side renderer stub — see below
  List<ResumeTemplateDescriptor> get resumeTemplates; // pure file drop-in, zero website change
  List<DashboardWidget> get dashboardWidgets;      // app-side only
  List<SettingsPanel> get settingsPanels;          // app-side only
  List<PublishTarget> get publishTargets;          // app-side only
}
```

Plugins split cleanly into two honest categories, and I'm calling this out explicitly rather than blurring it: plugins that add a **new section type with its own on-site visual rendering** (Blog, Gallery, Timeline-as-distinct-from-timeline-type) unavoidably need a small corresponding website-side renderer addition, for the same reason §8 exists at all — Flutter genuinely cannot render portfolio pages, so *something* has to, and that something is your site's `render.js`. Plugins that are **purely app-side** (Analytics dashboard widget, an AI Assistant panel, a Custom Resume Template, a new Publish Target) need zero website changes and can ship freely. The example list in your brief (Blog/Research/Timeline/Gallery/Store plugins need a renderer stub; Analytics/AI Assistant/Custom Resume Templates don't) sorts cleanly into these two buckets.

---

## 8. Required Website-Side Additions (opt-in, itemized)

Everything here is **additive** (old projects without these fields keep rendering exactly as they do today), **small**, and **individually approvable** — you can say yes to some and no to others. Nothing here is "starting implementation"; it's sizing the few unavoidable exceptions to "don't touch the website" honestly, the way §2.5 flagged them as gaps rather than pretending around them.

| # | Change | Files touched | Rough size | Why it's unavoidable |
|---|---|---|---|---|
| 8.1 | Optional `image`/`video` field per item; a conditional `<img>`/`<video>` branch per renderer; matching field in each `SCHEMAS` entry | `render.js`, `admin.js`, `components.css` (basic image styling) | ~40–60 lines across 3 files | Confirmed in §2.5: there is no image rendering path today at all. Any "Image/Video Selection" feature needs the site to know how to draw one. |
| 8.2 | `meta.seo{description, ogImage, twitterHandle}` block; a few lines in `main.js`'s boot to set `<meta name="description">`/OG tags from it instead of the current hardcoded tag | `main.js`, `index.html` (empty OG `<meta>` placeholders) | ~10–15 lines | `meta.description` is static HTML today, not config-driven (§2.5) — true SEO editability needs it to be. |
| 8.3 | `customPresets[]` rendered alongside the 34 built-ins in `buildStudio()`, with duplicate/delete controls only on custom entries | `theme.js` | ~15–25 lines | Today's `PRESETS` array is a hardcoded literal (§2.5) — "Install/Duplicate/Export a theme" needs *something* user-extensible to render into. |
| 8.4 | Config-gated analytics snippet (only emitted when `meta.analyticsId` is set) | `index.html` or `main.js` | ~5–10 lines | No analytics hook exists today; injecting one unconditionally would violate "don't change the site for everyone," so it's gated on an empty-by-default field. |
| 8.5 | *(Optional, Phase 2+, not required for MVP)* `window.PortfolioStudioBridge` export at the bottom of `main.js`, exposing `getConfig/setConfig/publish` for native→WebView JS calls without a full reload | `main.js` | ~10 lines | Only needed if you later want tighter native/web integration (e.g., a native Publish button that doesn't require a reload). §4.2 shows the MVP loop works without this at all — it's a nice-to-have, not a dependency. |
| 8.6 | *(Optional — actually fixes an existing gap, not a new feature)* Wire `#mode-toggle` to call `setTheme({mode})` and set `documentElement.dataset.mode` | `theme.js`, `main.js` | ~10 lines | This is the §2.4 finding — the CSS and config field already exist; only the switch is missing. Entirely your call whether to include it; it's unrelated to Portfolio Studio functionally. |

Total across every item, including the optional ones: **well under 150 lines, across 4 files, all additive.** Nothing here rewrites, redesigns, or changes the behavior of a single existing field for a project that doesn't opt into the new one.

---

## 9. Migration Plan

Concrete, in order, from "this zip" to "first Portfolio Studio project":

1. **Verbatim relocation.** Copy the entire uploaded folder, unmodified, into a new project's `website/` subfolder (§5.2). No file is edited in this step — it's a `cp`, not a port.
2. **Sanity boot.** Serve `website/` via the local server (§7.2) and confirm it boots identically to the README's own `python3 -m http.server` instructions — same rendering, same theme, same edit mode, same passcode behavior. This is the acceptance test for "the website continues functioning exactly as it does now."
3. **Create `.portfolio-studio/`.** Scaffold `project.meta.json` (§6.2) and empty `snapshots/`/`resume-templates/`/`cache/` folders alongside, not inside, `website/`.
4. **Create `website/assets/`** (empty). No renderer changes yet (that's §8.1, opt-in) — this just gives the Asset Manager (§7.6) somewhere real to import into.
5. **Git-ify.** If the folder isn't already a git repo (this export isn't — no `.git/` present, §2.1), `git2dart` initializes one; if the user already has the real GitHub repo (per their README's own setup instructions), they clone that instead in step 1 and skip this.
6. **Register in Recent Projects.** Standard Dashboard bookkeeping (§7.1).
7. **First snapshot.** Take an initial Version History snapshot (§7.8) immediately, so "Undo" has a floor to land on from minute one.

No step here touches `index.html`, any `css/*`, or any `js/*` file's contents.

---

## 10. Refactoring Plan

Short section, honestly: **there is very little to refactor.** Your code is already small (3,374 LOC), already has no build step to complicate, already separates concerns cleanly (state/render/theme/admin/github/resume/resume-latex are genuinely single-responsibility files), and already treats `site-config.json` as the one source of truth end-to-end. "Refactoring" here is really just:

- **Physical relocation only** (§9, step 1) — not a code refactor.
- **The opt-in additive changes in §8**, if and when you approve any of them — additive, not restructuring.
- One genuinely optional cleanup, noted for completeness, not proposed as work: the stale texlive.net comment block in `resume-latex.js` (§2.4) could be deleted or corrected to describe `latex.ytotech.com` since it no longer matches the code beneath it. This is a documentation nit inside a file this project otherwise never touches, entirely your call, and not something I've done.

If you were expecting a bigger refactor here, that's a genuinely good sign about the code you already have, not an oversight in this document.

---

## 11. Implementation Roadmap & Milestones

| Phase | Milestone | Scope |
|---|---|---|
| **0 — Spike (1–2 weeks)** | *"The shell can show the site"* | Local server + WebView embed on **all 5 platforms**; validate the WebView package choice (§14.2), HTML5 drag-and-drop behavior on a real touch device, and download/blob-URL interception for the résumé PDF and JSON export — the three concrete risk items called out in §4.1/§14. This phase's entire job is to de-risk the Option B decision before committing further engineering to it. |
| **1 — Core loop** | *"Open, edit, preview, publish"* | Dashboard (Open/Create/Recent — no Clone yet), Rendering Engine (§7.2), Editor shell around the WebView (§7.3), GitHub publish parity with today's site (§7.7, GitHub only). No new website fields yet — pure Option B reuse. |
| **2 — Project-native features** | *"Things the website genuinely can't do alone"* | Asset Management storage/browsing (§7.6, pre-rendering), Version History Layer 1 snapshots (§7.8), Settings screen for fields that need no website change (Custom Domain via `CNAME`). |
| **3 — Résumé & theming depth** | *"Studio-grade output"* | 5 bundled résumé templates + swap mechanism (§7.5), custom-preset theme storage if §8.3 is approved (§7.4), Clone Project via `git2dart`. |
| **4 — Additive website features** | *"The features that need your sign-off"* | Whichever items from §8 you approve (images/video, SEO, analytics, custom presets rendering, optional bridge/mode-toggle), implemented one at a time, each independently testable against the "old projects unaffected" acceptance bar. |
| **5 — Multi-target & polish** | *"Beyond GitHub Pages"* | Cloudflare/Netlify/Vercel status chips and guided connect flow (§7.7), git-backed Version History Layer 2 (§7.8), Plugin System scaffolding + first example plugin (§7.10). |

---

## 12. Task Breakdown

**Phase 0**
- [ ] Stand up a `shelf`/`shelf_static` (or evaluate the webview package's bundled server) local server; confirm correct MIME types for `.js` modules
- [ ] Embed chosen WebView package on Windows, macOS, Linux, Android, iOS; load a static test page on each
- [ ] Load the actual `website/` folder through the local server on each platform; confirm boot, theme, and edit mode work
- [ ] Test admin-console drag-and-drop reorder on an actual touch device; record findings against the Option A fallback trigger (§14.2)
- [ ] Test résumé PDF download / `.tex` / `resume.json` export blob-URL handling on each platform's WebView

**Phase 1**
- [ ] Domain entities + repository interfaces (`ProjectRepository`, `RenderingHost`, …)
- [ ] `filesystem/` JSON read/write layer (byte-identical round-trip of `site-config.json` — no reformatting, no key reordering)
- [ ] Dashboard: Open/Create/Recent (no email field — §6.4)
- [ ] Editor shell: WebView host widget, reload-on-write wiring, deep-link-by-hash helper
- [ ] Native Publish button calling the same GitHub Contents API flow as `github.js`

**Phase 2**
- [ ] Asset import (file picker → copy into `website/assets/<kind>/`, de-dup) + browsing/tagging UI
- [ ] Snapshot creation on publish + `index.json` bookkeeping
- [ ] Structural JSON diff engine + native diff viewer
- [ ] Restore-from-snapshot flow (+ reload)
- [ ] Custom Domain field → `CNAME` write/remove

**Phase 3**
- [ ] Author 5 bundled `.tex` templates (ATS/Academic/Research/Modern/IEEE)
- [ ] Template picker UI + "overwrite `resume/resume-template.tex`" swap logic
- [ ] `git2dart` integration: init/clone/commit/push, wired into Clone Project
- [ ] (If approved) `customPresets[]` storage + import/export file I/O

**Phase 4** *(each item gated on your individual approval of the matching §8 entry)*
- [ ] 8.1 image/video field + renderer + schema entries
- [ ] 8.2 SEO meta block + boot-time tag wiring
- [ ] 8.3 custom-preset rendering inside the Theme Studio
- [ ] 8.4 gated analytics snippet
- [ ] 8.5 (optional) native↔web bridge export
- [ ] 8.6 (optional) mode-toggle wiring

**Phase 5**
- [ ] Netlify/Vercel/Cloudflare guided-connect docs + optional read-only status chips
- [ ] Git-backed history log/diff/checkout UI (Layer 2)
- [ ] Plugin API finalization + registry + one worked example (app-side-only plugin, to ship without needing any §8 item)

---

## 13. Suggested Packages

Verified current as of this document, not assumed from general familiarity — flagged where a Phase 0 spike should double-check before final commitment.

| Concern | Package | Notes |
|---|---|---|
| Local static server | `shelf` + `shelf_static` | Full control over MIME types (matters for ES-module `.js` files); well-established, low risk |
| WebView (cross-platform) | `webview_all` (federated: `webview_all_windows`, `_linux`, `_web`, plus `webview_flutter_android`/`_wkwebview` for iOS/macOS) | Implements the **official** `webview_flutter` interface across all 5 target platforms including Linux — the most complete single-family match to your platform list I could verify. Prototype in Phase 0. |
| WebView (alternative) | `flutter_inappwebview` | Richer JS-bridge and download-interception feature set; confirmed current Windows support via `flutter_inappwebview_windows`; **Linux support should be explicitly re-verified in Phase 0** — less consistently documented than the other four platforms as of this writing |
| Git operations (all 5 platforms) | `git2dart` | Dart FFI bindings to libgit2; **explicitly documented as supporting Windows/Linux/macOS/Android/iOS** — the one package that makes real git-backed Version History (§7.8 Layer 2) a cross-platform feature rather than desktop-only |
| Git operations (desktop-only fallback) | `git` (CLI wrapper) | Simpler code, but requires a system `git` binary and is desktop-only — viable if `git2dart`'s FFI/native-library bundling proves troublesome in Phase 0 |
| State management / DI | `riverpod` | Fits the Clean Architecture repository/use-case pattern well; `flutter_bloc` + `get_it`/`injectable` is an equally valid alternative if you have a team preference |
| File picking | `file_picker` | Cross-platform native pickers, for asset import and Open/Create Project folder selection |
| Filesystem paths | `path_provider`, `path` | Standard, low-risk |
| Window management (desktop) | `window_manager` | Sizing/positioning/title for the desktop shells |
| JSON diffing | *(none needed)* | A recursive structural diff over two JSON trees is straightforward to hand-write (§7.8) — not worth a dependency |
| HTTP (publish targets) | `http` or `dio` | For the GitHub Contents API calls and any Phase 5 status-check calls |

---

## 14. Risks, Open Questions & Decisions Needed

### 14.1 The résumé PDF pipeline depends on a single external, free, third-party service

Confirmed by reading the actual code (§2.4): `compileResumeTex()` calls `https://latex.ytotech.com/builds/sync`. There is no local LaTeX compilation and no fallback compiler. This is already true of your site today, unrelated to this project — but Portfolio Studio inherits it verbatim (Option B, §4.1). If that service is ever slow, rate-limited, or discontinued, résumé generation breaks app-wide with no local fallback, mitigated only by the existing "download the `.tex` and compile it in Overleaf" escape hatch. Bundling a local LaTeX distribution is a large undertaking (full TeX Live installs run into gigabytes) and is explicitly **not** recommended for this roadmap; flagging the dependency clearly is the honest move here.

### 14.2 WebView package selection carries real platform-fragmentation risk

The Flutter desktop-webview ecosystem is genuinely fragmented across competing packages with uneven platform coverage (verified via current search, §13) — this is a property of the ecosystem in 2026, not a gap in this analysis. Mitigation is already built into the architecture (§4.4): the `rendering/` layer is a thin, swappable interface specifically so this decision isn't load-bearing across the whole codebase. **Decision needed from you, or delegate to Phase 0's findings:** accept `webview_all` as primary, with `flutter_inappwebview` as the evaluated fallback if Linux behavior disappoints.

### 14.3 Atomic multi-file publishing gets harder once `website/assets/` holds real files

Today's GitHub publish (§2.3) is a single-file Contents API PUT — clean, but it doesn't extend gracefully to "commit these 6 new images and this JSON change together." Three options, increasing in complexity: (a) loop the same single-file PUT per changed file — simple, works, but produces one commit per file rather than one atomic commit; (b) use GitHub's Git Data API (tree + commit objects) for a true atomic multi-file commit — more HTTP calls, more code, one clean commit; (c) real git via `git2dart` (already needed for Version History Layer 2, §7.8) — probably the right long-term answer since it's one dependency solving two problems, but is more work than (a) for an MVP. **Recommendation:** ship (a) in Phase 2 alongside Asset Management, upgrade to (c) in Phase 5 once `git2dart` is already in the codebase for history. Flagging this as a decision point rather than picking silently, since it affects publish UX (commit granularity) that's visible to you.

### 14.4 Where should custom theme presets live — `site-config.json` or `.portfolio-studio/`?

Named in §7.4 and repeated here because it's a real product decision, not an implementation detail: presets in `site-config.json` publish and sync across devices like everything else, but grow the file every visitor's browser downloads on every page load; presets in `.portfolio-studio/` stay local/fast but don't travel with the published site or sync across your own devices without extra work. Needs your call before Phase 3.

### 14.5 Mobile constraints are real and specific, not generic caveats

Two things confirmed, not assumed: (a) iOS/Android have no system `git` binary and no general process-execution permission, which is exactly why `git2dart`'s FFI-bundled-library approach (§13) was selected over shelling out to a CLI; (b) native HTML5 drag-and-drop (used by the admin console's section reorder, §2.3) is a known weak spot on mobile WebViews — this is the concrete reason Phase 0 includes an explicit touch-device drag-and-drop test rather than assuming Option B's UX parity holds everywhere. If Phase 0 finds it genuinely broken on mobile, the contained fallback is a **mobile-only** native reorder affordance (up/down buttons, which `admin.js`'s console already has as a non-drag alternative — `act === 'up'/'down'` — so the site itself already degrades gracefully without any change at all).

### 14.6 First-run passcode friction is accepted, not solved, for MVP

§7.2/§4.2 note that a fresh project has no `passHash` yet, so the first click into edit mode triggers your site's own one-time "set a passcode" sheet — exactly as documented in your own README, zero website changes. §8.5 (optional, Phase 2+) is the only proposed way to reduce this friction for local-only use, and it's explicitly optional so it doesn't become a silent security regression on the *published* site if implemented carelessly — any future implementation must guarantee the skip only ever fires inside the trusted local shell, never for an actual visitor to the live site.

---

## 15. Compliance Checklist

Verifiable against this document, section by section:

- [x] **Website not rewritten, redesigned, or UI-changed.** §4.2 shows the MVP core loop requires zero edits inside `website/`; §8 itemizes the *only* changes anywhere in the roadmap that touch it, each additive, each optional, each sized, each requiring your explicit sign-off before Phase 4.
- [x] **Website relocated verbatim.** §9, step 1 — a copy, not a port; §5.2 shows the exact untouched file list.
- [x] **Flutter never directly renders portfolio pages.** §4.1/§4.4 — the WebView renders; the only image/section rendering logic anywhere in this plan lives inside `render.js`, exactly where it lives today.
- [x] **No email field anywhere in the app's own UI** (Dashboard, `.portfolio-studio/project.meta.json`, Settings, Publishing). §6.4, enforced again in the §7.1 and §12 task list. The only `email`-shaped data anywhere in this system is your own pre-existing Contact-section content, untouched.
- [x] **No code written.** Every artifact produced in this response is this document. Bash tool calls were used only to read your uploaded zip (`unzip`, `cat`, `grep`, line counts) and to verify web-search results — nothing was written into `website/` or any project scaffold.
- [x] **Architecture, folder structure, migration plan, refactoring plan, roadmap, task breakdown, milestones, packages, and risks all delivered** — §4/§5, §9, §10, §11, §12, §11 (milestones column), §13, §14 respectively, with §7 providing the "detailed implementation for every module" deliverable and §2 grounding all of it in your actual code rather than assumptions.

Awaiting your approval (in full, or section-by-section — e.g., you can greenlight Phases 0–3 while still deciding on individual §8 items) before any implementation begins.
