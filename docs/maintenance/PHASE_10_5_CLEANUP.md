# Phase 10.5 cleanup

Completed 8 December 2026 (Asia/Singapore). No runtime source, gameplay, economy, animations, saves, IDs, migrations, dependencies or live services changed. The owner-supplied `Landing Page.zip` remains untouched and ignored. Finalization authorizes only the reviewed maintenance commit and push; no deployment or publication.

| Workspace snapshot | Files | Apparent bytes |
| --- | ---: | ---: |
| Before | 12,320 | 5,478,236,271 |
| After | 4,956 | 558,204,871 |

Workspace reduction: **4.920 GB**. New external archive objects: **0.468 GB**; net apparent data reduction across workspace plus archive: **4.452 GB** (archive manifests add about 1 MB). These are byte sums, not measured filesystem free space. Baseline includes bootstrap audit helpers; tests temporarily regenerated caches before deletion.

## Removed and archived

- Deleted **6,897 generated files / 4,575,267,754 bytes** from explicit Flutter/Android build/cache targets. Before deletion, SHA-256 copies preserved **43 valuable outputs**: APKs, symbols, mappings, verification and release metadata. Exact duplicate outputs share archived objects.
- With owner approval, archived **441 historical files** (full inventory included); removed **440 originals / 394,050,833 bytes**. Includes seven old preview trees, deployment/hosting ZIPs, private inventory and two redundant tracked maintenance censuses. The copied full root inventory was replaced with the compact workspace map.
- Archived **47 byte-identical QA copies / 3,714,960 bytes**, retained canonical images locally and updated Markdown links. Unique evidence and all active phase reports remain available. Historical filenames remain recorded in archive manifests.
- Preserved current/private earlier APKs, signing files, runtime profiles/storage, supplied landing ZIP, all source/assets/migrations/tests, dependencies and existing platform scaffolds. `flutter clean` was avoided because `build/` contained mixed historical evidence; the tool removes individually enumerated safe files.

## Private archive and restoration

The owner-approved private archive is outside the checkout; its exact location is retained in ignored local operational records. **531 original artifact references**, stored as **177 unique SHA-256 objects**. All manifest objects were reverified after transfer. Keep private: hosting backups may contain credentials.

`historical-manifest.json`, `build-output-manifest.json` and `qa-duplicate-manifest.json` map original paths to `objects/<sha256>`; `generated-deletions.json` records exact generated deletions. To restore, locate the original path in a manifest, verify the object hash and copy it to that path without overwriting newer files. Current APK remains `.tmp/phase10-private-apk/rareroll-phase10-1.0.0+5.apk`.

## Prevention and verification

Entry docs are compact/current; the detailed old handover is retained privately under ignored `.tmp/phase105/`, outside the commit. AGENTS requires tracked-source-first scoped exploration. Git/editor/analyzer exclusions protect caches/private data. `node tool/workspace_cleanup.mjs` defaults to dry-run; `--apply` preserves valuable outputs, refuses tracked/changed/link paths and leaves unknown trees intact.

Dart analysis clean; **192 Flutter tests**, **13 admin JavaScript tests**, **4 cleanup safety tests** pass. Cleanup dry-run: zero safe files remaining. Source/reference checks confirm bundled SVG/audio/font usage; no dead code was proven, so compatibility entrypoints and assets remain. All **54** default deployment files match authoritative source and manifest; no packaging regeneration. Python launcher was inaccessible, so this used an independent byte/hash check following `package.py` transformations. Current APK SHA-256 matches Phase 10 release evidence. Markdown links and Git whitespace checks pass. No native launch/APK rebuild was needed for these maintenance-only changes. A read-only hosted status recheck was performed during finalization.

Remaining candidates: mixed `.tmp/` operational probes/logs and duplicate staged trees, browser state, old private APKs, dependencies and local Android/Supabase tooling. Their role or retention must be reviewed before further removal; uncertain/sensitive deletion requires approval. No further deletion assumed.

## Finalization review, 8 December 2026

Private archives, credentials, signing files, APKs, supplied ZIP, scanner output, browser state and the detailed historical handover are excluded from the intended commit. New ignore rules cover archive/APK/signing/environment files; exact archive paths and sensitive operational details remain private. Existing history was not rewritten.

Read-only live verification: public catalog HTTP 200, release **19**, three upgrade shops, eight cards/seven packs; homepage and CMS login accessible; both hosted upgrade modules match authoritative SHA-256; anonymous catalog/release APIs return 401; downloads endpoint returns zero releases. Draft 51, 13 immutable releases and migration status remain the last authenticated Phase 10 verification from 4 December, not fresh private queries. PR #2 is open and unmerged. No live mutation, APK build, additional workspace cleanup or Phase 11 work.

Finalization checks: four cleanup safety tests pass; 54 local deployment files and the private APK hash still match; 248 local documentation links resolve. Gitleaks staged-diff and complete staged-file scans are clean (19 added/modified text files); no private artifact paths are tracked and no personal paths/contacts were found in those files. Only 68 reviewed maintenance paths enter the commit. Full Flutter regression/analysis results above are from the cleanup verification; no Flutter cache rebuild was repeated for finalization.
