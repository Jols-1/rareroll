# RareRoll development handover

Updated: 8 December 2026 (Asia/Singapore). Start here and in [the roadmap](DEVELOPMENT_ROADMAP.md). Historical versions and plans do not authorize new work.

## Current delivery

Phase 10 upgrade shops remain deployed. Last authenticated verification (4 December): migration `20261203184641`, 54-file HTTPS website, catalog **release 19 / draft 51**, 13 immutable releases. Newer owner-authored release 18 content was preserved outside the additive `upgrades` field. Public APK downloads remain disabled. Phase 11 is not authorized.

[Phase 10 results](docs/PHASE_10_IMPLEMENTATION_RESULTS.md) are authoritative for implementation, live preservation, test results, backup hashes and delivery. Feature commit `f373f60`, [PR #2](https://github.com/Jols-1/rareroll/pull/2) from `phase10-upgrade-shops` to `main`; Phase 10.5 finalization authorizes a reviewed maintenance commit/push to the existing branch, with no merge or deployment.

Private test APK **1.0.0+5** remains at `.tmp/phase10-private-apk/rareroll-phase10-1.0.0+5.apk`: **65,642,864 bytes**, SHA-256 `519c7fb21721ae0b9189e11d51af8b23a8cd3a365b01d49b1673748a3a121323`. Existing Android Debug certificate, private sideloading only. Generated `build/` copies are disposable after checksum preservation. Owner physical-device testing remains the next product validation.

Native release-19 synchronization and restart checks passed: 30 coins, 12 cards, Stage 1 progress 2/5 and preferences preserved after one opening. Emulator was closed without reset. Last Phase 10 delivery checks: 192 Flutter tests, PHP 49 tests/147 assertions, 13 JavaScript tests, analysis/static/SQL/package checks and phone previews passed. See the cleanup report for this task's independently rerun checks.

## Compatibility and scope

- Flutter lightweight MVC, native portrait mobile, Android first. No architecture, gameplay, economy or animation changes in cleanup.
- Save envelope **v6**, key `rareroll_save`; retain migrations, paid FIFO/progress, inventory, helpers, preferences, catalog IDs and historical snapshots. Missing exact historical snapshots preserve original saves and pause saving.
- Shops freeze offers when unlocked. Later CMS edits affect future unlocks. Global rebalancing needs an explicit preservation-aware contract migration in Phase 19.
- Local state restores before background direct Supabase HTTPS synchronization. Native catalog/artwork cache uses application support `rareroll_catalog_v1/<endpoint-hash>` with atomic activation. No player accounts/cloud saves.
- `admin/` is authoritative PHP/plain JavaScript; generated `admin-infinityfree/htdocs/` changes only through `admin/bin/package.py`. Packaging does not deploy. Hosted packages require `--https-host rareroll.rf.gd`.
- Preserve migration history. Phase 8.5/9/10 migrations are applied; never replay SQL or repair history from old plans. No live Supabase, hosting, APK publication or Phase 11 work is authorized here.

## Operations and private artifacts

Homepage https://rareroll.rf.gd/ ; protected CMS https://rareroll.rf.gd/admin/ . Flutter uses the existing Supabase project directly, bypassing InfinityFree. Reuse approved connections; never read credentials, JWTs, cookies, session files or private profile values.

Current private profiles remain under `admin/storage/config/`; development startup is `admin/bin/start-development.ps1`. Runtime storage, signing files, saves, earlier private APKs and the supplied `Landing Page.zip` are protected. Browser/process availability must be checked rather than assumed.

Temporary administrator access remains during owner testing. Remove it **before public release**, following [the account removal procedure](docs/TEMPORARY_TEST_ADMIN.md) and [release readiness](docs/RELEASE_READINESS.md). Do not disable it during cleanup. Preserve publisher checks, MFA, CSRF, private schemas and release-bound artwork. No service-role key in PHP/Flutter; no paid services or legacy website restoration.

## Phase 10.5 housekeeping

Phase 10.5 cleanup is complete; reviewed maintenance changes are authorized for commit/push. Safe cache cleanup, approved checksum-verified private archiving, compact documentation and exploration exclusions are recorded in [the cleanup report](docs/maintenance/PHASE_10_5_CLEANUP.md). [Compact structure and sizes](PROJECT_FILE_INVENTORY.md) replace the full inventory. Historical original paths in reports resolve through the private archive manifests; the current APK and configuration remain local.

Use `node tool/workspace_cleanup.mjs` for a dry run, `--apply` only with builds/previews closed. It preserves outputs before deleting explicit generated files and leaves unknown/historical/private trees alone. Future builds/tests regenerate the required caches; no APK rebuild was performed for housekeeping.

The detailed pre-cleanup handover is retained privately in ignored `.tmp/phase105/`. Earlier implementation decisions remain in [Phase 8 results](docs/PHASE_8_IMPLEMENTATION_RESULTS.md), [Phase 8.5 results](docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md), [Phase 9 results](docs/PHASE_9_IMPLEMENTATION_RESULTS.md) and [admin operations](admin/README.md). Phase 7 visual follow-up remains deferred after the free-spawn loop change. Legacy content imports/merges and Render deployment remain cancelled.

Read-only finalization check (8 December): public release 19 with three upgrade shops; hosted upgrade module hashes match; homepage/CMS login reachable; anonymous protected APIs return 401 and public APK list is empty. Draft/migration/history were not queried again. PR #2 remains open/unmerged; Phase 11 remains unstarted.
