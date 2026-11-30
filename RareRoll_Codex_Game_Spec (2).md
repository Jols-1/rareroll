# RareRoll
## Game Design & Development Context for Codex

**Document version:** 2.2 — shared pack queue and bottom Tap Bar (November 2026)  
**Project type:** Single-player, 2D idle/incremental collectible card-pack game  
**Working title:** **RareRoll**  
**Stack:** **Flutter + Dart**  
**Existing platforms:** Android, iOS, Web, Windows, and Linux (keep the generated platform projects)  
**Layout:** Portrait-first on mobile; centered, responsive game canvas/panel on wider screens; touch and mouse input  
**Visual direction:** Original retro pixel-art card illustrations and packs, combined with crisp, readable Flutter UI. Take inspiration from *Balatro*'s atmosphere, **not its protected designs or assets**.  
**Primary gameplay inspiration:** The **buy a pack → open it → receive rewards → earn coins → afford a better pack** progression associated with *Scritchy Scratchy*. The earlier *Earth Inc.*-style idea of endlessly opening a freely available pack is **superseded**.  
**Development method:** Implement small, testable milestones. **Do not implement the whole specification in one Codex task.**

> **Codex instructions:** Treat this Markdown file as the current product specification, but first inspect the actual Flutter repository. **Milestones 0 and 1 have been reported complete by the developer.** They implement an early *free, single-card pack* prototype; that behavior is an **existing implementation**, not the final economy. Do not claim any later milestone is complete without checking the code. **Do not change Flutter source code merely because this specification has changed.** When instructed to implement a milestone, modify only the necessary files, keep the project runnable, add appropriate tests, and stop after the requested milestone.

---

## 1. Vision, inspirations, and design decisions

**RareRoll** is an incremental tapping game about buying collectible card packs, opening them by tapping, collecting the resulting cards, and selling ordinary cards to pay for better packs and upgrades. A player starts with inexpensive packs and gradually earns enough to purchase more expensive packs that contain **more cards, better rarity chances, and more valuable collectibles**.

The pack itself is the tactile interaction. Opening a pack still takes taps or, later, auto-tapper progress. **Buying the pack is a separate and essential action.** All purchases join one paid pack queue in purchase order. Opening consumes one paid pack and automatically readies the next owned pack. This never purchases another pack automatically.

Rare, non-sellable **Helper Cards** can occasionally appear as *bonus* rewards. They grant persistent buffs such as improved tap strength, improved auto-tapper speed, or better card-sale proceeds. Players can buy ordinary upgrades and automation using coins; helper drops must **not** be the only way to automate the game.

### Inspiration map (mechanics, not assets)

| Reference | What to learn from it | What not to copy |
|---|---|---|
| **Scritchy Scratchy** | Distinct purchasable reward tiers, visible higher-priced options, anticipation before revealing rewards, earning toward the next tier, luck/automation later | Ticket artwork, UI layout, names, sound assets, exact odds, or its scratch-card interaction |
| **Balatro** | Retro/pixel-art mood, readable cards, lively tactile feedback, rarity celebration, strong visual hierarchy | Specific card illustrations, Jokers, fonts, logos, layout, shaders, animations, or branding |
| **Earth Inc.** (earlier reference) | Incremental pacing and upgrades as secondary inspiration | Continuous free-pack spawning, ore-style progression, or a pack becoming permanently available just because it is unlocked |

**Locked design choices for the next development steps:**

1. **Coins are money.** Ordinary cards can be sold for coins. Card ownership and coins are separate.
2. **Packs cost coins.** A pack must be purchased before it can be opened; each purchase buys **one opening**.
3. **No hard level-gating of pack tiers at launch.** Better packs are visible immediately and become purchasable when the player can **afford** them. Do not require arbitrary player levels or sequential tier-unlock achievements.
4. **Higher-tier packs are more rewarding**, not just harder. Initial design: more ordinary-card drops, higher-value card pools, better odds of rare drops, and potentially more tapping progress to open.
5. **Helper Cards are bonus buffs, not currency.** Never sell them; a bonus Helper must **not replace** the ordinary cards a paid pack promises.
6. **The player can choose what to buy.** Do not automatically replace their selected pack with the highest tier they can afford.
7. **Tap-to-open stays.** Do not turn RareRoll into a scratching-game clone.
8. **No real-money purchases or gambling/cash-out.** All spending and card values are fictional in-game coins.

### Previous school proposal

The project was initially titled **PackPop**. The game is now **RareRoll**, and this purchased-pack loop brings back the original idea of buying virtual packs using earned coins. The separate PixelPad drawing application is **out of scope**. RareRoll **does use pixel-art visuals**.

---

## 2. Canonical gameplay loop (new)

1. **Browse the Pack Shop.** Show every pack tier, its **coin price**, number-of-cards range, basic rarity preview, and required taps. Unaffordable packs are visible, with clear disabled purchase actions.
2. **Buy and queue packs.** Confirm available funds, deduct the price **exactly once per purchase**, and append one paid pack to the shared queue. If no pack is active, ready the first one immediately. Stay in the shop and allow further affordable purchases, including while another pack is active.
3. **Tap the current pack.** The player taps/clicks the pack or the fixed bottom **Tap Bar**. Only one pack receives progress at a time. Completing it automatically readies the next owned pack in purchase order with zero progress and no extra charge. There are no manual Open/Select pack buttons.
4. **Reveal rewards.** When progress reaches the pack's requirement, consume **one purchased pack**, determine how many ordinary cards it contains, roll their rarities, select original card definitions, award the cards, and show the reveal. Each ordinary card is eligible for collection or sale.
5. **Potential bonus.** Roll for a special Helper Card independently of ordinary-card rewards, only for pack tiers that allow Helpers. It is a rare, persistent, non-sellable buff.
6. **Sell ordinary cards.** The player keeps cards for their inventory/collection or sells copies to obtain coins. Discoveries remain recorded after sale.
7. **Keep tapping or buy more.** The next owned pack is ready automatically. When the stack is empty, the player can return to the shop or use **Buy Same Pack** (which still charges coins) if affordable. Repeat purchases use the last opened tier, or the last purchased tier before the first opening. They can buy an upgraded pack whenever they have enough money.
8. **Upgrade and automate later.** Spend extra coins on tap upgrades, luck improvements, and eventually auto-tappers, auto-sell, and optional auto-buy. Repeat.

**Critical differences from the current Milestone 1 prototype:**

- **Old prototype:** A free pack reappears automatically after every opening; each completion awards one card.
- **Target design:** A pack is **paid for before opening**; completion consumes the purchase; additional packs must be purchased. **Beginner packs** still give one ordinary card, but better tiers can give **multiple** ordinary cards per opening.
- **This is a requested design change, not a claim that the code has already been updated.** Migrate the existing tap/progress/reveal code during the next relevant milestone, without unnecessarily rebuilding the app.

### What happens with no active purchased pack?

While owned packs remain, the next pack becomes active automatically. The gameplay area shows one combined stack, its remaining count (including the active pack), the current tier, and the next tier. When empty, show a **Buy Pack** call to action, hide progress, and disable the Tap Bar. Tapping an empty stack **cannot generate a reward**.

### What happens after a pack opens?

Display the results and the **Buy Same Pack** / **Browse Packs** choices. Do **not** quietly generate a free replacement. A one-tap repeat purchase is fine **only if it clearly shows the price, checks affordability, and deducts the cost**. Automatic repeat purchasing must be a separate, explicit feature introduced later.

---

## 3. Pack Shop and progression (core revision)

### Initial pack tiers (proposed balance, not final)

| Pack tier | Cost per pack | Ordinary cards per opening | Base progress to open | Progression appeal |
|---|---:|---:|---:|---|
| **Beginner Pack** | **10** coins | **1** | **10** | Affordable starting point; guaranteed ordinary card |
| **Basic Pack** | **60** coins | **1–2** | **18** | Occasional second card, more valuable card pool |
| **Advanced Pack** | **300** coins | **2–3** | **30** | Stronger drop pool and more valuable rewards |
| **Premium Pack** | **1,500** coins | **3–4** | **50** | More multi-card rewards and improved rare odds |
| **Legendary Pack** | **7,500** coins | **4–5** | **80** | Higher-end collectible pool and rare-event anticipation |

**All numbers are tuning placeholders**. Keep prices, card-count rules, tap requirements, helper chances, art references, and rarity weights in centralized pack definitions. Design the catalog so future packs can be added **without rewriting the opening engine or UI**.

- No level requirement for buying a tier. Affordability controls whether **Buy** is enabled.
- A pack's price is **paid again every time** it is purchased. Purchasing the Legendary Pack does **not** unlock unlimited free Legendary openings.
- A pack's cost **does not decrease automatically** because the player owns high-tier cards; upgrades may affect costs only if an explicitly specified upgrade does so.
- Number of cards is an **inclusive range**; early implementation may sample uniformly. Later, use explicit configurable card-count weights if balancing requires it.
- The ordinary-card count is **guaranteed** per opening; a Helper is an extra reward and does not reduce that count.
- Do not use guaranteed Legendary cards merely because the pack is named “Legendary.” That name describes its **tier**, not a guaranteed rarity outcome.

### Suggested rarity chances *per ordinary card drawn*

These are **per-card** percentages, not per-pack percentages. Each column totals **100%**.

| Ordinary rarity | Beginner | Basic | Advanced | Premium | Legendary |
|---|---:|---:|---:|---:|---:|
| Common | 84% | 70% | 55% | 40% | 25% |
| Uncommon | 14% | 23% | 31% | 36% | 35% |
| Rare | 2% | 6% | 11% | 17% | 25% |
| Epic | 0% | 0.9% | 2.7% | 6% | 12% |
| Legendary | 0% | 0.1% | 0.3% | 1% | 3% |
| **Total** | **100%** | **100%** | **100%** | **100%** | **100%** |

- Roll the number of ordinary cards once per **purchased pack**. Then roll a rarity for **each card slot** using that pack's weights. Choose an eligible card from that pack's rarity pool.
- Card identities are original. The pool can be themed per tier. A rarity with a **nonzero** chance must have at least one valid card definition in that pack's pool.
- Display odds in a clear, accessible place (e.g., pack info), especially if implementing luck upgrades.
- Keep rarity selection deterministic under an injected/seeded random source for automated tests.

### Example additional Helper-card chances

**Separate independent bonus roll per pack:** Beginner 0%; Basic 0.2%; Advanced 0.5%; Premium 1%; Legendary 2%. An opening **always awards its normal ordinary cards** even if a Helper appears. Avoid the earlier approach where Helper Cards take the sole reward slot.

### Coin economy and anti-softlock design

**New-game starting balance: 30 coins**. A beginner pack costs 10 coins. For launch balance, **every Beginner Pack must give at least one ordinary card that can sell for at least 10 coins** (no guaranteed financial loss on the starting tier). A suggested baseline is Beginner/Common = **12 coins**, with higher-rarity beginner cards worth more. Use original per-card values defined in data. This is a safety rule, not a requirement that every expensive pack be profitable every time.

- **Never softlock a player with zero coins and no purchasable packs.** Preserve the guaranteed beginner break-even floor, and consider a clearly identified starter recovery mechanism if rebalance ever violates it. Do not silently give players unearned packs as the normal loop.
- Balance **expected sale proceeds**, pack prices, tap time, and upgrade costs together. Higher tiers should feel worthwhile **on average**, but they do not have to return the purchase price on every opening.
- The collection itself can motivate keeping cards; selling duplicates or all ordinary cards trades collection inventory for progression coins.
- In the early game, offer quick access to **Sell All** so a beginner can finance the next pack without navigating several screens.
- Coin changes must use a single validated transaction path. No negative prices, balances, card counts, or double-charged purchases.

### Shop UX

- Show all tiers in a clear list/grid; unaffordable options remain visible and display the missing coins.
- Pack tiles show **name, price, card-count range, taps to open, and a simple rarity hint**.
- **Buy** adds exactly one paid pack to the end of the queue and keeps the shop open. Display total owned quantities by tier in the shop, including the active pack. Purchases remain enabled while affordable and cannot replace an active pack or reset its progress. The first pack is readied automatically when the stack was empty.
- Retain the player's last selected tier for convenience, but do **not** pre-purchase it.
- After a reveal, expose **Buy Same Pack** and **Browse Packs** without obscuring the earned cards.
- A purchase transaction and its state change should be atomic and persistable.

---

## 4. Cards, inventory, collection, and currencies

### Selected economy

| Item | Source | Use | Sellable? |
|---|---|---|---|
| **Ordinary cards** | Purchased packs, with tier-specific pools | Keep for collection or sell for coins | **Yes** |
| **Coins** | Selling ordinary cards | Buy packs, tap upgrades, luck upgrades, and automation | N/A |
| **Helper Cards** | Rare bonus rolls from eligible purchased packs | Permanent buff or buff level | **No** |
| **Auto-tappers** | Coin-based upgrades | Add opening progress to an **active paid pack** | N/A |

### Ordinary-card rules

- Each unique ordinary card has a stable ID, name, rarity, visual/asset reference, fixed base sale value, and eligible pack pool(s). Prefer pack-themed definitions whose value remains consistent regardless of acquisition path.
- Aggregate inventory quantities by card ID; do not create unbounded objects for duplicates.
- **Collection index:** Record a card as discovered permanently, even after selling all copies. Undiscovered cards can appear as silhouettes.
- **Sell One / Sell All:** Validate quantities and calculate proceeds correctly. Sell All affects only eligible ordinary cards, never Helpers.
- Optional **favorite/lock** protection can prevent accidental sale after the selling system works.
- Card rewards should be granted once per paid pack opening. The reveal screen should support **multiple card reveals** (sequential or grouped), even though the Beginner Pack gives one card.
- The card collection is part of the identity of RareRoll. Players should be able to keep a card even if selling would be financially useful.

### Helper Cards: planned design

Helper Cards are separately awarded rare bonuses. Examples:

| Helper | Example persistent effect |
|---|---|
| Swift Hand | +25% manual tap progress at level 1 |
| Clockwork Owl | +25% auto-tapper speed at level 1 |
| Golden Dealer | +10% coins when selling ordinary cards at level 1 |
| Pack Whisperer | -10% required opening progress at level 1 |

- Helper effects stack only according to centralized caps/formulas.
- Duplicate Helper Cards can upgrade an existing Helper, not spawn unlimited untracked buffs.
- Helper drops never replace a paid pack's normal card rewards.
- Helper Cards are not sold, traded, consumed to purchase packs, or placed in Sell All.
- Implement Helper mechanics in a later milestone; **do not block the paid-pack loop on them**.

---

## 5. Tapping, upgrades, luck, and idle automation

### Manual opening

- The player may tap **only when a purchased pack is active**.
- Base manual progress is 1 point per tap. Active pack requirements depend on pack tier (Section 3).
- Progress persists during ordinary UI navigation. Do not reset a partly opened paid pack merely because the player visits the shop or collection.
- When progress completes, process **exactly one** purchased pack and award its full group of ordinary-card rewards; consume that pack.
- Unlike the retired free-pack loop, excess progress **cannot** create extra openings without extra paid packs. For now, cap or discard overflow after one completion; document this choice in the implementation.
- Any auto-tap update and manual taps must share the same opening/completion logic; prevent re-entrant opening and duplicate rewards.

### Planned coin upgrades (examples, adjust after economy testing)

| Upgrade | Example effect | Example initial cost | Timing |
|---|---|---:|---|
| **Tap Strength** | +1 base progress per manual tap per level | 30 coins | Early |
| **Luck** | Shift a small amount of rarity weight from Common toward higher rarities, staying normalized | 150 coins | After pack/card engine |
| **Auto-Tapper** | +0.5 opening progress points/sec per level | 200 coins | After manual economy |
| **Auto-Sell** | Optional toggle to sell eligible new ordinary-card rewards | 500 coins one-time | Later |
| **Auto-Buy** | Explicit opt-in to purchase the **selected tier** again, only when affordable | Proposed later unlock | Later |

**Important automation rule:** **An Auto-Tapper does not generate a free pack.** It works only on a purchased active pack. Continuous idle play is possible **later** when Auto-Buy and/or Auto-Sell are unlocked and enabled. If there is no active pack or not enough coins for Auto-Buy, automation pauses gracefully.

**Automated loop when enabled (future):** If no active pack and Auto-Buy is enabled, verify the selected tier is affordable, atomically deduct coins, activate one pack, apply elapsed-time progress, open/reward it once, optionally auto-sell ordinary cards, and repeat only while affordable and within a safe bounded processing loop. Never buy a pack unexpectedly just because the player navigated to a shop item. Do not silently switch to cheaper or more expensive packs.

**Performance and balance:** Use elapsed time (`deltaSeconds`) rather than frame counts, and cap or batch long automation catch-up to protect UI performance. **Offline earning while the application is closed is not in the initial scope.** Do not simulate unlimited offline income until its rules are explicitly designed.

### Optional formulas (examples, centrally configurable)

```text
manualTapPower     = (1 + tapStrengthLevel) * (1 + manualHelperBonus)
autoProgressPerSec = (0.5 * autoTapperLevel) * (1 + autoHelperBonus)
requiredProgress   = max(1, pack.baseProgress * (1 - requirementReductionBonus))
coinsFromSale      = floor(card.baseSaleValue * (1 + saleBonus))

canBuyPack(tier)    = coins >= tier.price
advancePaidQueue   = activePack == null AND pendingQueue is not empty
canTapPack          = activePack != null AND notRevealing
```

Luck upgrades should alter probability **weights** and preserve a normalized 100% distribution per eligible pack, not replace RNG with a guarantee of rare cards. Their exact formula is deferred until odds and the card pool are tested.

---

## 6. Art direction, Flutter rendering, and screens

### Original Balatro-inspired mood, not a clone

- Use a memorable **dark navy/ink** game palette, vivid rarity highlights, expressive pixel pack/card artwork, tactile reveal effects, and readable text.
- **Pixel art:** Pack art, card portraits, card back, rarity icons, currency icons, helper art, upgrade icons, simple particles.
- **Flutter UI:** Shop, navigation, prices, progress meters, dialogs, inventory grid, accessible labels, responsive controls.
- Suggested original palette (adjustable): ink `#10131E`, panel navy `#202638`, slate `#34425A`, off-white `#F4EAD5`, mint `#42D6BC`, coral `#F2766B`, gold `#F5C66B`.
- Give every rarity a label/icon as well as a color. Make important currency amounts and prices highly legible.
- Prefer transparent original PNG sprites with a consistent low-resolution design grid; `FilterQuality.none` and careful scaling can keep pixel art crisp. Use `BoxFit.contain` where appropriate.
- Use original placeholders until final artwork is ready. Do not introduce Flame merely to animate a tappable Flutter widget; add it only when complexity justifies it.
- Use a pixel-inspired font for larger headings if desired, and a conventional clear font for smaller text.
- Ensure visual effects do not obscure affordability, progress, or reward information. Consider reduced-motion settings later.

### Main gameplay screen (portrait-first)

1. **Top currency display:** Current coin balance and optionally total packs opened.
2. **Current-pack summary:** Name/tier, price already paid, number of cards expected, tap requirement.
3. **Center pack area:** Large, animated purchased pack when active; otherwise a clear **Buy Pack** prompt.
4. **Bottom Tap Bar:** A fixed, safe-area-aware bar containing taps/progress remaining and a large TAP button. It remains visible while the gameplay content scrolls and is disabled when no paid packs remain.
5. **Reveal area:** Show each ordinary-card reward, its rarity, estimated sale value, and any separate Helper bonus.
6. **Actions:** **Buy Same Pack** (paid), **Browse Packs**, **Sell All**, and later upgrade shortcuts.
7. **Navigation:** Gameplay, Pack Shop, Collection, Upgrades, Helpers; adapt to narrow phones and wider screens.

### Pack Shop (now a core screen)

- Visible Beginner, Basic, Advanced, Premium, and Legendary packs.
- Buy button with price, affordability state, and card-count range; visually communicate what makes better packs exciting.
- Selected/last-used tier is a UI convenience, not a free entitlement.
- Purchased packs join one shared queue in purchase order. Buying stays in the shop and readies the first pack only when none is active. **Go to packs** returns to gameplay; tapping can continue through the whole paid stack without selecting individual packs.

### Collection

- Responsive grid with original pixel-art card art, discovered silhouettes, owned count, rarity, price, and selling actions.
- Discovery history persists if all copies are sold. Helper Cards appear on a separate tab/panel and cannot be sold.

### Upgrades and Helpers

- Show current level, next benefit, price, and whether the purchase is affordable.
- Clearly explain automation stops when packs or coins run out.
- Auto-Sell and Auto-Buy must each show whether they're enabled and what they affect when available.

### Settings

- Sound/music toggles when audio is present, optional reduced-motion, and confirmation before clearing save data.

### Multi-platform expectations

- Keep **Android, iOS, Web, Windows, Linux** platform scaffolding from the already initialized Flutter repository.
- Mobile UX is portrait-first, not an instruction to force a narrow OS window on desktop. Constrain and center the main game UI on large viewports, and adapt shop/collection grids to width.
- Support touch and mouse/trackpad clicks. No HTML/CSS replacement or web-only implementation.

---

## 7. Flutter architecture, data, and persistence

### Lightweight MVVM + game services

Use a **lightweight, feature-first MVVM** approach, adapted to existing code. Avoid overengineering.

- **Models:** `PackTier`, `ActivePack`, `CardDefinition`, `CardRarity`, `PlayerState`, `UpgradeLevels`, `HelperDefinition`.
- **Views:** Flutter screens/widgets for Gameplay, Pack Shop, Reveal, Collection, Upgrades, Helpers, and Settings.
- **ViewModels:** Observable states/actions for shop purchase, selected pack, tap progress, card rewards, coin balance, selling, and upgrades. `ChangeNotifier` is adequate initially.
- **Game services / domain logic:** Pure Dart code for purchase transactions, pack resolution, rarity/card-count draws, inventory updates, sales, and calculations. Keep random source injectable for tests.
- **Persistence repository:** Versioned local save/load. `shared_preferences` with small JSON can work initially; use a more scalable store only if needed. Never put game state in browser `localStorage` manually.

A possible feature-first organization (adapt, don't blindly create unused folders):

```text
lib/
  main.dart
  app.dart
  core/
    theme/
    config/
      pack_catalog.dart         # Tier prices, count ranges, progress, rarity weights
      economy_config.dart       # Upgrade prices, balancing constants
    domain/
      game_rules.dart           # Pure logic, no widget code
  features/
    packs/
      models/                  # PackTier, ActivePack
      views/                   # Pack Shop, purchased pack area, reward reveal
      viewmodels/              # Purchase/open UI state
    cards/
      models/                  # CardDefinition, CardRarity
      data/                    # Original card pools
      views/                   # Collection, sale controls
    economy/
      models/                  # Player coins/upgrades
      viewmodels/              # Purchase/sell/upgrade actions
    automation/                # Later
    helpers/                   # Later
  data/
    save_repository.dart
assets/
  sprites/packs/
  sprites/cards/
  sprites/icons/
test/
  # Pure-rule tests and Flutter widget tests
```

### Example saved-state shape (future, adapt existing saveVersion)

```json
{
  "saveVersion": 2,
  "coins": 30,
  "selectedPackTierId": "beginner",
  "activePack": null,
  "pendingPackQueue": [],
  "packsOpenedByTier": {},
  "ordinaryInventory": {},
  "discoveredCards": {},
  "helpers": {},
  "upgrades": {
    "tapStrengthLevel": 0,
    "luckLevel": 0,
    "autoTapperLevel": 0,
    "autoSellUnlocked": false,
    "autoSellEnabled": false,
    "autoBuyUnlocked": false,
    "autoBuyEnabled": false
  },
  "lastSavedAt": null
}
```

If a purchased pack is active, persist a snapshot such as:

```json
"activePack": {
  "tierId": "basic",
  "progress": 7.5,
  "purchaseId": "unique-local-transaction-id"
}
```

**Only store player state**, not duplicated card definitions or the pack catalog. Treat a saved `purchaseId` as a consistency aid; a robust local save should never give the same reward twice. Use a versioned migration when changing from the old free-pack prototype to the paid-pack model. Do not wipe existing player progress without developer approval. Restore pending **purchased** packs and their progress after restart; do not charge again on restore.

**State consistency:** Purchase → deduct coins and append a paid pack to the queue together; ready its head if none is active. Opening → consume active pack, award the full rewards, update collection and advance the queue together. Advancing costs nothing and never carries excess progress into the next pack. Selling → decrement owned card quantities and credit coins together. Persist queue order and active progress when saving is implemented; consecutive same-tier purchases may be stored as counted batches. Avoid half-applied operations or duplicate rewards if the UI rebuilds or the app is interrupted. Debounce frequent saves but flush on important transactions when practical.

### Rules to test

- All tier rarity distributions total **100%**; all positive-probability rarities have eligible card definitions.
- Beginner price, first-boot funds, and minimum Beginner-card value cannot cause an immediate softlock.
- Purchase is rejected without enough coins; no balance or stored-count changes on rejection. An active pack does not block purchases.
- A successful purchase subtracts the pack price **exactly once** and appends one owned pack. Completion readies the next pack in purchase order without charging again. Each tap consumes at most one pack, resets progress for the next, and cannot replace or skip a partly opened pack.
- Opening without a purchased active pack gives **no** rewards; tapping cannot accidentally create a new free pack.
- Beginner awards exactly **1** ordinary card; all other tiers award an ordinary-card count in their configured inclusive ranges.
- A Helper is a separate optional bonus and does not replace ordinary cards.
- One purchased pack can be consumed **at most once**, even on rapid taps, animation callbacks, or simultaneous auto/manual ticks.
- Sell One/Sell All cannot sell a Helper, an unowned card, or a negative quantity; discovery remains after sale.
- No negative coins; no rounding bugs or exploitable buy/sell double counting.
- Purchased-pack progress survives navigation and restart after save/load is implemented.
- Auto-tappers pause if no paid active pack. Auto-Buy never purchases without funds/permission or silently changes tiers.
- Responsive layouts work on narrow Android portrait and wide desktop/web sizes without overflow.
- Run `flutter analyze` and relevant `flutter test` commands; explicitly report platform builds not actually tested.

---

## 8. MVP scope and deferred features

**Primary objective:** A fun, stable, paid-pack incremental loop. The shop is no longer an optional late-game feature. Complete it before adding an elaborate selection of Helper Cards or effects.

### Core MVP requirements

- [x] **Reported complete:** Milestone 0, Flutter foundation, pixel-inspired theme/layout, and initial pack visual.
- [x] **Reported complete:** Milestone 1, tap-to-open prototype with 10 progress and a single placeholder reward.
- [ ] **Not yet implemented/verified:** Purchase a Beginner Pack with coins; tapping uses only that paid pack; reward it once; sell a basic ordinary card and buy another pack.
- [ ] Tier catalog with **affordability-based** purchasing and five pack types; higher tiers drop variable numbers of cards.
- [ ] Randomized tier-specific rarity/card pools, ordinary inventory, and persistent discovery index.
- [ ] Upgradeable manual tap strength, coin economy balance, and visible selling actions.
- [ ] Auto-tapper for a purchased pack, with safe behavior when a pack is absent.
- [ ] At least two non-sellable Helper Card buffs and a local saved state when the core loop is stable.
- [ ] Consistent original pixel-art aesthetic with clear card/pack reveal and working UI on target devices.

### Good later additions (not prerequisites for the paid-pack loop)

- Luck upgrade and deeper balancing after rarity distributions are validated.
- Auto-Sell and explicit Auto-Buy for genuine unattended loops.
- More packs, themed pools, special pack modifiers, event rewards.
- Expanded original sprite sets, sounds, particles, reduced-motion options.
- Card favorites/locks, set completion rewards, statistics.
- Offline earnings with a defined cap and anti-exploit handling.
- Prestige/rebirth **only** if later playtesting suggests it adds meaning.

### Explicitly not in the initial game

- Multiplayer/card trading, online accounts, a server/database backend, crypto/NFTs, real-money pack sales, pay-to-win mechanics, or paid gambling.
- Direct copying of reference game UI/art, or a scratch-off gesture as the main input.

---

## 9. Acceptance scenarios for the updated direction

1. **New player:** Starts with **30 coins**, no active paid pack, a clearly visible Pack Shop, and an affordable **10-coin Beginner Pack**.
2. **First purchase:** Buying Beginner deducts 10 exactly once (balance 20), readies one Beginner Pack, and keeps the shop open. The player can buy two more before tapping (balance 0, total stack 3: one active and two queued).
3. **First opening:** With 1 progress/tap, exactly 10 taps on the pack or bottom Tap Bar consume the active pack and award **exactly one ordinary card**. The next already-paid pack becomes active at zero progress; stack count drops by one and coins do not change.
4. **Next opening or purchase:** Keep tapping through the purchased stack without an Open button. When it is empty the Tap Bar is disabled. **Buy Same Pack** charges for another pack; **Browse Packs** shows alternatives. No free or automatic purchase occurs.
5. **Sell and repeat:** Selling the Beginner ordinary card pays its configured sale value (at least 10), removes one inventory copy, and leaves its collection discovery intact.
6. **Affordability:** All five tiers are visible. A tier with price above the coin balance cannot be purchased and shows the remaining coins needed. When coins are sufficient, purchase works **without an additional unlock level**.
7. **Tier rewards:** A purchased Basic Pack gives 1–2 ordinary cards; Advanced 2–3; Premium 3–4; Legendary 4–5. Every card uses the appropriate tier's ordinary-rarity distribution.
8. **Helper bonus:** If a Helper drops from an eligible pack, it appears **in addition** to the promised number of ordinary cards, cannot be sold, and contributes its intended buff when Helpers are implemented.
9. **Tap upgrade:** Upgrading tap strength spends the required coins and reduces the number of manual taps needed to open the next paid pack.
10. **Auto-tapper:** It adds progress to the currently purchased pack, stops with no active paid pack, and never prints coins or generates packs out of nothing.
11. **Save/load:** Restoring a purchased partially opened pack does not charge a second time; restoring a previously opened pack does not repeat its reward.
12. **Multi-platform:** Tappable controls work with both touch and mouse; the mobile layout stays usable and the desktop/web layout does not stretch pixel-card art awkwardly.

---

## 10. Roadmap: one Codex milestone at a time

**The game's design can change; completed milestones must not be silently re-labeled as future work.** The developer has already finished the foundation and basic tapping prototype. The next meaningful slice is converting that prototype into a **paid-pack economy**.

| Milestone | Status | Scope | Exit criterion |
|---|---|---|---|
| **0. Flutter foundation** | **Developer reports complete** | App/theme, responsive view, visual placeholder | App starts with pack UI |
| **1. Tapping prototype** | **Developer reports complete** | Tap/progress → 1 placeholder card, free pack reset | 10 taps reveal one card in existing prototype |
| **2. Paid-pack vertical slice** | **Implemented and tested** | Add Pack Shop, coins (start at 30), Beginner Pack purchase (10 coins), paid active-pack state, prevent free respawns, simple ordinary card sale/quick repeat | **Buy → tap 10 times → receive a card → sell → buy again** works with no free packs |
| **3. Full pack catalog & cards** | **Implemented and tested (session-only)** | Basic through Legendary tiers, variable ordinary-card counts, weighted tier rarity/card pools, original card definitions, collection index | All five tiers work; tier ranges and odds pass tests |
| **4. Player upgrades** | **Implemented and tested (session-only)** | Tap Strength (+1 per level, cap 10; 30 coins initially, price doubles), recovery-fund protection; optional Luck deferred | Coins buy an upgrade, effect applies immediately to paid pack without resetting progress; overflow discarded |
| **5. Auto-tapping** | Planned | Auto-Tapper progress, safe pause without pack, unified completion | Auto-tapper opens **only paid packs** while app runs |
| **6. Persistent progression & Helpers** | Planned | Local versioned saving, safe load/migration, non-sellable Helper Card bonus rolls/effects | Coins, inventory, paid active pack, upgrades, Helpers survive restart |
| **7. Idle convenience & polish** | Planned | Auto-Sell, optional opt-in Auto-Buy for same tier, refined pixel assets/reveal animations, settings | Continuous loop is safe only when explicitly enabled and funded |
| **8. Balancing & release readiness** | Planned | Long-run economy simulation, UI/platform/device QA, edge cases, clean builds | No major known reward duplication, softlock, or data-loss bugs |

**Milestone 2 should not secretly implement every tier, all rarities, auto-tappers, Helpers, or persistence.** A simple Beginner loop that proves the shop-and-purchase rule is enough. Later milestones extend it.

### Codex workflow for each milestone

1. Read this file and inspect the existing repository, including how Milestones 0–1 were implemented.
2. Briefly explain the smallest changes needed for the named milestone, including any state-model migration.
3. Implement **only** that milestone, using the established lightweight MVVM architecture rather than rewriting the app.
4. Run appropriate `flutter analyze` / `flutter test` checks and test the affected flow where possible.
5. List files changed, tests run, features delivered, and deferred work. Be transparent about builds/platforms you did not test.
6. **Stop** and await an explicit instruction to continue to the next milestone.

### Suggested NEXT Codex prompt (Milestone 2)

> Read `RareRoll_Codex_Game_Spec.md` completely. Milestones 0 and 1 are already implemented in my existing Flutter project. **Implement Milestone 2 only** using the updated **Scritchy Scratchy-inspired purchase progression**. Keep my existing Flutter project/platforms, Balatro-inspired **original** pixel art, and lightweight MVVM structure. Add a basic Pack Shop, start a new save with 30 coins, allow purchase of the 10-coin Beginner Pack, make taps work only on this paid active pack, consume it after 10 base taps, reveal exactly one ordinary card, provide a simple sale action for coins, and allow a clearly priced paid repeat purchase. **Remove free auto-spawning behavior** without breaking the completed UI. Keep other tiers/weighted rarity/multi-card logic for Milestone 3 and automation/helpers for later. Add tests for affordability, charging once, no free packs, opening exactly once, and selling. Run analyzer/tests and stop after Milestone 2.

---

## 11. Other options considered and current status

| Earlier idea | Current decision | Rationale |
|---|---|---|
| Directly spend cards as currency | **Not selected** | A separate coin economy communicates pack prices and upgrades better |
| Rare Helper Cards are the only auto-tappers | **Not selected** | Automation should not depend on lucky drops |
| Permanently free pack that respawns after opening | **Retired** | Conflicts with the newly selected purchased-pack progression |
| Every pack drops exactly one card | **Retired as a universal rule** | Only Beginner guarantees one card; later tiers can drop more |
| All higher packs unlock at milestones/levels | **Not selected for initial design** | Better packs should be buyable as soon as the player earns enough coins |
| Scratch-to-reveal UI instead of tapping | **Not selected** | The main interaction remains tapping purchased packs |
| Offline auto-income and prestige | **Deferred** | First prove the purchased-pack economy is satisfying |

### Update note / change log

**v2.2:** All purchased packs now form one queue in purchase order. The first pack and each successor activate automatically, with one completion per tap and no progress carryover. Removed per-tier Open buttons and added a fixed bottom Tap Bar. Existing session stacks are retained; older stacks without an order use their tier insertion order.

**v2.1:** Player clarification replaces the single-purchase restriction with stacked unopened packs by tier. Shop purchases stay in the shop, remain available during an active opening, and charge once each. Players select owned packs and open them one at a time. Storage is session-only until Milestone 6.

**v2.0:** Replaced Earth Inc.-style free-pack progression with a **visible shop, paid pack consumption, affordable higher-tier choices**, and variable ordinary-card reward counts. Added pack-specific rarity tables, separate Helper bonus rolls, a no-softlock starting economy, one-active-pack rules, updated data/save requirements, acceptance tests, and a milestone plan recognizing **0 and 1 as completed prototypes**. No claim that these new mechanics are currently implemented in Flutter.

**Core product statement:** **RareRoll is a pixel-art Flutter idle card game where players buy packs with earned coins, tap to reveal collectible cards, sell cards to fund better packs, and eventually automate the paid pack-opening loop.**
