# Packs table refinement

This pass preserves the existing portrait layout, pack/card art, HUD, navigation and gameplay systems.

- Added a small perspective tilt to the table scenery, a shaded near edge and one visible bottom-right leg. The floor is a narrow strip below the table. These are static core `Canvas` shapes; no image, effect package, blur or animation loop was added. Menu and other room scenery keep their existing composition.
- Removed the left “Your finds” control and the separate corner card-count button/panel.
- The minimized card artwork itself is now the finds control, with a padded touch target, press feedback and a named accessibility action. Cards remain noninteractive during flight so tapping the central pack continues to work. The settled pile opens the existing details/sales drawer.
- After restoring a save, the pile can preview existing owned cards when no fresh reveal is available. This preserves access to the inventory without reintroducing a second control or changing saved data.
- Gameplay, rewards, prices, saving, controller APIs and reveal timings are unchanged. The perspective applies only to the background; the central pack and its hit target remain in screen coordinates.

## Verification

- `flutter analyze`: no issues.
- Full widget/unit suite: **107 tests passed**. Coverage includes direct taps on the miniature card artwork, its accessible label, taps reaching the next pack during a reveal, restored inventory access, purchases/sales, fixed pack placement, reduced motion and enlarged text.
- Flutter Web debug preview operated through a mobile touch browser context at **390 × 844** and **320 × 568** logical pixels. No tablet/desktop layout or emulator was used for this pass. The project guidelines now explicitly allow this user-requested preview workflow while retaining native mobile portrait as the design target.
- Browser flow: restored a previously revealed card, opened finds by tapping its artwork, bought two paid Beginner Packs, opened one with ten taps, and verified the remaining pack's target bounds were identical before/after the reveal. The card pile also opened finds at the compact viewport.
- Hot restart/reload applied the Dart changes. The local preview is served at `http://127.0.0.1:8190` while the Flutter web-server process remains running.
- The optional local admin catalog service was unavailable; the existing bundled-catalog fallback was exercised. The browser reported that refused request and a preview-harness viewport-tag warning. No additional Flutter runtime errors were observed. This preview is visual/interaction evidence, not a native performance benchmark.

## Screenshots

| Phone portrait view | Capture |
| --- | --- |
| Active central pack, tappable card pile and table leg | [390 × 844](../qa/table-refinement/table-390.png) |
| Compact phone layout | [320 × 568](../qa/table-refinement/table-320.png) |
| Finds opened from the card pile | [Existing finds drawer](../qa/table-refinement/finds-390.png) |
