# Fly Tracker

A personal fly tying materials and pattern tracker for Rocky Mountain trout water. It answers one question: *what can I tie with the materials I own right now, and what am I one or two materials short of?*

Live site: https://1jnewcs.github.io/

- 403 patterns in the catalog, each with a photo
- Material inventory with a "ready to tie" and "almost there" breakdown
- Tying steps and recipes, hook/thread/size data, hatch tagging
- "Now" view with local weather and USGS river conditions
- Light, dark and system themes with four accent colors
- Print-friendly guide pages
- JSON backup and restore of all personal data

## Architecture

Static, single-page app. No framework, no build step, no package manager, no server, no service worker.

| Piece | Detail |
|---|---|
| App | `index.html` (HTML, CSS and JS in one file, roughly 0.6 to 1 MB) |
| Photos | `fly-photos/` (self-hosted copies, see below) |
| Hosting | GitHub Pages, served from `main` |
| Deploy | `git push` to `main`; Pages redeploys in about a minute |
| State | Browser `localStorage`, per browser and per device |
| Network at runtime | Weather and river data only (see Data sources) |

Views are switched client-side by a small router: Home, All Flies, My Materials, All Materials, Now, Guide, About.

## Data model

All catalog data is embedded in `index.html` as JS constants.

| Constant | Contents |
|---|---|
| `D.M` | Base materials, grouped into four categories (Hair And Feathers, Dubbing, Synthetics, Wire/Weight/Heads), each as `[id, label]` |
| `D.F` | Flies as arrays: `[name, type, "space separated material ids", thread, hook size range]` |
| `CATALOG_ADDITIONS` | Richer records: `name, type, size, hook, thread, materials, steps, colors, hatches, note, sequence_status` |
| `CATALOG_MATERIALS` | Extra material ids and labels used by `CATALOG_ADDITIONS` |
| `CATALOG_BY_NAME` | `Map` of name to `CATALOG_ADDITIONS` record |
| `RECIPES`, `ROCKIES_RECIPES` | Step-by-step tying text keyed by pattern name |
| `SHARED_PHOTOS` | Pattern name to image path (see Photos) |

Several `NEW_FLIES` blocks append further patterns to `D.F` at load, skipping any name already present. The Home counter ("X of 403 patterns") is `D.F.length`.

"Ready to tie" means every material id on a pattern is in the owned inventory. "Almost there" means one or two ids are missing.

## Persistence

Personal data lives in `localStorage` and is never sent anywhere.

| Key | Holds |
|---|---|
| `flyinv1` | Owned material inventory |
| `flymyflies1` | Flies marked as mine |
| `flyphotos1` | Personal photos added in this browser |
| `flyui1` | UI state |
| `flytheme`, `flycolor` | Theme (light/dark/system) and accent color |
| `flysubs2` | Material substitutions |
| `flywx_lat` (and related) | Saved weather location |

Because storage is per browser, nothing syncs between devices. Use Backup and Restore to move data.

### Backup file

Backup exports a JSON file named `fly-tracker-backup-YYYY-MM-DD.json` with these top-level keys:

`version, exportedAt, inv, myflies, base, custom, notes, threadOwned, tied, recent, photos, theme, color, ui, wx`

`photos` is the personal photo map (`flyphotos1`). Restoring replaces the stored data with the file's contents.

## Photos

Photo lookup for a pattern is:

```js
function photoFor(n){ return PH[n] || SHARED_PHOTOS[n] || ""; }
```

`PH` is the personal map from this browser, `SHARED_PHOTOS` is the site default. A personal photo, added with **Add Photo (this browser only)**, overrides the shared one on that device only.

`SHARED_PHOTOS` values come in two forms:

1. A relative path such as `fly-photos/jig-twisted-caddis.jpg`. This is the normal form: files are in this repo and served from the same origin as the page, so they cannot break when a third-party site changes.
2. A `data:image/jpeg;base64,...` URI, used for 11 photos uploaded directly. These live inside `index.html`.

Originally almost every entry was a hotlinked URL, mostly through a DuckDuckGo image proxy. Those drift and die, which is why they were downloaded into `fly-photos/`.

### fly-photos/ details

- Filenames are a lowercase slug of the pattern name (`bird-s-nest-sulphur-emerger.jpg`).
- Non-WebP images are re-encoded as JPEG, quality 82, longest side at most 900 px, on a white background. WebP files are kept as-is.
- The folder is about 13 MB.

### Adding or replacing a photo

1. In `index.html`, set the pattern's `SHARED_PHOTOS` entry to a direct image URL (starting with `http`). Right-click the image in a browser and use Copy image address.
2. If you are replacing a photo, delete the old file from `fly-photos/` first. The script reuses any existing file with the same slug instead of downloading again.
3. Run the script from the repo folder:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Self-Host-Photos.ps1 -Html .\index.html
   ```
4. Open the generated `index.new.html` in a browser and click through a few flies.
5. Rename `index.new.html` to `index.html`, commit it with the new files in `fly-photos/`, and push.

### Self-Host-Photos.ps1

Windows PowerShell 5.1, no dependencies other than the built-in .NET `System.Drawing`.

Parameters: `-Html` (default `.\index.html`), `-MaxSize` (900), `-Quality` (82), `-TimeoutSec` (20), `-Folder` (`fly-photos`).

What it does:

1. Finds the `SHARED_PHOTOS` block and every entry whose value starts with `http`. Entries that are already local paths or `data:` URIs are ignored.
2. Downloads each file with a browser User-Agent, rejects anything that is not `image/*` or is under 1.5 KB, resizes and re-encodes it, and saves it as `<folder>/<slug>.<ext>`.
3. Rewrites the matching entries to the local path and writes the result to `index.new.html`. It never modifies `index.html`.
4. Any download that fails keeps its original URL, so nothing goes blank. Failures are written to `photo-download-failures.csv`.
5. At the end it verifies every local path in the new file exists and reports how many entries still use outside links.

The script is safe to re-run: existing files are skipped, so a retry only fetches what is missing.

## Data sources at runtime

| Source | Used for |
|---|---|
| Open-Meteo (`api.open-meteo.com`) | Current weather in the header and Now view |
| USGS Water Services (`waterservices.usgs.gov`, `api.waterdata.usgs.gov`) | Streamflow (cfs) and water temperature for nearby gauges |

These are the only requests the page makes. If either is unreachable, the rest of the app keeps working.

## Theming and print

- Light, dark and system modes are driven by `data-theme` on the root element and `prefers-color-scheme`.
- Four accent colors are driven by `data-color`.
- Print styles (`@media print`) format the guide and tying sheets for paper.

## Local development

Open `index.html` directly in a browser. No server is needed. Photos load from `fly-photos/` relative to the file, so keep the folder next to it.

To test a change safely, edit a copy, open it locally, and only then replace `index.html`.

## Repository layout

```
index.html            the app
fly-photos/           self-hosted pattern photos
Self-Host-Photos.ps1  downloads and localizes photos (optional tooling)
images/               older uploaded photos, no longer referenced by index.html
README.md             this file
```

## Known limitations

- Personal data is stored per browser. Clearing site data erases it, so take regular backups.
- Photos added with Add Photo (this browser only) are not shared and are not in the repo.
- The catalog is edited by hand in `index.html`; there is no admin UI.
- Hotlinked images can be blocked by the source site, which is the reason for self-hosting.

## Credits

Developed with AI-assisted engineering: Claude (Anthropic), DeepSeek and Perplexity.
