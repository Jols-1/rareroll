# Phase 10: progressive upgrade shops and multiple Auto Tappers

> Artifact locations: Phase 10.5 privately archived historical packages, backups and generated build outputs after SHA-256 verification. Original paths/hashes below remain historical identifiers; see [archive restoration](maintenance/PHASE_10_5_CLEANUP.md). Stable private APK copies remain in the workspace.

Date: 4 December 2026 (Asia/Singapore). Base: main `5e0ce94`; work branch `phase10-upgrade-shops`.
Status: owner-approved live deployment complete at release 19 / draft 51. Private Android release 1.0.0+5 built and signature-verified; final native/Git delivery is recorded below. Public APK downloads remain disabled. Phase 11 is excluded.

## Rules and durable contracts

The revised user design supersedes prior Phase 10 proposals. Optional V1 root `upgrades` contains schemaVersion 1, a default completion percentage, ordered shops and reusable definitions. Shops reference globally unique stable upgrade IDs. Each definition has name/description, a supported effect type, maxLevel, baseCost, costGrowth, powerPerLevel and (for Auto Tappers) intervalMs. Each belongs to exactly one shop. No characters/artwork, secondary currency, critical tapping damage, automatic upgrade buying or upgrade milestones are introduced.

Unlock requires `ceil(upgrade count * completionPercent / 100)` fully maxed upgrades in the latest unlocked shop. Default 70%. Unlocks are permanent; previous shops remain selectable and all purchased effects stay active. The entire offer list, limits, prices, powers and unlock threshold freeze when each shop unlocks. Later configuration changes apply to shops not yet unlocked. Reordering future shops is supported. Existing IDs/types/ownership cannot be removed or changed in a new publication; historical rollback remains available. Frozen offers also survive rollback to a catalog without the new field.

Cost recurrence: first cost = baseCost; next cost = ceil(previous cost * costGrowth). Prices are precomputed once per definition; no cross-platform pow rounding dependency. Level effect = powerPerLevel * level. Percent powers are fractions (0.01 = 1%). Tap bonuses, including the existing manual Special Card bonus, add before flooring final manual power. Automatic damage bonuses add and multiply tapper damage; existing Owl speed modifies attack intervals. No new speed upgrade type is added. Numeric bounds: 32 catalog shops, 128 definitions, 32 offers/shop, max level 1000, intervals 50ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â€šÂ¬Ã…â€œ60000ms and the existing exact coin cap. Every definition must have a finite, affordable maximum; each shop's cheapest completion path must fit the provisional one-trillion-coin budget. This is a bounded feasibility guard, not Phase 19 balancing.

Critical Coins applies only to ordinary-card sale proceeds, including Auto-Sell. Provisional rule: one chance roll per sale action or Auto-Sell opening batch, not per individual copy in Sell All. Chance sums and caps at 100%; a successful roll adds a base +100% sale value plus purchased additive bonus. Special Cards and direct milestone coins are ineligible. Sale removal and all credited proceeds remain one model transaction. This bounds large inventory sales without per-copy loops.

The existing controller ticker schedules all tappers. Each tracks an independent saved elapsed phase; attacks are counted arithmetically, never by one timer per unit or a per-attack loop. Fractional combined damage accumulates; only one pack can complete in an action. Excess damage is discarded at the existing opening boundary. Cooldowns persist across manual completions and pause during opening/background intervals; there is no offline catch-up. Existing automatic feedback presents aggregated committed progress.

## Save migration

Save envelope becomes v6. Versions 1ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â€šÂ¬Ã…â€œ5 retain their existing migration steps and all coins, inventory/discoveries, Special Cards, stages, paid FIFO, active progress, preferences and Auto-Sell. The model imports old tap strength and Auto-Tapper levels into the original workshop's frozen offers exactly once; derived calculations use the ledger rather than adding old levels a second time. Legacy first offers keep old +1 tap/level and 0.5 automatic damage/sec/level with old 30/200 doubling costs and ten-level limits. New saves store frozen shop definitions, levels and per-tapper clock phases; legacy mirror fields remain for compatibility tooling. Invalid state is rejected through the existing save-preservation path; there is no destructive reset.

## Verification and review

- Flutter: **192 tests passed** across the full suite; the **33-test catalog suite passed again** after strengthening its new v6/offline assertions. Coverage includes ceil unlocking, retained shops, repeated types, additive percentages, independent intervals, opening pauses/manual completions, Critical Coins and Auto-Sell integrity, bulk costs/duplicate callbacks/overspend/caps, v1?5 migration, persisted phases and historical rollback. Offline repository restart preserves the optional configuration and nonlegacy purchased level. Existing tests are retained; no assertions were weakened.
- Flutter analysis clean. Phone widget checks include 320?568 with 2? text scaling and purchase targets at least 48 logical pixels. No package, architecture or gameplay presentation dependency was added.
- PHP: **49 tests / 147 assertions**, PHPStan clean. JavaScript: **13 tests**, ESLint clean. The shared default fixture matches Dart/JavaScript and is validated by PHP and SQL.
- Both in-memory PostgreSQL variants pass all existing security/catalog tests plus upgrade schema/privacy, ownership/type immutability, numeric feasibility, safe future edits, publication and historical rollback. These are offline VM tests, not live migration evidence.
- Visible Chrome, real Flutter `lib/main.dart`, debug web build, phone viewports **320/390/430**: restored prior MAX purchase retains 0 coins / level 1 / tap power 2, unaffordable MAX quotes show the next price, and navigation works. No new page errors in the final preview sequence. This browser profile uses its own existing local test save; no real player state was injected. Frozen descriptions from that save correctly remain unchanged after a default edit.
- Visible Chrome, local authoritative PHP with mocked authenticated APIs, **390/1440**: invalid interval blocked without save, bulk cost 30690 verified, shop/tapper creation and ordering, inherited percentages, optimistic revision save, unchanged other catalog fields and independent-tapper economy preview pass. Screenshots: `docs/qa/phase10/`.
- CLI economy smoke: stages 1/15, five seeded samples, legacy levels plus Foundry tapper and percentage/Critical Coins upgrades, reduced motion. Actual model transactions and individual attack timing execute successfully. These provisional samples are not a balance acceptance target.
- Bounded review traced model ? controller/ticker ? purchases/UI ? save/catalog ? PHP/SQL projection. Fixed stale bulk callbacks, unaffordable zero-cost MAX labels, long-interval starvation after manual completion, future ownership/capacity validation and escaping of editable IDs. Scoped regression/static checks pass. No remaining material local finding; hosted and native Phase 10 verification remain external gates. No physical-device performance claims.

## Reviewed deployment and configuration

Prepared migration: `supabase/migrations/20261203184641_rareroll_upgrade_shops.sql`. Private invoker validators plus guarded copies of the existing validation/projection functions; no tables, Auth policies, grants, user catalog content, artwork or release pointers are seeded or changed. New publication guards stable IDs/types/ownership; explicit historical rollback bypasses that forward-edit guard while retaining shape/privacy validation. Existing immutable migration files are unchanged.

Reviewed Phase 9 function-body guards were validated before execution. Fresh approved preflight found release 18 / draft 50; Supabase MCP OAuth refresh remained unavailable, so authenticated dashboard operations were used. Dashboard-only indentation changes and exact body comparisons are documented below; future guards must inspect actual live source hashes in `migration-execution.json`.

Authoritative `admin/` was packaged into the generated `admin-infinityfree/htdocs/` and checked. Final HTTPS ZIP: `.tmp/phase10-admin-final.zip`, **54 allowlisted files plus manifest**, archive integrity and all file hashes verified. Configuration, sessions, artwork uploads, APKs, backups and tooling are excluded. It was uploaded and all 54 hosted hashes verified after deployment.

The additive proposal `.tmp/phase10-upgrades-addition.json` contains only root `upgrades`, matching the shared fixture: Workshop (6 offers, max 5 required at 70%), Foundry (4, max 3 required), Laboratory (4, max 3 required). Merge this one field into a freshly read approved draft; never import a starter catalog over live authored cards/packs/stages. Existing players retain their frozen Workshop contract; old APKs ignore the optional field and continue their existing rules. This preserves catalog compatibility, not downgrade support for a newer v6 player save.

| Upgrade ID | Type | Max | Base cost / growth | Power per level | Interval |
| --- | --- | ---: | --- | --- | --- |
| `legacy_tap` | tapFlat | 10 | 30 / 2.0 | 1.0 | ? |
| `legacy_auto` | autoTapper | 10 | 200 / 2.0 | 0.05 | 100 ms |
| `workshop_tap_percent` | tapPercent | 20 | 50 / 1.25 | 0.01 | ? |
| `workshop_critical_chance` | criticalChance | 10 | 100 / 1.3 | 0.01 | ? |
| `workshop_critical_bonus` | criticalBonus | 10 | 120 / 1.3 | 0.1 | ? |
| `workshop_auto_percent` | autoPercent | 20 | 100 / 1.25 | 0.02 | ? |
| `foundry_tap` | tapFlat | 20 | 1000 / 1.2 | 2.0 | ? |
| `foundry_auto` | autoTapper | 20 | 2000 / 1.2 | 2.0 | 1000 ms |
| `foundry_tap_percent` | tapPercent | 20 | 1200 / 1.2 | 0.02 | ? |
| `foundry_auto_percent` | autoPercent | 20 | 1500 / 1.2 | 0.03 | ? |
| `laboratory_tap` | tapFlat | 30 | 10000 / 1.15 | 5.0 | ? |
| `laboratory_auto` | autoTapper | 30 | 15000 / 1.15 | 5.0 | 750 ms |
| `laboratory_chance` | criticalChance | 20 | 10000 / 1.15 | 0.01 | ? |
| `laboratory_bonus` | criticalBonus | 20 | 12000 / 1.15 | 0.1 | ? |

All values are provisional and configurable. Percent powers are fractional. Comprehensive rebalancing remains Phase 19.

| Artifact | SHA-256 |
| --- | --- |
| `supabase/migrations/20261203184641_rareroll_upgrade_shops.sql` | `230efae80b36b25272e36cef7d5a4e70c533a169ef1d2e3700124a674a27b649` |
| `.tmp/phase10-admin-final.zip` | `5ed74f2f3944804f24d1c82dc0e83dbcfe4419ff9855dc5ccdb29ad1a89995ac` |
| `.tmp/phase10-upgrades-addition.json` | `d331b259e20a82869baba54f9267f41fe2a2fa1d5b9192f9c2e7fb8458df4a0f` |

Machine-readable review-time hashes are retained in `docs/qa/phase10/predeployment.json`. Owner approval covered migration, code replacement, additive publication, verification, private APK build and GitHub delivery. The supplied `Landing Page.zip` remains untouched and outside the intended change set.

## Owner-approved deployment, 4 December 2026

Live preflight found newer user content at release 18 / draft 50 (12 releases). Draft and publication were identical. Updated card names/memberships, pack/spawn values and stage milestones were retained; the proposal was merged into this fresh baseline, never the earlier release-17 snapshot. Original payload MD5 `50ecb7704293750ad2f65ea8869a124f` and historical-release aggregate MD5 `dadeb8137a6d9d7d81d4b6fe73f5f382` are unchanged after excluding the additive upgrade field.

Supabase MCP OAuth refresh remained unavailable. Existing authenticated dashboard sessions were used, with the owner privately restoring the RareRoll application login. Migration `20261203184641` was applied once with atomic new migration-history registration. Dashboard editing reindented SQL; exported stored source and all four function bodies match the reviewed file after stripping line indentation. No history repair/replay, credential reading, Auth/policy weakening or paid service activation. Private validators remain denied to client roles.

Before replacement, private deployment backup `.playwright-cli/rareroll-before-phase10-20261204.zip` verified all 50 prior code hashes and unchanged protected configuration. The approved 54-file package was uploaded/extracted through InfinityFree File Manager. Post-deployment private backup `.playwright-cli/rareroll-phase10-verified-20261204.zip` verifies all 54 code hashes, the exact manifest and unchanged private/runtime files. Catalog/release payload backup remains private under `.tmp/phase10-deployment/`.

Hosted Upgrade Management saved draft **51** and published release **19**. Only the new `upgrades` field changed. The 13 immutable releases include every prior payload unchanged. Live transaction-only save/publication, invalid-configuration rejection and rollback to historical release 18 passed; all probe mutations were rolled back, leaving release 19 / draft 51 unchanged. Sequence gaps from rolled-back inserts are expected. Hosted bulk/effective previews, independent-tapper economy, 390/1440 layout, eight artwork images, CSRF rejection, protected portal/APIs and public catalog checks pass. Private/source paths remain denied or redirected; public APK releases are empty.

Evidence: `docs/qa/phase10/predeployment-backup.json`, `hosted-code-verification.json`, `migration-execution.json`, `live-verification.json` and focused hosted screenshots. These are browser/live-service and database-transaction evidence; native results follow separately.

## Frozen offers and future economy rebalancing

Unlocking a shop freezes its complete offer list, costs/curves, effect powers/types, maximum levels and completion threshold in that player's save. Editing these definitions in the CMS affects future unlocks and new players; it does not rebalance shops already unlocked. Adding an offer to an already unlocked shop also does not inject it into existing frozen contracts. Prefer a new future shop for additive progression. A future global rebalance needs an explicit, tested save/contract migration with a policy for preserving purchased value and permanent unlocks; Phase 10 intentionally does not provide that migration. Phase 19 must account for coexisting frozen cohorts. Rollback preserves purchased contracts rather than reverting player power.

## Private Android release

Fresh actual `lib/main.dart` release build **1.0.0+5**: `build/app/outputs/flutter-apk/app-release.apk`. Stable private copy: `.tmp/phase10-private-apk/rareroll-phase10-1.0.0+5.apk`. Size **65,642,864 bytes**, SHA-256 `519c7fb21721ae0b9189e11d51af8b23a8cd3a365b01d49b1673748a3a121323`. APK v2 signature matches the existing Android Debug test certificate; API 24+, target 36, three ABIs. No credential/signing change or public distribution. Prior release APK hash remains unchanged.

Native Android emulator/live Supabase verification downloaded release 19 (eight cards/seven packs), verified disk-cache restoration and controller activation at an opening boundary. The probe used a cloned existing save without a SaveRepository and verified the raw persisted player save hash remained unchanged. Separate funded in-memory native fixtures passed old-level migration, permanent shop unlocking, MAX/x10 exact costs, duplicate-callback rejection, multiple owned tappers, clock/ledger restoration and ordinary-card Critical Coins. This is functional emulator evidence, not physical-device or performance evidence.

The actual release APK updated the existing installation without reset/uninstall. It restored 30 coins, 11 ordinary cards, Stage 1 progress 1/5, the unfinished Beginner Pack, zero legacy upgrade levels and audio/motion preferences. Native x10 showed 30690 coins and was disabled; MAX showed one affordable 30-coin level without any purchase. One real pack completion advanced Stage 1 from 1/5 to 2/5 and ordinary cards from 11 to 12, retaining 30 coins. Cold restart preserved that result without duplicate rewards and showed cached catalog v19. Save now was exercised; the emulator was closed without reset. Details are in `private-release-apk.json` and focused Android screenshots. Host memory pressure caused an Android System UI Wait prompt; selecting Wait recovered it without a reset. Gradle memory limits were invocation-local; no project toolchain or global system configuration was changed.

## Git review and delivery

Intended source/tests, generated code tree and redacted durable QA evidence are reviewed for `phase10-upgrade-shops`, based on main `5e0ce94`. Supplied landing ZIP, private profiles, sessions, catalog backups, APKs, downloaded tools and temporary probes are excluded. Synthetic test identities are retained. Screenshots contain no account information or PNG metadata. Gitleaks staged diff is clean; complete changed-file scanning found six package-manifest SHA-256 values, each checked against its packaged file, with zero remaining findings after private fingerprint-only exclusions. No scanner exceptions/tools are committed. No Phase 11 work or merge to main is authorized by this delivery request.

Committed and pushed on `phase10-upgrade-shops`; implementation/deployment commit `f373f60`. [Pull request #2](https://github.com/Jols-1/rareroll/pull/2) is open against `main` for review. No merge was performed. Final working-tree checks retain only the owner-supplied untracked landing archive.
