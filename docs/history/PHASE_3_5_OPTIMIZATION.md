# Phase 3.5 — optimization and approved feedback exceptions

Completed Phase 3.5 only. The addendum authorizes position-based impacts and conditional, rarity-specific reveals; these supersede Phase 3's restriction on special rarity effects. Unrelated layouts, colors, typography, artwork, economy, probabilities, upgrades, helpers, pack transactions and save schema remain unchanged.

## Baseline and confirmed work

Measured the existing game before editing in Flutter Web **profile mode**, CanvasKit, headless Chromium on Windows, **412 × 915**, touch/mobile emulation, device pixel ratio 1, no CPU/network throttling. The same browser, fixture and commands were repeated after implementation in three independent contexts per build.

The workload starts with an active paid Legendary Pack at 0/80, four owned Pocket Sprouts, an existing Sprout discovery and 1,000 coins. After startup and warm-up it applies 40 taps at a requested 24 ms interval, waits 700 ms for finite effects, then samples Chrome DevTools Protocol performance metrics and collects garbage. All 40 taps were checked. No pack completes in this performance workload, so changes to reveal eligibility do not remove reveal work from the comparison. Both runs include CPU sampling overhead.

The baseline CPU samples included text-size updates and garbage collection. Inspection confirmed repeated inventory-map/discovery-set copies, unchanged card-face reconstruction, and broad subscriptions that rebuilt hidden rooms and the menu. The first implementation reduced memory but increased CPU with the stronger effects; caching the floating number's laid-out Text child corrected that regression. That intermediate result is retained as [diagnostic data](../qa/phase35/after-initial-profile.json), rather than represented as an improvement.

### Final measurements

Medians of three runs, comparing the frozen before build with the final profile build:

| Browser metric | Before | After | Interpretation |
| --- | ---: | ---: | --- |
| Main-thread task time for workload | 3,172 ms | 2,562 ms | About 19% lower |
| Script time for workload | 2,782 ms | 2,129 ms | About 23% lower |
| Retained JS heap after collection | 27.44 MB | 25.17 MB | About 8% lower |
| Browser animation-frame interval, median | 16.7 ms | 16.7 ms | Unchanged |
| Browser animation-frame interval, p95 | 49.9 ms | 16.9 ms | Lower tail intervals in this preview |
| Wall time for the scripted workload | 3,747 ms | 3,536 ms | About 6% lower |
| Startup to interactive menu | 1,071 ms | 1,104 ms | No startup improvement established |

[Before raw measurements](../qa/phase35/before-profile.json), [final raw measurements](../qa/phase35/after-profile.json), [machine-readable summary](../qa/phase35/performance-summary.json).

Task time before ranged from 3,167–3,898 ms; final task time ranged from 2,525–2,597 ms. Startup ranges overlap. Browser requestAnimationFrame intervals are a responsiveness proxy, not Flutter UI/raster frame timings or Android FPS. JS heap excludes CanvasKit/Wasm/native image/GPU memory. These are observed single-host results, not a universal speedup claim.

## Code, rendering and memory improvements

- Added direct model inventory/discovery queries, retaining the existing defensive public snapshots for callers that need them. UI membership checks no longer copy whole maps or sets.
- Catalog card/pack lookup uses private indices over immutable catalog lists. Validation and lookup results are unchanged. Sales reuse the catalog lookup.
- The two-card inventory preview stops after two actual copies and only evaluates the catalog fallback when needed. It never stores an alternative inventory quantity.
- Unchanged miniature card faces reuse their existing widgets instead of rebuilding card text and artwork on each tap/save notification.
- `VisibleGameBuilder` keeps mounted room/filter/scroll state but skips hidden-room updates. All five rooms and the covered menu use visibility-aware subscriptions. The authoritative state is rendered on return. Automation continues independently; a browser check opened three paid packs while Helpers was visible.
- The root MediaQuery listens for reduced-motion preference changes rather than rebuilding on every gameplay/save event.
- Floating progress uses one reusable Text child per event and transforms/fades it without reshaping its text every animation frame. Particles repaint separately. Timings and styles outside the approved exceptions are preserved.
- Existing controller/ticker/subscription disposal, partial-save interval, serialized writes and immediate critical saves were retained. There is no new state-management framework, manager, dependency or renderer.

### Verified cleanup

- Removed unused `GameSurface` and its private old playmat painter; the active opening mat and coin icon remain.
- Removed the production-unused `GameRewardBurst` and old painter, plus its obsolete standalone helper test. Real game burst/queue/lifecycle regressions now cover the active implementation.
- Removed unused `assets/cards/favicon.svg`. Flutter's card catalog only dynamically resolves the seven known built-in card illustrations; the separately referenced web favicon remains.
- Ignored local `.tmp/` QA output without deleting pre-existing working files or historical evidence.
- Retained all original runtime dependencies and restored the original lockfile. Removing the apparently unused Cupertino icon package produced an implicit Flutter font warning, so it was restored for compatibility. No package upgrade was performed.

No oversized bundled textures were found: the seven card illustrations are small SVGs. No artwork downsampling, cache clearing, asset replacement, save-write coalescing or speculative generator rewrite was applied.

## Approved behavior changes

### Tap position and impact

The pack captures the physical pointer position. `GameDesk` converts global coordinates through its actual scene RenderBox, so safe areas and portrait sizes are handled without fixed screen-offset calculations. Only the transient controller feedback carries the scene coordinates; models remain independent of rendering geometry.

The number and burst share that origin. Manual impacts add a small cross flash, ten directional pixel particles with controlled variation, and a more readable number showing actual applied progress, excluding discarded overflow. Rapid inputs retarget a single finite effect rather than queueing animation objects. The pack's hitbox/anchor remain fixed. Automatic work, keyboard/semantic activation and the optional thumb action use a predefined scene position.

Physical pointer tests passed at 360 × 800 and 412 × 915. The browser coordinate check routed touches through Flutter's canvas while keeping DOM semantics available for inspection: the test harness's DOM accessibility hit targets otherwise invoke a semantic action without a pointer location. No production web layout or input workaround was added.

### Permanent discovery and rarity policy

The model records a first-discovery flag **before awarding each copy**, then registers that card in permanent discovery history. Duplicate copies within one pack therefore produce `[true, false, false]`. Flags are transient transaction metadata; the existing saved discovery set remains authoritative. Sales do not clear it. Restoring incomplete older saves also recognizes currently owned cards as previously known, without discarding existing history or changing the save version.

`RarityReveal` centralizes eligibility, catalog-derived color, particle style/count, glow/rings, border, backdrop, duration, anticipation and optional sound metadata:

| Rarity | Full reveal eligibility | Treatment |
| --- | --- | --- |
| Common, Uncommon, Rare | First discovery of that card ID per save only | Existing 820 ms flip/deal, minimal accents |
| Epic | Every obtained copy | 1,100 ms, rarity-colored highlights, stronger rings and particles |
| Legendary | Every obtained copy | 1,450 ms, longer anticipation, distinct gold rays/burst and stronger highlights |
| Future configured rarity IDs | Independent configuration | Shared renderer; no new rarity or probability introduced |

Known lower-rarity cards go immediately to the existing miniature inventory pile, even after selling every copy or restarting. The short wrapper treatment remains; the full card flip does not replay.

Opening events are delivered synchronously, including several completions before a frame. The presentation processes at most five card faces and 24 rarity particles at once. Pending eligible copies of the same card coalesce into one catalog-keyed entry with an exact `×N` count; they are not silently discarded or stored as an unbounded queue of widgets. Eligible results earned in a hidden room are retained and presented on return. Input and reward transactions never wait for them. A new game/restored session cancels obsolete presentation state.

The pile still shows zero, one or exactly two real unsold faces, remains directly tappable, and disappears with its hitbox at zero. Sound metadata is supported by the configuration; no sound assets or playback engine were added.

## Regression and visual verification

- `flutter analyze`: no issues.
- Full `flutter test --reporter compact`: **133 tests passed**. Existing economy, rarity draws, helpers, upgrades, purchases/sales, collection, saving/migration, no-offline-catch-up behavior, navigation and reduced-motion regressions remain covered.
- New tests cover history across individual/all sales and restore for all three lower rarities; first-copy-only detection inside a pack; Epic/Legendary eligibility; future configuration; exact local touch coordinates; fixed hitboxes; immediate duplicate minimization; same-frame rare openings; a 30-copy Epic burst with all 29 pending copies represented; hidden-room rare results; reset cleanup; and zero hidden-room rebuilds across 100 notifications.
- Both before and after profile web builds passed. Flutter hot restart recompiled the final Dart implementation; it had no connected debug client. Actual runtime evidence comes from the profile builds operated with Playwright. No emulator was launched.
- Matched menu and all five room screenshots had **zero different pixels**: [comparison results](../qa/phase35/visual-regression.json), [before Packs](../qa/phase35/before-packs.png), [after Packs](../qa/phase35/after-packs.png). This verifies the unaffected scenes, not pixel equality of the intentionally changed impacts/reveals.
- Deterministic, intercepted QA catalog fixtures verified first discovery, selling all, reacquisition, and reload for Common, Uncommon, Rare, Epic and Legendary. Lower duplicates minimized; high-rarity duplicates still revealed. Production card data, odds, prices and published backend catalogs were not changed.
- Separate browser flows verified a three-copy first discovery, three Legendary copies in one pack, and three automatic Legendary openings while Helpers was visible. All rewards persisted exactly once, the pile settled to two faces, and no JavaScript page errors were reported.

### Captures

- [Tap at the upper-left](../qa/phase35/physical-tap-0.png), [tap at the lower-right](../qa/phase35/physical-tap-1.png)
- [First Common discovery](../qa/phase35/common-first.png), [same Common after selling all](../qa/phase35/common-reacquired.png), [same Common after reload](../qa/phase35/common-after-reload.png)
- [Epic duplicate](../qa/phase35/epic-reacquired.png), [Legendary duplicate](../qa/phase35/legendary-reacquired.png)
- [Three-copy Legendary presentation](../qa/phase35/multi-legendary-reveal.png), [automatic rare results on return](../qa/phase35/auto-legendary-reveal.png)

## Remaining limits

Native Android/iOS frame timing, GPU memory, physical-device responsiveness, remote raster artwork and native storage performance remain unverified. Large published catalogs can defer groups of eligible reveals; memory is bounded by catalog identities and counts, while rewards and tapping remain immediate. No audio assets or new rarities were introduced. Phase 4 has not started.
