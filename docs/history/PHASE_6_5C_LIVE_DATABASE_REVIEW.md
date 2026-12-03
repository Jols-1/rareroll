# Phase 6.5C: live database review and migration approval

Execution update, 3 December 2026: the user approved the development target and all three reviewed migrations. They have now been applied and verified successfully. See [migration results](PHASE_6_5C_MIGRATION_RESULTS.md) for actual history versions, live RLS verification and remaining setup gates. The review below records the pre-execution baseline.

Reviewed on 3 December 2026 (Asia/Singapore). The read-only database audit and review of all three local migrations are complete. The revised migration set is suitable for initial development schema creation, subject to explicit confirmation/approval of the development target. No remote migrations, DDL, DML, account provisioning, credential rotation or deployment have been performed. Phase 6.5C execution is waiting for approval.

## Live target and access boundary

Project reference: `bimbaptpquotgbrlooze`. API origin: `https://bimbaptpquotgbrlooze.supabase.co`. PostgreSQL: **17.12**. The authenticated MCP uses the database role `postgres`; MCP OAuth is separate from application Auth accounts.

The current registered MCP URL omits `read_only=true` and advertises write tools. Its SQL session reports `transaction_read_only=off`. This audit therefore used a read-only **operation boundary**, not a database-enforced read-only session: only SELECT metadata queries, migration listing, advisors and documentation lookup were invoked. No configuration was changed. Approval will authorize scoped write-tool use; there is no need to repeat authentication or MCP installation. Do not invoke write tools before approval.

MCP identifies the project, but does not certify whether the owner uses it for development or production. Approval must explicitly identify this reference as the approved development project. If another project is intended, re-run the live comparison there before applying anything.

## Live inventory and security findings

| Area | Observed live state | Review result |
| --- | --- | --- |
| Application schemas/tables/views | No application relations; `rareroll_private` absent | No schema/table/index/trigger collisions |
| Application RPCs | None of the nine proposed `rr_*` RPCs exist | No RPC collisions |
| Migration history | Empty | All three local files are unapplied |
| Auth | 0 users; `auth.users.id` is UUID NOT NULL with primary key; no PUBLIC/anon/authenticated table grants in Auth | Membership and staged-owner foreign keys match; do not modify managed Auth tables |
| Storage | 0 buckets, 0 objects, no Storage policies; `storage.objects` and `storage.buckets` already have RLS | No `rr-art` bucket/name or policy collisions; existing client DML grants are contained by RLS |
| Storage ownership | Managed tables owned by `supabase_storage_admin`; `postgres` is not a member | No ownership or managed-table ALTER is proposed. Live `supautils.policy_grants` explicitly permits postgres policies on `storage.objects` |
| Storage contract | Required id/name/public/limit/MIME columns, object metadata and bucket FK exist; current-object uniqueness enforced | Bucket insert and object lookups are compatible. Versioning defaults to DISABLED and lifecycle fields to NULL; drafts leave those managed controls unchanged |
| Public privileges | Client roles cannot CREATE in public. Existing default privileges include broad non-content privileges on future public tables | All application tables are private, RLS enabled and explicitly revoked; public RPC execution is explicitly enumerated. No broad default-privilege changes are needed |
| Extensions | plpgsql, pg_stat_statements, uuid-ossp, pgcrypto, supabase_vault installed | No extension installation or upgrade required |
| Advisors | Security, performance and health coverage complete. Two security warnings, no other reported issues | Both warnings concern one existing helper, described below. A clean project-wide security claim would be inaccurate |

### Existing automatic-RLS helper

`public.rls_auto_enable()` is an existing SECURITY DEFINER event-trigger function owned by postgres with `search_path=pg_catalog`. Its default PUBLIC EXECUTE permission also gives anon/authenticated execution privilege. The enabled `ensure_rls` event trigger invokes it for public-table creation.

The security advisors flag anon and authenticated execution separately. Its return type is `event_trigger`, so this is not evidence that it can be called successfully as an ordinary RPC or used to execute arbitrary DDL; no exploitation was attempted. The appropriate scoped permission cleanup is to revoke client execution while retaining the helper and event trigger.

The **first local migration now includes that cleanup**, guarded by expected event-trigger return type and SECURITY DEFINER status. If the helper is absent on a fresh local database, the cleanup is skipped. If the name has been repurposed unexpectedly, migration execution stops for review. The live function has not been changed, and the warnings remain outstanding until an approved migration is applied and advisors are rerun.

References: [advisor guidance](https://supabase.com/docs/guides/database/database-linter?lint=0028_anon_security_definer_function_executable), [Supabase platform policy grants](https://github.com/supabase/postgres/blob/develop/ansible/files/postgresql_config/supautils.conf.j2), [managed-role constraints](https://supabase.com/docs/guides/database/postgres/roles-superuser).

## Comparison of the three migrations

| File, in application order | Reviewed effects and compatibility | Decision |
| --- | --- | --- |
| `20261202174533_rareroll_catalog_storage.sql` | Add private schema, membership, shared draft, immutable release store and active pointer; seed only empty draft/pointer rows; enable RLS and deny direct client table/sequence access. Auth UUID FK matches. Added scoped cleanup of existing helper execution grants | Ready for development approval after the local correction |
| `20261202174538_rareroll_catalog_api.sql` | Add constrained private functions and five public invoker RPCs; require membership and AAL2 for admin access, publisher status for publication; compare draft/current revisions, validate published JSON and stable-ID compatibility; project only public fields; append rollback releases | Ready; unchanged by this review |
| `20261202175952_rareroll_admin_security_assets.sql` | Add private immutable artwork metadata, release-asset bindings and four RPCs; create a private 5 MB PNG/JPEG/WebP bucket; insert/read policies only, no client overwrite/delete; retain legacy art IDs and version mapping; validate asset metadata/existence before publishing | Ready; unchanged by this review. Real Storage HTTP/digest behavior still requires post-migration integration tests |

Together these introduce **six private application tables, nine public RPC wrappers, one private bucket and two Storage policies**. They create no Auth users, memberships, game content releases or economy changes. They do not alter managed Auth/Storage table ownership, Auth settings, website deployment or Flutter. Application roles cannot edit/delete release history; the database operator retains administrative authority.

The PHP facade validates image bytes/digest; PostgreSQL cannot hash remote Storage bytes. SQL checks metadata/existence. This boundary and the lack of automatic orphan-asset cleanup are unchanged from 6.5B.

## Local verification for this review

`node supabase/tests/admin_security.mjs` passed with a simulated audited platform RLS helper and enhanced Storage column/default/FK/uniqueness shape. The same suite passed with `RR_NO_PLATFORM_HELPER=1` to cover fresh local databases. Existing tests cover publication, rollback, AAL1/nonmember/anonymous denial, editor/publisher separation, revision conflicts, odds/ID validation, field projection, staged-asset privacy and immutable object access.

Added checks prove:

- PUBLIC/anon/authenticated no longer confer client EXECUTE on the helper after migration.
- The automatic-RLS event trigger stays enabled and still enables RLS on a new local public test table.
- An incompatible helper stops the first migration, leaving no private schema after rollback.

These tests run migrations only in in-memory PGlite, with stub Auth/Storage services. They do not simulate every platform event trigger or the Supabase HTTP services. The live review verifies the relevant platform definitions and policy-creation authorization; actual application and post-apply checks require the requested approval.

The prior PHP/browser/package checks were not repeated because this review changes only a local SQL draft, SQL regression tests and documentation. No skills or runtime packages were installed.

## Exact approval set and execution plan

The ordered filenames and SHA-256 hashes of canonical UTF-8/LF SQL are recorded in [migration_review.json](../qa/phase65c/migration_review.json). Read-only metadata and advisor evidence is in [live_database_audit.json](../qa/phase65c/live_database_audit.json). Neither file is an execution authorization.

After explicit approval:

1. Verify the target reference/origin and file hashes. Recheck migrations, names, helper definition/permissions, policy state and bucket collisions. If live state differs materially, stop and review it before writing.
2. Use MCP `apply_migration` for the three reviewed files in filename order. Preserve each transaction and record a migration history entry. Do not execute DDL through ad hoc `execute_sql`.
3. After each migration, inspect the resulting objects, RLS, grants and history. If any step fails, stop and inventory actual state; do not drop schemas, change managed ownership, blindly retry completed files or rewrite migration history.
4. Verify the helper's client permissions are removed and its event trigger remains enabled. Verify all six tables deny direct clients, public read returns no release before publication, admin RPCs enforce membership/MFA, and Storage policies/bucket remain private. Re-run security, performance and health advisors and report any remaining or intentional findings.
5. Stop before Auth invitations/membership grants, production imports/publication, credential rotation, deployment or Flutter integration unless separately authorized. Empty membership/draft state deliberately keeps admin/content use closed.

## Remaining readiness checks after schema creation

The current MCP tools do not expose Auth runtime configuration or the externally configured PostgREST exposed-schema list. Database settings contain no `pgrst.db_schemas` override. These settings must be checked through the dashboard or an approved management interface: public signup disabled, invited-user password provisioning, TOTP available/enforced, exact HTTPS redirects, JWT lifetime, rate limits, and `rareroll_private` absent from exposed schemas. Unverified settings are not treated as safe defaults. They do not prevent creating an empty, default-deny development schema, but they gate admin use and membership provisioning.

The previously exposed InfinityFree MySQL credential still requires manual rotation. Real GoTrue/Storage/PHP integration, InfinityFree HTTPS/cURL/cookie/access-rule checks, real legacy parity import and artwork integrity checks remain required. Flutter remains unchanged and must wait for those gates and the approved offline cache/save-recovery design.

Approval requested only for write operations needed to apply and verify this reviewed migration set to **development project `bimbaptpquotgbrlooze`**. The user explicitly required approval before write access/application, so this is the stopping point for the read-only portion of Phase 6.5C.
