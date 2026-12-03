# Phase 8 implementation decisions

The Phase 8 user brief supersedes the old paid-loop game specification. Phase 7 presentation work is deferred where the loop changes it.

## Deterministic save migration (before implementation)

- Keep the existing save key; bump its envelope to version 4. Keep coins, inventory, discoveries, upgrades, helpers, automation settings and preferences unchanged.
- Restore an existing active pack and its progress against its exact saved catalog. Consume the purchased FIFO queue before any random free pack. Never charge again, refund or convert paid packs, or re-roll their rewards on restore.
- Retain obsolete Auto Buy ownership and settings as legacy save data; retire its purchasing behavior and controls. No refund is invented, and no further coins are spent.
- Rewards remain a single model transaction. A bounded controller-owned opening interval blocks both manual and automated progress, then advances the same queue/spawn path. Animation callbacks never grant rewards or write saves. Unsold inventory does not gate spawning.
- Save the committed result during the interval. On cold restore, skip the transient presentation and ready the next pack; do not repeat the committed rewards. Missing historical configuration keeps the existing save-blocked recovery behavior.

## Catalog compatibility

Use additive V1 pack fields `spawnEnabled` (boolean) and `spawnWeight` (finite number, 0–1,000,000). Absent fields on historical releases use enabled=true and provisional weights beginner=60, basic=25, advanced=10, premium=4, legendary=1 (unknown IDs=1). Disabled and zero-weight packs cannot spawn. Normalize eligible weights locally; card rarity odds remain independent.

Retain hidden legacy positive prices and V1 recovery rules in published payloads so existing APKs can safely use their paid loop. The new admin cannot edit prices. Published disabled spawn packs remain in the catalog for older clients and saved assets. Preserve all release rows and artwork bindings. No endpoint replacement, destructive schema edit, live publication or hosted deployment is authorized by implementation alone.

Prepare an additive migration that validates/preserves spawn fields through the existing authenticated publishing and rollback functions. Old releases remain valid rollback targets with deterministic default weights. Do not rewrite drafts or historical releases during migration. Apply/deploy only after explicit approval.
