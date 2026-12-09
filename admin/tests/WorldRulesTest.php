<?php
declare(strict_types=1);
use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__).'/src/Catalog.php';
final class WorldRulesTest extends TestCase
{
    private function worlds(): array {return json_decode(file_get_contents(dirname(__DIR__,2).'/test/features/pack_opening/world_contract_fixture.json'),true,64,JSON_THROW_ON_ERROR);}
    public function testOptionalCatalogAndValidWorlds(): void {
        self::assertSame([],WorldRules::errors(Catalog::seed()));$catalog=[...Catalog::seed(),'worlds'=>$this->worlds()];self::assertSame([],Catalog::errors($catalog,true));
        self::assertStringContainsString('"spawnWeights":{}',json_encode(StageRules::transport($catalog),JSON_THROW_ON_ERROR));
    }
    public function testPublishedWorldIdsCannotBeRemovedFromNewDrafts(): void {
        $old=[...Catalog::seed(),'worlds'=>$this->worlds()];$next=$old;array_pop($next['worlds']['worlds']);
        self::assertNotEmpty(WorldRules::compatibility($next,$old));self::assertNotEmpty(WorldRules::compatibility(Catalog::seed(),$old));self::assertSame([],WorldRules::compatibility($old,Catalog::seed()));
    }
    public function testRejectInvalidBoundsPoolsIdsAndBackgrounds(): void {
        foreach([['id'=>'workshop'],['startStage'=>1],['coins'=>101],['durability'=>0],['eligiblePacks'=>['missing']],['eligiblePacks'=>[[]]],['spawnWeights'=>['missing'=>1]],['background'=>'https://evil.test/a.png'],['privateToken'=>'reject']] as $change){$worlds=$this->worlds();$worlds['worlds'][1]=[...$worlds['worlds'][1],...$change];self::assertNotEmpty(WorldRules::errors([...Catalog::seed(),'worlds'=>$worlds]));}
        $catalog=Catalog::seed();$catalog['worlds']=$this->worlds();$catalog['worlds']['worlds'][0]['eligiblePacks']=['legendary'];self::assertNotEmpty(WorldRules::errors($catalog));
    }
}
