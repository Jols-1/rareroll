import {mountWorldEditor} from './world-editor.mjs';
import {worldAt,worldDefaults} from './worlds.mjs';
import {mountPrestigeEditor,prestigeDefaults,prestigeScenario} from './prestige.mjs';
import {upgradeDefaults,upgradeTotals,upgradeOpeningSeconds} from './upgrades.mjs';
import {mountUpgradeEditor} from './upgrade-editor.mjs';
import {stageDefaults,stagePreview} from './stages.mjs?phase12-1';
import {mountStageEditor} from './stage-editor.mjs';
const $ = (selector, root = document) => root.querySelector(selector);
const esc = (value) => String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const number = (value) => new Intl.NumberFormat('en', { maximumFractionDigits: 6 }).format(value);
let session = null;
let state = null;
let importPreview = null;
let currentEditor = null;
let dirty = false;
let busy = false;
let toastTimer;
let view = 'grid';
let search = '';
let rarityFilter = '';
let previousHash = location.hash;
let releaseState = null;
let economyStage = 1;
let economyRebirths = 0;
let economyUpgradeLevels = {};

async function request(action, body) {
    const response = await fetch(`/api.php?action=${action}`, {
        method: body ? 'POST' : 'GET',
        headers: body ? { 'Content-Type': 'application/json', 'X-CSRF-Token': session?.csrf ?? '' } : {},
        body: body ? JSON.stringify(body) : undefined,
    });
    const result = await response.json();
    if (result.csrf && session) session.csrf = result.csrf;
    if (!response.ok) {
        if (response.status === 401 && action !== 'login' && action !== 'mfa') {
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

function setAuthError(selector, message = '') {
    const element = $(selector);
    element.textContent = message;
    element.hidden = !message;
}

function showAuth(setup) {
    setAuthError('#auth-error');
    setAuthError('#mfa-error');
    $('#shell').hidden = true;
    $('#auth').hidden = false;
    $('#loading').hidden = true;
    $('#auth-title').textContent = setup ? 'Make yourself at home.' : 'Welcome back.';
    $('#auth-description').textContent = setup ? 'Create your private admin account. Use a password of at least 12 characters.' : 'Sign in to manage your card collection and game balance.';
    $('#auth-submit').textContent = setup ? 'Create admin account' : 'Sign in';
    $('#auth-form').dataset.setup = String(setup);
    $('#auth-form').hidden = false;
    $('#mfa-form').hidden = true;
    const usesEmail = session?.backend === 'supabase';
    const acceptsAlias = usesEmail && session?.loginAlias === true;
    $('#login-label').textContent = acceptsAlias ? 'Email Address or admin' : usesEmail ? 'Email Address' : 'Username';
    const username = $('#auth-form [name=username]');
    username.type = usesEmail && !acceptsAlias ? 'email' : 'text';
    username.inputMode = usesEmail ? 'email' : 'text';
    username.autocomplete = usesEmail && !acceptsAlias ? 'email' : 'username';
    username.autocapitalize = 'none';
    username.minLength = usesEmail ? 1 : 3;
    username.maxLength = usesEmail ? 254 : 80;
    username.setCustomValidity('');
    const password = $('#auth-form [name=password]');
    password.minLength = setup ? 12 : 1;
    password.autocomplete = setup ? 'new-password' : 'current-password';
}

$('#auth-form [name=username]').addEventListener('input', (event) => {
    const field = event.target;
    field.setCustomValidity('');
    if (session?.backend !== 'supabase' || session?.loginAlias !== true || field.value.trim() === 'admin') return;
    const email = document.createElement('input');
    email.type = 'email';
    email.value = field.value.trim();
    if (!email.validity.valid) field.setCustomValidity('Enter an email address or admin.');
});

async function loadWorkspace() {
    state = await request('catalog');
    $('#auth').hidden = true;
    $('#loading').hidden = true;
    $('#shell').hidden = false;
    $('#account-name').textContent = session.user;
    if (state.needsImport) { location.hash = '#publish'; }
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
    const route = location.hash.slice(1) || 'dashboard';
    const names = { worlds:'World Management', prestige:'Prestige Management', upgrades:'Upgrade Management', stages: 'Stage Management', dashboard: 'Dashboard', economy: 'Economy insights', artwork: 'Artwork library', configuration: 'Game configuration', history: 'Version history', releases: 'Game releases', status: 'System status', planned: 'Planned systems', cards: 'Card library', packs: 'Pack spawning', rarities: 'Rarities', publish: 'Publish' };
    const page = state.needsImport ? 'publish' : (Object.hasOwn(names, route) ? route : 'cards');
    $('#breadcrumb').textContent = names[page];
    $('#mobile-navigation').value = page;
    document.title = `${names[page]} — RareRoll Studio`;
    document.querySelectorAll('[data-nav]').forEach((link) => {
        if (link.dataset.nav === page) link.setAttribute('aria-current', 'page');
        else link.removeAttribute('aria-current');
    });
    $('#nav-card-count').textContent = (state.catalog?.cards.length ?? 0);
    $('#draft-status').textContent = state.publishedRevision === state.revision ? 'Published' : 'Unpublished draft';
    $('#revision-label').textContent = `Draft v${state.revision}`;
    ({ worlds:renderWorlds, prestige:renderPrestige, upgrades:renderUpgrades, stages: renderStages, dashboard: renderDashboard, economy: renderEconomy, artwork: renderArtwork, configuration: renderConfiguration, history: renderHistory, releases: renderReleases, status: renderStatus, planned: renderPlanned, cards: renderCards, packs: renderPacks, rarities: renderRarities, publish: renderPublish })[page]();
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

const defaultSpawnWeights = { beginner: 60, basic: 25, advanced: 10, premium: 4, legendary: 1 };
const spawnWeight = (pack) => pack.spawnWeight ?? defaultSpawnWeights[pack.id] ?? 1;
const effectiveWeight = (pack) => (pack.spawnEnabled ?? true) ? spawnWeight(pack) : 0;

function renderPacks() {
    const poolWeight = state.catalog.packs.reduce((sum, pack) => sum + effectiveWeight(pack), 0);
    $('#page').innerHTML = pageHead('THE OPENING EXPERIENCE', 'Pack spawning', 'Configure automatic pack spawning, durability, rewards and card odds.', '<button class="button primary" data-action="new-pack">+ Add pack</button>') +
        '<div class="info-banner"><span aria-hidden="true">ⓘ</span><div><strong>Odds apply to each ordinary card.</strong> Rarity is rolled first, then an enabled card is chosen equally from that rarity’s pool. Pack spawn probabilities are separate from these card rarity probabilities.</div></div>' +
        `<div class="pack-list">${state.catalog.packs.map((pack, index) => {
            const total = Object.values(pack.odds).reduce((a, b) => a + b, 0);
            return `<article class="pack-row"><div class="pack-identity"><div class="pack-symbol" aria-hidden="true">${String(index + 1).padStart(2, '0')}<span>RR</span></div><div><h2>${esc(pack.name)}</h2><p>${pack.spawnEnabled === false ? 'Disabled' : 'Enabled'} / weight ${number(spawnWeight(pack))} / ${number(poolWeight > 0 ? effectiveWeight(pack) / poolWeight * 100 : 0)}% spawn chance <span>·</span> ${pack.minCards === pack.maxCards ? pack.minCards : `${pack.minCards}–${pack.maxCards}`} cards <span>·</span> ${number(pack.tapsRequired)} taps</p></div><button class="button" data-action="edit-pack" data-id="${esc(pack.id)}">Edit pack</button></div><div class="odds-bar" aria-hidden="true">${state.catalog.rarities.map((r) => `<span style="flex:${pack.odds[r.id] ?? 0};background:${esc(r.color)}"></span>`).join('')}</div><div class="odds-legend">${state.catalog.rarities.map((r) => `<span>${badge(r.id)}<strong>${pack.odds[r.id] ?? 0}%</strong></span>`).join('')}<span class="odds-total ${Math.abs(total - 100) > 0.00001 ? 'error' : ''}">${number(total)}% total</span></div></article>`;
        }).join('')}</div>`;
}

function renderRarities() {
    $('#page').innerHTML = pageHead('THE VALUE OF A DISCOVERY', 'Rarities', 'Give each tier a name and a color. Set its drop chances in Pack spawning.', '<button class="button primary" data-action="new-rarity">+ Add rarity</button>') +
        `<div class="rarity-list">${state.catalog.rarities.map((rarity, index) => `<article class="rarity-row"><span class="rarity-number">${String(index + 1).padStart(2, '0')}</span><span class="rarity-swatch" style="background:${esc(rarity.color)}" aria-hidden="true">◇</span><div><h2>${esc(rarity.name)}</h2><p>${esc(rarity.id)} <span>·</span> ${state.catalog.cards.filter((c) => c.rarity === rarity.id).length} cards</p></div><code>${esc(rarity.color.toUpperCase())}</code><button class="button" data-action="edit-rarity" data-id="${esc(rarity.id)}">Edit rarity</button></article>`).join('')}</div><div class="info-banner"><span aria-hidden="true">ⓘ</span><div>New rarities start at 0% in every pack. Add cards to their pools before increasing the odds. IDs stay fixed to keep saved collections consistent.</div></div>`;
}

function renderPublish(configurationOnly = false) {
    if (state.needsImport) {
        $('#page').innerHTML = pageHead('CONTENT IMPORT', 'Import existing content', 'No catalog has been seeded automatically. Import your verified legacy export.') + transferPanel();
        bindTransfer(); return;
    }
    const changed = state.publishedRevision !== state.revision;
    const releaseVersion = state.currentVersion ?? state.publishedRevision;
    $('#page').innerHTML = pageHead('FROM DRAFT TO DISCOVERY', 'Review & publish', 'Check the balance, then release one consistent catalog.') +
        `<div class="publish-layout"><section class="panel"><div class="panel-title"><span class="eyebrow">CATALOG CHECK</span><h2>${state.issues.length ? `${state.issues.length} ${state.issues.length === 1 ? 'issue' : 'issues'} to fix` : 'Ready when you are.'}</h2></div>${state.issues.length ? `<ul class="issue-list">${state.issues.map((issue) => `<li>${esc(issue)}</li>`).join('')}</ul>` : '<ul class="check-list"><li>Every pack’s rarity odds total 100%</li><li>Every available rarity has an enabled card</li><li>Beginner cards cover their pack’s price</li><li>Starting coins can buy a Beginner Pack</li></ul>'}<div class="publish-action"><p>Publishing makes this draft available through the game-data API. Existing mobile clients keep their supported contract and historical snapshots.</p><button class="button primary" data-action="publish" ${state.issues.length || !changed || session.canPublish === false ? 'disabled' : ''}>${changed ? `Publish draft v${state.revision}` : 'This draft is published'}</button><button class="button" data-action="reload">Refresh checks</button></div></section><div><section class="panel"><span class="eyebrow">NEW PLAYER BALANCE</span><h2>A starting point.</h2><form id="economy-form"><label>Starting coins<input type="number" name="startingCoins" min="0" max="1000000000" step="1" required value="${state.catalog.startingCoins}"></label><button class="button" type="submit">Save starting coins</button><p class="error" id="economy-error" role="alert"></p></form></section><section class="release-panel"><span class="eyebrow">LATEST RELEASE</span><h2>${releaseVersion ? `Version ${releaseVersion}` : 'Not published yet'}</h2><p>${state.publishedAt ? esc(`${state.publishedAt} UTC`) : 'The API stays empty until your first publish.'}</p>${releaseVersion ? '<a class="text-link" href="/catalog.php" target="_blank" rel="noopener">View published JSON <span aria-hidden="true">↗</span></a>' : ''}</section></div></div>`;
    if (session.backend === 'supabase' && !configurationOnly) {
        $('#page').insertAdjacentHTML('beforeend', transferPanel() + `<section class="panel"><h2>Release changes</h2><ul>${(state.summary ?? []).map((line) => `<li>${esc(line)}</li>`).join('') || '<li>No content changes.</li>'}</ul><h2>Immutable release history</h2><div id="release-history"></div><button class="button" id="more-history">Load older releases</button></section>`);
        bindTransfer(); loadHistory();
        $('#more-history').addEventListener('click', () => loadHistory(Number($('#more-history').dataset.before) || undefined));
    }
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
    const remove = $('#delete-record');
    remove.hidden = type !== 'card' || !record || !Array.isArray(state.publishedCardIds);
    remove.textContent = state.publishedCardIds?.includes(id) ? 'Disable card' : 'Delete draft card';
    $('#editor-title').textContent = record ? `Edit ${type}` : `Add ${type}`;
    $('#editor-error').textContent = '';
    $('#save-editor').disabled = false;
    const identity = `<div class="form-grid">${input('Name', 'name', record?.name ?? '', 'required maxlength="100"')}${input('Stable ID', 'id', record?.id ?? '', `required pattern="[a-z][a-z0-9_]{0,63}" maxlength="64" spellcheck="false" ${record ? 'readonly' : ''}`)}</div><p class="field-help">IDs use lowercase letters, numbers, and underscores. They cannot be changed after creation.</p>`;
    if (type === 'card') {
        $('#editor-fields').innerHTML = `<div class="art-upload"><img id="art-preview" src="${esc(currentEditor.art)}" alt="Card artwork preview" width="112" height="112"><div><label class="upload-label">Card artwork<input name="artUpload" id="art-upload" type="file" accept="image/png,image/jpeg,image/webp"></label><p>PNG, JPEG, or WebP. Up to 5 MB and 4096 × 4096 pixels.</p><span id="upload-status" role="status"></span></div></div>${identity}<div class="form-grid"><label>Rarity<select name="rarity">${state.catalog.rarities.map((r) => `<option value="${esc(r.id)}" ${record?.rarity === r.id ? 'selected' : ''}>${esc(r.name)}</option>`).join('')}</select></label>${input('Sale value (coins)', 'saleValue', record?.saleValue ?? 12, 'type="number" min="0" max="1000000000" step="1" required')}</div><label>Description<textarea name="description" maxlength="1000" rows="3">${esc(record?.description ?? '')}</textarea></label><fieldset><legend>Pack pools</legend><div class="checkbox-grid">${state.catalog.packs.map((p) => `<label class="check"><input type="checkbox" name="packs" value="${esc(p.id)}" ${record?.packs.includes(p.id) ? 'checked' : ''}>${esc(p.name)}</label>`).join('')}</div></fieldset><label class="check enabled-check"><input type="checkbox" name="enabled" ${!record || record.enabled ? 'checked' : ''}><span>Enabled for card draws<small>Disable a card to keep its ID while removing it from future pulls.</small></span></label>`;
        $('#art-upload').addEventListener('change', uploadArt);
    } else if (type === 'pack') {
        $('#editor-fields').innerHTML = identity + `<label class="check"><input type="checkbox" name="spawnEnabled" ${record?.spawnEnabled === false ? '' : 'checked'}>Enabled for automatic spawning</label><p class="field-help">Relative weight among enabled packs. Zero excludes this pack. Effective probabilities update after saving. Card rarity odds below apply independently.</p><div class="form-grid">${input('Spawn weight', 'spawnWeight', record ? spawnWeight(record) : 1, 'type="number" min="0" max="1000000" step="any" required')}${input('Pack durability', 'tapsRequired', record?.tapsRequired ?? 10, 'type="number" min="1" max="1000000" step="1" required')}${input('Minimum cards', 'minCards', record?.minCards ?? 1, 'type="number" min="1" max="100" step="1" required')}${input('Maximum cards', 'maxCards', record?.maxCards ?? 1, 'type="number" min="1" max="100" step="1" required')}</div><fieldset><legend>Rarity odds per card</legend><div class="odds-inputs">${state.catalog.rarities.map((r) => `<label><span>${badge(r.id)}</span><span class="percent-input"><input name="odds-${esc(r.id)}" aria-label="${esc(r.name)} probability" type="number" min="0" max="100" step="0.01" value="${record?.odds[r.id] ?? 0}" required><span>%</span></span></label>`).join('')}</div><p class="odds-sum" id="odds-sum" role="status"></p><p class="field-help">You can save unfinished odds as a draft. Publishing requires exactly 100%.</p></fieldset>`;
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
        Object.assign(entry, Object.fromEntries(['spawnWeight', 'tapsRequired', 'minCards', 'maxCards'].map((key) => [key, Number(form.get(key))])));
        const previous = draft.packs.find((pack) => pack.id === id);
        entry.price = previous?.price ?? 10; // Hidden V1 compatibility data.
        entry.spawnEnabled = form.has('spawnEnabled');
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
            state = await request('publish', { revision: state.revision, currentVersion: state.currentVersion ?? null });
            render();
            toast('Catalog published. The API now serves this version.');
        } catch (error) { toast(error.message); } finally { busy = false; button.disabled = false; }
    }
});

$('#close-editor').addEventListener('click', closeEditor);
$('#cancel-editor').addEventListener('click', closeEditor);
$('#delete-record').addEventListener('click', async () => {
    if (busy || currentEditor?.type !== 'card' || !currentEditor.id || !Array.isArray(state.publishedCardIds)) return;
    const {id} = currentEditor;
    const published = state.publishedCardIds.includes(id);
    if (!confirm(published ? 'Disable this published card for future draws? Its ID and history are preserved for existing saves.' : 'Delete this unpublished card from the draft? Unsaved editor changes will be discarded.')) return;
    const draft = structuredClone(state.catalog);
    if (published) draft.cards.find(card => card.id === id).enabled = false;
    else draft.cards = draft.cards.filter(card => card.id !== id);
    busy = true;
    $('#delete-record').disabled = true;
    try {
        state = await request('save', {catalog: draft, revision: state.revision});
        dirty = false;
        $('#editor').close();
        render();
        toast(published ? 'Card disabled in draft. Publish to apply.' : 'Unpublished card deleted from draft.');
    } catch (error) { $('#editor-error').textContent = error.message; }
    finally { busy = false; $('#delete-record').disabled = false; }
});
$('#editor').addEventListener('cancel', (event) => { event.preventDefault(); closeEditor(); });
$('#auth-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const button = $('#auth-submit');
    if (button.disabled) return;
    button.disabled = true;
    setAuthError('#auth-error');
    setAuthError('#mfa-error');
    try {
        session = { ...session, ...await request(event.target.dataset.setup === 'true' ? 'setup' : 'login', Object.fromEntries(new FormData(event.target))) };
        event.target.reset();
        if (session.mfa) {
            $('#auth-form').hidden = true; $('#mfa-form').hidden = false;
            $('#mfa-qr').hidden = !session.mfa.qr;
            if (session.mfa.qr) $('#mfa-qr').src = session.mfa.qr;
            session.mfa = null;
        } else await loadWorkspace();
    } catch (error) { setAuthError('#auth-error', error.message); } finally { button.disabled = false; }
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
$('#mobile-navigation').addEventListener('change', event => {
    if (dirty && !confirm('Discard unsaved changes?')) { event.target.value = location.hash.slice(1) || 'dashboard'; return; }
    dirty = false;
    location.hash = event.target.value;
});
$('.skip').addEventListener('click', (event) => { event.preventDefault(); $('#main').focus(); });


function transferPanel() {
    return `<section class="panel"><h2>Import / export</h2><p>Imports replace the shared draft only after preview and confirmation. Publishing is separate. Existing IDs are preserved.</p>
    <button class="button" id="export-content">Export content JSON</button>
    <label>Import source<select id="import-source"><option value="published">Published content (parity release)</option><option value="draft">Working draft</option></select></label><label>Catalog or legacy bundle JSON<input id="import-content" type="file" accept=".json,application/json"></label>
    <div id="import-preview" role="status"></div><button class="button" id="apply-import" disabled>Apply preview to draft</button>
    <label>Legacy artwork files (original filenames)<input id="legacy-art" type="file" multiple accept="image/png,image/jpeg,image/webp"></label>
    <p id="legacy-status" role="status"></p></section>`;
}
function bindTransfer() {
    importPreview = null;
    $('#export-content').addEventListener('click', async () => {
        try {
            const exported = await request('export');
            const url = URL.createObjectURL(new Blob([JSON.stringify(exported, null, 2)], { type: 'application/json' }));
            const a = document.createElement('a'); a.href = url; a.download = 'rareroll-content.json'; a.click(); URL.revokeObjectURL(url);
        } catch (error) { toast(error.message); }
    });
    $('#import-source').addEventListener('change', () => { importPreview = null; $('#apply-import').disabled = true; $('#import-content').value = ''; $('#import-preview').textContent = 'Choose the JSON again to preview this source.'; });
    $('#import-content').addEventListener('change', async (event) => {
        importPreview = null; $('#apply-import').disabled = true;
        const file = event.target.files?.[0]; if (!file) return;
        try {
            if (file.size > 1800000) throw new Error('Import is too large.');
            const input = JSON.parse(await file.text());
            input.source = $('#import-source').value;
            if (input.published === null) input.source = 'draft';
            importPreview = await request('preview', input);
            $('#import-preview').innerHTML = `<ul>${[...importPreview.summary, ...importPreview.issues].map((line) => `<li>${esc(line)}</li>`).join('')}</ul><p>Preview at draft revision ${importPreview.revision}. Required custom artwork must be staged before publishing.</p>`;
            $('#apply-import').disabled = false;
        } catch (error) { $('#import-preview').textContent = error.message; }
    });
    $('#apply-import').addEventListener('click', async () => {
        if (!importPreview || busy || !confirm('Replace the shared draft with this preview?')) return;
        busy = true;
        try { state = await request('save', { catalog: importPreview.catalog, revision: importPreview.revision }); render(); toast('Imported into draft. Nothing was published.'); }
        catch (error) { toast(error.message); } finally { busy = false; }
    });
    $('#legacy-art').addEventListener('change', async (event) => {
        const files = [...event.target.files]; if (!files.length || busy) return;
        if (!confirm(`Stage ${files.length} artwork files using their original IDs? They remain private until published.`)) return;
        busy = true;
        try {
            for (const file of files) {
                if (!/^[a-f0-9]{32}\.(png|jpg|webp)$/.test(file.name)) throw new Error(`Invalid artwork filename: ${file.name}`);
                const form = new FormData(); form.append('art', file); form.append('legacyId', file.name);
                const response = await fetch('/upload.php', { method: 'POST', headers: { 'X-CSRF-Token': session.csrf }, body: form });
                const reply = await response.json(); if (!response.ok) throw new Error(reply.error ?? 'Artwork staging failed.');
                $('#legacy-status').textContent = `Staged ${file.name}`;
            }
            $('#legacy-status').textContent = 'Artwork staged. IDs and bytes preserved. Review before publishing.';
        } catch (error) { $('#legacy-status').textContent = error.message; } finally { busy = false; }
    });
}
async function loadHistory(before) {
    const target = $('#release-history');
    const more = $('#more-history');
    if (!target || !more || more.dataset.loading === 'true') return;
    more.dataset.loading = 'true';
    more.disabled = true;
    try {
        const { releases } = await request(before ? `history&before=${before}` : 'history');
        if (!target.isConnected) return;
        target.insertAdjacentHTML('beforeend', releases.map((r) => `<article class="history-row"><div><strong>Release ${number(r.version)}</strong><p>${esc(r.published_at)} · ${r.restored_from ? `Restored from ${number(r.restored_from)}` : `Draft ${number(r.draft_revision)}`}</p></div><button class="button" data-restore="${r.version}" ${session.canPublish ? '' : 'disabled'}>Restore as new release</button></article>`).join('') || '<p>No releases yet.</p>');
        more.disabled = releases.length < 50;
        more.dataset.before = releases.at(-1)?.version ?? '';
    } catch (error) { if (target.isConnected) { target.insertAdjacentHTML('beforeend', `<p class="error">${esc(error.message)}</p>`); more.disabled = false; } }
    finally { more.dataset.loading = 'false'; }
}
$('#page').addEventListener('click', async (event) => {
    const restore = event.target.closest('[data-restore]'); if (!restore || busy) return;
    if (!confirm(`Restore release ${restore.dataset.restore} as a new release? Published IDs must remain compatible.`)) return;
    busy = true;
    try { state = await request('rollback', { version: Number(restore.dataset.restore), currentVersion: state.currentVersion, revision: state.revision }); render(); toast('Compatible rollback published as a new release.'); }
    catch (error) { toast(error.message); } finally { busy = false; }
});
$('#mfa-form').addEventListener('submit', async (event) => {
    event.preventDefault(); if (busy) return; busy = true;
    setAuthError('#mfa-error');
    try { session = { ...session, ...await request('mfa', Object.fromEntries(new FormData(event.target))) }; event.target.reset(); $('#mfa-qr').removeAttribute('src'); await loadWorkspace(); }
    catch (error) { setAuthError('#mfa-error', error.message); } finally { busy = false; }
});
$('#mfa-cancel').addEventListener('click', async () => { try { await request('logout', {}); location.reload(); } catch (error) { toast(error.message); } });

try {
    session = await request('session');
    if (session.user) await loadWorkspace();
    else {
        showAuth(session.setup);
        if (session.mfa) { $('#auth-form').hidden = true; $('#mfa-form').hidden = false; $('#mfa-qr').hidden = !session.mfa.qr; if (session.mfa.qr) $('#mfa-qr').src = session.mfa.qr; session.mfa = null; }
    }
} catch (error) {
    $('#loading').textContent = error.message;
}

function renderDashboard() {
    const active = state.catalog.packs.filter(p => effectiveWeight(p) > 0).length;
    $('#page').innerHTML = pageHead('OVERVIEW', 'RareRoll Studio', 'Build the next discovery. Review every change before it reaches players.') +
        `<div class="stats"><div><span class="stat-label">COLLECTION</span><strong>${number(state.catalog.cards.length)}</strong><span>${state.catalog.cards.filter(c => c.enabled).length} enabled cards</span></div><div><span class="stat-label">SPAWN POOL</span><strong>${active}</strong><span>Eligible pack tiers</span></div><div><span class="stat-label">LIVE CATALOG</span><strong>${state.currentVersion ?? '—'}</strong><span>Draft revision ${state.revision}</span></div></div>
        <div class="module-grid"><section class="panel"><span class="eyebrow">CONTENT WORKFLOW</span><h2>Your next release</h2><p>${state.issues.length ? `${state.issues.length} validation issues need attention.` : 'Catalog validation passed.'}</p><div class="action-row"><a class="button" href="#packs">Tune spawning</a><a class="button primary" href="#publish">Review & publish</a></div></section><section class="panel"><span class="eyebrow">BALANCE</span><h2>Understand each opening</h2><p>Inspect weighted pack probabilities, ordinary-card rewards and income per base progress.</p><a class="button" href="#economy">Explore economy</a></section><section class="panel"><span class="eyebrow">ANDROID</span><h2>Game releases</h2><p>Track builds, checksums and release notes separately from catalog history.</p><a class="button" href="#releases">Manage APK releases</a></section><section class="panel"><span class="eyebrow">NEXT SYSTEMS</span><h2>Room to grow</h2><p>Review the contracts needed for stages, mastery and prestige before enabling new mechanics.</p><a class="button" href="#planned">View module readiness</a></section></div>`;
}

function renderArtwork() {
    const assets = new Map();
    const add = (art, record, type) => {
        const entry = assets.get(art) ?? {art, cards: [], worlds: []};
        entry[type].push(record); assets.set(art, entry);
    };
    state.catalog.cards.forEach(card => add(card.art, card, 'cards'));
    (state.catalog.worlds?.worlds ?? []).filter(world => world.background).forEach(world => add(world.background, world, 'worlds'));
    $('#page').innerHTML = pageHead('IMMUTABLE ASSETS', 'Artwork library', `${assets.size} referenced assets. Manage card or world references; released bytes are preserved.`) +
        `<div class="card-grid">${[...assets.values()].map(asset => {
            const name = asset.cards[0]?.name ?? asset.worlds[0].name;
            return `<article class="panel asset-panel"><img src="${esc(asset.art)}" alt="${esc(name)} artwork" loading="lazy" width="160" height="160"><h2>${esc(name)}</h2><p>${asset.cards.length} card references / ${asset.worlds.length} world references</p><code>${esc(asset.art)}</code>${asset.cards.length ? `<button class="button" data-action="edit-card" data-id="${esc(asset.cards[0].id)}">Manage artwork</button>` : '<a class="button" href="#worlds">Manage world artwork</a>'}</article>`;
        }).join('')}</div>`;
}

function renderConfiguration() {
    // Reuse the established form validation/save behavior, then retain only configuration controls.
    renderPublish(true);
    const economy = $('#economy-form')?.closest('.panel');
    $('#page').replaceChildren();
    $('#page').innerHTML = pageHead('GAME RULES', 'Game configuration', 'Starting balance applies to new saves. Existing players keep their progress.');
    if (economy) $('#page').append(economy);
    $('#page').insertAdjacentHTML('beforeend', '<section class="panel"><h2>Automatic spawning</h2><p>Spawn weights, durability and reward ranges are managed per pack. Prices remain compatibility data for older APKs.</p><a class="button" href="#packs">Manage pack spawning</a></section>');
    if (session.backend === 'supabase') { $('#page').insertAdjacentHTML('beforeend', transferPanel()); bindTransfer(); }
}

function renderHistory() {
    $('#page').innerHTML = pageHead('AUDIT & RECOVERY', 'Version history', 'Restoring appends a compatible release. It never rewrites history or removes artwork.') +
        `<section class="panel"><p>Current release: ${state.currentVersion ?? 'None'} · Draft: ${state.revision}</p>${session.backend === 'supabase' ? '<div id="release-history"></div><button class="button" id="more-history">Load older releases</button>' : '<p>Paged immutable history requires the Supabase backend.</p>'}</section>`;
    if (session.backend === 'supabase') {
        loadHistory();
        $('#more-history').addEventListener('click', () => loadHistory(Number($('#more-history').dataset.before) || undefined));
    }
}

function renderEconomy() {
    const report = stagePreview(state.catalog,state.catalog.stages??stageDefaults(state.catalog),economyStage,worldAt(state.catalog.worlds??worldDefaults(state.catalog),economyStage));
    const metric = value => value === null ? 'Invalid pool' : number(value);
    const upgradeConfig=state.catalog.upgrades??upgradeDefaults(),powers=upgradeTotals(upgradeConfig,economyUpgradeLevels);
    const earned=prestigeScenario(state.catalog.prestige??prestigeDefaults(),economyRebirths);
    powers.tapPower=Math.max(1,Math.min(1000000000,Math.floor((1+powers.tapFlat)*(1+powers.tapPercent+earned.taps))));
    const workSeconds=report.rows.reduce((sum,row)=>sum+row.probability*(upgradeOpeningSeconds(upgradeConfig,economyUpgradeLevels,row.progress,4,earned.taps)??0),0)*report.required;
    const income=report.sale===null?null:((report.sale*report.required+report.milestoneCardIncome)*powers.expectedSaleMultiplier+report.coins)*(1+earned.coins);
    $('#page').innerHTML = pageHead('READ-ONLY ANALYSIS', 'Economy insights', 'Stage-adjusted expectations from the current draft. Packs spawn for free.') +
        `<section class="panel"><h2>Owned-upgrade scenario</h2><label>Rebirth count<input id="economy-rebirths" type="number" min="0" max="1000000" step="1" value="${economyRebirths}"></label><p>Rebirth scenario assumes current draft rewards for each rebirth; existing saved bonuses may differ.</p><p>What-if levels may include future shops. Uses additive bonuses, individual attack intervals and the actual cost/effect formulas. Four evenly spaced taps per second, without Special Cards.</p><label>Upgrade levels JSON (stable ID to level)<textarea id="economy-upgrade-levels">${esc(JSON.stringify(economyUpgradeLevels,null,2))}</textarea></label><button class="button" id="preview-economy-upgrades">Apply scenario</button><p class="error" id="economy-upgrade-error" role="alert"></p><p>${number(powers.tapPower)} tap power / ${number(powers.autoDps)} auto damage/sec. Estimated active work ${number(workSeconds)} seconds per stage. Expected proceeds ${metric(income)} coins including Critical Coins and milestones.</p></section><section class="panel"><label>Preview stage<input id="economy-stage" type="number" min="1" max="1000000" step="1" value="${economyStage}"></label><p>Stage ${economyStage}: ${report.required} packs ? durability ?${number(report.durability)} ? card quantity ?${number(report.rewards)} ? ${report.coins} milestone coins</p><p>The Dart simulator includes actual helper/reward transactions and reveal timing; this preview excludes those effects.</p></section><div class="stats"><div><span class="stat-label">COINS / OPENING</span><strong>${metric(report.sale)}</strong><span>Weighted ordinary-card sale value</span></div><div><span class="stat-label">PROGRESS / OPENING</span><strong>${number(report.progress)}</strong><span>Weighted base durability</span></div><div><span class="stat-label">COINS / PROGRESS</span><strong>${metric(report.perProgress)}</strong><span>Long-run baseline ratio</span></div></div>
        <div class="table-scroll"><table><caption>Draft pack reward expectations</caption><thead><tr><th scope="col">Pack</th><th scope="col">Spawn chance</th><th scope="col">Cards / opening</th><th scope="col">Coins / opening</th><th scope="col">Base progress</th></tr></thead><tbody>${report.rows.map(row => `<tr><th scope="row">${esc(row.name)}</th><td>${number(row.probability * 100)}%</td><td>${number(row.expectedCards)}</td><td>${metric(row.sale)}</td><td>${number(row.progress)}</td></tr>`).join('')}</tbody></table></div><section class="panel"><h2>What these numbers mean</h2><p>Rarity is rolled independently per ordinary card, then enabled cards in that pack and rarity are equally likely. Reward count is uniform between the configured bounds. Disabled packs contribute zero spawn probability.</p><p>The baseline table excludes upgrades and bonuses. The scenario above includes upgrade effects, scheduled automatic attacks and Critical Coins. Helper drops, Special Cards, opening presentation and player decisions require the full simulator. These are estimates, not guaranteed rewards.</p></section>`;
    $('#preview-economy-upgrades').onclick=()=>{try{const levels=JSON.parse($('#economy-upgrade-levels').value);if(!levels||typeof levels!=='object'||Array.isArray(levels))throw Error('Enter an upgrade-level object.');upgradeTotals(upgradeConfig,levels);economyUpgradeLevels=levels;renderEconomy();}catch(error){$('#economy-upgrade-error').textContent=error.message;}};
    $('#economy-rebirths').addEventListener('change',event=>{const n=Number(event.target.value);if(Number.isInteger(n)&&n>=0&&n<=1000000){economyRebirths=n;renderEconomy();}});
    $('#economy-stage').addEventListener('change',event=>{const n=Number(event.target.value);if(Number.isInteger(n)&&n>=1&&n<=1000000){economyStage=n;renderEconomy();}});
}

function renderStatus() {
    $('#page').innerHTML = pageHead('OPERATIONS', 'System status', 'Workspace reads validate the current authenticated connection.') +
        `<section class="panel"><dl class="status-list"><dt>Backend</dt><dd>${esc(session.backend)}</dd><dt>Workspace permission</dt><dd>${session.canPublish ? 'Publisher' : 'Editor'}</dd><dt>Draft revision</dt><dd>${state.revision}</dd><dt>Active catalog</dt><dd>${state.currentVersion ?? 'Not published'}</dd><dt>Validation issues</dt><dd>${state.issues.length}</dd><dt>Client contract</dt><dd>V1 catalog · additive spawn fields · historical prices retained</dd></dl><p>Flutter reads Supabase directly and retains offline caches. This website does not hold player saves.</p><button class="button" data-action="reload">Refresh connection & checks</button></section><section class="panel"><h2>Recovery</h2><p>Catalog rollback is available in Version history. Website recovery uses the verified private hosting backup. APK withdrawal hides a download while preserving its release record; it does not downgrade installed saves.</p><a class="button" href="#history">Open version history</a></section>`;
}

function renderPlanned() {
    const modules = [
        ['Boss packs', 'Future boss-specific objectives and reward contracts. Ordinary stage progression is managed in Stage Management.'],
        ['Upgrade milestones', 'Future milestones and automatic purchasing remain deferred. Upgrade shops are managed in Upgrade Management.'],
        ['Card Mastery', 'Stable card IDs, mastery thresholds, duplicate requirements and permanent bonuses.'],
        ['Permanent Special Cards', 'Separate collectible category, drop pools, stacking limits and bonus definitions.'],
        ['Boosters & consumables', 'Duration, stacking, inventory, expiry and offline-clock behavior.'],
        ['Quests, achievements & contracts', 'Objective IDs, counters, reward claims and versioned completion state.'],
        ['Events', 'UTC availability windows, audience rules and fallback when offline.'],
    ];
    $('#page').innerHTML = pageHead('FUTURE MODULES', 'Planned systems', 'Prepared navigation and contract boundaries. These systems are not enabled or sent to the mobile game.') +
        `<div class="module-grid">${modules.map(([name, description]) => `<section class="panel"><span class="status-pill">Planned · client contract required</span><h2>${name}</h2><p>${description}</p><p>Activation requires a separately approved gameplay phase, save migration and client verification.</p></section>`).join('')}</div>`;
}

async function releaseRequest(body) {
    const response = await fetch('/releases.php', {method: body ? 'POST' : 'GET', headers: body ? {'Content-Type': 'application/json', 'X-CSRF-Token': session.csrf} : {}, body: body ? JSON.stringify(body) : undefined});
    const result = await response.json();
    if (!response.ok) { if (response.status === 401) showAuth(false); throw new Error(result.error ?? 'Release request failed.'); }
    return result;
}

async function renderReleases() {
    $('#page').innerHTML = pageHead('ANDROID', 'Game releases', 'APK builds have their own immutable metadata and status history.') + '<p role="status">Loading release registry…</p>';
    const target = $('#page').lastElementChild;
    try {
        releaseState = await releaseRequest();
        if (!target.isConnected) return;
        $('#page').innerHTML = pageHead('ANDROID', 'Game releases', 'Record an existing GitHub release asset. This does not upload or publish an APK.') +
            `<section class="info-banner"><div><strong>${releaseState.distributionEnabled ? 'Public distribution enabled by operator' : 'Public distribution disabled'}</strong><p>Public release needs operator approval, production signing and removal of temporary admin access. Metadata candidates stay private. APK files are hosted as GitHub release assets.</p></div></section>
            <section class="panel"><h2>Add release candidate</h2><form id="apk-form"><div class="form-grid">${input('Version', 'version', '', 'required placeholder="1.0.0" maxlength="40"')}${input('Build number', 'build', '', 'type="number" min="1" max="2100000000" required')}${input('Android package ID', 'package', 'com.example.rareroll', 'required maxlength="150"')}${input('Minimum Android API', 'minSdk', 24, 'type="number" min="1" max="100" required')}${input('APK size in bytes', 'bytes', '', 'type="number" min="1" max="500000000" required')}<label>Signing<select name="signing"><option value="debug">Debug (private testing only)</option><option value="release">Production release</option></select></label></div>${input('GitHub release asset URL', 'url', '', 'type="url" required maxlength="500" placeholder="https://github.com/owner/repo/releases/download/v1.0.0/app.apk"')}${input('APK SHA-256', 'sha256', '', 'required pattern="[a-fA-F0-9]{64}" maxlength="64" spellcheck="false"')}<label>Release notes<textarea name="notes" required maxlength="8000" rows="4"></textarea></label><p class="field-help">Verify bytes, checksum, package, signature and installation before public approval. Metadata is not binary verification. Saved build records cannot be edited or deleted.</p><p id="apk-error" class="error" role="alert"></p><button class="button primary">Save private candidate</button></form></section>
            <section class="panel"><h2>Release registry</h2>${releaseState.releases.length ? [...releaseState.releases].reverse().map(r => `<article class="apk-record"><div class="action-row"><h3>${esc(r.version)} +${number(r.build)}</h3><span class="status-pill">${esc(r.status)}</span></div><p>${esc(r.package)} · API ${number(r.minSdk)}+ · ${number(r.bytes)} bytes · ${esc(r.signing)} signing</p><p class="release-notes">${esc(r.notes)}</p><code>SHA-256 ${esc(r.sha256)}</code><p class="release-url">${esc(r.url)}</p><p>Recorded ${esc(r.createdAt)} by ${esc(r.createdBy)}</p><div class="action-row"><button class="button" data-apk-id="${esc(r.id)}" data-apk-status="published" ${releaseState.distributionEnabled && session.canPublish && r.signing === 'release' && r.status !== 'published' ? '' : 'disabled'}>Publish download</button><button class="button" data-apk-id="${esc(r.id)}" data-apk-status="withdrawn" ${session.canPublish && r.status !== 'withdrawn' ? '' : 'disabled'}>Withdraw</button></div><details><summary>Status history</summary><ul>${(r.events ?? []).map(e => `<li>${esc(e.status)} · ${esc(e.at)} · ${esc(e.by)}</li>`).join('') || '<li>Private candidate created.</li>'}</ul></details></article>`).join('') : '<p>No APK releases recorded. Existing local APK files remain untouched.</p>'}</section>`;
        $('#apk-form').addEventListener('input', () => { dirty = true; });
        $('#apk-form').addEventListener('submit', async event => {
            event.preventDefault(); if (busy) return;
            const form = event.target;
            const data = Object.fromEntries(new FormData(form));
            for (const key of ['build', 'minSdk', 'bytes']) data[key] = Number(data[key]);
            busy = true; $('button', form).disabled = true;
            try { await releaseRequest({...data, revision: releaseState.revision}); dirty = false; await renderReleases(); toast('Private APK candidate recorded.'); }
            catch (error) { if ($('#apk-error')) $('#apk-error').textContent = error.message; }
            finally { busy = false; $('button', form).disabled = false; }
        });
    } catch (error) { if (target.isConnected) target.innerHTML = `<span class="error">${esc(error.message)}</span> <button class="button" id="retry-releases">Retry</button>`; $('#retry-releases')?.addEventListener('click', renderReleases); }
}

$('#page').addEventListener('click', async event => {
    const button = event.target.closest('[data-apk-id]');
    if (!button || busy || dirty || !releaseState) return;
    if (!confirm(`${button.dataset.apkStatus === 'published' ? 'Publish this APK download publicly' : 'Withdraw this APK download'}? Installed games and release history are preserved.`)) return;
    busy = true;
    try { await releaseRequest({action: 'transition', id: button.dataset.apkId, status: button.dataset.apkStatus, revision: releaseState.revision}); await renderReleases(); toast('APK status updated.'); }
    catch (error) { toast(error.message); }
    finally { busy = false; }
});

function renderStages() {
    $('#page').innerHTML=pageHead('PROGRESSION','Stage Management','Configure stage requirements, local scaling, pack unlocks and one-time milestones.')+'<div id="stages-root"></div>';
    mountStageEditor($('#stages-root'),state.catalog,{
        dirty:()=>{dirty=true;},
        save:async stages=>{
            if(busy)throw Error('Another operation is still running.');
            busy=true;
            try {state=await request('save',{catalog:{...structuredClone(state.catalog),stages},revision:state.revision});dirty=false;render();toast('Stage rules saved to draft. Review before publishing.');}
            finally{busy=false;}
        },
    });
}

function renderUpgrades(){
 $('#page').innerHTML=pageHead('PROGRESSION','Upgrade Management','Reusable shops, bulk costs and independent Auto Tappers.')+'<div id="upgrades-root"></div>';
 mountUpgradeEditor($('#upgrades-root'),state.catalog,{dirty:()=>{dirty=true;},save:async upgrades=>{
  if(busy)throw Error('Another operation is running.');busy=true;
  try{state=await request('save',{catalog:{...structuredClone(state.catalog),upgrades},revision:state.revision});dirty=false;render();toast('Upgrade rules saved to draft. Review before publishing.');}
  finally{busy=false;}
 }});
}

function renderPrestige(){
 $('#page').innerHTML=pageHead('PERMANENT PROGRESSION','Prestige Management','Rebirth requirements and future permanent rewards.')+'<div id="prestige-root"></div>';
 mountPrestigeEditor($('#prestige-root'),state.catalog,{dirty:()=>{dirty=true;},save:async prestige=>{
  if(busy)throw Error('Another operation is running.');busy=true;
  try{state=await request('save',{catalog:{...structuredClone(state.catalog),prestige},revision:state.revision});dirty=false;render();toast('Prestige saved to draft. Review before publishing.');}
  finally{busy=false;}
 }});
}

function renderWorlds(){
 $('#page').innerHTML=pageHead('LINEAR PROGRESSION','World Management','Global stages, eligible packs and world scenery.')+'<div id="worlds-root"></div>';
 mountWorldEditor($('#worlds-root'),state.catalog,{dirty:()=>{dirty=true;},save:async worlds=>{if(busy)return;busy=true;try{state=await request('save',{catalog:{...structuredClone(state.catalog),worlds},revision:state.revision});dirty=false;render();toast('Worlds saved to draft. Review before publishing.');}finally{busy=false;}},upload:async file=>{if(file.size>5*1024*1024)throw Error('Artwork must be at most 5 MB.');const body=new FormData();body.append('art',file);const response=await fetch('/upload.php',{method:'POST',headers:{'X-CSRF-Token':session.csrf},body});const result=await response.json();if(!response.ok)throw Error(result.error??'Upload failed.');return result.art;}});
}
