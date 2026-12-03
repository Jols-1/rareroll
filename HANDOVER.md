# RareRoll development handover

Updated: 4 December 2026 (Asia/Singapore). This summary supersedes historical release numbers and completed/cancelled tasks in older reports.

## Phase 10 current task

Owner-approved Phase 10 is deployed: migration `20261203184641`, verified 54-file HTTPS website, additive Upgrade Management configuration at **release 19 / draft 51**, 13 immutable releases. Fresh live release 18 / draft 50 user edits were preserved byte-equivalently outside `upgrades`; all prior release payloads, artwork and private runtime files are unchanged. Hosted publishing/transaction-only rollback/security checks and native release-19 synchronization pass. Public APK downloads remain disabled. Do not begin Phase 11.

Private Android release **1.0.0+5**: `build/app/outputs/flutter-apk/app-release.apk`; stable private copy `.tmp/phase10-private-apk/rareroll-phase10-1.0.0+5.apk`. **65,642,864 bytes**, SHA-256 `519c7fb21721ae0b9189e11d51af8b23a8cd3a365b01d49b1673748a3a121323`. Existing test certificate, in-place update; no public upload or production signing. Actual release restart retains 30 coins, 12 cards, Stage 1 progress 2/5 and cached catalog v19 after one verified opening; preferences unchanged. Emulator closed without reset. All previous APKs/backups and the supplied landing archive remain intact.

Read [Phase 10 report](docs/PHASE_10_IMPLEMENTATION_RESULTS.md) for save v6, native evidence, backup hashes, Git delivery and the frozen-shop limitation: CMS balance edits apply to future unlocks, not already unlocked offers. Phase 19 needs an explicit preservation-aware contract migration for global rebalancing. Local checks: 192 Flutter tests, strengthened cache suite 33, PHP 49/147, JavaScript 13, analysis/static/SQL/package checks and phone previews pass. Supabase MCP refresh remains unavailable; authenticated dashboards were used without reading credentials. Future migration guards must use actual live hashes from the execution evidence.

## Phase 9 current task

Owner approved Phase 9 live deployment and private APK on 4 December 2026. Stage progression and CMS activation are implemented, verified and deployed. Read [Phase 9 report and save migration](docs/PHASE_9_IMPLEMENTATION_RESULTS.md). Preserve the working tree and all Phase 8.5 backups/APKs. Stage rules remain an additive optional V1 field; Phase 9 save envelope is v5 with Stage 1/zero progress for existing saves and no retroactive grants. Routine visual checks used phone-sized Flutter Web; native checks cover catalog synchronization and the actual release build. Public APK downloads remain disabled. Phase 10 now follows the revised authorization above.

Deployed 50-file HTTPS package `.tmp/phase9-admin-release.zip`; migration recorded as **20261203172745** (prepared `20261203163019` renamed with unchanged SQL hash; no repair/replay). Hosted Stage Management saved **draft 31** and published **release 17**, with 11 immutable releases total. Every existing authored field and all ten prior release hashes are unchanged. Public downloads remain empty. Backup/package hashes and rollback evidence are in the report. Full Flutter suite 176 pass, subsequent focused 43 pass, analysis clean; PHP 46/132, JS 8, PHPStan/ESLint and SQL VM both variants pass. Real phone-sized web, hosted CMS/anonymous security checks and rolled-back live publication/rollback pass.

Fresh private Phase 9 APK: `build/app/outputs/flutter-apk/app-release.apk`, **1.0.0+4**, **65,249,604 bytes**, SHA-256 `b61f3e3b1d304ff465cca4e9616a1c1245be815483e0348df2a9181ae58c7d70`. Stable private copy: `.tmp/phase9-private-apk/rareroll-phase9-1.0.0+4.apk`. Actual `lib/main.dart` release entrypoint, three ABIs, API 24+, target 36, signature matches existing Android Debug test certificate. Private testing only; no production signing/public distribution. It updates the earlier private APK in place.

Actual release Android checks pass: existing 30 coins/nine cards/preferences and Basic Pack preserved; 3/18 progress survived cold restart; one completion yielded 11 cards, Stage 1 progress 1/5 and a free Beginner Pack. Native catalog v17 activated at the boundary; another cold restart preserved rewards/progress without duplication. Emulator closed without reset. Reviewed changes, including deployed Phase 8.5 dependencies, are committed and pushed on `phase9-stage-progression`; [GitHub PR #1](https://github.com/Jols-1/rareroll/pull/1) records final delivery/merge status. Private operational originals, APKs, backups and the supplied landing ZIP remain local. Personal account details and machine-specific paths were removed from publishable documentation. Final review: 177 Flutter tests, analysis, PHP/JS/static/SQL/package checks and secret scans pass.

## Phase 8.5 current task

**Owner-approved website deployment complete; live checks pass.** Homepage: https://rareroll.rf.gd/ ; protected CMS: https://rareroll.rf.gd/admin/ . Includes weighted spawning, dedicated configuration/history/artwork, economy expectations, private APK metadata registry and future-system readiness. Public APK downloads remain disabled. Phase 9 now follows the current authorization above.

[Phase 8.5 final report](docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md) records package/backup hashes and verification. Migration `rareroll_pack_spawning` applied as **20261203152629**; the prepared file was renamed locally with unchanged SQL hash. No history repair/replay. Live release **12**, draft **30**, **10** historical releases, 8 cards/6 packs/5 rarities; draft MD5 `464d7e34cf5d6d90df452ea19c2dc51f` unchanged. Transactional save/publish/rollback passed and was rolled back. Stale real HTTP publish/rollback are 409; missing CSRF is 403; anonymous protected APIs are 401.

Final code package: `.tmp/phase85-admin-release-final.zip`, **47 files** plus manifest. Verified final private hosting backup: `.playwright-cli/rareroll-phase85-final-verified-20261203.zip`; all 47 deployed hashes match and private configuration hash equals the original backup. Existing backups, authored artwork and immutable releases are preserved.

Fresh private Phase 8 APK built: `build/app/outputs/flutter-apk/app-release.apk`, **1.0.0+2**, **65,200,448 bytes**, SHA-256 `0d90964c08180614beffb5444e73cfac0e89dc10e66b0531ea6374174ca89120`. APK v2 signature matches the previous Android Debug test certificate; package `com.example.rareroll`, API 24+, target 36, three ABIs, portrait/INTERNET verified. No public distribution or production signing. Prior paid-loop APK is preserved under `.tmp/phase85-private-apk/`. Native release update/save smoke checks pass: 30 coins and 8 cards preserved; 3/10 progress survived cold restart; one opening produced 9 cards and a free Basic Pack at 0/18. Native run used cached catalog v4; native release-12 activation was not confirmed. Direct live parser/RPC/Storage artwork checks passed separately. See report for limits.

Chrome `phase85-deploy` retains authenticated dashboard/application sessions; owner entered login privately. Do not inspect auth cookies/JWTs/passwords or private configuration values. Local mock browser was closed. Task emulator used a temporary lower-memory headless launch and was closed after checks; native saves were preserved.

## Start here

Read AGENTS.md, this file, and the report relevant to the next request. Use project-local skills. Preserve the substantial uncommitted working tree: no broad reset, cleanup, commit or unrelated changes.

**Gameplay implementation: Phase 8 automatic spawning.** See [Phase 8 results and deployment gate](docs/PHASE_8_IMPLEMENTATION_RESULTS.md) and [migration decisions](docs/PHASE_8_PLAN.md). Flutter now uses free weighted spawning after grandfathered paid packs, with a controller-owned opening interval. Pack Shop and Auto Buy UI are removed. Save envelope is version 4; historical paid FIFO, progress and player assets are preserved. Admin edits spawn status/weights and retains hidden V1 prices for older APKs.

**Phase 8 migration and Phase 8.5 website replacement are now deployed with owner approval.** Current catalog publication was not changed; release 12/revision 30 and all authored content are preserved. Phase 7 presentation work invalidated by the loop remains deferred. Phase 9 is now authorized by the current user request.

Full Flutter suite: 166 passing; analysis clean. PHP: 36 tests/91 assertions; PHPStan and JS checks clean. SQL VM tests pass with/without the platform helper. Phone-sized web checks passed at 320/390/430 widths. Android 16 emulator offline cold-launch/partial-progress/reward-once/unsold-respawn checks passed with the existing native save; network settings were restored. See the results report for evidence and limits. The old release APK below has not been replaced and still runs the paid loop.

## Hosted website and accounts

- Public homepage: **https://rareroll.rf.gd/**; protected admin: **https://rareroll.rf.gd/admin/**. It runs on InfinityFree independently of the developer computer/local PHP server.
- Existing Supabase project: **bimbaptpquotgbrlooze**, PostgreSQL 17.12. This is the previously approved development project used by the live website/mobile integration. Reuse its authenticated MCP connection.
- Account email addresses and identifiers are retained only in private operational records and protected configuration. Do not copy them into GitHub documentation.
- The temporary test member has application publisher permission under the existing narrowly scoped MFA exception. The primary administrator still requires MFA. No Dashboard/database-owner/service-role privilege was granted.
- Passwords were entered privately and never read, logged or hardcoded by the agent. Do not ask for passwords/codes in chat. Use private browser entry if a session expires.
- The headed **test-admin-live** browser was left signed in. Do not assume browser/process availability in a new chat.

See [temporary account details, results and removal](docs/TEMPORARY_TEST_ADMIN.md).

## Account authorization and removal gate

Migration **20261203121046_rareroll_temporary_test_admin.sql** adds a default-false `admin_member.test_mfa_exempt` flag, with a unique partial index allowing at most one exempt member. Existing RPCs and the private Storage helper check live UUID membership: normal members require AAL2; the flagged test member may use AAL1; publication still requires `can_publish`.

PHP maps `admin` using private `test_admin_email` and `test_admin_uuid` fields, verifies the Auth user UUID, and obtains the MFA decision from the database. The browser cannot choose the exemption. Tokens remain server-owned. CSRF, secure cookies, session expiry, private schemas, RLS and immutable artwork controls remain enforced. No service-role key was added to PHP or Flutter.

**Remove temporary access before public release. Do not disable it automatically while the user is testing.** Follow [TEMPORARY_TEST_ADMIN.md](docs/TEMPORARY_TEST_ADMIN.md) and [RELEASE_READINESS.md](docs/RELEASE_READINESS.md):

1. Delete only the temporary membership row, restricted to its UUID and `test_mfa_exempt=true`. This revokes protected RPC/private Storage access even for existing sessions.
2. Remove both alias mapping fields from protected hosted configuration.
3. Ban/revoke the test Auth account through the Dashboard. Retain it banned if artwork/audit references prevent safe deletion; do not delete released assets or rewrite history to force removal.
4. Verify zero exempt members, rejection of the former test session, and continued main-administrator MFA/publisher access.

Card editor: **Delete draft card** removes unpublished IDs. **Disable card** preserves published IDs and immutable history for mobile saves. Do not permanently remove published IDs to satisfy deletion requests.

## Historical temporary-account verification (before Phase 8.5)

- Active **release 9**, draft **revision 17**, **nine** immutable releases. Seven cards, five packs, five rarities observed. These numbers are last verified, not a reason to overwrite newer user changes.
- User changes after initial release 4 are authoritative. Do not restore the initial bundle or older releases over newer content.
- Account verification created/edited/deleted a disabled draft-only probe. Revision advanced **14 to 17** and the original draft payload hash was restored exactly. No release was appended by this task.
- Private unbound PNG fixture: **42bd69f50652e9d663307fd7e55eacc0.png**, 114 bytes, uploaded by the test UUID, zero release bindings. Do not publish it as game artwork.
- Actual alias login HTTP 200, publisher workspace accessible, no MFA request. Draft CRUD and private upload/hash-matching retrieval passed; artwork uses `no-store`. Anonymous PHP art returns 404; public metadata is null; anonymous direct Storage returns 400.
- Missing CSRF returns 403; anonymous admin read returns 401; refresh returns 200 with the same user/permission and no tokens.
- Publish/rollback succeeded in a **rolled-back live database transaction**. Real test-account HTTP requests with intentionally stale expected versions returned 409. No test configuration was published to players.
- PHP **28 tests / 70 assertions passed**; PHPStan level 9 and JS syntax/ESLint clean. Offline PostgreSQL tests cover the test UUID, main MFA, Storage, single-exemption constraint, publisher restriction and membership revocation. Focused alias/deletion and existing login/MFA browser checks passed.
- Deployed backup: **28/28** code manifest hashes and protected profile match prepared files. No privileged key in packaged code. Advisor retains six intentional private-table default-deny notices and the known Free-plan leaked-password-protection limitation.

## Preserved previous paid-loop APK (superseded for Phase 8 testing)

Exact artifact:

```text
.tmp/phase85-private-apk/prior-paid-loop-1.0.0+1.apk
```

- **65,626,464 bytes**, version **1.0.0+1**, package **com.example.rareroll**, Android API **24+**. Universal APK includes arm64-v8a, armeabi-v7a and x86_64.
- Release mode, signed with the existing **Android Debug** certificate; APK v2 signature verified. Sideloaded testing artifact, not store-ready signing.
- SHA-256: **ff8057e5cd0614aa3938774285f62b76d0d9797c8649d20c60e07f0621f29d17**.
- Live Supabase endpoint, artwork RPC and native cache path verified in all three compiled binaries. Built manifest has INTERNET permission and portrait orientation. Credential/path scans found no administrator credentials/identity, secret key, service-role JWT or admin/private files.
- Build command: `flutter build apk --release --no-pub --dart-define=CATALOG_URL=https://bimbaptpquotgbrlooze.supabase.co/rest/v1/rpc/rr_catalog_v1`.
- Evidence: `build/app/outputs/flutter-apk/app-release-verification.json`. API returned release 7 at build time; later live releases reached 9. The endpoint is live, not pinned to release 7.
- No physical device was connected/tested. The temporary account task did not change or rebuild the APK.

## Unfinished Phase 7 UI review

The user explicitly requested **Flutter Web + Playwright in phone-sized portrait viewports**, preserving visual design/performance and avoiding extensive Pack Shop work because Phases 8-9 will replace progression. Do not launch an emulator for this review unless the user changes that instruction.

Earlier authorized edits already in the workspace/APK:

- `lib/features/pack_opening/views/widgets/game_desk.dart`: shared GameButton for the pack-info return action; enlarged-text header/pack sizing with the same center anchor; one-line stack label.
- `lib/features/pack_opening/views/widgets/game_modal.dart`: confirmation actions stack/gain height for enlarged text on compact screens.
- `test/features/pack_opening/phase_seven_presentation_test.dart`: three readability/cancel/geometry/anchor regression checks.

**Analysis passed; all 191 Flutter tests passed.** Before/partial-after captures are in `docs/qa/phase7/`; profile outputs remain in `build/phase7-before`, `build/phase7-after`, `build/phase7-fixture`. This is not completion evidence for the entire phase.

Outstanding before accepting Phase 7:

- At **320 x 568, 2x text**, progress text below the pack wraps into footer instruments/Tap Bar. Fix only its presentation layout and verify rendered output.
- Recheck enlarged-text pack-info icon versus restored card-pile bounds; they can overlap after header adjustment.
- Finish browser reset-dialog scrolling. DOM `scrollIntoView` did not scroll Flutter content and a semantics node intercepted the click; use real Flutter scrolling before declaring an app defect. Widget reset/cancel test passes.
- Finish matched final captures, touch feedback, rapid reveal/navigation interruptions, reduced motion, loading/empty/populated/error states and preservation checks. Browser evidence is not a physical-device frame-rate guarantee.

The disposable `.tmp/phase7_preview.dart` was removed. Phase 7 task-owned browsers and servers on 8207/8211 were closed. Original preview `http://127.0.0.1:8196/` was left alone; check availability. The temporary admin's local 8097 test server/browser was also closed. Phase 7 was not resumed during APK/account work.

## Architecture and deployment constraints

- Preserve Flutter's existing lightweight MVC, portrait direction, gameplay, economy, RNG, paid FIFO queues, save compatibility, animation ownership and performance work. No player accounts/cloud saves.
- Flutter reads direct Supabase HTTPS, restores local state first and synchronizes configuration in the background. CatalogConnection contains public project identity only. The `rareroll_save` key remains; envelope version is **4** with optional `catalogRef`, and older envelopes migrate without reset.
- Paid packs retain purchase-time configuration. Missing exact historical snapshots preserve original saves and pause saving; never silently substitute an unrelated release.
- Native cache: application-support `rareroll_catalog_v1/<endpoint-hash>`, verified artwork and atomic activation slots. Phase 6.5D previously verified native Android retrieval and offline cold-launch recovery.
- `admin/` is authoritative PHP/plain JavaScript. `admin-infinityfree/htdocs/` is generated by `python admin/bin/package.py`; never edit independently. Hosted packages require `--https-host rareroll.rf.gd`. Packaging alone does not deploy.
- Applied migrations: **20261202184317, 20261202184515, 20261202184547, 20261203121046, 20261203152629**. Local filenames match remote versions. Do not replay them or repair/rewrite migration history.
- Keep Free plan, private schemas/default-deny tables, constrained RPCs, publisher checks and release-bound Storage. No service-role keys in PHP/Flutter, public staging bucket, paid services, duplicate auth or custom SMTP.
- PHP session limits: one-hour idle/eight-hour absolute; Secure/HttpOnly/SameSite=Strict cookies. Do not claim instant global Auth JWT revocation; live membership checks revoke RareRoll protected access.
- InfinityFree limits PHP to htdocs. User approved Apache-protected **htdocs/private/config.php**. Protected paths return host 302 to `errors.infinityfree.net`; setup endpoint is 404. Its JS/cookie challenge can block automated clients; the game bypasses InfinityFree.
- The user privately updated the exposed InfinityFree hosting/MySQL password before rollout; old hosted MySQL config was removed. Historical Git/backups remain sensitive. Do not repeat rotation, print credentials, rewrite history or restore the old website.
- Legacy exports/comparisons/merges/imports are **cancelled**, including all old custom cards/artwork (ulol123/ROBLOX). Render deployment was cancelled; do not resume it or delete its prepared private repository without instruction.

## Private artifacts and references

- Historical temporary-account HTTPS code package: `.tmp/admin-test-account/htdocs/`. Generated default deployment tree was also refreshed/verified.
- Latest private alias profile: `admin/storage/config/temporary-test-admin/config.php`; development profile: `admin/storage/config/supabase-development.php`. Never print/commit profiles, JWTs, cookies, session files, passwords or MFA secrets.
- Latest private backups: `.playwright-cli/rareroll-before-temp-admin-20261203.zip` and `rareroll-after-temp-admin-20261203.zip`. They include runtime configuration; keep private. Earlier backups remain untouched.
- Scratch helpers under `.tmp/` are not deployable website files. Never upload them or development storage/sessions.
- [Temporary account](docs/TEMPORARY_TEST_ADMIN.md), [pre-release checklist](docs/RELEASE_READINESS.md), [admin operations](admin/README.md), [migration guidance](supabase/README.md).
- [6.5D implementation](docs/history/PHASE_6_5D_IMPLEMENTATION_RESULTS.md), [6.5E-F hosting verification](docs/history/PHASE_6_5EF_ONLINE_ADMIN_DEPLOYMENT.md), [initial hosting results](docs/history/ADMIN_HOSTING_DEPLOYMENT_RESULTS.md).
- [Phase 6 presentation](docs/history/PHASE_6_PRESENTATION.md), [implemented procedural audio follow-up](docs/history/PHASE_6_PROCEDURAL_AUDIO.md), [.agents/GAME_UI_GUIDANCE.md](.agents/GAME_UI_GUIDANCE.md).

## Next action

Reviewed changes are committed and pushed; feature commit `f373f60` records the implementation and deployment. Owner physical Android testing uses the private Phase 10 APK above. Review [Phase 10 PR #2](https://github.com/Jols-1/rareroll/pull/2), open from `phase10-upgrade-shops` to `main`; no main merge or Phase 11 work is authorized by the current delivery request. Preserve private deployment/catalog backups, all APKs and the untracked supplied landing ZIP. Keep public APK distribution disabled. Authentication and existing saves remain intact. Phase 8.5 native synchronization verification is complete and was not repeated as a separate audit.
