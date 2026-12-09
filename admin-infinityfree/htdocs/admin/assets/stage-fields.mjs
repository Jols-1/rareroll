import {escapeHtml as esc} from './content-workspace.mjs?v=phase12-5d';

/** Omitted override fields continue to inherit; zero weights and explicit empty pools stay explicit. */
export function collectOverride(original, values, pool, weights) {
    const next = {...structuredClone(original), stage:Number(values.stage)};
    for (const key of ['packsRequired','durability','rewards']) {
        if (values[key] === '') delete next[key]; else next[key] = Number(values[key]);
    }
    if (values.poolOverride) next.eligiblePacks = [...(original.eligiblePacks??[]).filter(id=>pool.includes(id)),...pool.filter(id=>!original.eligiblePacks?.includes(id))]; else delete next.eligiblePacks;
    if (values.weightOverride) next.spawnWeights = Object.keys(weights).length===Object.keys(original.spawnWeights??{}).length&&Object.entries(weights).every(([id,value])=>original.spawnWeights?.[id]===value)?structuredClone(original.spawnWeights??{}):{...weights}; else delete next.spawnWeights;
    return next;
}

export function collectCardRewards(rows) {
    const result = {};
    for (const {id, count} of rows) {
        if (!id || Object.hasOwn(result,id)) throw Error('Choose a distinct card for each reward row.');
        const n = Number(count);
        if (!Number.isInteger(n) || n < 1 || n > 100) throw Error('Reward quantities must be whole numbers from 1 to 100.');
        result[id] = n;
    }
    return result;
}

const input = (label,name,value,min,max) => `<label><span>${label}</span><input name="${name}" type="number" min="${min}" max="${max}" step="${name.endsWith('-stage')||name.includes('packsRequired')||name.startsWith('reward-count')?1:'any'}" value="${esc(value)}"></label>`;
const cardOptions = (cards,id) => (id&&!cards.some(card=>card.id===id)?`<option selected value="${esc(id)}">Unavailable card: ${esc(id)}</option>`:'')+cards.map(card => `<option value="${esc(card.id)}" ${card.id===id?'selected':''}>${esc(card.name)}${card.enabled?'':' (disabled)'}</option>`).join('');

export function mountCardRewards(root, catalog, original, {dirty}) {
    let rows = Object.entries(original ?? {}).map(([id,count])=>({id,count}));
    const read = () => [...root.querySelectorAll('[data-reward]')].map(row=>({id:row.querySelector('select').value,count:row.querySelector('input').value}));
    const draw = () => {
        root.innerHTML = `<div class="reward-rows">${rows.map((row,i)=>`<div class="reward-row" data-reward="${i}"><label>Card<select name="reward-card-${i}">${cardOptions(catalog.cards,row.id)}</select></label>${input('Qty',`reward-count-${i}`,row.count,1,100)}<button class="button small" type="button" data-remove-reward="${i}" aria-label="Remove reward ${i+1}">Remove</button><a href="#cards?card=${encodeURIComponent(row.id)}" title="Open this card in Cards">View card</a></div>`).join('')}</div><button type="button" class="button small" data-add-reward>Add card</button><small>${rows.length?'':'No cards.'}</small>`;
    };
    root.addEventListener('input',dirty);
    root.addEventListener('click',event=>{
        const button=event.target.closest('button');if(!button)return;
        rows=read();
        if(button.hasAttribute('data-add-reward')) {
            const card=catalog.cards.find(card=>card.enabled&&!rows.some(row=>row.id===card.id));
            if(!card)return;
            rows.push({id:card.id,count:1});
        } else if(button.dataset.removeReward!==undefined) rows.splice(Number(button.dataset.removeReward),1); else return;
        dirty();draw();
    });
    draw();
    return {read:()=>{
        const values=read();
        if(!values.length && original===undefined)return undefined;
        const result=collectCardRewards(values);
        if(original!==undefined&&Object.keys(result).length===Object.keys(original).length&&Object.entries(result).every(([id,count])=>original[id]===count))return structuredClone(original);
        return result;
    }};
}

export function mountOverrides(root, catalog, original, {dirty}) {
    let rows=structuredClone(original),expanded=-1;
    const read = () => [...root.querySelectorAll('[data-override]')].map((row,i)=>{
        const field=name=>row.querySelector(`[name="o${i}-${name}"]`);
        const values=Object.fromEntries(['stage','packsRequired','durability','rewards'].map(key=>[key,field(key).value]));
        values.poolOverride=field('poolOverride').checked;values.weightOverride=field('weightOverride').checked;
        const pool=[...row.querySelectorAll('[data-pool]:checked')].map(input=>input.dataset.pool);
        const weights=Object.fromEntries([...row.querySelectorAll('[data-weight]')].filter(input=>input.value!=='').map(input=>[input.dataset.weight,Number(input.value)]));
        return collectOverride(rows[i],values,pool,weights);
    });
    const draw = () => {
        root.innerHTML = `<p class="field-help">Blank = inherit.</p>${rows.map((row,i)=>`<details class="editor-section" data-override="${i}" ${expanded===i?'open':''}><summary>Stage ${esc(row.stage)} exception</summary><div class="form-grid">${input('Stage',`o${i}-stage`,row.stage,1,1000000)}${input('Packs',`o${i}-packsRequired`,row.packsRequired??'',1,1000000)}${input('HP ×',`o${i}-durability`,row.durability??'',1,1000)}${input('Cards ×',`o${i}-rewards`,row.rewards??'',1,100)}</div><div class="action-row"><label class="check"><input type="checkbox" name="o${i}-poolOverride" ${Object.hasOwn(row,'eligiblePacks')?'checked':''}>Pack pool</label><label class="check"><input type="checkbox" name="o${i}-weightOverride" ${Object.hasOwn(row,'spawnWeights')?'checked':''}>Weights</label></div><div class="override-pool">${catalog.packs.map(pack=>`<div class="override-pack"><label class="check"><input type="checkbox" data-pool="${esc(pack.id)}" ${row.eligiblePacks?.includes(pack.id)?'checked':''}>${esc(pack.name)}</label>${input(`${esc(pack.name)} weight (blank inherits)`,`o${i}-weight-${pack.id}`,row.spawnWeights?.[pack.id]??'',0,1000000).replace('<label>','<label class="compact-weight">').replace('<input ','<input data-weight="'+esc(pack.id)+'" ')}<a href="#packs?pack=${encodeURIComponent(pack.id)}">View pack</a></div>`).join('')}</div><div class="action-row"><button type="button" class="button small" data-remove-override="${i}">Remove exception</button><a href="#worlds?stage=${row.stage}">World at this stage</a></div></details>`).join('')}<button class="button" type="button" data-add-override>Add exception</button>`;
    };
    const sync=()=>root.querySelectorAll('[data-override]').forEach((row,i)=>{const pool=row.querySelector(`[name="o${i}-poolOverride"]`).checked,weights=row.querySelector(`[name="o${i}-weightOverride"]`).checked;row.querySelector('.override-pool').hidden=!pool&&!weights;row.querySelectorAll('[data-pool]').forEach(input=>{input.disabled=!pool;});row.querySelectorAll('[data-weight]').forEach(input=>{input.disabled=!weights;});});
    root.addEventListener('input',()=>{sync();dirty();});
    root.addEventListener('click',event=>{
        const button=event.target.closest('button');if(!button)return;
        rows=read();
        if(button.hasAttribute('data-add-override')) {
            if(rows.length>=256)return;
            let stage=1;while(rows.some(row=>row.stage===stage))stage++;
            rows.push({stage});expanded=rows.length-1;
        }else if(button.dataset.removeOverride!==undefined) rows.splice(Number(button.dataset.removeOverride),1);else return;
        dirty();draw();sync();
    });
    draw();sync();return {read};
}
