import test from 'node:test';
import assert from 'node:assert/strict';
import {balanceOdds,defaultOdds} from '../public/admin/assets/probability-editor.mjs';
import {spawnRows,updateSpawn} from '../public/admin/assets/spawn-controller.mjs';
import {stageDefaults,stagePreview} from '../public/admin/assets/stages.mjs';
import {worldDefaults} from '../public/admin/assets/worlds.mjs';
const ids=['common','rare','epic'];
const exact=odds=>assert.equal(Object.values(odds).reduce((n,v)=>n+Math.round(v*1e6),0),100e6);
test('Common default follows stable ID, not rarity order',()=>assert.deepEqual(defaultOdds([{id:'rare'},{id:'common'}]),{rare:0,common:100}));
test('Proportional balancing is deterministic, bounded and immutable',()=>{
 const old={common:80,rare:15,epic:5};const next=balanceOdds(old,ids,'common',60);assert.deepEqual(next,{common:60,rare:30,epic:10});assert.equal(old.common,80);
 for(let n=0;n<=100;n+=.137){const v=balanceOdds({common:33.333333,rare:33.333333,epic:33.333334},ids,'common',n);exact(v);assert.ok(Object.values(v).every(p=>p>=0&&p<=100));assert.deepEqual(v,balanceOdds({common:33.333333,rare:33.333333,epic:33.333334},ids,'common',n));}
});
test('Locks, zero pools and capacity failures',()=>{
 assert.deepEqual(balanceOdds({common:100,rare:0,epic:0},ids,'common',50),{common:50,rare:25,epic:25});
 const next=balanceOdds({common:80,rare:15,epic:5},ids,'common',60,['epic']);assert.deepEqual(next,{common:60,rare:35,epic:5});exact(next);
 assert.throws(()=>balanceOdds(next,ids,'epic',10,['epic']),/Unlock/);
 assert.throws(()=>balanceOdds(next,ids,'common',99,['epic']),/capacity/);
 assert.throws(()=>balanceOdds(next,ids,'common',50,['rare','epic']),/Unlock another/);
 assert.throws(()=>balanceOdds(next,ids,'rare',NaN),/0 to 100/);
 assert.throws(()=>balanceOdds({common:99,rare:.123456789,epic:.876543211},ids,'common',98,['rare']),/six decimal/);
});
const catalog={packs:['beginner','basic','extra'].map(id=>({id,name:id,tapsRequired:10,minCards:1,maxCards:1,price:10,odds:{common:100}})),rarities:[{id:'common'}],cards:[{id:'c',name:'c',enabled:true,rarity:'common',saleValue:12,packs:['beginner','basic','extra']} ]};
test('Spawn defaults, batch preservation and stage/world precedence match shared formulas',()=>{
 const c=structuredClone(catalog);c.owner='untouched';c.stages=stageDefaults(c);c.worlds=worldDefaults(c);c.stages.ranges[0].spawnWeights={beginner:3};c.stages.overrides=[{stage:10,spawnWeights:{basic:0}}];c.worlds.worlds[0].spawnWeights={basic:99};
 let report=spawnRows(c,1);assert.equal(report.rows[1].status,'Stage-locked');assert.equal(report.rows[0].base,60);
 report=spawnRows(c,10);assert.equal(report.rows[1].status,'Zero weight');const actual=stagePreview(c,c.stages,10,c.worlds.worlds[0]);for(const row of report.rows)assert.equal(row.probability,actual.rows.find(r=>r.id===row.id).probability);
 const next=updateSpawn(c,[{id:'extra',enabled:false,weight:15},{id:'beginner',enabled:true,weight:10}]);assert.deepEqual(next.stages,c.stages);assert.deepEqual(next.worlds,c.worlds);assert.equal(next.owner,'untouched');assert.equal(c.packs[2].spawnEnabled,undefined);assert.equal(spawnRows(next,10).rows[2].status,'Disabled');
 c.worlds.worlds[0].eligiblePacks=['beginner'];assert.equal(spawnRows(c,10).rows[2].status,'World-excluded');
 c.stages.overrides[0].eligiblePacks=['beginner'];assert.equal(spawnRows(c,10).rows[2].status,'Stage-excluded');
 assert.throws(()=>updateSpawn(c,[{id:'extra',enabled:true,weight:-1}]),/Weights/);
});
