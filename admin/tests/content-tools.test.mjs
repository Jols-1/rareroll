import test from 'node:test';
import assert from 'node:assert/strict';
import {bulkCards, duplicateCard, filterCards, poolSummary, savePackPool} from '../public/admin/assets/content-tools.mjs';

const fixture = () => ({schemaVersion:1, ownerNote:'Unpublished owner edit', worlds:{owner:'unchanged'},
    rarities:[{id:'common',name:'Common'},{id:'rare',name:'Rare'}],
    packs:[{id:'old',name:'Old',price:42,odds:{common:100,rare:0},minCards:1,maxCards:2}],
    cards:Array.from({length:85}, (_,i) => ({id:`card_${i}`,name:`Card ${i}`,rarity:i%2?'rare':'common',enabled:i!==2,
        saleValue:12,art:'/assets/sprout.svg',packs:['old'],ownerField:{keep:i}}))});
const pack = {id:'new_pack',name:'New pack',price:10,minCards:1,maxCards:3,tapsRequired:10,odds:{common:50,rare:50},spawnWeight:1,spawnEnabled:true};

test('pack and 85 memberships form one independent draft; disabled status and unknown owner fields survive', () => {
    const before=fixture(),original=structuredClone(before);
    const draft=savePackPool(before,pack,before.cards.map(card=>card.id));
    assert.deepEqual(before,original);
    assert.equal(draft.packs.length,2);
    assert.equal(draft.cards.filter(card=>card.packs.includes('new_pack')).length,85);
    assert.equal(draft.cards[2].enabled,false);
    assert.deepEqual(draft.worlds,before.worlds);
    assert.equal(draft.ownerNote,before.ownerNote);
    draft.cards.forEach((card,i)=>assert.deepEqual({...card,packs:['old']},before.cards[i]));
    const edited=savePackPool(draft,{...pack,name:'Updated'},['card_0'],'new_pack');
    assert.equal(edited.cards[1].packs.includes('new_pack'),false);
    assert.deepEqual(edited.cards[1].packs,['old']);
    assert.throws(()=>savePackPool(before,pack,['missing']));
    assert.throws(()=>savePackPool(draft,pack,[]));
});

test('bulk membership is idempotent and never changes global enabled state or unrelated cards', () => {
    const before=fixture();before.packs.push(pack);
    const added=bulkCards(before,['card_1','card_2'],{action:'assign',pack:'new_pack'});
    const twice=bulkCards(added,['card_1','card_2'],{action:'assign',pack:'new_pack'});
    assert.deepEqual(twice,added);assert.equal(twice.cards[2].enabled,false);
    assert.deepEqual(twice.cards[3],before.cards[3]);
    const removed=bulkCards(twice,['card_2'],{action:'remove',pack:'new_pack'});
    assert.deepEqual(removed.cards[2],before.cards[2]);
    assert.equal(bulkCards(before,['card_1'],{action:'disable'}).cards[1].enabled,false);
    assert.equal(bulkCards(before,['card_2'],{action:'enable'}).cards[2].enabled,true);
    assert.equal(bulkCards(before,['card_1'],{action:'value',value:0}).cards[1].saleValue,0);
    for(const value of [-1,1.5,NaN,1000000001])assert.throws(()=>bulkCards(before,['card_1'],{action:'value',value}));
    assert.throws(()=>bulkCards(before,['missing'],{action:'disable'}));
});

test('search/filter/sort and explicit full-result selection work beyond a visible page', () => {
    const catalog=fixture();
    assert.equal(filterCards(catalog).length,85);
    assert.equal(filterCards(catalog,{status:'disabled',pack:'old'}).length,1);
    assert.equal(filterCards(catalog,{search:'Card 2',rarity:'rare'}).length,5);
    catalog.cards[7].saleValue=100;
    assert.equal(filterCards(catalog,{sort:'value'})[0].id,'card_7');
});

test('duplicates require new IDs and preserve original memberships and immutable art references', () => {
    const original=fixture(),draft=duplicateCard(original,'card_2','copy_card');
    assert.equal(draft.cards.at(-1).enabled,false);
    assert.deepEqual(draft.cards.at(-1).packs,['old']);
    assert.equal(draft.cards.at(-1).art,original.cards[2].art);
    for(const id of ['card_0','bad id','UPPER',''])assert.throws(()=>duplicateCard(original,'card_0',id));
    const duplicatePack=savePackPool(original,{...pack,id:'copied_pack'},['card_0','card_2']);
    assert.deepEqual(duplicatePack.cards[2].packs,['old','copied_pack']);
    assert.equal(duplicatePack.cards[2].enabled,false);
});

test('pool estimates use enabled per-rarity means and distinguish invalid/empty pools', () => {
    const catalog=fixture(),ids=['card_0','card_1','card_2'];
    const report=poolSummary(catalog,pack,ids);
    assert.equal(report.selected,3);assert.equal(report.enabled,2);assert.equal(report.disabled,1);
    assert.equal(report.expectedCoins,24);assert.equal(report.expectedCards,2);
    assert.equal(poolSummary(catalog,pack,['card_0','card_2']).expectedCoins,null);
    assert.equal(poolSummary(catalog,{...pack,odds:{common:20,rare:20}},ids).valid,false);
});
