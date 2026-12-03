# Game UI & Visual Polish

## Inspection and direction

The current 390 × 844 gameplay render has an oversized rounded onboarding panel, a small pack, repeated empty-state copy, a detached disabled action, and stock navigation indicators. A populated screen uses the same flat panel weight for wallet, pack and sales; opening and earning have little visual follow-through. Existing card frames and illustrations are approved and remain unchanged.

Reference study: [Scritchy Scratchy's official screenshots](https://store.steampowered.com/app/3948120/Scritchy_Scratchy/) place the interactable on a textured work surface with compact peripheral controls; [Earth Inc.'s official screenshots](https://play.google.com/store/apps/details?id=com.TreetopCrew.EarthInc) integrate a persistent wallet into a dense pixel world. These are visual observations, not a proposal to copy their interfaces, artwork, economy or mechanics.

RareRoll's signature: an original midnight collector's table, pixel-cut brass corners, restrained mint progress, a prominent paid pack, a compact coin instrument and tactile flat controls. Saturation and short bursts identify meaningful changes. Cards retain their current appearance. Use existing fonts and icons; no dependency is needed.

## Manageable phases

1. **Shared foundation and gameplay — implement now.** Centralize shape, spacing, typography and motion roles. Replace the gameplay panel stack with a play surface, compact wallet, queue strip and reachable Tap Bar. Add interruptible counter/press/opening feedback, short rarity-derived reward bursts, and preserve every purchase and navigation behavior. Establish a real initialization loading view as a foundation for the menu.
2. **Main menu and startup presentation.** Apply the accepted gameplay signature to the existing menu. Expand the branded startup treatment only around actual catalog/save work; no minimum timer, fictional percentages or forced replay. Review new, restored and unreadable-save states.
3. **Secondary screens and popups.** Apply the shared components to existing shop, upgrades, collection chrome, navigation and dialogs. Keep the approved card frames and art. Preserve odds, quantities, affordability, automation opt-ins and reset confirmation.
4. **Effects finish and device QA.** Refine reveal choreography and screen transitions using real opening cadence. Check rapid interruptions, reduced motion, screen-reader announcements and available device profiling before making mobile performance claims.

## Architecture and effect decisions

Keep the existing model/view/controller responsibilities and file structure. `PackViewModel` is the existing controller-facing observable API; do not introduce a second state system or rename it during a visual milestone. Game rules, progression, balance, rewards, catalog, saved fields and save writes remain owned by the existing implementation.

Motion and effects live in reusable presentation widgets. Animation completion never buys, sells, opens, grants or saves anything. Particle counts and lifetimes are bounded, each new event replaces the previous burst, and no history of visual events accumulates. Integer animation retargets from its current displayed value; accessibility exposes the actual balance. Hidden tabs stop decorative tickers.

The existing project uses core painters, animation controllers and `flutter_svg`, with no Rive/Lottie/effect package or supplied motion asset. Core `CustomPainter` is sufficient for a static play surface and a small finite particle burst. No blur, shader or backdrop sampling is needed; every supported renderer gets the same inexpensive geometry. Reconsider only if profiling or a supplied animation asset demonstrates a concrete need. Decorative layers ignore pointers and semantics.

## First-phase acceptance matrix

- Actual empty, purchased/partly opened, queued, revealed, sold, automation-active and unavailable-save states; long labels in widget fixtures.
- Dark game theme at 320 × 568, 390 × 844, 768 × 1024, 844 × 390 and 1440 × 900; normal and 200% text. Light mode is not offered by RareRoll and is not being added in this phase.
- Keyboard activation, visible focus, actual semantic coin value, device/in-game reduced motion, interruption and disposed-ticker cases.
- Real initialization completes the loading view immediately when ready; stalled test repositories keep it visible. No gameplay action is available before initialization finishes.
- Analyze, regression/widget tests, a release build and actual browser screenshots, followed by a second visual pass. Verify protected card/model/controller/save files by hash.
- Measure only the available renderer/hardware. Browser smoke timing and bounded particle design do not establish native mobile frame performance; physical-device profile work remains in phase 4.

## Implemented first slice

The main desk now uses the pixel-cut play surface, a native-painted coin mark and an animated wallet. Phone rewards appear on the table at the next opening, with the next paid pack shown as a smaller ready state. Desktop retains separate pack and result areas. Existing navigation retains its state with a short fade, and hidden gameplay decoration is muted with `TickerMode`. Repeated input replaces rather than queues visual bursts. Card frames, illustrations and all model/controller/save files remain unchanged.

The branded loading view is driven by the real initialization future. A controlled browser catalog response kept it visible during an actual pending request; once the request completed and the save loaded, it immediately showed the existing menu. The product contains no delay timer, fake percentage or minimum loading duration.

Rendered review: the first pass still put phone results below the fold. The second pass moved the existing card reveal into the opening table and kept the priced repeat purchase beneath it. The rare-card fixture observed in live play retained its original blue frame and illustration. Main menu composition and broader secondary-screen/popup work remain phases 2–3; shared foundation styles already apply to their existing controls.

Measured contrast ratios: muted text/playmat 6.33:1; cream/playmat 10.03:1; gold/ink 11.22:1; ink/mint action 11.35:1. Decorations do not convey essential information by color alone.

Only web rendering and widget fixtures are available here; separate iOS Reduce Motion signaling and native device frame profiling have not been verified. The supported in-game preference and engine `disableAnimations` signal are covered by tests.

## First-phase verification

- `flutter analyze`: no issues. `flutter test --reporter expanded`: all 104 tests pass.
- New tests cover a genuinely pending initialization future, immediate exit when ready, unreadable save recovery, static reduced-motion loading, counter interruption with accurate semantics, and rapid burst replacement without blocking or replaying actions.
- `flutter build web --release --no-wasm-dry-run`: passed. JavaScript/CanvasKit was checked; Wasm and native builds were not run for this first slice.
- Release Chrome smoke: three paid purchases, overspending disabled, four taps restored through refresh, FIFO stack restored, exactly three openings and no rewards from an empty stack. Quick selling and a repeat purchase then produced the observed 48-coin balance, with 5/10 paid progress restored through another refresh. Reset cancellation preserved progress.
- All five destinations visited and captured at 320 × 568, 390 × 844, 768 × 1024, 844 × 390 and 1440 × 900. Existing/new widget cases also cover enlarged text, reduced motion and keyboard interaction. Release browser checks reported zero runtime/console errors.
- Inspected empty and populated phone renders, a live rare-card reveal, loading during a controlled pending catalog request, and populated desktop. Captures remain in the ignored `.playwright-cli/` QA directory (`polish-before.png`, `polish-loading.png`, `polish-reveal-second.png`, `polish-390-packs.png`, `polish-1440-packs.png`).
- Hash comparison: all 18 protected assets, card frame, model/controller/save and dependency files match their pre-milestone hashes. No card designs, gameplay logic, balancing, saved fields or dependencies changed.
- Development hot restart applied the final Dart changes. The local release preview is served at `http://127.0.0.1:8188/`; restart with `python -m http.server 8188 --bind 127.0.0.1 --directory build/web` if needed.

Next slice: phase 2 main-menu composition using the accepted table/HUD signature. Phase 3 secondary-screen compositions and phase 4 device/effects finish remain planned; this report does not claim the entire visual-polish milestone is complete.
