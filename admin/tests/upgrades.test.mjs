import {readFileSync} from 'node:fs';
import {test} from 'node:test';
import assert from 'node:assert/strict';
import {upgradeDefaults,validateUpgrades,upgradeCosts,bulkQuote,upgradeTotals,upgradeCompatibility,upgradeOpeningSeconds} from '../public/admin/assets/upgrades.mjs';
const fixture=JSON.parse(readFileSync('test/features/pack_opening/upgrade_contract_fixture.json','utf8'));
test('opening estimates honor individual intervals and evenly spaced manual taps',()=>{
 const c=structuredClone(fixture);const d=c.definitions.find(d=>d.id==='legacy_auto');d.intervalMs=1500;d.powerPerLevel=3;
 assert.equal(upgradeOpeningSeconds(c,{legacy_auto:1},3,0),1.5);
 assert.equal(upgradeOpeningSeconds(c,{legacy_auto:1},3,4),.75);
 assert.equal(upgradeOpeningSeconds(c,{},3,0),null);
});
test('shared default contract and bounded costs match the client',()=>{
 assert.deepEqual(upgradeDefaults(),fixture);assert.deepEqual(validateUpgrades(fixture),[]);
 assert.deepEqual(upgradeCosts({baseCost:10,costGrowth:1.2,maxLevel:5}),[10,12,15,18,22]);
 const d=fixture.definitions[0];assert.equal(bulkQuote(d,0,10,100000).cost,30690);
 assert.equal(bulkQuote(d,0,0,210).toLevel,3);assert.equal(bulkQuote(d,9,100,100000).toLevel,10);
 assert.equal(bulkQuote(d,0,10,30).affordable,false);assert.equal(bulkQuote(d,10,1,0).maxed,true);
});
test('effect types repeat, percentages add, independent interval DPS and Critical Coins expectation',()=>{
 const r=upgradeTotals(fixture,{legacy_tap:2,legacy_auto:3,workshop_tap_percent:10,foundry_tap_percent:5,foundry_auto:2,workshop_auto_percent:5,workshop_critical_chance:5,workshop_critical_bonus:2},{swift_hand:1});
 assert.equal(r.tapPower,4);assert.equal(r.autoDps,(1.5+4)*1.1);assert.equal(r.expectedSaleMultiplier,1.06);
});
test('invalid curves, identity, budget, orphan definitions, intervals and private fields fail',()=>{
 for(const change of [c=>c.completionPercent=0,c=>c.shops[0].upgrades=[],c=>c.definitions[0].costGrowth=.9,c=>c.definitions[1].intervalMs=0,c=>c.definitions[0].type='criticalTap',c=>c.shops[1].upgrades.push('legacy_tap'),c=>c.definitions[0].privateToken='not-public',c=>{c.definitions[0].maxLevel=1000;c.definitions[0].costGrowth=10;}]){const c=structuredClone(fixture);change(c);assert.notEqual(validateUpgrades(c).length,0);}
});
test('stable IDs/types/ownership remain while future cohorts can use new values/order',()=>{
 const next=structuredClone(fixture);next.definitions[0].maxLevel=2;next.shops.reverse();
 assert.deepEqual(upgradeCompatibility(next,fixture),[]);assert.notEqual(upgradeCompatibility(null,fixture).length,0);
 next.definitions[0].type='tapPercent';assert.notEqual(upgradeCompatibility(next,fixture).length,0);
});
