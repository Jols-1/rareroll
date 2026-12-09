# Phase 12.5D — Studio interaction refinement

9 December 2026. Local work on `phase12-5-studio`; earlier 12.5/B/C changes are preserved. No deployment, publication, migration, Flutter change, APK build or Phase 13 work.

## Completed

- Replaced progression record accordions with compact overviews and one focused dialog. Shops drill into upgrades with back navigation. World, range, milestone, override, unlock and rebirth editors retain unsaved values; structural actions preserve record context, open details, focus/selection and scroll. Back/close retains local edits; Discard changes reloads explicitly.
- Added shared loading/spinners, duplicate protection, server-confirmed success, retained failure inputs and explicit retry to saves/bulk edits, uploads, imports and publishing. Revision conflicts retain inputs and require reload/reapplication. Removed duplicate save notifications.
- Fixed effect-type restrictions: UI and PHP compare against published upgrades rather than the working draft. Unpublished types remain editable after saving. Published offers stay fixed; Create successor appends a new stable ID while retaining the original and frozen player contracts. A bounded release-metadata check retains the previous saved-draft guard when rollback/truncated history makes provenance uncertain. Existing publication guards remain authoritative.
- Added reusable rarity sliders/numeric inputs, locks, manual mode, pool warnings and default Common=100%. Explicit auto edits use deterministic integer apportionment at six decimal places in percent units. Existing odds remain untouched until edited; unsupported locked precision/capacity is rejected safely.
- Added one revision-checked Spawn Controller save for all base weights/enabled flags, with stage/world percentages, override sources and exclusion reasons. Pack editors preserve these settings. Compact pack bars share one rarity legend and secondary action menus; temporary previews remain admin-only.

## Verification

[Compact results](qa/phase12-5d/summary.json): targeted desktop workflows pass at 1600×1000 and 1280×900, including context/close/reopen, focus/selection/scroll, delayed/failed saves and current-input retry, stale revisions, unpublished/published types, probability edge cases, spawn overrides, uploads/imports, structured progression round trips and the 85-card single-transaction workflow. All writes used intercepted fixtures; rendered screenshots were inspected and refined. No mobile review.

JavaScript: 9 targeted tests pass. PHP: 9 tests / 42 assertions pass. ESLint, PHPStan level 9 and the generated 74-file package integrity check pass. Private exclusions, source scope and documentation links checked.

## Remaining limits

Owner acceptance and separate live approval remain pending. Rollback history or 50+ release records conservatively locks saved draft types; precise historical provenance would need separate backend support. A successor adds an offer for future unlocks; retiring/retyping a published offer needs a separate gameplay/contract migration. Proper shared pack artwork remains deferred to Phase 13. No live security, publication or database audit was repeated. Manual Studio: http://127.0.0.1:8090/admin/.
