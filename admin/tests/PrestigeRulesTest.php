<?php
declare(strict_types=1);
use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__).'/src/Catalog.php';

final class PrestigeRulesTest extends TestCase
{
    public function testOptionalHistoricalCatalogAndSharedRules(): void
    {
        $rules=json_decode(file_get_contents(dirname(__DIR__,2).'/test/features/pack_opening/prestige_contract_fixture.json'),true,64,JSON_THROW_ON_ERROR);
        self::assertSame([],PrestigeRules::errors(Catalog::seed()));
        self::assertSame([],Catalog::errors([...Catalog::seed(),'prestige'=>$rules],true));
        foreach ([['firstStage'=>1],['stageIncrease'=>-1],['coinBonus'=>2],['tapBonus'=>-1],['specialChanceBonus'=>.5],['maxSpecialChanceBonus'=>2],['schemaVersion'=>2],['privateToken'=>'invalid']] as $bad) {
            self::assertNotEmpty(PrestigeRules::errors(['prestige'=>[...$rules,...$bad]]));
        }
    }
}
