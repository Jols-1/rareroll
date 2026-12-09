<?php

declare(strict_types=1);

require_once __DIR__ . '/StageRules.php';
require_once __DIR__ . '/UpgradeRules.php';
require_once __DIR__ . '/PrestigeRules.php';
require_once __DIR__ . '/WorldRules.php';

/**
 * @phpstan-type Rarity array{id: string, name: string, color: string}
 * @phpstan-type Card array{id: string, name: string, rarity: string, saleValue: int, description: string, art: string, packs: list<string>, enabled: bool}
 * @phpstan-type Pack array{id: string, name: string, price: int, minCards: int, maxCards: int, tapsRequired: int, odds: array<string, int|float>, spawnEnabled?: bool, spawnWeight?: int|float}
 * @phpstan-type Data array{schemaVersion: int, startingCoins: int, rarities: list<Rarity>, cards: list<Card>, packs: list<Pack>, upgrades?: array<string, mixed>}
 */
final class Catalog
{
    /** @return array<string, mixed> */
    public static function seed(): array
    {
        $rarities = [];
        foreach ([['common', 'Common', '#69766a'], ['uncommon', 'Uncommon', '#36815c'], ['rare', 'Rare', '#3778bd'], ['epic', 'Epic', '#b05286'], ['legendary', 'Legendary', '#b47c20']] as [$id, $name, $color]) {
            $rarities[] = compact('id', 'name', 'color');
        }
        $packs = [];
        foreach ([
            ['beginner', 'Beginner Pack', 10, 1, 1, 10, [84, 14, 2, 0, 0]],
            ['basic', 'Basic Pack', 60, 1, 2, 18, [70, 23, 6, 0.9, 0.1]],
            ['advanced', 'Advanced Pack', 300, 2, 3, 30, [55, 31, 11, 2.7, 0.3]],
            ['premium', 'Premium Pack', 1500, 3, 4, 50, [40, 36, 17, 6, 1]],
            ['legendary', 'Legendary Pack', 7500, 4, 5, 80, [25, 35, 25, 12, 3]],
        ] as [$id, $name, $price, $minCards, $maxCards, $tapsRequired, $weights]) {
            $odds = array_combine(array_column($rarities, 'id'), $weights);
            $packs[] = compact('id', 'name', 'price', 'minCards', 'maxCards', 'tapsRequired', 'odds');
        }
        $cards = [];
        foreach ([
            ['pocket_sprout', 'Pocket Sprout', 'common', 12, 'A tiny start. A stubborn little spark of life.', 'sprout'],
            ['moon_fragment', 'Moon Fragment', 'common', 14, 'A piece of midnight, small enough to keep.', 'moon'],
            ['sleepy_ember', 'Sleepy Ember', 'common', 16, 'Still warm from a long-forgotten campfire.', 'ember'],
            ['moss_guardian', 'Moss Guardian', 'uncommon', 30, 'The quiet keeper of a forgotten grove.', 'grove'],
            ['tidal_compass', 'Tidal Compass', 'rare', 120, 'Always points toward an undiscovered shore.', 'compass'],
            ['sunken_crown', 'Sunken Crown', 'epic', 600, 'A kingdom remembered by the tide.', 'crown'],
            ['solar_relic', 'Solar Relic', 'legendary', 3000, 'A little daylight from another world.', 'sun'],
        ] as [$id, $name, $rarity, $saleValue, $description, $art]) {
            $cards[] = compact('id', 'name', 'rarity', 'saleValue', 'description') + [
                'art' => '/assets/' . $art . '.svg', 'packs' => array_column($packs, 'id'), 'enabled' => true,
            ];
        }
        return ['schemaVersion' => 1, 'startingCoins' => 30, 'rarities' => $rarities, 'packs' => $packs, 'cards' => $cards];
    }

    /** Validate untrusted JSON before persistence; publishing adds cross-catalog rules.
     * @param array<mixed, mixed> $data
     * @return list<string>
     */
    public static function errors(array $data, bool $publishing = false, bool $requireLocalArt = true): array
    {
        $errors = [];
        if (($data['schemaVersion'] ?? null) !== 1) {
            $errors[] = 'Unsupported catalog schema.';
        }
        if (!self::integer($data['startingCoins'] ?? null, 0, 1000000000)) {
            $errors[] = 'Starting coins must be a whole number between 0 and 1 billion.';
        }
        foreach (['rarities' => 20, 'packs' => 100, 'cards' => 2000] as $key => $limit) {
            if (!isset($data[$key]) || !is_array($data[$key]) || !array_is_list($data[$key]) || count($data[$key]) < 1 || count($data[$key]) > $limit) {
                return ["$key must contain between 1 and $limit entries."];
            }
            $ids = [];
            foreach ($data[$key] as $entry) {
                if (!is_array($entry) || !is_string($entry['id'] ?? null) || !preg_match('/^[a-z][a-z0-9_]{0,63}$/D', $entry['id'])) {
                    return ["Invalid ID in $key. Use lowercase letters, numbers, and underscores."];
                }
                if (in_array($entry['id'], $ids, true)) {
                    $errors[] = "Duplicate ID: {$entry['id']}.";
                }
                $ids[] = $entry['id'];
                if (!is_string($entry['name'] ?? null) || trim($entry['name']) === '' || strlen($entry['name']) > 100) {
                    $errors[] = "{$entry['id']}: name must contain 1–100 characters.";
                }
            }
        }
        $rarityIds = array_column($data['rarities'], 'id');
        $packIds = array_column($data['packs'], 'id');
        foreach ($data['rarities'] as $rarity) {
            if (!is_string($rarity['color'] ?? null) || !preg_match('/^#[0-9a-fA-F]{6}$/D', $rarity['color'])) {
                $errors[] = "{$rarity['id']}: choose a valid color.";
            }
        }
        foreach ($data['cards'] as $card) {
            $id = $card['id'];
            if (!in_array($card['rarity'] ?? null, $rarityIds, true)) {
                $errors[] = "$id: rarity does not exist.";
            }
            if (!self::integer($card['saleValue'] ?? null, 0, 1000000000) || !is_bool($card['enabled'] ?? null)) {
                $errors[] = "$id: invalid sale value or enabled status.";
            }
            if (!is_string($card['description'] ?? null) || strlen($card['description']) > 1000) {
                $errors[] = "$id: description must be at most 1,000 characters.";
            }
            if (!is_array($card['packs'] ?? null) || !array_is_list($card['packs']) || array_filter($card['packs'], fn ($p) => !is_string($p) || !in_array($p, $packIds, true))) {
                $errors[] = "$id: select valid pack pools.";
            }
            $art = $card['art'] ?? null;
            if (!is_string($art) || !preg_match('~^(?:/assets/(?:sprout|moon|ember|grove|compass|crown|sun)\.svg|/art\.php\?id=[a-f0-9]{32}\.(?:png|jpg|webp))$~D', $art)) {
                $errors[] = "$id: choose a supported image.";
            } elseif ($requireLocalArt && str_starts_with($art, '/art.php?id=') && !is_file(dirname(__DIR__) . '/storage/uploads/' . substr($art, 12))) {
                $errors[] = "$id: uploaded image is missing.";
            }
        }
        foreach ($data['packs'] as $pack) {
            $id = $pack['id'];
            if (array_key_exists('spawnEnabled', $pack) && !is_bool($pack['spawnEnabled'])) {
                $errors[] = "$id: invalid spawn status.";
            }
            if (array_key_exists('spawnWeight', $pack) &&
                (!(is_int($pack['spawnWeight']) || is_float($pack['spawnWeight'])) ||
                 !is_finite((float) $pack['spawnWeight']) || $pack['spawnWeight'] < 0 || $pack['spawnWeight'] > 1000000)) {
                $errors[] = "$id: spawn weight must be between 0 and 1,000,000.";
            }
            foreach (['price' => 1000000000, 'minCards' => 100, 'maxCards' => 100, 'tapsRequired' => 1000000] as $field => $max) {
                if (!self::integer($pack[$field] ?? null, 1, $max)) {
                    $errors[] = "$id: $field must be a whole number between 1 and $max.";
                }
            }
            if (($pack['minCards'] ?? 0) > ($pack['maxCards'] ?? 0)) {
                $errors[] = "$id: minimum cards cannot exceed maximum cards.";
            }
            if (!is_array($pack['odds'] ?? null)) {
                $errors[] = "$id: missing rarity odds.";
                continue;
            }
            foreach ($pack['odds'] as $rarity => $weight) {
                if (!in_array($rarity, $rarityIds, true) || !(is_int($weight) || is_float($weight)) || !is_finite((float) $weight) || $weight < 0 || $weight > 100) {
                    $errors[] = "$id: invalid probability.";
                }
            }
            if (array_diff($rarityIds, array_keys($pack['odds']))) {
                $errors[] = "$id: every rarity needs an odds entry.";
            }
        }
        if ($errors === []) $errors = StageRules::errors($data);
        if ($errors === []) $errors = UpgradeRules::errors($data);
        if ($errors === []) $errors = PrestigeRules::errors($data);
        if ($errors === []) $errors = WorldRules::errors($data,$requireLocalArt);
        if ($errors !== [] || !$publishing) {
            return $errors;
        }
        if (!self::hasStructure($data)) {
            return ['Invalid catalog structure.'];
        }
        if (!array_filter($data['packs'], static fn ($p) => ($p['spawnEnabled'] ?? true) && ($p['spawnWeight'] ?? 1) > 0)) {
            $errors[] = 'Enable at least one pack with a positive spawn weight.';
        }
        foreach ($data['packs'] as $pack) {
            if (abs(array_sum($pack['odds']) - 100) > 0.00001) {
                $errors[] = "{$pack['name']}: rarity odds must total 100%.";
            }
            foreach ($pack['odds'] as $rarity => $weight) {
                if ($weight <= 0) {
                    continue;
                }
                $pool = array_filter($data['cards'], fn ($c) => $c['enabled'] && $c['rarity'] === $rarity && in_array($pack['id'], $c['packs'], true));
                if ($pool === []) {
                    $errors[] = "{$pack['name']}: $rarity has odds but no enabled cards.";
                }
                if ($pack['id'] === 'beginner') {
                    foreach ($pool as $card) {
                        if ($card['saleValue'] < $pack['price']) {
                            $errors[] = "Beginner Pack: {$card['name']} must sell for at least {$pack['price']} coins.";
                        }
                    }
                }
            }
        }
        $beginner = array_values(array_filter($data['packs'], fn ($p) => $p['id'] === 'beginner'));
        if ($beginner === []) {
            $errors[] = 'Keep the Beginner Pack to protect starting progression.';
        } elseif ($beginner[0]['minCards'] !== 1 || $beginner[0]['maxCards'] !== 1 || $data['startingCoins'] < $beginner[0]['price']) {
            $errors[] = 'Beginner Pack must give exactly one card and be affordable with starting coins.';
        }
        return $errors;
    }

    private static function integer(mixed $value, int $min, int $max): bool
    {
        return is_int($value) && $value >= $min && $value <= $max;
    }

    /** @return Data */
    public static function decode(string $json): array
    {
        $data = json_decode($json, true, 512, JSON_THROW_ON_ERROR);
        if (!self::hasStructure($data)) {
            throw new RuntimeException('Stored catalog has an invalid structure.');
        }
        return $data;
    }

    /** @phpstan-assert-if-true Data $data */
    private static function hasStructure(mixed $data): bool
    {
        if (!is_array($data) || !is_int($data['schemaVersion'] ?? null) || !is_int($data['startingCoins'] ?? null)) {
            return false;
        }
        foreach (['rarities', 'cards', 'packs'] as $key) {
            if (!is_array($data[$key] ?? null) || !array_is_list($data[$key])) {
                return false;
            }
            foreach ($data[$key] as $entry) {
                if (!is_array($entry) || !is_string($entry['id'] ?? null) || !is_string($entry['name'] ?? null)) {
                    return false;
                }
                $strings = match ($key) {
                    'rarities' => ['color'],
                    'cards' => ['rarity', 'description', 'art'],
                    'packs' => [],
                };
                foreach ($strings as $field) {
                    if (!is_string($entry[$field] ?? null)) {
                        return false;
                    }
                }
                if ($key === 'cards') {
                    if (!is_int($entry['saleValue'] ?? null) || !is_bool($entry['enabled'] ?? null) || !is_array($entry['packs'] ?? null) || !array_is_list($entry['packs'])) {
                        return false;
                    }
                    foreach ($entry['packs'] as $pack) {
                        if (!is_string($pack)) {
                            return false;
                        }
                    }
                }
                if ($key === 'packs') {
                    if (array_key_exists('spawnEnabled', $entry) && !is_bool($entry['spawnEnabled'])) return false;
                    if (array_key_exists('spawnWeight', $entry) && !(is_int($entry['spawnWeight']) || is_float($entry['spawnWeight']))) return false;
                    foreach (['price', 'minCards', 'maxCards', 'tapsRequired'] as $field) {
                        if (!is_int($entry[$field] ?? null)) {
                            return false;
                        }
                    }
                    if (!is_array($entry['odds'] ?? null)) {
                        return false;
                    }
                    foreach ($entry['odds'] as $rarity => $odds) {
                        if (!is_string($rarity) || !(is_int($odds) || is_float($odds))) {
                            return false;
                        }
                    }
                }
            }
        }
        return true;
    }
}
