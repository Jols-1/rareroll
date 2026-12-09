<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;

require_once dirname(__DIR__) . '/src/Catalog.php';

final class StudioWorkflowTest extends TestCase
{
    public function testCombinedPackAndPoolEnvelopeUsesExistingCatalogValidation(): void
    {
        $draft = Catalog::seed();
        $pack = $draft['packs'][0];
        $pack['id'] = 'studio_pack';
        $pack['name'] = 'Studio pack';
        $draft['packs'][] = $pack;
        $enabled = [];
        foreach ($draft['cards'] as &$card) {
            $enabled[$card['id']] = $card['enabled'];
            $card['packs'][] = 'studio_pack';
        }
        unset($card);
        $decoded = Catalog::decode(json_encode($draft, JSON_THROW_ON_ERROR));
        self::assertSame([], Catalog::errors($decoded, true));
        foreach ($decoded['cards'] as $card) {
            self::assertSame($enabled[$card['id']], $card['enabled']);
            self::assertContains('studio_pack', $card['packs']);
        }
        array_pop($decoded['packs']);
        self::assertNotEmpty(Catalog::errors($decoded));
    }

    public function testDisabledAssignedCardsDoNotMakeAnEmptyRarityPublishable(): void
    {
        $draft = Catalog::seed();
        foreach ($draft['cards'] as &$card) {
            if ($card['rarity'] === 'common') {
                $card['enabled'] = false;
            }
        }
        unset($card);
        self::assertNotEmpty(Catalog::errors($draft, true));
    }
}
