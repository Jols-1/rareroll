# RareRoll

Flutter card-pack game. Milestone 6 adds persistent save/load and Helper Cards.

## Play

- Start with 30 coins and buy a Beginner Pack for 10 coins.
- All five tiers are available when affordable. Each pack has its own price, tap requirement, card-count range, and rarity odds.
- Each reward rolls its rarity separately, then chooses equally among eligible cards of that rarity. Duplicates are allowed.
- Sell individual copies or all owned cards to fund more packs.
- Open **Collection** to see discoveries and owned quantities. Selling does not erase discoveries.
- Buying a pack keeps the shop open and adds one paid pack to a shared stack in purchase order. Keep buying while you can afford it, including while another pack is partly opened.
- Use **Go to packs** and tap the pack or the fixed **Tap Bar** at the bottom. The first pack is ready automatically; completing it brings up the next paid pack without another charge or selection button. Each tap affects only one pack.
- Open **Upgrades** from gameplay to buy Tap Strength: +1 progress per tap per level, up to level 10. Prices start at 30 coins and double each level. The effect applies immediately without resetting active progress; excess progress is discarded after one opening.
- **Auto-Tapper** adds 0.5 progress/sec per level while a paid pack is active. It pauses when no pack is in the stack.
- When no pack is active or stored, upgrades must leave enough coins plus sellable inventory value to afford a Beginner Pack. This prevents spending the last recovery funds on an upgrade.

### Helper Cards

Rare bonus drops from eligible packs (Beginner 0%, Basic 0.2%, Advanced 0.5%, Premium 1%, Legendary 2%). Helpers are **non-sellable persistent buffs** awarded in addition to ordinary card rewards.

| Helper | Effect per level |
|---|---|
| Swift Hand | +25% manual tap progress |
| Clockwork Owl | +25% auto-tapper speed |
| Golden Dealer | +10% coin sale bonus |
| Pack Whisperer | -10% required opening progress |

Each helper can be upgraded up to level 5 by finding duplicates. View all helpers and active bonuses in the **Helpers** tab.

### Save system

**Progress is saved automatically.** Coins, inventory, discoveries, upgrades, helpers, active pack progress, and the purchase queue persist across app restarts via `shared_preferences`. Clear save data from the menu screen with confirmation.

## Local admin connection

Follow [admin setup](admin/README.md), start MySQL, then run:

```powershell
C:/xampp/php/php.exe -S 127.0.0.1:8090 -t admin/public
```

Open http://127.0.0.1:8090 and publish a valid catalog. Draft changes do not affect the game.

```powershell
flutter pub get
flutter run -d chrome
```

The game loads `http://127.0.0.1:8090/catalog.php` at startup. Android emulators use `10.0.2.2` instead. Override the endpoint when needed:

```powershell
flutter run -d chrome --dart-define=CATALOG_URL=http://127.0.0.1:8090/catalog.php
```

On a USB Android device, run `adb reverse tcp:8090 tcp:8090` and use the same URL override in a debug build. Android permits cleartext HTTP in debug builds only; use HTTPS for releases.

The menu shows whether the published or bundled catalog is in use. An unavailable, unpublished, or invalid API falls back to seven bundled original cards. **Reload catalog** is available before the first purchase. After that, catalog updates apply next launch so a paid pack cannot change mid-opening.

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

Card prices and sale values are placeholders, not final economy balancing. Native platform builds still need device verification.
