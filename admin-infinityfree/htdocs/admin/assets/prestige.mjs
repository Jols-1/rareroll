import {preserveRecordWorkspace,mountRecordWorkspace} from './record-workspace.mjs';
import {decorateProgression} from './studio-controls.mjs?v=phase12-5d';
export const prestigeDefaults=()=>({schemaVersion:1,firstStage:50,stageIncrease:25,coinBonus:.05,tapBonus:.05,specialChanceBonus:.001,maxSpecialChanceBonus:.25});
export function validatePrestige(data){
 const defaults=prestigeDefaults();
 if(!data||typeof data!=='object'||Array.isArray(data)||Object.keys(data).some(k=>!Object.hasOwn(defaults,k))||Object.keys(defaults).some(k=>!Object.hasOwn(data,k)))throw Error('Invalid prestige fields.');
 if(data.schemaVersion!==1)throw Error('Unsupported prestige schema.');
 for(const [key,min,max] of [['firstStage',2,1000000],['stageIncrease',0,1000000]])if(!Number.isInteger(data[key])||data[key]<min||data[key]>max)throw Error(`Invalid ${key}.`);
 for(const key of ['coinBonus','tapBonus','specialChanceBonus','maxSpecialChanceBonus'])if(typeof data[key]!=='number'||!Number.isFinite(data[key])||data[key]<0||data[key]>1)throw Error(`Invalid ${key}.`);
 if(data.specialChanceBonus>data.maxSpecialChanceBonus)throw Error('Acquisition increment exceeds cap.');
 return data;
}
export function mountPrestigeEditor(root,catalog,{save,dirty}){
 const workspace=preserveRecordWorkspace(root);
 let data,invalid=false;try{data=validatePrestige(catalog.prestige??prestigeDefaults());}catch{data=prestigeDefaults();invalid=true;}let saving=false;
 const fields=[['firstStage','First stage',2,1000000,'1'],['stageIncrease','Stage increase',0,1000000,'1'],['coinBonus','Coins (%)',0,1,'any'],['tapBonus','Tap power (%)',0,1,'any'],['specialChanceBonus','Acquisition (+pp)',0,1,'any'],['maxSpecialChanceBonus','Acquisition cap (pp)',0,1,'any']];
 root.innerHTML='<form class="panel"><h2>Requirements & rewards</h2><div class="form-grid">'+fields.map(([key,label,min,max,step])=>`<label>${label}<input name="${key}" type="number" min="${min}" max="${step==='any'?100:max}" step="${step}" value="${step==='any'?data[key]*100:data[key]}" required></label>`).join('')+'</div><p>Total acquisition chance ≤100%.</p><p class="error" role="alert"></p><button class="button primary" type="submit">Save rebirth</button></form>';
 if(invalid)root.querySelector('[role=alert]').textContent='Stored draft rules are invalid; provisional defaults are shown. Save valid rules before publishing.';
 decorateProgression(root);root.querySelector('form > details').open=true;
 const form=root.querySelector('form');
 mountRecordWorkspace(root,{state:workspace,records:[{key:'rebirth',node:form.querySelector('details'),title:()=> 'Rebirth requirements & bonuses',summary:()=> 'Stage '+form.elements.firstStage.value+' / +'+form.elements.stageIncrease.value+' per rebirth'}],title:'Rebirth'});form.addEventListener('input',dirty);
 form.addEventListener('submit',async event=>{event.preventDefault();if(saving)return;const next={schemaVersion:1};for(const [key] of fields)next[key]=Number(new FormData(form).get(key))/(key==='firstStage'||key==='stageIncrease'?1:100);const button=form.querySelector('[type=submit]');saving=true;button.disabled=true;try{validatePrestige(next);await save(next);}catch(error){root.querySelector('[role=alert]').textContent=error.message;}finally{saving=false;button.disabled=false;}});
}

export function prestigeScenario(config,count){
 validatePrestige(config);if(!Number.isInteger(count)||count<0||count>1000000)throw Error('Invalid rebirth count.');
 return {coins:count*config.coinBonus,taps:count*config.tapBonus,special:Math.min(count*config.specialChanceBonus,config.maxSpecialChanceBonus)};
}
