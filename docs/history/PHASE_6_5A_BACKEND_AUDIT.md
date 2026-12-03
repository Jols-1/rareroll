# RareRoll Phase 6.5A backend and admin audit

Migration execution update, 3 December 2026: the three reviewed migrations were approved, applied and verified on the confirmed development project. See [Phase 6.5C migration results](PHASE_6_5C_MIGRATION_RESULTS.md). Earlier audit and local-test statements below are historical.

Live status update, 3 December 2026: MCP is authenticated and the database review is complete. See [Phase 6.5C](PHASE_6_5C_LIVE_DATABASE_REVIEW.md) for actual inventory, migration comparison and the pending write approval. The original audit observations below are historical.

The local audit and migration drafts are ready. The live Supabase database inventory is pending OAuth. Phase 6.5B starts with the PHP admin and its publishing pipeline. Flutter adoption comes after a parity release and an offline save-recovery check.

## Connection and security evidence

- The official MCP server is registered in Codex with `read_only=true`. Its project reference contains U+200B between `loo` and `ze`. The intended reference is `bimbaptpquotgbrlooze`. A temporary client override removed that character without changing the installed configuration.
- The MCP endpoint returned the expected HTTP 401 without credentials. The official MCP handshake through Codex's tool protocol reported `notLoggedIn` and `Auth required` for the corrected URL. No authenticated tool inventory was available. This establishes reachability only. The live project identity, PostgreSQL version, Auth configuration, roles, RLS policies, grants, storage, migration history and advisors are unverified. No remote SQL or changes were executed. [Supabase MCP setup and authentication](https://supabase.com/docs/guides/ai-tools/mcp)
- The hosted PHP deployment tree tracks `htdocs/config.local.php` and its Git version contains a non-placeholder database password. Treat it as exposed. Rotate it and replace the tracked config with a safe example before deployment, preserving the private runtime config outside the web root where hosting permits. Review existing history and backups for the same credential. No value is reproduced here.
- The hosted tree could create a first admin remotely on an empty database, and its web setup helper could run schema initialization and print database errors. The **local hosted copy** now denies both paths by default. If legacy installation is necessary, restrict access privately before temporarily setting `allow_web_setup` to true, then remove the helper and disable setup. Existing accounts can continue signing in. The live host's code and account state were not verified or changed.

Once the corrected read-only MCP connection authenticates, record the project identity and migration history, then inspect application schemas, tables, views, RPCs, grants, RLS flags and policies, buckets and Storage policies. Run security and performance advisors. Check Auth signup, MFA and redirect configuration in the dashboard where MCP does not expose those settings. Inspect metadata and aggregate counts without exporting user records. Compare that inventory with the draft migration object names before staging any SQL.

## Existing data and ownership

| Source | Today | Destination |
| --- | --- | --- |
| `PackCatalog`, `GameCatalog.starter`, `CardGenerator.cards`, card SVGs | Bundled starting balance, tiers, pack counts and taps, prices, rarity odds, regular-card identities, values and pools | Bundled immutable fallback. Publish matching content as the first remote snapshot |
| PHP `Catalog::seed`, `Store` and MySQL setup | `admins`, `login_attempts`, singleton `catalog` with draft/published JSON, revision counters and timestamps. Upload files live on disk | Admin Auth and content records in Supabase. Export legacy draft, active release and uploaded files together |
| `catalog_fixture.json` and published schema 1 response | Flutter parser fixture and `{version, publishedAt, catalog}` contract. Remote pack availability is not parsed. Uploaded art is tied to same-origin `/art.php` | Contract test input. Version future additions explicitly and handle assets before switching endpoints |
| `PackGame` and `HelperDefinition` | Tap and automatic upgrade prices start at 30 and 200 and double, with both capped at 10. Unlocks cost 500 and 1,000. Auto speed starts at 0.5 progress/sec per level. Special Card chances, passive coefficients, cap and reward logic are defined in Dart | Keep current values live in Dart until approved parity fixtures exist. Future release data can carry typed prices, rates and coefficients. Formulas, rounding, RNG and simulation remain local |
| `SaveRepository`, `PackGame.toJson` | Shared preferences key `rareroll_save`, schema 3 with migration from v1/v2, coins, active progress, FIFO queue, inventory and discoveries, upgrades, `helpers`, automation, and preferences | Local authority. No player account or cloud progress required |
| `GameTokens`, `GameMotion`, reveal configuration, packaged audio and manifest | Presentation and media settings. QA JSON records test evidence | Local app assets and source. QA reports are not live game config |

Flutter currently fetches a catalog before loading the save when the endpoint is enabled. Fetch has a five-second timeout and falls back to bundled definitions. A save can reference a remote-only ID or uploaded image. On a cold offline restart, the bundled fallback can therefore leave the save intact but unusable or artwork missing. Catalog schema revision and save schema version are separate concerns.

Before remote adoption, persist the validated catalog plus verified art locally by release version. Load the save and matching release first, and fetch later with timeout and compatibility checks. Commit a candidate atomically after its required assets validate. Pin existing paid queues to their rules, install compatible releases at safe boundaries, and retain any versions referenced by local saves. Preserve stable IDs and the `helpers` save key. A fresh install must play from bundled data offline. A missing legacy catalog must trigger recovery with the original save intact.

## Database and publishing design

The first two migration drafts preserve the existing JSON contract. `rareroll_private.admin_member` maps Supabase Auth users to editor or publisher privileges. The singleton draft uses optimistic revisions. Every publish or rollback appends an immutable release, then advances a singleton pointer with a foreign key in the same transaction. Rollback reissues an earlier compatible payload under a new version. A rollback that drops a published ID is rejected. The first parity release must be compared with the bundled catalog and any existing MySQL publication before import. On a populated legacy deployment, preserve legacy release references through an explicit import map.

| Caller | Allowed |
| --- | --- |
| Anonymous Flutter client | Execute `rr_catalog_v1` to read the active sanitized snapshot |
| Authenticated user outside the editor membership table | Active snapshot only |
| Invited editor with MFA at AAL2 | Draft read/save and paged release history |
| Invited publisher with MFA at AAL2 | Editor rights plus publish and compatible rollback |
| DB operator | Provision or revoke memberships and run approved migrations |

Private tables have RLS enabled, no client policies, and no client table grants. The exposed functions are security-invoker wrappers over narrowly scoped private functions with fixed search paths and explicit membership checks on admin calls. Configure the Data API to expose the intended wrapper schema and keep `rareroll_private` unexposed. Use the publishable key and the signed-in administrator's access token through PHP. The browser gets a secure PHP session cookie and keeps existing CSRF protection. Disable open admin enrollment. Keep privileged keys and DB credentials out of shipped clients. [Supabase Data API grants and RLS](https://supabase.com/docs/guides/api/securing-your-api)

Publishing validates ID uniqueness, relationships, bounded integers, full odds coverage and exact totals, viable pools and Beginner recovery. It projects only the public contract. V1 draft files can carry legacy assets, but V1 publication accepts only known bundled art paths. A first release with custom art needs an asset-compatible facade or versioned Supabase asset contract first. Stage uploads privately using authenticated editor policies, then publish content-addressed assets with validated size, MIME and digest. Release assets may be publicly readable by immutable URL. Keep drafts private and retain assets referenced by releases. Review the actual Storage policies and finalize promotion before adding any bucket migration.

Future authoring data should use reusable stable keys and explicit relationships. Add typed tables when their gameplay contracts are approved, then compile them into the same immutable release envelope.

| Future content | Proposed relationship and published data | Local state |
| --- | --- | --- |
| Auto pack spawning | `spawn_rule` references stage and pack, with cadence, eligibility and limits | Foreground clock, pending grants and queue |
| Stage progression | `stage` has stable ID and unique sequence. `stage_pack` maps eligible packs. Typed unlock rule references the required prior stage or approved stat | Current stage, completed stages and milestones |
| Card Mastery | `card_mastery_level` references card and level, with approved threshold and named effect | XP, levels, progress and deduplicated earned rewards |
| Special Cards | `special_card`, level coefficients, and `pack_special_odds` reference stable legacy card/pack IDs | Existing permanent ownership and levels, separate from regular sales |
| Economy | Release-scoped `upgrade_level`, prices, sale values and currency parameters with typed bounds | Transactions, rounding, RNG and save migrations |

Normalized catalog authoring relationships are pack ↔ card through eligible pools, pack ↔ rarity through odds, card → rarity, and stage ↔ pack through stage eligibility. Use composite uniqueness and indexes for foreign-key access paths. Validate cross-row sums and recovery at publish time. Keep future systems absent from the live V1 payload until their implementation and balance are approved.

## InfinityFree decision and Phase 6.5B order

InfinityFree can remain the **human-facing PHP and plain JavaScript admin host**, conditional on a staging smoke test of PHP cURL over HTTPS, TLS validation, login/MFA, PHP sessions and bounded upload sizes. Its documentation permits outbound HTTPS on 443, while free hosting blocks direct PostgreSQL ports and applies a browser challenge to inbound non-browser requests, including mobile clients. Flutter should read published content and images directly from Supabase or a separately hosted HTTPS facade. PHP should make outbound Auth/Data API/Storage requests. Avoid using the InfinityFree PHP endpoints as the native app's data or artwork origin. [InfinityFree outbound connections](https://forum.infinityfree.com/t/can-i-connect-to-other-servers-from-my-website-sockets-curl-and-apis/49348) · [InfinityFree browser security](https://forum.infinityfree.com/t/browser-security-system-features-and-limitations/49353)

1. **Admin safety and import.** Authenticate read-only MCP, baseline production, rotate the tracked credential, export MySQL draft/publication and verify upload backups. Treat `admin/` as the local source tree and `admin-infinityfree/htdocs/` as a deploy copy. Establish a reproducible package step so fixes do not drift.
2. **Admin functionality first.** Add an invitation/MFA flow, session expiry and revocation, role-based navigation, Supabase-backed repository, import/export preview, schema validation and diffs, release history with actor/revision, compatible rollback, and private-to-public art promotion. Existing cards, packs, odds, rarities and starting-coins editors can be reused. Future stage, spawning, Mastery, Special Card and economy editors follow their approved contracts.
3. **Staging and publishing.** After explicit authorization to leave read-only operation, run the migration and security checks in a disposable Supabase project, confirm exposed schemas and Auth configuration, verify anonymous denial for all admin endpoints and test publish/rollback with two editors. Stage the existing release and compare every value before a cutover.
4. **Flutter adoption.** Add versioned offline catalog/art caching and save compatibility in the existing repositories and model/controller flow. Test first launch offline, a previously synced restart offline, partial download, malformed payload, an old installed save and paid queue, and safe rollback. Gate new mechanics separately.

## Local verification

Both CLI-generated drafts were applied only to an isolated in-memory PostgreSQL VM with stub Supabase Auth claims. Checks passed for fixture publication, anonymous and non-member denial, MFA, editor-only access, publisher actions, stale revisions, invalid odds, removed-ID rejection, compatible rollback, and public field projection. PHP syntax checks passed for the three hosted files. A local PHP harness with setup disabled observed HTTP 403 from the account setup action and 404 from the database setup helper without connecting to MySQL. Live schema, PostgREST settings, OAuth, Storage policies and deployed hosting compatibility remain unverified.

Migration drafts: [storage](../../supabase/migrations/20261202184317_rareroll_catalog_storage.sql) and [API and publishing](../../supabase/migrations/20261202184515_rareroll_catalog_api.sql).
