# Phase 6.5D implementation plan

**Authorized and implemented, 3 December 2026.** The user's final decision cancelled hosted legacy comparison, exports, custom-card merging and legacy artwork migration. The seven-card Flutter candidate was verified and published as Supabase development release 4 before implementation. The approval/prerequisite statements below describe the original planning state and are superseded by this authorization. See [implementation, tests and runtime results](PHASE_6_5D_IMPLEMENTATION_RESULTS.md). No player accounts, cloud saves, gameplay additions or paid services were introduced.

Prepared 3 December 2026 (Asia/Singapore). Plan only; Flutter implementation is not authorized. Prerequisite: [real-content comparison and delivery evidence](PHASE_6_5C_REAL_CONTENT_PARITY.md), hosted legacy comparison, an approved exact catalog candidate and verified real publication/artwork. Current gameplay and save data remain the baseline.

## Implementation order

1. Extend the existing catalog/save repositories and current controller flow. Reuse `http`; select the smallest native file/digest support only when implementation proves it necessary. No player Auth, Supabase SDK, cloud saves, analytics, new state architecture or UI redesign is required. Published V1 rules stay data; RNG, helpers, upgrade formulas, animation and foreground timing stay local.
2. Freeze compatibility fixtures for current saves and older supported save versions, remote-only IDs, paid FIFO packs with partial progress, inventory/discoveries, helpers, automation and preferences. Preserve `rareroll_save` and existing migration/error behavior. Unknown/newer or unreadable saves remain intact. Establish baseline assertions before modifying initialization.
3. Store validated catalog envelopes by **origin/project + release version**, plus a payload digest, original art identifiers and validated ID-to-object metadata. Same version/different bytes is an integrity failure. Legacy publication numbers, Supabase release versions, catalog schema and save schema are distinct. Keep an explicit legacy-version/digest map for recovery; never infer equivalence from a matching integer.
4. Resolve legacy uploaded-art IDs using existing `rr_asset_v1`; download hash-addressed Storage objects directly using anonymous publishable-key requests. Known SVGs stay bundled. Bound requests, lengths, timeouts and concurrency, verify MIME/dimensions/hash, reject path traversal and unapproved origins, and write to a temporary cache directory. No administrator tokens or arbitrary remote URL fetching.
5. Activate only after the complete candidate catalog and required artwork pass validation and save compatibility checks. Write a ready snapshot before atomically replacing the small active pointer. Keep a previous validated pointer and retained release files. A crash at any download/write/activation step must recover either the old complete release or the new complete release. Do not mutate the live model while staging. Apply compatible updates only at a safe boundary: initially next launch, with the existing pre-purchase reload restriction preserved.
6. Initialize from the local save and its matching validated cached catalog without waiting for network access. A genuinely fresh install plays immediately from bundled content offline. Fetch later with bounded work and no ticker, reveal or gesture contention. Preserve every release referenced by a save, active paid queue or recovery copy; do not garbage-collect those catalogs/assets. A paid queue must retain the rules under which it was purchased.
7. Recover legacy saves with no catalog reference by inspecting their IDs against retained snapshots and the verified legacy map. IDs being present is insufficient to prove historical prices/rules; ambiguous mappings require recovery rather than silently binding to the newest release. Preserve the original save bytes. If remote-only content cannot be recovered offline, show the existing safe unavailable-save behavior and retain the data; never seed over it, replay purchases or erase inventory. A bundled fallback is safe only for fresh or demonstrably compatible saves.

## Required acceptance checks

| Scenario | Required outcome |
| --- | --- |
| Fresh install, airplane mode | Bundled play immediately; original starting balance and parameters |
| Synced restart, airplane mode | Same catalog, artwork, inventory, progress and queued packs; no network prerequisite |
| Legacy/current supported saves | Existing migrations and all gameplay fields preserved; zero transaction replay |
| Remote-only IDs, no matching local release | Original bytes retained; recover when matching content becomes available |
| Partial download, timeout, invalid JSON/schema, missing art or bad digest | Candidate rejected; prior complete catalog remains active |
| Process termination before/after each activation write | One complete recoverable version; no mixed catalog/art state |
| Existing partial pack / FIFO queue during update | Same paid rules, progress, ordering and coins; install at safe boundary |
| Same release number with different content | Reject replacement and retain last known good snapshot |
| Compatible rollback | Newly numbered immutable release stages normally; referenced older versions remain available |
| Removed IDs or incompatible values for saved state | Reject activation; keep usable cached state and recovery copy |
| Cache corruption, full storage or write failure | Preserve save and previous pointer; no partial activation |
| Unpublished asset / wrong origin / HTML challenge / administrator-free HTTP | Private bytes denied; released assets verify; no browser dependency |

Use focused model/repository tests for interrupted writes and compatibility, widget tests for initialization/recovery, and Android portrait runtime checks for offline restart, process death, image decoding and paid queues. Measure background synchronization separately from idle/reveal frame timing and verify existing fixed pack anchors, motion preferences and bounded saves. Keep practical iOS file/rename/lifecycle behavior compatible. No web/desktop/landscape optimization is planned.

## Approval and delivery gates

- **Content:** hosted source verified; discrepancies resolved explicitly; approved payload and asset hashes recorded; first real release independently approved and compared after publication.
- **Implementation:** separate approval to change Flutter against this bounded plan. Do not implement new economy or progression systems under configuration synchronization.
- **Acceptance:** focused checks above pass, native Android evidence recorded, and previous save bytes can be recovered after failure. Do not label backend cURL evidence as completed Flutter integration.
- **Hosting:** native content uses direct Supabase HTTPS. Any PHP website deployment still requires separate approval and actual host checks; exposed MySQL credentials must be manually rotated before rollout. Retain Free-plan security/session controls and the private staging bucket.
