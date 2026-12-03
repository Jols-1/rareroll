# Earth-inspired presentation — Phases 1 and 2

The December 2, 2026 brief is the current visual authority. Its phase boundaries supersede older UI roadmaps. Game rules still come from the game specification and existing model/controller implementation.

## Audit and scope

- The current Packs scene already uses fixed screen coordinates, a direct pack hit target, paid FIFO opening, interruptible reveals and a tappable card pile. Preserve these; the redundant finds buttons are already absent.
- Existing `GameTokens`, `RareRollTheme`, `GameMotion`, `GamePanel`, `GamePress`, `PackButton`, `ProgressMeter`, `GameScene` and `GameDesk` are the extension points. No parallel theme or architecture is needed.
- Seven original SVG card illustrations, the existing card frames, code-painted tier wrappers, coin and room icons are suitable for reuse. Rarity colors remain catalog-owned. No reference-game assets are imported.
- Gaps: platform-dependent monospace headings, flat oversized mint Tap Bar, stock progress track, weak table perspective, and insufficient distinction between the opening plane and controls.
- The scene already has plank seams, grain, props, a near edge and a leg. Strengthen these rather than replacing the environment.
- There is no bundled audio. Audio and haptics remain outside these phases. No asset, save, economy, progression or controller migration is required.

## Direction

A collector's wooden opening bench: quiet warm timber, a recessed blue-green opening mat, cream chunky lettering, dark cut edges, hard upper highlights and lower shadows. Gold identifies resources; green identifies beneficial purchases. The pack remains the brightest, largest interactive object. Supporting descriptions retain the readable system body font.

Reference study: [Earth Inc. official listing](https://play.google.com/store/apps/details?id=com.TreetopCrew.EarthInc), [gameplay and upgrade screenshots](https://jakelee.co.uk/android-games-august-2024/). Transfer compact dark counters, illustrated controls, chunky typography and directional bevels. Preserve RareRoll artwork, composition and mechanics.

Core Flutter painting remains the smallest suitable renderer: extend the existing static `GameScene` painter and isolate repaint work. No blur, shader, engine or graphics dependency is needed. Decorative layers ignore input and semantics. Lilita One is bundled with its SIL Open Font License; no runtime font request is needed.

## Delivered

- Extended `GameTokens` with semantic control colors, outline/bevel/depth geometry, a bundled chunky display face, counter/action styles and a shared compact-number formatter. Exact balances remain in accessibility semantics; purchase prices retain exact numbers. [Font source and license](https://github.com/google/fonts/tree/main/ofl/lilitaone).
- Extended `game_panel.dart` with `GameButton`: cut corners, outlined face, hard highlights, lower depth and interruptible press travel inside a fixed layout footprint. It retains Flutter button semantics, focus, disabled behavior and callbacks. Packs purchase and optional tap actions use this component. Other controls adopt it in their respective later phases; no redundant replacement component library was created.
- Extended `game_surface.dart` with a static recessed opening mat: stitched corners, a controlled woven pixel texture, a raised rim and contact shadow. It replaces the circular halo, frames the unchanged pack and progress anchors, and ignores input.
- Improved the existing table painter's perspective, near-edge thickness, exposed floor and bottom-right leg. Narrowed the optional ivory Tap Bar so the leg remains visible and the pack remains dominant.
- Added a recessed coin counter backing, chunky counter typography, a bordered gold progress track, and compact, accurately labeled manual/automatic progress instruments. Stat labels scale together to stay visible at large text sizes.
- Preserved existing direct pack tapping, queue-dependent pack layers, reveal/stack choreography, card artwork, inventory access, five-section navigation and portrait locks. No model, controller, save schema, reward, price or gameplay calculation was changed by this pass.

## Render review and evidence

The baseline has an exposed pack over timber, a circular halo, a thin stock progress indicator and a large mint action. The accepted render establishes a physical opening plane, a clearly recessed wallet, stronger type hierarchy, a bordered progress instrument, and a smaller secondary tap action. The second render pass corrected synthetic heading weight, exposed the table leg beside the action, and retained full stat captions during text scaling.

Matched active fixtures contain two paid Beginner Packs, zero opening progress and 10 coins. Browser contexts used mobile emulation, touch input, device pixel ratio 1 and portrait constraints. No decorative phone frame was added.

| Fixture | Before | After |
| --- | --- | --- |
| 360 × 800 active pack | [Before](../qa/earth-phases-1-2/before-active-360.png) | [After](../qa/earth-phases-1-2/after-active-360.png) |
| 390 × 844 active pack | [Before](../qa/earth-phases-1-2/before-active-390.png) | [After](../qa/earth-phases-1-2/after-active-390.png) |
| 412 × 915 active pack | [Before](../qa/earth-phases-1-2/before-active-412.png) | [After](../qa/earth-phases-1-2/after-active-412.png) |
| Fresh save, empty pack inventory | [Before](../qa/earth-phases-1-2/before-empty-390.png) | [After](../qa/earth-phases-1-2/after-empty-390.png) |

Additional captures: [3/10 progress](../qa/earth-phases-1-2/after-partial-390.png), [completed opening and direct card pile](../qa/earth-phases-1-2/after-completed-390.png), [finds drawer](../qa/earth-phases-1-2/after-finds-390.png), [existing affordable purchase](../qa/earth-phases-1-2/after-affordable-390.png), [automatic progress](../qa/earth-phases-1-2/after-automation-390.png).

## Executed verification

- `flutter analyze`: no issues.
- `flutter test --reporter compact`: **110 tests passed**. Added direct hit-coordinate rapid-tap regressions at 360 × 800, 390 × 844 and 412 × 915: 30 taps consume exactly three paid packs, preserve the fixed anchor, and retain actual rewards. Updated the existing counter test to expect `1K coins` visually and `1000 coins` in semantics. Existing coverage includes saving/migration, automation, reveals, navigation, 320 × 568 layouts, 200% text and reduced motion.
- `flutter build web --no-web-resources-cdn --no-wasm-dry-run`: passed. Served the accepted build locally at `http://127.0.0.1:8191` for Playwright review.
- Actual browser touches: opened the two paid packs with 20 direct taps, checked partial restoration at 3/10 without an extra charge, opened the finds drawer from its card artwork, bought another pack for exactly 10 coins, and verified the resulting unaffordable state. The 390-wide pack target remained at x=91.15, y=212.535, width=207.6875, height=275.5469 across restoration and repurchase after rewards.
- Automation fixture: used an isolated preview save with an existing level-two Auto-Tapper and a paid pack at 8/10. The HUD displayed 1.0 automatic progress/sec; automation finished exactly one pack, kept the 10-coin balance, and persisted completion. No fixture was added to production startup or game data.
- Inspected the actual active, empty and completed renders at the requested portrait sizes. The retained release-preview pages reported no JavaScript page errors or error-level console messages.
- Flutter web-server hot restart recompiled the final Dart changes successfully. Its debug client stayed blank during initial preview setup, so accepted screenshots and interaction evidence come from the built web preview; no successful live-client reload is claimed.

## Limits

Native Android/iOS runtime, TalkBack, physical-device frame timing, GPU/memory profiling and audio/haptics were not verified. No emulator was launched. This is phone-sized browser evidence, not a native performance claim. The current reveal/stack and later-room designs remain existing implementations pending their assigned phases. New art in these phases is original code-painted geometry; no new professional sprite or audio set is claimed.

## Remaining checklist

- [x] Phase 3: opening, impact and reward feedback; see [implementation and verification](PHASE_3_GAME_FEEL.md).
- [x] Phase 3.5: optimization and approved tap/rarity exceptions; see [measurements and verification](PHASE_3_5_OPTIMIZATION.md).
- [x] Phase 4: Shop and Upgrades presentation; see [implementation and phone-preview verification](PHASE_4_SHOP_UPGRADES.md).
- [x] Phase 5: Collection and Special Cards; see [implementation, compatibility and visual verification](PHASE_5_COLLECTION_SPECIAL_CARDS.md).
- [x] Phase 6: title/loading, dialogs, navigation and settings; see [verification and permitted missing-audio asset gap](PHASE_6_PRESENTATION.md).
- [ ] Phase 7: comprehensive end-to-end regression and native performance review.

The focused checks for Phases 1–2 do not represent completion of Phase 7 or native Android performance validation.
