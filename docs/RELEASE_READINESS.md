# Milestones 7–8 verification

Date: 1 December 2026. Milestones 0–6 are confirmed complete by the developer. Milestone 7's existing workspace implementation was reviewed and retained.

## Delivered

- Opt-in Auto-Sell (500 coins) and Auto-Buy (1,000 coins), separate unlock/toggle states, explicit Auto-Buy tier, funded purchases only when the FIFO queue is empty.
- Unified manual/automatic completion, one paid pack per update, discarded overflow, bounded deltas and no background/offline earnings.
- Saved automation settings, reduced motion, tier pack colors/marks and reveal transitions; Settings includes save/retry and confirmed reset.
- New bundled games start with 30 coins. Existing saves retain their balances; resetting progress remains an explicit player action.
- Repeat-purchase tier now survives restart. A catalog missing a saved ordinary card, discovery or paid pack blocks restoration and keeps the original save instead of silently deleting assets.
- Reset waits for pending writes; a lifecycle save during reset cannot rewrite old progress. Gameplay displays actual save status.
- Release builds use the bundled catalog unless `CATALOG_URL` is explicitly supplied. Debug builds retain the local admin connection. Published admin data remains authoritative when configured; this task does not overwrite admin databases.
- Web title, description, language and install metadata now identify RareRoll.

## Bundled economy

Card values, rarity weights, card counts, required progress and paid ownership rules are preserved. Prices were tuned to the existing seven-card pool. The original proposed prices substantially exceeded expected ordinary-card sale proceeds on higher tiers.

Run `dart run tool/economy_simulation.dart` to reproduce 100,000 openings per tier with seed 20261201. Results exclude Helper sale bonuses.

| Tier | Price | Expected sale | Simulated sale | Losing openings | Expected net/base progress |
|---|---:|---:|---:|---:|---:|
| Beginner | 10 | 18.36 | 18.32 | 0.0% | 0.84 |
| Basic | 32 | 48.45 | 47.92 | 68.5% | 0.91 |
| Advanced | 100 | 138.50 | 137.97 | 68.8% | 1.28 |
| Premium | 275 | 359.80 | 361.01 | 72.8% | 1.70 |
| Legendary | 750 | 927.00 | 918.11 | 58.4% | 2.21 |

Every tier increases expected net coins per opening and per base progress point. Higher tiers have considerable variance; a positive average does not guarantee each opening is profitable. Every possible minimum reward can fund at least one Beginner Pack after sale. This prevents the paid loop from stranding the player after an unlucky expensive opening. Upgrades and convenience unlocks also protect recovery funds.

The seven-card catalog is small and high-tier income depends on rare rewards. Further tuning should use playtesting and additional original pools, rather than treating simulation as proof of enjoyable pacing. Configured admin catalogs can have different economics; the simulation above applies to the bundled catalog.

## Verification and platform limits

- `flutter analyze`: no issues. `flutter test --reporter expanded`: all 92 tests passed.
- `dart run tool/economy_simulation.dart`: 500,000 sampled openings; results above. The separate state/accounting regression runs 20,000 actual paid openings with periodic restarts.
- `flutter build web --release --no-wasm-dry-run`: passed. The optional Wasm compatibility dry run stalled during the first attempt and was stopped; the shipped web output is JavaScript/CanvasKit. Wasm output is not verified.
- `flutter build apk --release`: passed; local artifact `build/app/outputs/flutter-apk/app-release.apk` (48.2 MB as reported by Flutter).
- Release Chrome browser smoke check: initial 30 coins, three paid Beginner purchases, purchase disabled at zero coins, four taps saved through refresh, FIFO stack restored, exactly three openings, empty stack disabled, sale/discovery retention, charged repeat, reduced-motion persistence and reset cancellation. No browser runtime errors or console errors on the release build.
- Browser navigation/screenshots cover every tab at 320 × 568, 390 × 844, 768 × 1024, 844 × 390 and 1440 × 900. Screenshots were inspected at narrow portrait, landscape and desktop. The scrollable content stays usable; narrow/short screens require scrolling to see pack art and rewards, which the redesign plan addresses.
- A development hot restart successfully recompiled the app. The release browser flow above supplies the live interaction verification.
- The new long-run test exercises 20,000 mixed-tier openings, sales, exact coin accounting, no reward after an empty tap, and periodic restarts. Additional cases cover repeat tier restoration, missing catalog assets, recovery funds and reset/save races.
- Existing widget coverage includes small portrait, landscape, desktop, 200% text, reduced motion, automation toggles and reset cancellation.
- Windows release build is blocked by this machine's disabled symlink support. Flutter requests Windows Developer Mode. No system setting was changed.
- No Android/iOS physical device is connected. iOS and Linux builds require their respective host toolchains and were not run here.
- Android's current release configuration uses the template debug signing key and `com.example.rareroll`. An APK build can validate compilation, but store distribution needs the owner's application ID and signing credentials.
- Generated launcher icons remain Flutter placeholders. Supply approved RareRoll icon artwork before store submission; the separate UI redesign plan covers the next visual pass.
- No store upload, hosting deployment or publication was performed.

UI redesign planning is in [UI_REDESIGN_PLAN.md](history/UI_REDESIGN_PLAN.md).
# Required before public release: remove temporary test access

- [ ] Disable membership for temporary administrator `9c28ce29-3ce4-4e16-9aa8-b5c0af3947ac` (`olanders111@gmail.com`).
- [ ] Remove the `admin` alias mapping from protected hosted configuration and ban/revoke the test Auth account's sessions.
- [ ] Verify zero MFA-exempt members, denial for the old test session, and mandatory TOTP/publisher access for the main administrator.
- [ ] Preserve published card IDs and released artwork; retain a banned Auth record if ownership references prevent safe deletion.

Follow the exact procedure in [Temporary test administrator](TEMPORARY_TEST_ADMIN.md). The release-readiness report below is historical.

