# Phase 6.5C: approved development migration results

Integration update, 3 December 2026: local migration versions have been reconciled with unchanged SQL, and real publisher login/MFA, refresh, publication, artwork and rollback tests passed. See [live administrator integration](PHASE_6_5C_LIVE_ADMIN_INTEGRATION.md). The migration-execution baseline below is historical.

Completed on 3 December 2026 (Asia/Singapore) against **RareRoll development project `bimbaptpquotgbrlooze`**, PostgreSQL 17.12. The user explicitly confirmed this target and authorized these three migrations. All three applied successfully in the approved order. Every intermediate verification passed; no migration error or schema conflict occurred.

## Applied migrations and hashes

The target API origin was rechecked as `https://bimbaptpquotgbrlooze.supabase.co`. Before execution, each SQL file was normalized to UTF-8/LF and checked against both the approved manifest and the previously reviewed SHA-256 values. All matched. The exact verified SQL was sent through MCP `apply_migration` without alteration.

| Order | Reviewed local migration | Supabase-recorded version | Result |
| --- | --- | --- | --- |
| 1 | `20261202174533_rareroll_catalog_storage.sql` | `20261202184317` | Applied; verified |
| 2 | `20261202174538_rareroll_catalog_api.sql` | `20261202184515` | Applied; verified |
| 3 | `20261202175952_rareroll_admin_security_assets.sql` | `20261202184547` | Applied; verified |

MCP assigned application-time versions because its migration tool accepts a name and SQL, not a caller-specified version. Migration names match the reviewed files. The original local filenames and SQL remain unchanged to preserve the approved review set. **Before any future Supabase CLI push, reconcile local filename versions with this recorded mapping. Do not reapply these files, repair remote history, or run an automatic push against the current mismatch.**

The hash manifest remains at [migration_review.json](../qa/phase65c/migration_review.json). Per-step results, function ACLs, policies, migration history, test SQL and advisor output are saved in [development_migration_execution.json](../qa/phase65c/development_migration_execution.json).

## Verification after each migration

1. **Private catalog storage:** four expected private tables owned by postgres, all with RLS enabled; no anon/authenticated table or sequence privileges; no private policies; empty membership/release state and only the intended empty draft/pointer seeds. The existing helper's anon/authenticated execution was removed, its function definition was unchanged, and `ensure_rls` remained enabled. Storage and Auth stayed empty and unchanged. One expected migration-history entry existed.
2. **Catalog API:** all five expected public wrappers are SECURITY INVOKER, with fixed empty search paths. Anonymous execution is limited to the catalog wrapper; authenticated admin wrappers call the guarded private implementations. All eight private functions have the reviewed execution/security settings. Direct client table access remains denied; no unexpected policies, content or accounts appeared. Public catalog correctly returned NULL before publication. Two expected history entries existed.
3. **Assets/admin support:** all six private tables have RLS; direct client table/sequence access remains denied. Nine public invoker wrappers and sixteen private functions have the reviewed grants and search paths. The private `rr-art` bucket has a 5 MB limit, PNG/JPEG/WebP MIME restrictions, versioning disabled and no lifecycle configuration. Exactly two Storage policies exist: authenticated INSERT for registered immutable paths and SELECT constrained to authorized admin previews or release-bound assets. There are no client UPDATE/DELETE policies. Both release-binding/version-mapping triggers are enabled and the legacy-version column exists. Three expected history entries existed.

Managed Auth and Storage table ownership/schema were not changed. No administrator accounts or memberships, game content releases, staged asset records or uploaded objects were created.

## Live behavior checks

A READ ONLY transaction switched to anon and authenticated roles and used transaction-local synthetic claims without creating Auth users. Anonymous catalog/unknown-asset reads returned NULL, while draft/direct-table reads were denied. Nonmember session, invitation, draft/history, save, publish, artwork registration and direct-release access were denied with the expected insufficient-privilege error. Nonmember AAL1 checks were also denied. The transaction rolled back and the connection role returned to postgres.

The positive invited-editor/publisher/MFA workflows remain untested live because the user explicitly excluded account creation. Those behaviors remain covered locally and require separately approved account provisioning for live integration tests.

**Automatic RLS was tested live:** a separate rollback-only verification transaction created `public.rr_phase65c_rls_probe` without explicitly enabling RLS. The existing event trigger set `relrowsecurity=true`; assertions confirmed the expected enabled trigger. The transaction rolled back. A subsequent read verified the probe was absent and no public tables remained. This test left no persistent schema object and added no migration-history entry.

Final state: 0 Auth users, 0 memberships, 0 releases, 0 staged assets, 0 release-asset bindings, 0 uploaded objects; empty revision-0 draft and empty current-release pointer. The intended private bucket exists. Helper client execution remains denied.

## Advisor results

- **Security:** the two previous SECURITY DEFINER helper warnings are resolved. No warning/error-level findings were returned. Six informational [RLS enabled without policy notices](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy) remain, one for each private application table. This is the reviewed default-deny design: clients have no direct grants, and access goes through constrained functions. No permissive policies were added to silence the notices.
- **Performance:** three informational [unused-index notices](https://supabase.com/docs/guides/database/database-linter?lint=0005_unused_index) concern `catalog_release_restored_from_idx`, `asset_staged_by_idx`, and `release_asset_id_idx`. These are expected foreign-key/access-path indexes on empty tables; they were retained. No warning/error-level findings were returned.
- **Health:** no findings returned.

Advisors do not establish production readiness or verify Auth runtime settings. No unrelated security/configuration changes were made.

## Next required setup steps

1. Reconcile the local-to-live migration version mapping before using the CLI for future migrations. Preserve SQL hashes and the recorded history; do not replay already-applied files.
2. Verify development Auth/Data API settings: public signup disabled; invited-user password provisioning; TOTP support and AAL2 requirements; exact HTTPS redirects; JWT lifetime and rate limits; `rareroll_private` excluded from exposed schemas. These settings are not available through the current database-only MCP tools and were not changed.
3. Configure the PHP admin privately for this development project using its publishable key and secure server sessions. Keep keys/tokens out of Git and logs. Then, with separate authorization, provision invited editor/publisher test accounts and memberships and exercise real MFA, refresh, revocation, concurrent edits, asset staging, publish and rollback with development fixtures.
4. Manually rotate the previously exposed InfinityFree MySQL credential before any hosting rollout. Verify HTTPS/cURL/TLS, cookie/session protection, Apache access rules and upload limits on staging. No credentials were rotated and no website was deployed here.
5. After admin/Auth/Storage integration passes, authorize and verify real legacy content/artwork parity. Flutter adoption still waits for asset delivery compatibility and the approved offline catalog/save-recovery design. No Flutter or gameplay files were changed.
