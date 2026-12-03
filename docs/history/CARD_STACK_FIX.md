# Revealed-card pile correction

The settled pile previously preferred `lastRewards`, a historical result that sales intentionally do not clear. It therefore represented only the most recent opening and could retain sold cards. Its restored-inventory fallback used `ownedCards`, which lists unique definitions rather than individual copies. Multiple copies of one card consequently appeared as one face. Existing three-pixel offsets also provided little visual separation.

The controller-facing view model now derives the actual unsold total and at most two real card copies directly from model inventory on each update. No additional inventory state or save field is stored. Recent rewards are preferred for thumbnail artwork only while their copies remain owned.

`TableCardReveal` uses those live previews for the settled pile and retains the existing latest-reward list for its bounded flip/shrink/deal animation. Zero inventory removes the entire pile control; one copy draws one face; larger inventories draw exactly two faces. The back face is offset 14 pixels left and 6 pixels up with a distinct rotation. The front card, table corner and central pack anchor retain their positions. Selling during an animation cancels sold artwork immediately. No reward transaction is tied to animation completion.

## Verification

- `flutter analyze`: no issues.
- `flutter test --reporter compact`: **116 tests passed**. New regressions cover zero/one/two/seven duplicate copies, separate openings accumulating in the pile, immediate individual/all sales, removal during a reveal, restore, navigation, reopening and unchanged pack geometry.
- `flutter build web --no-web-resources-cdn --no-wasm-dry-run`: passed.
- Playwright operated an isolated touch/mobile browser context at **390 × 844**, using an existing-schema save fixture with four unsold copies and two paid Beginner Packs. Actual UI actions verified four → three → two → one copies, Sell All → zero, absence of the old hitbox, navigation and reload at zero, opening both paid packs, accumulation across separate openings, navigation and reload with two cards, then individual sales down to zero. Persisted inventory ended empty with exactly two additional packs opened. No JavaScript page errors were reported.
- The live pack bounds stayed at x=91.15, y=212.535, width=207.6875, height=275.5469 throughout the active-pack checks.
- A Flutter web-server hot restart recompiled successfully; there was no connected debug client. Render/interaction evidence comes from the built web preview. Native-device execution was outside this requested browser check.

| Case | Screenshot |
| --- | --- |
| Four unsold copies, exactly two faces | [Four copies](../qa/card-stack-fix/four-unsold.png) |
| Two unsold copies, exactly two faces | [Two copies](../qa/card-stack-fix/2-unsold.png) |
| One unsold copy | [One copy](../qa/card-stack-fix/1-unsold.png) |
| Sold all, no pile | [Zero after Sell All](../qa/card-stack-fix/zero-after-sell-all.png) |
| New opening after selling all | [Reopened](../qa/card-stack-fix/reopened-after-sale.png) |
| Two separate openings accumulate | [Two openings](../qa/card-stack-fix/two-separate-openings.png) |
| Reload with two unsold cards | [Restored pile](../qa/card-stack-fix/reloaded-two.png) |
| Individual sales remove the final card | [Zero after individual sales](../qa/card-stack-fix/zero-after-individual-sales.png) |
