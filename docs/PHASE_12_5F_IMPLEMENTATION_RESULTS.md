# Phase 12.5F — Final targeted QoL

Implemented 9 December 2026; owner-approved deployment verified 10 December 2026, following acceptance of the Phase 12.5E interface. Pre-edit checkpoint **`368a4d308b2a99baa34eb4795dd0e8493e341303`** preserves E and prior work. Ignored owner data and private configuration remain intact.

## Delivered

- **Spawn chances** replaces the default weight table with compact percentage inputs, enabled toggles, locks and 6px distribution bars. It reuses the rarity probability editor and deterministic six-decimal redistribution. Configured chances and effective stage/world chances are separately labelled; raw/effective weights and source columns are removed from the default interface.
- No-op saves preserve exact original weights and absent/default fields. Edits retain the original enabled base-weight total, preserve locked raw weights and all absolute stage/world overrides, and reject requests exceeding the existing scale's numeric capacity. Disabled pack weights are parked, with zero configured chance; re-enabling starts at zero when a distribution exists. An empty distribution can recover by enabling its first pack at 100%. The final enabled pack cannot be disabled. Lock/precision/capacity errors retain inputs safely.
- Existing **verified-unpublished** definitions can change type directly through their normal editor, including percentage units and Auto Tapper intervals. The existing server compatibility checks remain authoritative.
- **Delete upgrade** is visible in the dedicated editor. Confirmed deletion removes an unprotected definition and its shop reference; the dialog states its save-time impact and recalculated completion requirement. The remaining configuration, compatibility and completion budget are validated atomically. The last offer cannot be deleted from a shop. Saved unpublished records are supported, not only newly added rows.
- Published and historically unverified records show disabled type/deletion controls with distinct explanations. The manual additive successor shortcut is removed; no replacement leaves two active offers unintentionally. Accepted page styling and shared loading/retry/revision/unsaved-edit handling remain.

## Investigation and exact blockers

Read-only inspection of the configured backend saw **release 26 / draft 63**, **14 published definitions / 18 draft definitions**, and **15 history entries including two rollbacks**. No catalog writes or publication were performed. Detailed read evidence stays private.

**Published effect replacement and retirement cannot be implemented within the existing contract.** JavaScript `upgradeCompatibility`, PHP `UpgradeRules::compatibility` and SQL `rareroll_private.upgrade_compatibility` require each published ID/type and its original shop membership to remain. Shape validators require every definition to belong to exactly one nonempty shop; there is no inactive/historical-definition state. Removing a reference, moving the offer into an archive shop, or replacing its type violates these rules. Flutter `UpgradeProgress` freezes unlocked offers, types, levels and completion thresholds, and rejects moving owned identities between shops. Adding a new ID alone leaves both offers active for future unlocks.

Required solution, outside this phase: a versioned active-offer/retirement contract with historical definitions retained, replacement IDs for future unlocks, backward-client handling, and an explicit preservation policy for frozen offers, purchased levels and earned shop unlocks. PHP/SQL validators and Flutter parsing/save compatibility would need coordinated changes and migration tests. No validator was bypassed or loosened.

**The four draft-only IDs cannot currently be certified never-published after rollback.** They are absent from the active release, but `rr_admin_history` returns only version/revision/restore metadata, not historical definitions. The existing conservative saved-draft guard therefore remains, with an accurate explanation instead of calling these records definitively published. Required solution: a membership-protected, complete publication-provenance read API (or equivalent authoritative history evidence) and matching server/UI guards. Introducing that database API requires separately authorized SQL work. Fresh unsaved IDs and saved IDs with complete rollback-free provenance remain directly editable/deletable where shape validation permits.

## Verification and local package

[Targeted desktop results](qa/phase12-5f/summary.json): **46 checks passed, zero failures**, at **1600×1000 and 1280×900**, using intercepted fixtures and the reusable `admin/tests/studio-review.js`. Workflows: `spawn-chances-qol`, `spawn-chances-feedback-and-zero`, `upgrade-effects-qol`, `delete-upgrade-qol`, plus the shared rarity-editor/pack transaction regression. Checks include exact no-op preservation, locks/toggles/zero recovery, absolute overrides, current-value retry, stale revisions, direct saved-draft editing, deletion confirmation/cancellation/last-offer protection, reference cleanup and published/history protection.

**16 JavaScript tests**, **7 PHP tests / 14 assertions**, source ESLint, PHPStan level 9, changed-module syntax and Git whitespace checks pass. Actual desktop screenshots were inspected: [Spawn chances](qa/phase12-5f/spawn-chances-desktop.png), [protected upgrade](qa/phase12-5f/published-upgrade-desktop.png). No mobile review or full audit.

The existing packager regenerated and verified **74 files**, including the previously outdated E changes, with `--https-host rareroll.rf.gd`. Manifest SHA-256: `e8406c4b75f40b71d3fd0ae838c8632a1512c364aceaa7f12c631a3419ab0ae1`. Private runtime files are preserved/excluded. No generated file was independently edited.

Owner accepted Phase 12.5-F and authorized deployment. No catalog publication, database migration, Flutter change, APK build, dependency, unrelated redesign or Phase 13 work.

## Approved deployment ? 10 December 2026

The complete Phase 12.5-F **74-file package is deployed to InfinityFree**. [Live integrity evidence](qa/phase12-5f/deployment.json): all hosted hashes match; all protected runtime/configuration hashes match the fresh private backup. Before/after Supabase snapshots are identical: **draft 64 / release 26 / 15 immutable releases**, with all owner fields, artwork records/bindings, functions and migration history preserved. No migrations or catalog writes were needed.

Checksum-verified before/after hosting and database snapshots remain in ignored `.tmp/phase125-deployment/`. Hosting backup SHA-256 `0db71fd896f2f86888aa379bb66841d13e0aae3e648a1d532c522a34f57ae402`; unchanged catalog snapshot SHA-256 `ee2c563bf5bf709134ec025446a1dc8edb1133742a34c9ef6cef95f16c7513d1`. The pre-deployment host matched the trusted Phase 12 backup; its HTTPS rule explained the sole old Git-manifest difference.

Minimal authenticated desktop smoke passed 11 UI checks plus catalog/session reads and a published-artwork checksum; zero browser errors. A separate anonymous context confirmed protected APIs return 401, private configuration/storage/source redirect to the host denial page, and public APK releases remain empty. InfinityFree redirects require its normal browser-cookie challenge; cookie-omitting fetches were not treated as authorization evidence. Existing tests/static/desktop evidence was reused. No mobile review, new screenshots, publication, rollback, save test or redundant audit.

Bounded PR review found no material blocker. [PR #5](https://github.com/Jols-1/rareroll/pull/5) contains the complete delivery and restored operational handover/roadmap context. Published upgrade editing/retirement and complete historical provenance remain **deferred**, with the exact required contract/API work documented above.
