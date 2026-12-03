# Phase 6.5E–F: online admin deployment

Completed 3 December 2026 (Asia/Singapore). Public website: **https://rareroll.rf.gd/**.

The website runs on InfinityFree and calls Supabase from hosted PHP. It does not require the developer computer, XAMPP, a local PHP server, or a tunnel. The user approved replacement in the preceding deployment session; this session verified the existing deployment without replacing files again. Phase 7 was not started.

## Phase 6.5D gate

Sufficiently complete for this deployment: [implementation results](PHASE_6_5D_IMPLEMENTATION_RESULTS.md) record 188 passing tests, 31 focused synchronization tests, successful analysis/build, native Android HTTPS/cache retrieval and offline cold-process recovery. Saves, paid queues, atomic updates and fallback behavior were verified. No Flutter implementation changed during hosting work, so these completed tests were retained rather than repeated.

Active release **6** and draft revision **9** still match approved Flutter-derived release 4 exactly. Seven cards, five packs, five rarities, 30 starting coins; prices **10/32/100/275/750**. Six immutable releases remain. No legacy cards, artwork or configurations were imported.

## Actual verification

“Retained” means an executed result from the immediately preceding deployment/integration sessions, not a fresh execution in this session. [Original deployment results](ADMIN_HOSTING_DEPLOYMENT_RESULTS.md) and [6.5D evidence](../qa/phase65d/implementation_results.json) provide context.

| Check | Result and evidence scope |
| --- | --- |
| Public URL / HTTPS | Fresh browser HTTP **200**, RareRoll Studio loaded, **TLS 1.3**. HTTP redirects **301** to the HTTPS URL. |
| Hosting DNS | Fresh Windows default resolver, Cloudflare `1.1.1.1`, and Google `8.8.8.8` all return **185.27.134.208**. Public-resolver TTL was 86400 seconds. |
| PHP compatibility / outbound HTTPS | Fresh hosted session and catalog calls succeed. The PHP cURL transport enforces HTTPS, certificate and hostname verification; catalog retrieval proves outbound Supabase access through that transport. Exact host PHP version and TLS cipher for its outbound connection were not separately measured. |
| Extensions / upload limits | Retained successful **4,918,043-byte PNG** upload and hash-matching authenticated download exercise file uploads, `fileinfo`, image inspection, SHA-256 and Storage transport. Application maximum is **5 MiB / 4096 pixels**. Exact host `upload_max_filesize` and `post_max_size` were not exposed or independently measured. |
| Session storage | Fresh separate requests preserve the authenticated session; refresh succeeds. Server-owned storage is operational. Secure, HttpOnly, SameSite=Strict cookie confirmed. |
| Admin login / MFA | User signed in privately this session. Login and MFA requests returned **200**, protected catalog returned **200**, publisher permission confirmed. No password, TOTP or tokens were recorded. |
| Card management | Fresh seven-card read and existing-card editor opening/cancellation; 12 controls, existing ID read-only. Previous hosted draft writes passed. |
| Pack management | Fresh five-pack read and editor opening/cancellation; 11 controls, existing ID read-only. Prices remain unchanged. |
| Rarity management | Fresh five-rarity read and editor opening/cancellation; three controls, existing ID read-only. |
| Draft editing | Retained hosted save **200**, draft isolation and validation checks. Fresh reads confirm revision 9 and exact approved payload. Editors were cancelled without new writes. |
| Publishing / history / rollback | Retained hosted publish **200** and rollback **200**, producing equivalent releases 5/6. Fresh history returns **6,5,4,3,2,1**; MCP confirms active-release and draft parity with release 4. No duplicate publish/rollback performed. |
| Private artwork | Retained upload **200** and authenticated retrieval **200**, SHA-256 match and `no-store`. Fresh anonymous retrieval **404** for the same staged object. It is not active artwork. |
| Unauthorized access / CSRF | Fresh anonymous draft/history reads **401**, anonymous save with valid CSRF **401**, save without CSRF **403**. |
| Private paths | Fresh config/source/storage/manifest requests redirect **302** to `errors.infinityfree.net`, serving no requested file; setup endpoint **404**. These are host denial responses, not literal 403 statuses. |
| Refresh | Fresh **200**, same administrator and publisher permission, subsequent protected read **200**, no access/refresh token returned to browser. |
| Authenticated logout | Fresh Sign out request **200** in browser network records. New session reports signed out; protected read **401**. A navigation interrupted the first post-click inspection; a subsequent inspection confirmed the result. Issued-JWT immediate revocation is not claimed. |
| Direct game content | Fresh Python `urllib` HTTPS request with certificate verification to Supabase RPC returned **200**, release 6, seven cards and correct prices, without InfinityFree or admin authentication. Flutter's configured endpoint is that same RPC. |
| Flutter offline | Retained Android debug native cache/offline cold-launch evidence and paid-save browser recovery from Phase 6.5D. Release 6 has identical catalog content. No Android device/app was connected this session; no emulator was started, save reset or repeat build performed. |
| Deployment package | Fresh existing packager `--check` passes: **28 files**, no runtime data included. Previous deployed ZIP has 28/28 matching manifest hashes, corrected transport, and no old MySQL config. |

The prior floating-point serialization incompatibility was fixed and deployed before this session; it preserves authored decimal odds and retains exact SQL validation. Existing focused PHP verification passed **25 tests / 57 assertions**, with PHPStan level 9 clean. No migrations, security policies, gameplay, UI, animation, economy, save behavior or dependencies changed in this session.

## Hosting decision and DNS limits

Keep InfinityFree for the browser admin: actual login, MFA, editing, publication, rollback and upload behavior has passed. No replacement host or paid service is necessary for this milestone. This is functional verification, not an uptime guarantee.

The earlier DNS failure is not reproducible. Agreement across three resolvers establishes current resolution, but does not identify the historical cause. Cache/propagation or a transient resolver/network failure remains possible. A Windows curl request failed with a Schannel TLS shutdown error; that is separate from DNS. The browser loaded successfully, while the web-fetch service could not access the URL. Do not treat all client failures as DNS failures.

InfinityFree requires JavaScript/cookies for browser verification and can block API/automated clients ([provider documentation](https://forum.infinityfree.com/t/why-isnt-api-access-working-on-my-website/115198)). The admin is browser-based; the native game retrieves content directly from Supabase. Do not route Flutter through InfinityFree or weaken the challenge/Storage policies.

If access fails again: run `Resolve-DnsName rareroll.rf.gd -Type A`, then repeat with `-Server 1.1.1.1` and `-Server 8.8.8.8`. Compare results before changing local DNS settings. If they agree, inspect browser HTTPS/network errors and the hosting account status instead. No resolver, hosts-file or network settings were changed here.

## Hosting setup and future deployment steps

The following setup was already completed. **No file upload or hosting action is required now.** For a future approved replacement:

1. Back up the current `htdocs` through InfinityFree File Manager to ignored private local storage. Include runtime configuration for private recovery; never commit or share the ZIP.
2. Generate a dedicated package with `python admin/bin/package.py --output .tmp/admin-infinityfree-next/htdocs --https-host rareroll.rf.gd`, then verify it with the same command plus `--check`. Review the generated files/manifest before seeking approval to replace the site.
3. In InfinityFree Dashboard → the RareRoll account → File Manager, verify the target is `/htdocs`. Keep `private/.htaccess`, `src/.htaccess`, `storage/.htaccess` and root `.htaccess`. InfinityFree restricts PHP to `htdocs`, so the user approved **`htdocs/private/config.php` protected by Apache**. Prefer outside the web root on a host that permits it.
4. The private profile uses `backend => supabase`, `supabase_url => https://bimbaptpquotgbrlooze.supabase.co`, the existing publishable key, and `secure_cookies => true`. No service-role key, MySQL login or loopback development session path belongs in it. Keep the private profile out of the generated package, Git and public diagnostic output. Upload only the generated code after approval, preserving that profile and runtime storage. Do not upload development `admin/storage`, tests, tools, sessions or backups.
5. Supabase Dashboard → project `bimbaptpquotgbrlooze` → Authentication → URL Configuration: Site URL **`https://rareroll.rf.gd/`**, Redirect URL **`https://rareroll.rf.gd/`**; remove the obsolete `http://127.0.0.1:8090/` redirect. The previous session saved these settings. This session's Dashboard required a new sign-in, so saved values were not independently reread or changed. The existing password/TOTP flow works at the hosted URL; redirect-based OAuth/email flows were not tested.
6. Verify the public HTTPS URL, private-path denial, hosted session and catalog before testing authenticated writes. Preserve current IDs and payload. Any new publish/rollback appends immutable history; test only with an agreed equivalent payload, and do not restore development-fixture or legacy releases.

The user completed the InfinityFree hosting-password update privately before rollout; the previous session observed success. Old MySQL configuration was removed from the deployed site. Historical Git/backups still contain sensitive old material and must stay private; no credentials were printed or history rewritten. This session did not attempt the old password or rotate anything again.

## Completion and remaining boundaries

Subsequent minor login revision (3 December 2026): deployed Supabase “Email Address” label, native email validation, email autocomplete, email keyboard hints and 254-character limit; legacy username behavior retained. Login/MFA alerts are hidden initially and cleared on form reset/retry. A rejected MFA code now stays on the MFA form. No CSS or backend security change. The login script URL has a version query so existing browsers request the update.

Verification: focused browser checks cover initial visit, malformed email, actual-error rendering, clean reload, MFA challenge/failure and legacy username behavior; no page errors. Hosted malformed email made no login request; a single nonexistent-account sign-in returned 422 with CSRF sent and its error displayed, then reload cleared the error. JS syntax/ESLint, PHP syntax, PHPStan and existing 25 PHP tests / 57 assertions passed. Existing packaging generation/check passed. Pre/post private ZIP comparison verifies all 28 manifest hashes and exactly three changed hosted files: `index.php`, `assets/app.js`, `.package-manifest.json`; private configuration and all remaining files match. Backups are ignored under `.playwright-cli/`. No live successful-login/MFA repetition was needed for this presentation change; MFA failure behavior was verified with mocked responses in `admin/tests/login-ui.js`.

**Phase 6.5E–F is complete for the approved hosted admin on the current development Supabase project.** There is no further required manual setup or approval for this already deployed site. The user is signed out after the logout test; sign in and complete TOTP for normal administration.

Exact host PHP/INI limits, an independent reread of saved Auth URL settings, cross-region uptime and old-password authentication were not measured in this session. The successful functional checks above establish compatibility for the current app and tested upload size. Physical-device profiling, iOS runtime, store signing and broader production rollout remain separate work. Phase 7 requires its own requested scope.
