# RareRoll project guidance

- Keep communication short, clear, and practical. Prefer simple solutions and quality over quantity.
- Use the project-local skills in `.agents/skills/`. Ignore skills installed outside this project unless the user explicitly requests them or higher-priority instructions require them.
- Read the relevant local `SKILL.md` before applying a skill. Load only skills needed for the current task.
- Follow `RareRoll_Codex_Game_Spec (2).md` for game rules. Inspect the existing implementation before changing it; work on the requested milestone only.
- Keep the game in Flutter. The planned separate admin uses PHP and plain JavaScript; do not introduce React, TypeScript, or a PHP framework merely because a skill suggests one.
- Preserve the existing lightweight Flutter architecture. Do not add layers, packages, or tooling without a concrete need.
- Taste provides visual guidance. For admin screens, prioritize readable tables, usable forms, accessibility, and clear actions; do not impose marketing-page heroes, full-screen sections, or decorative motion on administration workflows.
- Awesome Design MD lives in `.agents/design-references/awesome-design-md/`. It is optional inspiration, not RareRoll's approved design system. Do not copy brand identities or adopt a reference without considering the task.
- Validate affected behavior using relevant analysis, tests, and browser checks. Installing skills alone does not install their runtime dependencies or authorize publishing, external messages, or unrelated changes.
