# Phase 12.5B: Studio refinement and automated review

9 December 2026. Continues the uncommitted Phase 12.5 work on `phase12-5-studio`; the earlier implementation and tests remain intact. Local-only delivery: no live deployment/publication, database changes, Flutter changes, dependencies or APK build.

## Findings and refinements

- **Navigation:** replaced flat groups and duplicated navigation definitions with three collapsible groups, a pinned Overview, consistent icons, active states and contextual breadcrumbs. Desktop/mobile share the same 15 destinations. Review & publish remains globally accessible.
- **Relationships:** packs link to their card pools, stage eligibility and eligible worlds; card pools filter directly from record links. Cards link back to their packs, rarities to their cards, and worlds/overrides to stage and pack records. Card links select an exact stable ID rather than substring matches. Existing route guards protect unsaved edits.
- **Hierarchy/density:** removed the redundant workspace panel and duplicate Overview heading, reduced nested progression containers and repeated numeric-table labels, compacted override rows, and made mobile filters collapsible with active-filter counts. Desktop filters remain available inline. Two representative rendered screenshots were inspected and refined, not merely checked for overflow.
- **Structured stages:** replaced the remaining override and milestone-card JSON textareas with bounded numeric fields, explicit inheritance/override switches, pack selection/weights and card/quantity rows. Existing validation remains authoritative. Zero weights, optional fields, original pool order and absent card maps are preserved. A browser-discovered no-op change that added implicit unlock entries for new packs was corrected; no-op stage saves now retain exact serialization.

## Reusable review and results

[studio-review.js](../admin/tests/studio-review.js) uses existing Playwright tooling with isolated 85-card fixtures. It blocks external origins and mocks API/release requests; only revision-checked fixture saves are permitted. Publish/import/account actions are denied by the harness.

- **241 checks passed, 0 failed** across **45 route/layout combinations**: all 15 active routes at 1440, 820 and 390px. Checks cover overflow, clipped text, broken images, accessible names, navigation, unexpected console/page errors and interactive workflows.
- Bulk visible/filtered selection, 85-card assignment, single-save 84-card pack creation, disabled/unrelated data retention, saving state, unsaved discard protection, stale revisions, repeated submission, exact stage round-trip, structured override/reward changes, and loading/empty/error/success states passed. Four deliberate fixture saves; no real catalog writes.
- **3 focused unit tests** pass for structured serialization, quantity limits and contextual routes/exact IDs. Changed-module ESLint and changed PHP entrypoint syntax pass. Earlier Phase 12.5 suites were reused rather than rerun.
- Final navigation-source smoke check confirms 3 collapsible groups and 15 matching desktop/mobile destinations. Generated deployment copy: **65 files**, produced/verified only through `admin/bin/package.py`. Security headers, catalog validators, published IDs, revision/CSRF/MFA controls and immutable artwork/history remain unchanged.

[Machine-readable review](qa/phase12-5b/review.json), [desktop stages](qa/phase12-5b/stages-desktop.png), [mobile cards](qa/phase12-5b/cards-mobile.png). The reusable script overwrites its compact summary and two representative images under ignored `.tmp/studio-review/`; it captures at most two failure images per run.

Run a loopback PHP server on port 8295 with `admin/public` as its document root, then:

```powershell
playwright-cli -s=studio-review open about:blank
playwright-cli -s=studio-review run-code --filename=admin/tests/studio-review.js
```

## Remaining limits

- Automated accessibility/name and geometric checks are smoke checks, not a complete assistive-technology certification. Hidden advanced controls are exercised through the relevant workflows; not every possible catalog combination is covered.
- Auth/MFA, uploads, publishing and rollback retain earlier verified server implementations. This fixture review does not claim new live-service verification. Owner review and separate deployment approval remain required.
- Legacy unused admin assets remain packaged pending the previously noted compatibility review. Economy estimates retain their existing assumptions. No Phase 13 work started.
