import {readFileSync} from 'node:fs';
import {test} from 'node:test';
import assert from 'node:assert/strict';
import {stageValues,stagePool,validateStages,stagePreview,stageDefaults} from '../public/admin/assets/stages.mjs';

const rules=JSON.parse(readFileSync('test/features/pack_opening/stage_contract_fixture.json','utf8'));
const catalog=JSON.parse(readFileSync('test/features/pack_opening/catalog_fixture.json','utf8')).catalog;
test('shared stage fixture validates and exact boundary values match client rules',()=>{
    assert.deepEqual(validateStages(catalog,rules),[]);
    assert.deepEqual(stageValues(rules,1),{stage:1,required:5,durability:1,rewards:1,coins:0,cards:{}});
    assert.equal(stageValues(rules,5).coins,50);
    assert.equal(stageValues(rules,1000000).durability,50);
    assert.deepEqual(stagePool(catalog,rules,1).map(p=>p.pack.id),['beginner']);
    assert.deepEqual(stagePool(catalog,rules,3).map(p=>p.pack.id),['beginner','basic']);
    const preview=stagePreview(catalog,rules,1);
    assert.equal(preview.rows.find(p=>p.id==='beginner').probability,1);
    assert.equal(preview.rows.find(p=>p.id==='beginner').progress,10);
    assert.equal(preview.required,5);
});
test('stage-specific pools and relative overrides exclude locked packs',()=>{
    const config=structuredClone(rules);config.overrides=[{stage:3,eligiblePacks:['basic'],spawnWeights:{basic:7.5},packsRequired:7}];
    assert.deepEqual(validateStages(catalog,config),[]);
    assert.equal(stageValues(config,3).required,7);
    assert.equal(stagePool(catalog,config,3)[0].weight,7.5);
    assert.equal(stagePool(catalog,config,4).length,2);
});
test('all future pool change boundaries and unknown fields are checked',()=>{
    for(const patch of [{overrides:[{stage:2,eligiblePacks:['legendary']}]},{overrides:[{stage:1,spawnWeights:{beginner:0}}]},{packUnlocks:{beginner:2,basic:3,advanced:6,premium:10,legendary:15}},{privateNote:'private'},{milestones:[{stage:5,coins:1,cards:{unknown:1}}]}]){
        assert.notEqual(validateStages(catalog,{...structuredClone(rules),...patch}).length,0);
    }
});
test('historical/custom catalogs retain a valid fallback when beginner spawn is disabled',()=>{
    const copy=structuredClone(catalog);copy.packs[0].spawnEnabled=false;
    assert.deepEqual(validateStages(copy,stageDefaults(copy)),[]);
});
test('stage income includes one-time milestone cards at their actual sale values',()=>{
    const config=structuredClone(rules);
    config.milestones=[{stage:1,coins:77,cards:{pocket_sprout:2}}];
    const report=stagePreview(catalog,config,1);
    assert.equal(report.milestoneCardIncome,24);
    assert.equal(report.expectedStageIncome,report.sale*5+101);
});
