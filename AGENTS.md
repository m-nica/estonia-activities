# Estonia Activities — Project Guide & Agent Rules

This repository powers **https://estoniaactivities.com/**, a static, ad-free directory of **157** verified outdoor activities, guided tours, workshops, and free RMK trails across Estonia (hosted on GitHub Pages behind Cloudflare).

## Architecture & Source of Truth
- **`index.html`** is the single source of truth for:
  - `baseTours` (all 157 activity records)
  - `mappedLocations` (68 interactive Leaflet map pins — keep `100%` of titles mapped with `0` orphans)
  - `activityPhotos` & `photoForActivity(item)`
- **`scripts/build-seo.ps1`** parses `baseTours` from `index.html`, pre-renders all static `<article class="card">` elements + JSON-LD `@graph` into `index.html`, generates all **13 dedicated static SEO landing pages** (`/winter/`, `/bog-hikes/`, `/wildlife/`, `/paddling/`, `/free-trails/`, `/tallinn/`, `/lahemaa/`, `/soomaa/`, `/saaremaa/`, `/southern-estonia/`, `/eastern-estonia/`, `/haapsalu/`, `/fishing/`), and updates `sitemap.xml` (**14 URLs total**).
- **Mandatory build rule:** Anytime `baseTours`, photos, or landing page metadata are edited, ALWAYS run:
  ```powershell
  & '.\scripts\build-seo.ps1'
  ```
  and verify that:
  1. `activityPhotos` / `photoForActivity` in `index.html` stays 100% mirrored with `$activityPhotos` / `Get-PhotoForActivity` in `scripts/build-seo.ps1`.
  2. Every `#curatedGuides` badge count in `index.html` matches the generated card count of its landing page.
  3. All 157 titles remain mapped in `mappedLocations` (`0` unmapped, `0` orphan pin titles).
  4. All `<title>` tags stay ≤ 60 characters and `<meta description>` tags stay ≤ 160 characters.
  5. Note PowerShell quoting: never put curly apostrophes (`’`) inside single-quoted `'...'` strings in `build-seo.ps1` (use `"..."`), and never use JS template literals (`${...}`) inside PowerShell double-quoted here-strings (`@"..."@`).

## Data & Media Standards
- Follow **`CARD_TEMPLATE.md`** strictly: **never invent prices, group minimums, languages, or meeting points**—use only verified facts from official provider websites, provider replies, or RMK specifications.
- Keep `costGroup` strictly `"Paid"` or `"Free"` (never `"Unknown"`), use `"See website"` instead of `"Check provider"`, and keep `languages` English-first (e.g., `EN, ET`).
- Local provider-approved photos belong under `images/<provider-slug>/`, resized to **≤ 960px wide** (`~80–280 KB`), referenced with root-absolute paths (`/images/...`) so they render identically on `/` and all `/<guide>/` subpages, and scoped strictly to that provider's own cards.

## Private Local Operations (Gitignored)
- If `.local-ops/` exists on this machine, read `.local-ops/PROJECT_HUB.md` for local tool paths, analytics/search IDs, outreach guidelines, and social community playbooks.
- **Security rule:** NEVER commit `.local-ops/`, private email addresses, outreach trackers, or account IDs to this public repository.
