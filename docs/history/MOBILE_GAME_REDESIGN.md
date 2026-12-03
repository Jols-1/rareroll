# Native portrait game redesign

Subsequent refinement: [Packs table and direct card-pile interaction](TABLE_REFINEMENT.md) replaces the separate finds controls and records the user-requested phone-sized web preview checks. This report describes the preceding redesign.

## Direction and scope

RareRoll now uses an opening table and connected game rooms in place of the previous app-bar, scrolling dashboard and Material navigation layout. Native mobile portrait is the permanent development target, with Android used for runtime review. Existing web and desktop directories are retained and outside this milestone.

Reference study: [Earth Inc. official screenshots](https://play.google.com/store/apps/details?id=com.TreetopCrew.EarthInc). The transferable ideas are a dominant interaction target, compact peripheral instruments, illustrated environments and confident game menus. RareRoll uses original code-painted scenery and its existing pack/card artwork; no reference assets were imported.

## Implementation

- Packs fills the screen with a top-down wooden table: board seams, grain, edge nails, warm light, a cup and paper/pencil details at the edges. The pack is centered at a fixed normalized table anchor. Queue length, rewards, sales and empty states do not change that anchor.
- HUD and room dock have fixed geometry. The dock uses one original illustrated icon family for Packs, Shop, Upgrades, Collection and Helpers. The Tap Bar remains reachable at the bottom of the table.
- Each opening flips its ordinary reward cards at the pack anchor, then shrinks/deals them into a separate corner pile. The latest opening's count is shown on a tappable stack. The effect uses at most five visible faces; details expose all results. Rapid openings replace the in-flight presentation with the latest result instead of delaying gameplay or accumulating an animation queue.
- Your finds opens a scrollable drawer containing latest reward details, bulk sales and individual sales. Its close control stays outside the scrolling inventory. Pack info exposes paid cost, card count, next queued tier and automation status.
- Shop uses a pack stall and shelf-style purchase rows. Upgrades uses a workbench/tool scene. Collection uses an archive with binders. Helpers uses a window, plant and original little desk companion. These rooms share materials, illustrated navigation and visual tokens while retaining their existing actions.
- Menu uses the table world, a large wordmark and a fan of existing pack illustrations. No artificial startup delay was introduced.

`GameTokens` centralizes scene materials, HUD/dock sizing and the normalized pack anchor. Existing `RareRollTheme` remains the shared Flutter theme. `GameMotion` owns timing. Static backgrounds and card faces have isolated repaint boundaries; card faces are reused during motion. No live blur, shader, game engine or new package was added.

## Boundaries and motion

The existing model, controller-facing `PackViewModel`, catalog, save services, economy and reward generation remain in place. UI callbacks call that controller API. No animation callback charges coins, grants rewards, sells cards or saves progress. The corner pile is transient presentation of the latest opening, not a second inventory or persisted game state.

The pack responds to progress with a short scale punch. Reveal flights remain finite, interruptible and nonblocking. Hidden table decoration finishes without replay on return. Reduced motion settles cards immediately. Miniature card faces are treated as scaled artwork; full-size details retain system text scaling. No rarity-dependent cinematic was added.

Portrait is locked at Flutter startup, Android activity configuration and iOS supported orientations. Android uses immersive system UI while preserving safe areas. iOS native execution requires a compatible host and is not claimed by Android verification.

## Validation

- `flutter analyze`: no issues.
- Full `flutter test --reporter expanded`: 105 tests passed.
- Portrait interaction fixtures cover 320 × 568, 360 × 640, 390 × 844 and 430 × 932, with additional 200% text fixtures. Existing unrelated regression coverage remains in the suite.
- New/updated behavior checks cover paid FIFO opening, no free replacement, overspending and paid repeats, discoveries surviving sales, fixed pack/Tap Bar geometry, rapid touches during reveals, multi-card travel into a nonoverlapping corner pile, reduced motion, large text, section navigation and the finds drawer.
- `flutter build apk --debug`: passed. Artifact: `build/app/outputs/flutter-apk/app-debug.apk`.
- Final build installed and operated on the Android 36 phone emulator with Flutter 3.47.9, debug mode, Impeller/OpenGLES. Visited and inspected all five rooms, restored the prior save, purchased an Advanced Pack for 100 coins (140 → 40), tapped it open 30 times and observed two ordinary cards in the corner pile with no additional charge. The finds drawer exposed both original card designs and their 42-coin combined sale value. A subsequent paid Beginner Pack cost 10 coins (40 → 30), preserving the previous opening's pile beside the centered new pack.
- Native display check: default 1080 × 1920 at density 420, then temporary 840 × 1490 at density 420 (approximately 320 × 568 logical pixels). Inspected the active pack, corner pile, progress, HUD and touch controls at the compact size. Restored the emulator display override in a `finally` block. A final hot reload completed successfully.
- No browser or web build was used. The emulator experienced launcher/System UI stalls during cold boot and was recovered without clearing app data. Skipped-frame messages in this debug/software-rendered environment are not physical-device performance evidence; no native frame-rate claim is made.
- Final color check: paper text against the light board material 4.63:1; paper/HUD 11.38:1; secondary text/HUD 8.03:1; button ink/teal 9.61:1; gold/HUD 8.81:1. These are calculated sRGB token-pair ratios, not measurements of every pixel in the composited art. The final pass darkened light boards and brightened table labels; the Packs and compact captures include that refinement.

## Render review

The baseline Android render showed generic app navigation and a reward panel that displaced/shrank the pack. The first native redesign render establishes a full table, large anchored target and illustrated room dock. The second pass corrects corner-label overlap, aligns the pack face independently of queue depth, preserves the drawer close action while scrolling, fixes large-text constraints and keeps switch ink feedback visible in the new inventory panels.

Physical-device GPU/frame profiling, TalkBack operation and iOS runtime verification must be reported separately from emulator and widget evidence.

## Native screenshots

| View | Evidence |
| --- | --- |
| Previous Packs layout | [Before](../qa/mobile-redesign/before-packs.png) |
| Centered target and two-card pile | [Packs](../qa/mobile-redesign/packs.png) |
| Compact portrait gameplay | [320 × 568](../qa/mobile-redesign/compact-portrait.png) |
| Settled multi-card opening | [Corner stack](../qa/mobile-redesign/corner-stack.png) |
| Reward details and sales | [Finds](../qa/mobile-redesign/finds.png) |
| Main menu | [Menu](../qa/mobile-redesign/menu.png) |
| Pack stall | [Shop](../qa/mobile-redesign/shop.png) |
| Tools and progression | [Workshop](../qa/mobile-redesign/workshop.png) |
| Card storage | [Collection](../qa/mobile-redesign/collection.png) |
| Companion room | [Helpers](../qa/mobile-redesign/helpers.png) |
