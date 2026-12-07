# RareRoll workspace map

8 December 2026 (Asia/Singapore). Metadata-only filesystem census, including hidden/ignored files; excludes `.git/` and directory links. Sizes are apparent bytes, not allocated disk blocks. Temporary test/cache churn affects snapshots.

Start with [HANDOVER.md](HANDOVER.md) and [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md). Search tracked source first; do not recursively explore caches, private storage, dependencies or archives during normal development.

**4,956 files / 558,204,871 bytes (0.558 GB)** after Phase 10.5; before: 12,320 files / 5.478 GB.

| Folder | Files | MB | Purpose |
| --- | ---: | ---: | --- |
| .agents | 2,036 | 40.13 | Local skills/references; load selectively |
| .dart_tool | 149 | 1.23 | Retained package metadata/browser state |
| .idea | 5 | 0.00 | Local editor settings |
| .playwright-cli | 268 | 9.61 | Private browser state and unique evidence retained |
| .tmp | 777 | 313.58 | Private APKs, profiles/probes and operational scratch retained |
| .vscode | 3 | 0.00 | Shared exclusions; personal launch/tasks ignored |
| .widget_preview | 43 | 0.21 | Generated scaffold; build caches removed |
| (root files) | 14 | 0.09 | Authoritative entry docs, pubspec/lock and supplied ZIP |
| admin | 638 | 84.48 | Authoritative PHP/JavaScript plus private runtime/dependencies |
| admin-infinityfree | 57 | 0.33 | Generated deployment; private runtime protected |
| android | 48 | 35.90 | Android source/config and local intermediates |
| assets | 28 | 13.23 | Bundled artwork, audio, font and metadata |
| build | 4 | 0.14 | Historical diagnostic report and tiny generated metadata |
| docs | 334 | 31.18 | Active reports, historical decisions and canonical QA evidence |
| ios | 50 | 0.07 | iOS source/config |
| lib | 56 | 0.39 | Flutter models/controller/views/services |
| linux | 10 | 0.02 | Existing platform scaffold; not a development target |
| macos | 34 | 0.23 | Existing platform scaffold; not a development target |
| supabase | 347 | 27.07 | Migrations, regressions and local tooling |
| test | 25 | 0.16 | Preserved regression tests |
| tool | 4 | 0.02 | Developer utilities and tested cleanup tool |
| web | 8 | 0.04 | Existing preview scaffold; not a product target |
| windows | 18 | 0.07 | Existing platform scaffold; not a development target |

Required source/configuration lives in `lib/`, `assets/`, `test/`, native platform source, `admin/`, `supabase/migrations/`, developer tools and root configuration. Regenerable build/cache files were removed from explicit safe targets. Mixed temporary/browser/runtime trees remain protected. No dead source/assets were confirmed; dynamic catalog/audio assets and compatibility paths remain.

The former full inventory, old maintenance censuses, historical previews, deployment ZIPs/backups and duplicate QA captures are privately archived. [Cleanup report, checks and restoration](docs/maintenance/PHASE_10_5_CLEANUP.md). Do not regenerate a full path inventory for ordinary development.
