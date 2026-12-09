import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {worldDefaults,worldAt,worldPool,validateWorlds} from '../public/admin/assets/worlds.mjs';
import {stageDefaults,stagePreview} from '../public/admin/assets/stages.mjs';
const catalog=JSON.parse(readFileSync('test/features/pack_opening/catalog_fixture.json','utf8')).catalog;
const fixture=JSON.parse(readFileSync('test/features/pack_opening/world_contract_fixture.json','utf8'));
test('world fixture, strict thresholds, stage intersections and overrides',()=>{
 assert.deepEqual(validateWorlds(catalog,fixture),fixture);
 assert.equal(worldAt(fixture,24).id,'workshop');assert.equal(worldAt(fixture,25).id,'enchanted_forest');assert.equal(worldAt(fixture,50).id,'crystal_cavern');
 const worlds=structuredClone(fixture);worlds.worlds[1].eligiblePacks=['basic'];worlds.worlds[1].spawnWeights={basic:9};
 assert.equal(worldPool(catalog,stageDefaults(catalog),validateWorlds(catalog,worlds),25)[0].weight,9);
 for(const change of [w=>w.worlds[1].id=null,w=>delete w.worlds[1].background,w=>w.worlds[1].id='workshop',w=>w.worlds[0].startStage=2,w=>w.worlds[2].startStage=25,w=>w.worlds[1].coins=101,w=>w.worlds[1].durability=0,w=>w.worlds[0].eligiblePacks=['legendary'],w=>w.worlds[1].spawnWeights={basic:-1},w=>w.worlds[1].background='https://evil.test/a.png',w=>w.worlds[1].privateToken='bad']){const bad=structuredClone(fixture);change(bad);assert.throws(()=>validateWorlds(catalog,bad));}
 const stages=stageDefaults(catalog);stages.overrides=[{stage:26,eligiblePacks:['basic']}];worlds.worlds[1].eligiblePacks=['beginner'];worlds.worlds[1].spawnWeights={};assert.throws(()=>validateWorlds({...catalog,stages},worlds),/26/);
});
test('world economy uses combined durability once and multiplies coin values',()=>{
 const stages=stageDefaults(catalog),worlds=worldDefaults(catalog),world=worlds.worlds[0];world.coins=3;world.durability=2;
 const before=stagePreview(catalog,stages,1),after=stagePreview(catalog,stages,1,world);
 assert.equal(after.progress,before.progress*2);assert.equal(after.sale,before.sale*3);assert.equal(after.rewards,before.rewards);
});
