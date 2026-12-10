# Estonia Activities — Standard Activity Card Template

Every listing in `baseTours` ([index.html](./index.html)) follows this standardized schema so visitors can compare tours, workshops, and free trails at a glance.

After editing `baseTours` in `index.html`, run:

```powershell
.\scripts\build-seo.ps1
```

This automatically pre-renders all cards into `index.html`, updates all 10 static SEO landing pages, regenerates JSON-LD structured data, and updates `sitemap.xml`.

---

## Visual Card Layout

1. **Photo Header** — Authentic Estonian or activity photo + `provider` pill (top-left) + `photo-credit` (bottom)
2. **Badges (max 3)** — `Free / Paid / Check provider` · `category` · `season`
3. **Header** — `title` (`<h3>`) + `📍 location · region`
4. **Standardized Specs Grid (2-column compact grid)** — Up to 6 consistent cells (only populated fields render):
   - **Duration** (`duration`) — e.g. `2–3 hours`, `3.5 km (~1.5 hrs)`, `3 days`
   - **Style** (`style`) — `Guided tour` · `Self-guided trail` · `Equipment rental` · `Workshop / Museum`
   - **Min. Group** (`minGroup`) — e.g. `1 person (solo OK)`, `Min. 2 people`, `Min. 4 · Max. 12`, `Private (1–4)`
   - **Languages** (`languages`) — e.g. `EN, ET`, `EN`, `Self-guided (EN/ET signs)`
   - **Level** (`level`) — e.g. `Easy · All ages`, `Moderate`, `Beginner-friendly`
   - **Meeting / Access** (`meeting`) — e.g. `Tallinn pickup included`, `RMK trailhead parking`, `Soomaa Visitor Centre`
5. **Description (`desc`)** — 1–2 concise sentences (~120–190 characters):
   - *Sentence 1:* What you actually do and the core highlight.
   - *Sentence 2:* One practical "good to know" note (weather dependency, gear, boardwalk protection, booking lead time).
6. **Includes / Facilities Box (`included`)** — Uses **`Facilities:`** for free public trails (`costGroup: "Free"`) and **`Includes:`** for guided tours, workshops, and rentals.
7. **What to Wear Box (`dress`)** — One concise, practical line telling visitors how to dress for Estonian weather and terrain (e.g. waterproof boots, quiet dark layers for bear hides, quick-dry layers for paddling).
8. **Card Footer** — Standardized `cost` (`Free public access`, `From €45 / person`, `€180 / group`, `Request quote`) + direct external button (`url` + `linkLabel`, opening in a new tab).

---

## JSON Entry Template (Copy & Paste)

```json
{
  "provider": "Official Guide or Agency Name",
  "title": "Clear, Searchable Activity Name",
  "region": "Northern Estonia",
  "location": "Lahemaa National Park",
  "cost": "From €45 / person",
  "costGroup": "Paid",
  "category": "Guided snowshoeing",
  "style": "Guided tour",
  "season": "Dec–Mar",
  "duration": "3–4 hours",
  "minGroup": "Min. 2 people",
  "languages": "EN, ET",
  "level": "Easy–Moderate",
  "meeting": "Lahemaa trailhead or Tallinn pickup",
  "included": "Snowshoes, poles, local guide, hot herbal tea",
  "dress": "Warm insulated layers, waterproof winter boots, windproof shell, hat & gloves",
  "desc": "Walk across frozen bog pools and track winter wildlife with a local nature guide. Snowshoes and poles are provided; confirm snow conditions 48 hours ahead.",
  "url": "https://example.ee/tour-page/",
  "linkLabel": "Provider details & booking ↗"
}
```

---

## Allowed Standard Values

- **`region`** (must match dropdown filters in `index.html`):
  - `Tallinn & Harju`
  - `Northern Estonia`
  - `Western Coast & Islands`
  - `Tartu & Southern Estonia`
  - `Eastern Estonia`
  - `Various locations`
- **`costGroup`**: `Free` | `Paid` | `Unknown`
- **`style`**: `Guided tour` | `Self-guided trail` | `Equipment rental` | `Workshop & heritage` | `Public catalogue`
- **`minGroup`**: Keep short and scannable (`Solo OK`, `Min. 2 people`, `Min. 4 people`, `Up to 8 people`, `Private group`, `Open public access`). Never guess—omit or write `Check provider` if not confirmed on the provider page.
- **`languages`**: Use ISO-style short codes (`EN`, `ET`, `FI`, `DE`, `RU`, or `EN / ET signs` for self-guided trails). Only list languages confirmed by the provider or trail signage.
- **`level`**: `All ages` | `Easy` | `Easy–Moderate` | `Moderate` | `Active`

---

## Data Integrity Rule

Never invent prices, minimum group sizes, or languages. Every populated field must come directly from the official provider page, RMK trail specification, or verified listing text.
