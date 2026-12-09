# RareRoll development handover

Updated: 9 December 2026 (Asia/Singapore). Start here and in [the roadmap](DEVELOPMENT_ROADMAP.md). Historical plans do not authorize new work.

## Phase 12.5 Studio UX - approved for deployment

Branch `phase12-5-studio` starts from main `a3190f1`. Latest local work: [Phase 12.5F](docs/PHASE_12_5F_IMPLEMENTATION_RESULTS.md) adds percentage-based Spawn chances using the shared balancing/locks component, preserves exact no-op weights and absolute override scale, and adds confirmed deletion of verified-unpublished upgrades with reference/completion validation. Direct unpublished effect editing remains available when provenance is verified. Published replacement/retirement requires a versioned contract migration; four current draft-only IDs remain conservatively guarded because rollback history exposes no definition provenance. The report records exact blockers and required solutions; no additive successor workaround remains. Pre-edit checkpoint **368a4d3** preserves accepted [12.5E](docs/PHASE_12_5E_IMPLEMENTATION_RESULTS.md) and all prior work. Forty-six targeted desktop checks, 16 JavaScript tests, 7 PHP tests/14 assertions, ESLint/PHPStan and syntax/diff checks pass; screenshots inspected. The generated **74-file HTTPS package is regenerated and verified**, including E. Manual Studio runs at http://127.0.0.1:8090/admin/. Owner approved Phase 12.5-F and deployment; hosting authentication/backup is pending. No catalog publication, database migration, Flutter change, APK build or Phase 13 work is authorized.

## Phase 12 deployed, 9 December 2026

Owner confirmed physical Android acceptance of Phase 11 APK **1.0.0+6**, satisfying the roadmap gate. Phase 12 is deployed from branch `phase12-worlds`, based on main merge `d5c3e05` ([PR #3](https://github.com/Jols-1/rareroll/pull/3)). Read [Phase 12 results](docs/PHASE_12_IMPLEMENTATION_RESULTS.md).

Worlds follow continuous global stages: Workshop 1, Enchanted Forest 25, Crystal Cavern 50. Optional V1 `worlds` rules configure thresholds, pools/weights, background and durability/coin multipliers. Defaults use neutral multipliers and the existing scene. Active packs keep frozen scaling and income; grandfathered paid queues keep original terms. World discovery history survives rebirth and rollback. Local saves advance to **v8**; the accepted Phase 11 APK remains v7.

Owner-approved migration `20261208153723`, verified **59-file HTTPS website** and additive worlds are live: **release 26 / draft 57, 15 immutable releases**. Fresh defaults use all seven current packs with neutral multipliers. All 14 prior release records, non-world published fields, unpublished owner fields, artwork and protected hosting runtime are unchanged. Private checksum-verified backups remain in ignored `.tmp/phase12-deployment/`. Never publish the entire owner draft incidentally.

Private Android **1.0.0+7**: `.tmp/phase12-private-apk/rareroll-phase12-1.0.0+7.apk`, **66,052,620 bytes**, SHA-256 `b49f4352ff2d85ce6a5b23e3eb9993ab2789ee9bb81631a76d94eb7676eb4d7a`. Signature matches the existing test certificate. Android 16 emulator isolated v7-to-v8 migration, world transition/retention, verified background disk cache, rebirth and cache-only cold restarts pass; actual player data was unchanged during destructive QA. Isolated keys/cache were removed. The signed release restores the existing player. Owner physical-device acceptance of this APK remains pending; no power-loss durability claim.

Verification: 215 Flutter tests, PHP 54 tests/175 assertions, 17 JavaScript tests, static/SQL checks and phone previews pass. Hosted World Management, validation, artwork checksums, rollback-only publish/rollback, stale revisions, CSRF and protected APIs pass. Public downloads remain empty. Phase 13 is not started.

## Phase 11 delivered

Branch `phase11-rebirth` starts from main `6abc253` (merged Phase 10/10.5). Prestige/rebirth, save v7, confirmation UI, CMS rules and simulator support are implemented. Owner-approved live migration `20261208115019`, verified **56-file HTTPS website** and additive prestige configuration are deployed. Last deployment verification: **release 22 / draft 55**, with **14 immutable releases**. Read [Phase 11 results](docs/PHASE_11_IMPLEMENTATION_RESULTS.md).

Fresh preflight found release 19 / draft 53, with unpublished owner edits. Publication added only `prestige` to published release 19, then restored the owner draft with the same addition in one transaction. All previous 13 releases, owner fields, artwork, stages, shops and protected hosting runtime remain unchanged. The unpublished edits remain unpublished. Do not publish the whole draft incidentally. Live validation, publishing/rollback transaction probes, stale revision and CSRF guards pass. Private backups and detailed operational records stay in ignored `.tmp/phase11-deployment/`.

Private Android release **1.0.0+6**: `.tmp/phase11-private-apk/rareroll-phase11-1.0.0+6.apk`, **65,790,476 bytes**, SHA-256 `70e6bc7a7a88da0367169b08e9a8c48e9d527fc4aa6913e7f46116833ee37a45`. Existing test certificate verified; private sideloading only. Public APK downloads remain disabled. The Phase 10 APK and signing material are preserved. Native isolated v6 migration, rebirth persistence, bonuses, Special Card retention, duplicate rejection and cache-only cold restart pass; the actual release restores the existing player's progress. Owner physical-device acceptance is confirmed. No native power-loss durability claim.

Rebirth defaults: first requirement 50, +25 stages per prior rebirth (bounded at Stage 1,000,000); +5% income/manual power; +0.1 percentage point acquisition per rebirth, bonus capped at 25 percentage points and total probability at 100%. Earned bonuses persist independently of later rule changes. -Super Rare- means the existing Special/Helper Cards, retained at Level 1. Failed/unconfirmed writes pause saving; Settings > Retry loading saved progress reloads the authoritative envelope.

Verification: 203 Flutter tests plus 10 settings regressions; PHP 50 tests/157 assertions; 15 JS tests; static analysis, SQL regressions, package/hash checks and phone previews pass. Native QA uses separate keys, removed after testing; original player data was privately backed up and unchanged during destructive QA.

## Compatibility and scope

- Flutter lightweight MVC, native portrait mobile, Android first. No new architecture, package or animation system.
- Local save **v8** (accepted Phase 11 APK: v7), same `rareroll_save` key. Preserve v1-v7 migrations, paid FIFO/progress outside intentional rebirth, inventory, helpers, preferences, catalog IDs and historical snapshots. Missing exact snapshots pause saving and retain originals.
- Shops freeze offers on unlock. Later CMS edits affect future unlocks. Global rebalancing needs a preservation-aware migration in Phase 19.
- Restore local state before background direct Supabase HTTPS synchronization. Native application-support catalog/artwork cache activates atomically. No player accounts/cloud saves or per-action network requests.
- `admin/` PHP/plain JavaScript is authoritative; generated `admin-infinityfree/htdocs/` changes only through `admin/bin/package.py`. Hosted packaging requires `--https-host rareroll.rf.gd`.
- Preserve migration history; Phases 11 and 12 are applied once. Never replay SQL or repair history from historical plans.
- Roadmap order: Prestige, Worlds, Phase 13 Enemy Types and Boss Packs, Phase 13.5 Power Progression and Economy Tuning, then advanced offline progression. Card Mastery and individual card economic effects are deferred. **Phase 12 authorized deployment is complete; Phase 13 requires separate authorization.** Further live changes and public APK publication need separate authorization.

## Operations and private artifacts

Homepage https://rareroll.rf.gd/ ; protected CMS https://rareroll.rf.gd/admin/ . Flutter reads Supabase directly. Reuse approved connections without reading credentials, JWTs, cookies or private profiles. Browser/process availability must be checked rather than assumed.

Current private profiles under `admin/storage/config/`; local startup `admin/bin/start-development.ps1`. Runtime storage, signing files, saves, APKs, backups and supplied `Landing Page.zip` are protected and excluded from Git. Temporary administrator access remains for owner testing; remove it **before public release** using [the removal procedure](docs/TEMPORARY_TEST_ADMIN.md) and [release readiness](docs/RELEASE_READINESS.md). Preserve MFA/publisher checks, CSRF, private schemas and immutable artwork; no service-role key in PHP/Flutter.

## Workspace maintenance

Phase 10.5 is complete. [Cleanup and archive restoration](docs/maintenance/PHASE_10_5_CLEANUP.md), [compact folder map](PROJECT_FILE_INVENTORY.md). Search tracked source first. Never scan caches/builds/private archives routinely. Load only relevant local skills and historical reports needed for a concrete question.

Use `node tool/workspace_cleanup.mjs` for dry run; apply only with builds/previews closed. It preserves valuable outputs by checksum before explicit generated-file removal. Unknown/private/historical trees need separate review. No additional cleanup is part of Phase 12 implementation.

Historical decisions: [Phase 10 shops/save v6](docs/PHASE_10_IMPLEMENTATION_RESULTS.md), [Phase 8 free-spawn rules](docs/PHASE_8_IMPLEMENTATION_RESULTS.md), [admin operations](admin/README.md). Phase 7 visual follow-up remains deferred; legacy imports/merges and Render deployment remain cancelled.
