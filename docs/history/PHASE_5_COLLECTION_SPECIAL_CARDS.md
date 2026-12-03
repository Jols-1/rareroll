# Phase 5 — Collection and Special Cards

Completed Phase 5 only. Collection is now an archive; the existing permanent helper inventory is presented as Special Cards in a protected vault. Phase 6 and Card Mastery are not implemented.

## Delivered presentation

- Original pixel binder shelves, catalog drawers and archive fittings frame a compact, lazy two-column album. Larger text uses one column. Regular artwork is unchanged.
- Found cards show rarity, quantity, actual sale value including existing bonuses, and pack count. Inspection shows larger artwork, description and named pack affiliations. A found card at zero ownership stays visible as **Filed · 0 owned**; an unfound card hides its identity behind a mystery face.
- The archive retains All, Owned and Discovered filters, completion progress, individual sales and Sell All. Existing dimensional controls and transaction feedback are reused.
- Special Cards use original metallic frames, ability sigils, protected display cases and a reinforced vault environment. Names, ownership, existing levels, passive descriptions, current/next bonuses, level cap and actual acquisition chances are visible. Unowned cards have mystery artwork. The old screen already disclosed their names and ability descriptions; that catalog information remains available.
- Navigation, reset copy, the existing bonus notification and relevant Shop/Upgrades descriptions now say Special Cards. Outside the two redesigned rooms, changes are limited to this wording and the Special Cards dock icon/label.

## Mechanics and save compatibility

There is one permanent inventory, not parallel Helper and Special Card systems. Internal `HelperDefinition`, `HelperInventory`, IDs such as `swift_hand`, and the saved `helpers` key are deliberately retained. The save version stays **3**; no new save field or migration is required. Existing version-two migration and version-three restoration are tested.

Special Cards remain separate from saleable regular inventory. The model explicitly rejects individual sale requests using Special Card identifiers; bulk sales and automatic sales operate only on regular cards. Tests exercise the model directly, including sales after reload. Hiding sale controls is not the protection mechanism.

Existing mechanics remain unchanged: extra bonus drops, the same per-pack probabilities, permanent effects, duplicates raising levels to five, and the same tap/automatic/sale/progress formulas. There was no coin-funded helper upgrade action. The vault therefore explains the existing find-another-copy upgrade path and shows its next benefit without fabricating a purchase, currency or cost. Actual drop-driven upgrades are verified with deterministic model tests; maximum and intermediate levels are also rendered in browser fixtures.

Effect previews share the same model calculation used by actual passive effects. No gameplay calculation is performed by animation or completion callbacks.

## Future direction, not implemented

Regular Card Mastery may later provide economic abilities, sale bonuses, currency generation, discounts, cashback and upgradeable effects. Special Cards are intended to remain permanent, non-sellable automation/passive collectibles. This phase adds no mastery fields, fabricated abilities, placeholder stats or economic effects. Golden Dealer's existing sale bonus is preserved; reassigning effects or changing duplicate mechanics belongs to a future gameplay/economy milestone.

## Visual evidence

Flutter Web **profile mode**, CanvasKit, headless Chromium on Windows, mobile/touch emulation, device pixel ratio 1. No emulator, desktop layout or landscape work. Matched populated fixtures contain 1,000 coins, two regular discoveries, four Pocket Sprouts, a paid Beginner Pack at 3/10 plus one queued pack, and Special Card levels Swift Hand 2, Clockwork Owl 1 and Golden Dealer 3. Fixtures were seeded only in isolated browser storage.

| Viewport | Collection | Special Cards |
| --- | --- | --- |
| 360 × 800 | [Before / after](../qa/phase5/comparison-collection-360.png) | [Before / after](../qa/phase5/comparison-special-360.png) |
| 390 × 844 | [Before / after](../qa/phase5/comparison-collection-390.png) | [Before / after](../qa/phase5/comparison-special-390.png) |
| 412 × 915 | [Before / after](../qa/phase5/comparison-collection-412.png) | [Before / after](../qa/phase5/comparison-special-412.png) |

Additional captures: [empty archive](../qa/phase5/after-empty-collection-360.png), [empty vault](../qa/phase5/after-empty-special-360.png), [inspection](../qa/phase5/after-inspection-390.png), [zero-owned inspection](../qa/phase5/after-zero-inspection-390.png), [after Sell All](../qa/phase5/after-sold-all-390.png), [empty Owned filter](../qa/phase5/after-empty-owned-390.png), [permanent cards after sales](../qa/phase5/after-permanent-after-sales-390.png), [maximum levels](../qa/phase5/after-maxed-special-412.png), [mystery cards and actual chances](../qa/phase5/after-chances-360.png).

The first render was reviewed and refined: the artwork area now flexes for longer card entries instead of overflowing; card names and ownership information sit together; unowned Special Card instructions were shortened. Accepted captures come from the rebuilt final implementation.

## Executed verification

- `flutter analyze`: **no issues**.
- `flutter test --reporter compact`: **147 passed**. Six new regressions cover authoritative sale protection, legacy saves, actual bonus-drop upgrades and auto-selling, stable unrelated artwork, visibility-aware selected updates, and vault benefit/cap/mystery states. Existing enlarged-text, collection inspection, stack, economy, automation and save checks remain passing. The initial long-entry overflow was fixed and its failing regression rerun successfully before the final full suite.
- `flutter build web --profile --no-web-resources-cdn --no-wasm-dry-run --output=build/phase5-after`: passed.
- Browser individual sale: four Pocket Sprouts became three; 1,000 coins became 1,015 using Golden Dealer level three. Sell All credited the remaining 45, reaching **1,060**. Discovery count stayed two and all Special Card levels survived. The zero-owned inspection disabled selling. Owned/Discovered filters, navigation, scrolling and reload were exercised. Paid pack progress stayed 3/10. No JavaScript page exceptions occurred in this flow.
- Browser empty and capped fixtures were captured. A live automatic-opening fixture completed exactly one already-paid Beginner Pack, auto-sold its regular reward, reached 1,012 coins and retained Clockwork Owl level one.
- Matched 390 × 844 Packs and Shop images were pixel-identical above the dock. Upgrades differed only in the permitted Special Card bonus wording. The dock changed its last icon and label; no central pack, effects, reveal or stack implementation was edited, except the requested bonus-notification terminology.
- A fresh Flutter web-server hot restart recompiled successfully. No debug client was connected; accepted interaction evidence comes from the built profile preview.
- [Machine-readable verification and samples](../qa/phase5/verification.json).

## Performance and limits

The album retains lazy rendering. Optional immutable selectors were added to the existing `VisibleGameBuilder`; its default behavior is unchanged for other screens. Regular slot quantity/value changes update that slot and the summary; filtered membership changes rebuild the grid when needed. Stable artwork children avoid reconstructing unrelated art. Vault updates select each card's level. Hidden screens retain Phase 3.5 visibility suppression and catch up on return. No dependency, unbounded cache, continuous decoration or animation controller type was added; level flashes reuse the existing finite effect.

Three independent contexts per build measured a 412 × 915 workload: three cycles of archive scrolling down/up and switching to the vault and back. Both builds used the same populated fixture, touch input, no throttling, and garbage collection before sampling/afterward. An initial run overlapped a Flutter compile and was discarded; accepted runs had no Flutter compiler/test workload running.

| Browser metric, median of three runs | Before | After |
| --- | ---: | ---: |
| Main-thread task time | 2,288 ms | 2,279 ms |
| Script time | 2,088 ms | 2,069 ms |
| Retained JS heap after collection | 26.69 MB | 27.24 MB |
| Animation-frame interval, median | 16.7 ms | 16.8 ms |
| Animation-frame interval, p95 | 99.9 ms | 99.9 ms |

These noisy browser measurements establish no speed improvement. The richer presentation retained about 0.55 MB more JS heap in this workload. Both builds showed occasional long frame intervals during scrolling/navigation; the browser result is not a native frame-budget guarantee. [Raw samples](../qa/phase5/profile-samples.json) are retained.

Native Android/iOS GPU cost, memory and frame timing remain unverified. No emulator was launched. No unresolved Phase 5 functional failure was found in the executed checks; native performance review and the separately scheduled later phases remain outstanding.
