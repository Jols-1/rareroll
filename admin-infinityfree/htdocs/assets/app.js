const $ = (selector, root = document) => root.querySelector(selector);
const esc = (value) => String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const number = (value) => new Intl.NumberFormat('en').format(value);
let session = null;
let state = null;
let currentEditor = null;
let dirty = false;
let busy = false;
let toastTimer;
let view = 'grid';
let search = '';
let rarityFilter = '';
let previousHash = location.hash;

async function request(action, body) {
    const response = await fetch(`/api.php?action=${action}`, {
        method: body ? 'POST' : 'GET',
        headers: body ? { 'Content-Type': 'application/json', 'X-CSRF-Token': session?.csrf ?? '' } : {},
        body: body ? JSON.stringify(body) : undefined,
    });
    const result = await response.json();
    if (!response.ok) {
        if (response.status === 401 && action !== 'login') {
            showAuth(false);
        }
        throw new Error(result.error ?? 'Request failed. Please try again.');
    }
    return result;
}

function toast(message) {
    const element = $('#toast');
    element.textContent = message;
    element.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => { element.hidden = true; }, 5000);
}

function showAuth(setup) {
    $('#shell').hidden = true;
    $('#auth').hidden = false;
    $('#loading').hidden = true;
    $('#auth-title').textContent = setup ? 'Make yourself at home.' : 'Welcome back.';
    $('#auth-description').textContent = setup ? 'Create your private admin account. Use a password of at least 12 characters.' : 'Sign in to manage your card collection and game balance.';
    $('#auth-submit').textContent = setup ? 'Create admin account' : 'Sign in';
    $('#auth-form').dataset.setup = String(setup);
    const password = $('#auth-form [name=password]');
    password.minLength = setup ? 12 : 1;
    password.autocomplete = setup ? 'new-password' : 'current-password';
}

async function loadWorkspace() {
    state = await request('catalog');
    $('#auth').hidden = true;
    $('#loading').hidden = true;
    $('#shell').hidden = false;
    $('#account-name').textContent = session.user;
    render();
}

function badge(rarityId) {
    const rarity = state.catalog.rarities.find((r) => r.id === rarityId);
    return `<span class="rarity-badge"><i style="background:${esc(rarity?.color ?? '#777777')}" aria-hidden="true"></i>${esc(rarity?.name ?? rarityId)}</span>`;
}

function pageHead(kicker, title, description, action = '') {
    return `<div class="page-head"><div><span class="eyebrow">${kicker}</span><h1>${title}</h1><p>${description}</p></div>${action}</div>`;
}

function render() {
    if (!state || $('#shell').hidden) return;
    const route = location.hash.slice(1) || 'cards';
    const names = { cards: 'Card library', packs: 'Packs & odds', rarities: 'Rarities', publish: 'Publish' };
    const page = Object.hasOwn(names, route) ? route : 'cards';
    $('#breadcrumb').textContent = names[page];
    document.title = `${names[page]} — RareRoll Studio`;
    document.querySelectorAll('[data-nav]').forEach((link) => {
        if (link.dataset.nav === page) link.setAttribute('aria-current', 'page');
        else link.removeAttribute('aria-current');
    });
    $('#nav-card-count').textContent = state.catalog.cards.length;
    $('#draft-status').textContent = state.publishedRevision === state.revision ? 'Published' : 'Unpublished draft';
    $('#revision-label').textContent = `Draft v${state.revision}`;
    ({ cards: renderCards, packs: renderPacks, rarities: renderRarities, publish: renderPublish })[page]();
}

function renderCards() {
    const catalog = state.catalog;
    $('#page').innerHTML = pageHead('THE COLLECTION', 'Card library', 'Every great pull starts here. Shape what players discover.', '<button class="button primary" data-action="new-card"><span aria-hidden="true">+</span> Add card</button>') +
        `<div class="stats"><div><span class="stat-label">TOTAL CARDS</span><strong>${catalog.cards.length.toString().padStart(2, '0')}</strong><span>${catalog.cards.filter((c) => c.enabled).length} enabled in the draft</span></div><div><span class="stat-label">RARITIES</span><strong>${catalog.rarities.length.toString().padStart(2, '0')}</strong><span>From everyday to extraordinary</span></div><div><span class="stat-label">PACK POOLS</span><strong>${catalog.packs.length.toString().padStart(2, '0')}</strong><span>Each with its own drop chances</span></div></div>
        <div class="library-toolbar"><div class="search-box"><span aria-hidden="true">⌕</span><input id="search" type="search" aria-label="Search cards" placeholder="Search by name or ID…" value="${esc(search)}" autocomplete="off"></div><select id="rarity-filter" aria-label="Filter by rarity"><option value="">All rarities</option>${catalog.rarities.map((r) => `<option value="${esc(r.id)}" ${rarityFilter === r.id ? 'selected' : ''}>${esc(r.name)}</option>`).join('')}</select><div class="view-toggle" aria-label="Display style"><button data-action="grid" aria-label="Grid view" aria-pressed="${view === 'grid'}">▦</button><button data-action="list" aria-label="List view" aria-pressed="${view === 'list'}">☷</button></div></div>
        <div id="card-results"></div><p class="catalog-note"><span aria-hidden="true">ⓘ</span> Starter illustrations are original placeholders. Upload your own artwork from any card’s editor.</p>`;
    renderCardResults();
    $('#search').addEventListener('input', (event) => { search = event.target.value; renderCardResults(); });
    $('#rarity-filter').addEventListener('change', (event) => { rarityFilter = event.target.value; renderCardResults(); });
}

function renderCardResults() {
    const cards = state.catalog.cards.filter((card) => `${card.name} ${card.id}`.toLowerCase().includes(search.toLowerCase()) && (!rarityFilter || card.rarity === rarityFilter));
    const count = `<div class="results-label"><span>${cards.length} ${cards.length === 1 ? 'card' : 'cards'}</span><span>Changes are saved as drafts</span></div>`;
    if (!cards.length) {
        $('#card-results').innerHTML = count + '<div class="empty-state"><h2>No cards found</h2><p>Try another name or clear the rarity filter.</p><button class="button" data-action="clear-search">Clear filters</button></div>';
        return;
    }
    if (view === 'list') {
        $('#card-results').innerHTML = count + `<div class="table-scroll"><table><thead><tr><th scope="col">Card</th><th scope="col">Rarity</th><th scope="col">Sale value</th><th scope="col">Pools</th><th scope="col">Status</th><th scope="col"><span class="sr-only">Actions</span></th></tr></thead><tbody>${cards.map((card) => `<tr><td><div class="table-card"><img src="${esc(card.art)}" alt="" width="48" height="48"><span><strong>${esc(card.name)}</strong><small>${esc(card.id)}</small></span></div></td><td>${badge(card.rarity)}</td><td>${number(card.saleValue)} coins</td><td>${card.packs.length}</td><td>${card.enabled ? 'Enabled' : 'Disabled'}</td><td><button class="button small" data-action="edit-card" data-id="${esc(card.id)}" aria-label="Edit ${esc(card.name)}">Edit</button></td></tr>`).join('')}</tbody></table></div>`;
        return;
    }
    $('#card-results').innerHTML = count + `<div class="card-grid">${cards.map((card, index) => `<article class="collectible ${card.enabled ? '' : 'disabled-card'}"><div class="card-art tone-${index % 4}"><span class="art-index">${String(state.catalog.cards.indexOf(card) + 1).padStart(3, '0')}</span><img src="${esc(card.art)}" alt="${esc(card.name)} artwork" width="192" height="160" loading="lazy">${!card.enabled ? '<span class="disabled-label">Disabled</span>' : ''}</div><div class="card-details"><div class="card-meta">${badge(card.rarity)}<span>${card.packs.length} ${card.packs.length === 1 ? 'pool' : 'pools'}</span></div><h2>${esc(card.name)}</h2><p>${esc(card.description || 'No description yet.')}</p><div class="card-bottom"><span><span class="coin" aria-hidden="true">◈</span> <strong>${number(card.saleValue)}</strong> <small>coins</small></span><button data-action="edit-card" data-id="${esc(card.id)}" aria-label="Edit ${esc(card.name)}">Edit card <span aria-hidden="true">↗</span></button></div></div></article>`).join('')}</div>`;
}

function renderPacks() {
    $('#page').innerHTML = pageHead('THE OPENING EXPERIENCE', 'Packs & odds', 'Tune the price, the effort, and the chance of a great discovery.', '<button class="button primary" data-action="new-pack">+ Add pack</button>') +
        '<div class="info-banner"><span aria-hidden="true">ⓘ</span><div><strong>Odds apply to each ordinary card.</strong> Rarity is rolled first, then an enabled card is chosen equally from that rarity’s pool. Helpers are a separate future feature.</div></div>' +
        `<div class="pack-list">${state.catalog.packs.map((pack, index) => {
            const total = Object.values(pack.odds).reduce((a, b) => a + b, 0);
            return `<article class="pack-row"><div class="pack-identity"><div class="pack-symbol" aria-hidden="true">${String(index + 1).padStart(2, '0')}<span>RR</span></div><div><h2>${esc(pack.name)}</h2><p>${number(pack.price)} coins <span>·</span> ${pack.minCards === pack.maxCards ? pack.minCards : `${pack.minCards}–${pack.maxCards}`} cards <span>·</span> ${number(pack.tapsRequired)} taps</p></div><button class="button" data-action="edit-pack" data-id="${esc(pack.id)}">Edit pack</button></div><div class="odds-bar" aria-hidden="true">${state.catalog.rarities.map((r) => `<span style="flex:${pack.odds[r.id] ?? 0};background:${esc(r.color)}"></span>`).join('')}</div><div class="odds-legend">${state.catalog.rarities.map((r) => `<span>${badge(r.id)}<strong>${pack.odds[r.id] ?? 0}%</strong></span>`).join('')}<span class="odds-total ${Math.abs(total - 100) > 0.00001 ? 'error' : ''}">${number(total)}% total</span></div></article>`;
        }).join('')}</div>`;
}

function renderRarities() {
    $('#page').innerHTML = pageHead('THE VALUE OF A DISCOVERY', 'Rarities', 'Give each tier a name and a color. Set its drop chances in Packs & odds.', '<button class="button primary" data-action="new-rarity">+ Add rarity</button>') +
        `<div class="rarity-list">${state.catalog.rarities.map((rarity, index) => `<article class="rarity-row"><span class="rarity-number">${String(index + 1).padStart(2, '0')}</span><span class="rarity-swatch" style="background:${esc(rarity.color)}" aria-hidden="true">◇</span><div><h2>${esc(rarity.name)}</h2><p>${esc(rarity.id)} <span>·</span> ${state.catalog.cards.filter((c) => c.rarity === rarity.id).length} cards</p></div><code>${esc(rarity.color.toUpperCase())}</code><button class="button" data-action="edit-rarity" data-id="${esc(rarity.id)}">Edit rarity</button></article>`).join('')}</div><div class="info-banner"><span aria-hidden="true">ⓘ</span><div>New rarities start at 0% in every pack. Add cards to their pools before increasing the odds. IDs stay fixed to keep saved collections consistent.</div></div>`;
}

function renderPublish() {
    const changed = state.publishedRevision !== state.revision;
    $('#page').innerHTML = pageHead('FROM DRAFT TO DISCOVERY', 'Review & publish', 'Check the balance, then release one consistent catalog.') +
        `<div class="publish-layout"><section class="panel"><div class="panel-title"><span class="eyebrow">CATALOG CHECK</span><h2>${state.issues.length ? `${state.issues.length} ${state.issues.length === 1 ? 'issue' : 'issues'} to fix` : 'Ready when you are.'}</h2></div>${state.issues.length ? `<ul class="issue-list">${state.issues.map((issue) => `<li>${esc(issue)}</li>`).join('')}</ul>` : '<ul class="check-list"><li>Every pack’s rarity odds total 100%</li><li>Every available rarity has an enabled card</li><li>Beginner cards cover their pack’s price</li><li>Starting coins can buy a Beginner Pack</li></ul>'}<div class="publish-action"><p>Publishing makes this draft available through the game-data API. Your Flutter game is not connected yet.</p><button class="button primary" data-action="publish" ${state.issues.length || !changed ? 'disabled' : ''}>${changed ? `Publish draft v${state.revision}` : 'This draft is published'}</button><button class="button" data-action="reload">Refresh checks</button></div></section><div><section class="panel"><span class="eyebrow">NEW PLAYER BALANCE</span><h2>A starting point.</h2><form id="economy-form"><label>Starting coins<input type="number" name="startingCoins" min="0" max="1000000000" step="1" required value="${state.catalog.startingCoins}"></label><button class="button" type="submit">Save starting coins</button><p class="error" id="economy-error" role="alert"></p></form></section><section class="release-panel"><span class="eyebrow">LATEST RELEASE</span><h2>${state.publishedRevision ? `Version ${state.publishedRevision}` : 'Not published yet'}</h2><p>${state.publishedAt ? esc(`${state.publishedAt} UTC`) : 'The API stays empty until your first publish.'}</p>${state.publishedRevision ? '<a class="text-link" href="/catalog.php" target="_blank" rel="noopener">View published JSON <span aria-hidden="true">↗</span></a>' : ''}</section></div></div>`;
    $('#economy-form').addEventListener('submit', async (event) => {
        event.preventDefault();
        if (busy) return;
        const draft = structuredClone(state.catalog);
        draft.startingCoins = Number(new FormData(event.target).get('startingCoins'));
        const button = $('button', event.target);
        button.disabled = true;
        busy = true;
        try {
            state = await request('save', { catalog: draft, revision: state.revision });
            dirty = false;
            render();
            toast('Starting coins saved to draft.');
        } catch (error) {
            $('#economy-error').textContent = error.message;
        } finally { busy = false; button.disabled = false; }
    });
    $('#economy-form').addEventListener('input', () => { dirty = true; });
}

function input(label, name, value, options = '') {
    return `<label>${label}<input name="${name}" value="${esc(value)}" ${options}></label>`;
}

function showEditor(type, id) {
    const collection = { card: 'cards', pack: 'packs', rarity: 'rarities' }[type];
    const record = state.catalog[collection].find((entry) => entry.id === id);
    currentEditor = { type, id, art: record?.art ?? '/assets/sprout.svg' };
    $('#editor-title').textContent = record ? `Edit ${type}` : `Add ${type}`;
    $('#editor-error').textContent = '';
    $('#save-editor').disabled = false;
    const identity = `<div class="form-grid">${input('Name', 'name', record?.name ?? '', 'required maxlength="100"')}${input('Stable ID', 'id', record?.id ?? '', `required pattern="[a-z][a-z0-9_]{0,63}" maxlength="64" spellcheck="false" ${record ? 'readonly' : ''}`)}</div><p class="field-help">IDs use lowercase letters, numbers, and underscores. They cannot be changed after creation.</p>`;
    if (type === 'card') {
        $('#editor-fields').innerHTML = `<div class="art-upload"><img id="art-preview" src="${esc(currentEditor.art)}" alt="Card artwork preview" width="112" height="112"><div><label class="upload-label">Card artwork<input name="artUpload" id="art-upload" type="file" accept="image/png,image/jpeg,image/webp"></label><p>PNG, JPEG, or WebP. Up to 5 MB and 4096 × 4096 pixels.</p><span id="upload-status" role="status"></span></div></div>${identity}<div class="form-grid"><label>Rarity<select name="rarity">${state.catalog.rarities.map((r) => `<option value="${esc(r.id)}" ${record?.rarity === r.id ? 'selected' : ''}>${esc(r.name)}</option>`).join('')}</select></label>${input('Sale value (coins)', 'saleValue', record?.saleValue ?? 12, 'type="number" min="0" max="1000000000" step="1" required')}</div><label>Description<textarea name="description" maxlength="1000" rows="3">${esc(record?.description ?? '')}</textarea></label><fieldset><legend>Pack pools</legend><div class="checkbox-grid">${state.catalog.packs.map((p) => `<label class="check"><input type="checkbox" name="packs" value="${esc(p.id)}" ${record?.packs.includes(p.id) ? 'checked' : ''}>${esc(p.name)}</label>`).join('')}</div></fieldset><label class="check enabled-check"><input type="checkbox" name="enabled" ${!record || record.enabled ? 'checked' : ''}><span>Enabled for card draws<small>Disable a card to keep its ID while removing it from future pulls.</small></span></label>`;
        $('#art-upload').addEventListener('change', uploadArt);
    } else if (type === 'pack') {
        $('#editor-fields').innerHTML = identity + `<div class="form-grid">${input('Price (coins)', 'price', record?.price ?? 10, 'type="number" min="1" max="1000000000" step="1" required')}${input('Taps to open', 'tapsRequired', record?.tapsRequired ?? 10, 'type="number" min="1" max="1000000" step="1" required')}${input('Minimum cards', 'minCards', record?.minCards ?? 1, 'type="number" min="1" max="100" step="1" required')}${input('Maximum cards', 'maxCards', record?.maxCards ?? 1, 'type="number" min="1" max="100" step="1" required')}</div><fieldset><legend>Rarity odds per card</legend><div class="odds-inputs">${state.catalog.rarities.map((r) => `<label><span>${badge(r.id)}</span><span class="percent-input"><input name="odds-${esc(r.id)}" aria-label="${esc(r.name)} probability" type="number" min="0" max="100" step="0.01" value="${record?.odds[r.id] ?? 0}" required><span>%</span></span></label>`).join('')}</div><p class="odds-sum" id="odds-sum" role="status"></p><p class="field-help">You can save unfinished odds as a draft. Publishing requires exactly 100%.</p></fieldset>`;
        const updateTotal = () => {
            const total = [...document.querySelectorAll('[name^="odds-"]')].reduce((sum, element) => sum + Number(element.value), 0);
            $('#odds-sum').textContent = `${number(total)}% total${Math.abs(total - 100) < 0.00001 ? ' — ready' : ' — must equal 100% to publish'}`;
            $('#odds-sum').classList.toggle('error', Math.abs(total - 100) > 0.00001);
        };
        $('#editor-fields').oninput = updateTotal;
        updateTotal();
    } else {
        $('#editor-fields').innerHTML = identity + `<label>Display color<input type="color" name="color" value="${esc(record?.color ?? '#36815c')}"></label><p class="field-help">Colors help identify rarities. The rarity name remains visible alongside the color.</p>`;
    }
    if (type !== 'pack') $('#editor-fields').oninput = null;
    dirty = false;
    $('#editor').showModal();
}

async function uploadArt(event) {
    const file = event.target.files?.[0];
    if (!file || busy) return;
    if (file.size > 5 * 1024 * 1024) {
        $('#editor-error').textContent = 'Artwork must be at most 5 MB.';
        event.target.value = '';
        return;
    }
    busy = true;
    $('#save-editor').disabled = true;
    $('#upload-status').textContent = 'Uploading…';
    $('#editor-error').textContent = '';
    try {
        const body = new FormData();
        body.append('art', file);
        const response = await fetch('/upload.php', { method: 'POST', headers: { 'X-CSRF-Token': session.csrf }, body });
        const result = await response.json();
        if (!response.ok) throw new Error(result.error ?? 'Upload failed.');
        currentEditor.art = result.art;
        $('#art-preview').src = result.art;
        $('#upload-status').textContent = 'Uploaded. Save the draft to use this artwork.';
        dirty = true;
    } catch (error) {
        $('#editor-error').textContent = error.message;
        $('#upload-status').textContent = '';
        event.target.value = '';
    } finally {
        busy = false;
        $('#save-editor').disabled = false;
    }
}

function closeEditor() {
    if (busy) return;
    if (dirty && !confirm('Discard unsaved changes?')) return;
    dirty = false;
    $('#editor').close();
}

$('#editor-form').addEventListener('input', () => { dirty = true; });
$('#editor-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    if (busy) return;
    const form = new FormData(event.target);
    const draft = structuredClone(state.catalog);
    const { type, id, art } = currentEditor;
    const collection = { card: 'cards', pack: 'packs', rarity: 'rarities' }[type];
    const entry = { id: id ?? String(form.get('id')).trim(), name: String(form.get('name')).trim() };
    if (type === 'card') {
        Object.assign(entry, { rarity: form.get('rarity'), saleValue: Number(form.get('saleValue')), description: String(form.get('description')).trim(), art, packs: form.getAll('packs'), enabled: form.has('enabled') });
    } else if (type === 'pack') {
        Object.assign(entry, Object.fromEntries(['price', 'tapsRequired', 'minCards', 'maxCards'].map((key) => [key, Number(form.get(key))])));
        entry.odds = Object.fromEntries(draft.rarities.map((r) => [r.id, Number(form.get(`odds-${r.id}`))]));
    } else {
        entry.color = form.get('color');
        if (!id) draft.packs.forEach((p) => { p.odds[entry.id] = 0; });
    }
    if (id) draft[collection][draft[collection].findIndex((item) => item.id === id)] = entry;
    else draft[collection].push(entry);
    busy = true;
    $('#save-editor').disabled = true;
    $('#save-editor').textContent = 'Saving…';
    $('#editor-error').textContent = '';
    try {
        state = await request('save', { catalog: draft, revision: state.revision });
        dirty = false;
        $('#editor').close();
        render();
        toast(`${type[0].toUpperCase() + type.slice(1)} saved to draft.`);
    } catch (error) {
        $('#editor-error').textContent = error.message;
    } finally {
        busy = false;
        $('#save-editor').disabled = false;
        $('#save-editor').textContent = 'Save draft';
    }
});

document.addEventListener('click', async (event) => {
    const button = event.target.closest('[data-action]');
    if (!button || busy) return;
    const action = button.dataset.action;
    if (action.startsWith('new-') || action.startsWith('edit-')) {
        showEditor(action.split('-')[1], button.dataset.id);
    } else if (action === 'grid' || action === 'list') {
        view = action;
        renderCards();
    } else if (action === 'clear-search') {
        search = ''; rarityFilter = ''; renderCards();
    } else if (action === 'reload') {
        if (dirty && !confirm('Discard unsaved changes?')) return;
        try { await loadWorkspace(); dirty = false; toast('Checks refreshed.'); } catch (error) { toast(error.message); }
    } else if (action === 'publish') {
        if (dirty) { toast('Save starting coins before publishing.'); return; }
        if (!confirm(`Publish draft v${state.revision}? This replaces the catalog served by the API.`)) return;
        busy = true;
        button.disabled = true;
        try {
            state = await request('publish', { revision: state.revision });
            render();
            toast('Catalog published. The API now serves this version.');
        } catch (error) { toast(error.message); } finally { busy = false; button.disabled = false; }
    }
});

$('#close-editor').addEventListener('click', closeEditor);
$('#cancel-editor').addEventListener('click', closeEditor);
$('#editor').addEventListener('cancel', (event) => { event.preventDefault(); closeEditor(); });
$('#auth-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const button = $('#auth-submit');
    if (button.disabled) return;
    button.disabled = true;
    $('#auth-error').textContent = '';
    try {
        session = { ...session, ...await request(event.target.dataset.setup === 'true' ? 'setup' : 'login', Object.fromEntries(new FormData(event.target))) };
        event.target.reset();
        await loadWorkspace();
    } catch (error) { $('#auth-error').textContent = error.message; } finally { button.disabled = false; }
});
$('#logout').addEventListener('click', async () => {
    if (busy || (dirty && !confirm('Discard unsaved changes and sign out?'))) return;
    try { await request('logout', {}); dirty = false; location.reload(); } catch (error) { toast(error.message); }
});
window.addEventListener('hashchange', () => {
    if (dirty && !confirm('Discard unsaved changes?')) {
        history.replaceState(null, '', previousHash || '#cards');
        return;
    }
    dirty = false;
    previousHash = location.hash;
    render();
});
window.addEventListener('beforeunload', (event) => { if (dirty || busy) { event.preventDefault(); event.returnValue = ''; } });
document.querySelectorAll('[data-nav]').forEach((link) => link.addEventListener('click', (event) => {
    if (dirty && !confirm('Discard unsaved changes?')) event.preventDefault();
    else dirty = false;
}));
$('.skip').addEventListener('click', (event) => { event.preventDefault(); $('#main').focus(); });

try {
    session = await request('session');
    if (session.user) await loadWorkspace();
    else showAuth(session.setup);
} catch (error) {
    $('#loading').textContent = error.message;
}
