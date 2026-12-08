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
 let data,invalid=false;try{data=validatePrestige(catalog.prestige??prestigeDefaults());}catch{data=prestigeDefaults();invalid=true;}let saving=false;
 const fields=[['firstStage','First required stage',2,1000000,'1'],['stageIncrease','Extra stages per rebirth',0,1000000,'1'],['coinBonus','Coin income bonus per rebirth (0.05 = 5%)',0,1,'any'],['tapBonus','Manual power bonus per rebirth (0.05 = 5%)',0,1,'any'],['specialChanceBonus','Acquisition chance bonus per rebirth (0.001 = 0.1 percentage point)',0,1,'any'],['maxSpecialChanceBonus','Maximum accumulated acquisition bonus (0.25 = 25 percentage points)',0,1,'any']];
 root.innerHTML='<form class="panel"><h2>Rebirth rules</h2><p>Earned bonuses stay in player saves. Edits govern future rebirth rewards. Requirements stop increasing at Stage 1,000,000. Final acquisition probability never exceeds 100%.</p><div class="form-grid">'+fields.map(([key,label,min,max,step])=>`<label>${label}<input name="${key}" type="number" min="${min}" max="${max}" step="${step}" value="${data[key]}" required></label>`).join('')+'</div><p>Rebirth resets coins, stages, ordinary inventory, upgrades, automation and pack state. Permanent special-card ownership, discoveries, lifetime statistics, earned bonuses and preferences remain; owned special-card levels return to 1.</p><p class="error" role="alert"></p><button class="button primary" type="submit">Save prestige to draft</button></form>';
 if(invalid)root.querySelector('[role=alert]').textContent='Stored draft rules are invalid; provisional defaults are shown. Save valid rules before publishing.';
 const form=root.querySelector('form');form.addEventListener('input',dirty);
 form.addEventListener('submit',async event=>{event.preventDefault();if(saving)return;const next={schemaVersion:1};for(const [key] of fields)next[key]=Number(new FormData(form).get(key));const button=form.querySelector('button');saving=true;button.disabled=true;try{validatePrestige(next);await save(next);}catch(error){root.querySelector('[role=alert]').textContent=error.message;}finally{saving=false;button.disabled=false;}});
}

export function prestigeScenario(config,count){
 validatePrestige(config);if(!Number.isInteger(count)||count<0||count>1000000)throw Error('Invalid rebirth count.');
 return {coins:count*config.coinBonus,taps:count*config.tapBonus,special:Math.min(count*config.specialChanceBonus,config.maxSpecialChanceBonus)};
}
