# RareRoll

Portrait-first Flutter idle collectible-card game, Android first with practical iOS compatibility. Start with [the handover](HANDOVER.md), [roadmap](DEVELOPMENT_ROADMAP.md) and [project guidance](AGENTS.md). [Phase 12 linear worlds](docs/PHASE_12_IMPLEMENTATION_RESULTS.md) and Phase 11 rebirth are deployed (catalog release 26 / draft 57); private Android APK 1.0.0+7 uses save v8. Public APK downloads remain disabled.

## Play and compatibility

Tap packs or the bottom Tap Bar to reveal collectible cards. Free packs spawn using published weights; stage progression changes eligible packs and rewards. Sell ordinary cards, collect persistent Helper buffs and buy configurable upgrades. Auto-Sell and independent Auto Tappers run in the foreground. Closed-app time is not simulated.

Local save **v8** retains lifetime world discoveries and the earned rebirth-bonus ledger alongside historical paid-pack FIFO/progress, cards, discoveries, helpers, upgrades and preferences. Rewards commit once. Unlocked shop offers keep their original contract; CMS edits apply to future unlocks. Missing historical catalogs or unreadable/newer saves pause writing without overwriting player data. Private Phase 11 Android APK 1.0.0+6 uses v7; the preserved Phase 10 APK uses v6.

[Phase 11 rebirth](docs/PHASE_11_IMPLEMENTATION_RESULTS.md) resets run progress after confirmation at Stage 50, then 25 additional stages per prior rebirth. It preserves lifetime discoveries/statistics, preferences and Special Card ownership at Level 1, awarding additive permanent bonuses. Linear worlds advance at Stages 1/25/50. Enemy Types and Boss Packs, Power Progression and Economy Tuning, and advanced offline progression follow in the roadmap; Phase 13 is not started.

The game restores locally and synchronizes published catalogs/artwork directly from Supabase HTTPS. Verified native caches support offline play. Published IDs, migrations, old save formats and regression tests remain protected.

## Development

Game: `lib/features/pack_opening/`, shared theme: `lib/core/theme/`, bundled artwork/audio: `assets/`, regression tests: `test/`. Preserve lightweight MVC and portrait touch layouts. Default verification uses Android; use phone-sized web previews only when explicitly requested.

```powershell
flutter pub get
flutter run -d YOUR_ANDROID_DEVICE
flutter analyze --no-pub
flutter test --no-pub
```

No PHP server is needed for normal Flutter runs. `CATALOG_URL` and `SUPABASE_PUBLISHABLE_KEY` are explicit development overrides; never embed private credentials. The separate admin uses PHP/plain JavaScript: [setup, tests and packaging](admin/README.md). Database work follows [the migration workflow](supabase/README.md). No live deployment is implied by local commands.

## Maintenance and references

[Compact workspace map](PROJECT_FILE_INVENTORY.md), [Phase 10.5 cleanup](docs/maintenance/PHASE_10_5_CLEANUP.md), [release readiness](docs/RELEASE_READINESS.md). `node tool/workspace_cleanup.mjs` defaults to dry-run; `--apply` removes only explicit generated files after protecting valuable outputs. Close builds/previews first. Private backups and historical archives require separate approval.

[Phase 8](docs/PHASE_8_IMPLEMENTATION_RESULTS.md), [Phase 8.5](docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md), [Phase 9](docs/PHASE_9_IMPLEMENTATION_RESULTS.md) and [Phase 10](docs/PHASE_10_IMPLEMENTATION_RESULTS.md) reports remain active references. [Historical reports](docs/history/README.md) preserve earlier design/implementation decisions; [QA evidence](docs/qa/) remains available on demand.

`admin/` is authoritative; never edit generated `admin-infinityfree/htdocs/` independently. Preserve private configuration, release APKs, signing material, verified backups and uncommitted changes. Public downloads remain disabled.
