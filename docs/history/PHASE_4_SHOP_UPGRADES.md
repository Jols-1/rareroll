# Phase 4 — Shop and Upgrades

Completed Phase 4 only. Existing game rules, prices, probabilities, save format, card artwork, navigation and Packs interactions are preserved. No dependencies were added.

## Presentation and implementation

The Shop now uses compact wooden merchandise bays, larger existing pack illustrations, an original pixel cash register, stock boxes and a timber interior. Each bay shows price, cards per pack, opening requirements, owned quantity and availability. The existing odds dialog retains the pack description. More merchandise is visible without scrolling.

Upgrades now uses a pegboard workshop, original tool/blueprint illustrations and equipment trays. Tap Strength and Auto-Tapper show current → exact next benefit, existing level caps, cost and affordability. Level segments visualize the existing ten levels; they add no milestones. Helper bonuses and flooring come from the model, including fractional automatic rates such as 0.625 and 1.125 progress/sec.

Both rooms reuse established typography, tokens, coin artwork, dimensional buttons, HUD, navigation, finite purchase feedback and level/stock flashes. Exact prices, reserved hint areas and fixed purchase footprints prevent repeated purchases from moving rows. Larger text uses additional vertical space. Auto-Sell and Auto-Buy retain their separate unlock, OFF/ON and tier-selection behavior.

- `StoreFixture`, `StoreRoomHeading` and `UpgradeMark` share original static pixel painting using established materials.
- `GamePurchaseButton` composes the existing button and coin without changing existing button behavior.
- Shop uses a lazy sliver list; Upgrades retains its small scroll view. Stable keys and `VisibleGameBuilder` preserve scroll position and Phase 3.5 visibility filtering.
- Model preview getters share the existing benefit calculations. The controller exposes them; widgets do not calculate gameplay rewards.
- Environment changes are restricted to Shop and Workshop. Collection, Helpers and the table painting retain their previous rendering.
- No new animation controller, repeating decoration, cache, save field or gameplay system was introduced. Existing finite effects retain their lifecycle and reduced-motion behavior.

## Matched screenshots

Flutter Web **profile mode**, CanvasKit, headless Chromium on Windows, mobile/touch emulation, device pixel ratio 1. These are Android-sized portrait previews, without an emulator or desktop layout. Before captures use the frozen Phase 3.5 build. Both restore 1,000 coins, a paid Beginner Pack at 3/10, one queued Beginner Pack and four discovered Pocket Sprouts. Fixtures exist only in browser test contexts.

| Viewport | Shop | Upgrades |
| --- | --- | --- |
| 360 × 800 | [Before / after](../qa/phase4/comparison-shop-360.png) | [Before / after](../qa/phase4/comparison-upgrades-360.png) |
| 390 × 844 | [Before / after](../qa/phase4/comparison-shop-390.png) | [Before / after](../qa/phase4/comparison-upgrades-390.png) |
| 412 × 915 | [Before / after](../qa/phase4/comparison-shop-412.png) | [Before / after](../qa/phase4/comparison-upgrades-412.png) |

Individual originals are retained beside the comparisons. Additional states: [affordable/unaffordable](../qa/phase4/after-affordable-360.png), [zero coins](../qa/phase4/after-spent-360.png), [purchased upgrades with helpers](../qa/phase4/after-purchased-390.png), [maximum levels](../qa/phase4/after-maxed-360.png), [unlocked modules](../qa/phase4/after-automation-390.png), [enabled automation](../qa/phase4/after-automation-on-412.png).

## Executed verification

- `flutter analyze`: no issues.
- `flutter test --reporter compact`: **141 tests passed**. Eight new tests verify exact next benefits against actual transactions across all helper levels and both caps, fractional formatting, repeated purchase geometry at all three portrait sizes, scroll retention and unavailable merchandise. Existing coverage includes saves, economy, reveal/stack behavior, automation, small screens, enlarged text and reduced motion.
- `flutter build web --profile --no-web-resources-cdn --no-wasm-dry-run --output=build/phase4-preview`: passed.
- Playwright physically tapped three Beginner purchases from 30 coins: zero balance, active + two queued packs restored after reload, further purchase disabled. Basic Pack was unaffordable at 30 coins.
- A separate 10,000-coin browser fixture bought three Beginner Packs, Tap Strength levels 1–3, Auto-Tapper levels 1–2 and both automation unlocks. Final balance was exactly **7,660**, with both unlocks initially OFF. Tap purchase button stayed at **y=289** through costs 30, 60, 120 and 240. Levels and unlocks survived navigation and reload. No JavaScript page exceptions occurred in that flow.
- A 5,000-coin fixture enabled Auto-Sell and Auto-Buy and selected Basic Pack. Reload retained both switches, selected tier, balance and existing paid pack at 3/10. Enabling did not charge for another pack while the paid pack remained.
- Maximum-level browser fixture showed two disabled Maximum level buttons. Normal compositions at all three sizes and additional purchase states were captured; Shop and Workshop comparisons were visually inspected.
- Shop scroll returned to its previous position after switching rooms. Screenshot differences were confined to the transient right-edge scrollbar.
- Matched 390 × 844 Packs captures were **pixel-identical**. Packs artwork, anchor, feedback and card stack files were not changed for this phase.
- A fresh Flutter web-server hot restart recompiled successfully with no debug client connected. Restarting the older debug session failed with a JSON parsing error. Accepted rendering and interaction evidence comes from the successful profile build, not that session.

## Limits and remaining work

The current game has no level-based pack locks. Available tiers retain existing affordability rules. Unavailable merchandise was verified using a valid catalog widget fixture, not a live progression lock. No unlocking mechanic or hidden-content reveal was introduced.

Native Android/iOS frame timing, GPU cost and memory profiling were not measured. Static painting and reused finite effects keep the new work limited, but browser checks do not establish native performance. No emulator was launched. Phases 5–7 remain unimplemented. No unresolved Phase 4 functional failure was found in the executed checks.
