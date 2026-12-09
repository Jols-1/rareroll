import {stageDefaults,stageValues} from './stages.mjs?phase12-1';
import {worldDefaults,worldAt} from './worlds.mjs';
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const weights={beginner:60,basic:25,advanced:10,premium:4,legendary:1};
export function updateSpawn(catalog,changes){
    const draft=structuredClone(catalog);
    for(const change of changes){const pack=draft.packs.find(p=>p.id===change.id);if(!pack)throw Error('Unknown pack.');if(typeof change.enabled!=='boolean'||!Number.isFinite(change.weight)||change.weight<0||change.weight>1000000)throw Error('Weights must be from 0 to 1,000,000.');pack.spawnEnabled=change.enabled;pack.spawnWeight=change.weight;}
    return draft;
}
export function spawnRows(catalog,stage){
    const config=catalog.stages??stageDefaults(catalog),world=worldAt(catalog.worlds??worldDefaults(catalog),stage);
    stageValues(config,stage);
    const range=config.ranges.find(r=>stage>=r.from&&stage<=r.to),override=config.overrides.find(r=>r.stage===stage)??{};
    const eligible=override.eligiblePacks??range.eligiblePacks;
    const rows=catalog.packs.map(pack=>{
        const base=pack.spawnWeight??weights[pack.id]??1;
        const stageWeight=override.spawnWeights?.[pack.id]??range.spawnWeights?.[pack.id]??base;
        const effective=world.spawnWeights[pack.id]??stageWeight;
        const source=Object.hasOwn(world.spawnWeights,pack.id)?'World override':Object.hasOwn(override.spawnWeights??{},pack.id)||Object.hasOwn(range.spawnWeights??{},pack.id)?'Stage override':'Base weight';
        const status=pack.spawnEnabled===false?'Disabled':stage<(config.packUnlocks?.[pack.id]??1)?'Stage-locked':eligible&&!eligible.includes(pack.id)?'Stage-excluded':!world.eligiblePacks.includes(pack.id)?'World-excluded':stageWeight<=0||effective<=0?'Zero weight':'Eligible';
        return{id:pack.id,name:pack.name,base,effective,status,source,weight:status==='Eligible'?effective:0};
    });
    const total=rows.reduce((sum,row)=>sum+row.weight,0);return{world,rows:rows.map(row=>({...row,probability:total?row.weight/total:0})),total};
}
export function mountSpawnController(root,catalog,{stage=1,dirty,save}){
    let saving=false;
    root.innerHTML=`<section class="panel spawn-controller"><div class="action-row"><h2>Spawn Controller</h2><label>Stage<input name="spawn-stage" type="number" min="1" max="1000000" value="${stage}"></label><label>World<select name="spawn-world">${(catalog.worlds??worldDefaults(catalog)).worlds.map(w=>`<option value="${esc(w.id)}">${esc(w.name)}</option>`).join('')}</select></label></div><form><div class="table-scroll"><table><thead><tr><th>Pack</th><th>Enabled</th><th>Base weight</th><th>Effective</th><th>Source</th><th>Eligibility</th><th>Spawn</th></tr></thead><tbody>${catalog.packs.map(p=>`<tr data-spawn-pack="${esc(p.id)}"><th scope="row">${esc(p.name)}</th><td><input type="checkbox" name="spawn-enabled-${esc(p.id)}" aria-label="${esc(p.name)} spawn enabled" ${p.spawnEnabled!==false?'checked':''}></td><td><input type="number" name="spawn-weight-${esc(p.id)}" aria-label="${esc(p.name)} spawn weight" min="0" max="1000000" step="any" value="${p.spawnWeight??weights[p.id]??1}" required></td><td data-effective></td><td data-source></td><td data-eligibility></td><td data-probability></td></tr>`).join('')}</tbody></table></div><p data-spawn-summary role="status"></p><p class="error" role="alert"></p><button type="submit" class="button primary">Save spawn changes</button></form></section>`;
    const changes=()=>[...root.querySelectorAll('[data-spawn-pack]')].map(row=>({id:row.dataset.spawnPack,enabled:row.querySelector('[type=checkbox]').checked,weight:Number(row.querySelector('[type=number]').value)}));
    const preview=()=>{try{
        stage=Number(root.querySelector('[name=spawn-stage]').value);const result=spawnRows(updateSpawn(catalog,changes()),stage);root.querySelector('[name=spawn-world]').value=result.world.id;
        for(const row of result.rows){const el=root.querySelector(`[data-spawn-pack="${row.id}"]`);el.querySelector('[data-effective]').textContent=String(row.effective);el.querySelector('[data-source]').textContent=row.source;el.querySelector('[data-eligibility]').textContent=row.status;el.querySelector('[data-probability]').textContent=new Intl.NumberFormat('en',{style:'percent',maximumFractionDigits:2}).format(row.probability);}
        root.querySelector('[data-spawn-summary]').textContent=result.total?'Preview only · overrides stay unchanged.':'No eligible pack at this stage.';
    }catch(error){root.querySelector('[data-spawn-summary]').textContent=error.message;}};
    root.addEventListener('input',event=>{if(event.target.name==='spawn-world')return;if(event.target.name!=='spawn-stage')dirty();preview();});
    root.querySelector('[name=spawn-world]').onchange=event=>{const world=(catalog.worlds??worldDefaults(catalog)).worlds.find(w=>w.id===event.target.value);root.querySelector('[name=spawn-stage]').value=world.startStage;preview();};
    root.querySelector('form').onsubmit=async event=>{event.preventDefault();if(saving)return;saving=true;try{await save(updateSpawn(catalog,changes()));}catch(error){root.querySelector('[role=alert]').textContent=error.message;}finally{saving=false;}};
    preview();
}
