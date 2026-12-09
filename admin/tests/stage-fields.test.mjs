import test from 'node:test';
import assert from 'node:assert/strict';
import {collectOverride,collectCardRewards} from '../public/admin/assets/stage-fields.mjs';
import {routeContext,navigationGroups} from '../public/admin/assets/studio-navigation.mjs';
import {filterCards} from '../public/admin/assets/content-tools.mjs';

test('structured overrides retain optional fields, original pool order, zero weights and inheritance',()=>{
    const original={stage:10,durability:2,eligiblePacks:['basic','beginner'],spawnWeights:{basic:0,beginner:3}};
    const values={stage:'10',packsRequired:'',durability:'2',rewards:'',poolOverride:true,weightOverride:true};
    assert.deepEqual(collectOverride(original,values,['beginner','basic'],{basic:0,beginner:3}),original);
    const inherited=collectOverride(original,{...values,poolOverride:false,weightOverride:false,durability:''},[],{});
    assert.deepEqual(inherited,{stage:10});
    const explicit=collectOverride({stage:2,spawnWeights:[]},{...values,stage:'2',durability:'',poolOverride:true,weightOverride:true},[],{});
    assert.deepEqual(explicit,{stage:2,eligiblePacks:[],spawnWeights:[]});
    assert.equal(original.spawnWeights.basic,0);
});
test('reward maps serialize exact integer quantities and reject duplicates or out-of-contract values',()=>{
    assert.deepEqual(collectCardRewards([{id:'card_a',count:'2'},{id:'card_b',count:'100'}]),{card_a:2,card_b:100});
    assert.deepEqual(collectCardRewards([]),{});
    for(const count of ['',0,1.5,101,NaN])assert.throws(()=>collectCardRewards([{id:'a',count}]));
    assert.throws(()=>collectCardRewards([{id:'a',count:1},{id:'a',count:2}]));
});
test('context routes are bounded and all active routes have one navigation destination',()=>{
    const routes=navigationGroups.flatMap(([,items])=>items.map(([id])=>id));
    assert.equal(new Set(routes).size,15);
    assert.equal(routeContext('#cards?pack=beginner&rarity=common').pack,'beginner');
    assert.equal(routeContext('#stages?stage=25').stage,'25');
    for(const value of ['0','-1','NaN','1000001'])assert.equal(routeContext('#stages?stage='+value).stage,'');
    const cards=[{id:'card_1',name:'Card',packs:[],enabled:true},{id:'card_10',name:'Card',packs:[],enabled:true}];
    assert.deepEqual(filterCards({cards},{exactId:'card_1'}).map(card=>card.id),['card_1']);
});
