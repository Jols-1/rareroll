# Phase 11: Prestige and Rebirth

Implemented and deployed with owner approval on `phase11-rebirth` from main `6abc253`, 8 December 2026. Migration `20261208115019`, the verified 56-file website and additive prestige configuration are live as release **22 / draft 55**. Private Android **1.0.0+6** is built and tested. Public APK distribution remains disabled; Phase 12 is not started.

## Behavior and compatibility

Rebirth requires Stage **50 + 25 × prior rebirths**, with the requirement bounded at Stage 1,000,000. Opening resolution must finish first. The Rebirth screen is reached through the game HUD and requires explicit confirmation. It lists the exact reset/retention scope and previews current/next bonuses.

Each rebirth resets coins to the catalog starting balance, stage/progress, ordinary inventory, shops/purchases, Auto Tappers, Critical Coins upgrades, Auto-Sell/legacy automation, paid FIFO, active pack and transient opening state. It starts a valid free Stage 1 pack. Lifetime discoveries and pack-opening statistics, preferences, previous rebirths/bonuses and permanent Special Card ownership remain. Existing Special/Helper Cards are the current permanent leveled-card system used for “Super Rare”; owned levels return to 1. No new artwork or individual card economic effects were added.

Provisional rewards are additive **+5% coin income**, **+5% manual power**, and **+0.1 percentage point acquisition chance** per rebirth. The accumulated acquisition bonus defaults to a 25-percentage-point cap; final pack probability is always capped at 100%. Income covers ordinary sales/Auto-Sell and milestone coins, excluding the starting balance. Existing whole-number rounding is retained. Repeated reward additions are normalized to avoid floating-point drift at power thresholds.

Optional V1 `prestige` configuration contains `firstStage`, `stageIncrease`, `coinBonus`, `tapBonus`, `specialChanceBonus`, `maxSpecialChanceBonus` and `schemaVersion`. Historical catalogs without it use provisional defaults without changing their serialized payloads. First stage is 2–1,000,000; scaling 0–1,000,000; fractional reward fields 0–1; increment cannot exceed its cap. A safety bound allows up to one million rebirths. Earned bonuses are stored, not recomputed after CMS edits or rollback; lowering a future acquisition cap never removes an earned bonus.

Save **v7** migrates v1–v6 without granting retroactive rebirths. Save key, historical upgrade contracts, paid queues outside intentional rebirth, catalog IDs and migrations are retained. Newer saves still fail safely in older binaries. Catalog cache/artwork reconstruction carries the optional rules; offline cache restoration is covered by regression tests.

## Atomicity and ownership

The existing controller owns a single-flight transaction with an expected rebirth count. It stops gameplay/saves, invalidates stale catalog callbacks, cancels timers and waits for queued writes. A separate model candidate resets the run and adds rewards, then one complete save envelope is persisted before activation. Duplicate callbacks, reset and save requests cannot overtake it. Disposal after the durable write does not replay the reward.

An unconfirmed write keeps the old visible run and pauses saving, preventing a possibly committed rebirth from being overwritten. Settings → **Retry loading saved progress** reloads the authoritative envelope. This uses the existing SharedPreferences single-key storage boundary; no claim of tested native power-loss durability is made. There are no per-action remote requests or new packages/layers.

## CMS, migration and package

Prestige Management uses existing draft revision, CSRF, validation, publish/history/rollback boundaries. Invalid draft rules display safe provisional defaults with a warning. Unknown fields/private data are rejected. Both the Dart simulator (`--rebirths=N`) and CMS economy scenario account for rebirth bonuses; scenarios assume current rules, while actual saved earned ledgers may differ.

- Applied migration: [20261208115019_rareroll_prestige.sql](../supabase/migrations/20261208115019_rareroll_prestige.sql), SHA-256 `70ee8671e13653e2b8390e55bfcab6e22d7a420ee1119ab260565f1866a5e9d3`.
- Deployed HTTPS package: `.tmp/phase11/admin-release.zip`, **56 allowlisted files plus manifest**, SHA-256 `2f150b35b0cce9fc52e44b41c19a0c7a457b9b5cfe67f7ff885b36dda3bb9cef`. Generated only through `admin/bin/package.py`; default and HTTPS trees/checks/ZIP integrity pass. Runtime secrets/data, tests, APKs and tools are excluded.
- Applied additive configuration: `.tmp/phase11/prestige-addition.json`; only `prestige` was published. Fresh draft 53 contained unpublished owner edits, so one guarded transaction saved published release 19 plus prestige, published release 22, then restored the owner draft plus prestige as revision 55. All 13 previous release payloads and every other draft/published field compare exactly. Release sequence gaps are historical; do not renumber.

The migration transaction guards both catalog function bodies against reviewed local and recorded actual live Phase 10 hashes before changing validation/projection. It adds one private, client-denied helper; signatures, existing grants, locking, tables, Auth and policies remain. Drift aborts the whole migration. No historical migration is rewritten.

**Approved execution:** fresh raw body guards differed from older recorded hashes only through indentation. Both bodies were compared to reviewed Phase 10 logic before refreshing the two guard lists; migration operations were unchanged. The applied source and history statement match the committed file byte-for-byte; exact function transformations were verified. No old migration/history repair or replay occurred. Private catalog and hosting backups were created before changes and checked by SHA-256/ZIP CRC; 56 deployed code hashes match the package and protected runtime hashes are unchanged. Backup paths and sensitive records remain ignored under `.tmp/phase11-deployment/`.

## Verification and limits

- Dart analysis clean; **203 Flutter tests pass**, covering eligibility, repeated rebirths, exact reset/retention, actual acquisition rolls, milestone/ordinary income, bonus precision/caps, legacy saves, cached optional rules, failed/unconfirmed writes, queued-save/reset races, disposal and duplicate callbacks. Phone widget tests cover cancel/confirm and 320px enlarged text.
- PHP **50 tests / 157 assertions**, PHPStan level 9, **15 JavaScript tests** and changed-module ESLint pass. Legacy Store tests used an isolated disposable loopback MySQL fixture, then shut it down and removed only its task-owned data. Existing databases/profiles were untouched.
- PostgreSQL VM regressions pass with/without the platform helper, including prestige publication, invalid/unknown-field rejection, private helper denial and historical rollback. The additive delivery regression also proves unpublished draft preservation; live SQL verification is described below.
- Flutter Web local fixture at **320/390/430px** verified cancel, confirmed rebirth, actual browser save/reload, ownership levels, lifetime openings and a free new pack. A network-disabled browser also tapped and saved progress locally after rebirth. CMS browser checks used mocked APIs and verified limits, navigation, revision and preservation of unrelated fields. Hot restart was executed. These checks preceded the native delivery below; no performance claim. Existing `/game` web initial-route reload warning was avoided by reloading at `/`; routing changes remain out of scope.
- Simulator smoke run with two rebirths completed using actual model transactions. Ten existing settings/reset tests pass after the full-reset warning was updated to name permanent rebirth progress. Bounded implementation review, changed-file secret scan and 258 local Markdown links pass. Private configuration, signing material, existing APKs and archives remain protected.

Preview limits: debug hot restart logged a disposed `EngineFlutterView` assertion during engine replacement, then restarted successfully and retained the rebirth save. The network-disabled browser could not fetch its audio/favicon assets; gameplay and local saving continued. These are web debug/asset-serving observations, not native durability or performance evidence. Task-owned preview/test servers and browsers were closed.

## Live and native delivery verification

Hosted Prestige Management loads with valid defaults and zero catalog issues. Invalid increment/cap submission is blocked before POST. Stale publish/rollback requests return 409; missing CSRF returns 403. Real valid publication, invalid configuration rejection, rollback to historical release 19 and restoration to prestige release 22 passed inside a rolled-back transaction. Current release/draft/history stayed 22/55/14. Anonymous catalog/history return 401; public downloads return an empty list. Live code and database recovery backups are verified privately.

Private release APK: `.tmp/phase11-private-apk/rareroll-phase11-1.0.0+6.apk`, **65,790,476 bytes**, SHA-256 `70e6bc7a7a88da0367169b08e9a8c48e9d527fc4aa6913e7f46116833ee37a45`. Existing test signing certificate matches Phase 10; signature verification passes. Built once with the existing production entrypoint and catalog endpoint, versionCode 6, minSdk 24, targetSdk 36. No upload or release registry change.

On the reused Android 16 emulator, one disposable debug harness used separate SharedPreferences keys and the real model/controller/native storage. It downloaded/cached release 22, migrated a v6 fixture, rebirthed once, rejected a duplicate callback, retained two Special Cards at Level 1, lifetime 777 openings and preferences, and persisted exact +5%/+5%/+0.1-percentage-point bonuses in v7. Rebirth correctly used the live configured starting balance **3000**, distinct from the bundled 30. A process kill/cold restart used the disk cache only and restored the rebirth. The actual player v6 save was cloned for migration checks, privately backed up, and checksum-identical throughout destructive QA. Isolated keys and the task-owned in-app backup were then removed.

The exact preserved release APK replaced the harness without uninstall/reset. It restored the player's **30 coins, 12 cards, Stage 1 progress 2/5**, music 35%, effects 65%, reduced motion/vibration off. The release UI saved the migrated progress and was cold-restarted for restoration verification. These are emulator functional checks; physical-device acceptance and native power-loss durability remain untested. Emulator System UI briefly timed out under build load; choosing Wait restored it without app data loss.

[Native restored fixture](qa/phase11/native-rebirth-restored.png), [hosted Prestige Management](qa/phase11/hosted-prestige-390.png).

[Machine-readable checks](qa/phase11/verification.json), [eligible Rebirth screen](qa/phase11/rebirth-390.png), [restored rebirth](qa/phase11/rebirth-restored-390.png), [mocked CMS](qa/phase11/admin-prestige-390.png).

Roadmap priority is Prestige → Worlds → Boss Packs → advanced offline progression. Card Mastery and individual card economic effects are deferred. No Worlds, secondary currency, prestige skill tree, advanced offline earnings or Phase 12 feature is included.
