<?php

declare(strict_types=1);
use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__).'/src/Catalog.php';
require_once dirname(__DIR__).'/src/Supabase.php';
require_once dirname(__DIR__).'/src/SupabaseStore.php';
require_once dirname(__DIR__).'/src/ContentTransfer.php';
if (session_status() !== PHP_SESSION_ACTIVE) session_start();
final class StudioUpgradeCompatibilityTest extends TestCase
{
    private function rules(): array { return json_decode(file_get_contents(dirname(__DIR__,2).'/test/features/pack_opening/upgrade_contract_fixture.json'),true,64,JSON_THROW_ON_ERROR); }
    private function store(array $draft,array $published,Closure $saved,bool $historicalRollback=false): SupabaseStore
    {
        $_SESSION['auth']=['access'=>'fixture-access','refresh'=>'fixture-refresh','expires'=>time()+1000];
        return new SupabaseStore(new Supabase(['supabase_url'=>'https://fixture.supabase.co','supabase_key'=>'sb_publishable_fixture'],static function(string $method,string $path,?string $body)use($draft,$published,$saved,$historicalRollback):string{
            if(str_ends_with($path,'rr_admin_draft'))return json_encode(['catalog'=>$draft,'revision'=>8],JSON_THROW_ON_ERROR);
            if(str_ends_with($path,'rr_catalog_v1'))return json_encode(['catalog'=>$published,'version'=>1],JSON_THROW_ON_ERROR);
            if(str_ends_with($path,'rr_admin_history'))return json_encode([['version'=>1,'restored_from'=>$historicalRollback?1:null]],JSON_THROW_ON_ERROR);
            if(str_ends_with($path,'rr_admin_save')){$saved(json_decode($body,true,64,JSON_THROW_ON_ERROR));return '9';}
            throw new LogicException('Unexpected request; network is forbidden.');
        }));
    }
    public function testUnpublishedEffectCanChangeAfterEarlierDraftSave(): void
    {
        $published=Catalog::seed();$draft=[...$published,'upgrades'=>$this->rules()];$next=$draft;$next['upgrades']['definitions'][0]['type']='tapPercent';$next['upgrades']['definitions'][0]['powerPerLevel']=.01;
        $saved=false;$store=$this->store($draft,$published,static function(array $body)use(&$saved){$saved=true;self::assertSame(8,$body['p_expected']);self::assertSame('tapPercent',$body['p_catalog']['upgrades']['definitions'][0]['type']);});
        self::assertNull($store->read()['publishedUpgrades']);$store->save($next,8);self::assertTrue($saved);
    }
    public function testPublishedTypeChangeIsBlockedBeforeRpc(): void
    {
        $published=[...Catalog::seed(),'upgrades'=>$this->rules()];$next=$published;$next['upgrades']['definitions'][0]['type']='tapPercent';
        $store=$this->store($published,$published,static fn()=>self::fail('Incompatible write reached RPC.'));
        self::assertEquals($published['upgrades'],$store->read()['publishedUpgrades']);$this->expectException(DomainException::class);$store->save($next,8);
    }
    public function testSuccessorRetainsPublishedOfferAndOwnerFields(): void
    {
        $published=[...Catalog::seed(),'upgrades'=>$this->rules()];$next=$published;$next['ownerNote']='unpublished fixture';$d=$next['upgrades']['definitions'][0];$d['id']='successor_v2';$d['type']='tapPercent';$d['powerPerLevel']=.01;$next['upgrades']['definitions'][]=$d;$next['upgrades']['shops'][0]['upgrades'][]=$d['id'];
        $store=$this->store($published,$published,static function(array $body)use($published){self::assertSame('unpublished fixture',$body['p_catalog']['ownerNote']);self::assertEquals($published['upgrades']['definitions'][0],$body['p_catalog']['upgrades']['definitions'][0]);});$store->save($next,8);
    }
    public function testRollbackCannotMakeHistoricallyAmbiguousDraftTypesEditable(): void
    {
        $published=Catalog::seed();$draft=[...$published,'upgrades'=>$this->rules()];$next=$draft;$next['upgrades']['definitions'][0]['type']='tapPercent';
        $store=$this->store($draft,$published,static fn()=>self::fail('Ambiguous historical type reached RPC.'),true);
        self::assertTrue($store->read()['upgradeHistoryUncertain']);$this->expectException(DomainException::class);$store->save($next,8);
    }
    public function testUnpublishedOfferCanBeDeletedWithShopReferenceCleanup(): void
    {
        $published=[...Catalog::seed(),'upgrades'=>$this->rules()];$draft=$published;
        $extra=$draft['upgrades']['definitions'][0];$extra['id']='unpublished_offer';$draft['upgrades']['definitions'][]=$extra;$draft['upgrades']['shops'][0]['upgrades'][]=$extra['id'];
        $saved=false;$store=$this->store($draft,$published,static function(array $body)use(&$saved,$published){$saved=true;self::assertEquals($published['upgrades'],$body['p_catalog']['upgrades']);});
        $store->save($published,8);self::assertTrue($saved);
    }
    public function testPublishedOfferCannotBeRetiredFromItsShop(): void
    {
        $published=[...Catalog::seed(),'upgrades'=>$this->rules()];$next=$published;$id=$next['upgrades']['definitions'][0]['id'];
        $next['upgrades']['definitions']=array_values(array_filter($next['upgrades']['definitions'],static fn(array $d):bool=>$d['id']!==$id));
        $next['upgrades']['shops'][0]['upgrades']=array_values(array_filter($next['upgrades']['shops'][0]['upgrades'],static fn(string $key):bool=>$key!==$id));
        $store=$this->store($published,$published,static fn()=>self::fail('Retirement reached RPC.'));
        $this->expectException(DomainException::class);$store->save($next,8);
    }
    public function testOrphanShopReferenceCannotReachSaveRpc(): void
    {
        $published=Catalog::seed();$draft=[...$published,'upgrades'=>$this->rules()];$next=$draft;array_shift($next['upgrades']['definitions']);
        $store=$this->store($draft,$published,static fn()=>self::fail('Orphan reference reached RPC.'));
        $this->expectException(DomainException::class);$store->save($next,8);
    }

}
