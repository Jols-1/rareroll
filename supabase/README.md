# RareRoll Supabase migrations

**Phase 8 prepared, not applied:** `20261203134042_rareroll_pack_spawning.sql` adds optional V1 spawn validation/projection to the existing publishing functions. It preserves releases, drafts, grants, Auth and artwork. A function-body preflight guard prevents replacing unreviewed changes. Apply only after explicit approval; see [Phase 8 deployment requirements](../docs/PHASE_8_IMPLEMENTATION_RESULTS.md). Offline SQL tests cover both old releases and new spawn fields.

Current addition: `20261203121046_rareroll_temporary_test_admin.sql` is applied. It permits AAL1 only for the sole UUID-marked temporary member, preserving existing grants, private schemas, publisher checks and Storage immutability. See [account and removal procedure](../docs/TEMPORARY_TEST_ADMIN.md). Do not replay any migration. The local filename matches the MCP-recorded version; no history repair was performed.

The three reviewed SQL files have been applied successfully to the approved development project `bimbaptpquotgbrlooze`. Do not apply them again. Their reviewed SQL contents are preserved; local filenames now match the recorded remote versions. See [Phase 6.5C results](../docs/history/PHASE_6_5C_MIGRATION_RESULTS.md) and the [execution evidence](../docs/qa/phase65c/development_migration_execution.json).

| Local prepared version | MCP-recorded live version | Name |
| --- | --- | --- |
| 20261202174533 | 20261202184317 | rareroll_catalog_storage |
| 20261202174538 | 20261202184515 | rareroll_catalog_api |
| 20261202175952 | 20261202184547 | rareroll_admin_security_assets |

MCP assigned execution-time versions. Local filenames have now been reconciled to those versions with unchanged SQL hashes. See docs/qa/phase65c/migration_reconciliation.json. Do not replay files or repair remote migration history. The approved SHA-256 SQL manifest remains in docs/qa/phase65c/migration_review.json.

The development project now has one MFA-enrolled publisher, three development releases and two test images. Live PHP/Auth/Storage integration passed; production legacy parity remains a separate approval gate. See [live integration results](../docs/history/PHASE_6_5C_LIVE_ADMIN_INTEGRATION.md). No website deployment or Flutter integration has occurred. Keep rareroll_private out of exposed schemas and do not use service-role keys in PHP or Flutter.

Run offline SQL regressions from the repository root:

```powershell
npm ci --prefix supabase/tests
node supabase/tests/admin_security.mjs
$env:RR_NO_PLATFORM_HELPER = '1'
node supabase/tests/admin_security.mjs
```

These execute migrations only in an in-memory PostgreSQL instance with stub Auth/Storage tables. The live execution also verified restricted anonymous/nonmember access and automatic RLS using a rollback-only probe. Optionally set RR_LEGACY_BUNDLE to a verified private legacy export directory for local parity checks. Tests do not create live accounts or upload data.
