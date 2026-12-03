# Collector's desk redesign

Implemented the approved UI plan using the project-local Taste, responsive Flutter layout, widget testing, static analysis and Playwright skills. Taste supplied visual guidance; its HTML/CSS marketing-site recipes and website gates do not apply to the native Flutter widget tree.

## What changed

- A shared ink, paper, mint and gold theme with consistent surfaces, readable headings, button sizes and spacing.
- A responsive Packs desk: pack and rewards side by side on wide screens, side navigation on desktop, and the fixed Tap Bar on every screen size.
- Five distinct original wrapper symbols, foil seams, tier marks, press feedback and a seam that opens with actual pack progress. Reveals use the same short motion and respect device/in-game reduced motion.
- Quick selling beside the coin balance; individual sales remain available. The empty desk has a working shop action and priced repeat purchases.
- Shop tiles show tier artwork, price, guaranteed card-count range, base taps, odds, owned count and missing coins. Buying still charges once and leaves the shop open.
- A lazy collection grid with All/Owned/Discovered filters. A card detail sheet shows illustration, description, copies and the effective sale price. Selling the final copy keeps the discovery.
- Upgrade panels show current effects, costs, caps and recovery-fund restrictions. Helpers have a compact bonus summary and level cards.
- A simpler menu and Settings layout. Catalog diagnostics live in Settings; save failures stay visible. Reset still requires confirmation.
- An original SVG browser icon and matching web install colors. Native launcher/store artwork and production signing remain separate release packaging work.

The inspiration is tactile pack interaction and clear incremental progress. The artwork, copy and layouts are original. No game rules, odds, prices, card IDs, save schema or dependencies changed during the redesign.

## Verification

- All 99 Flutter tests pass, including the existing paid purchase, FIFO queue, reward, automation, persistence and long-run economy checks.
- New widget tests visit every destination at 320 × 568 and 768 × 1024 with 200% text, 390 × 844 and 844 × 390 with normal text, and 1440 × 900 with 200% text. They verify navigation preserves paid pack progress and balance.
- New interaction tests sell both copies from a collection detail, verify the discovery remains, and finance a paid pack using the desk's quick sale.
- The existing collection test now scrolls to lazy grid content and checks the Discovered filter after sale.
- `flutter analyze`: no issues. The final full suite passes all 99 tests after the layout/accessibility adjustments.
- `flutter build web --release --no-wasm-dry-run` and `flutter build apk --release`: passed. The Android artifact is `build/app/outputs/flutter-apk/app-release.apk` (48.6 MB as reported by Flutter).
- Release Chrome browser: three paid purchases, overspending rejection, FIFO completion, partial progress through refresh, sold-out detail actions disabled, retained discoveries after selling the last copy, quick sale, paid repeat, reduced-motion persistence and cancelled reset all checked.
- Browser screenshots and navigation cover all five destinations at 320 × 568, 390 × 844, 768 × 1024, 844 × 390 and 1440 × 900. Screenshots were inspected on phone, landscape and desktop. Card heights increase for enlarged text; the collection progress label is accessible.
- The final refreshed release preserves the observed 48-coin balance and 3/10 paid progress without replaying purchases or rewards. Browser interaction checks report zero runtime or console errors on the release build.
- Development hot restarts successfully applied the changes. The JavaScript/CanvasKit web build was checked; Wasm output was not built.

For a local preview, serve `build/web` over HTTP. In this session it is available at `http://127.0.0.1:8188/`. To start it again: `python -m http.server 8188 --bind 127.0.0.1 --directory build/web`.

Physical-device QA, Windows symlink support and production application identity/signing still have the limits recorded in [RELEASE_READINESS.md](../RELEASE_READINESS.md). This task does not publish the game or replace the owner's existing save.
