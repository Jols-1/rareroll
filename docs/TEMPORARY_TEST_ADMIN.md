# Temporary hosted application administrator

Created 3 December 2026 for testing at **https://rareroll.rf.gd/**, using the existing Supabase project `bimbaptpquotgbrlooze`.

- Website login alias: **`admin`**. The underlying email `olanders111@gmail.com` also works.
- Verified Supabase user UUID: **`9c28ce29-3ce4-4e16-9aa8-b5c0af3947ac`**.
- Password was entered privately through Supabase/user sign-in. It is not in source, configuration, reports, or tool arguments.
- Full RareRoll application membership and publisher permission; **no MFA required for this UUID only**. This does not grant Supabase Dashboard access, database ownership or service-role privileges.
- The main administrator remains `0a7cb709-d630-4ef8-90bf-c86209916f56`, with `test_mfa_exempt=false` and its verified TOTP factor retained.

## Implementation

Migration `20261203121046_rareroll_temporary_test_admin.sql` adds a default-false membership flag and a unique partial index allowing only one exempt member. Existing constrained RPCs and the private Storage access helper accept AAL1 only for that live membership row. Other administrators still require AAL2; anonymous users and nonmembers remain denied. No schema/table grants or public-bucket changes were made. The local migration filename matches the MCP-recorded live version; the original three migrations were not replayed.

The private hosted profile maps `admin` to `test_admin_email` and `test_admin_uuid`. PHP signs in through Supabase Auth, verifies the returned identity through `/auth/v1/user`, checks that UUID for alias logins, then obtains the MFA decision from the database. A mismatch discards the session. The browser cannot choose an exemption. PHP rechecks Auth identity and live membership on protected requests, including refresh; session expiry, CSRF, secure cookies and server-owned tokens remain in place.

The login form accepts either a valid email or the exact alias when the private mapping is configured. Without that mapping it retains the normal Email Address form. No password or privileged API key is stored in the website.

## Card deletion and save compatibility

Existing card editing, pack/odds editing, rarity management, artwork upload, configuration editing, history, publication and rollback are available to this publisher. The editor now exposes **Delete draft card** for unpublished IDs. For published cards it offers **Disable card**, retaining the ID and immutable history for existing mobile saves. A published ID cannot be permanently removed from future compatible releases. This rule applies equally to the main administrator and the test administrator.

## Disable immediately

Use Supabase Dashboard → SQL Editor as the project owner, or the authenticated operator MCP connection:

```sql
delete from rareroll_private.admin_member
where user_id = '9c28ce29-3ce4-4e16-9aa8-b5c0af3947ac'::uuid
  and test_mfa_exempt is true;
```

This removes application/publisher access and the MFA exemption together. The protected RPCs and private Storage paths recheck live membership, so the test account loses those permissions even with an already-issued JWT or PHP session. Publicly published game configuration and released artwork remain readable by players. Membership deletion does not claim immediate revocation of the Auth JWT for unrelated services.

## Remove before public release

1. Delete the test membership using the command above **before** relying on Auth session expiry.
2. In the protected `htdocs/private/config.php`, remove `test_admin_email` and `test_admin_uuid` or set both to empty strings. Keep the Supabase public project key and `secure_cookies=true`; do not replace the whole profile with development configuration. Reload the public page and verify that the alias is no longer offered and `admin` cannot enter the workspace.
3. Supabase Dashboard → Authentication → Users → find **`olanders111@gmail.com`**, verify the UUID above, and ban the user/revoke its sessions through the available Dashboard controls. Do not change the main administrator or global MFA settings.
4. Keep the Auth record banned if audit/asset ownership foreign keys prevent deletion. `rareroll_private.asset.staged_by` retains the uploader UUID. Do not delete released assets, rewrite immutable releases or reassign historical ownership merely to delete the Auth row. A banned, nonmember account with its alias removed is disabled; project-owner cleanup of unreferenced test data can be separately scoped.
5. Verify that the former test session cannot read admin drafts/history, save, publish, roll back, stage artwork or read private staged artwork. Verify that the main administrator still signs in with TOTP and can publish.
6. Confirm `select count(*) from rareroll_private.admin_member where test_mfa_exempt;` returns **0**. The flag/index may remain in the schema: with no exempt row, all members again require MFA. No destructive down migration is necessary.

These actions are on the [pre-release checklist](RELEASE_READINESS.md). Do not disable the temporary account automatically while it is still needed for the requested tests.

## Verification scope

Executed results:

| Surface | Actual result |
| --- | --- |
| PHP / PHPStan / JS | **28 tests / 70 assertions passed**, PHPStan level 9 and JS syntax/ESLint clean |
| Offline PostgreSQL | Existing suite plus temporary UUID/MFA/publisher/Storage/revocation checks passed |
| Browser fixtures | Alias validation/CSRF, MFA-free login, draft deletion, published-ID preservation and prior login/MFA checks passed; no page exceptions |
| Hosted real alias login | HTTP **200**, publisher workspace accessible, **no MFA request**; main retains one verified factor and test account has zero |
| Hosted draft CRUD | Disabled probe created/edited/deleted; original draft payload hash restored exactly. Draft revision **14 → 17**; seven cards remain |
| Publication / rollback | Successful live-database calls in a **rolled-back transaction**; real test-session HTTP calls with intentionally stale versions return **409**. No release appended |
| Artwork | Upload **200**, authenticated retrieval **200**, SHA-256 match, `no-store`; anonymous PHP **404**, public metadata `null`, direct anonymous Storage **400**. Private 114-byte fixture `42bd69f50652e9d663307fd7e55eacc0.png` has zero release bindings |
| CSRF / refresh | Missing CSRF **403**; refresh **200**, same test user and publisher permission, no tokens returned |
| Deployment | Private backups valid; **28/28 code manifest hashes** and protected profile match prepared files; no privileged key in packaged code |
| Game | Active **release 9**, nine releases retained; no Flutter/APK/gameplay/economy/save changes |

The security advisor retains its known intentional default-deny notices and existing Free-plan password-protection limitation. This change introduced no new exposed table/function warning. The visible test workspace is left signed in. Passwords/tokens were not read or logged.

Local SQL regressions cover AAL1 test publication/rollback, main-account AAL1 denial, private Storage ownership/immutability, single-exemption enforcement, publisher restriction and immediate membership revocation. PHP tests cover alias identity binding, UUID mismatch, no token disclosure and the unchanged main-account MFA challenge. Browser fixtures cover alias/email validation, MFA-free test login, draft deletion and published-ID preservation. Existing login/MFA regression tests also pass.

Live checks use the actual test account signed in privately through the hosted alias. Account-policy probes in the live database use a transaction that is rolled back; they do not publish test content to players. Draft CRUD probes are disabled, unpublished and removed afterward. A small PNG upload remains private and unbound to published releases. No Flutter files, APK, gameplay, economy or saves are changed by this task. Phase 7 remains unfinished and was not resumed.
