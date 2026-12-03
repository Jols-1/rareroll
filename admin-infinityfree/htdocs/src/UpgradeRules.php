<?php

declare(strict_types=1);

final class UpgradeRules
{
    private const MAX_MONEY = 9007199254740991;
    private const TYPES = ['tapFlat','tapPercent','criticalChance','criticalBonus','autoTapper','autoPercent'];

    /** @param array<mixed,mixed> $catalog
     * @return list<string> */
    public static function errors(array $catalog): array
    {
        if (!array_key_exists('upgrades', $catalog)) return [];
        try { self::validate($catalog['upgrades']); return []; }
        catch (DomainException $error) { return ['Upgrades: ' . $error->getMessage()]; }
    }

    /** IDs, effect meanings and ownership stay stable. Unlocked clients freeze all values.
     * @param array<mixed,mixed> $next
     * @param array<mixed,mixed>|null $previous
     * @return list<string> */
    public static function compatibility(array $next, ?array $previous): array
    {
        if (!is_array($previous['upgrades'] ?? null)) return [];
        if (!is_array($next['upgrades'] ?? null)) return ['Keep existing upgrade definitions; use historical rollback for recovery.'];
        $old = $previous['upgrades']; $new = $next['upgrades'];
        if (!is_array($old['shops'] ?? null) || !is_array($new['shops'] ?? null) || !is_array($old['definitions'] ?? null) || !is_array($new['definitions'] ?? null)) return ['Invalid upgrade compatibility input.'];
        $nextShops = array_column($new['shops'], null, 'id');
        $nextDefinitions = array_column($new['definitions'], null, 'id');
        foreach ($old['shops'] as $shop) {
            if (!is_array($shop) || !is_string($shop['id'] ?? null) || !is_array($shop['upgrades'] ?? null)) return ['Invalid previous shop.'];
            $current = $nextShops[$shop['id']] ?? null;
            if (!is_array($current) || !is_array($current['upgrades'] ?? null)) return ['Keep existing shops and upgrade ownership.'];
            foreach ($shop['upgrades'] as $upgrade) if (!is_string($upgrade) || !in_array($upgrade, $current['upgrades'], true)) return ['Keep existing shops and upgrade ownership.'];
        }
        foreach ($old['definitions'] as $definition) {
            if (!is_array($definition) || !is_string($definition['id'] ?? null)) return ['Invalid previous upgrade.'];
            $current = $nextDefinitions[$definition['id']] ?? null;
            if (!is_array($current) || ($current['type'] ?? null) !== ($definition['type'] ?? null)) return ['Keep existing upgrade IDs and effect types.'];
        }
        return [];
    }

    private static function validate(mixed $raw): void
    {
        $data = self::map($raw); self::keys($data, ['schemaVersion','completionPercent','shops','definitions']);
        if (($data['schemaVersion'] ?? null) !== 1) throw new DomainException('Unsupported schema.');
        $percent = self::integer($data['completionPercent'] ?? null, 1, 100);
        $definitions = []; $costs = [];
        foreach (self::rows($data['definitions'] ?? null, 128) as $definition) {
            self::keys($definition, ['id','name','description','type','maxLevel','baseCost','costGrowth','powerPerLevel','intervalMs']);
            $id = self::id($definition['id'] ?? null);
            if (isset($definitions[$id])) throw new DomainException('Duplicate upgrade ID.');
            self::text($definition['name'] ?? null, 80); self::text($definition['description'] ?? null, 300, true);
            $type = $definition['type'] ?? null;
            if (!in_array($type, self::TYPES, true)) throw new DomainException('Unsupported effect type.');
            $max = self::integer($definition['maxLevel'] ?? null, 1, 1000);
            $cost = self::integer($definition['baseCost'] ?? null, 1, 1000000000);
            $growth = self::number($definition['costGrowth'] ?? null, 1, 10);
            self::number($definition['powerPerLevel'] ?? null, .000001, 1000000);
            if ($type === 'autoTapper') self::integer($definition['intervalMs'] ?? null, 50, 60000);
            elseif (array_key_exists('intervalMs', $definition)) throw new DomainException('Intervals require an Auto Tapper.');
            $total = 0;
            for ($level = 0; $level < $max; $level++) {
                if ($cost > self::MAX_MONEY - $total) throw new DomainException('Maximum level is not numerically affordable.');
                $total += $cost;
                $cost = $cost > self::MAX_MONEY / $growth ? self::MAX_MONEY + 1 : (int) ceil($cost * $growth);
            }
            $definitions[$id] = $definition; $costs[$id] = $total;
        }
        $shopIds = []; $used = [];
        foreach (self::rows($data['shops'] ?? null, 32) as $shop) {
            self::keys($shop, ['id','name','description','completionPercent','upgrades']);
            $id = self::id($shop['id'] ?? null); if (isset($shopIds[$id])) throw new DomainException('Duplicate shop ID.'); $shopIds[$id] = true;
            self::text($shop['name'] ?? null, 80); self::text($shop['description'] ?? null, 300, true);
            $completion = self::integer($shop['completionPercent'] ?? $percent, 1, 100);
            $ids = $shop['upgrades'] ?? null;
            if (!is_array($ids) || !array_is_list($ids) || count($ids) < 1 || count($ids) > 32) throw new DomainException('A shop needs 1 to 32 upgrades.');
            $options = [];
            foreach ($ids as $key) {
                if (!is_string($key) || !isset($definitions[$key]) || isset($used[$key])) throw new DomainException('Each upgrade belongs to exactly one shop.');
                $used[$key] = true; $options[] = $costs[$key];
            }
            sort($options); $required = (int) ceil(count($ids) * $completion / 100); $budget = 0;
            foreach (array_slice($options, 0, $required) as $cost) {
                if ($cost > 1000000000000 - $budget) throw new DomainException('Shop unlock path exceeds the provisional one-trillion-coin budget.');
                $budget += $cost;
            }
        }
        if (count($used) !== count($definitions)) throw new DomainException('Every definition needs a shop.');
    }
    /** @return array<string,mixed> */
    private static function map(mixed $value): array
    {
        if (!is_array($value)) throw new DomainException('Expected an object.');
        $result = []; foreach ($value as $key => $item) { if (!is_string($key)) throw new DomainException('Expected named keys.'); $result[$key] = $item; } return $result;
    }
    /** @return list<array<string,mixed>> */
    private static function rows(mixed $value, int $max): array
    {
        if (!is_array($value) || !array_is_list($value) || count($value) < 1 || count($value) > $max) throw new DomainException('Invalid upgrade list.');
        return array_map(self::map(...), $value);
    }
    /** @param array<string,mixed> $value
     * @param list<string> $allowed */
    private static function keys(array $value, array $allowed): void { if (array_diff(array_keys($value), $allowed) !== []) throw new DomainException('Unknown upgrade field.'); }
    private static function integer(mixed $value, int $min, int $max): int { if (!is_int($value) || $value < $min || $value > $max) throw new DomainException('Invalid upgrade integer.'); return $value; }
    private static function number(mixed $value, float $min, float $max): float { if (!(is_int($value) || is_float($value)) || !is_finite((float) $value) || $value < $min || $value > $max) throw new DomainException('Invalid upgrade number.'); return (float) $value; }
    private static function id(mixed $value): string { if (!is_string($value) || !preg_match('/^[a-z][a-z0-9_]{0,63}$/D', $value)) throw new DomainException('Invalid stable upgrade ID.'); return $value; }
    private static function text(mixed $value, int $max, bool $empty = false): void { if (!is_string($value) || strlen($value) > $max || (!$empty && trim($value) === '') || preg_match('/[\x00-\x08\x0b\x0c\x0e-\x1f]/', $value)) throw new DomainException('Invalid upgrade text.'); }
}
