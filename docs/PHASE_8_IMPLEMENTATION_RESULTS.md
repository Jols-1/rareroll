# Phase 8: automatic pack spawning

> Artifact locations: Phase 10.5 privately archived historical packages, backups and generated build outputs after SHA-256 verification. Original paths/hashes below remain historical identifiers; see [archive restoration](maintenance/PHASE_10_5_CLEANUP.md). Stable private APK copies remain in the workspace.

Date: 3 December 2026 (Asia/Singapore).

Phase 8 migration and Phase 8.5 website deployment were approved and applied on 3 December 2026; current catalog content remains unchanged. See [Phase 8.5 live results](PHASE_8_5_IMPLEMENTATION_RESULTS.md). Phase 9 is not started; Phase 7 presentation work affected by the new loop remains deferred.

## Gameplay

- Removed the Pack Shop screen, dock destination, repeat-purchase button and Auto Buy controls. Retired purchase entrypoints reject requests without spending coins. Hidden legacy ownership/settings remain recoverable in saves.
- `PackGame.ensurePack()` uses the existing active-pack/FIFO path, then weighted local selection. Enabled positive-weight packs participate; zero-weight and disabled packs do not. No network request is made to spawn or resolve a pack.
- A fresh game receives one free pack and keeps its starting coins. Paid packs restored from older saves retain priority, exact rules and partial progress. Unsold cards never block spawning.
- The existing reward transaction still calculates durability, tap/helper bonuses, automation, card quantity, rarity, discoveries and optional helper drops. One completion commits one reward; both tapping and automation are blocked through the opening interval. Excess progress is discarded.
- The controller owns the bounded interval using the shared reveal schedule. Animations do not award cards, sell cards or write saves. Navigation, reduced motion and discarded offscreen effects cannot strand gameplay. The minimized inventory pile and selling actions remain.
- Compatible verified catalogs activate at an opening boundary after the paid FIFO is exhausted. New rules never replace a partly opened pack. The existing cache integrity checks, artwork verification, atomic activation slots and pinned historical snapshots remain.

## Save migration

The strategy was documented before implementation in [PHASE_8_PLAN.md](PHASE_8_PLAN.md).

The save key stays `rareroll_save`; envelope version is now **4**. Versions 1–3 migrate without clearing coins, inventory, permanent discoveries, upgrades, helpers, automation settings or preferences. Old migration defaults now fill missing fields instead of overwriting present fields.

An old active pack finishes at its saved progress. Every purchased queue entry is consumed in FIFO order without another charge, conversion or refund. Random free spawning begins when those entitlements are exhausted. Retired Auto Buy unlock/selection/settings stay serialized, with no new purchases and no invented refund.

Rewards commit before the opening interval and are saved with `openingPending`. A cold restore skips that transient presentation and readies the next pack without replaying rewards. Saving is serialized; reset waits for older writes. Missing historical rules or assets retain the existing recovery behavior: preserve the original save and pause saving rather than substitute another release.

Version 4 saves are rejected safely by the previous APK's newer-save guard. Downgrading the APK is not a supported save migration; keep a pre-upgrade device backup when performing a manual APK downgrade.

## Admin and compatibility

Pack spawning edits the existing stable ID/name, enabled state, finite weight, durability, minimum/maximum reward count and independent per-card rarity odds. The list calculates each effective spawn probability. Existing card artwork upload, immutable release bindings, authentication, publisher permissions, optimistic revisions, history and rollback remain in use. Pack artwork was not configurable in the existing contract; its existing rendered assets are preserved.

The public contract remains **schemaVersion 1**, with optional `spawnEnabled` and `spawnWeight`. Older APKs ignore these additive fields and continue receiving their supported prices and paid-loop rules. A spawn-disabled pack stays in the catalog for old clients and saved assets. Legacy V1 Beginner single-card/recovery-floor checks remain; removing those restrictions needs a separate client contract decision.

Absent historical fields mean enabled=true and provisional weights **60 / 25 / 10 / 4 / 1** for Beginner / Basic / Advanced / Premium / Legendary. Other pack IDs default to 1. Effective probability is enabled weight divided by the total eligible weight. Card rarity odds are separate and still total 100% per pack.

Price editing and price display were removed from Pack Management. Existing positive prices remain hidden compatibility data. Saving unfinished drafts remains possible; publishing an empty/invalid spawn pool is blocked in PHP checks and authoritative SQL validation. Types, finite ranges, positive rarity pools and all previous release compatibility checks remain enforced.

## Verification

- Full Flutter suite: **166 tests passed**. Updated obsolete paid-loop assertions and kept focused coverage for rewards, helpers, sales, preferences, catalogs, FIFO migration, lifecycle and portrait geometry. Includes 10,000 seeded weighted selections and 20,000 openings with periodic restoration.
- Flutter analysis: clean. Focused checks also cover asynchronous catalog activation after the final paid pack, empty/invalid spawn pools, rapid input, cold restoration during a committed opening and unsold-card continuation.
- PHP: **36 tests, 91 assertions passed**; PHPStan level 9 clean. JavaScript syntax and ESLint clean.
- Offline PostgreSQL VM: all migrations and publication/security tests passed, with and without the platform RLS helper. Verified additive fields, malformed/empty pool rejection, independent rarity validation, preserved legacy prices, public projection and rollback to historical payloads.
- Admin Playwright check: local PHP with mocked authenticated API; status, fractional weights, effective probabilities, durability, unchanged rarity odds, hidden legacy price preservation and negative form validation passed. This is separate from the SQL/auth tests; it is not a live publish.
- Production Flutter Web entrypoint, without injected player state: **320×568, 390×844 and 430×932** passed free opening/respawn, stable anchor, growing unsold inventory and selling. Coins stayed at 30 through three openings. No browser page errors. Screenshots are in [qa/phase8](qa/phase8).
- Android build/install/hot restart and subsequent hot reload succeeded on the existing **Android 16/API 36 x86_64 emulator**, debug mode. Using the existing local save without reset or injected state, native acceptance preserved coins and **9 progress**, cold-launched with **no active default network**, completed one pack (**5 to 6 openings**), spawned its successor with unsold cards, then cold-launched again without repeating rewards. Network settings were restored. [Native evidence](qa/phase8/android-acceptance.json) and [screenshot](qa/phase8/android-offline.png) are retained. Initial native testing also observed the previous v3 save becoming v4; the final offline run starts from the migrated v4 save. No physical-device performance or iOS claim is made.

The complete suite retains an existing collection-dialog hit-test warning during an unrelated scroll/close check; its assertions pass. The deferred Phase 7 large-text presentation review is not declared complete by Phase 8 checks.

## Original deployment preparation (completed through Phase 8.5)

Read-only live verification found **active release 12, draft revision 30, ten historical releases**, newer than the handover. None were changed. Both live catalog function bodies match their reviewed baseline versions.

Prepared migration: [20261203152629_rareroll_pack_spawning.sql](../supabase/migrations/20261203152629_rareroll_pack_spawning.sql). SHA-256: `c4df57f264d6175492bc62d2455c7bab7fe3de69979af33c1ddf77bae611db81`.

It replaces only the existing validation/release functions, adding spawn validation and explicit field projection. A preflight guard rejects changes to either reviewed function body. It does not change table schemas, grants, Auth membership, artwork policies, current pointers, draft content or historical release rows.

Prepared HTTPS code package: `.tmp/phase8-admin/htdocs/`; ZIP: `.tmp/phase8-admin-release.zip`. ZIP SHA-256: `e553fbeb2876042ad461b2bf1e507f63e4bd858f772077a9ba6f4cf38f3c8089`. **28 allowlisted files**, manifest checked; runtime configuration, credentials, sessions and uploaded assets are excluded. Generated `admin-infinityfree/htdocs/` is refreshed from authoritative `admin/`.

After explicit approval:

1. Re-read live versions, back up the hosted code/private configuration and retain database/release/artwork recovery references. Do not overwrite newer user content with test fixtures.
2. Recheck migration/function hashes and apply only this new migration; do not replay prior migrations. Recheck grants, MFA, publisher restrictions and artwork access.
3. Replace hosted code with the reviewed HTTPS package while preserving protected configuration, sessions/uploads and the temporary administrator policy. Verify hosted login and spawn draft editing.
4. Edit the current draft's intended spawn settings, review effective probabilities and card pools, then publish through the existing optimistic version workflow only when authorized. No test catalog is preselected for publication.
5. Verify the published payload in both the Phase 8 client and previous APK. Historical rollback appends a new release using the selected historical payload; never delete or rewrite releases.

No release APK has been rebuilt or replaced by Phase 8; the earlier release APK remains the old paid-loop artifact. A new distributable build should follow the approved configuration/deployment decision. Temporary test administrator removal remains governed by the existing public-release gate.

The approved migration is recorded as `20261203152629`; its prepared SQL hash is unchanged. The 47-file Phase 8.5 package supersedes the earlier 28-file package. Transactional live publish/rollback and stale HTTP guards pass while active release 12/draft 30 remain unchanged. Fresh private APK results are recorded in the Phase 8.5 report.
