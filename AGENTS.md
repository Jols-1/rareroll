# RareRoll project guidance

- Keep communication short, clear, and practical. Prefer simple solutions and quality over quantity.
- Use the project-local skills in `.agents/skills/`. Ignore skills installed outside this project unless the user explicitly requests them or higher-priority instructions require them.
- Read the relevant local `SKILL.md` before applying a skill. Load only skills needed for the current task.
- Start with `HANDOVER.md` and `DEVELOPMENT_ROADMAP.md`. Phase 11 rebirth is deployed and its private APK was accepted on the owner's physical Android device. Phase 12 linear worlds are deployed (release 26 / draft 57), with private Android APK 1.0.0+7; see `docs/PHASE_12_IMPLEMENTATION_RESULTS.md`. Phase 12.5 Studio UX is implemented locally; see `docs/PHASE_12_5_IMPLEMENTATION_RESULTS.md`. Latest accepted refinements: `docs/PHASE_12_5F_IMPLEMENTATION_RESULTS.md`; Phase 12.5-F deployment is explicitly approved and pending verified hosting access. Published upgrade replacement/retirement and rollback-ambiguous provenance remain deferred; no migration is authorized. Reusable review: `admin/tests/studio-review.js` (`about:blank#interactions` selects desktop-only focused workflows; use targeted `only` checks for affected behavior). This session authorizes the 74-file admin deployment only; catalog publication remains prohibited. For Phase 11, see `docs/PHASE_11_IMPLEMENTATION_RESULTS.md` for save v7 and delivery. Use `docs/PHASE_10_IMPLEMENTATION_RESULTS.md` for frozen shop contracts and `docs/PHASE_8_IMPLEMENTATION_RESULTS.md` for the free-spawn rules. Inspect implementation before changing it; Phase 13 requires separate authorization. Further live changes require explicit authorization. Public APK downloads remain disabled.
- Keep the game in Flutter. The planned separate admin uses PHP and plain JavaScript; do not introduce React, TypeScript, or a PHP framework merely because a skill suggests one.
- Preserve the existing lightweight Flutter architecture. Do not add layers, packages, or tooling without a concrete need.
- Permanent platform direction: native mobile portrait only, Android first with practical iOS compatibility. Lock portrait orientation. Design for touch, thumb reach, safe areas, and different portrait phone sizes. Keep the pack at a fixed gameplay anchor across states. Do not build or optimize web, desktop, or landscape layouts; existing platform folders may remain.
- Default visual verification uses Android. When the user explicitly requests faster web previews, use Flutter Web strictly in phone-sized portrait viewports and avoid launching an emulator for that task. This changes the preview environment only; native mobile portrait remains the design target. Preserve model/controller gameplay and save behavior; UI animation is presentation only. Maintain the current MVC responsibilities without introducing a parallel architecture.
- For game UI work, follow `.agents/GAME_UI_GUIDANCE.md`. RareRoll is a portrait-first idle collectible-card game: prioritize its play scene, HUD, tactile controls, reveal choreography, and readable progression. Do not default to Material app layouts, dashboard panels, or marketing-page composition.
- Use local `flutter-animation`, `flutter-visual-effects`, `flutter-ui-design`, `flutter-ui-patterns`, and `flutter-performance` within the game-specific roles defined in that guide. Load only those relevant to the requested slice; use accessibility, responsive layout, device testing, and test skills as needed.
- Do not use `design-taste-frontend` or `web-design-guidelines` to direct the Flutter game. Keep web/admin skills scoped to an explicitly requested website or separate admin task. For admin screens, prioritize readable tables, usable forms, accessibility, and clear actions.
- Awesome Design MD lives in `.agents/design-references/awesome-design-md/`. It is optional inspiration, not RareRoll's approved design system. Do not copy brand identities or adopt a reference without considering the task.
- Validate game changes using relevant analysis, tests, and native mobile checks, or the explicitly requested phone-sized web preview workflow above. Installing skills alone does not install their runtime dependencies or authorize publishing, external messages, or unrelated changes.

## Repository navigation

- Game: `lib/features/pack_opening/` (models, controller in `view_models/`, views, services); shared theme in `lib/core/theme/`.
- Admin: authoritative `admin/` PHP/plain JavaScript; run/package instructions in `admin/README.md`. `admin-infinityfree/htdocs/` is generated; never edit it independently.
- Database: `supabase/migrations/` and `supabase/tests/`; preserve migration history. Read `supabase/README.md` before database work.
- Tests: `test/`; reusable developer tools: `tool/`. Keep tests even when older than the current phase.
- Active operations: `docs/`; historical reports: `docs/history/`; evidence: `docs/qa/`; cleanup manifests: `docs/maintenance/`. Historical plans are not current authorization.
- Do not recursively explore `.git/`, `.agents/`, `.tmp/`, `.playwright-cli/`, build trees or dependency caches unless the task specifically needs them. Load only relevant local skills.
- Preserve private configuration, verified backups, release APKs and uncommitted changes. Never publish, migrate live schemas or replace hosted code without explicit authorization.

## Exploration and housekeeping

- Start each task with the current `HANDOVER.md` and `DEVELOPMENT_ROADMAP.md`; use `PROJECT_FILE_INVENTORY.md` only for the compact folder map.
- Search tracked source first: `git ls-files` for paths and `git grep` for content; use scoped `rg` for relevant untracked source. Never run an unrestricted recursive scan during normal development.
- Do not recursively scan `.git/`, build outputs, caches, dependencies, archives, private storage, `.tmp/` or `.playwright-cli/` unless that exact area is required by the task. Metadata-only cleanup inventories are an explicit exception.
- Load only relevant local skill instructions and the specific resources needed. Read historical reports and QA evidence only to answer a concrete question.
- Keep logs bounded; reuse task evidence folders. Avoid duplicate screenshots, previews, full inventories and repetitive reports. Never print credentials or private session filenames.
- Use `node tool/workspace_cleanup.mjs` to preview safe generated-file cleanup; `--apply` preserves valuable outputs with SHA-256 before removal. Close builds/previews first. Unknown directories, browser state, private backups and historical previews require separate review.
- Archive restoration guidance is in `docs/maintenance/PHASE_10_5_CLEANUP.md`; exact locations and sensitive operational records stay private. Archive manifests preserve original paths and checksums. Never explore archive contents routinely or purge them without approval.

## Streamlined development workflow

- Verify the affected behavior with targeted analysis, reference checks and relevant regression tests. Reuse recorded results for unchanged code; repeat or broaden checks only after changes, failures or an unresolved risk invalidate that evidence. Documentation-only changes need content, link and diff checks, not game tests or builds.
- Reuse existing scripts and packaging workflows. Put useful repeatable developer automation in `tool/`; keep disposable probes private. Do not add dependencies or parallel tooling without a concrete need.
- Maintain one concise implementation report per phase and update the handover/roadmap when state changes. Record outcomes, important hashes and remaining limits; keep detailed operational records private. Avoid duplicate inventories and repeated audit reports.
- Keep QA artifacts minimal: reuse the phase evidence folder and retain only evidence needed to demonstrate a distinct behavior or failure. Prefer bounded assertions/logs over repeated screenshots; remove only task-created disposable fixtures after verification.
- Build private release APKs at agreed delivery milestones or when a native/signing change requires validation, not after routine iterations. Reuse verified artifacts for review and restart checks; preserve accepted APKs, signing material and required symbols by checksum. Public distribution still requires explicit approval.
- Efficiency never waives migration validation, fresh guards/revision checks, checksum-verified private deployment backups, immutable history, unpublished owner-edit preservation, save/catalog compatibility or security controls. Use isolated saves for destructive QA. Live migrations, hosting changes and publication still require explicit authorization; merge approval alone does not authorize deployment.
