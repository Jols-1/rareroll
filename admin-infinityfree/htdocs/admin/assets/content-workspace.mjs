import {defaultOdds,mountProbabilityEditor} from './probability-editor.mjs';
import {packPreview,bindPackFallback,formatMetric} from './pack-visuals.mjs?v=phase12-5d';
import {filterCards, bulkCards, savePackPool, poolSummary} from './content-tools.mjs?v=phase12-5d';
import {stageDefaults, stagePreview} from './stages.mjs?phase12-1';
import {worldAt, worldDefaults} from './worlds.mjs';

export const escapeHtml = value => String(value ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const esc = escapeHtml;
const number = formatMetric;
const options = rows => rows.map(row => `<option value="${esc(row.id)}">${esc(row.name)}</option>`).join('');
const field = (label, name, value, extra = '') => `<label>${label}<input name="${name}" value="${esc(value)}" ${extra}></label>`;

/** Shared card selector: selection spans pages; visible and filtered selection are explicit. */
export function mountCardSelector(root, catalog, {selected = new Set(), change = () => {}, actions = false, initialFilters = {}} = {}) {
    let page = 0, view = 'grid';
    const filters = {search:'', rarity:'', pack:'', status:'', sort:'name',...initialFilters};
    root.innerHTML = `<div class="library-toolbar"><label class="search-box">Search cards<input type="search" name="card-search" placeholder="Name or ID…" autocomplete="off"></label><details class="selector-filters" ${window.innerWidth>600?'open':''}><summary data-filter-summary>Filters</summary><div class="filter-fields"><label>Rarity<select name="card-rarity"><option value="">All rarities</option>${options(catalog.rarities)}</select></label><label>Pack<select name="card-pack"><option value="">All packs</option>${options(catalog.packs)}</select></label><label>Status<select name="card-status"><option value="">All statuses</option><option value="enabled">Enabled</option><option value="disabled">Disabled</option></select></label><label>Sort<select name="card-sort"><option value="name">Name</option><option value="rarity">Rarity</option><option value="value">Sale value, highest first</option></select></label></div></details><div class="view-toggle"><button type="button" data-view="grid" aria-label="Grid view" aria-pressed="true">Grid</button><button type="button" data-view="table" aria-label="Table view" aria-pressed="false">Table</button></div></div>
        <div class="selection-bar"><span data-count role="status" aria-live="polite"></span><button type="button" data-select="visible">Select visible</button><button type="button" data-select="filtered">Select all filtered</button><button type="button" data-select="clear">Clear selection</button></div><div data-results></div><div class="pagination"><button type="button" data-page="-1">Previous</button><span data-page-label></span><button type="button" data-page="1">Next</button></div>`;
    for(const [name,key] of Object.entries({'card-search':'search','card-rarity':'rarity','card-pack':'pack'}))root.querySelector(`[name="${name}"]`).value=filters[key]??'';
    const draw = () => {
        const active=[filters.rarity,filters.pack,filters.status].filter(Boolean).length;root.querySelector('[data-filter-summary]').textContent='Filters'+(active?' · '+active+' active':'');
        const cards = filterCards(catalog, filters), pages = Math.max(1, Math.ceil(cards.length / 40));
        page = Math.min(page, pages - 1);
        const visible = cards.slice(page * 40, (page + 1) * 40);
        const check = card => `<label class="select-card"><input type="checkbox" data-card="${esc(card.id)}" ${selected.has(card.id) ? 'checked' : ''}><span>Select ${esc(card.name)}</span></label>`;
        const rarity = card => esc(catalog.rarities.find(row => row.id === card.rarity)?.name ?? card.rarity);
        const controls = card => actions ? `<button type="button" class="button small" data-action="edit-card" data-id="${esc(card.id)}">Edit</button><button type="button" class="button small" data-action="duplicate-card" data-id="${esc(card.id)}">Duplicate</button>` : '';
        root.querySelector('[data-count]').textContent = `${selected.size} selected · ${cards.length} filtered · ${visible.length} visible`;
        root.querySelector('[data-results]').innerHTML = !cards.length ? '<p class="empty-state">No matching cards. Adjust the filters.</p>' : view === 'grid' ? `<div class="card-grid compact-cards">${visible.map(card => `<article class="selectable-card ${selected.has(card.id) ? 'selected' : ''}">${check(card)}<img src="${esc(card.art)}" alt="" width="120" height="100" loading="lazy"><strong>${esc(card.name)}</strong><small>${rarity(card)} · ${number(card.saleValue)} coins · ${card.enabled ? 'Enabled' : 'Disabled'}</small><details class="record-relations"><summary>${card.packs.length} packs</summary>${card.packs.map(id=>`<a href="#packs?pack=${encodeURIComponent(id)}">${esc(catalog.packs.find(p=>p.id===id)?.name??id)}</a>`).join('')}</details><div class="action-row">${controls(card)}</div></article>`).join('')}</div>` : `<div class="table-scroll"><table><caption class="sr-only">Card selection</caption><thead><tr><th>Select</th><th>Card</th><th>Rarity</th><th>Sale value</th><th>Packs</th><th>Status</th>${actions ? '<th>Actions</th>' : ''}</tr></thead><tbody>${visible.map(card => `<tr><td>${check(card)}</td><th scope="row"><div class="table-card"><img src="${esc(card.art)}" alt="" width="40" height="40"><span>${esc(card.name)}<small>${esc(card.id)}</small></span></div></th><td>${rarity(card)}</td><td>${number(card.saleValue)}</td><td>${card.packs.length}</td><td>${card.enabled ? 'Enabled' : 'Disabled'}</td>${actions ? `<td>${controls(card)}</td>` : ''}</tr>`).join('')}</tbody></table></div>`;
        root.querySelector('[data-page-label]').textContent = `Page ${page + 1} of ${pages}`;
        root.querySelector('[data-page="-1"]').disabled = page === 0;
        root.querySelector('[data-page="1"]').disabled = page === pages - 1;
        root.querySelectorAll('[data-view]').forEach(button => button.setAttribute('aria-pressed', String(button.dataset.view === view)));
    };
    root.addEventListener('input', event => {
        const key = {'card-search':'search','card-rarity':'rarity','card-pack':'pack','card-status':'status','card-sort':'sort'}[event.target.name];
        if (key) { filters[key] = event.target.value; page = 0; draw(); }
    });
    root.addEventListener('change', event => {
        const id = event.target.dataset.card;
        if (!id) return;
        if (event.target.checked) selected.add(id); else selected.delete(id);
        draw(); root.querySelector(`[data-card="${id}"]`)?.focus({preventScroll:true}); change(selected);
    });
    root.addEventListener('click', event => {
        const button = event.target.closest('button');
        if (!button) return;
        if (button.dataset.view) { view = button.dataset.view; draw(); }
        if (button.dataset.page) { page += Number(button.dataset.page); draw(); }
        if (button.dataset.select) {
            const cards = filterCards(catalog, filters);
            if (button.dataset.select === 'clear') selected.clear();
            else for (const card of button.dataset.select === 'visible' ? cards.slice(page * 40, (page + 1) * 40) : cards) selected.add(card.id);
            draw(); change(selected);
        }
    });
    draw();
    return {selected, refresh:draw};
}

export function mountCardLibrary(root, catalog, {save, dirty, filters={}}) {
    const selected = new Set(); let saving = false;
    root.innerHTML = '<div data-selector></div>' + `<form class="bulk-toolbar"><strong>Bulk edit</strong><label>Action<select name="action"><option value="assign">Assign to pack</option><option value="remove">Remove from pack</option><option value="enable">Enable cards</option><option value="disable">Disable cards</option><option value="value">Set sale value</option></select></label><label data-pack-field>Pack<select name="pack">${options(catalog.packs)}</select></label><label data-value-field hidden>Sale value<input type="number" name="value" disabled min="0" max="1000000000" step="1" value="12"></label><button class="button primary" type="submit" disabled>Apply to 0 cards</button><p role="alert" class="error" tabindex="-1"></p></form>`;
    const form = root.querySelector('form'), button = form.querySelector('button');
    mountCardSelector(root.querySelector('[data-selector]'), catalog, {selected, actions:true, initialFilters:filters, change:() => {button.textContent = `Apply to ${selected.size} cards`; button.disabled = !selected.size; form.classList.toggle('has-selection', selected.size > 0);}});
    form.addEventListener('input', () => {
        form.querySelector('[data-pack-field]').hidden = !['assign', 'remove'].includes(form.elements.action.value);
        form.querySelector('[data-value-field]').hidden = form.elements.action.value !== 'value';
        form.elements.value.disabled=form.elements.action.value!=='value';form.elements.pack.disabled=!['assign','remove'].includes(form.elements.action.value);
    });
    form.addEventListener('submit', async event => {
        event.preventDefault(); if (saving) return;
        const data = Object.fromEntries(new FormData(form)); data.value = Number(data.value);
        try {
            const draft = bulkCards(catalog, selected, data);
            if (!confirm(`Apply “${form.elements.action.selectedOptions[0].textContent}” to ${selected.size} cards in the shared draft? Publishing is separate.`)) return;
            saving = true; button.disabled = true; dirty();
            await save(draft);
        } catch (error) { const target = form.querySelector('[role=alert]'); target.textContent = error.message; target.focus(); }
        finally { saving = false; button.disabled = !selected.size; }
    });
}

/** One editor submits the pack plus its card memberships as one draft envelope. */
export function mountPackEditor(root, catalog, {id, copyId, save, dirty}) {
    root.classList.add('pack-tuning');
    const source = catalog.packs.find(pack => pack.id === (id ?? copyId));
    const selected = new Set(catalog.cards.filter(card => card.packs.includes(source?.id)).map(card => card.id));
    const base = source ?? {price:10, spawnWeight:1, spawnEnabled:true, tapsRequired:10, minCards:1, maxCards:1, odds:defaultOdds(catalog.rarities)};
    let saving = false;
    root.innerHTML = `<div class="pack-editor-identity">${packPreview(source ?? {name:'New pack'})}<div class="form-grid">${field('Name','name',copyId ? `${source.name} copy` : source?.name ?? '', 'required maxlength="100"')}${field('Stable ID','id', id ?? '', `required pattern="[a-z][a-z0-9_]{0,63}" maxlength="64" spellcheck="false" ${id ? 'readonly' : ''}`)}</div></div><details class="editor-section" open><summary>Rewards</summary><div class="form-grid">${field('HP','tapsRequired',base.tapsRequired,'type="number" min="1" max="1000000" required')}${field('Min cards','minCards',base.minCards,'type="number" min="1" max="100" required')}${field('Max cards','maxCards',base.maxCards,'type="number" min="1" max="100" required')}</div><div data-probability-editor></div></details><details class="editor-section" open><summary>Card pool</summary><div class="action-row"><label>Copy pool from<select name="copyPool"><option value="">Choose pack</option>${options(catalog.packs)}</select></label><button type="button" data-copy-pool>Replace selection with pool</button></div><p class="field-help">Other pools and disabled status stay unchanged.</p><div data-pool-selector></div></details><section class="pool-review" aria-label="Pack review"><h3>Pool preview</h3><div data-pool-review role="status" aria-live="polite"></div><label>Stage<input name="previewStage" type="number" min="1" max="1000000" value="1"></label><p data-effective></p></section>`;
    bindPackFallback(root);
    const form = root.closest('form');
    const read = () => {
        const f = new FormData(form);
        return {...structuredClone(base), id:id ?? String(f.get('id')).trim(), name:String(f.get('name')).trim(),
            ...Object.fromEntries(['tapsRequired','minCards','maxCards'].map(key => [key, Number(f.get(key))])),
            odds:probabilities.read()};
    };
    const preview = () => {
        const pack = read(), report = poolSummary(catalog, pack, selected);
        root.querySelector('[data-pool-review]').innerHTML = `<p>${report.selected} selected · ${report.enabled} enabled · ${report.disabled} disabled · ${number(report.total)}% total odds</p><div class="table-scroll"><table><thead><tr><th>Rarity</th><th>Odds</th><th>Eligible cards</th></tr></thead><tbody>${report.rows.map(row => `<tr class="${row.odds > 0 && !row.enabled ? 'error' : ''}"><th scope="row">${esc(row.name)}</th><td>${number(row.odds)}%</td><td>${row.enabled}${row.odds > 0 && !row.enabled ? ' — add or enable cards' : ''}</td></tr>`).join('')}</tbody></table></div><p>${report.valid ? `Expected base reward: ${number(report.expectedCards)} cards / ${number(report.expectedCoins)} coins if sold.` : 'Not publishable: total odds must be 100% and every positive-odds rarity needs an enabled card.'}</p>`;
        try {
            const stage = Number(form.elements.previewStage.value);
            if (!Number.isInteger(stage) || stage < 1 || stage > 1000000) throw Error('Choose a stage between 1 and 1,000,000.');
            let previewId=id??'preview_pack';while(!id&&catalog.packs.some(p=>p.id===previewId))previewId+='x';
            const draft = savePackPool(catalog, {...pack,id:previewId}, selected, id);
            const worlds=catalog.worlds??worldDefaults(draft);
            const world = worldAt(worlds, stage), effective = stagePreview(draft, catalog.stages ?? stageDefaults(draft), stage, world);
            const row = effective.rows.find(row => row.id === previewId);
            root.querySelector('[data-effective]').textContent = `${world.name}, Stage ${stage}: ${number((row?.probability ?? 0) * 100)}% spawn chance; ${number(row?.progress ?? 0)} durability; ${(row?.sale ?? null) === null ? 'invalid pool' : number(row.sale) + ' expected sale coins'}. ${!row?.probability ? 'Check stage unlocks and world eligibility after adding this pack.' : ''} Estimates exclude upgrades, Special Cards and reveal time.`;
        } catch (error) { root.querySelector('[data-effective]').textContent = error.message; }
    };
    const probabilities=mountProbabilityEditor(root.querySelector('[data-probability-editor]'),catalog.rarities,base.odds,{change:()=>{dirty();preview();},eligible:rarity=>catalog.cards.some(card=>selected.has(card.id)&&card.enabled&&card.rarity===rarity)});
    const selector = mountCardSelector(root.querySelector('[data-pool-selector]'), catalog, {selected, change:() => {dirty(); probabilities.refresh();preview();}});
    root.querySelector('[data-copy-pool]').onclick = () => {
        const pack = form.elements.copyPool.value;
        if (!pack || !confirm('Replace this pool selection? Other pack memberships and disabled status stay unchanged.')) return;
        selected.clear(); catalog.cards.filter(card => card.packs.includes(pack)).forEach(card => selected.add(card.id));
        selector.refresh(); dirty(); probabilities.refresh();preview();
    };
    root.addEventListener('input', event => {if (!event.target.name?.startsWith('card-')) preview();});
    // The parent owns the dialog, but this form owns its single submission handler.
    form.onsubmit = async event => {
        event.preventDefault(); if (saving) return;
        const button = form.querySelector('[type=submit]'), error = form.querySelector('[role=alert]');
        try {
            const pack = read();
            if (!pack.name) throw Error('Enter a pack name.');
            if (pack.minCards > pack.maxCards) throw Error('Maximum cards must be at least the minimum.');
            const draft = savePackPool(catalog, pack, selected, id);
            saving = true; button.disabled = true; button.textContent = 'Saving…';
            await save(draft);
        } catch (failure) { error.textContent = failure.message; error.focus(); }
        finally { saving = false; button.disabled = false; button.textContent = 'Save draft'; }
    };
    preview();
}
