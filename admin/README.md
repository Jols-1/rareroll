# RareRoll admin

PHP 8.2+ and plain JavaScript; no frontend build step. `admin/` is authoritative. Never edit the generated `admin-infinityfree/htdocs/` copy directly.

Phase 8 changes Pack Management to **Pack spawning**: enabled status, relative weights/effective probabilities, durability, reward count range and independent card rarity odds. Price editing is removed; hidden legacy V1 prices remain compatible with existing APKs. Historical releases without spawn settings use documented defaults. The owner-approved Phase 8 migration is applied as `20261203152629`; the Phase 8.5 website is deployed with the current catalog/draft preserved. See [Phase 8 results, tests and deployment order](../docs/PHASE_8_IMPLEMENTATION_RESULTS.md). See [Phase 8.5 live deployment results](../docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md).

## Configuration and startup

The development Supabase connection and the primary publisher's password/TOTP login are verified. Use `./admin/bin/start-development.ps1` to serve the configured loopback site at `http://127.0.0.1:8090/`. Its ignored profile is `storage/config/supabase-development.php`; the legacy MySQL profile remains untouched. [Phase 6.5C integration results](../docs/history/PHASE_6_5C_LIVE_ADMIN_INTEGRATION.md) record settings, tests and remaining gates.

Copy `config.example.php` privately, preferably to `private/config.php` beside the deployment's `htdocs/`. Alternatively set `RAREROLL_CONFIG` to an absolute file path. `admin/config.local.php` and the legacy deployment `config.local.php` remain supported and ignored by Git. Serve only `admin/public` in development. Production requires HTTPS and `secure_cookies=true`. PHP needs curl, fileinfo, sessions and JSON; legacy mode additionally needs PDO MySQL.

```powershell
$env:RAREROLL_CONFIG = 'C:/private/rareroll-config.php'
C:/xampp/php/php.exe -d upload_max_filesize=5M -d post_max_size=6M -S 127.0.0.1:8090 -t admin/public
```

Supabase mode uses the publishable key and the signed-in administrator's JWT, never a service-role key. Password sign-in, TOTP enrollment/challenge, refresh-token rotation and sign-out are proxied by PHP. Tokens remain in the server session. Cookies are HttpOnly and SameSite=Strict; POSTs require CSRF. Authentication regenerates the session ID and CSRF token. Refresh does not break open forms. Sessions expire after one hour idle or eight hours total. Membership and MFA are checked at the database boundary; PHP also revalidates Auth identity. Auth rate limits apply to login/MFA; configure stricter project limits and host rate limiting before production.

There is no signup or web setup. An operator must disable public signup, create the explicitly approved Auth account through the Dashboard with a password entered privately (or use an approved invitation workflow), then insert its UUID into `rareroll_private.admin_member`. `can_publish=false` is an editor; true is a publisher. The website supports TOTP enrollment after invited password sign-in; it does not implement an email invitation callback/password-creation screen. Set exact HTTPS redirect URLs and require MFA. AAL1 cannot read/edit content. No browser can create memberships. Remove unused unverified TOTP enrollments through the operator tools if an interrupted enrollment reaches the Auth factor limit. Use short JWT expiry; sign-out does not revoke already-issued JWTs immediately. Membership removal takes effect on the next database authorization check.

Legacy `backend=mysql` preserves existing accounts and content. HTTP first-admin creation and `setup-db.php` are disabled permanently. `bin/setup.php` is a CLI-only legacy schema initializer, not a public installer; it requires pre-existing private MySQL configuration. Account provisioning remains a private operator task.

## Drafts, releases and artwork

Current game authority: release 4 was published from the user-approved seven-card Flutter bundle, preserving tuned prices and all IDs/values. All legacy comparison/export/import requirements were cancelled; do not merge local MySQL/InfinityFree custom content or artwork. Flutter now reads Supabase directly with versioned offline caches. [Phase 6.5D results](../docs/history/PHASE_6_5D_IMPLEMENTATION_RESULTS.md) supersede the historical transfer instructions below for the current release.

Editors can edit the shared draft, preview/apply imports, stage artwork, export content and read paged history. Publishers additionally publish or restore compatible releases. Each write carries its expected revision; publication also compares the expected active release. SQL validates publication, strips private draft metadata, inserts an immutable release and advances the pointer atomically. Rollback appends a new release and retains every previously published ID. Application roles cannot update/delete releases or overwrite/delete artwork.

Upload PNG/JPEG/WebP only, at most 5 MB and 4096 pixels per dimension. PHP checks the actual bytes and MIME. SHA-256 identifies immutable Storage objects. Staged objects stay private; a committed release grants public read through Storage RLS. `/art.php?id=...` remains unchanged in the JSON contract, including original legacy filenames. The PHP facade verifies each downloaded object's length and SHA-256 before serving it. Known bundled SVGs are unchanged. No SVG uploads or arbitrary remote URL fetches are allowed. Publish has the final asset existence/size/MIME gate. Storage policies must be checked against existing broad policies before application. Orphaned staged assets have no automated cleanup in this phase.

## Legacy migration and parity

Use the legacy MySQL configuration for this read-only export. Keep bundles outside the public directory and out of Git. Export never includes account records or credentials.

```powershell
php admin/bin/legacy.php export C:/private/rareroll-export
php admin/bin/legacy.php verify C:/private/rareroll-export
```

`content.json` preserves working draft, current publication, revisions and timestamp. `art/` contains referenced original upload files plus a SHA-256/size/MIME manifest. Verification rejects missing files, mismatched hashes, invalid identities and paths. Freeze legacy edits/uploads during export to get a consistent bundle; it is not a live replication system.

After authorized migrations and Auth provisioning, select **Published content (parity release)** in the Supabase admin, preview `content.json`, and stage the verified `art/` files using the legacy-artwork input. Check the change summary, apply the preview to the draft, then have a publisher publish it. The release records its legacy version. Compare the published JSON and every artwork hash with the verified export before switching any client. Then separately import **Working draft** to preserve unpublished edits. Importing a draft does not publish. Keep the export and both databases until parity and recovery are approved. Supabase exports download content JSON; use the original verified bundle or explicitly download referenced artwork for a full binary backup.

## Deployment packaging

```powershell
python admin/bin/package.py
python admin/bin/package.py --check
python admin/bin/package.py --output .tmp/admin-package/htdocs
```

The allowlisted packager copies public files and PHP sources, adapts public PHP paths for the hosted root, adds Apache access protection and writes a SHA-256 manifest. It excludes configuration secrets, tests, tooling and uploaded data. Runtime files are preserved; unknown deployed code causes a failure for review. Config/source/storage access is denied by Apache. Validate these rules on the actual host; PHP's development server does not process `.htaccess`. A fresh output is a deployable code package, not a database or artwork backup. Packaging never deploys anything.

## Exposed MySQL credential: manual rotation required

The formerly tracked credential remains in old Git history and may exist in the live host/backups. Untracking it does not revoke it. In the InfinityFree control panel, manually change the MySQL account password (follow the host's account-wide password procedure if credentials are shared), update only private runtime configuration, and test admin login, catalog read and uploads. Check other sites using that account before changing it. Remove the old public runtime copy after installing the external config; verify direct HTTP access fails. Review DB logs/backups and revoke the old credential. Do not send the password in issues, screenshots or shell arguments. This repository change does not rotate production credentials or rewrite history.

## Verification

```powershell
php -d extension=pdo_mysql -d extension=mbstring -d extension=fileinfo -d session.use_cookies=0 -d session.cache_limiter= admin/tools/phpunit.phar admin/tests
php -d extension=curl -d extension=fileinfo admin/tools/phpstan.phar analyse -c admin/phpstan.neon --memory-limit=512M
npm ci --prefix supabase/tests
node supabase/tests/admin_security.mjs
python admin/bin/package.py --check
playwright-cli -s=phase65b run-code --filename=admin/tests/admin-ui.js
```

PHPUnit 12 needs PHP >=8.3; runtime code supports PHP 8.2. Existing PHAR tools are private local development tools, not packaged. Store tests need a disposable MySQL configuration via `RAREROLL_CONFIG`; they use connection-local temporary tables. `tests/legacy-roundtrip.php` only accepts the named disposable port/database and prepares an upload fixture for export verification. The Playwright script uses mocked API responses and a locally running PHP site; SQL tests separately verify authorization/publication behavior. See `docs/history/PHASE_6_5B_ADMIN_IMPLEMENTATION.md` for evidence and the outstanding live gates.

## Live development checks

`bin/check-development.php` makes anonymous HTTPS checks without printing keys. `bin/check-live-session.php YOUR_APPROVED_EMAIL` checks the already-authenticated private PHP session and real token rotation; it never prints cookies, tokens or MFA secrets. Its `artwork-privacy` mode stages a development-only image and checks direct Storage denial. `tests/live-publisher.php` uses development fixtures and refuses to overwrite an existing catalog; it is not a production migration tool. These CLI helpers are excluded from deployment packaging.

The Free-plan provider timebox/inactivity settings remain disabled. PHP retains its one-hour idle/eight-hour absolute limit. Leaked-password protection remains a documented Pro-only advisor warning; no paid dependency was introduced.
# Temporary test account

The separately authorized `admin` alias maps to one confirmed Supabase UUID in protected configuration. Its private membership row has the sole temporary MFA exemption and publisher permission. All other administrators still require MFA. See [account details, verification and removal](../docs/TEMPORARY_TEST_ADMIN.md), and remove this access before public release. Deleting its membership immediately removes protected RPC/private Storage access; disabling only the browser UI is insufficient.


## Phase 8.5 website and release registry

The supplied landing page is public at `/`; the administrator workspace is at `/admin/`. Existing `/api.php`, `/catalog.php`, `/art.php` and `/upload.php` contracts remain. Admin assets live under `/admin/assets/`. The standalone browser demo is separate from the native Flutter game.

Workspace sections cover overview, cards, weighted pack spawning, rarities, referenced artwork, starting balance/import/export, read-only ordinary-card economy expectations, publication, immutable catalog history, Android releases, connection status and future module contracts. Planned systems are readiness descriptions only; they do not activate new client mechanics.

`/releases.php` requires the existing authenticated membership/MFA session. Writes require CSRF and an expected registry revision. Candidates record immutable build metadata for explicit GitHub release asset URLs; this does not upload or verify a binary. Duplicate builds are rejected. Publisher-only publication/withdrawal appends status events. Debug signatures cannot be published. Records are in protected `storage/releases/apk-releases.json`, serialized under a lock and committed using atomic replacement. Preserve this directory in backups and deployments. No new database migration is needed for this website-owned registry.

Public APK distribution defaults to disabled. Enabling protected `apk_distribution_enabled` requires separate owner approval, removal of temporary administrator access, production signing and verified release assets. Configured alias mappings also force distribution off. `/downloads.php` exposes only published release metadata, excluding actor/audit identities. The landing remains usable when metadata is unavailable. Withdrawal removes a download from the public list without deleting its history or changing installed saves.

Economy analysis uses the draft, uniform card counts, enabled per-rarity pools and weighted free spawning. The Phase 9/10 scenario includes stage scaling, upgrade levels, additive percentages, independent attack intervals and expected Critical Coins income. Four evenly spaced manual taps/sec are assumed; helper bonuses and reveal presentation are excluded from this browser estimate. The Flutter economy CLI can include helpers and reveal time using actual model transactions. This remains provisional analysis, not Phase 19 balancing.

## Phase 10 upgrade shops (deployed)

Upgrade Management edits only the optional `upgrades` catalog field through the existing revision/CSRF-protected draft save. Ordered shops reference reusable stable definitions for flat/percentage tap power, Critical Coins, Auto Tappers and percentage automatic damage. The form supports effective/bulk previews and bounded completion-cost validation. Published IDs, effect types and ownership are retained; client saves freeze offers when shops unlock. Unpublished definition types can change when release metadata confirms a complete rollback-free history; otherwise saved draft types stay protected. A published offer can gain an additive new-ID successor without retiring the original. New values apply to future unlocks. Historical releases without this field remain valid.

Checks: `node --test admin/tests/*.test.mjs` and `playwright-cli -s=YOUR_LOCAL_SESSION run-code --filename=admin/tests/phase10-ui.js` (loopback PHP 8259; mocked APIs). PHP tests include `UpgradeRulesTest.php`. The owner-approved deployed HTTPS ZIP, migration, live verification and SHA-256 values are recorded in [Phase 10 results](../docs/PHASE_10_IMPLEMENTATION_RESULTS.md). Deployment must preserve private configuration, artwork, sessions and release history. Public APK distribution remains disabled.

Additional checks: `node --test admin/tests/economy.test.mjs` and `playwright-cli -s=YOUR_LOCAL_SESSION run-code --filename=admin/tests/phase85-ui.js` (loopback PHP on 8258; mocked authenticated catalog/release APIs). Deployment status and approval scope are in `docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md`.

## Phase 11 Prestige Management (deployed)

Prestige Management edits the optional `prestige` catalog field through existing shared-draft revision/CSRF controls. Requirements, future coin/manual bonuses and acquisition increment/cap are configurable; already earned bonuses stay in player saves. Read [Phase 11 results](../docs/PHASE_11_IMPLEMENTATION_RESULTS.md) for the approved migration, verified 56-file deployment and release 22 / draft 55. Unpublished owner edits remain in the draft; do not publish them incidentally. Public APK distribution stays disabled. Local mock UI: `admin/tests/phase11-ui.js` on loopback PHP 8261.

## Phase 12 World Management (deployed)

World Management edits optional V1 `worlds` through the same shared draft, CSRF, revision and publication boundaries. Stable IDs, ordering from Stage 1, descriptions, pools/weights, artwork uploads and multipliers are validated at every future stage-pool boundary. New publication retains published world IDs; historical rollback is allowed. World-only backgrounds use the immutable asset binding and native offline cache. The economy scenario includes world scaling once.

Local mocked phone UI: `admin/tests/phase12-ui.js` on loopback PHP 8282. The verified 59-file HTTPS package is deployed. Release 26 contains only additive worlds; draft 57 retains all unpublished owner fields. See [Phase 12 results](../docs/PHASE_12_IMPLEMENTATION_RESULTS.md). Public downloads remain disabled; publishing must preserve unrelated unpublished owner edits.

## Phase 12.5 Studio workflow (local only)

Cards supports paginated grid/table bulk selection and membership/status/value actions. Packs combines card-pool selection, copied pools and rarity/reward review into one revision-checked draft save. Membership never implicitly enables a card. Review & publish stays separate; settings/transfer and catalog history each have one location. Rebirth and percentage upgrade effects display percentages and serialize fractions. Economy displays baseline estimates, not saved-player state.

Targeted checks: `node --test admin/tests/content-tools.test.mjs admin/tests/prestige.test.mjs admin/tests/upgrades.test.mjs admin/tests/stages.test.mjs admin/tests/worlds.test.mjs`, `php -d extension=mbstring admin/tools/phpunit.phar admin/tests/StudioWorkflowTest.php`, and `playwright-cli -s=studio-qa run-code --filename=admin/tests/phase12-5-ui.js` with a loopback PHP server on 8295. The browser script intercepts API/release requests and uses disposable fixtures. [Phase 12.5 report](../docs/PHASE_12_5_IMPLEMENTATION_RESULTS.md).

Phase 12.5B replaces stage override/reward JSON editors with structured controls and adds contextual record links. For ongoing local UI review, prefer `admin/tests/studio-review.js`: it covers all routes and responsive/state workflows and writes a compact summary to ignored `.tmp/studio-review/summary.json`. Start a separate Playwright session at `about:blank` before running it, with the same loopback server on 8295. [Review results and limits](../docs/PHASE_12_5B_IMPLEMENTATION_RESULTS.md).

Phase 12.5C: admin-only pack preview SVGs and compact desktop tuning. Pack previews do not add artwork fields to the game catalog; custom packs use a neutral placeholder. To run only desktop checks, start the review session at `about:blank#desktop` before running `admin/tests/studio-review.js` (or call its function with `{desktopOnly:true}`). Keep the QA server on 8295 separate from manual Studio on 8090. [Desktop results and rough edges](../docs/PHASE_12_5C_IMPLEMENTATION_RESULTS.md).


Phase 12.5D adds focused record dialogs (Back/close retains local edits; Discard changes reloads), shared async feedback/retry, published-baseline upgrade guards, a reusable rarity editor and centralized batch spawning. New packs start Common=100%; existing odds stay unchanged until edited. Spawn saves change only base weights/enabled flags and retain stage/world overrides. [Results and limits](../docs/PHASE_12_5D_IMPLEMENTATION_RESULTS.md).

For the focused desktop review, open `about:blank#interactions` in a separate Playwright session, then run `admin/tests/studio-review.js` against the loopback QA server on 8295. All API writes/uploads are intercepted. Programmatic options `{desktopOnly:true,interactions:true,only:['workflow-name']}` limit rechecks; the script emits `.tmp/studio-review/summary.json`. Unit checks: `node --test admin/tests/studio-interactions.test.mjs admin/tests/content-tools.test.mjs`; PHP regression: `php -d extension=mbstring admin/tools/phpunit.phar admin/tests/StudioUpgradeCompatibilityTest.php`. Manual Studio stays separate on 8090. No live deployment is authorized.

Phase 12.5E categorizes complex records separately from inline settings. New targeted desktop workflows in `studio-review.js`: `categorization-and-inline-settings`, `inline-settings-safety`, `economy-and-pack-simplification`. Use the existing `desktopOnly`, `interactions` and `only` options. Shop unlock/preview controls, pack stage requirements and all Rebirth settings stay on-page; Economy is read-only, and pack duplication lives inside its editor. [Results and review limits](../docs/PHASE_12_5E_IMPLEMENTATION_RESULTS.md). Source is ahead of the D generated deployment copy; regenerate with the existing packager before future authorized delivery.

Phase 12.5F: **Spawn chances** reuses the probability editor with forced deterministic balancing, locks and enabled toggles; effective stage/world chances remain separate. No-op saves preserve authored weights; edits preserve the absolute base scale and override data. Upgrade deletion confirms impact, cleans references and validates completion; published or historically unverified offers remain protected. The manual successor shortcut is removed. Targeted desktop workflows: `spawn-chances-qol`, `spawn-chances-feedback-and-zero`, `upgrade-effects-qol`, `delete-upgrade-qol`. Use the same `desktopOnly`, `interactions` and `only` review options. [Results, provenance limits and migration blockers](../docs/PHASE_12_5F_IMPLEMENTATION_RESULTS.md). The 74-file deployment copy is regenerated/verified, including E; no deployment is authorized.
