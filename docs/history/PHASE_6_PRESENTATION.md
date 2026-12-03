# Phase 6 — presentation and interface polish

The procedural audio follow-up adds source-generated effects, music, playback, and saved independent volume controls. See [the audio report](PHASE_6_PROCEDURAL_AUDIO.md). References below to missing assets describe the original Phase 6 delivery.

Phase 6 presentation is delivered, with the brief's permitted missing-audio exception documented below. No Phase 7 or reserved gameplay system was implemented.

## Changes

The title and loading screen now share an original pixel-letter RareRoll wordmark, a timber/teal entrance, lamplight and a counter display using existing pack/card sprites. The lamp has one short entrance animation and becomes stationary at rest. Reduced motion removes that entrance. Existing regular artwork is unchanged.

Play is shown for a fresh/reset game; Continue reflects actual paid packs, ownership, discoveries or progression. A save containing only preferences does not turn Play into Continue. New Game and Settings use dimensional controls. New Game and Settings reset share the same confirmation; cancellation, barrier dismissal or Back preserve progress. Repeated close taps cannot pop an underlying route.

Loading remains tied to actual catalog/save initialization and preparation of one bundled display font. It uses a branded indeterminate four-block indicator without percentages or a minimum display timer. It transitions immediately to the ready title, with a short fade. It does not preload the entire card catalog. An encoding issue in initialization text was corrected.

Settings now uses the game's typography, framed materials and dimensional controls. Reduced motion, save/recovery actions, catalog status/reload and confirmed reset remain available. Optional vibration defaults OFF and persists. It uses built-in Flutter haptics, with no package or native permission added.

Reusable `GameDialog`, `GameModalPanel`, `showGameDialog`, `showGameSheet` and `gameRoute` centralize popup framing, fade timings and dismissal behavior. Odds, finds/sales, pack info, card inspection and reset use these components. Existing popup information and transactions are preserved. Game-screen designs were not redrawn.

The existing short tab transition and retained tab/scroll state remain in place. A verified route-lifecycle defect was fixed: the old animation-provider clock stopped automation when Settings covered the game. The existing model/controller clock now runs independently of decorative route ticker muting while the game session is mounted. Existing app-background suspension and session disposal still stop it; progression formulas, rates and offline behavior are unchanged.

## Audio and vibration

**No suitable sound effects, music assets or playback implementation existed. SFX and music playback remain unimplemented.** The brief permits reporting this gap. No substitute sounds, unused audio dependency or nonfunctional volume controls were added. Master/music/SFX sliders are omitted until playback can back them. The exact missing event coverage and future playback acceptance requirements are in [the audio asset report](PHASE_6_AUDIO_ASSETS.md).

Vibration is separate from audio. Central presentation code consumes existing committed feedback events; automatic work and background events do not vibrate. A monotonic limiter permits one native request in flight and a minimum 80 ms interval. Gameplay never awaits the response, unsupported-platform errors are caught, and listeners are disposed by their owner.

The existing save version remains **3**. `vibrationEnabled` is one optional boolean in the existing settings/save path; old saves default to OFF. Existing identifiers, paid inventory, discovery history, Special Cards, economy and probabilities are preserved. There is no duplicate settings store or helper system.

## Rendered evidence

Flutter Web **profile mode**, CanvasKit, headless Chromium on Windows, mobile/touch emulation, device pixel ratio 1. No emulator, desktop layout or landscape work. Matched before/after fixtures contain 1,000 coins, a Beginner Pack at 3/10 plus one queued pack, four Pocket Sprouts, two regular discoveries and existing Special Card levels 2/1/3. Fixtures exist only in isolated browser storage.

| Viewport | Title | Settings |
| --- | --- | --- |
| 360 × 800 | [Before / after](../qa/phase6/comparison-title-360.png) | [Before / after](../qa/phase6/comparison-settings-360.png) |
| 390 × 844 | [Before / after](../qa/phase6/comparison-title-390.png) | [Before / after](../qa/phase6/comparison-settings-390.png) |
| 412 × 915 | [Before / after](../qa/phase6/comparison-title-412.png) | [Before / after](../qa/phase6/comparison-settings-412.png) |

Additional captures: [loading](../qa/phase6/after-loading-390.png), [fresh Play](../qa/phase6/after-fresh-title-390.png), [saved settings](../qa/phase6/after-settings-on-390.png), [reset confirmation](../qa/phase6/after-reset-dialog-390.png), [New Game confirmation](../qa/phase6/after-new-game-confirm-390.png), [finds/sales](../qa/phase6/after-finds-390.png), [odds](../qa/phase6/after-odds-390.png), [pack info](../qa/phase6/after-pack-info-390.png), [inspection](../qa/phase6/after-inspection-390.png), [rapid taps](../qa/phase6/after-rapid-taps-412.png), [automation](../qa/phase6/after-automation-412.png).

The first renders were inspected and refined: Settings omits the decorative lamp to keep enlarged headings clear; primary labels fit their physical buttons; loading text is correctly encoded; fresh/preference-only saves are distinguished from real progress. Accepted captures use the rebuilt implementation.

## Executed verification

- `flutter analyze`: **no issues**.
- `flutter test --reporter compact`: **156 tests passed**. Nine new tests cover preference-only/legacy saves, haptic rate and in-flight/error bounds, channel requests/opt-in/background behavior, confirmed/cancelled New Game, enlarged portrait layouts, interrupted transitions, and automation under Settings with background suspension. Existing gameplay, save migration, stack, reveal, economy, collection and reduced-motion coverage remains passing.
- `flutter build web --profile --no-web-resources-cdn --no-wasm-dry-run --output=build/phase6-after`: passed.
- Startup browser test held a real catalog request in the test harness, captured the branded pending screen, then released a fallback response. Play became available about **393 ms after release** in that run. This is a readiness check, not a cold-start benchmark or production delay. Reduced motion and vibration survived save/reload. Cancel preserved the 30-coin fresh state; confirmed reset restored default settings and Play.
- Existing-save browser flow continued the paid pack at 3/10. Selling one card credited 15 coins; selling the remaining three credited 45, reaching **1,060**. Pack progress and Special Card levels survived cancelled New Game and reload. Confirmed New Game removed the old save. Shared popup interactions were exercised without JavaScript page exceptions.
- A 412 × 915 browser burst applied 17 valid taps to the paid pack at 3/10 and the next queued pack. Exactly two packs completed, balance stayed 1,000, and regular inventory reached six copies. Navigation away during feedback preserved both results. This checks input accounting, not native audio latency.
- A live automatic fixture completed one paid pack, auto-sold the real regular reward and retained its permanent Special Card while navigating the five game tabs.
- The Settings clock issue was reproduced before fixing it: progress stayed **0 → 0** in consecutive samples while Settings remained open. With the fix it advanced **3 → 6** across the same additional 2.4-second interval, matching the existing 1.25 progress/sec fixture. A widget lifecycle test verifies that backgrounding still stops progression and does not grant offline catch-up.
- Final matched **Packs, Shop, Upgrades, Collection and Special Cards screenshots were pixel-identical** to the Phase 5 baseline. Only their popup wrappers and the gameplay clock's route ownership changed; layouts, central pack anchor, card art, tap/reveal/rarity effects and stack behavior are preserved.
- A fresh Flutter web-server hot restart recompiled successfully after the clock change. No debug client was connected; accepted visual/interaction evidence comes from the built profile preview.
- [Machine-readable verification](../qa/phase6/verification.json).

## Performance and remaining issues

There are no new packages, continuous title animations, unbounded queues or decorative particles. The wordmark/environment are static painters with repaint boundaries. Only the pending loading indicator repeats; it is disposed when initialization completes. Existing finite animation utilities and visibility-aware rooms are reused. Haptics are bounded and never gate input. The single existing automation clock is stopped on background suspension/session disposal, while decorative tickers remain muted under covered routes.

No native Android/iOS frame timing, GPU/memory profiling, audible playback, music looping or physical haptics were verified. Browser output and mocked platform calls do not establish those behaviors. SFX/music assets, licensing records, the actual playback integration, volume controls and native media-interruption verification remain outstanding as detailed in the audio report. No unresolved presentation/gameplay failure was found in the executed Phase 6 checks. Phase 7 remains open.
