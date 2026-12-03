# Hosted Supabase admin deployment results

Follow-up: [Phase 6.5E–F verification](PHASE_6_5EF_ONLINE_ADMIN_DEPLOYMENT.md) now confirms fresh authenticated login/MFA, refresh and logout, management editors, public HTTPS, DNS and direct Supabase retrieval. The signed-out-only logout limitation below describes the earlier continuation and is resolved. Active release 6 / draft revision 9 are unchanged.

Completed 3 December 2026 (Asia/Singapore). The user approved replacing `https://rareroll.rf.gd/`, removing the backed-up MySQL configuration, setting hosted Supabase Auth URLs, and testing equivalent publication/rollback plus one private upload. Render deployment was cancelled in favor of InfinityFree. No Flutter code changed during deployment or this continuation.

## Deployed behavior

- The hosted PHP/plain JavaScript admin uses the existing development Supabase project `bimbaptpquotgbrlooze`. PHP owns administrator sessions; membership, publisher permission, TOTP/AAL2, CSRF, private Storage and immutable releases remain enforced.
- Active release **6**, draft revision **9**, six retained releases. Releases 5 and 6 preserve the approved release-4 payload; release 6 records `restored_from=4`. A fresh MCP query confirmed release-6 and draft parity with release 4. No legacy content was imported.
- Anonymous hosted catalog retrieval returned HTTP 200, seven cards, and pack prices **10/32/100/275/750**. Flutter continues using Supabase directly.
- InfinityFree's floating-point JSON serialization caused the first hosted publication attempt to fail exact odds validation. The deployed `Supabase` transport sets `serialize_precision=-1`; regression coverage checks preservation of authored decimals. SQL validation and probabilities were preserved. Hosted publication and rollback then passed.
- The previous session verified password/TOTP login, publisher permission, session refresh, Secure/HttpOnly/SameSite=Strict cookies, HTTPS redirection, draft isolation and CSRF rejection. A 4.9 MB private PNG upload and authenticated hash-matching download passed, with `no-store` caching; it was never bound to the active release.
- This continuation independently confirmed anonymous rejection of that image (404), signed-out logout (200), and protected catalog reads after logout (401). The earlier authenticated session had expired before continuation: this is **not** evidence of a fresh authenticated logout/revocation test.

## Hosting protections and backups

The user completed the hosting password update privately; the earlier session observed its success notice. The new password was not read or copied. The prior exposed password remains in historical Git/backups, but the hosting credential update is completed; this continuation did not separately attempt authentication with the old password.

InfinityFree restricts PHP filesystem access to `htdocs`; the user approved `htdocs/private/config.php` protected by Apache. Requests to `/private/config.php`, `/src/bootstrap.php`, `/storage/` and `/.package-manifest.json` returned 302 to `errors.infinityfree.net`, without serving the requested files. `/setup-db.php` returned 404. These are the host's denial responses, not literal HTTP 403 responses. Keep Apache protections in place.

Private before/after backups exist under ignored `admin/storage/backups/hosting/` and `.playwright-cli/`. Both downloaded ZIPs passed CRC checks. The after backup contains the corrected Supabase transport, no `config.local.php`, and **28/28 matching package-manifest hashes**. Backups include sensitive runtime configuration: do not commit or publish them, and do not restore the old MySQL website.

| Downloaded backup | Bytes | SHA-256 |
| --- | ---: | --- |
| `rareroll-before-admin-online-20261203.zip` | 57933 | `736660dfd8e39c270237f471f19d7ec280b0fcc063a631d9ed1784ef8c15c56f` |
| `rareroll-after-deploy-20261203.zip` | 71669 | `782f4c2e00ee2eec3f27c7dae891375e187d41f9bb7231675a9617c137936e11` |

The previous session set the Auth Site URL and hosted redirect to `https://rareroll.rf.gd/` and removed the loopback redirect. The Dashboard browser was unavailable during continuation, so those saved settings were not independently reread. No additional account or service was provisioned.

## Verification and limits

This continuation ran `CatalogTest.php` and `SupabaseTest.php`: **25 tests / 57 assertions passed**. PHPStan level 9 passed. No migrations, publication, fixture uploads, broad audits or Flutter regression suites were repeated.

The prior session's final browser commands checked direct Supabase release 6 with the admin website blocked, then offline paid-save recovery (10 coins, two packs, 3/10 progress). The pasted record contains those commands but not their returned results; treat their final assertions as unconfirmed. Earlier Phase 6.5D browser and Android offline verification remains documented in its implementation report. This continuation did not rerun Flutter or change saves.

Hosting deployment is complete. No additional approval is needed for completed actions. A fresh authenticated logout test or independent Auth Dashboard reread would require another private sign-in if desired. Physical-device profiling, iOS runtime, signed store builds and broader production rollout remain outside this milestone. InfinityFree browser verification can obstruct generic HTTP clients; the native game avoids this dependency through direct Supabase HTTPS.
