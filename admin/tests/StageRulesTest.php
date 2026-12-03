<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__) . '/src/Catalog.php';
require_once dirname(__DIR__) . '/src/ContentTransfer.php';

final class StageRulesTest extends TestCase
{
    /** @return array<string,mixed> */
    private function catalog(): array
    {
        $data = Catalog::seed();
        $data['stages'] = json_decode(file_get_contents(dirname(__DIR__, 2) . '/test/features/pack_opening/stage_contract_fixture.json'), true, 64, JSON_THROW_ON_ERROR);
        return $data;
    }
    public function testValidStageContractAndLegacyCatalog(): void
    {
        self::assertSame([], Catalog::errors($this->catalog(), true));
        self::assertSame([], Catalog::errors(Catalog::seed(), true));
        self::assertContains('Stage progression rules changed.', ContentTransfer::summary(Catalog::seed(), $this->catalog()));
    }
    public function testRejectsFutureSoftlockAndUnknownPrivateFields(): void
    {
        foreach ([
            ['overrides' => [['stage' => 2, 'eligiblePacks' => ['legendary']]]],
            ['overrides' => [['stage' => 1, 'spawnWeights' => ['beginner' => 0]]]],
            ['overrides' => [['stage' => 5], ['stage' => 5]]],
            ['milestones' => [['stage' => 5, 'coins' => -1]]],
            ['milestones' => [['stage' => 5, 'coins' => 5, 'cards' => ['unknown' => 1]]]],
            ['privateNote' => 'must not project'],
            ['packUnlocks' => ['beginner' => 2,'basic' => 3,'advanced' => 6,'premium' => 10,'legendary' => 15]],
            ['schemaVersion' => 2],
        ] as $invalid) {
            $data = $this->catalog();$data['stages'] = [...$data['stages'], ...$invalid];
            self::assertNotEmpty(Catalog::errors($data, true));
            self::assertNotEmpty(Catalog::errors($data, false));
        }
    }
    public function testEmptyObjectTransportRetainsJsonTypes(): void
    {
        $data = $this->catalog();
        $data['stages']['packUnlocks'] = [];
        $data['stages']['ranges'][0]['spawnWeights'] = [];
        $data['stages']['milestones'][0]['cards'] = [];
        $encoded = json_encode(StageRules::transport($data), JSON_THROW_ON_ERROR);
        self::assertStringContainsString('"packUnlocks":{}', $encoded);
        self::assertStringContainsString('"spawnWeights":{}', $encoded);
        self::assertStringContainsString('"cards":{}', $encoded);
        self::assertSame([], StageRules::errors(json_decode($encoded, true, 64, JSON_THROW_ON_ERROR)));
    }
}
