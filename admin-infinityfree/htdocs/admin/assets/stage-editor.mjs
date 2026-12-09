import {preserveRecordWorkspace,mountRecordWorkspace} from './record-workspace.mjs';
import {mountCardRewards,mountOverrides} from './stage-fields.mjs?v=phase12-5d';
import {decorateProgression} from './studio-controls.mjs?v=phase12-5d';
import {worldAt,worldDefaults} from './worlds.mjs';
import {stageDefaults,validateStages,stagePreview,maxStage} from './stages.mjs';

/** Shared-draft editor; publication stays in the established catalog workflow. */
export function mountStageEditor(root,catalog,{save,dirty}) {
    const esc=value=>String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
    let draft=structuredClone(catalog.stages??stageDefaults(catalog));
    let saving=false;
    const input=(label,name,value,min,max,step='1')=>`<label><span>${label}</span><input type="number" name="${name}" value="${esc(value)}" min="${min}" max="${max}" step="${step}" required></label>`;
    function render() {
        const workspace=preserveRecordWorkspace(root);
        root.innerHTML=`<form id="stages-form"><section class="panel"><h2>Ranges</h2><p>Base + growth per stage, up to the cap.</p><div id="stage-ranges">${draft.ranges.map((range,i)=>`<fieldset class="stage-range"><legend>Range ${i+1}</legend><div class="form-grid">${input('From',`r${i}-from`,range.from,1,maxStage)}${input('To',`r${i}-to`,range.to,1,maxStage)}</div><div class="table-scroll"><table><caption>Per-stage scaling</caption><thead><tr><th scope="col">Rule</th><th scope="col">Base</th><th scope="col">Per-stage growth</th><th scope="col">Cap</th></tr></thead><tbody>${[['packs','Packs',1000000],['durability','HP ×',1000],['rewards','Cards ×',100]].map(([key,label,max])=>`<tr><th scope="row">${label}</th>${['base','growth','cap'].map(field=>`<td>${input(`${label}: ${field}`,`r${i}-${key}-${field}`,range[key][field],field==='growth'?0:1,max,'any').replace('<label>','<label class="table-field">')}</td>`).join('')}</tr>`).join('')}</tbody></table></div><details><summary>Eligible packs & weight overrides</summary><p>Disabled packs stay excluded. Blank = inherit.</p>${catalog.packs.map(pack=>`<div class="form-grid"><label class="check"><input type="checkbox" name="r${i}-eligible" value="${esc(pack.id)}" ${!range.eligiblePacks||range.eligiblePacks.includes(pack.id)?'checked':''}>${esc(pack.name)}</label><label>${esc(pack.name)} weight<input type="number" name="r${i}-weight-${esc(pack.id)}" value="${esc(range.spawnWeights?.[pack.id]??'')}" min="0" max="1000000" step="any" placeholder="Inherit"></label></div>`).join('')}</details><button type="button" class="button" data-remove-range="${i}" ${draft.ranges.length===1?'disabled':''}>Remove range ${i+1}</button></fieldset>`).join('')}</div><button type="button" class="button" id="add-stage-range">Add range</button></section>
        <section class="panel"><h2>Pack unlocks</h2><p>Unlisted packs start at Stage 1.</p><div class="form-grid">${catalog.packs.map(p=>input(esc(p.name),`unlock-${p.id}`,draft.packUnlocks?.[p.id]??1,1,maxStage)).join('')}</div></section>
        <section class="panel"><h2>Milestones</h2><p>Paid once. Past milestones never replay.</p>${draft.milestones.map((m,i)=>`<fieldset class="stage-range"><legend>Milestone ${i+1}</legend><div class="form-grid">${input('Stage',`m${i}-stage`,m.stage,1,maxStage)}${input('Coins',`m${i}-coins`,m.coins,0,1000000000)}</div><div data-milestone-cards="${i}"></div><button type="button" class="button" data-remove-milestone="${i}">Remove milestone ${i+1}</button></fieldset>`).join('')}<button type="button" class="button" id="add-stage-milestone">Add milestone</button></section>
        <section class="panel"><h2>Stage overrides</h2><div id="stage-overrides"></div></section>
        <section class="panel"><h2>Preview</h2><div class="form-grid">${input('Stage','previewStage',1,1,maxStage)}<label>Taps / sec<input name="tapRate" type="number" value="4" min="0.1" max="100" step="any" required></label></div><button type="button" class="button" id="preview-stages">Preview</button><div id="stage-preview" role="status"></div></section>
        <section class="panel"><p id="stages-error" class="error" role="alert"></p><button class="button primary" id="save-stages" type="submit">Save stages</button></section></form>`;
        const sections=[...root.querySelector('form').children].filter(el=>el.tagName==='SECTION');
        const columns=document.createElement('div');columns.className='stage-tuning-columns';const left=document.createElement('div'),right=document.createElement('div');
        sections[0].before(columns);columns.append(left,right);[0,3].forEach(i=>left.append(sections[i]));[1,2,4].forEach(i=>right.append(sections[i]));
        decorateProgression(root,{timeline:draft.ranges.map(range=>({name:'Stages '+range.from+' to '+range.to,detail:range.packs.base+' initial packs / durability x'+range.durability.base}))});
        root.querySelectorAll('section.panel').forEach(section=>{if(!section.children.length&&!section.textContent.trim())section.remove();});
        const overrides=mountOverrides(root.querySelector('#stage-overrides'),catalog,draft.overrides,{dirty});
        const rewards=draft.milestones.map((m,i)=>mountCardRewards(root.querySelector(`[data-milestone-cards="${i}"]`),catalog,m.cards,{dirty}));
        const form=root.querySelector('form');
        form.addEventListener('input',event=>{if(!['previewStage','tapRate'].includes(event.target.name))dirty();});
        function collect() {
            const fields=new FormData(form);
            const ranges=draft.ranges.map((r,i)=>{
                const result={...structuredClone(r),from:Number(fields.get(`r${i}-from`)),to:Number(fields.get(`r${i}-to`))};
                for(const key of ['packs','durability','rewards'])result[key]=Object.fromEntries(['base','growth','cap'].map(k=>[k,Number(fields.get(`r${i}-${key}-${k}`))]));
                const eligible=fields.getAll(`r${i}-eligible`);if(r.eligiblePacks||eligible.length!==catalog.packs.length)result.eligiblePacks=[...(r.eligiblePacks??[]).filter(id=>eligible.includes(id)),...eligible.filter(id=>!r.eligiblePacks?.includes(id))];
                const weights=Object.fromEntries(catalog.packs.filter(p=>fields.get(`r${i}-weight-${p.id}`)!=='').map(p=>[p.id,Number(fields.get(`r${i}-weight-${p.id}`))]));if(Object.keys(weights).length||r.spawnWeights)result.spawnWeights=Object.keys(weights).length===Object.keys(r.spawnWeights??{}).length&&Object.entries(weights).every(([id,value])=>r.spawnWeights?.[id]===value)?structuredClone(r.spawnWeights):weights;
                return result;
            });
            const unlocks={...draft.packUnlocks};for(const pack of catalog.packs){const n=Number(fields.get(`unlock-${pack.id}`));if(Object.hasOwn(draft.packUnlocks,pack.id)||n!==1)unlocks[pack.id]=n;}
            return {...draft,schemaVersion:1,ranges,packUnlocks:unlocks,overrides:overrides.read(),milestones:draft.milestones.map((m,i)=>{const cards=rewards[i].read();return {...m,stage:Number(fields.get(`m${i}-stage`)),coins:Number(fields.get(`m${i}-coins`)),...(cards===undefined?{}:{cards})};})};
        }
        function act(callback) { if(saving)return;try{draft=collect();callback();dirty();render();}catch(error){root.querySelector('#stages-error').textContent=error.message;} }
        root.querySelector('#add-stage-range').onclick=()=>act(()=>{if(draft.ranges.length>=64)throw Error('At most 64 ranges.');const last=draft.ranges.at(-1);if(last.to<=last.from)throw Error('Split a range containing at least two stages.');const from=last.from+Math.floor((last.to-last.from+1)/2);const next={...structuredClone(last),from};last.to=from-1;draft.ranges.push(next);});
        root.querySelectorAll('[data-remove-range]').forEach(button=>{button.onclick=()=>act(()=>{const index=Number(button.dataset.removeRange);const [removed]=draft.ranges.splice(index,1);if(index>0)draft.ranges[index-1].to=removed.to;else draft.ranges[0].from=removed.from;});});
        root.querySelector('#add-stage-milestone').onclick=()=>act(()=>{if(draft.milestones.length>=256)throw Error('At most 256 milestones.');draft.milestones.push({stage:Math.min(maxStage,(draft.milestones.at(-1)?.stage??0)+5),coins:50});});
        root.querySelectorAll('[data-remove-milestone]').forEach(button=>{button.onclick=()=>act(()=>{draft.milestones.splice(Number(button.dataset.removeMilestone),1);});});
        root.querySelector('#preview-stages').onclick=()=>{
            try {
                const candidate=collect(),issues=validateStages(catalog,candidate);if(issues.length)throw Error(issues.join('\n'));
                const stage=Number(form.elements.previewStage.value),rate=Number(form.elements.tapRate.value);if(!Number.isFinite(rate)||rate<.1||rate>100)throw Error('Enter a tap rate between 0.1 and 100.');
                const preview=stagePreview(catalog,candidate,stage,worldAt(catalog.worlds??worldDefaults(catalog),stage));
                root.querySelector('#stage-preview').innerHTML=`<h3>Stage ${stage} · ${preview.required} packs</h3><p>Durability ×${preview.durability} · card quantity ×${preview.rewards} · milestone ${preview.coins} coins</p><p>Expected ${preview.expectedStageIncome?.toFixed(2)??'invalid'} ordinary/milestone coins per stage (including milestone cards sold at base value). Estimated manual work: ${(preview.progress*preview.required/rate).toFixed(2)} seconds at ${rate} taps/sec, power 1. Opening presentation time, automation, helpers and bonuses require the Dart simulator.</p><div class="table-scroll"><table><thead><tr><th scope="col">Pack</th><th scope="col">Chance</th><th scope="col">Durability</th><th scope="col">Mean cards</th><th scope="col">Mean coins</th></tr></thead><tbody>${preview.rows.filter(r=>r.probability>0).map(r=>`<tr><th scope="row"><a href="#packs?pack=${encodeURIComponent(r.id)}">${esc(r.name)}</a></th><td>${(r.probability*100).toFixed(3)}%</td><td>${r.progress}</td><td>${r.expectedCards}</td><td>${r.sale?.toFixed(2)??'invalid'}</td></tr>`).join('')}</tbody></table></div>`;
                root.querySelector('#stages-error').textContent='';
            }catch(error){root.querySelector('#stages-error').textContent=error.message;}
        };
        form.addEventListener('submit',async event=>{
            event.preventDefault();if(saving)return;
            try {
                const candidate=collect(),issues=validateStages(catalog,candidate);if(issues.length)throw Error(issues.join('\n'));
                saving=true;root.querySelector('#save-stages').disabled=true;
                await save(candidate);
            }catch(error){const target=root.querySelector('#stages-error');if(target){target.textContent=error.message;target.focus();}}
            finally{saving=false;const button=root.querySelector('#save-stages');if(button)button.disabled=false;}
        });
        const records=[];
        root.querySelectorAll('#stage-ranges > fieldset').forEach((node,i)=>records.push({key:'range:'+i,node,title:()=> 'Stages '+form.elements[`r${i}-from`].value+'–'+form.elements[`r${i}-to`].value,summary:()=> 'Scaling & pack pool'}));
        root.querySelectorAll('[data-milestone-cards]').forEach((node,i)=>records.push({key:'milestone:'+i,node:node.closest('fieldset'),title:()=> 'Milestone · Stage '+form.elements[`m${i}-stage`].value,summary:()=>form.elements[`m${i}-coins`].value+' coins'}));
        records.push({key:'overrides',node:root.querySelector('#stage-overrides').closest('section'),title:()=> 'Stage overrides',summary:()=>overrides.read().length+' overrides'},{key:'unlocks',node:root.querySelector('[name^=unlock-]').closest('section'),title:()=> 'Pack unlocks'},{key:'preview',node:root.querySelector('#preview-stages').closest('section'),title:()=> 'Stage preview'});
        mountRecordWorkspace(root,{state:workspace,records,actions:['#add-stage-range','#add-stage-milestone'],title:'Stages & rewards'});
    }
    render();
}
