# RareRoll development roadmap

Phase 8 free weighted pack spawning and Phase 8.25 cleanup are implemented. The approved Phase 8 migration is applied live as `20261203152629`.

## Phase 8.5 - deployed and verified

- Supplied public landing at `/` and protected CMS at `/admin/` deployed to InfinityFree.
- Grouped/mobile navigation, cards/rarities/weighted spawning, artwork, configuration/import/export, economy insights, publication/history, status and future module readiness verified live.
- Private immutable APK metadata registry implemented. Public downloads stay disabled pending separate owner approval and temporary administrator removal.
- Authenticated and anonymous checks, current API/client contract, all authored artwork and rolled-back publish/rollback verification pass. Release 12/draft 30 and 10 immutable releases remain unchanged.
- Final deployment backup integrity and 47/47 code hashes verified; protected configuration unchanged.
- PHP 43 tests/109 assertions, static checks, economy/SQL regressions, Flutter analysis and all 166 Flutter tests pass.
- Fresh private Android APK 1.0.0+2 built, signature-verified and updated in place on Android. Cached save/progress/free-spawn checks pass. Live parser/artwork checks pass separately; native release-12 activation was not confirmed.

Details and exact artifact/backup hashes: [Phase 8.5 results](docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md).

## Phase 9 - deployed, 4 December 2026

Stage progression, capped scaling, progressive pack eligibility, deterministic milestones, save v5, HUD feedback and CMS stage editing are implemented and verified. Versioned optional V1 rules preserve historical catalogs and old APKs. Owner-approved migration `20261203172745` and the verified 50-file website are deployed. Hosted Stage Management saved draft 31 and published release 17; every original catalog field and all ten prior releases are preserved. Hosted/anonymous checks and rolled-back publication/rollback pass; public APK downloads remain disabled.

Private Android release 1.0.0+4 built and signature-verified using the existing test certificate; physical Android testing is the owner's next validation. Phase 8.5 native synchronization gap is closed: Android downloaded/cached live release 12 and activated it at the controller boundary using cloned state, with persisted save unchanged. See Phase 9 evidence and the bounded download deadline adjustment.

[Phase 9 implementation/migration report](docs/PHASE_9_IMPLEMENTATION_RESULTS.md).

## Phase 10 - deployed, 4 December 2026

From main `5e0ce94`: progressive shops with permanent configurable 70%-ceil unlocks, repeated reusable upgrade effects, sale-only Critical Coins, multiple independent Auto Tappers on the shared scheduler, additive percentage bonuses and x1/x10/x100/MAX purchasing are implemented. Save v6 migrates old levels once and freezes unlocked contracts; Auto-Sell, stages, inventory, active packs and offline catalogs remain compatible.

Owner-approved migration `20261203184641` and the verified 54-file admin package are live. Upgrade rules published as release 19 / draft 51; all newer user content from release 18 and every historical release are preserved. Hosted publishing/rolled-back rollback, security and native release-19 synchronization pass. Private release APK 1.0.0+5 uses the existing test certificate; public downloads stay disabled. Flutter 192 tests, PHP 49/147, JavaScript 13, analysis/static/SQL/package checks and phone previews pass.

Frozen shops do not receive later CMS cost/power/offer edits. Global rebalancing needs an explicit preservation-aware contract migration; comprehensive balancing remains Phase 19. PR #2 merged at `6abc253`; owner physical-device testing remains a release follow-up. Phase 11 delivery is recorded below.

[Phase 10 report and save migration](docs/PHASE_10_IMPLEMENTATION_RESULTS.md).

## Phase 10.5 - completed workspace maintenance, 8 December 2026

Generated caches/build outputs cleaned after checksum preservation; approved historical artifacts moved to a private external archive. Compact entry documents, tracked-source-first exploration boundaries, editor exclusions and a dry-run cleanup tool reduce future context and disk overhead. Gameplay, saves, migrations, animation, hosted code and public downloads are unchanged. [Cleanup results and archive restoration](docs/maintenance/PHASE_10_5_CLEANUP.md).

Finalization: reviewed maintenance commit/push authorized on the existing feature branch. Read-only verification confirms public release 19, matching hosted upgrade modules, protected anonymous APIs and empty APK downloads. PR #2 subsequently merged at `6abc253`; authenticated draft/migration/history checks were not repeated.

## Phase 11 - Prestige / Rebirth, deployed 8 December 2026

From main `6abc253`, branch `phase11-rebirth`. Save v7 adds an earned-bonus ledger and an atomic, persisted rebirth transaction. Rebirth resets run progression, ordinary inventory, upgrades/automation and pack state while retaining lifetime history, preferences and permanent Special/Helper ownership at Level 1. Provisional requirements are Stage 50 + 25 per prior rebirth; rewards are additive +5% income/+5% manual power and configurable acquisition chance. CMS Prestige Management, optional catalog rules, offline synchronization and economy previews are implemented. Owner-approved migration `20261208115019` and verified 56-file HTTPS package are live. Only prestige was added to published release 19, producing release 22; draft 55 retains the owner's unpublished edits. All 13 earlier releases, artwork and private runtime are unchanged. Private Android 1.0.0+6 is built with the existing test certificate; public downloads stay disabled. [Implementation and delivery verification](docs/PHASE_11_IMPLEMENTATION_RESULTS.md).

## Phase 12 - Linear Worlds, deployed 9 December 2026

Owner accepted Phase 11 APK 1.0.0+6 on physical Android before implementation. Branch `phase12-worlds` starts from main `d5c3e05`. Workshop (1), Enchanted Forest (25) and Crystal Cavern (50) follow continuous global stages. Configurable pools, weights, backgrounds and multipliers reuse existing stage, artwork, catalog and economy systems. Save v8 retains lifetime world discoveries; rebirth returns to the first world and retains earned bonuses. Opening/paid contracts and frozen shops remain protected.

Owner-approved migration `20261208153723` and verified 59-file HTTPS website are deployed. Only additive worlds were published as release 26; draft 57 retains unpublished owner fields, and all 14 prior release records/artwork remain unchanged. Hosted validation, artwork, publication/rollback and protected API checks pass. Private APK **1.0.0+7** is signature-verified with the existing test certificate. Native isolated save v8 migration, transitions, background caching, rebirth and cold restarts pass; physical-device acceptance is pending. Public APK downloads stay disabled. Further live changes need separate approval. No Phase 13 implementation. [Phase 12 implementation and checks](docs/PHASE_12_IMPLEMENTATION_RESULTS.md).

## Phase 12.5 - Studio UX and QoL, deployment approved

From main `a3190f1`: the owner accepts the general Phase 12.5E interface. [Phase 12.5F](docs/PHASE_12_5F_IMPLEMENTATION_RESULTS.md) adds percentage-based Spawn chances with deterministic balancing/locks and exact no-op/absolute-override preservation, plus confirmed deletion and direct effect editing for verified-unpublished definitions. Published replacement/retirement remains blocked by the current immutable ID/type/shop contract; rollback-ambiguous draft IDs need an authoritative history-provenance API. These require separately authorized database/gameplay work; no validators were bypassed. Accepted [12.5E](docs/PHASE_12_5E_IMPLEMENTATION_RESULTS.md) and [12.5D](docs/PHASE_12_5D_IMPLEMENTATION_RESULTS.md) functionality is retained. Checkpoint **368a4d3** preserves E. Targeted desktop, JavaScript/PHP/static checks pass; screenshots inspected. Generated **74-file HTTPS copy is current and verified**. Owner F acceptance and deployment approval are received; authenticated hosting backups/deployment are pending. No Flutter, database migration, publication, live deployment or Phase 13 work.

## Prioritized progression

1. Phase 11: Prestige/Rebirth delivered and accepted on the owner's physical Android device.
2. Phase 12: Linear Worlds deployed; private APK 1.0.0+7 awaits owner physical-device acceptance.
3. Phase 13: Enemy Types and Boss Packs, subject to separate authorization.
4. Phase 13.5: Power Progression and Economy Tuning, after Phase 13.
5. Phase 14: Advanced offline progression.

Card Mastery and individual card economic effects are deferred. No secondary currencies, prestige skill trees or new character artwork are included. Values remain provisional; comprehensive balancing remains Phase 19. Do not proceed to Phase 13.
