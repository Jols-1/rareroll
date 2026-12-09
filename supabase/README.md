**Phase 12 applied with owner approval:** `20261208153723_rareroll_worlds.sql` is registered once as `20261208153723` / `rareroll_worlds`, with exact reviewed source and matching preflight guards. It adds private world validation/compatibility and world-only release artwork binding. New draft publication retains published world IDs; historical rollback can restore an earlier world list. No Auth/policy/table changes or historical migration repairs. Additive worlds are published as release 26; draft 57 retains unpublished owner edits. All 14 prior release records and artwork are unchanged. Do not replay this migration. [Phase 12 report](../docs/PHASE_12_IMPLEMENTATION_RESULTS.md).

**Phase 11 applied with owner approval:** `20261208115019_rareroll_prestige.sql` is recorded once as `20261208115019` / `rareroll_prestige`. Fresh preflight body guards were updated only after proving indentation-equivalent Phase 10 bodies. SHA-256 `70ee8671e13653e2b8390e55bfcab6e22d7a420ee1119ab260565f1866a5e9d3`. No replay/repair or table/Auth/policy change. Only additive prestige was published as release 22; draft 55 preserves the owner's unpublished edits and all 13 prior releases remain unchanged. Live validation/publication/rollback checks passed inside a rolled-back transaction. See [Phase 11 results](../docs/PHASE_11_IMPLEMENTATION_RESULTS.md).

# RareRoll Supabase migrations

**Phase 10 applied with owner approval:** `20261203184641_rareroll_upgrade_shops.sql` is recorded live as `20261203184641` (`rareroll_upgrade_shops`). Applied once through the authenticated dashboard with atomic new history registration; no replay/repair. The dashboard reindented source only: exported history and all four function bodies match the reviewed file after stripping line indentation. Actual live body hashes are recorded in `docs/qa/phase10/migration-execution.json` for future guards. Private validators remain denied to client roles; no tables/Auth/policies/grants were changed. Additive upgrades were separately published at release 19 / draft 51; prior live user fields and all 12 historical releases are unchanged. [Phase 10 report](../docs/PHASE_10_IMPLEMENTATION_RESULTS.md).

**Phase 9 applied with owner approval:** `20261203172745_rareroll_stage_progression.sql` is recorded live as `20261203172745` (`rareroll_stage_progression`). Prepared version `20261203163019` was renamed to the execution-time version with unchanged SHA-256 `066f51c9c392e0ff3ad65961e78c3fa70de147919faf3cf99a9154e0f351d991`; no repair/replay. Private validation/projection changes only; the separately approved stage publication is release 17/draft 31. Existing authored fields, all ten prior releases, Auth, grants and artwork are preserved. See [Phase 9 live results](../docs/PHASE_9_IMPLEMENTATION_RESULTS.md).

**Phase 8 applied with owner approval:** `20261203152629_rareroll_pack_spawning.sql` is recorded live as migration `20261203152629` (`rareroll_pack_spawning`). Supabase assigned the execution-time version; the prepared file `20261203134042` was renamed locally with unchanged SHA-256 `c4df57f264d6175492bc62d2455c7bab7fe3de69979af33c1ddf77bae611db81`. No history repair or replay was performed. The migration changes only validation/projection functions; release 12, draft 30, all historical releases, Auth and artwork remain intact. See [Phase 8.5 live results](../docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md).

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
