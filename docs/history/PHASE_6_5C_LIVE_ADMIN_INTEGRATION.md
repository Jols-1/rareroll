# Phase 6.5C: live administrator authentication and integration

Completed development integration on 3 December 2026 (Asia/Singapore), project `bimbaptpquotgbrlooze`. The primary publisher signed in, enrolled TOTP and completed MFA privately. Real HTTP integration tests passed for content authoring, publication, artwork and rollback. No production content was imported; Flutter and gameplay remain unchanged.

Final continuation: the user selected the current Flutter bundle as the sole initial authority, cancelled remaining legacy exports/comparisons/merges, and authorized publication plus Phase 6.5D. **Release 4 / draft revision 5** is verified, and Flutter offline synchronization is implemented. See [actual 6.5D results](PHASE_6_5D_IMPLEMENTATION_RESULTS.md). The [content comparison](PHASE_6_5C_REAL_CONTENT_PARITY.md) and remaining-work snapshot below are historical; do not resume cancelled InfinityFree work.

## Migration reconciliation

Latest gate: [Phase 6.5E–F deployment verification](PHASE_6_5EF_ONLINE_ADMIN_DEPLOYMENT.md) is complete, including fresh authenticated logout. The website is online independently of local PHP; release 6 / draft 9 remain unchanged.

Subsequent hosting milestone: the user separately approved deployment to InfinityFree. Active **release 6 / draft revision 9** preserves approved release 4 exactly. Hosting-password update, deployment, hosted MFA/publish/rollback and private artwork checks are recorded in [hosting results](ADMIN_HOSTING_DEPLOYMENT_RESULTS.md). Earlier deployment and credential gates below are historical.

The three local filenames now use the existing remote versions: `20261202184317`, `20261202184515`, `20261202184547`. Their reviewed SQL SHA-256 hashes are unchanged. No migrations were reapplied and remote history was not repaired or rewritten. The original approval manifest remains historical evidence; [migration_reconciliation.json](../qa/phase65c/migration_reconciliation.json) maps reviewed filenames to current paths.

## Authentication and configuration

The user created only the explicitly provided Auth account, with a password entered privately in the Supabase Dashboard. The account record was confirmed before its UUID was assigned `can_publish=true`. No DB administration/service-role privileges were given to the website. No temporary accounts were created.

Custom email-template editing required SMTP in the user's setup. The user chose manual Dashboard provisioning, so no invitation email or SMTP service was used. The unused invitation/password-setup implementation was removed. The existing password-login and TOTP flow handles this account; future users require operator provisioning and explicit membership.

Independent runtime checks confirmed:

- Public signup disabled, anonymous sign-ins disabled, email confirmation required.
- PHP connects to Supabase using verified HTTPS and a publishable key, with no service-role key.
- The primary user has one verified TOTP factor and publisher membership.
- Real refresh-token rotation succeeded; CSRF and account identity were preserved, and publisher authorization still required AAL2.
- JWT lifetime is 3,600 seconds.
- Anonymous Data API catalog retrieval returns HTTP 200 and release 3; anonymous admin access is HTTP 401.
- Explicit Data API requests for `rareroll_private`, `auth` and `storage` schemas are rejected. Anonymous OpenAPI-root introspection returned 401 and was not bypassed.

The user reported these additional Dashboard values without changing them:

| Setting | Value |
| --- | --- |
| Signup/sign-in rate limit | 30 requests / 5 minutes / IP |
| Token refresh limit | 150 / 5 minutes / IP |
| Verification limit | 30 / 5 minutes / IP |
| Email limit | 2 / hour |
| Anonymous sign-in limit | 30 / hour; sign-ins disabled |
| Enforce single session | Disabled |
| Provider timebox / inactivity | 0 / 0 (Never); controls require Pro |
| Refresh-token reuse interval | Not displayed; unverified, not assumed |
| Exposed Data API schemas | graphql_public, public |
| Automatic new-table exposure | Disabled |
| Extra search path | public, extensions |
| Maximum rows / pool | 1,000 / automatic |
| Development Site URL | http://127.0.0.1:8090 |
| Exact development redirect | http://127.0.0.1:8090/ |

The website retains PHP-level one-hour inactivity and eight-hour absolute limits, strict session mode, HttpOnly/SameSite=Strict cookies, session-ID regeneration and CSRF checks. Development sessions use a dedicated ignored directory. Secure cookies are disabled only in the loopback HTTP development profile; the production example keeps them enabled and hosting requires HTTPS. Provider sessions being unbounded on Free does not mean the PHP admin session is unbounded. Issued JWTs retain their normal expiry behavior; no immediate JWT-revocation guarantee is claimed.

The private development profile is `admin/storage/config/supabase-development.php`, outside the public document root and excluded from Git and packaging. The existing MySQL configuration was preserved. Start the configured website with `./admin/bin/start-development.ps1`. No credentials, MFA secrets, cookies or JWT values were written into reports or test output.

## Actual integration tests and fixes

Tests used the real authenticated PHP session after the user completed MFA in their own browser. The separate automated browser was not authenticated; its test refused to write. CLI test tools then used the existing private server-owned session without exposing session identifiers or bearer tokens.

The fixture derives from the existing bundled catalog. Card/pack/rarity IDs, names, values, prices, counts, taps and odds were retained. A development description marker and private draft marker identify the fixture. Original artwork was not replaced on disk.

Passed checks:

1. Preview and import the development fixture into the empty shared draft; unpublished content stays private.
2. Publish release 1; private draft metadata is stripped from public JSON.
3. Reject a stale revision with HTTP 409.
4. Save unfinished odds as a draft but reject publishing them with HTTP 422; active release stays unchanged.
5. Upload a locally generated PNG through the real PHP upload endpoint to private Supabase Storage; anonymous preview is denied and authenticated bytes match SHA-256.
6. Publish the artwork draft as release 2; anonymous retrieval through the facade succeeds with the expected digest.
7. Roll back to release 1 as new immutable release 3; history records `restored_from=1`. Restore the working fixture draft, revision 4, without another publication.
8. Verify anonymous published catalog access and denied admin/private schema access over HTTP.
9. Stage a second, unpublished fixture through the existing reusable staging logic; owner download matches its digest, while anonymous asset metadata and direct Storage download are denied.
10. Test editor authorization inside a rollback-only database transaction using the real member UUID and transaction-local AAL2 claims: draft/history access and save succeed; publish/rollback fail; AAL1 access fails. The transaction leaves the committed publisher membership and draft unchanged. This is a live database authorization test, not a separate editor HTTP login; the user declined test accounts.

The first run found a PHP transport bug: PostgREST returned the stale-revision SQLSTATE `40001` as HTTP 5xx, and generic outage handling masked it as 503. The DB guard worked and no stale save was committed. Error-code mapping now runs before generic 5xx handling and returns 409. Regression tests cover the mapping and sanitized server errors. Testing resumed only from the explicitly inspected release-1/draft-1 checkpoint.

Additional session fixes preserve refresh credentials on transient 503, clear unauthorized login state, and synchronize CSRF even on error responses. No policy was relaxed.

Final development state: **one Auth user, one publisher membership, one verified TOTP factor, three releases, active version 3, draft revision 4, two artwork objects**. One PNG is release-bound and retained for history; the other is an intentionally private test fixture. These are development artifacts, not production imports. No history or protected artwork was deleted.

Local verification: 23 relevant PHP unit tests / 48 assertions, PHPStan level 9, JavaScript lint, PHP syntax, the renamed offline SQL regression suite, and 27-file deployment packaging passed. MySQL Store tests were not repeated because this slice changes Supabase integration. No deployment occurred. Evidence: [live_admin_integration.json](../qa/phase65c/live_admin_integration.json).

## Remaining security findings and Phase 6.5D gates

- The security advisor reports one **Leaked Password Protection Disabled** warning. [Supabase documents this as Pro-only](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection). The Free plan remains unchanged; no paid service, custom SMTP or password-disclosure workaround was added. Use unique passwords entered privately and retain mandatory TOTP.
- Six informational [RLS-without-policy notices](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy) are intentional for the private default-deny tables. Two informational [unused-index notices](https://supabase.com/docs/guides/database/database-linter?lint=0005_unused_index) remain; indexes are retained. No unrelated database policies or settings were changed.
- Separate editor-account HTTP login is deferred by user instruction. Database editor permissions passed; a distinct editor browser flow can be tested later only with an explicitly provided address.
- Five existing local legacy artwork files were validated and inventoried privately with MIME, size and SHA-256 in `admin/storage/exports/legacy-upload-inventory.json`. The existing read-only MySQL export and bundle verifier are ready, and export now rejects an accidental Supabase profile. The real legacy database export, complete content parity and production import remain pending. No production content was read into development or imported.
- Rotate the previously exposed InfinityFree MySQL credential manually before hosting rollout. Confirm staging HTTPS, PHP extensions/cURL/session storage, Apache access restrictions and upload limits. Local packaging is not a deployment.
- Before Flutter adoption, approve the real legacy import/parity process and establish a native-compatible catalog/art origin. Relative legacy art URLs currently rely on the PHP facade; InfinityFree's browser challenge remains a hosting constraint. Then implement and test versioned offline catalog/art caching, atomic activation and existing-save recovery in the approved future slice. No Flutter files, saves, gameplay, animation or economy code were changed here.
