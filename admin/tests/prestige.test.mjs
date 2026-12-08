import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {prestigeDefaults,validatePrestige,prestigeScenario} from '../public/admin/assets/prestige.mjs';
import {upgradeDefaults,upgradeOpeningSeconds} from '../public/admin/assets/upgrades.mjs';

test('shared prestige defaults and probability bounds',async()=>{
 const fixture=JSON.parse(await readFile('test/features/pack_opening/prestige_contract_fixture.json','utf8'));
 assert.deepEqual(prestigeDefaults(),fixture);assert.equal(validatePrestige(fixture),fixture);
 for(const change of [{firstStage:1},{stageIncrease:-1},{coinBonus:NaN},{tapBonus:2},{specialChanceBonus:.5},{maxSpecialChanceBonus:2},{privateToken:'invalid'},{schemaVersion:2}])assert.throws(()=>validatePrestige({...fixture,...change}));
});
test('rebirth scenario stacks without compounding and raises manual timing power',()=>{
 const bonuses=prestigeScenario(prestigeDefaults(),2);
 assert.equal(bonuses.coins,.1);assert.equal(bonuses.taps,.1);assert.equal(bonuses.special,.002);
 assert.equal(prestigeScenario(prestigeDefaults(),1000).special,.25);
 assert.throws(()=>prestigeScenario(prestigeDefaults(),-1));
 assert.equal(upgradeOpeningSeconds(upgradeDefaults(),{},10,4,1),1.25);
 assert.equal(upgradeOpeningSeconds(upgradeDefaults(),{},10,4,0),2.5);
});
