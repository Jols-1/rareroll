# Phase 9: stage progression and difficulty scaling

> Artifact locations: Phase 10.5 privately archived historical packages, backups and generated build outputs after SHA-256 verification. Original paths/hashes below remain historical identifiers; see [archive restoration](maintenance/PHASE_10_5_CLEANUP.md). Stable private APK copies remain in the workspace.

Date: 4 December 2026 (Asia/Singapore).
Status: **Phase 9 complete**. Owner-approved live migration, website deployment, configuration publication and private release APK delivery verified. Public APK downloads remain disabled. Phase 10 is not authorized.

## Contract and provisional balance

Optional V1 catalog root `stages` uses schemaVersion 1, up to 64 contiguous ordered ranges covering stages 1 through 1,000,000, packUnlocks, up to 256 explicit stage overrides and up to 256 milestone rewards. Historical catalogs omit the field and new clients use provisional local defaults; old APKs ignore it. Published prices and other V1 fields remain intact.

Each range has capped linear curves for packs, durability and card quantity: `min(cap, base + (stage - range.from) * growth)`. Stage requirements round up; durability rounds up; reward counts round down with minimum 1/maximum 100. No sale values or rarity odds are scaled. Optional eligiblePacks and spawnWeights combine with global spawn enablement and pack unlocks. Overrides replace only specified effective fields for one stage.

Defaults: 5 packs per stage; durability 1 + 0.04 per stage, cap 50; card-quantity factor 1 + 0.01 per stage, cap 5. Beginner unlocks at 1, Basic 3, Advanced 6, Premium 10, Legendary 15; custom packs default to 1. Milestones on completing stages 5/10/15 award 50/150/300 coins. All are provisional, configurable values. Explicit milestones can additionally grant enabled ordinary cards by stable ID/count. Bosses, worlds, prestige, mastery and new automation are not implemented.

Future pool validation examines range starts, unlocks, override stages and their following stages; those are all boundaries where eligibility can change. Invalid/empty future pools and unknown IDs/fields are rejected without enumerating a million stages.

## Save migration and transaction ownership

Save key remains `rareroll_save`. Envelope versions 1 through 4 migrate to **5**. Existing saves begin at Stage 1 with zero stage progress; lifetime openings are retained and never replayed for retroactive rewards. Coins, owned/discovered cards, upgrades, helpers/Special Cards, paid FIFO, active progress, preferences and exact catalog references are preserved. Earlier APKs reject newer envelopes safely; downgrade is not a save migration.

The pure model commits ordinary rewards, stage pack progress, a maximum of one advancement and milestone grants together. Persisted stage/high-water state prevents replay after restart or configuration rollback. Animation/audio only present the committed outcome. Existing serialized save ordering and catalog integrity/atomic activation remain.

Current-stage effective requirements, multipliers and completion rewards are frozen as `stageContract` until that stage is finished. Active packs additionally store their scaled durability and card-count bounds; old active/paid packs finish with their original rules. A verified catalog still activates only at the existing empty-paid-queue opening boundary. Eligibility/weights for future spawns use the active verified configuration; the existing stage requirement/reward contract is not retroactively re-evaluated.

Stage 1,000,000 is the representable limit: free opening continues there while its completion reward can be granted only once. Coins/counters are bounded to the exact JavaScript integer range; scaled durability is capped at 1 billion, cards at 100 per ordinary opening. No network request is needed to spawn, progress, advance or grant rewards.

## Preparation and remaining verification

Applied migration: `supabase/migrations/20261203172745_rareroll_stage_progression.sql`. Supabase assigned execution-time version **20261203172745**; prepared version **20261203163019** was renamed locally with unchanged reviewed SQL hash. No migration repair/replay. It adds private invoker validation helpers and replaces only reviewed validation/projection functions, with function-hash preflight guards. Existing tables, grants, accounts and artwork are unchanged; the separately approved publication adds one immutable release.

The CMS Stage Management entry now supports range/curve, unlock, pool/weight, milestone and explicit-override editing plus effective-value previews. Its writes reuse shared draft optimistic revisions; publishing/rollback remain the established operations. No authored catalog is seeded or overwritten. The CMS gives baseline manual work time and expected income including milestone-card proceeds; the Dart simulator includes helper transactions, upgrades and actual reveal timing.

The economy simulator uses actual PackGame reward/helper/stage transactions and OpeningSequence timing. It fast-forwards only simulated unfinished progress; work time uses actual model power/rates (combined manual/auto timing is an estimate). User saves are never read or written by the simulator.

## Verification and deployment candidate

- Full Flutter suite: 176 passing; subsequent automation/reward-cap and catalog checks: 43 passing. Analysis clean. No unrelated collection-close hit-test warning was changed.
- PHP: 46 tests/132 assertions; PHPStan clean. JavaScript: 8 tests, ESLint clean. SQL VM tests pass both with and without the platform helper, including stage validation, privacy projection and historical rollback.
- Browser CMS checks pass at 390/1440 widths: future softlock rejected, effective overrides previewed, contiguous range split, milestones/unlocks saved with expected revision, existing authored content unchanged, stage-aware economy. Evidence: `docs/qa/phase9/admin-stages-390.png` and `admin-stages-1440.png`.
- Real Flutter Web gameplay advanced naturally from Stage 1 to Stage 3 after ten openings. Reload/Continue restored Stage 3, zero of five stage packs, 30 coins, ten cards and the active Beginner Pack at 5/11. Portrait checks at 320/390/430; stage HUD preserves the pack anchor across advancement. Reduced-motion path verified; normal feedback uses existing finite animation and stage audio.
- Bounded model/controller/save/catalog/admin/SQL review resolved the simulation workload bound and omitted milestone-card income. Existing exact snapshot references, verified cache, paid FIFO and atomic activation are retained. No new package or parallel architecture.
- Read-only live preflight: release **12**, draft **30**, **10** historical releases, eight cards/six packs. Draft MD5 remains `464d7e34cf5d6d90df452ea19c2dc51f`.

Prepared candidate `.tmp/phase9-deployment/proposed-catalog.json` adds only `stages` to that exact draft. Every existing field compares equal; PHP validation passes against live Storage artwork mode. The authored custom `testing_ulool` pack unlocks at Stage 1. These values are provisional; neither draft nor release has been modified live.

The actual Dart simulator also accepted the proposed live-data envelope and ran stages 1/5/15, two deterministic samples each: `docs/qa/phase9/proposed-economy.json`. This is a smoke check, not a statistically reliable balance recommendation. The custom authored pack and its existing rewards remain eligible at Stage 1; no comprehensive economy rebalancing was performed.

| Artifact | SHA-256 |
| --- | --- |
| `supabase/migrations/20261203172745_rareroll_stage_progression.sql` | `066f51c9c392e0ff3ad65961e78c3fa70de147919faf3cf99a9154e0f351d991` |
| `.tmp/phase9-admin-release.zip` (50 code files plus manifest) | `06ea884f2240c54badbaa63e19f84317644cef08f082af83022f9b238bd891e1` |
| `.tmp/phase9-deployment/proposed-catalog.json` | `9dcda850a59d0e2cba84515ea9a000dab084efa8164bb49afb2e83bb79ad6bf3` |

## Owner-approved live deployment

Owner approved migration, hosted replacement, additive stage publication, transaction-only rollback verification and a fresh private release APK. All three reviewed artifact hashes were rechecked before execution. Live preflight confirmed release 12/draft 30, ten releases and both guarded function hashes.

- Before replacement: private `.playwright-cli/rareroll-before-phase9-20261204.zip`, 123,229 bytes; SHA-256 `11e1521653cf19742ad7ddf0f928bd5d9b0bd13617af9fbfaa04a084287357cf`. ZIP integrity and all 47 deployed manifest hashes pass. Protected configuration hash matches the prior verified deployment.
- Uploaded/extracted the approved allowlisted archive into existing `/htdocs` using authenticated InfinityFree File Manager. No setup tooling, private config, sessions, uploaded data or APK was uploaded.
- After replacement: private `.playwright-cli/rareroll-phase9-verified-20261204.zip`, 132,893 bytes; SHA-256 `c20536b5f772d05c95d5e2ae2ba21ff3d12a9d3f59678a0c7f088d49a67d9969`. All **50/50** code hashes and the package manifest match; protected configuration is unchanged.
- Owner signed into RareRoll privately after session expiration. The hosted Stage Management form saved revision **31**, then the hosted Publish action published immutable release **17**. The sole change summary was stage progression rules. Optional empty milestone-card objects are serialized by the editor; effective values match the reviewed proposal. Every pre-existing catalog field remains equal.
- Current release **17**, draft **31**, **11** immutable releases. Authored payload MD5 after excluding the new stages field is still `464d7e34cf5d6d90df452ea19c2dc51f`. Full draft MD5 `6e38dedbb21b8cdd927db1026d1fa5d8`; draft equals the new publication. Hash of all ten pre-existing release payloads remains `8dff1971dad82b960048748806c6758d`. Identity-sequence gaps reflect rolled-back verification inserts, not deleted releases.
- Live SQL save/publish/historical rollback executed as the existing temporary publisher via authenticated-role claims in a single transaction. Stage projection and append-only rollback to release 12 passed; the whole transaction was rolled back. Separate checks confirmed original draft/current pointer/history unchanged before the approved real publication. No authentication policy was modified. Private helper execution remains denied to anon and authenticated roles.
- Hosted Stage Management: Stage 15 effective preview, future Stage 2 pool-softlock rejection without saving, economy stage selector, original spawn defaults, eight authored artwork images, no page errors and 390/1440 layouts pass. Missing CSRF is 403. Public catalog returns release 17 with optional V1 stage rules. Actual Dart parser/simulator accepts that live response.
- Isolated anonymous browser: homepage loads; protected catalog/release registry return 401; admin login shell protects the workspace; source/private/storage paths remain denied by the host. Public downloads list remains empty and private registry reports distribution disabled.

Evidence: `docs/qa/phase9/predeployment-backup.json`, `hosted-code-verification.json`, live stage/homepage/publication screenshots and functional verification record. Existing backups, authored artwork, immutable releases, accounts and player saves were preserved. No paid services or Phase 10 work.

## Phase 8.5 native synchronization gap completed

Android 16/API 36 emulator used the real production repository against live Supabase release 12. The former five-second deadline timed out twice after successful HTTP headers. A bounded 30-second per-request deadline now permits mobile artwork transfers; byte limits, abort/dispose, no redirects, digest/metadata validation and offline fallback are unchanged. The repeated check downloaded all eight cards/six packs and the authored 1,459,679-byte PNG (observed transfer 3.679 seconds), verified a disk-cache round trip and activated release 12 through the actual controller at an opening boundary. Activation used an in-memory clone of the existing save with no SaveRepository attached; its raw persisted save hash was unchanged. The diagnostic then started the normal application. No reset, uninstall, player reward grants or authentication changes.

Evidence: [native observation summary](qa/phase9/native-catalog-sync.json). This is emulator/live-service evidence, not a physical-device result. The disposable debug target under `.tmp/` and `app-debug.apk` are QA-only, excluded from the website package and not a release delivery. Existing Phase 8 private release APK and backups remain intact. Emulator was closed without saving task-specific runtime options. Catalog timeout/cancellation and stage automation/cap regressions pass; final analysis is clean.

## Private Phase 9 Android release and Git preparation

Fresh actual `lib/main.dart` release build: `build/app/outputs/flutter-apk/app-release.apk`, version **1.0.0+4**, **65,249,604 bytes**, SHA-256 `b61f3e3b1d304ff465cca4e9616a1c1245be815483e0348df2a9181ae58c7d70`. Stable private copy `.tmp/phase9-private-apk/rareroll-phase9-1.0.0+4.apk`. Package `com.example.rareroll`, API 24+, target 36, arm64-v8a/armeabi-v7a/x86_64, INTERNET and portrait entrypoint verified. APK v2 signature verifies against the existing Android Debug private test certificate (`a17fdf9438cd71ebb62641712d372bf8648a0501b84a61120ddd97736346c206`), allowing in-place updates of previous private builds. This is release mode with test signing, not production/store signing; no APK was uploaded or publicly distributed. Pubspec version is now 1.0.0+4.

The actual release APK updated the reused Android 16/API 36 emulator without uninstall/reset; original install time remained intact. It restored 30 coins, nine cards, existing preferences and the original Basic Pack at 0/18. Stage migration showed Stage 1/zero of five packs. Partial progress 3/18 survived a force-stop/cold restart. Completing exactly that pack granted two ordinary cards, advanced stage progress once to one of five, kept 30 coins and spawned a free Beginner Pack at 0/10. Settings confirmed **Published catalog / v17**. A subsequent cold restart preserved all those values without duplicate rewards. Normal animation preference was retained. System UI startup stalled under host load and recovered using Wait; this is functional emulator evidence, not hardware performance evidence. Emulator closed without reset.

Evidence: `docs/qa/phase9/private-release-apk.json` and `android-release-1.0.0+4.png`. Physical Android testing is ready for the owner; iOS was not exercised.

Review branch: `phase9-stage-progression`. Intended source, tests, generated deployment tree, reconciled migrations and final reports are committed and pushed through [GitHub PR #1](https://github.com/Jols-1/rareroll/pull/1), including already deployed Phase 8.5 source dependencies required by this checkout. The PR records final merge status. Private profiles, backups, session data, APKs, local skills/probes and the supplied landing ZIP are excluded. The preserved Phase 8.5 landing/source/report files have seven existing blank-at-EOF whitespace warnings; Phase 9 code checks are clean. Those deployed bytes were retained to preserve verified package hashes.

## GitHub pre-merge review

Staged changes reviewed against current `main`, with no functional findings requiring correction. Personal account email addresses/identifiers and machine-specific paths were removed from publishable documentation; original operational records remain privately preserved. Staged paths exclude credentials, private configuration, session data, APK/archive binaries, backups, tools and temporary artifacts. Test addresses/UUIDs are synthetic fixtures. Screenshots contain no account/login details or PNG metadata.

Gitleaks 8.30.1 scanned both the staged diff and complete changed-file blobs. Its only candidates were six SHA-256 package-manifest entries, each verified against its corresponding packaged file; narrowly scoped private fingerprint exclusions produced zero remaining findings. No scanner exclusions or downloaded scanner binaries are committed. Privacy pattern checks additionally cover personal email, account identifiers, local user paths, tokens, private keys and forbidden artifact paths.

Fresh review verification: **177 Flutter tests pass**, analysis clean; PHP **46 tests/132 assertions**, PHPStan clean; **8 JavaScript tests**, ESLint clean; SQL VM tests pass with and without platform helper; reproducible 50-file package check passes. Existing native/live deployment evidence remains valid because runtime source and deployed artifacts were unchanged during publication review. Phase 10 remains out of scope.
