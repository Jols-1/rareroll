# RareRoll development handover

Updated: 8 December 2026 (Asia/Singapore). Start here and in [the roadmap](DEVELOPMENT_ROADMAP.md). Historical plans do not authorize new work.

## Phase 11 delivered

Branch `phase11-rebirth` starts from main `6abc253` (merged Phase 10/10.5). Prestige/rebirth, save v7, confirmation UI, CMS rules and simulator support are implemented. Owner-approved live migration `20261208115019`, verified **56-file HTTPS website** and additive prestige configuration are deployed. Current catalog is **release 22 / draft 55**, with **14 immutable releases**. Read [Phase 11 results](docs/PHASE_11_IMPLEMENTATION_RESULTS.md).

Fresh preflight found release 19 / draft 53, with unpublished owner edits. Publication added only `prestige` to published release 19, then restored the owner draft with the same addition in one transaction. All previous 13 releases, owner fields, artwork, stages, shops and protected hosting runtime remain unchanged. The unpublished edits remain unpublished. Do not publish the whole draft incidentally. Live validation, publishing/rollback transaction probes, stale revision and CSRF guards pass. Private backups and detailed operational records stay in ignored `.tmp/phase11-deployment/`.

Private Android release **1.0.0+6**: `.tmp/phase11-private-apk/rareroll-phase11-1.0.0+6.apk`, **65,790,476 bytes**, SHA-256 `70e6bc7a7a88da0367169b08e9a8c48e9d527fc4aa6913e7f46116833ee37a45`. Existing test certificate verified; private sideloading only. Public APK downloads remain disabled. The Phase 10 APK and signing material are preserved. Native isolated v6 migration, rebirth persistence, bonuses, Special Card retention, duplicate rejection and cache-only cold restart pass; the actual release restores the existing player's progress. Owner physical-device acceptance remains a release follow-up. No native power-loss durability claim.

Rebirth defaults: first requirement 50, +25 stages per prior rebirth (bounded at Stage 1,000,000); +5% income/manual power; +0.1 percentage point acquisition per rebirth, bonus capped at 25 percentage points and total probability at 100%. Earned bonuses persist independently of later rule changes. �Super Rare� means the existing Special/Helper Cards, retained at Level 1. Failed/unconfirmed writes pause saving; Settings > Retry loading saved progress reloads the authoritative envelope.

Verification: 203 Flutter tests plus 10 settings regressions; PHP 50 tests/157 assertions; 15 JS tests; static analysis, SQL regressions, package/hash checks and phone previews pass. Native QA uses separate keys, removed after testing; original player data was privately backed up and unchanged during destructive QA.

## Compatibility and scope

- Flutter lightweight MVC, native portrait mobile, Android first. No new architecture, package or animation system.
- Save **v7**, same `rareroll_save` key. Preserve v1�v6 migrations, paid FIFO/progress outside intentional rebirth, inventory, helpers, preferences, catalog IDs and historical snapshots. Missing exact snapshots pause saving and retain originals.
- Shops freeze offers on unlock. Later CMS edits affect future unlocks. Global rebalancing needs a preservation-aware migration in Phase 19.
- Restore local state before background direct Supabase HTTPS synchronization. Native application-support catalog/artwork cache activates atomically. No player accounts/cloud saves or per-action network requests.
- `admin/` PHP/plain JavaScript is authoritative; generated `admin-infinityfree/htdocs/` changes only through `admin/bin/package.py`. Hosted packaging requires `--https-host rareroll.rf.gd`.
- Preserve migration history; Phase 11 is applied once. Never replay SQL or repair history from historical plans.
- Roadmap order: Prestige ? Worlds ? Boss Packs ? advanced offline progression. Card Mastery and individual card economic effects are deferred. **Phase 12 is not authorized or started.** Further live changes and public APK publication need separate authorization.

## Operations and private artifacts

Homepage https://rareroll.rf.gd/ ; protected CMS https://rareroll.rf.gd/admin/ . Flutter reads Supabase directly. Reuse approved connections without reading credentials, JWTs, cookies or private profiles. Browser/process availability must be checked rather than assumed.

Current private profiles under `admin/storage/config/`; local startup `admin/bin/start-development.ps1`. Runtime storage, signing files, saves, APKs, backups and supplied `Landing Page.zip` are protected and excluded from Git. Temporary administrator access remains for owner testing; remove it **before public release** using [the removal procedure](docs/TEMPORARY_TEST_ADMIN.md) and [release readiness](docs/RELEASE_READINESS.md). Preserve MFA/publisher checks, CSRF, private schemas and immutable artwork; no service-role key in PHP/Flutter.

## Workspace maintenance

Phase 10.5 is complete. [Cleanup and archive restoration](docs/maintenance/PHASE_10_5_CLEANUP.md), [compact folder map](PROJECT_FILE_INVENTORY.md). Search tracked source first. Never scan caches/builds/private archives routinely. Load only relevant local skills and historical reports needed for a concrete question.

Use `node tool/workspace_cleanup.mjs` for dry run; apply only with builds/previews closed. It preserves valuable outputs by checksum before explicit generated-file removal. Unknown/private/historical trees need separate review. No additional cleanup is part of Phase 11 deployment.

Historical decisions: [Phase 10 shops/save v6](docs/PHASE_10_IMPLEMENTATION_RESULTS.md), [Phase 8 free-spawn rules](docs/PHASE_8_IMPLEMENTATION_RESULTS.md), [admin operations](admin/README.md). Phase 7 visual follow-up remains deferred; legacy imports/merges and Render deployment remain cancelled.
