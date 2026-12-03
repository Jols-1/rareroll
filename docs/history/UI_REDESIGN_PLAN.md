# RareRoll UI redesign plan

Flutter collectible card game. The initial redesign is now implemented after the milestone 7–8 work. The direction and review criteria below remain the design reference; implementation and verification are recorded in `UI_REDESIGN_VERIFICATION.md`.

## Direction

Build an original pixel-art collector's desk: dark ink background, warm card faces, mint actions, and gold currency. Keep the existing palette as the starting point. Pixel illustrations provide character; readable Flutter text and controls provide clarity. Avoid copying Balatro's compositions, card frames, or effects.

The first screen should make three things obvious: coins available, which paid pack is being opened, and the next action. Keep the fixed bottom Tap Bar and the shared FIFO queue. Every purchase remains visibly priced. Navigation must preserve partly opened packs.

The local Taste skill informs consistent spacing, hierarchy, alignment, and purposeful motion. Its marketing heroes, screen-height sections, random style deals, CSS kit, and website gates do not apply to this Flutter game. No new framework, package, or architecture is needed for the redesign.

## Current problems to solve

- The pack, stack details, automation status, previous rewards, and sales form one long column. Results and sale actions can fall below the fold on phones.
- Five navigation destinations compete for narrow-screen space; labels and enlarged text need deliberate treatment.
- The collection is a vertical series of large cards, making browsing slow as the catalog grows.
- Upgrade text repeats information, while recovery-fund restrictions need clearer explanations next to disabled buttons.
- The menu gives catalog diagnostics similar prominence to play. Save problems need clear, actionable treatment without dominating normal play.
- Typography mixes very small labels and heavily spaced uppercase headings. Preserve personality while improving reading at 200% text size.

## Screens and behavior

| Screen | Planned treatment | Essential states |
|---|---|---|
| Menu | Compact wordmark and original pack art; Continue/Play as primary action; Settings secondary; catalog details in a disclosure | Loading, new game, restored game, save unavailable |
| Packs | Coins at top; active pack as focal point; compact current/next queue summary; most recent reveal immediately below; reachable selling actions; Tap Bar anchored above navigation | Empty stack with Buy Pack, partly opened, completion, multi-card reveal, Helper bonus, Auto-Buy paused |
| Shop | Consistent tier tiles with distinct pack artwork, price, owned count, cards and progress; odds in an accessible details sheet | Affordable, missing coins, purchase acknowledged, queued behind active pack |
| Collection | Responsive card grid; All/Owned/Discovered filters; card detail sheet for artwork, copies and sale; show discovery even with zero owned copies | Undiscovered silhouette, owned, discovered after sale, empty filter |
| Upgrades | Separate Tap Strength, Auto-Tapper and convenience sections; show current effect, next effect, cost and restriction beside the action | Affordable, missing funds, recovery funds protected, maximum level, automation locked/off/on/paused |
| Helpers | Compact grid with level, next effect and permanent buff summary; distinct bonus styling | Not found, acquired, duplicate level, maximum level |
| Settings | Motion preference, truthful save status with retry, confirmed reset; secondary catalog diagnostics | Saving, saved, write failure, incompatible catalog/save, reset cancelled/confirmed |

Auto-Sell and Auto-Buy retain separate unlocks and explicit toggles. Show the exact Auto-Buy tier and why it is paused. Selecting a tier never purchases by itself. A reveal can celebrate sold cards but must clearly show that they were sold and how many coins were received.

## Layout and components

- Use one spacing scale: 4, 8, 12, 16, 24, 32. One card-frame family and a consistent primary/secondary button pair.
- Phone: single-column gameplay; keep current pack and primary action visible at 390 × 844. At 320 × 568 or large text, content scrolls without covering navigation or the Tap Bar.
- Tablet: centered game canvas, wider collection grid, unchanged purchase and opening behavior.
- Wide screens: use available width for a pack area beside rewards and sales. Keep pixel art at integer scale where practical and constrain text width. Consider a navigation rail based on actual available width, without changing the screen model.
- Use readable body text, a restrained monospace display style, at least 48 logical-pixel action targets, visible keyboard focus, semantic names, and text/icon rarity indicators alongside color.
- Shared widgets: coin display, pack tile, queue summary, card frame, reveal group, sale action, upgrade row, automation status, save notice. Extract only components that actually repeat.

## Art and motion

- Produce five original tier wrappers with distinct silhouettes, symbols and palettes; retain the existing tier marks as the functional fallback.
- Keep all seven original card identities and their stable IDs. Improve their framing and illustration consistency without altering inventory or sale values.
- Use one short press response and one reveal transition. Higher rarity can change emphasis; rewards are already granted by the engine before animation.
- Respect device and in-game reduced motion. No endless idle bounce, flashing rarity effects, forced reveal delay, or motion that blocks another paid pack.
- No sound controls until sound assets and playback exist. Extra card sets, favorites, statistics, offline earning and prestige remain separate feature work.

## Implementation order and review points

1. **Theme and one gameplay composition.** Refine color/type/spacing tokens in `rare_roll_theme.dart`; build Packs at 390 × 844 and 1440 × 900 using existing game state. Review empty, partially opened and revealed states before spreading the design.
2. **Pack loop.** Apply the approved treatment to Shop, queue summary, multi-card rewards, selling and automation indicators. Verify buy → open → sell → buy, FIFO ordering, and paid repeat purchases.
3. **Collection and progression.** Add the responsive collection grid and detail sheet; restyle Upgrades and Helpers with clear current/next effects and disabled-action explanations.
4. **Menu, Settings and finish.** Simplify entry, group diagnostics, handle save failures visibly, complete keyboard/semantic behavior, and verify all sizes and reduced motion.

Each step is a small reviewable Flutter change with targeted widget tests. Retain the pure game rules and `PackViewModel`; no economy rebalance or save-schema rewrite as part of styling.

## Acceptance gate

- Screens work at 320 × 568, 390 × 844, 768 × 1024, 844 × 390 and 1440 × 900; repeat with 200% text and device reduced motion.
- Validate touch, mouse and keyboard; named controls, visible focus, readable contrast, no overflow and no action hidden under fixed bars.
- Check screenshots of empty/new game, partial pack, full queue, multi-card reveal, Helper bonus, owned/sold collection, all automation states and save errors.
- Run `flutter analyze`, the existing game/save/economy tests, affected widget tests and a release web build. Browser-test real purchases and refresh restoration. Re-run device checks when a device is available.
- A visual change must not charge coins, consume packs, repeat rewards, reset progress, or enable automation unexpectedly.

Recommended first implementation: theme tokens and the Packs screen, then review that concrete result before restyling the remaining screens.
