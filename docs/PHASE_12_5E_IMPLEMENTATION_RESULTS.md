# Phase 12.5E — Categorization and interface simplification

9 December 2026. Local work on `phase12-5-studio`. Recoverable pre-edit checkpoint: `2988599bab3c4360ba577249c307d63eab1e5025` includes all prior non-ignored work. Ignored owner data, private configuration, earlier phases and history are preserved.

## Changes

- Upgrades separates the inline global unlock percentage, clickable shop records and inline cost/effect preview. Shop/upgrade editors retain their existing state, published-type protections and successor workflow.
- Stages has separate range, milestone, pack requirement and advanced exception sections. Ranges/milestones use dedicated editors; pack requirements are compact visible rows. Stage exceptions retains the stored `overrides` contract and structured controls. Stage analysis now lives in Economy.
- Rebirth shows all six settings directly, grouped into requirements and permanent bonuses, with compact stage/percentage/percentage-point fields.
- Economy replaces the default scenario form with baseline metrics, accessible pack comparison meters, an exact comparison table and one stage selector. Incomplete pools remain explicitly invalid. Calculation modules and the Dart simulator are unchanged; no economy rules changed.
- Pack rarity bars are 6px with no internal text. Exact probabilities remain in editor fields and named/focusable tooltips. Overview More menus are removed; duplication is inside the editor with an unsaved-edit guard. Spawn Controller, automatic rarity balancing, bulk card assignment and existing artwork remain.
- Existing revision checks, shared loading/error/retry feedback and unsaved-change handling remain. Page save bars no longer cover categorized sections.

Project-local design-taste and web interface guidance informed hierarchy, compact fields, semantics and focus; the Awesome Design MD Airtable reference was consulted selectively for restrained workflow hierarchy. Existing Studio styling remains authoritative.

## Verification

[Recorded results](qa/phase12-5e/summary.json): desktop-only fixture regression round **78 passed / 0 failed**, followed by focused category/inline-safety verification **70 passed / 0 failed** at **1600×1000 and 1280×900**. These rounds share checks; counts are not unique totals. All API writes were intercepted.

Verified combined inline/record saves, no-op stage/rebirth serialization, structural editor retention, milestone rewards and exceptions, invalid percentages, unsaved navigation, failed-save retention/current-value retry, stale revisions, published/unpublished upgrade guards, focus/selection/scroll, duplicate confirmation, probability balancing, batch spawn preservation and 85-card assignment. Economy output matches the existing stage calculation module, including invalid pools.

Rendered screenshots of all five affected pages were inspected. Retained evidence: [Stages](qa/phase12-5e/stages-desktop.png), [Economy](qa/phase12-5e/economy-desktop.png). No mobile review or full audit. Seventeen targeted JavaScript tests pass; all eight changed JavaScript modules pass syntax checks, PHP entrypoint lint and Git whitespace checks pass. No backend logic changed; previous backend/security evidence was reused.

## Review and limits

Manual Studio is running and opened at http://127.0.0.1:8090/admin/. The separate fixture server uses port 8295. New reusable checks in `admin/tests/studio-review.js`: `categorization-and-inline-settings`, `inline-settings-safety`, `economy-and-pack-simplification`; use `{desktopOnly:true,interactions:true,only:[...]}` for targeted runs.

Owner acceptance and separate deployment approval remain pending. The generated deployment tree is still the Phase 12.5D checkpoint; regenerate through the existing packager before any separately authorized delivery. No deployment, publication, database change, Flutter change, APK build, new dependency, new artwork or Phase 13 work.
