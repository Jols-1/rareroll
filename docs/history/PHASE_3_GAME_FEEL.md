# Phase 3 — opening, impact and reward feedback

Only Phase 3 is implemented here. The Phase 1–2 opening mat, typography, bevels, portrait composition and fixed pack anchor remain intact. The six focused stack regressions passed before this work; the complete final suite also retains their coverage. The live-inventory pile still renders zero, one or exactly two minimized faces, including duplicate copies, and removes its hitbox after the final sale.

## Changes

- Successful controller actions emit one immutable, replaceable `GameFeedback` event containing committed progress, currency changes, actual sale earnings, discovery count and completed wrapper tier. Events are transient, are not saved, and do not grant rewards. Rejected actions emit nothing. Gross Auto-Sell earnings remain accurate even when Auto-Buy spends money in the same transaction.
- Manual progress produces a 180 ms compress/rebound with a three-pixel impact and slight rotation. Only the artwork transforms; the hitbox and gameplay anchor remain fixed. There is no idle bobbing. The existing thumb action receives the same feedback through the controller.
- A 440 ms tap accent displays the actual applied progress delta and up to eight original pixel sparks. Completion reports only applied progress, excluding discarded overflow. Automatic work uses a gentler impact, blue `AUTO +…` feedback and three sparks, with accents limited to roughly five starts per second.
- The completed wrapper separates into a top seam and lower body for 180 ms using the original tier artwork. Actual reward cards then flip, shrink and travel to the existing corner. The final part of the flight adds a small landing compression/settle. Timings remain bounded at 820 ms plus 110 ms per extra card, with at most five animated faces. A newer opening replaces the previous flight.
- Existing inventory remains directly tappable during subsequent reveals. First-time empty inventory gains its pile at the end of the reveal. All pile faces and counts continue to derive from current unsold inventory; sales cancel removed artwork immediately.
- The progress fill changes immediately with authoritative state. A separate 180 ms track-edge highlight confirms increments and completion/reset without holding the next pack or displaying invented progress.
- Kept the existing animated coin counter and exact accessibility balance. Successful sales display a real earnings receipt and six pixel coins traveling toward the wallet, including above the finds drawer. Purchases receive a brief confirmation; new discoveries receive a restrained label. These accents never delay the transaction.
- A final visual check found and corrected lazy initialization that skipped the very first transaction receipt. A rendering regression test now checks that the first successful purchase actually paints its confirmation.

Shared timings and curves extend `GameMotion`. Existing `PackButton`, `ProgressMeter`, `TableCardReveal` and `GameDesk` were extended; finite feedback painting lives in `game_feedback.dart`. No dependencies, game rules, card designs, model formulas, save fields or unrelated screen layouts were changed.

## Executed verification

- `flutter analyze`: no issues.
- `flutter test --reporter compact`: **123 tests passed**. New coverage includes successful/rejected event semantics, exact progress at overflow completion, manual/automatic distinction, actual sale deltas, simultaneous Auto-Sell/Auto-Buy, first-receipt rendering, fixed hitboxes during impact, pile interaction during flight, navigation interruption, reduced effects and zero transient callbacks after effects/press ink settle.
- `flutter build web --no-web-resources-cdn --no-wasm-dry-run`: passed.
- Playwright used Chromium mobile/touch emulation at **412 × 915**, device pixel ratio 1, against the locally served web build. Fixtures were isolated browser saves using the existing schema; no fixture was added to production initialization.
- Manual flow: one ordinary tap immediately showed 1/10; rapid tapping opened three paid Beginner Packs and an Advanced Pack exactly once each. The actual results were five ordinary cards, with coins unchanged at 1,000 until selling. Selling all paid 188 actual coins; the repeat Advanced purchase deducted exactly 100. Navigation away during the final reveal preserved rewards and the inventory pile. No JavaScript page errors were reported.
- The active pack bounds stayed at x=98, y=235.065, width=216, height=288 across impact/completion while another paid pack remained available.
- Automatic flow: an existing level-ten Auto-Tapper displayed 5.0 progress/sec, opened two paid Beginner Packs, retained 1,000 coins and settled two unsold cards. No JavaScript page errors were reported. The final build repeated this check.
- Final first-purchase check: a paid repeat changed actual coins from 1,000 to 990 and visibly displayed the confirmation in the final build.
- Flutter web-server hot restart recompiled successfully. It had no connected debug client; accepted runtime evidence comes from the built web preview.

## Evidence

- [Baseline idle scene](../qa/earth-phases-1-2/after-active-412.png)
- [Manual impact and immediate progress highlight](../qa/phase3/tap-impact.png)
- [Wrapper separation and card back — frame extracted from the recording](../qa/phase3/wrapper-separation-frame.png)
- [Card emergence](../qa/phase3/card-emerging.png), [travel/settle](../qa/phase3/card-to-stack.png), [single pile](../qa/phase3/card-to-stack.png), [multiple rewards](../qa/phase3/multiple-settled.png)
- [Actual sale receipt and coin flight](../qa/phase3/sale-coins.png)
- [First purchase confirmation — final recording frame](../qa/phase3/purchase-confirmation.png)
- [Automatic work](../qa/phase3/automation-work.png), [automatic completion](../qa/phase3/automation-completed.png)
- [Manual/reveal/sale recording](../qa/phase3/manual-reveal-sale.webm), [final purchase recording](../qa/phase3/purchase-feedback.webm)

The short wrapper effect can finish before a normal Playwright screenshot is captured; its recording frame provides the timing evidence. The purchase recording disables only the browser's default tap-highlight overlay in its isolated preview context. No production web styling or separate web layout was added.

## Performance and limits

Effects have fixed particle counts and bounded lifetimes, cached card-face widgets, correctly disposed controllers and no animation queue. Decorative layers ignore input and semantics. Reduced effects skip decorative motion; hidden table tickers finish without replay when returning. Idle widget checks show no remaining transient animation callbacks after press ink and finite effects settle.

Browser release execution and idle checks are not native frame, memory or GPU profiling. Ordinary Android hardware, iOS, TalkBack and native reduced-motion signals beyond the existing app setting still need device QA. No emulator was launched. There is no native performance improvement claim. No rare-card cinematics, sound/haptic assets or unrelated UI redesign was added.

Remaining work: Phase 4 Shop/Upgrades; Phase 5 Collection/Helpers; Phase 6 menu/loading/dialog/navigation/settings/audio consistency; Phase 7 comprehensive regression and native performance/release checks.
