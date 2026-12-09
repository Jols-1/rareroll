# Phase 12.5: Studio UX and QoL

Local implementation on `phase12-5-studio`, based on main `a3190f1`, 9 December 2026. No live service changes/deployment, catalog publication, migration, APK build, Flutter change or public landing change. Live/unpublished owner content and private artifacts are untouched.

## Prioritized checklist

- **P0 completed — card/pack workflow:** paginated grid/table selection, visible/all-filtered counts, search, rarity/pack/status filters and sorting. Bulk assign/remove membership, enable/disable and sale-value edits use one existing revision-checked save. Pack creation/editing/duplication includes visual pool selection, copy-pool controls, rarity odds and reward review in one transaction. Card duplication requires a new stable ID.
- **P0 completed — preservation:** pack membership edits preserve other memberships, global enabled status and extension fields. Disabled cards remain disabled unless explicitly enabled. Existing pack IDs/hidden legacy prices and historical default spawn weights are retained. Conflicts keep unsaved inputs; no automatic overwrite/retry with a newer revision. Repeated submissions and navigation during saves are blocked.
- **P1 completed — workspace:** Overview, Content, Progression and Operations navigation, short page names, no planned modules in primary navigation. Compact shared controls, focus states, sticky save bars, mobile navigation/sign-out, global draft revision and Review & publish. Settings/transfer and catalog history each have one destination; publishing no longer repeats those editors.
- **P1 completed — progression/economy:** collapsible sections and stage/world/shop/rebirth summaries, timelines, bounded human-readable percentage inputs and correct fraction serialization. Existing formulas supply stage/world spawn probabilities, eligible rarity counts, empty-pool warnings and expected rewards. Visual upgrade-level scenario controls replace raw JSON. Estimates explicitly exclude unsupported timing/Helper effects and are distinguished from saved player results.
- **P1 completed — artwork/feedback:** referenced-artwork reuse and thumbnails in card/world editors, expandable card/world reference lists, concise review summaries, inline validation and revision-conflict recovery guidance. Invalid controls inside collapsed sections are revealed for correction.

## Verification

- **19 targeted JavaScript tests** pass, including five new content-transformation cases. **2 new PHP tests / 17 assertions** pass against the existing catalog validator. PHPStan level 9, changed PHP syntax and changed-module ESLint pass; no dependencies installed.
- Isolated mocked-browser workflow: 85-card bulk assignment; 84-card pack creation with exactly one save; copied pools; duplicate cards/packs; preserved unrelated fields/memberships/disabled state; stale revisions with retained inputs; repeated-submit rejection; unsaved-dialog protection; Rebirth 7.5% to `0.075` and upgrade 2.5% to `0.025` round-trips. Six deliberate saves, zero page errors.
- All 15 active routes exercised on desktop. Responsive navigation checked at 1440/1024/768/390px; final pack/editor and mobile card-library overflow checks pass. Combined pack dialog has labelled controls and no unnamed action buttons. A focused historical-catalog probe confirms an omitted Basic Pack weight still saves as its effective weight 25.
- Generated deployment copy is **63 files**, produced/verified only by `admin/bin/package.py`. No release ZIP or duplicate build generated. Existing server revision locking, validation, published-ID protection, permissions/MFA/CSRF, immutable artwork/history and frozen upgrade contracts are retained. Existing database migration/backup safeguards remain required for future authorized deployment.
- Two fixture-only images: [pack editor](qa/phase12-5/pack-editor-desktop.png), [mobile cards](qa/phase12-5/cards-mobile.png). Browser API conflicts were mocked; no new live authentication/publishing claim.

## Remaining optional work and limits

- Advanced stage overrides and milestone-card maps retain their existing JSON editors inside collapsible sections; a structured editor can replace them later.
- Legacy unused admin assets under `admin/public/assets/` remain packaged for compatibility; active Studio uses `/admin/assets/`. Removing those files needs a separate reference/compatibility review.
- Browser economy estimates retain existing rounding/assumptions; they do not replace the Flutter transaction simulator. This phase changes presentation, not economy rules.
- Native confirmation dialogs remain for destructive/discard/publish actions. No new dialog dependency was introduced.
- Local UI changes await owner review and separate live deployment approval. Phase 12 APK +7 physical-device acceptance is still pending; Phase 13 remains unstarted.
