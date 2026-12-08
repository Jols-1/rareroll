# Phase 8.25 cleanup report

Status: completed safe cleanup and organization; Phase 8.5 has not started. No runtime source, gameplay, UI, economy, migrations, saves, authentication or live service was changed.

## Inventory and changes

Initial inventory: **11,310 files**, **3,554,267,556 bytes**, excluding `.git/`. The detailed before/after JSON censuses were privately archived during [Phase 10.5](PHASE_10_5_CLEANUP.md); original paths and SHA-256 are retained in its external archive manifest. Initial Git state: [git-status-before.txt](git-status-before.txt). Counts include ignored files and dependency caches, not just repository source.

- Removed **23 untracked root `.local-*.log` files**, all identifiable local test/build/preview output. Reclaimed **468,290 bytes** (457.3 KiB). Exact paths and reasons: [removed.json](removed.json).
- Relocated **24 historical reports** to `docs/history/`; deleted no historical reports or tests. Updated relative Markdown links, root navigation and operational references. Exact moves: [relocated.json](relocated.json).
- Added the authoritative root `DEVELOPMENT_ROADMAP.md`, history index and repository navigation. README describes the current free-spawn loop; HANDOVER identifies Phase 8.5 as next, with Phase 8 deployment still gated. AGENTS no longer directs sessions to the missing old spec.
- Added ignore rules for local agent state, Android intermediates, dependency caches, admin runtime storage, private hosted configuration and local PHAR tooling. Existing tracked files were not untracked or reverted.
- Expected duplicated deployment code/assets remain reproducible through `admin/bin/package.py`; [duplicate-review.json](duplicate-review.json) records matching content without deleting required copies.

## Preserved / approval items

Private configuration, credentials, `.tmp/`, browser state/backups, verified deployment archives, release APKs, QA captures and build artifacts referenced by historical evidence remain intact. Do not blanket-delete those directories. Selecting individual private backups or historical evidence for permanent deletion requires owner approval.

During Phase 8.25, automatic approval review rejected recursive deletion of `.widget_preview/build`; it was left intact at that time. Phase 10.5 separately authorized generated-file housekeeping with an explicit plan and per-file deletion after protection checks; see that report for the current state.

Retired pack-purchase no-op entrypoints remain because tests still reference their rejection behavior; paid FIFO and save compatibility logic are required. No dead-code removal was asserted without proving the caller/migration boundary. Asset declarations/imports are unchanged; no assets were removed without reliable reachability evidence.

## Verification

- Flutter analysis clean; **166 tests pass**, including legacy save/FIFO, catalog/cache, spawn and inventory coverage.
- PHP **36 tests / 91 assertions pass**; PHPStan level 9 clean. PHPUnit parses the relevant PHP sources; a separate full source syntax sweep is recorded below.
- PostgreSQL VM regressions pass; no live SQL or hosting actions performed.
- HTTPS deployment packaging matches all **28 allowlisted files**; authoritative source and generated deployment remain aligned.
- Local Markdown targets checked across active/history/root/admin/database documentation. No unresolved local links after report creation.
- No Dart edits: hot reload is unnecessary for this documentation/output-only cleanup.

## Limits

This is a conservative cleanup, not permission to destroy private or historical artifacts. Most disk usage remains in reproducible caches and preserved APK/evidence trees. No architecture rewrite or dependency change was made. Large-cache deletion can be a separate approved housekeeping step after preserving exact release artifacts.

After census: **11303 files** (including this run's inventory/report artifacts and newly regenerated test outputs). Raw before/after byte changes include test cache churn; attributable reclaimed space is the deletion-manifest total above.

Full PHP syntax sweep: all 13 authoritative public/source PHP files passed.
