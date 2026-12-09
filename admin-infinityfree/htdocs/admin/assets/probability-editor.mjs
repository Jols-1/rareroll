const scale=1000000,totalUnits=100*scale;
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const display=v=>new Intl.NumberFormat('en',{maximumFractionDigits:6}).format(v);
export function defaultOdds(rarities){const common=rarities.find(r=>r.id==='common')??rarities[0];return Object.fromEntries(rarities.map(r=>[r.id,r.id===common?.id?100:0]));}
/** Integer largest-remainder apportionment. Ties follow catalog rarity order. */
export function balanceOdds(odds,ids,changed,value,locks=[]){
    if(!ids.includes(changed)||locks.includes(changed))throw Error('Unlock this rarity before editing.');
    if(!Number.isFinite(value)||value<0||value>100)throw Error('Use a probability from 0 to 100.');
    const next={...odds},locked=ids.filter(id=>id!==changed&&locks.includes(id));
    for(const id of ids)if(!Number.isFinite(odds[id])||odds[id]<0||odds[id]>100)throw Error('Correct invalid odds in Manual mode first.');
    for(const id of locked)if(Math.abs(odds[id]*scale-Math.round(odds[id]*scale))>1e-6)throw Error('Unlock odds with more than six decimal places, or use Manual mode.');
    const entered=Math.round(value*scale),remaining=totalUnits-entered-locked.reduce((sum,id)=>sum+Math.round(odds[id]*scale),0);
    if(remaining<0)throw Error('Locked odds leave insufficient capacity. Lower this value or unlock another rarity.');
    const others=ids.filter(id=>id!==changed&&!locks.includes(id));
    if(!others.length&&remaining!==0)throw Error('Unlock another rarity to balance the remaining probability.');
    const weight=others.reduce((sum,id)=>sum+odds[id],0);
    const shares=others.map((id,index)=>{const exact=remaining*(weight?odds[id]/weight:1/others.length);return{id,index,units:Math.floor(exact),remainder:exact-Math.floor(exact)};});
    let left=remaining-shares.reduce((sum,row)=>sum+row.units,0);
    for(const row of [...shares].sort((a,b)=>b.remainder-a.remainder||a.index-b.index)){if(left-->0)row.units++;}
    next[changed]=entered/scale;for(const row of shares)next[row.id]=row.units/scale;
    return next;
}
export function probabilityBar(rarities,odds){
    const label=rarities.map(r=>`${r.name} ${display(odds[r.id]??0)}%`).join(', ');
    return `<div class="probability-bar" role="img" aria-label="${esc(label)}">${rarities.filter(r=>(odds[r.id]??0)>0).map(r=>`<span style="flex:${Math.max(0,Math.min(100,odds[r.id]))};background:${esc(r.color)}" title="${esc(r.name)}: ${display(odds[r.id])}%">${odds[r.id]>=8?display(odds[r.id])+'%':''}</span>`).join('')}</div>`;
}
export function mountProbabilityEditor(root,rarities,initial,{change,eligible=()=>true}){
    let odds=structuredClone(initial),auto=true;const locks=new Set();
    const draw=()=>{
        root.innerHTML=`<div class="action-row"><strong>Rarity odds</strong><label class="check" data-ui-only><input type="checkbox" name="prob-auto" ${auto?'checked':''}>Auto-balance</label><span data-prob-total>${display(Object.values(odds).reduce((a,b)=>a+b,0))}% total</span></div><div data-prob-bar>${probabilityBar(rarities,odds)}</div><div class="probability-controls">${rarities.map(r=>`<div class="probability-row"><label><i style="background:${esc(r.color)}" aria-hidden="true"></i>${esc(r.name)}<input name="odds-${esc(r.id)}" type="number" min="0" max="100" step="any" required value="${odds[r.id]??0}" ${locks.has(r.id)?'disabled':''}></label><input type="range" min="0" max="100" step="0.01" value="${odds[r.id]??0}" data-prob-slider="${esc(r.id)}" aria-label="${esc(r.name)} probability slider" ${locks.has(r.id)?'disabled':''}><label class="check" data-ui-only><input type="checkbox" data-prob-lock="${esc(r.id)}" ${locks.has(r.id)?'checked':''}>Lock</label><small class="error">${odds[r.id]>0&&!eligible(r.id)?'No eligible cards':''}</small></div>`).join('')}</div><p class="error" role="alert"></p>`;
    };
    root.addEventListener('change',event=>{
        if(event.target.name==='prob-auto'){auto=event.target.checked;draw();root.querySelector('[name=prob-auto]').focus({preventScroll:true});return;}
        const id=event.target.dataset.probLock;if(id){if(event.target.checked)locks.add(id);else locks.delete(id);draw();root.querySelector(`[data-prob-lock="${id}"]`).focus({preventScroll:true});}
    });
    const update=active=>{
        root.querySelector('[data-prob-bar]').innerHTML=probabilityBar(rarities,odds);root.querySelector('[data-prob-total]').textContent=display(Object.values(odds).reduce((a,b)=>a+b,0))+'% total';
        for(const r of rarities){const input=root.querySelector(`[name="odds-${r.id}"]`),slider=root.querySelector(`[data-prob-slider="${r.id}"]`);if(input!==active)input.value=odds[r.id];if(slider!==active)slider.value=odds[r.id];input.closest('.probability-row').querySelector('small').textContent=odds[r.id]>0&&!eligible(r.id)?'No eligible cards':'';}
    };
    root.addEventListener('input',event=>{
        const id=event.target.dataset.probSlider??(event.target.name?.startsWith('odds-')?event.target.name.slice(5):null);if(!id)return;
        event.target.setCustomValidity('');
        try{const n=Number(event.target.value);if(event.target.value===''||!Number.isFinite(n)||n<0||n>100)throw Error('Use a probability from 0 to 100.');odds=auto?balanceOdds(odds,rarities.map(r=>r.id),id,n,[...locks]):{...odds,[id]:n};root.querySelector('[role=alert]').textContent='';update(event.target);change(odds);}
        catch(error){root.querySelector('[role=alert]').textContent=error.message;event.target.setCustomValidity(error.message);}
    });
    draw();return{read:()=>structuredClone(odds),refresh:()=>update(null)};
}
