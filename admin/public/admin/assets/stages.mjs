import {economyReport} from './economy.mjs';

export const maxStage = 1000000;
const defaultWeights = {beginner:60,basic:25,advanced:10,premium:4,legendary:1};
const object = value => {
    if (Array.isArray(value) && value.length === 0) return {};
    if (!value || typeof value !== 'object' || Array.isArray(value)) throw Error('Expected a stage object.');
    return value;
};
const rows = (value, max, empty = false) => {
    if (!Array.isArray(value) || value.length > max || (!empty && !value.length)) throw Error('Invalid stage list.');
    return value.map(object);
};
const number = (value,min,max,integer=false) => {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < min || value > max || (integer && !Number.isInteger(value))) throw Error(`Expected ${integer?'a whole number':'a number'} between ${min} and ${max}.`);
    return value;
};
const keys = (value, allowed) => { if (Object.keys(value).some(key => !allowed.includes(key))) throw Error('Unknown stage configuration field.'); };

export function stageDefaults(catalog) {
    const packUnlocks = Object.fromEntries(catalog.packs.map(p => [p.id,({beginner:1,basic:3,advanced:6,premium:10,legendary:15})[p.id]??1]));
    if(!catalog.packs.some(p=>p.spawnEnabled!==false&&(p.spawnWeight??defaultWeights[p.id]??1)>0&&packUnlocks[p.id]===1)) {
        const first=catalog.packs.find(p=>p.spawnEnabled!==false&&(p.spawnWeight??defaultWeights[p.id]??1)>0);
        if(first)packUnlocks[first.id]=1;
    }
    return {schemaVersion:1,ranges:[{from:1,to:maxStage,packs:{base:5,growth:0,cap:1000},durability:{base:1,growth:.04,cap:50},rewards:{base:1,growth:.01,cap:5}}],packUnlocks,overrides:[],milestones:[{stage:5,coins:50},{stage:10,coins:150},{stage:15,coins:300}]};
}

export function stageValues(config, stage) {
    number(stage,1,maxStage,true);
    const range=config.ranges.find(r=>stage>=r.from&&stage<=r.to);
    if(!range)throw Error('Stage is not covered by a range.');
    const override=config.overrides.find(r=>r.stage===stage)??{};
    const curve=key=>Math.min(range[key].cap,range[key].base+(stage-range.from)*range[key].growth);
    const milestone=config.milestones.find(m=>m.stage===stage);
    return {stage,required:override.packsRequired??Math.ceil(curve('packs')),durability:override.durability??curve('durability'),rewards:override.rewards??curve('rewards'),coins:milestone?.coins??0,cards:object(milestone?.cards??{})};
}

export function stagePool(catalog,config,stage) {
    const range=config.ranges.find(r=>stage>=r.from&&stage<=r.to);
    if(!range)throw Error('Stage is not covered by a range.');
    const override=config.overrides.find(r=>r.stage===stage)??{};
    const eligible=override.eligiblePacks??range.eligiblePacks;
    const weights={...object(range.spawnWeights??{}),...object(override.spawnWeights??{})};
    return catalog.packs.map(pack=>({pack,weight:weights[pack.id]??pack.spawnWeight??defaultWeights[pack.id]??1})).filter(({pack,weight})=>pack.spawnEnabled!==false&&(config.packUnlocks?.[pack.id]??1)<=stage&&(!eligible||eligible.includes(pack.id))&&weight>0);
}

export function validateStages(catalog, raw) {
    try {
        const data=object(raw);keys(data,['schemaVersion','ranges','packUnlocks','overrides','milestones']);
        if(data.schemaVersion!==1)throw Error('Unsupported stage schema version.');
        const ranges=rows(data.ranges,64),overrides=rows(data.overrides,256,true),milestones=rows(data.milestones,256,true);
        const ids=catalog.packs.map(p=>p.id),cards=catalog.cards.filter(c=>c.enabled).map(c=>c.id);
        let next=1;const boundaries=new Set([1,maxStage]);
        for(const range of ranges){
            keys(range,['from','to','packs','durability','rewards','eligiblePacks','spawnWeights']);
            if(number(range.from,1,maxStage,true)!==next)throw Error('Ranges must be ordered and contiguous from stage 1.');
            boundaries.add(next);next=number(range.to,next,maxStage,true)+1;
            for(const [key,max] of Object.entries({packs:1000000,durability:1000,rewards:100})){
                const c=object(range[key]);keys(c,['base','growth','cap']);const base=number(c.base,1,max);number(c.growth,0,max);number(c.cap,base,max);
            }
        }
        if(next!==maxStage+1)throw Error('Ranges must cover stages 1 through 1000000.');
        for(const [id,unlock] of Object.entries(object(data.packUnlocks??{}))){if(!ids.includes(id))throw Error('Unknown pack unlock.');boundaries.add(number(unlock,1,maxStage,true));}
        for(const list of [overrides,milestones]){const seen=new Set();for(const row of list){const n=number(row.stage,1,maxStage,true);if(seen.has(n))throw Error('Duplicate stage override or milestone.');seen.add(n);}}
        for(const row of overrides){keys(row,['stage','packsRequired','durability','rewards','eligiblePacks','spawnWeights']);boundaries.add(row.stage);if(row.stage<maxStage)boundaries.add(row.stage+1);if(Object.hasOwn(row,'packsRequired'))number(row.packsRequired,1,1000000,true);for(const [key,max] of Object.entries({durability:1000,rewards:100}))if(Object.hasOwn(row,key))number(row[key],1,max);}
        for(const row of [...ranges,...overrides]){
            if(Object.hasOwn(row,'eligiblePacks')&&(!Array.isArray(row.eligiblePacks)||!row.eligiblePacks.length||row.eligiblePacks.length>100||new Set(row.eligiblePacks).size!==row.eligiblePacks.length||row.eligiblePacks.some(id=>!ids.includes(id))))throw Error('Invalid eligible pack pool.');
            for(const [id,weight] of Object.entries(object(row.spawnWeights??{}))){if(!ids.includes(id))throw Error('Unknown pack weight.');number(weight,0,1000000);}
        }
        for(const row of milestones){keys(row,['stage','coins','cards']);number(row.coins,0,1000000000,true);for(const [id,count] of Object.entries(object(row.cards??{}))){if(!cards.includes(id))throw Error('Unknown or disabled milestone card.');number(count,1,100,true);}}
        for(const stage of boundaries)if(!stagePool(catalog,data,stage).length)throw Error(`Stage ${stage} has no unlocked positive-weight spawn pool.`);
        return [];
    } catch(error){return [error.message];}
}

export function stagePreview(catalog,config,stage,world=null) {
    const values=stageValues(config,stage);let pool=stagePool(catalog,config,stage);
    if(world){pool=pool.filter(p=>world.eligiblePacks.includes(p.pack.id)).map(p=>({...p,weight:world.spawnWeights[p.pack.id]??p.weight})).filter(p=>p.weight>0);values.durability*=world.durability;values.coins=Math.floor(values.coins*world.coins);catalog={...catalog,cards:catalog.cards.map(c=>({...c,saleValue:Math.floor(c.saleValue*world.coins)}))};}
    const packs=catalog.packs.map(pack=>({...pack,spawnEnabled:pool.some(p=>p.pack.id===pack.id),spawnWeight:pool.find(p=>p.pack.id===pack.id)?.weight??0,tapsRequired:Math.min(1000000000,Math.ceil(pack.tapsRequired*values.durability)),minCards:Math.min(100,Math.max(1,Math.floor(pack.minCards*values.rewards+1e-9))),maxCards:Math.min(100,Math.max(1,Math.floor(pack.maxCards*values.rewards+1e-9)))}));
    const economy=economyReport({...catalog,packs});
    const milestoneCardIncome=Object.entries(values.cards).reduce((sum,[id,count])=>sum+(catalog.cards.find(c=>c.id===id)?.saleValue??0)*count,0);
    return {...values,...economy,milestoneCardIncome,expectedStageIncome:economy.sale===null?null:economy.sale*values.required+values.coins+milestoneCardIncome,baselineTapSeconds:economy.progress*values.required/4};
}
