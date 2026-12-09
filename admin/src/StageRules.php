<?php

declare(strict_types=1);

final class StageRules
{
    public const MAX_STAGE = 1000000;

    /** @param array<mixed,mixed> $catalog
     * @return list<string> */
    public static function errors(array $catalog): array
    {
        if (!array_key_exists('stages', $catalog)) return [];
        try { self::validate($catalog); return []; }
        catch (DomainException $error) { return ['Stages: ' . $error->getMessage()]; }
    }

    /** @param array<mixed,mixed> $catalog */
    private static function validate(array $catalog): void
    {
        $data = self::map($catalog['stages'] ?? null);
        self::keys($data, ['schemaVersion','ranges','packUnlocks','overrides','milestones']);
        if (($data['schemaVersion'] ?? null) !== 1) throw new DomainException('Unsupported schema version.');
        $packs = self::rows($catalog['packs'] ?? null, 100);
        $cards = self::rows($catalog['cards'] ?? null, 2000);
        $packIds = array_column($packs, 'id');
        $cardIds = array_column(array_filter($cards, static fn (array $c): bool => ($c['enabled'] ?? false) === true), 'id');
        $ranges = self::rows($data['ranges'] ?? null, 64);
        $next = 1; $boundaries = [1, self::MAX_STAGE];
        foreach ($ranges as $range) {
            self::keys($range, ['from','to','packs','durability','rewards','eligiblePacks','spawnWeights']);
            if (self::integer($range['from'] ?? null, 1, self::MAX_STAGE) !== $next) throw new DomainException('Ranges must be ordered and contiguous from 1.');
            $boundaries[] = $next;
            $next = self::integer($range['to'] ?? null, $next, self::MAX_STAGE) + 1;
            foreach (['packs' => 1000000, 'durability' => 1000, 'rewards' => 100] as $key => $limit) {
                $curve = self::map($range[$key] ?? null); self::keys($curve, ['base','growth','cap']);
                $base = self::number($curve['base'] ?? null, 1, $limit);
                self::number($curve['growth'] ?? null, 0, $limit);
                self::number($curve['cap'] ?? null, $base, $limit);
            }
        }
        if ($next !== self::MAX_STAGE + 1) throw new DomainException('Ranges must cover stages 1 through 1000000.');
        $unlocks = self::map($data['packUnlocks'] ?? []);
        foreach ($unlocks as $id => $unlock) {
            if (!in_array($id, $packIds, true)) throw new DomainException('Unknown pack unlock.');
            $boundaries[] = self::integer($unlock, 1, self::MAX_STAGE);
        }
        $overrides = self::rows($data['overrides'] ?? null, 256, true);
        $milestones = self::rows($data['milestones'] ?? null, 256, true);
        foreach ([$overrides, $milestones] as $list) {
            $seen = [];
            foreach ($list as $entry) {
                $stage = self::integer($entry['stage'] ?? null, 1, self::MAX_STAGE);
                if (in_array($stage, $seen, true)) throw new DomainException('Duplicate override or milestone stage.');
                $seen[] = $stage;
            }
        }
        foreach ($overrides as $override) {
            self::keys($override, ['stage','packsRequired','durability','rewards','eligiblePacks','spawnWeights']);
            $stage = self::integer($override['stage'] ?? null, 1, self::MAX_STAGE);
            $boundaries[] = $stage;
            if ($stage < self::MAX_STAGE) $boundaries[] = $stage + 1;
            if (array_key_exists('packsRequired', $override)) self::integer($override['packsRequired'], 1, 1000000);
            foreach (['durability' => 1000,'rewards' => 100] as $key => $max) if (array_key_exists($key, $override)) self::number($override[$key], 1, $max);
        }
        foreach ([...$ranges, ...$overrides] as $entry) {
            if (array_key_exists('eligiblePacks', $entry)) {
                $pool = $entry['eligiblePacks'];
                if (!is_array($pool) || !array_is_list($pool) || count($pool) < 1 || count($pool) > 100) throw new DomainException('Invalid eligible pack list.');
                $seen = [];
                foreach ($pool as $id) {
                    if (!is_string($id) || !in_array($id, $packIds, true) || in_array($id, $seen, true)) throw new DomainException('Unknown or duplicate eligible pack.');
                    $seen[] = $id;
                }
            }
            foreach (self::map($entry['spawnWeights'] ?? []) as $id => $value) {
                if (!in_array($id, $packIds, true)) throw new DomainException('Unknown spawn weight pack.');
                self::number($value, 0, 1000000);
            }
        }
        foreach ($milestones as $milestone) {
            self::keys($milestone, ['stage','coins','cards']);
            self::integer($milestone['coins'] ?? null, 0, 1000000000);
            foreach (self::map($milestone['cards'] ?? []) as $id => $count) {
                if (!in_array($id, $cardIds, true)) throw new DomainException('Milestones require an enabled ordinary card.');
                self::integer($count, 1, 100);
            }
        }
        foreach (array_unique($boundaries) as $stage) {
            $range = null;
            foreach ($ranges as $r) if ($stage >= $r['from'] && $stage <= $r['to']) { $range = $r; break; }
            if ($range === null) throw new DomainException('Uncovered stage.');
            $override = [];
            foreach ($overrides as $o) if ($o['stage'] === $stage) { $override = $o; break; }
            $eligible = $override['eligiblePacks'] ?? $range['eligiblePacks'] ?? null;
            $weights = [...self::map($range['spawnWeights'] ?? []), ...self::map($override['spawnWeights'] ?? [])];
            $positive = false;
            foreach ($packs as $pack) {
                $id = $pack['id'];
                if (!is_string($id)) throw new DomainException('Invalid pack ID.');
                $default = ['beginner'=>60,'basic'=>25,'advanced'=>10,'premium'=>4,'legendary'=>1][$id] ?? 1;
                if (($pack['spawnEnabled'] ?? true) === true && ($unlocks[$id] ?? 1) <= $stage && ($eligible === null || (is_array($eligible) && in_array($id, $eligible, true))) && ($weights[$id] ?? $pack['spawnWeight'] ?? $default) > 0) $positive = true;
            }
            if (!$positive) throw new DomainException("Stage $stage has no unlocked positive-weight pack.");
        }
    }

    /** Preserve empty JSON objects across PHP's associative-array decoding.
     * @param array<mixed,mixed> $catalog
     * @return array<mixed,mixed> */
    public static function transport(array $catalog): array
    {
        if(is_array($catalog['worlds']??null)&&is_array($catalog['worlds']['worlds']??null)) {
            foreach($catalog['worlds']['worlds'] as &$world)if(is_array($world)&&($world['spawnWeights']??null)===[])$world['spawnWeights']=new stdClass();unset($world);
        }
        if (!is_array($catalog['stages'] ?? null)) return $catalog;
        $data = $catalog['stages'];
        if (($data['packUnlocks'] ?? null) === []) $data['packUnlocks'] = new stdClass();
        foreach (['ranges','overrides','milestones'] as $key) {
            if (!is_array($data[$key] ?? null)) continue;
            foreach ($data[$key] as &$row) {
                if (!is_array($row)) continue;
                foreach (['spawnWeights','cards'] as $map) if (($row[$map] ?? null) === []) $row[$map] = new stdClass();
            }
            unset($row);
        }
        $catalog['stages'] = $data;
        return $catalog;
    }

    /** @return array<string,mixed> */
    private static function map(mixed $value): array
    {
        if ($value instanceof stdClass) $value = get_object_vars($value);
        if (!is_array($value)) throw new DomainException('Expected an object.');
        $map = [];
        foreach ($value as $key => $item) {
            if (!is_string($key)) throw new DomainException('Expected an object with named keys.');
            $map[$key] = $item;
        }
        return $map;
    }
    /** @return list<array<string,mixed>> */
    private static function rows(mixed $value, int $limit, bool $empty = false): array
    {
        if (!is_array($value) || !array_is_list($value) || count($value) > $limit || (!$empty && $value === [])) throw new DomainException('Invalid stage list.');
        return array_map(self::map(...), $value);
    }
    private static function integer(mixed $value, int $min, int $max): int
    {
        if (!is_int($value) || $value < $min || $value > $max) throw new DomainException('Invalid whole number.');
        return $value;
    }
    private static function number(mixed $value, float $min, float $max): float
    {
        if ((!is_int($value) && !is_float($value)) || !is_finite((float) $value) || $value < $min || $value > $max) throw new DomainException('Invalid scaling value.');
        return (float) $value;
    }
    /** @param array<string,mixed> $data
     * @param list<string> $allowed */
    private static function keys(array $data, array $allowed): void
    {
        if (array_diff(array_keys($data), $allowed) !== []) throw new DomainException('Unknown stage configuration field.');
    }
}
