<?php
declare(strict_types=1);
use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__).'/src/Catalog.php';

final class UpgradeRulesTest extends TestCase
{
    /** @return array<string,mixed> */
    private function rules(): array { return json_decode(file_get_contents(dirname(__DIR__,2).'/test/features/pack_opening/upgrade_contract_fixture.json'),true,64,JSON_THROW_ON_ERROR); }
    public function testDefaultsAndHistoricalCatalogs(): void
    {
        self::assertSame([], UpgradeRules::errors(Catalog::seed()));
        self::assertSame([], Catalog::errors([...Catalog::seed(),'upgrades'=>$this->rules()],true));
    }
    public function testRejectsInvalidDefinitionsAndImpossibleCompletionPaths(): void
    {
        foreach (['empty','duplicate','orphan','curve','interval','unknown','percentage','budget','private'] as $case) {
            $data=$this->rules();
            match($case) {
                'empty'=>$data['shops'][0]['upgrades']=[],
                'duplicate'=>$data['shops'][1]['upgrades'][]='legacy_tap',
                'orphan'=>$data['shops'][0]['upgrades']=array_slice($data['shops'][0]['upgrades'],1),
                'curve'=>$data['definitions'][0]['costGrowth']=.9,
                'interval'=>$data['definitions'][1]['intervalMs']=0,
                'unknown'=>$data['definitions'][0]['type']='criticalTap',
                'percentage'=>$data['completionPercent']=0,
                'budget'=>$data['definitions'][0]=[...$data['definitions'][0],'maxLevel'=>1000,'costGrowth'=>10],
                'private'=>$data['definitions'][0]['privateToken']='not-public',
            };
            self::assertNotEmpty(UpgradeRules::errors(['upgrades'=>$data]),$case);
        }
    }
    public function testStableIdentityAndFrozenContractCompatibleChanges(): void
    {
        $old=['upgrades'=>$this->rules()];$next=$old;
        $next['upgrades']['definitions'][0]['maxLevel']=2;
        $next['upgrades']['definitions'][0]['powerPerLevel']=.1;
        $next['upgrades']['shops']=array_reverse($next['upgrades']['shops']);
        self::assertSame([],UpgradeRules::compatibility($next,$old));
        $next['upgrades']['definitions'][0]['type']='tapPercent';
        self::assertNotEmpty(UpgradeRules::compatibility($next,$old));
        self::assertNotEmpty(UpgradeRules::compatibility([],$old));
        $next=$old;array_shift($next['upgrades']['shops']);
        self::assertNotEmpty(UpgradeRules::compatibility($next,$old));
    }
}
