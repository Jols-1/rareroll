import {stageDefaults,stagePool} from './stages.mjs?phase12-1';
const idPattern=/^[a-z][a-z0-9_]{0,63}$/;
const object=v=>{if(Array.isArray(v)&&v.length===0)return {};if(!v||typeof v!=='object'||Array.isArray(v))throw Error('Expected an object.');return v;};
const number=(v,min,max,integer=false)=>{if(typeof v!=='number'||!Number.isFinite(v)||v<min||v>max||(integer&&!Number.isInteger(v)))throw Error('World numeric value out of bounds.');};
const keys=(v,allowed)=>{if(Object.keys(v).some(k=>!allowed.includes(k)))throw Error('Unknown world fields.');};
export const worldDefaults=catalog=>({schemaVersion:1,worlds:[['workshop','Workshop',1],['enchanted_forest','Enchanted Forest',25],['crystal_cavern','Crystal Cavern',50]].map(([id,name,startStage])=>({id,name,startStage,description:'Continue discovering packs.',eligiblePacks:catalog.packs.map(p=>p.id),spawnWeights:{},background:null,durability:1,coins:1}))});
export const worldAt=(config,stage)=>config.worlds.findLast(w=>w.startStage<=stage);
export function worldPool(catalog,stages,config,stage){const world=worldAt(config,stage);return stagePool(catalog,stages,stage).filter(p=>world.eligiblePacks.includes(p.pack.id)).map(p=>({...p,weight:object(world.spawnWeights)[p.pack.id]??p.weight})).filter(p=>p.weight>0);}
export function validateWorlds(catalog,raw){
 const d=object(raw);keys(d,['schemaVersion','worlds']);if(d.schemaVersion!==1||!Array.isArray(d.worlds)||!d.worlds.length||d.worlds.length>64)throw Error('Invalid worlds schema.');
 const ids=new Set(),packIds=catalog.packs.map(p=>p.id),stages=catalog.stages??stageDefaults(catalog);let prior=0;
 const points=new Set([1,1000000,...stages.ranges.map(r=>r.from),...Object.values(stages.packUnlocks??{})]);for(const o of stages.overrides){points.add(o.stage);if(o.stage<1000000)points.add(o.stage+1);}
 for(const v of d.worlds){keys(object(v),['id','name','description','startStage','eligiblePacks','spawnWeights','background','durability','coins']);
  if(typeof v.id!=='string'||!idPattern.test(v.id)||ids.has(v.id)||typeof v.name!=='string'||!v.name.trim()||v.name.length>80||typeof v.description!=='string'||v.description.length>1000)throw Error('Invalid world identity.');ids.add(v.id);
  number(v.startStage,1,1000000,true);if((!prior&&v.startStage!==1)||v.startStage<=prior)throw Error('World stages must increase from Stage 1.');prior=v.startStage;points.add(v.startStage);
  if(!Array.isArray(v.eligiblePacks)||!v.eligiblePacks.length||v.eligiblePacks.length>100||new Set(v.eligiblePacks).size!==v.eligiblePacks.length||v.eligiblePacks.some(id=>!packIds.includes(id)))throw Error('Invalid eligible packs.');
  for(const [id,weight] of Object.entries(object(v.spawnWeights))){if(!v.eligiblePacks.includes(id))throw Error('Unknown weighted pack.');number(weight,0,1000000);}
  number(v.durability,.1,100);number(v.coins,.1,100);
  if(v.background!==null&&(typeof v.background!=='string'||!/^([/]assets[/](sprout|moon|ember|grove|compass|crown|sun)[.]svg|[/]art[.]php[?]id=[a-f0-9]{32}[.](png|jpg|webp))$/.test(v.background)))throw Error('Invalid world background.');
 }
 for(const n of points)if(!worldPool(catalog,stages,d,n).length)throw Error('World at Stage '+n+' has no eligible free pack.');return d;
}
