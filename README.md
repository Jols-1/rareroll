# RareRoll

Start here: [current handover](HANDOVER.md), [development roadmap](DEVELOPMENT_ROADMAP.md), [admin setup](admin/README.md), [database workflow](supabase/README.md). Active documents are in `docs/`; older reports are preserved under `docs/history/`. Cleanup manifests and outstanding review items are in `docs/maintenance/`.

Portrait-first Flutter idle collectible-card game. Phase 8 replaces pack purchasing with continuous free weighted spawning. See [Phase 8 results and deployment requirements](docs/PHASE_8_IMPLEMENTATION_RESULTS.md).

## Play

- New games keep 30 starting coins and automatically receive a free pack. Packs have separate spawn weights, durability, reward count ranges and card rarity odds.
- Tap the pack or bottom Tap Bar. Rewards commit once; the next pack spawns after the opening sequence. Unsold cards remain in the minimized pile and never block the loop.
- Existing purchased packs finish in saved FIFO order before random free spawning. Partial progress and purchase-time catalog rules are preserved.
- Each reward rolls rarity, then chooses equally among eligible cards of that rarity. Duplicates are allowed. Sell cards from finds or Collection; discoveries stay permanent.
- Upgrades still spend coins. Tap Strength and Auto-Tapper use the same opening transaction; excess progress is discarded after each pack. Background/closed-app time is not simulated.
- Pack Shop and Auto Buy controls are removed. Legacy Auto Buy settings remain in saves without further spending.

### Automation and settings

- Auto-Sell costs 500 coins to unlock and starts off. It sells only new ordinary rewards, retaining existing inventory, discoveries and Special Cards.
- Auto-Tapper works through the automatically spawning pack loop while the app runs in the foreground.
- Settings retains music/effects volume, vibration opt-in, reduced motion, save/retry and confirmed reset. Existing artwork, audio and tap feedback are preserved.

### Helper Cards

Rare bonus drops from eligible packs (Beginner 0%, Basic 0.2%, Advanced 0.5%, Premium 1%, Legendary 2%). Helpers are **non-sellable persistent buffs** awarded in addition to ordinary card rewards.

| Helper | Effect per level |
|---|---|
| Swift Hand | +25% manual tap progress |
| Clockwork Owl | +25% auto-tapper speed |
| Golden Dealer | +10% coin sale bonus |
| Pack Whisperer | -10% required opening progress |

Each helper can be upgraded up to level 5 by finding duplicates. View all helpers and active bonuses in **Special Cards**.

### Save system

**Progress is saved automatically.** Save version 4 preserves coins, inventory, discoveries, upgrades, helpers, automation and preferences. Older paid active packs and queues restore without another charge. Restoring a committed opening skips its presentation and never repeats rewards. Writes remain serialized; missing pinned catalogs, unreadable data and newer saves are kept without overwriting them. See [migration decisions](docs/PHASE_8_PLAN.md).

## Published configuration and offline play

Flutter reads Supabase directly and restores local state before network synchronization. Verified catalogs/artwork remain persistently cached with atomic activation and historical save references. Paid packs retain their rules; compatible staged updates activate at an opening boundary after paid queues finish. Additive V1 spawn fields remain safe for previous APKs, retaining legacy prices and validation.

Phase 8's migration and HTTPS admin package are prepared locally and require explicit approval before live application or hosted replacement. Read current versions before deployment. See [handover](HANDOVER.md), [Phase 8 results](docs/PHASE_8_IMPLEMENTATION_RESULTS.md), and [catalog/cache implementation](docs/history/PHASE_6_5D_IMPLEMENTATION_RESULTS.md).

Start the PHP admin with `./admin/bin/start-development.ps1`. Default Flutter runs need no PHP server or URL override. `CATALOG_URL` and `SUPABASE_PUBLISHABLE_KEY` are explicit development overrides; only public project identity is shipped. Historical MySQL configurations/backups must not replace the approved Supabase catalog.

### Historical local-server workflow (explicit overrides only)

Follow [admin setup](admin/README.md), start MySQL, then run:

```powershell
C:/xampp/php/php.exe -S 127.0.0.1:8090 -t admin/public
```

Open http://127.0.0.1:8090 and publish a valid catalog. Draft changes do not affect the game.

```powershell
flutter pub get
flutter run -d chrome
```

To explicitly test the preserved legacy server instead of Supabase, override the endpoint:

```powershell
flutter run -d chrome --dart-define=CATALOG_URL=http://127.0.0.1:8090/catalog.php
```

On a USB Android device, run `adb reverse tcp:8090 tcp:8090` and use the same URL override in a debug build. Android permits cleartext HTTP in debug builds only; use HTTPS for releases.

An unavailable or invalid API keeps the verified local catalog. Fresh installs play from the seven bundled cards offline. The controller allows reload only before the session starts; later updates stage for safe startup boundaries. Missing or incompatible saved snapshots preserve the original save and pause saving.

Published prices, card counts, taps, rarities, probabilities, sale values, eligibility, and uploaded PNG/JPEG/WebP art are supported. Built-in SVG illustrations ship with the game. The InfinityFree deployment is not used by the game.

For a browser preview without launching Chrome:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080
```

## Implementation and checks

The lightweight MVVM structure remains in `lib/features/pack_opening/`. `GameCatalog` validates published data; `CatalogRepository` uses `http`; `flutter_svg` renders the original bundled artwork. Pack rules and random draws remain independent of widgets and injectable for tests.

```powershell
flutter analyze
flutter test
flutter build web
```

Tests cover paid purchases, reward counts at both endpoints, rarity boundaries, eligible pools, sales, discoveries, invalid catalogs, HTTP failure fallback, catalog locking, and responsive gameplay at small screens and enlarged text. The catalog fixture comes from the PHP admin seed.

Bundled pack prices have been tuned against the current card pool; further playtesting may change them. Web and Android release builds pass. Windows needs host symlink support, and native platforms still need device verification and production packaging.

Run `dart run tool/economy_simulation.dart` for a seeded 500,000-opening report. See [release verification](docs/RELEASE_READINESS.md) for economy results and platform limits, and [the UI redesign plan](docs/history/UI_REDESIGN_PLAN.md) for the design reference.

The collector's desk redesign is implemented: responsive gameplay, distinct pack wrappers, paper card frames, collection grid/detail sales, and refreshed shop, progression and settings screens. See [redesign verification](docs/history/UI_REDESIGN_VERIFICATION.md).

The **Game UI & Visual Polish** follow-up now has its first slice: a framed opening table, compact animated wallet, non-blocking reward feedback and real initialization loading. Cards and game rules are preserved. See the [phased visual plan and verification](docs/history/GAME_UI_VISUAL_POLISH.md); main-menu and secondary-screen composition refinements are the next phases.

Current presentation direction: [Earth-inspired Phase 1–2 implementation and evidence](docs/history/EARTH_PRESENTATION_PHASES_1_2.md). Later visual phases remain listed there.

Phase 3.5 optimization and approved tap/rarity updates: [measured results, cleanup, and verification](docs/history/PHASE_3_5_OPTIMIZATION.md). Phase 4 Shop and Upgrades is complete: [implementation, screenshots and verification](docs/history/PHASE_4_SHOP_UPGRADES.md).

Phase 5 Collection and Special Cards: [screenshots, save compatibility, tests and browser measurements](docs/history/PHASE_5_COLLECTION_SPECIAL_CARDS.md).

Phase 6 presentation and interface polish: [screenshots, tests, save compatibility, and the permitted audio asset gap](docs/history/PHASE_6_PRESENTATION.md). [Locally synthesized audio, playback, and volume controls](docs/history/PHASE_6_PROCEDURAL_AUDIO.md) are integrated.
