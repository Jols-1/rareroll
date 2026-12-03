# Phase 6.5C: real content parity and native delivery

**Final decision, 3 December 2026:** the user selected the current Flutter bundle as the sole initial authority and authorized its import/publication and Phase 6.5D. All remaining InfinityFree comparison/export requirements are cancelled. Exclude every legacy custom card/artwork, including `ulol123`; do not follow the historical export gates below. The approved candidate was published as development release **4**, draft revision **5**, and matches all seven Flutter cards, five packs, five rarities and current values. Supabase is now the published configuration authority. See [actual implementation results](PHASE_6_5D_IMPLEMENTATION_RESULTS.md). Earlier observations below are historical evidence; backups/history remain untouched.

3 December 2026 (Asia/Singapore). Continues the [live integration report](PHASE_6_5C_LIVE_ADMIN_INTEGRATION.md). **Native delivery is verified; full legacy parity remains pending hosted data.** No real content has been imported or published. Flutter, gameplay, saves and Storage policies are unchanged.

## Compared sources and authority

The user confirmed that the website predates significant Flutter development. Current Flutter is the gameplay compatibility baseline. Final content authority has **not** been selected. Preserve valid custom website content for review rather than replacing Flutter with an old admin seed.

| Source | Actual observation | Treatment |
| --- | --- | --- |
| `GameCatalog.starter()` executed against current Dart definitions | 7 cards, 5 packs, 5 rarities, 30 starting coins | Gameplay baseline, frozen as `flutter-bundled.json` |
| Local MySQL `catalog` singleton | Draft revision 2, 8 cards; publication null, published revision 0 | Verified private export; contains custom unpublished content |
| InfinityFree MySQL profile and hosted HTTP | Direct DB failed with driver code 2002; normal browser catalog response is 404 JSON: `No catalog has been published yet.` | No hosted publication is currently available; unpublished draft still requires private export |
| Supabase development | Active release 3, draft revision 4, releases 1–3, two fixture assets | Test content only; private content snapshot preserved |
| Local uploads | Five PNG files, one referenced by local draft | All preserved; unreferenced files are not selected for import |
| Bundled artwork | Seven SVG card illustrations; pack artwork is code-painted in the existing widgets | Original bytes/source preserved; no generated replacement artwork |

The existing local MySQL service was stopped. It was started bound to loopback and remains running. Reads used a read-only transaction; `admin/bin/legacy.php export` and `verify` then completed successfully. No database rows were changed. No concurrent local edits were observed, but no operator freeze of the hosted website has been established.

The user supplied `https://rareroll.rf.gd/`. Direct cURL ended with TLS code 56 before a response. A normal Chrome session completed the host's JavaScript verification through ordinary navigation, then received the application JSON 404 at `/catalog.php?i=1`. A same-origin browser fetch of `/catalog.php` confirmed 404 and JSON content type. The root displayed the legacy username/password login. No hosted admin login, credential entry, draft read or website modification occurred, and no verification cookie was extracted or replayed outside the browser. The browser session was closed after inspection. There is therefore no published hosted catalog to compare; this does not prove that its private draft matches local MySQL.

## Discrepancies requiring review

| Pack | Flutter price | Local draft / Supabase fixture |
| --- | ---: | ---: |
| Beginner | 10 | 10 |
| Basic | 32 | 60 |
| Advanced | 100 | 300 |
| Premium | 275 | 1500 |
| Legendary | 750 | 7500 |

For the seven shared cards, local draft IDs, names, descriptions, sale values, rarity assignments, pool membership and artwork identifiers match Flutter. Starting coins, rarity definitions, tap counts, reward-count ranges and every rarity probability also match. Numeric comparison treats JSON numbers such as `84` and `84.0` as equal and checks collection ordering separately. Full field differences are in [the evidence](../qa/phase65c/content_parity_and_delivery.json).

The local draft additionally contains `ulol123`, named `ROBLOX`, legendary, sale value 1200, enabled, eligible only for `legendary`. Its original PNG identifier is `ff9b9ba31bc606c1a408e73a4f365f62.png`; SHA-256 is `919171c6844d5d0345920cced29431c6b964602ce3fe0dc9f87336c20736fbbc`, size 1,969,350 bytes. Image validation and export verification passed. Visual inspection shows a gameplay screenshot. Preserve it as unpublished custom content pending the user's selection. Adding it to a release changes the Legendary eligible pool and reward distribution; it is not a neutral parity operation, even if rarity odds stay fixed.

Supabase release 3 has the old four pack prices and a development marker in Pocket Sprout's description. Its working draft additionally has `_devFixture`. These must not be promoted as real content. The fixture file and active release differ only by stripped private metadata.

**Recommended first actual release:** the frozen current Flutter bundle, with seven cards and prices 10/32/100/275/750, unchanged probabilities, card values and original SVGs. A reviewable copy is `admin/storage/exports/phase65c-content/initial-release-candidate.json`, SHA-256 `b2b2c1752217b18c72d172cbbeb05e58adbacdaae3ec177666846ae2e8e4376a`. This is a recommendation, not an authority selection or import approval. Review the hosted unpublished draft before finalizing it. Keep `ulol123` and its artwork preserved separately until explicitly selected; do not silently merge it or replace tuned prices. Both this candidate and the eight-card local draft were accepted by the existing `GameCatalog.fromJson` in a read-only Dart preflight. That checks parsing, not native synchronization or balance approval.

Upgrades, automation, Helper/Special Card coefficients, drop logic and save behavior remain owned by current Dart code, outside catalog V1. Their source is included in the private backup; no missing website fields are filled with guessed values. The game spec file is already deleted in the existing working tree, and no standalone development-roadmap file was found. This work follows HANDOVER's backend continuation and the current implementation; it does not restore deleted files or advance the separate Phase 7 presentation regression work.

## Private exports and backup

Ignored directory: `admin/storage/exports/phase65c-content/`.

- `flutter-bundled.json`: executed current definitions, not manually transcribed prices.
- `local-legacy/content.json` and `local-legacy/art/`: verified read-only MySQL export, draft/publication metadata and referenced artwork manifest.
- `local-mysql.json`: original serialized catalog fields read before export, excluding account tables.
- `supabase-snapshot.json`: content-only draft/releases/asset metadata; no Auth accounts, tokens or credentials.
- `native-catalog.json`, released fixture PNG and `native-delivery.json`: actual HTTP retrieval evidence.
- `preserved/`: all seven bundled SVGs, all five local uploads and focused gameplay/pack-art source files with byte counts and SHA-256 in the evidence.

`admin/storage/exports/phase65c-content-backup.zip` contains that directory. Every archive member was extracted in memory and compared byte-for-byte with its source; archive integrity passed. Its SHA-256 is recorded in the evidence. Git ignore checks passed. This is a verified **local** backup, not an off-device backup or a full database/Storage backup. The intentionally private Supabase fixture's binary was not exported; it is not real game content.

The later browser observation, parser check and exact recommended candidate are captured in `admin/storage/exports/phase65c-content-backup-with-hosted-check.zip`, also verified member-by-member. The original archive remains unchanged. The evidence records both digests and confirms the preserved source/art files still match their frozen hashes.

## Direct native-compatible delivery

Use the existing development origin `https://bimbaptpquotgbrlooze.supabase.co` through ordinary HTTPS:

1. `GET /rest/v1/rpc/rr_catalog_v1` returns the existing `{version,publishedAt,catalog}` contract.
2. Keep `/assets/<known-name>.svg` mapped to existing bundled assets.
3. For `/art.php?id=<legacy-id>`, use `GET /rest/v1/rpc/rr_asset_v1?p_id=<legacy-id>` to resolve immutable `path`, `sha256`, `bytes` and `mime`.
4. Retrieve `GET /storage/v1/object/rr-art/<id>/<sha256>` with the project publishable key using the existing anonymous request header convention. No administrator JWT, browser cookie or player account is required. Never use a service-role key or the `/object/public/` endpoint for this private bucket.
5. Verify MIME, byte count and SHA-256 before admitting bytes to a persistent cache keyed by project/asset ID/digest. Preserve original catalog art identifiers; resolve transport separately in the future client repository.

This uses the current private bucket and release-bound SELECT policy. It requires no migration, bucket-public flag, new host, paid service or expiring signed URL. Release-bound artwork remains readable for historical releases after rollback; unpublished metadata resolves to null and object reads fail. Existing insert-only policies and immutable ID registration remain intact. No write/delete probes were needed after their completed 6.5C verification.

Actual PHP cURL checks used verified TLS, no redirects and no browser state:

| Request | Result |
| --- | --- |
| Catalog RPC, GET | 200, JSON, version 3 |
| Released fixture metadata and object | 200 / 200; exact hash, length and MIME match |
| Object conditional GET with ETag | 304 |
| Unpublished fixture metadata | 200 with JSON null |
| Unpublished fixture direct object | 400; no image returned |

Storage returned `Cache-Control: private, no-cache` and an ETag. Persistent application caching is required; no public CDN caching guarantee is claimed. Native-compatible server access is verified with cURL, not with an Android app. Actual real-content assets must be checked again after their separately approved publication.

Reproduce with the ignored Supabase development profile selected and `php admin/bin/check-content-delivery.php admin/storage/exports/phase65c-content`. The Scoop PHP CLI initially lacked a trusted CA bundle; the check passed with `-d extension=curl -d curl.cainfo=C:/xampp/apache/bin/curl-ca-bundle.crt`. TLS was never disabled. The existing XAMPP profile already configures that trust file. The helper writes only local evidence and downloads; it performs no remote writes. [Supabase Storage serving guidance](https://supabase.com/docs/guides/storage/serving/downloads) explains private bucket delivery; the exact anonymous release-bound route above was verified against this project's existing policy and actual HTTP responses.

Current Flutter only resolves same-origin PHP art URLs and does not implement this resolver or a persistent catalog cache. Changing `CATALOG_URL` alone is insufficient. The direct backend route is ready; client adoption remains explicitly outside this task. See the [6.5D implementation plan](PHASE_6_5D_IMPLEMENTATION_PLAN.md).

## Historical actions and approval boundaries — superseded

1. Obtain a consistent private export of the hosted `catalog` row plus matching original upload files using the procedure below. The URL and lack of publication are now verified; hosted database access remains unavailable from this workspace, and public HTTP cannot reveal its unpublished draft. Pause hosted edits/uploads during capture, record revisions/timestamps and source, and avoid exporting accounts/credentials. Do not deploy a public export helper. If using the existing CLI exporter, run against a securely obtained local MySQL copy with the corresponding uploads in its expected directory; do not replace the current local files to assemble it.
2. Run the existing bundle verifier on that export and compare draft/publication separately with the frozen Flutter baseline. Preserve original IDs, relative art strings, all values and original bytes. Compare public projection separately from private/disabled draft entries. Record unknown fields instead of silently dropping them. Snapshot hashes establish integrity, not which source is newest.
3. Present a concrete candidate and field-by-field decisions for approval. Recommendation for review: retain Flutter's current gameplay values, keep custom unpublished records/art separately until explicitly selected. Do not select a final catalog before the hosted comparison. A merge that adds a card requires explicit gameplay/content approval.
4. Obtain separate approval for staging/import and the first actual RareRoll publication, naming the exact candidate digest, target project, expected draft revision and current release. Never overwrite fixture history, reapply migrations or reset IDs. Compare new release metadata and every delivered asset against the approved candidate, then preserve the legacy working draft separately without publishing it.
5. Implement Flutter synchronization only after separate approval of 6.5D. Deployment and credential rotation remain separate manual operations described in the earlier integration report.

Verification for this continuation: legacy export/verify passed; current Dart definitions executed; private backup round trip passed; native catalog/art/integrity/privacy/ETag checks passed; PHP syntax and PHPStan level 9 passed. Earlier authentication, migrations, browser integration and security audits were reused, not repeated. Production parity remains incomplete until the hosted export is available and reviewed.

The bounded PHP catalog/transport regressions also passed: **23 tests / 48 assertions**. The generated package remains valid at 27 files; this CLI helper is excluded from deployment. No Flutter runtime or hot reload was required because no Flutter source was changed.

## Historical InfinityFree export procedure — cancelled; do not execute

1. Pause catalog editing and uploads. Open the site's InfinityFree control panel and launch phpMyAdmin for the database used by this website. Do not share database passwords or download `config.local.php` into the export.
2. In phpMyAdmin's SQL tab, run only this read query:

   ```sql
   SELECT id, draft, revision, published, published_revision, published_at
   FROM catalog
   WHERE id = 1;
   ```

3. Use the query result's Export action, JSON format where offered, and save it privately as `catalog-row.json`. Preserve JSON field strings without manual edits. If JSON export is unavailable, export only the `catalog` table as SQL data; do not run that dump against Supabase or the current local database. Exclude `admins`, `login_attempts` and other tables. Record the export time/timezone and whether editors were paused. A NULL publication is valid and should remain NULL.
4. In File Manager, download the original contents of the site's `htdocs/storage/uploads/` directory, retaining filenames and bytes. Also download the seven card SVGs in `htdocs/assets/` if present, for comparison with bundled artwork. No configuration, session or account files belong in this archive. If paths differ, use the actual upload/art paths of this website rather than moving files on the host. Do not edit, publish or delete hosted files.
5. Store these privately under `admin/storage/exports/hosted-legacy/` (or another private directory outside public document roots). Provide the files to this workspace through a private local transfer. Keep the exported SQL as inert backup data until a separate isolated restore is explicitly selected. The next step is local comparison/verification only, with no Supabase import.
6. Compare all referenced art against originals by MIME, dimensions, size and SHA-256; retain unreferenced uploads separately. Compare the hosted draft with both the local draft and Flutter, report any additional IDs or values, and finalize the proposed release only after user review. Retain an off-device copy of the verified private archive before cutover.
