import {balanceOdds,mountProbabilityEditor,probabilityBar} from './probability-editor.mjs?v=phase12-5f';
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
const baseWeight=pack=>pack.spawnWeight??weights[pack.id]??1;
export const spawnMass=catalog=>catalog.packs.reduce((sum,pack)=>sum+(pack.spawnEnabled===false?0:baseWeight(pack)),0);
/** Six-decimal percentages are a display/edit model, never a no-op rewrite. */
export function configuredChances(catalog){
    const mass=spawnMass(catalog),ids=catalog.packs.map(p=>p.id);
    const odds=Object.fromEntries(catalog.packs.map(p=>[p.id,p.spawnEnabled===false||!mass?0:baseWeight(p)/mass*100]));
    const first=ids.find(id=>odds[id]>0);
    return first?balanceOdds(odds,ids,first,odds[first]):odds;
}
/** Keep the original absolute base scale: override weights must not be renormalized. */
export function applySpawnChances(catalog,chances,enabled,{locks=[],mass=spawnMass(catalog)||100}={}){
    const original=configuredChances(catalog),ids=catalog.packs.map(p=>p.id);
    if(Object.keys(chances).length!==ids.length||ids.some(id=>!Object.hasOwn(chances,id)||typeof enabled[id]!=='boolean'||!Number.isFinite(chances[id])||chances[id]<0||chances[id]>100||!enabled[id]&&chances[id]!==0))throw Error('Use valid percentages for enabled packs; disabled packs must have zero chance.');
    if(ids.every(id=>original[id]===chances[id]&&enabled[id]===(catalog.packs.find(p=>p.id===id).spawnEnabled!==false)))return structuredClone(catalog);
    if(Math.abs(ids.reduce((sum,id)=>sum+chances[id],0)-100)>1e-7)throw Error('Configured chances must total 100%.');
    if(!Number.isFinite(mass)||mass<=0)throw Error('Invalid existing spawn scale.');
    const fixed=catalog.packs.filter(p=>locks.includes(p.id));
    if(fixed.some(p=>!enabled[p.id]||Math.abs(baseWeight(p)/mass*100-chances[p.id])>0.0000011))throw Error('Unlock this pack before changing its configured chance.');
    const remaining=mass-fixed.reduce((sum,p)=>sum+baseWeight(p),0);
    const free=ids.filter(id=>enabled[id]&&!locks.includes(id)),total=free.reduce((sum,id)=>sum+chances[id],0);
    if(remaining<0||(!total&&remaining>1e-8))throw Error('Unlock another pack to distribute the remaining chance.');
    const draft=structuredClone(catalog);
    for(const pack of draft.packs){
        if(enabled[pack.id]!== (pack.spawnEnabled!==false))pack.spawnEnabled=enabled[pack.id];
        if(!enabled[pack.id]||locks.includes(pack.id))continue;
        const weight=total?remaining*chances[pack.id]/total:0;
        if(!Number.isFinite(weight)||weight<0||weight>1000000)throw Error('This chance exceeds the existing weight-scale capacity. Lower it; stage/world overrides have not been changed.');
        if(weight!==baseWeight(pack))pack.spawnWeight=weight;
    }
    return draft;
}
export function mountSpawnController(root,catalog,{stage=1,dirty,save}){
    let saving=false,working=structuredClone(catalog);
    const mass=spawnMass(catalog)||100,palette=['#6f826b','#36815c','#ad893d','#48748c','#966b51'];
    const packs=catalog.packs.map((pack,i)=>({id:pack.id,name:pack.name,color:palette[i%palette.length]}));
    root.innerHTML=`<section class="panel spawn-controller"><h2>Spawn chances</h2><form autocomplete="off"><div data-spawn-chances></div><p class="field-help">Configured chances cover enabled packs before stage and world rules. Enabled packs start at 0% when chances already exist; the first enabled pack starts at 100%.</p><div class="spawn-effective"><div class="action-row"><h3>Effective chances</h3><label>Stage<input name="spawn-stage" type="number" min="1" max="1000000" value="${stage}"></label><label>World<select name="spawn-world">${(catalog.worlds??worldDefaults(catalog)).worlds.map(w=>`<option value="${esc(w.id)}">${esc(w.name)}</option>`).join('')}</select></label></div><div data-effective-bar></div><div class="table-scroll"><table><thead><tr><th scope="col">Pack</th><th scope="col">Chance</th><th scope="col">Availability</th></tr></thead><tbody>${catalog.packs.map(p=>`<tr data-spawn-pack="${esc(p.id)}"><th scope="row">${esc(p.name)}</th><td data-probability></td><td data-eligibility></td></tr>`).join('')}</tbody></table></div></div><p data-spawn-summary role="status" aria-live="polite"></p><p class="error" data-spawn-error role="alert" tabindex="-1"></p><button type="submit" class="button primary">Save spawn chances</button></form></section>`;
    const preview=()=>{try{
        stage=Number(root.querySelector('[name=spawn-stage]').value);const result=spawnRows(working,stage);root.querySelector('[name=spawn-world]').value=result.world.id;
        root.querySelector('[data-effective-bar]').innerHTML=probabilityBar(packs,Object.fromEntries(result.rows.map(row=>[row.id,row.probability*100])));
        for(const row of result.rows){const el=root.querySelector(`[data-spawn-pack="${row.id}"]`);el.querySelector('[data-eligibility]').textContent=row.status==='Zero weight'?'Zero chance':row.status;el.querySelector('[data-probability]').textContent=new Intl.NumberFormat('en',{style:'percent',maximumFractionDigits:6}).format(row.probability);}
        root.querySelector('[data-spawn-summary]').textContent=result.total?'Stage/world overrides stay unchanged; percentage edits retain the original base weight scale.':'No eligible pack at this stage. Adjust chances or the stage/world rules before saving.';
    }catch(error){root.querySelector('[data-spawn-summary]').textContent=error.message;}};
    mountProbabilityEditor(root.querySelector('[data-spawn-chances]'),packs,configuredChances(working),{
        title:'Configured chances',compact:true,forceAuto:true,enabled:Object.fromEntries(catalog.packs.map(p=>[p.id,p.spawnEnabled!==false])),
        change:(next,{locks,enabled})=>{working=applySpawnChances(working,next,enabled,{locks,mass});dirty();preview();},
    });
    root.querySelector('[name=spawn-stage]').oninput=preview;
    root.querySelector('[name=spawn-world]').onchange=event=>{const world=(catalog.worlds??worldDefaults(catalog)).worlds.find(w=>w.id===event.target.value);root.querySelector('[name=spawn-stage]').value=world.startStage;preview();};
    root.querySelector('form').onsubmit=async event=>{event.preventDefault();if(saving)return;saving=true;try{await save(structuredClone(working));}catch(error){const target=root.querySelector('[data-spawn-error]');target.textContent=error.message;target.focus();}finally{saving=false;}};
    preview();
}
