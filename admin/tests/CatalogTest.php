<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;

require_once dirname(__DIR__) . '/src/Catalog.php';

final class CatalogTest extends TestCase
{
    public function testSpawnPoolIsIndependentOfCardOddsAndRejectsEmptyPool(): void
    {
        $data = Catalog::seed();
        foreach ($data['packs'] as &$pack) {
            $pack['spawnEnabled'] = false;
            $pack['spawnWeight'] = 100;
        }
        unset($pack);
        self::assertStringContainsString('positive spawn weight', implode(' ', Catalog::errors($data, true)));
        $data['packs'][1]['spawnEnabled'] = true;
        self::assertSame([], Catalog::errors($data, true));
        $data['packs'][1]['spawnWeight'] = 0;
        self::assertNotEmpty(Catalog::errors($data, true));
        $data['packs'][1]['spawnWeight'] = .125;
        self::assertSame([], Catalog::errors($data, true));
        self::assertSame(.125, Catalog::decode(json_encode($data, JSON_THROW_ON_ERROR))['packs'][1]['spawnWeight']);
    }

    public function testMalformedSpawnFieldsFailValidation(): void
    {
        foreach ([-1, INF, '1', null, 1000001] as $weight) {
            $data = Catalog::seed();
            $data['packs'][0]['spawnWeight'] = $weight;
            self::assertNotEmpty(Catalog::errors($data));
        }
        $data = Catalog::seed();
        $data['packs'][0]['spawnEnabled'] = 'true';
        self::assertNotEmpty(Catalog::errors($data));
    }

    public function testSeedCanPublish(): void
    {
        self::assertSame([], Catalog::errors(Catalog::seed(), true));
    }

    public function testIncompleteOddsCanBeDraftedButNotPublished(): void
    {
        $data = Catalog::seed();
        $data['packs'][0]['odds']['common'] = 80;
        self::assertSame([], Catalog::errors($data));
        self::assertStringContainsString('total 100%', implode(' ', Catalog::errors($data, true)));
    }

    public function testEmptyRarityPoolCannotPublish(): void
    {
        $data = Catalog::seed();
        foreach ($data['cards'] as &$card) {
            if ($card['rarity'] === 'rare') {
                $card['enabled'] = false;
            }
        }
        self::assertStringContainsString('no enabled cards', implode(' ', Catalog::errors($data, true)));
    }

    public function testBeginnerProtectsAgainstLossAndUnaffordableStart(): void
    {
        $data = Catalog::seed();
        $data['cards'][0]['saleValue'] = 9;
        $data['startingCoins'] = 0;
        $errors = implode(' ', Catalog::errors($data, true));
        self::assertStringContainsString('sell for at least 10', $errors);
        self::assertStringContainsString('affordable', $errors);
    }

    public function testBeginnerRequiresOneCardAndMustExist(): void
    {
        $data = Catalog::seed();
        $data['packs'][0]['maxCards'] = 2;
        self::assertStringContainsString('exactly one', implode(' ', Catalog::errors($data, true)));
        $data['packs'][0]['id'] = 'starter';
        foreach ($data['cards'] as &$card) {
            $card['packs'][0] = 'starter';
        }
        self::assertStringContainsString('Keep the Beginner', implode(' ', Catalog::errors($data, true)));
    }

    public function testUnknownRaritiesAndPacksFail(): void
    {
        $data = Catalog::seed();
        $data['cards'][0]['rarity'] = 'missing';
        $data['cards'][0]['packs'] = ['unknown'];
        self::assertCount(2, Catalog::errors($data));
    }

    public function testInvalidRangesAndOddsFail(): void
    {
        $data = Catalog::seed();
        $data['packs'][0]['price'] = -1;
        $data['packs'][0]['minCards'] = 3;
        $data['packs'][0]['odds']['rare'] = -2;
        unset($data['packs'][0]['odds']['epic']);
        self::assertCount(4, Catalog::errors($data));
    }

    public function testDuplicateIdAndUnsafeArtFail(): void
    {
        $data = Catalog::seed();
        $data['cards'][1]['id'] = $data['cards'][0]['id'];
        $data['cards'][0]['art'] = 'javascript:alert(1)';
        self::assertCount(2, Catalog::errors($data));
    }

    public function testMalformedPayloadsFailWithoutCrashing(): void
    {
        foreach ([[], ['cards' => 'x'], ['cards' => [['id' => []]]]] as $invalid) {
            self::assertNotEmpty(Catalog::errors($invalid));
        }
        $data = Catalog::seed();
        $data['packs'][0]['odds'] = ['common' => 'not a number'];
        self::assertNotEmpty(Catalog::errors($data));
        $data = Catalog::seed();
        $data['cards'][0]['packs'] = [[]];
        self::assertNotEmpty(Catalog::errors($data));
    }

    public function testNewRarityCanStartAtZero(): void
    {
        $data = Catalog::seed();
        $data['rarities'][] = ['id' => 'mythic', 'name' => 'Mythic', 'color' => '#123456'];
        foreach ($data['packs'] as &$pack) {
            $pack['odds']['mythic'] = 0;
        }
        self::assertSame([], Catalog::errors($data, true));
    }

    public function testUnknownArtworkAndInvalidColorFail(): void
    {
        $data = Catalog::seed();
        $data['rarities'][0]['color'] = 'red; background:url(x)';
        $data['cards'][0]['art'] = '/art.php?id=' . str_repeat('f', 32) . '.png';
        self::assertCount(2, Catalog::errors($data));
    }
}
