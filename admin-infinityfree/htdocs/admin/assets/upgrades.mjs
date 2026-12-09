import {upgradeDefaults} from './upgrade-defaults.mjs';
export {upgradeDefaults};
export const upgradeTypes=['tapFlat','tapPercent','criticalChance','criticalBonus','autoTapper','autoPercent'];
export const maxMoney=9007199254740991;
const object=v=>{if(!v||typeof v!=='object'||Array.isArray(v))throw Error('Expected upgrade object.');return v;};
const keys=(v,allowed)=>{if(Object.keys(v).some(k=>!allowed.includes(k)))throw Error('Unknown upgrade field.');};
const list=(v,max)=>{if(!Array.isArray(v)||!v.length||v.length>max)throw Error('Invalid upgrade list.');return v.map(object);};
const number=(v,min,max,integer=false)=>{if(typeof v!=='number'||!Number.isFinite(v)||v<min||v>max||(integer&&!Number.isInteger(v)))throw Error('Invalid upgrade number.');return v;};
const id=v=>{if(typeof v!=='string'||!(/^[a-z][a-z0-9_]{0,63}$/).test(v))throw Error('Invalid stable upgrade ID.');return v;};
const text=(v,max,empty=false)=>{if(typeof v!=='string'||new TextEncoder().encode(v).length>max||(!empty&&!v.trim())||(/[\x00-\x08\x0b\x0c\x0e-\x1f]/).test(v))throw Error('Invalid upgrade text.');};
export function upgradeCosts(definition){
 let cost=definition.baseCost;const costs=[];
 for(let n=0;n<definition.maxLevel;n++){costs.push(cost);cost=cost>maxMoney/definition.costGrowth?maxMoney+1:Math.ceil(cost*definition.costGrowth);}
 return costs;
}
export function bulkQuote(definition,level,quantity,coins){
 number(level,0,definition.maxLevel,true);number(coins,0,maxMoney,true);
 if(![0,1,10,100].includes(quantity))throw Error('Choose x1, x10, x100 or MAX.');
 const costs=upgradeCosts(definition),limit=quantity===0?definition.maxLevel-level:Math.min(quantity,definition.maxLevel-level);
 let count=0,total=0;
 while(count<limit){const cost=costs[level+count];if(cost>maxMoney-total||(quantity===0&&cost>coins-total))break;total+=cost;count++;}
 return {fromLevel:level,toLevel:level+count,quantity:count,cost:total,affordable:count>0&&count===limit&&total<=coins||quantity===0&&count>0&&total<=coins,maxed:level===definition.maxLevel,
   currentEffect:definition.powerPerLevel*level,resultingEffect:definition.powerPerLevel*(level+count)};
}
export function upgradeCompatibility(next,previous){
 if(!previous)return [];
 if(!next)return ['Keep existing upgrade definitions; use historical rollback for recovery.'];
 for(const shop of previous.shops){const current=next.shops.find(s=>s.id===shop.id);if(!current||shop.upgrades.some(id=>!current.upgrades.includes(id)))return ['Keep existing shops and upgrade ownership.'];}
 for(const d of previous.definitions)if(next.definitions.find(n=>n.id===d.id)?.type!==d.type)return ['Keep existing upgrade IDs and effect types.'];
 return [];
}
export function validateUpgrades(raw,previous=null){
 try{
  const data=object(raw);keys(data,['schemaVersion','completionPercent','shops','definitions']);
  if(data.schemaVersion!==1)throw Error('Unsupported upgrade schema.');number(data.completionPercent,1,100,true);
  const definitions=list(data.definitions,128),shops=list(data.shops,32),byId=new Map(),totals=new Map();
  for(const d of definitions){
   keys(d,['id','name','description','type','maxLevel','baseCost','costGrowth','powerPerLevel','intervalMs']);id(d.id);text(d.name,80);text(d.description,300,true);
   if(byId.has(d.id))throw Error('Duplicate upgrade ID.');byId.set(d.id,d);
   if(!upgradeTypes.includes(d.type))throw Error('Unsupported effect type.');
   number(d.maxLevel,1,1000,true);number(d.baseCost,1,1000000000,true);number(d.costGrowth,1,10);number(d.powerPerLevel,.000001,1000000);
   if(d.type==='autoTapper')number(d.intervalMs,50,60000,true);else if(Object.hasOwn(d,'intervalMs'))throw Error('Intervals require an Auto Tapper.');
   let total=0;for(const cost of upgradeCosts(d)){if(cost>maxMoney-total)throw Error('Maximum level is not numerically affordable.');total+=cost;}totals.set(d.id,total);
  }
  const seen=new Set(),shopIds=new Set();
  for(const s of shops){
   keys(s,['id','name','description','completionPercent','upgrades']);id(s.id);text(s.name,80);text(s.description,300,true);
   if(shopIds.has(s.id))throw Error('Duplicate shop ID.');shopIds.add(s.id);number(s.completionPercent??data.completionPercent,1,100,true);
   if(!Array.isArray(s.upgrades)||!s.upgrades.length||s.upgrades.length>32)throw Error('A shop needs 1 to 32 upgrades.');
   for(const key of s.upgrades){if(!byId.has(key)||seen.has(key))throw Error('Each upgrade belongs to exactly one shop.');seen.add(key);}
   const required=Math.ceil(s.upgrades.length*(s.completionPercent??data.completionPercent)/100),costs=s.upgrades.map(id=>totals.get(id)).sort((a,b)=>a-b);
   let total=0;for(const cost of costs.slice(0,required)){if(cost>1000000000000-total)throw Error('Shop unlock path exceeds the provisional one-trillion-coin budget.');total+=cost;}
  }
  if(seen.size!==definitions.length)throw Error('Every definition needs a shop.');
  return upgradeCompatibility(data,previous);
 }catch(error){return [error.message];}
}
/** Remove only an unprotected draft offer, atomically validating its remaining unlock path. */
export function deleteDraftUpgrade(config,id,protectedConfig){
 const definition=config.definitions.find(d=>d.id===id),shop=config.shops.find(s=>s.upgrades.includes(id));
 if(!definition||!shop)throw Error('Upgrade not found. Reload the draft.');
 if(protectedConfig?.definitions.some(d=>d.id===id))throw Error('This published or historically unverified offer must remain in its shop. Retirement requires a versioned contract migration.');
 if(shop.upgrades.length===1)throw Error('Add another upgrade before deleting the last offer in this shop. A shop must keep at least one upgrade.');
 const next=structuredClone(config);
 next.definitions=next.definitions.filter(d=>d.id!==id);
 for(const item of next.shops)item.upgrades=item.upgrades.filter(key=>key!==id);
 const issues=validateUpgrades(next,protectedConfig);if(issues.length)throw Error(issues.join('\n'));
 return next;
}
export function upgradeTotals(config,levels={},helpers={}){
 for(const id of Object.keys(levels))if(!config.definitions.some(d=>d.id===id))throw Error('Unknown upgrade level ID.');
 const result={tapFlat:0,tapPercent:0,criticalChance:0,criticalBonus:1,autoTapper:0,autoPercent:0};
 for(const d of config.definitions){const level=levels[d.id]??0;number(level,0,d.maxLevel,true);result[d.type]+=(d.type==='autoTapper'?d.powerPerLevel*1000/d.intervalMs:d.powerPerLevel)*level;}
 result.tapPower=Math.min(1000000000,Math.max(1,Math.floor((1+result.tapFlat)*(1+result.tapPercent+.25*(helpers.swift_hand??0)))));
 result.autoDps=result.autoTapper*(1+result.autoPercent)*(1+.25*(helpers.clockwork_owl??0));result.criticalChance=Math.min(1,result.criticalChance);
 result.expectedSaleMultiplier=1+result.criticalChance*result.criticalBonus;return result;
}
export function upgradeOpeningSeconds(config,levels,progress,tapsPerSecond=4,tapBonus=0){
 number(tapsPerSecond,0,100);number(tapBonus,0,1000000);const totals=upgradeTotals(config,levels);
 const tapPower=Math.max(1,Math.min(1000000000,Math.floor((1+totals.tapFlat)*(1+totals.tapPercent+tapBonus))));
 if(!tapsPerSecond&&!totals.autoDps)return null;
 const enough=t=>{
  const manual=Math.floor(t*tapsPerSecond+1e-9)*tapPower;
  const automatic=config.definitions.filter(d=>d.type==='autoTapper').reduce((v,d)=>v+Math.floor((t+1e-10)/(d.intervalMs/1000))*d.powerPerLevel*(levels[d.id]??0),0);
  return manual+Math.floor(automatic*(1+totals.autoPercent)+1e-9)>=progress;
 };
 let low=0,high=1;while(!enough(high)){high*=2;if(high>1e20)return null;}
 for(let i=0;i<64;i++){const m=(low+high)/2;if(enough(m))high=m;else low=m;}
 return Math.ceil(high*1000000)/1000000;
}
