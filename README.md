<div align="center">

# Google Play Clone

**A Flutter recreation of the Google Play Store: Games, Apps and Books storefronts, product pages, top charts and a kids section. Backed by Supabase, with an offline-first local cache and a storefront layout driven by server config.**

[![Flutter](https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/Riverpod-3-00A5E4)](https://riverpod.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Postgres-3FCF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![Drift](https://img.shields.io/badge/Drift-SQLite-003B57?logo=sqlite&logoColor=white)](https://drift.simonbinder.eu)
[![Tests](https://img.shields.io/badge/tests-124-success)](#testing)

Android · Web · Windows · macOS · Linux

**English** · [Русский](README.ru.md)

<br/>

<img src="project_screenshots/games-home.jpg" width="200" alt="Games storefront"/>
<img src="project_screenshots/product-header.jpg" width="200" alt="Product page"/>
<img src="project_screenshots/games-kids.jpg" width="200" alt="Kids section"/>
<img src="project_screenshots/books-home.jpg" width="200" alt="Books storefront"/>

</div>

> [!NOTE]
> **The project is stopped.** It grew into a huge project, and I stopped active development on purpose: not because I got stuck, but because it outgrew what one person can carry. See [what I learned](#what-i-learned) and [why it stopped](#why-the-project-stopped).

<details>
<summary><b>More screenshots</b></summary>
<br/>

| Storefronts | | | |
|:---:|:---:|:---:|:---:|
| <img src="project_screenshots/apps-home.jpg" width="190"/> | <img src="project_screenshots/games-top-charts.jpg" width="190"/> | <img src="project_screenshots/games-categories.jpg" width="190"/> | <img src="project_screenshots/games-section-more.jpg" width="190"/> |
| Apps, recommended | Top charts with filters | Categories | "See all" with previews |

| Product page | | | Lists |
|:---:|:---:|:---:|:---:|
| <img src="project_screenshots/product-description.jpg" width="190"/> | <img src="project_screenshots/product-about.jpg" width="190"/> | <img src="project_screenshots/apps-category.jpg" width="190"/> | <img src="project_screenshots/books-section-more.jpg" width="190"/> |
| Description, tags, similar apps | Age rating, ads, app info | Category grid | Books "See all" |

</details>

## At a glance

| | |
|---|---|
| **~18,500** lines of hand-written Dart in **314** files (generated code excluded) | **14** feature modules |
| **124** unit, widget and contract tests in **51** files | **18** local SQLite tables + an FTS5 index |
| **122** UI strings in English and Russian, plus product content in both languages | **286** commits since December 2025 |

## Features

### Storefronts

- **Three stores, one engine.** Games, Apps and Books each have their own tabs ("For you", "Top charts", "Kids", "Paid", "Categories" for games; "Top selling", "New releases", "Genres" for books). Tabs and their sections come from the backend, so a store can be rearranged without an app release.
- **Six section layouts:** carousel, grid, preview with screenshots, banner slider, kids hero banner and an age selector. A section's config sets its layout, data source, filters and sort order. See [Server-driven UI](#server-driven-ui).
- **Promo banners** scroll on their own and pause when they leave the screen (`VisibilityDetector`). A banner opens a promo event page with its own hero banner and product sections.
- **"See all" pages** for any section, plus category pages with full product lists.

### Discovery

- **Top charts** with filter chips: top free, bestsellers, top paid, plus category and age filters.
- **Two kinds of filters.** Modal filters open a selection sheet; toggle filters switch on tap. Filters cover age groups, rating thresholds (4.0+, 4.5+), categories, book edition (abridged or full) and release date, and reset when you switch stores.
- **Kids section** with an illustrated hero banner, an age picker (under 5, 6–8, 9–12) and per-age category screens.
- **Categories** for every store, each with its own icon.

### Product page

- Header with icon, developer, rating, download count, age rating and install button.
- **Screenshot gallery.** Tap a screenshot to open it full screen with a Hero animation and pinch-to-zoom (`photo_view`).
- Description, tag chips, "What's new", age rating reasons, an ads notice and an "About this app" block: version, last update, downloads, size, developer, release date.
- Separate screens for full details, the **permissions** list and the **developer page**.
- **Similar apps.** A candidate must be the same kind, share at least 2 tags, and share at least 2 categories (or 2 genres for books).
- Expandable support section, sharing via the system share sheet, external links.

### Platform and UX

- **Desktop and web:** carousels and grids show page arrows on mouse hover, the tab bar adapts its scrolling to screen width, and the kids page is responsive.
- **Shimmer skeletons** while sections load, inline error states, and a startup screen with **retry** if initialization fails.
- **Runtime language switch** from a popup menu, saved across launches.
- **Google Sign-In** through Supabase Auth (MVP).

## Architecture

```mermaid
flowchart LR
    subgraph Presentation
        UI["Screens & widgets<br/>(flutter_hooks)"] --> VM["Riverpod view models<br/>+ UI mappers"]
    end
    subgraph Domain
        UC["Use cases"] --> RI["Repository interfaces"]
    end
    subgraph Data
        Repo["Cache-first repository"] --> Local["Drift local data source"]
        Repo --> Remote["Supabase data source"]
    end
    VM --> UC
    RI -. implemented by .-> Repo
    Local --> DB[("SQLite<br/>18 tables + FTS5")]
    Remote --> SB[("Supabase<br/>Postgres views")]
```

**Feature-first clean architecture.** Every feature in `lib/features/` has its own `data`, `domain`, `presentation` and `di` layers. Domain entities know nothing about Supabase or Drift. Network DTOs, local rows, domain entities and UI models are separate types with explicit mappers between them, so a backend schema change stops at the data layer.

### Offline-first cache

Screens read from the local database and subscribe to Drift streams. The network only refreshes the cache:

```mermaid
sequenceDiagram
    participant UI
    participant Repo as Cache-first repository
    participant DB as Drift (SQLite)
    participant API as Supabase
    UI->>Repo: watchProducts(kind, page)
    Repo-->>UI: Drift stream of cached rows
    UI->>Repo: getProducts(kind, page)
    Repo->>DB: read sync_state for key
    alt fresh (< 6 h)
        Repo-->>UI: cached data, no request
    else stale / expired / missing
        Repo->>API: fetch page
        API-->>Repo: DTOs
        Repo->>DB: upsert in a transaction, update sync_state
        DB-->>UI: stream emits new rows
    end
```

| Data age | Status | What happens |
|---|---|---|
| < 6 h | fresh | served from cache, no request |
| 6–12 h | stale | shown from cache and refreshed from Supabase |
| > 12 h or never loaded | expired / missing | must be loaded from Supabase |

- **Backoff after failures.** A fetch backoff policy holds back retries after an error, so a bad connection doesn't turn into a request loop.
- **Sync keys.** A single `SyncKeys` helper builds the `sync_state` keys. List keys include the page and page size, so loading page 1 doesn't mark page 2 as fresh.
- **Normalized local schema.** The Drift database mirrors the backend: products, per-kind subtype tables (games, apps, books), developers, publishers, tags and categories with junction tables, per-language translations, banners, tab and section configs, and sync state.
- **Schema upgrades** recreate the cache destructively. It's a cache, so rebuilding it is simpler and safer than migrating FTS triggers and foreign keys step by step.
- **Full-text search.** Product titles are indexed in an SQLite FTS5 virtual table. Triggers keep it in sync with the translations table, and queries match titles in the current UI language, offline.

### More decisions

- **Errors as values.** Data sources return a sealed `Result`/`Failure` type instead of throwing, so every caller handles network and parsing failures explicitly.
- **Typed navigation.** `go_router` + `go_router_builder` generate typed routes with typed parameters. A `StatefulShellRoute` keeps a separate stack for each bottom tab: Games, Apps, Search and Books.
- **Controlled startup.** `AppStartupGate` is a small state machine (loading → failed with retry → ready). Bootstrap fails fast if `.env` is missing required keys, and the user gets a localized error screen instead of a half-initialized app.
- **Localized content with fallback.** Product strings come from a `product_translations` table and resolve in the order current locale → English → legacy JSON map, so a missing translation never shows up as an empty field.
- **Observability.** `FeatureTalker` writes structured logs per feature and layer. Talker also logs Riverpod provider events, Flutter and platform errors, and every Supabase HTTP request through a wrapped client. The mapper logs products it had to drop because of incomplete data, instead of losing them silently.
- **Code generation everywhere:** `riverpod_generator`, `freezed`, `json_serializable`, `drift_dev`, `go_router_builder` and `gen-l10n`.

## Server-driven UI

The storefront isn't hardcoded in the app. The client ships a set of building blocks, and the server decides which blocks each store shows, in what order, with what title and which products. Adding a section, reordering a store or changing what a section shows is a row change in the database, not an app release.

```mermaid
flowchart LR
    subgraph Supabase
        T[("tabs_full_view")]
        S[("sections_full_view")]
        C[("products · banners")]
    end
    subgraph App
        TB["Tab bar"]
        R["ResolvedSectionsUseCase"]
        M["SectionPayloadMapper"]
        B["SectionWidgetBuilder"]
    end
    T --> TB
    TB -- "tab opened" --> R
    S --> R
    C --> R
    R --> M --> B
    B --> W["carousel · grid · preview ·<br/>banners · kids hero · age selector"]
```

### What the server controls

| Level | Source | What the server decides |
|---|---|---|
| Tabs | `tabs_full_view` | which tabs each store has (`content_type`: game, app, book), their order and localized labels |
| Sections | `sections_full_view` | which sections a tab has, their order, layout (`section_type`), data source and localized title and subtitle |
| Section content | `params` of a section | which products go in: filters by tag, category or genre, paid or free, age limit, plus the sort order |
| Banners | banner feeds | which promo banners a store shows and which event page each one opens |

### A section is a row of data

A real row from `sections_full_view`, slightly trimmed. It's the "Work" block on the Apps screenshot, and the same row is a fixture in the DTO tests:

```json
{
  "tab_key": "recommended",
  "content_type": "app",
  "section_type": "grid",
  "data_source": "products_list",
  "title": { "en": "Work", "ru": "Работа" },
  "sort_order": 2,
  "params": {
    "extras": { "filters": [{ "type": "tag", "value": "work" }] }
  }
}
```

### How the client turns it into a screen

1. The store screen loads the tabs for its kind and builds the tab bar. A tab's content is loaded only when the user opens it for the first time.
2. For an opened tab, `ResolvedSectionsUseCase` loads the section configs. If any section needs products, it loads the product catalog once from the offline cache. Then it resolves all sections in parallel:
   - **product sections:** `params` are parsed into typed `ProductFilter` and `ProductSort` values, the catalog is filtered and sorted, and the top 20 go into the section;
   - **banner sections:** the banner feed for the store.
3. `SectionPayloadMapper` turns each resolved section into a sealed payload (`CarouselPayload`, `GridPayload`, `PreviewPayload`, `BannersPayload`, `EmptyPayload`). `SectionWidgetBuilder` picks the widget with an exhaustive `switch`, and each section is wrapped in a `RepaintBoundary`.
4. Promo event pages reuse the same resolver, so an event is also just a banner plus sections from the server.

### The contract

| Field | Values the client understands |
|---|---|
| `section_type` | `carousel`, `grid`, `preview`, `banners`, `kids_hero_banner`, `age_filter_selector` |
| `data_source` | `products_list`, `recommendations`, `banners` |
| `params.sort` | `popular`, `top_rated`, `new`, `last_updated` |
| `params.extras.filters[].type` | `tag`, `category` / `genre`, `is_paid`, `age` |

### Design choices

- **Strings stop at the data layer.** Raw values from the server become typed values once, at the boundary: the `SectionLayoutKind` enum, the sealed `SectionDataSource`, `ProductFilter` and `ProductSort`. Widgets never compare strings.
- **Forward compatible.** If `section_type` is unknown, the client infers the layout from `data_source`. If that fails too, the section is skipped and logged instead of crashing, so the server can add a new type before the app supports it. Unknown filters are ignored the same way.
- **No app strings for server content.** Tab labels and section titles arrive as `{"en": …, "ru": …}` maps, so a new section doesn't need new ARB keys or a release.
- **Works offline.** Tab and section configs are cached in Drift (`cached_tabs`, `cached_sections`) with the same freshness policy as the content, so the store layout opens without a network.
- **One pipeline for every store.** Games, Apps and Books share the same tab screen and resolver; only the `ProductKind` differs.

## Backend

Supabase hosts the data. The app only reads it.

- **Postgres, two schemas.** `content` holds the normalized tables: products, per-kind tables, developers, publishers, tags, categories, translations, reviews and review votes. `views` exposes denormalized read models: `games_full_view`, `apps_full_view`, `books_full_view`, `tabs_full_view` and `sections_full_view`.
- **Ratings** (`rating_avg`, `reviews_count`) are kept up to date by a database trigger on `reviews`.
- **Storage** buckets hold icons, screenshots, book covers and banner images.
- **Auth** with Google as the identity provider.
- **SQL in the repo.** View changes live in [`supabase/migrations/`](supabase/migrations/), and the previous definitions are saved in [`supabase/backup/`](supabase/backup/) for rollback.

## Mock data pipeline

The catalog is synthetic but realistic in scale. Dart scripts in [`tools/`](tools/) build it end to end:

```text
dart run tools/sync_storage_media_lists.dart   # 1. collect public URLs of icons and screenshots from Storage
dart run tools/generate_data.dart              # 2. generate games, apps, books, banners into assets/data/
dart run tools/upload_data.dart                # 3. bulk-upload everything to Supabase
```

- Products come with localized texts, real icons and screenshots, tags, categories, developers and publishers.
- **1,000 user profiles**, plus reviews spread across products in popularity tiers with a long-tail distribution, one review per user per product.
- **Developer replies** on some reviews and **10–20k review votes**, skewed by rating: helpful votes for high ratings, downvotes for low ones.
- The uploader works in batches of 1,000 and can be restarted safely without duplicates.

## Testing

124 tests in 51 files, written with `flutter_test` and `mocktail`:

- **Repositories:** cache-first behaviour per freshness status, backoff, sync failure recording.
- **Data sources and mappers:** DTO ↔ entity ↔ local row, translation resolution with fallbacks.
- **Use cases:** section resolution, filtering and sorting.
- **Widgets:** banners and section rendering.
- **Contract test.** Snapshots of real rows from `games_full_view`, `apps_full_view` and `books_full_view` (in `test/fixtures/live/`) are parsed into DTOs. If the backend schema drifts away from the client, this test fails before the app does.

```bash
flutter test
```

## Project history

| When | Milestone |
|---|---|
| Nov 2025 | The idea: a training project with a fake API. A `Product` interface with Game, App and Book, reusable app bars, first real use of git |
| Dec 2025 | Four bottom tabs with nested `Navigator`s that keep their state; a custom tab bar after losing the fight with the stock `TabBar` |
| Jan 2026 | Filters and modals, a mock data generator, pages configured through JSON, JSON parsing in isolates |
| Feb 2026 | Rewrite on slivers, lazy loading per tab, desktop hover navigation; decision to move to clean architecture |
| Mar 2026 | Clean architecture with DTO / entity / mappers; Provider → Riverpod 3 + hooks; Navigator 1.0 → go_router; localization; migration to Supabase; Google Sign-In |
| Apr 2026 | Offline-first Drift cache with a freshness policy; server-driven tabs and sections; startup gate; Talker logging; first tests |
| May 2026 | Active development stopped |
| Jun 2026 | A short recovery pass: rebuilt Supabase views, translation resolver, contract tests |

## What I learned

### Where I started

In November 2025 I had about a month of Flutter behind me and two small apps: contacts and weather. State lived in `setState`, navigation was Navigator 1.0, models parsed JSON in their own constructors, and I had never used git on a real project.

### Where I ended up

| Area | What I can do now |
|---|---|
| Architecture | Clean architecture with the dependency rule: repository interfaces in `domain`, implementations in `data`, separate DTO / entity / UI model with mappers, one use case per scenario, MVVM on top |
| State and DI | `setState` → Provider → Riverpod with code generation; DI through providers; `flutter_hooks` for local widget state |
| Navigation | Nested `Navigator`s by hand first, then go_router: `StatefulShellBranch`, typed routes, deep links |
| Data | Supabase schemas, views and pagination; Drift with a normalized schema and FTS5; an offline-first cache with freshness and backoff |
| Errors | Sealed `Result` / `Failure` and pattern matching instead of `try/catch` spread through the code |
| Code generation | `freezed`, `json_serializable`, `riverpod_generator`, `drift_dev`, `go_router_builder` |
| Localization | ARB + `gen-l10n`, locale-aware price formatting, localized backend data with fallbacks |
| Performance | Slivers and lazy builders, per-tab lazy loading, isolates for large JSON, `RepaintBoundary`, `PageStorageKey` |
| Debugging | Talker: an in-app log screen in debug builds, plus provider, HTTP and route logs |
| Testing | Unit tests with `mocktail` for mappers, repositories and use cases; contract tests against real payloads |
| Git | Branches, pull requests, conflicts, `stash`, `reset` and `revert` on a live project |

### What changed in how I work

- **Layers, not screens.** In November the question was "how do I build this screen". By March it was "where does the data come from, who transforms it, and who must not know about whom".
- **Generalize after duplication, not before.** A universal app bar with an enum of four types and a universal action row both turned into code I couldn't follow myself. Now I write the simple version twice and abstract once the duplication is real.
- **Change tools for a concrete problem.** Part of the move to Riverpod was "nobody uses Provider in 2026". That isn't a reason. A problem the current tool can't solve is.
- **Keep the app running after every step.** The clean architecture rewrite touched the whole data and domain layers at once, and the app didn't launch for two months. Now I split every large change so the app runs after each step.
- **Draw the MVP line before starting**, and don't learn more than one big new topic at a time. Each topic was manageable on its own; eight at once weren't.
- **Mix invisible work with visible features.** Months of architecture work changed nothing on screen. That's demotivating, and it leaves nothing to show.

## Why the project stopped

I didn't stop because I couldn't finish it. By May 2026 I knew what was broken and how to fix it: cover the data and domain layers with tests and logging, then reconnect them to the UI from the bottom up. I had already started doing that. I stopped for three reasons:

1. **Scope.** The project grew to about 400 files. That stack suits a team; for one person on a pet project it was too heavy to maintain, even after the repairs.
2. **Return on time.** Finishing would have taken another two or three months. In that time I could build new projects from scratch with everything I'd learned, and they would work.
3. **Fatigue.** After months of refactoring with no visible result, I was burned out on this codebase, and breaks no longer helped.

The project had already done its job: it started as a training ground and taught me what it was meant to. Three weeks after stopping it, I took on a commercial Flutter project on my own and delivered it, building on what I learned here.

## Tech stack

| Area | Packages |
|---|---|
| State management | `hooks_riverpod` 3, `riverpod_generator`, `flutter_hooks` |
| Navigation | `go_router`, `go_router_builder` |
| Backend | `supabase_flutter` (Postgres views, Auth, Storage) |
| Local storage | `drift` (SQLite, FTS5), `shared_preferences` |
| Models & codegen | `freezed`, `json_serializable`, `build_runner` |
| Localization | `flutter_localizations`, `intl`, `flutter_localized_locales`, ARB |
| UI | `shimmer`, `photo_view`, `visibility_detector`, `google_fonts` (bundled Nunito) |
| Platform | `google_sign_in`, `share_plus`, `url_launcher` |
| Logging | `talker_flutter`, `talker_riverpod_logger` |
| Testing | `flutter_test`, `mocktail` |
| Mock data | `faker`, `uuid`, `dotenv`, `supabase` (Dart CLI) |

## Project structure

```text
lib/
├── core/
│   ├── bootstrap/        # AppBootstrap, AppStartupGate, launch states
│   ├── data/             # base Supabase data source, query executor, sync keys, Drift writer base
│   ├── domain/           # freshness policy, backoff, Result/Failure, shared entities
│   ├── local_database/   # Drift database, tables, FTS5 search
│   ├── routes/           # typed go_router routes, one file per store branch
│   ├── l10n/             # ARB files (en, ru) and generated localizations
│   ├── logging/          # FeatureTalker
│   ├── di/               # app-level providers
│   └── presentation/     # app bars, nav bar, popups, shimmers, UI kit, error screens
└── features/
    ├── store/            # Games / Apps / Books screens built on shared tab views
    ├── tabs/             # tab configs: data → domain → custom tab bar
    ├── sections/         # server-driven sections and the section resolver
    ├── banners/          # banner feeds, sliders, kids hero banner
    ├── product/          # product data layer, cards, carousels, grids, product page
    ├── category/         # category list and category pages
    ├── charts/           # top charts
    ├── filters/          # modal and toggle filters, filter state
    ├── kids/             # kids section and age categories
    ├── section_more/     # "See all" pages
    ├── events/           # promo event pages
    ├── search/           # search screen
    ├── reviews/          # reviews (not started)
    └── auth/             # Google Sign-In
tools/                    # mock data generators and Supabase uploader
supabase/                 # SQL migrations for views and their backups
test/                     # unit, widget and contract tests, live fixtures
```

## What's left unfinished

- [ ] Move filtering, sorting and limits from memory into Drift SQL; batch local reads to remove N+1 queries
- [ ] Live pagination on "See all", top charts and category pages
- [ ] Search screen UI on top of the FTS5 index
- [ ] Reviews screens

---

<sub>Not affiliated with or endorsed by Google. Google Play is a trademark of Google LLC. Product names, icons and screenshots in the mock catalog are used for demonstration only.</sub>
