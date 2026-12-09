import test from 'node:test';
import assert from 'node:assert/strict';
import {configuredChances,applySpawnChances,spawnMass,spawnRows} from '../public/admin/assets/spawn-controller.mjs';
import {balanceOdds} from '../public/admin/assets/probability-editor.mjs';
import {deleteDraftUpgrade,validateUpgrades,upgradeDefaults} from '../public/admin/assets/upgrades.mjs';
import {stageDefaults,stagePreview} from '../public/admin/assets/stages.mjs';
import {worldDefaults,worldAt} from '../public/admin/assets/worlds.mjs';
const base=()=>({ownerNote:'retain',rarities:[{id:'common'}],cards:[],packs:['beginner','basic','advanced'].map((id,i)=>({id,name:id,tapsRequired:10,minCards:1,maxCards:1,odds:{common:100},spawnWeight:[60,90,150][i]}))});
const enabled=c=>Object.fromEntries(c.packs.map(p=>[p.id,p.spawnEnabled!==false]));
const ids=['beginner','basic','advanced'];
test('no-op percentages preserve exact authored/default/disabled weights and optional keys',()=>{
 const c=base();delete c.packs[0].spawnWeight;c.packs[1].spawnEnabled=false;c.packs[1].spawnWeight=17.123456789;c.packs[2].spawnWeight=99.234567891;
 assert.deepEqual(applySpawnChances(c,configuredChances(c),enabled(c)),c);
 assert.equal(Object.values(configuredChances(c)).reduce((n,v)=>n+Math.round(v*1e6),0),100e6);
});
test('percentage edits preserve absolute scale and all stage/world override data',()=>{
 const c=base();c.stages=stageDefaults(c);c.stages.packUnlocks=Object.fromEntries(ids.map(id=>[id,1]));c.stages.overrides=[{stage:10,spawnWeights:{basic:0}}];c.worlds=worldDefaults(c);c.worlds.worlds[0].spawnWeights={beginner:30};
 const odds=balanceOdds(configuredChances(c),ids,'advanced',60),next=applySpawnChances(c,odds,enabled(c));
 assert.equal(spawnMass(next),300);assert.equal(next.packs[2].spawnWeight,180);assert.deepEqual(next.stages,c.stages);assert.deepEqual(next.worlds,c.worlds);assert.equal(next.ownerNote,'retain');assert.equal(next.packs[0].spawnWeight,48);
 for(const stage of [1,10,25]){const actual=stagePreview(next,next.stages,stage,worldAt(next.worlds,stage));for(const row of spawnRows(next,stage).rows)assert.equal(row.probability,actual.rows.find(p=>p.id===row.id).probability);}
});
test('locks preserve exact internal values even with repeating normalized percentages',()=>{
 const c=base();c.packs.forEach(p=>{p.spawnWeight=1;});const odds=balanceOdds(configuredChances(c),ids,'basic',40,['beginner']);
 const next=applySpawnChances(c,odds,enabled(c),{locks:['beginner']});assert.equal(next.packs[0].spawnWeight,1);assert.ok(Math.abs(spawnMass(next)-3)<1e-12);
 assert.throws(()=>applySpawnChances(c,{beginner:50,basic:25,advanced:25},enabled(c),{locks:['beginner']}),/Unlock/);
});
test('disabled packs retain parked weights; enabling starts at zero and disabling redistributes safely',()=>{
 const c=base();c.packs[1].spawnEnabled=false;const odds=configuredChances(c),nextEnabled={...enabled(c),basic:true};const next=applySpawnChances(c,odds,nextEnabled);assert.equal(next.packs[1].spawnWeight,0);
 const disabled=applySpawnChances(c,{beginner:0,basic:0,advanced:100},{beginner:false,basic:false,advanced:true});assert.equal(disabled.packs[0].spawnWeight,60);assert.equal(disabled.packs[1].spawnWeight,90);assert.equal(disabled.packs[2].spawnWeight,210);
 assert.throws(()=>applySpawnChances(c,{beginner:0,basic:0,advanced:0},{beginner:false,basic:false,advanced:false}),/100/);
});
test('zero masses, invalid totals and capacity fail without rescaling absolute overrides',()=>{
 const c=base();c.packs.forEach(p=>{p.spawnWeight=0;});const next=applySpawnChances(c,{beginner:100,basic:0,advanced:0},enabled(c));assert.equal(next.packs[0].spawnWeight,100);
 assert.throws(()=>applySpawnChances(base(),{beginner:30,basic:30,advanced:30},enabled(c)),/100/);
 c.packs.forEach(p=>{p.spawnWeight=1000000;});assert.throws(()=>applySpawnChances(c,{beginner:100,basic:0,advanced:0},enabled(c)),/capacity/);assert.equal(c.packs[1].spawnWeight,1000000);
});
test('deleting an unpublished definition cleans references and keeps compatibility/completion valid',()=>{
 const published=upgradeDefaults(),draft=structuredClone(published),extra={...draft.definitions[0],id:'draft_offer',type:'tapPercent'};draft.definitions.push(extra);draft.shops[0].upgrades.push(extra.id);
 const next=deleteDraftUpgrade(draft,'draft_offer',published);assert.deepEqual(next,published);assert.deepEqual(validateUpgrades(next,published),[]);assert.equal(draft.definitions.length,published.definitions.length+1);
});
test('deletion rejects published and historically unverified IDs and the last offer',()=>{
 const c=upgradeDefaults();assert.throws(()=>deleteDraftUpgrade(c,c.definitions[0].id,c),/published or historically/);
 const one={...c,shops:[{...c.shops[0],upgrades:[c.definitions[0].id]}],definitions:[c.definitions[0]]};assert.throws(()=>deleteDraftUpgrade(one,one.definitions[0].id,null),/last offer/);
 assert.throws(()=>deleteDraftUpgrade(c,'missing',null),/not found/);
});
