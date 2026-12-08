# Phase 8.5 website and CMS overhaul

> Artifact locations: Phase 10.5 privately archived historical packages, backups and generated build outputs after SHA-256 verification. Original paths/hashes below remain historical identifiers; see [archive restoration](maintenance/PHASE_10_5_CLEANUP.md). Stable private APK copies remain in the workspace.

Date: 3 December 2026 (Asia/Singapore).
Status at Phase 8.5 delivery: deployed and verified; private Phase 8 APK built, signed and smoke-tested. Follow-up on 4 December 2026: the native synchronization gap described below was completed during authorized Phase 9 work. See [Phase 9 native results](PHASE_9_IMPLEMENTATION_RESULTS.md#phase-85-native-synchronization-gap-completed) and [evidence](qa/phase9/native-catalog-sync.json). Earlier observations below remain historical evidence.

## Delivered

- Supplied landing source preserved in `admin/landing-source/`. Public homepage integrates its artwork, collection carousel, preview pack and standalone offline demo. Guide reflects continuous free spawning; browser demo is identified separately from Flutter. APK downloads remain disabled.
- Admin moved to `/admin/` with isolated assets, grouped navigation, phone section selector, shared page/form/table/card patterns, responsive layouts and keyboard/dialog support. Existing API/artwork URLs stay compatible.
- Dedicated overview, card/rarity editors, weighted pack spawning, referenced artwork library, configuration/import/export, read-only economy insights, publication, paginated immutable catalog history, Android releases, system status and future module readiness.
- Pack settings retain enabled state, fractional weights, effective probabilities, durability, reward range and independent rarity odds. Hidden V1 prices and published IDs remain intact.
- APK manager records version/build, package, minimum API, size, SHA-256, explicit GitHub release asset URL, signing type and notes. Build records are immutable; publication/withdrawal appends events. Optimistic revisions, locking and atomic replacement protect the website-owned private registry. It does not upload or verify APK binaries. Publisher permission, CSRF, existing MFA policy, production signing and a private operator distribution flag gate public availability. The flag defaults to false; configured temporary alias mappings force it off.
- Future stages/boss packs, automation/upgrades, mastery, permanent Special Cards, worlds/prestige, consumables, quests/contracts/achievements and events have explicit contract/readiness descriptions. They are not activated or included in mobile payloads.
- Existing PHP/Supabase auth, token ownership, session limits, MFA, membership checks, CSRF, content revision guards, private Storage and immutable release/artwork behavior preserved. No new package/framework or Flutter gameplay change. The approved existing Phase 8 migration is now applied.

## Verification

- PHP: 43 tests / 109 assertions pass, including APK persistence, immutable build IDs, stale-write rejection, unsafe URL/metadata rejection, distribution/debug-signing gates and publish/withdraw/republish audit history.
- PHPStan level 9 clean; changed CMS/release JavaScript syntax and ESLint clean. Three economy tests pass: exact reward weighting, enabled-card pools, disabled/zero pack weights and invalid-pool behavior.
- PostgreSQL VM regression passes existing migrations plus the prepared Phase 8 migration: authorization/MFA, publisher restrictions, Storage privacy, optimistic revisions, spawn pool validation, V1 prices, field projection and compatible historical rollback. No test payload was sent to the live game.
- Playwright mocked authenticated APIs: all 12 sections at 360, 768 and 1440 widths without page overflow; configuration save, private APK candidate, disabled public publication, optimistic catalog publish and append-only rollback pass. Existing spawn-editor checks pass with fractional/disabled weights, durability, unchanged odds and preserved hidden prices.
- Supplied homepage checked at 360, 768 and 1440 widths, reduced motion, preview dialog and absence of public APK links. No page runtime errors. Desktop/mobile captures inspected in `docs/qa/phase85/`.
- Real local HTTP checks: anonymous catalog/release registry return 401; public downloads return an empty JSON list; `/admin/` serves the login shell. Apache protection and actual hosting behavior require post-deployment checks.
- Fresh Flutter analysis is clean and all 166 tests pass. Live hosted-code/client compatibility and protected portal verification pass. A new private APK is built; it has not been publicly distributed.

## Live preflight and backup

Authenticated dashboard access confirmed. Supabase MCP read-only review: active release **12**, draft revision **30**, **10** immutable releases, **8** cards, **6** packs and **5** rarities. Draft equals the active payload. Existing user-authored extra card/pack and artwork are authoritative. Spawn fields are absent and use documented client defaults; publication is not needed to deploy the website.

Draft MD5: `464d7e34cf5d6d90df452ea19c2dc51f`. Both live function-body hashes match the existing Phase 8 migration preflight. Only the four previously applied migrations are recorded remotely.

Private hosting backup: `.playwright-cli/rareroll-before-phase85-20261203.zip`; 72,164 bytes, 33 entries, ZIP integrity valid, protected configuration present, all **28/28** deployed manifest hashes match. SHA-256: `fa7d998017cb0d1bbb80a1a7bb54f4324d5c32f397f6d86cda29989643eb5377`. Do not publish or inspect private runtime values. Existing backups remain preserved.

Prepared HTTPS code tree: `.tmp/phase85-final/htdocs/`; ZIP `.tmp/phase85-admin-release.zip`, **47 allowlisted files** plus manifest. SHA-256: `0532d15eb095b3940974e174df737c666f97ac8e693a7ff134adcdeb52110527`. Package verification passes; secrets, sessions, artwork/uploads, registry runtime data and developer tools are excluded. `admin-infinityfree/htdocs/` is regenerated from authoritative sources.

## Owner-approved deployment scope (executed)

1. Apply only prepared `20261203134042_rareroll_pack_spawning.sql` through Supabase migration tooling. SHA-256 remains `c4df57f264d6175492bc62d2455c7bab7fe3de69979af33c1ddf77bae611db81`. It updates validation/projection functions only; no draft/release/pointer/table/Auth/artwork mutation. Preserve existing migration history and stop if preflight hashes differ.
2. Upload/extract the reviewed HTTPS code package into the existing `htdocs`, replacing allowlisted code only. Preserve private configuration, sessions, storage, artwork and release registry. Recheck live version/hash immediately beforehand and refresh the private backup if deployment changed.
3. Verify public landing, protected `/admin/`, auth/CSRF, private paths, Supabase reads, spawn editor, public catalog/assets and old/new client contract. Verify actual publication/rollback database paths in a transaction that is rolled back; no new catalog becomes visible to players. Restore the verified code backup if hosting checks fail; never restore older catalog data over user edits.
4. Keep APK public distribution disabled, the current catalog/draft unchanged and temporary access under its existing removal gate. No paid services, Phase 9, unrelated Flutter work or APK distribution is included.

## Live results

The owner explicitly approved applying the migration, replacing hosted code, authenticated verification and transaction-only publication/rollback. Application login was completed privately by the owner. No passwords, MFA codes, auth cookies or JWTs were inspected or logged.

- Migration `rareroll_pack_spawning` applied successfully as **20261203152629**. Supabase assigned that execution-time version. The original prepared file was renamed locally to match; reviewed SQL hash is unchanged. No existing migration was replayed or repaired.
- Reviewed 47-file package deployed through the authenticated InfinityFree file manager. One deployment fix added the existing SVG favicon to the homepage rather than relaxing CSP. Final ZIP: `.tmp/phase85-admin-release-final.zip`, SHA-256 `312de4be07562961a60cc5fcd88ea776ba122a98582debe15b5fcea7c7f94abe`.
- Final private downloaded backup: `.playwright-cli/rareroll-phase85-final-verified-20261203.zip`, SHA-256 `5a093cc0c601fea2fe4200bd31e58ab9e930bb9f062ad4f70d9e19dd801f42e9`. ZIP integrity passes; **47/47** deployed code hashes match the final prepared manifest. Protected configuration hash exactly matches the before-deployment backup; its contents were not displayed.
- Public homepage, preview dialog, `/admin/` login/protected workspace, module MIME and favicon pass. Anonymous admin catalog and APK registry return **401**; downloads return an empty list. Protected PHP/source/storage paths retain the host's existing **302 to its error service**; setup remains **404**.
- Real authenticated publisher session verifies all 12 CMS sections at **390/1440** widths, pack defaults/hidden prices, configuration/history/status/economy screens and all **8** authored artwork images. No page runtime errors or page overflow. Missing CSRF is **403**; stale publish and rollback HTTP requests are **409**.
- Actual database save/publish, optional spawn-field projection, legacy price preservation, stale-version rejection and append-only rollback passed **inside one transaction that was rolled back**. No new release was visible outside that transaction. PostgreSQL sequence values can advance even when inserts roll back; historical rows were not changed.
- Final live state remains **release 12 / draft 30 / 10 releases**, draft MD5 `464d7e34cf5d6d90df452ea19c2dc51f`, 8 cards/6 packs/5 rarities. No catalog or artwork was replaced. Temporary access and mandatory main-account MFA are unchanged; public APK distribution stays disabled.
- The actual Flutter catalog parser fetched direct Supabase HTTPS release 12 and accepted all authored content, legacy prices and documented spawn defaults (including the additional custom pack). Existing APK compatibility follows the unchanged V1 payload; the old APK was preserved and was not downgraded over v4 saves.
- Security advisor remains at the previously documented six intentional private-table default-deny notices and Free-plan leaked-password-protection limitation. No security control was weakened and no paid service activated.

Evidence: `docs/qa/phase85/deployment-verification.json`, `live-mobile-contract.json` and live homepage/card/spawning screenshots. No Phase 9 work occurred.

## Fresh private Android APK

Artifact: `build/app/outputs/flutter-apk/app-release.apk`, version **1.0.0+2**, package **com.example.rareroll**, **65,200,448 bytes**, API **24+**, target API **36**, universal arm64-v8a/armeabi-v7a/x86_64. SHA-256: `0d90964c08180614beffb5444e73cfac0e89dc10e66b0531ea6374174ca89120`.

Built with `flutter build apk --release --no-pub --build-name=1.0.0 --build-number=2 --dart-define=CATALOG_URL=https://bimbaptpquotgbrlooze.supabase.co/rest/v1/rpc/rr_catalog_v1`. Existing Android Debug signature verified using APK v2; certificate SHA-256 matches the previous APK. This is a private sideload testing artifact, not store-ready signing. Portrait orientation/INTERNET permission verified. All three AOT binaries contain the live endpoint; scans found no admin files, private credential markers or administrator identities.

Previous paid-loop APK and its verification record are preserved privately under `.tmp/phase85-private-apk/`; a named copy of the new APK is there too. Existing emulator v4 save was backed up before update. Release APK installed **in place** on the reused Android 16/API 36 x86_64 emulator without uninstall/reset; original installation date remained intact. The existing v4 save restored 30 coins and 8 owned cards. Progress **3/10** survived a force-stop/cold restart. Completing the Beginner Pack added one card (8 to 9), left coins at 30 and spawned a free Basic Pack at **0/18** while unsold cards remained. Settings reported Saved. Accessibility-derived taps and native screenshots verify the flow; no application error logs were observed.

This native run used the verified **cached catalog v4** and showed the offline fallback message; native activation of release 12 was **not confirmed**. Separately, the actual Flutter parser accepted live release 12, and direct Supabase RPC/Storage requests using the client's exact headers retrieved the authored 1,459,679-byte PNG with matching MIME/size/SHA-256. No claim is made that the emulator downloaded that latest snapshot. Host resource pressure caused emulator system UI stalls during startup; the functional checks recovered and are not hardware performance evidence. No physical device or iOS test was run. Native network/settings/save-reset overrides were not introduced; task runtime was closed after checks.

Evidence: `private-apk-verification.json`, `android-private-apk-verification.json`, `live-mobile-artwork.json` and `android-private-apk.png` in `docs/qa/phase85/`. Current build verification is also at `build/app/outputs/flutter-apk/app-release-verification.json`.

