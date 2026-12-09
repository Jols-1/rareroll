# Phase 12.5C: Desktop visual simplification

9 December 2026. Continues the local, uncommitted `phase12-5-studio` work. No live deployment/publication, database or gameplay changes, APK build, new dependency or Phase 13 work.

## Visual simplification

Shorter headings, hints and save notifications replace repeated explanatory paragraphs. Desktop numeric controls now fit their values; percentages, weights and counts no longer stretch across the page. IDs, names and genuine content notes have separate widths. Secondary identity, artwork, notes and ordering controls remain available behind concise sections; important units and scaling rules have tooltips. Summaries use at most two decimal places, with `<0.01` for tiny nonzero values. Editing and serialization retain full precision.

## Progression tuning

- **Worlds:** compact stage/HP/coin summaries, one tuning row per world, with packs and artwork/notes collapsed separately. Duplicate timeline text removed.
- **Stages:** compact curve table, two desktop tuning columns, shorter labels and closed override rows. Structured pools, weights and milestone rewards remain intact.
- **Upgrades:** inline unlock percentage, collapsible shops, cost/effect summary pills and small numeric fields. Identity, notes and secondary actions moved out of the main tuning row. Frozen-shop behavior is unchanged.
- **Rebirth:** six compact controls in one row, concise units and a small save area. Percentage/fraction conversion, limits and earned-bonus preservation are unchanged.

## Pack artwork

The project had no reusable pack-image files. Three small original SVG preview themes plus a neutral placeholder now give packs a visual identity in the list and create/edit dialogs. They live only under `admin/public/admin/assets/`; existing pack IDs select a provisional theme, while custom packs show **No artwork**. Failed previews fall back to the same neutral image. No catalog artwork field, upload workflow or game asset was added.

## Targeted verification

- **96 desktop browser checks passed, 0 failed**, including 12 route/layout combinations at **1600/1280px**. No mobile admin views were reviewed or optimized.
- Pack list/create/edit images, fallback handling, numeric sizing, overflow/clipping, 85-card bulk assignment, single-save 84-card pack creation, unsaved/conflict guards, native validation and unchanged-value saves for Worlds/Stages/Upgrades/Rebirth passed using isolated mock APIs. No owner catalog writes.
- **2 focused preview/formatting tests** and changed-module ESLint pass. Earlier phase results were reused. All six rendered workflow/page views were inspected; three representative images are retained below.
- Existing browser review tooling now accepts `desktopOnly: true`; its default cross-device mode is preserved for future authorized work. The local deployment copy is **70 files**, generated/verified only through `admin/bin/package.py`.

[Desktop results](qa/phase12-5c/review.json) · [Packs](qa/phase12-5c/packs-desktop.png) · [Pack editor](qa/phase12-5c/pack-editor-desktop.png) · [Upgrades](qa/phase12-5c/upgrades-desktop.png)

## Remaining rough edges

Preview themes are intentionally temporary and shared across some starter packs; custom pack artwork authoring remains outside the existing catalog contract. Large progression catalogs still require opening individual tuning sections. The simulator's earlier estimate assumptions remain unchanged. Mobile behavior was not reviewed in this phase. Live deployment still requires separate approval; the existing manual Studio server on port 8090 remains available for owner review.
