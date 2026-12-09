import {disposeRecordWorkspaces} from './record-workspace.mjs';
import {operationPending,clearOperationStatus,withFeedback,operationLabel,refreshOperationStatus} from './operation-feedback.mjs';
import {mountSpawnController} from './spawn-controller.mjs';
import {probabilityBar} from './probability-editor.mjs';
import {packPreview,bindPackFallback,formatMetric} from './pack-visuals.mjs?v=phase12-5d';
import {mountNavigation,syncNavigation,routeContext} from './studio-navigation.mjs?v=phase12-5d';
import {mountCardLibrary, mountPackEditor} from './content-workspace.mjs?v=phase12-5d';
import {mountWorldEditor} from './world-editor.mjs?v=phase12-5d';
import {worldAt,worldDefaults} from './worlds.mjs';
import {mountPrestigeEditor,prestigeDefaults,prestigeScenario} from './prestige.mjs?v=phase12-5d';
import {upgradeDefaults,upgradeTotals,upgradeOpeningSeconds} from './upgrades.mjs';
import {mountUpgradeEditor} from './upgrade-editor.mjs?v=phase12-5d';
import {stageDefaults,stagePreview} from './stages.mjs?phase12-1';
import {mountStageEditor} from './stage-editor.mjs?v=phase12-5d';
const $ = (selector, root = document) => root.querySelector(selector);
const esc = (value) => String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const number = formatMetric;
let session = null;
let state = null;
let importPreview = null;
let currentEditor = null;
let dirty = false;
let busy = false;
let toastTimer;

let previousHash = location.hash;
let releaseState = null;
let economyStage = 1;
let economyRebirths = 0;
let economyUpgradeLevels = {};
let context=routeContext(location.hash);
mountNavigation(document.querySelector('nav[aria-label=Administration]'));

async function request(action, body) {
    const job=()=>requestRaw(action,body);
    return body && ['save','publish','rollback','preview'].includes(action)?withFeedback(operationLabel(action),job):job();
}
async function requestRaw(action, body) {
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
        if(response.status===409){$('#conflict-notice').hidden=false;const error=new Error('The shared draft changed. Your inputs are retained. Copy edits, reload, then reapply.');error.status=409;throw error;}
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
    state = await request('catalog');clearOperationStatus();
    $('#conflict-notice').hidden=true;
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

function pageHead(_kicker, title, description, action = '') {
    return `<div class="page-head"><div><h1>${title}</h1>${description ? `<p>${description}</p>` : ''}</div>${action}</div>`;
}

function render() {
    if (!state || $('#shell').hidden) return;
    disposeRecordWorkspaces($('#page'));
    context=routeContext(location.hash);
    const route = context.page;
    const names = {worlds:'Worlds',prestige:'Rebirth',upgrades:'Upgrades',stages:'Stages',dashboard:'Overview',economy:'Economy',artwork:'Artwork',configuration:'Settings & transfer',history:'Catalog history',releases:'Android releases',status:'System status',cards:'Cards',packs:'Packs',rarities:'Rarities',publish:'Review & publish'};
    const page = state.needsImport ? 'publish' : (Object.hasOwn(names, route) ? route : 'cards');
    syncNavigation(page,context,state.catalog);
    $('#mobile-navigation').value = page;
    document.title = `${names[page]} — RareRoll Studio`;
    document.querySelectorAll('[data-nav]').forEach((link) => {
        if (link.dataset.nav === page) link.setAttribute('aria-current', 'page');
        else link.removeAttribute('aria-current');
    });
    $('#nav-card-count').textContent = (state.catalog?.cards.length ?? 0);
    $('#draft-status').textContent = (state.publishedRevision === state.revision ? 'Published' : 'Draft') + `  /  r${state.revision}`;
    $('#revision-label').textContent = `Draft v${state.revision}`;
    ({ worlds:renderWorlds, prestige:renderPrestige, upgrades:renderUpgrades, stages: renderStages, dashboard: renderDashboard, economy: renderEconomy, artwork: renderArtwork, configuration: renderConfiguration, history: renderHistory, releases: renderReleases, status: renderStatus, cards: renderCards, packs: renderPacks, rarities: renderRarities, publish: renderPublish })[page]();
    bindPackFallback($('#page'));refreshOperationStatus();
    if(page==='worlds'&&(context.world||context.stage||context.pack)){
      const worlds=state.catalog.worlds??worldDefaults(state.catalog),stage=Number(context.stage);
      const target=worlds.worlds.find((w,i)=>w.id===context.world||(stage>=w.startStage&&(!worlds.worlds[i+1]||stage<worlds.worlds[i+1].startStage))||w.eligiblePacks.includes(context.pack));
      if(target)$(`[data-open-record="world:${target.id}"]`,$('#worlds-root'))?.click();
    }
    if(page==='stages'&&context.stage){const field=$('#stages-root [name=previewStage]');if(field){$('#stages-root [data-open-record=preview]')?.click();field.value=context.stage;$('#preview-stages').click();}}

}

function renderCards() {
    $('#page').innerHTML = pageHead('', 'Cards', '', '<button class="button primary" data-action="new-card">Add card</button>') + (context.card?'<p class="record-links"><a href="#cards">All cards</a></p>':'') + '<div id="card-workspace"></div>';
    const revision=state.revision;
    mountCardLibrary($('#card-workspace'),state.catalog,{filters:{pack:context.pack,rarity:context.rarity,exactId:context.card},dirty:()=>{dirty=true;},save:async catalog=>{
        if(busy)throw Error('Another operation is running.');busy=true;
        try{state=await request('save',{catalog,revision});dirty=false;render();}finally{busy=false;}
    }});
}


function renderPacks(){
 const stage=Number(context.stage)||economyStage, world=worldAt(state.catalog.worlds??worldDefaults(state.catalog),stage), report=stagePreview(state.catalog,state.catalog.stages??stageDefaults(state.catalog),stage,world);
 $('#page').innerHTML=pageHead('','Packs','','<button class="button primary" data-action="new-pack">Create pack</button>')+
 `<div class="odds-legend" aria-label="Rarity legend">${state.catalog.rarities.map(r=>badge(r.id)).join('')}</div><div class="pack-list">${state.catalog.packs.filter(pack=>!context.pack||pack.id===context.pack).map(pack=>{
 const row=report.rows.find(row=>row.id===pack.id),pool=state.catalog.cards.filter(card=>card.packs.includes(pack.id)), enabled=pool.filter(card=>card.enabled);
 const empty=state.catalog.rarities.filter(r=>(pack.odds[r.id]??0)>0&&!enabled.some(c=>c.rarity===r.id));
 return `<article class="panel pack-object">${packPreview(pack)}<div class="pack-object-body"><div class="action-row"><h2>${esc(pack.name)}</h2><span class="status-pill">${pack.spawnEnabled===false?'Disabled':'Enabled'}</span><button class="button" data-action="edit-pack" data-id="${esc(pack.id)}">Edit</button><details class="record-menu"><summary aria-label="${esc(pack.name)} actions">More</summary><div><button class="button" data-action="duplicate-pack" data-id="${esc(pack.id)}">Duplicate</button><a href="#cards?pack=${encodeURIComponent(pack.id)}">Card pool</a><a href="#stages?stage=${state.catalog.stages?.packUnlocks?.[pack.id]??1}">Stages</a><a href="#worlds?pack=${encodeURIComponent(pack.id)}">Worlds</a></div></details></div><small><code>${esc(pack.id)}</code> · ${enabled.length}/${pool.length} cards enabled</small>${probabilityBar(state.catalog.rarities,pack.odds)}<p>${number(row?.progress??0)} HP · ~${number(row?.expectedCards??0)} cards · ${(row?.sale??null)===null?'Pool incomplete':'~'+number(row.sale)+' coins'} <small>(Stage ${stage})</small></p>${empty.length?`<p class="error">Missing cards: ${empty.map(r=>esc(r.name)).join(', ')}</p>`:''}</div></article>`;
 }).join('')}</div>${context.pack?'<a href="#packs">All packs</a>':''}<div id="spawn-root"></div>`;
 const revision=state.revision;
 mountSpawnController($('#spawn-root'),state.catalog,{stage,dirty:()=>{dirty=true;},save:async catalog=>{
   if(busy)throw Error('Another operation is running.');busy=true;
   try{state=await request('save',{catalog,revision});dirty=false;render();}finally{busy=false;}
 }});
 bindPackFallback($('#page'));
}

function renderRarities() {
    $('#page').innerHTML = pageHead('THE VALUE OF A DISCOVERY', 'Rarities', 'Names and colours identify tiers. Set rarity odds in each pack.', '<button class="button primary" data-action="new-rarity">+ Add rarity</button>') +
        `<div class="rarity-list">${state.catalog.rarities.map((rarity, index) => `<article class="rarity-row"><span class="rarity-number">${String(index + 1).padStart(2, '0')}</span><span class="rarity-swatch" style="background:${esc(rarity.color)}" aria-hidden="true">◇</span><div><h2>${esc(rarity.name)}</h2><p>${esc(rarity.id)} <span>·</span> <a href="#cards?rarity=${encodeURIComponent(rarity.id)}">${state.catalog.cards.filter((c) => c.rarity === rarity.id).length} cards</a></p></div><code>${esc(rarity.color.toUpperCase())}</code><button class="button" data-action="edit-rarity" data-id="${esc(rarity.id)}">Edit rarity</button></article>`).join('')}</div><div class="info-banner"><span aria-hidden="true">ⓘ</span><div>New rarities start at 0% in every pack. Add cards to their pools before increasing the odds. IDs stay fixed to keep saved collections consistent.</div></div>`;
}

function renderPublish() {
    if (state.needsImport) {
        $('#page').innerHTML = pageHead('CONTENT IMPORT', 'Import existing content', 'No catalog has been seeded automatically. Import your verified legacy export.') + transferPanel();
        bindTransfer(); return;
    }
    const changed = state.publishedRevision !== state.revision;
    const releaseVersion = state.currentVersion ?? state.publishedRevision;
    $('#page').innerHTML = pageHead('FROM DRAFT TO DISCOVERY', 'Review & publish', 'Review the saved shared draft before publishing.') +
        `<div class="publish-layout"><section class="panel"><div class="panel-title"><span class="eyebrow">CATALOG CHECK</span><h2>${state.issues.length ? `${state.issues.length} ${state.issues.length === 1 ? 'issue' : 'issues'} to fix` : 'Catalog checks passed'}</h2></div>${state.issues.length ? `<ul class="issue-list">${state.issues.map((issue) => `<li>${esc(issue)}</li>`).join('')}</ul>` : '<ul class="check-list"><li>Every pack’s rarity odds total 100%</li><li>Every available rarity has an enabled card</li><li>Beginner cards cover their pack’s price</li><li>Starting coins can buy a Beginner Pack</li></ul>'}<div class="publish-action"><p>Publishing makes this draft available through the game-data API. Existing mobile clients keep their supported contract and historical snapshots.</p><button class="button primary" data-action="publish" ${state.issues.length || !changed || session.canPublish === false ? 'disabled' : ''}>${changed ? `Publish draft v${state.revision}` : 'This draft is published'}</button><button class="button" data-action="reload">Refresh checks</button></div></section><div><section class="release-panel"><span class="eyebrow">LATEST RELEASE</span><h2>${releaseVersion ? `Version ${releaseVersion}` : 'Not published yet'}</h2><p>${state.publishedAt ? esc(`${state.publishedAt} UTC`) : 'The API stays empty until your first publish.'}</p>${releaseVersion ? '<a class="text-link" href="/catalog.php" target="_blank" rel="noopener">View published JSON <span aria-hidden="true">↗</span></a>' : ''}</section></div></div>`;
    {
        $('#page').insertAdjacentHTML('beforeend', `<section class="panel"><h2>Changes to review</h2><ul>${(state.summary??[]).map(line=>`<li>${esc(line)}</li>`).join('')||'<li>No catalog differences reported.</li>'}</ul><a href="#configuration">Settings & transfer</a>  /  <a href="#history">Catalog history</a></section>`);
    }
}

function bindStartingCoins(){
    $('#economy-form').addEventListener('submit', async (event) => {
        event.preventDefault();
        if (busy || operationPending()) return;
        const draft = structuredClone(state.catalog);
        draft.startingCoins = Number(new FormData(event.target).get('startingCoins'));
        const button = $('button', event.target);
        button.disabled = true;
        busy = true;
        try {
            state = await request('save', { catalog: draft, revision: state.revision });
            dirty = false;
            render();

        } catch (error) {
            $('#economy-error').textContent = error.message;
        } finally { busy = false; button.disabled = false; }
    });
    $('#economy-form').addEventListener('input', () => { dirty = true; });
}

function input(label, name, value, options = '') {
    return `<label>${label}<input name="${name}" value="${esc(value)}" ${options}></label>`;
}

function showEditor(type, id, duplicate = false) {
    if(dirty&&!confirm('Discard unsaved changes before opening another editor?'))return;
    if(type==='pack'){showPackEditor(id,duplicate);return;}
    clearOperationStatus();$('#editor-form').onsubmit=null;
    const collection = { card: 'cards', pack: 'packs', rarity: 'rarities' }[type];
    const source = state.catalog[collection].find((entry) => entry.id === id);
    const record = source ? structuredClone(source) : null;
    if(duplicate && record){record.id='';record.name+=' copy';id=undefined;}
    currentEditor = { type, id, template:record, art: record?.art ?? '/assets/sprout.svg' };
    const remove = $('#delete-record');
    remove.hidden = type !== 'card' || !id || !record || !Array.isArray(state.publishedCardIds);
    remove.textContent = state.publishedCardIds?.includes(id) ? 'Disable card' : 'Delete draft card';
    $('#editor-title').textContent = id ? `Edit ${type}` : `Add ${type}`;
    $('#editor-error').textContent = '';
    $('#save-editor').disabled = false;
    const identity = `<div class="form-grid">${input('Name', 'name', record?.name ?? '', 'required maxlength="100"')}${input('Stable ID', 'id', record?.id ?? '', `required pattern="[a-z][a-z0-9_]{0,63}" maxlength="64" spellcheck="false" ${id ? 'readonly' : ''}`)}</div><p class="field-help">IDs use lowercase letters, numbers, and underscores. They cannot be changed after creation.</p>`;
    if (type === 'card') {
        $('#editor-fields').innerHTML = `<div class="art-upload"><img id="art-preview" src="${esc(currentEditor.art)}" alt="Card artwork preview" width="112" height="112"><div><label class="upload-label">Card artwork<input name="artUpload" id="art-upload" type="file" accept="image/png,image/jpeg,image/webp"></label><p>PNG, JPEG, or WebP. Up to 5 MB and 4096 × 4096 pixels.</p><span id="upload-status" role="status"></span></div></div>${identity}<div class="form-grid"><label>Rarity<select name="rarity">${state.catalog.rarities.map((r) => `<option value="${esc(r.id)}" ${record?.rarity === r.id ? 'selected' : ''}>${esc(r.name)}</option>`).join('')}</select></label>${input('Sale value (coins)', 'saleValue', record?.saleValue ?? 12, 'type="number" min="0" max="1000000000" step="1" required')}</div><label>Description<textarea name="description" maxlength="1000" rows="3">${esc(record?.description ?? '')}</textarea></label><fieldset><legend>Pack pools</legend><div class="checkbox-grid">${state.catalog.packs.map((p) => `<label class="check"><input type="checkbox" name="packs" value="${esc(p.id)}" ${record?.packs.includes(p.id) ? 'checked' : ''}>${esc(p.name)}</label>`).join('')}</div></fieldset><label class="check enabled-check"><input type="checkbox" name="enabled" ${!record || record.enabled ? 'checked' : ''}><span>Enabled for card draws<small>Disable a card to keep its ID while removing it from future pulls.</small></span></label>`;
        $('#art-upload').addEventListener('change', uploadArt);
        const assets=[...new Set([...state.catalog.cards.map(c=>c.art),...(state.catalog.worlds?.worlds??[]).map(w=>w.background).filter(Boolean)])];
        $('#editor-fields').insertAdjacentHTML('beforeend',`<details class="editor-section"><summary>Reuse artwork (${assets.length})</summary><div class="asset-choices">${assets.map((art,i)=>`<button type="button" data-reuse-art="${esc(art)}" aria-label="Use artwork ${i+1}"><img src="${esc(art)}" alt="" width="60" height="60"><small>${state.catalog.cards.filter(c=>c.art===art).length} card references</small></button>`).join('')}</div></details>`);
        document.querySelectorAll('[data-reuse-art]').forEach(button=>button.onclick=()=>{if(busy)return;currentEditor.art=button.dataset.reuseArt;$('#art-preview').src=currentEditor.art;dirty=true;$('#upload-status').textContent='Artwork selected. Save draft to apply.';});
    } else {
        $('#editor-fields').innerHTML = identity + `<label>Display color<input type="color" name="color" value="${esc(record?.color ?? '#36815c')}"></label><p class="field-help">Colors help identify rarities. The rarity name remains visible alongside the color.</p>`;
    }
    $('#editor-fields').oninput = null;
    dirty = false;
    $('#editor').showModal();$('#editor').scrollTop=0;$('#editor-fields [name=name]').focus({preventScroll:true});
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
        const result = await uploadRequest(body);
        currentEditor.art = result.art;
        $('#art-preview').src = result.art;
        $('#upload-status').textContent = 'Uploaded. Save the draft to use this artwork.';
        dirty = true;
    } catch (error) {
        $('#editor-error').textContent = error.message; $('#editor-error').focus();
        $('#upload-status').textContent = '';
    } finally {
        busy = false;
        $('#save-editor').disabled = false;
    }
}

function closeEditor() {
    if (busy || operationPending()) return;
    if (dirty && !confirm('Discard unsaved changes?')) return;
    dirty = false;
    $('#editor').close();
}

$('#editor-form').addEventListener('input', event => { if(!event.target.closest('[data-ui-only]')&&!event.target.name?.startsWith('card-')&&!['previewStage','copyPool'].includes(event.target.name))dirty = true; });
$('#editor-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    if (busy || operationPending()) return;
    const form = new FormData(event.target);
    if(currentEditor.type==='pack')return;
    const draft = structuredClone(state.catalog);
    const { type, id, art, template } = currentEditor;
    const collection = { card: 'cards', pack: 'packs', rarity: 'rarities' }[type];
    const entry = { ...structuredClone(template??{}), id: id ?? String(form.get('id')).trim(), name: String(form.get('name')).trim() };
    if (type === 'card') {
        Object.assign(entry, { rarity: form.get('rarity'), saleValue: Number(form.get('saleValue')), description: String(form.get('description')).trim(), art, packs: form.getAll('packs'), enabled: form.has('enabled') });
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
    if (!button || busy || operationPending()) return;
    const action = button.dataset.action;
    if(action==='sign-out'){$('#logout').click();return;}
    if (action.startsWith('duplicate-')) {
        showEditor(action.split('-')[1], button.dataset.id, true);
    } else if (action.startsWith('new-') || action.startsWith('edit-')) {
        showEditor(action.split('-')[1], button.dataset.id);
    } else if (action === 'reload') {
        if (dirty && !confirm('Discard unsaved changes?')) return;
        busy=true;try { await loadWorkspace(); dirty = false; toast('Checks refreshed.'); } catch (error) { toast(error.message); }finally{busy=false;}
    } else if (action === 'publish') {
        if (dirty) { toast('Save or discard unsaved edits before publishing.'); return; }
        if (!confirm(`Publish draft v${state.revision}? This replaces the catalog served by the API.`)) return;
        busy = true;
        button.disabled = true;
        try {
            state = await request('publish', { revision: state.revision, currentVersion: state.currentVersion ?? null });
            render();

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
    if (busy || operationPending() || (dirty && !confirm('Discard unsaved changes and sign out?'))) return;
    try { await request('logout', {}); dirty = false; location.reload(); } catch (error) { toast(error.message); }
});
window.addEventListener('hashchange', () => {
    if(busy||operationPending()){history.replaceState(null,'',previousHash||'#cards');toast('Wait for the current operation to finish.');return;}
    if (dirty && !confirm('Discard unsaved changes?')) {
        history.replaceState(null, '', previousHash || '#cards');
        return;
    }
    dirty = false;
    previousHash = location.hash;
    render();
});
window.addEventListener('beforeunload', (event) => { if (dirty || busy || operationPending()) { event.preventDefault(); event.returnValue = ''; } });
document.querySelectorAll('[data-nav]').forEach((link) => link.addEventListener('click', (event) => {
    if(busy||operationPending()){event.preventDefault();return;}
    if (dirty && !confirm('Discard unsaved changes?')) event.preventDefault();
    else dirty = false;
}));
$('#mobile-navigation').addEventListener('change', event => {
    if(busy||operationPending()){event.target.value=routeContext(location.hash).page;return;}
    if (dirty && !confirm('Discard unsaved changes?')) { event.target.value = routeContext(location.hash).page; return; }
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
                await uploadRequest(form);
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
    if(dirty){toast('Save or discard unsaved edits before restoring a release.');return;}
    if (!confirm(`Restore release ${restore.dataset.restore} as a new release? Published IDs must remain compatible.`)) return;
    busy = true;
    try { state = await request('rollback', { version: Number(restore.dataset.restore), currentVersion: state.currentVersion, revision: state.revision }); render(); toast('Compatible rollback published as a new release.'); }
    catch (error) { toast(error.message); } finally { busy = false; }
});
$('#mfa-form').addEventListener('submit', async (event) => {
    event.preventDefault(); if (busy || operationPending()) return; busy = true;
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

function renderDashboard(){
 $('#page').innerHTML=pageHead('','Overview',`Draft r${state.revision}  /  Published catalog ${state.currentVersion??'none'}`) +
 `<section class="panel"><h2>Catalog readiness</h2><p>${state.issues.length ? state.issues.length+' validation issues to resolve' : 'Saved draft passes catalog validation.'}</p><a class="button primary" href="#publish">Review & publish</a></section><div class="module-grid">${[['cards','Cards','Select and edit cards in bulk'],['packs','Packs','Create a pack and its card pool together'],['worlds','Worlds','Manage linear world progression'],['economy','Economy','Estimate stage and upgrade outcomes']].map(([id,name,description])=>`<a class="panel workflow-link" href="#${id}"><h2>${name}</h2><p>${description}</p></a>`).join('')}</div>`;
}

function renderArtwork() {
    const assets = new Map();
    const add = (art, record, type) => {
        const entry = assets.get(art) ?? {art, cards: [], worlds: []};
        entry[type].push(record); assets.set(art, entry);
    };
    state.catalog.cards.forEach(card => add(card.art, card, 'cards'));
    (state.catalog.worlds?.worlds ?? []).filter(world => world.background).forEach(world => add(world.background, world, 'worlds'));
    $('#page').innerHTML = pageHead('IMMUTABLE ASSETS', 'Artwork', `${assets.size} referenced assets. Manage card or world references; released bytes are preserved.`) +
        `<div class="card-grid">${[...assets.values()].map(asset => {
            const name = asset.cards[0]?.name ?? asset.worlds[0].name;
            return `<article class="panel asset-panel"><img src="${esc(asset.art)}" alt="${esc(name)} artwork" loading="lazy" width="160" height="160"><h2>${esc(name)}</h2><details><summary>${asset.cards.length} cards / ${asset.worlds.length} worlds</summary><ul>${asset.cards.map(card=>`<li><button class="button small" data-action="edit-card" data-id="${esc(card.id)}">${esc(card.name)}</button> <code>${esc(card.id)}</code></li>`).join('')}${asset.worlds.map(world=>`<li><a href="#worlds">${esc(world.name)}</a> <code>${esc(world.id)}</code></li>`).join('')}</ul></details><code>${esc(asset.art)}</code>${asset.cards.length ? `<button class="button" data-action="edit-card" data-id="${esc(asset.cards[0].id)}">Manage artwork</button>` : '<a class="button" href="#worlds">Manage world artwork</a>'}</article>`;
        }).join('')}</div>`;
}

function renderConfiguration(){
 $('#page').innerHTML=pageHead('','Settings & transfer','Starting balance applies to new games and future rebirths. Current balances stay unchanged.')+
 `<section class="panel"><h2>Starting balance</h2><form id="economy-form"><label>Coins<input type="number" name="startingCoins" min="0" max="1000000000" step="1" required value="${state.catalog.startingCoins}"></label><p class="error" id="economy-error" role="alert"></p><div class="editor-savebar"><button class="button primary" type="submit">Save starting balance</button></div></form></section>`;
 bindStartingCoins();
 if(session.backend==='supabase'){$('#page').insertAdjacentHTML('beforeend',transferPanel());bindTransfer();}
}

function renderHistory() {
    $('#page').innerHTML = pageHead('AUDIT & RECOVERY', 'Catalog history', 'Restoring appends a compatible release. It never rewrites history or removes artwork.') +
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
    $('#page').innerHTML = pageHead('READ-ONLY ANALYSIS', 'Economy', 'Stage-adjusted expectations from the current draft. Packs spawn for free.') +
        `<section class="panel"><h2>Estimate scenario</h2><label>Rebirth count<input id="economy-rebirths" type="number" min="0" max="1000000" step="1" value="${economyRebirths}"></label><p>Rebirth scenario assumes current draft rewards for each rebirth; existing saved bonuses may differ.</p><p>What-if levels may include future shops. Uses additive bonuses, individual attack intervals and the actual cost/effect formulas. Four evenly spaced taps per second, without Special Cards.</p><details class="editor-section" open><summary>Upgrade levels</summary><div class="form-grid">${upgradeConfig.definitions.map(d=>`<label>${esc(d.name)}<input data-economy-level="${esc(d.id)}" type="number" min="0" max="${d.maxLevel}" step="1" value="${economyUpgradeLevels[d.id]??0}"></label>`).join('')}</div></details><button class="button" id="preview-economy-upgrades">Apply scenario</button><p class="error" id="economy-upgrade-error" role="alert"></p><p>${number(powers.tapPower)} tap power / ${number(powers.autoDps)} auto damage/sec. Estimated active work ${number(workSeconds)} seconds per stage. Expected proceeds ${metric(income)} coins including Critical Coins and milestones.</p></section><section class="panel"><label>Preview stage<input id="economy-stage" type="number" min="1" max="1000000" step="1" value="${economyStage}"></label><p>Stage ${economyStage}: ${report.required} packs / durability x${number(report.durability)} / card quantity x${number(report.rewards)} / ${report.coins} milestone coins</p><p>The Dart simulator includes actual helper/reward transactions and reveal timing; this preview excludes those effects.</p></section><div class="stats"><div><span class="stat-label">COINS / OPENING</span><strong>${metric(report.sale)}</strong><span>Weighted ordinary-card sale value</span></div><div><span class="stat-label">PROGRESS / OPENING</span><strong>${number(report.progress)}</strong><span>Weighted base durability</span></div><div><span class="stat-label">COINS / PROGRESS</span><strong>${metric(report.perProgress)}</strong><span>Long-run baseline ratio</span></div></div>
        <div class="table-scroll"><table><caption>Draft pack reward expectations</caption><thead><tr><th scope="col">Pack</th><th scope="col">Spawn chance</th><th scope="col">Cards / opening</th><th scope="col">Coins / opening</th><th scope="col">Base progress</th></tr></thead><tbody>${report.rows.map(row => `<tr><th scope="row">${esc(row.name)}</th><td>${number(row.probability * 100)}%</td><td>${number(row.expectedCards)}</td><td>${metric(row.sale)}</td><td>${number(row.progress)}</td></tr>`).join('')}</tbody></table></div><section class="panel"><h2>What these numbers mean</h2><p>Rarity is rolled independently per ordinary card, then enabled cards in that pack and rarity are equally likely. Reward count is uniform between the configured bounds. Disabled packs contribute zero spawn probability.</p><p>The baseline table excludes upgrades and bonuses. The scenario above includes upgrade effects, scheduled automatic attacks and Critical Coins. Helper drops, Special Cards, opening presentation and player decisions require the full simulator. These are estimates, not guaranteed rewards.</p></section>`;
    $('#preview-economy-upgrades').onclick=()=>{try{const levels=Object.fromEntries([...document.querySelectorAll('[data-economy-level]')].map(input=>[input.dataset.economyLevel,Number(input.value)]));upgradeTotals(upgradeConfig,levels);economyUpgradeLevels=levels;renderEconomy();}catch(error){$('#economy-upgrade-error').textContent=error.message;}};
    $('#economy-rebirths').addEventListener('change',event=>{const n=Number(event.target.value);if(Number.isInteger(n)&&n>=0&&n<=1000000){economyRebirths=n;renderEconomy();}});
    $('#economy-stage').addEventListener('change',event=>{const n=Number(event.target.value);if(Number.isInteger(n)&&n>=1&&n<=1000000){economyStage=n;renderEconomy();}});
}

function renderStatus() {
    $('#page').innerHTML = pageHead('OPERATIONS', 'System status', 'Workspace reads validate the current authenticated connection.') +
        `<section class="panel"><dl class="status-list"><dt>Backend</dt><dd>${esc(session.backend)}</dd><dt>Workspace permission</dt><dd>${session.canPublish ? 'Publisher' : 'Editor'}</dd><dt>Draft revision</dt><dd>${state.revision}</dd><dt>Active catalog</dt><dd>${state.currentVersion ?? 'Not published'}</dd><dt>Validation issues</dt><dd>${state.issues.length}</dd><dt>Client contract</dt><dd>V1 catalog · additive spawn fields · historical prices retained</dd></dl><p>Flutter reads Supabase directly and retains offline caches. This website does not hold player saves.</p><button class="button" data-action="reload">Refresh connection & checks</button></section><section class="panel"><h2>Recovery</h2><p>Catalog rollback is available in Version history. Website recovery uses the verified private hosting backup. APK withdrawal hides a download while preserving its release record; it does not downgrade installed saves.</p><a class="button" href="#history">Open version history</a></section>`;
}

async function uploadRequest(body){return withFeedback('Uploading artwork',async()=>{
 const response=await fetch('/upload.php',{method:'POST',headers:{'X-CSRF-Token':session.csrf},body});const result=await response.json();
 if(!response.ok){const error=new Error(result.error??'Upload failed.');error.status=response.status;throw error;}return result;
});}
async function releaseRequest(body){return body?withFeedback('Updating release',()=>releaseRaw(body)):releaseRaw();}
async function releaseRaw(body) {
    const response = await fetch('/releases.php', {method: body ? 'POST' : 'GET', headers: body ? {'Content-Type': 'application/json', 'X-CSRF-Token': session.csrf} : {}, body: body ? JSON.stringify(body) : undefined});
    const result = await response.json();
    if (!response.ok) { if (response.status === 401) showAuth(false); const error=new Error(result.error??'Release request failed.');error.status=response.status;throw error; }
    return result;
}

async function renderReleases() {
    $('#page').innerHTML = pageHead('ANDROID', 'Android releases', 'APK builds have their own immutable metadata and status history.') + '<p role="status">Loading release registry…</p>';
    const target = $('#page').lastElementChild;
    try {
        releaseState = await releaseRequest();
        if (!target.isConnected) return;
        $('#page').innerHTML = pageHead('ANDROID', 'Android releases', 'Record an existing GitHub release asset. This does not upload or publish an APK.') +
            `<section class="info-banner"><div><strong>${releaseState.distributionEnabled ? 'Public distribution enabled by operator' : 'Public distribution disabled'}</strong><p>Public release needs operator approval, production signing and removal of temporary admin access. Metadata candidates stay private. APK files are hosted as GitHub release assets.</p></div></section>
            <section class="panel"><h2>Add release candidate</h2><form id="apk-form"><div class="form-grid">${input('Version', 'version', '', 'required placeholder="1.0.0" maxlength="40"')}${input('Build number', 'build', '', 'type="number" min="1" max="2100000000" required')}${input('Android package ID', 'package', 'com.example.rareroll', 'required maxlength="150"')}${input('Minimum Android API', 'minSdk', 24, 'type="number" min="1" max="100" required')}${input('APK size in bytes', 'bytes', '', 'type="number" min="1" max="500000000" required')}<label>Signing<select name="signing"><option value="debug">Debug (private testing only)</option><option value="release">Production release</option></select></label></div>${input('GitHub release asset URL', 'url', '', 'type="url" required maxlength="500" placeholder="https://github.com/owner/repo/releases/download/v1.0.0/app.apk"')}${input('APK SHA-256', 'sha256', '', 'required pattern="[a-fA-F0-9]{64}" maxlength="64" spellcheck="false"')}<label>Release notes<textarea name="notes" required maxlength="8000" rows="4"></textarea></label><p class="field-help">Verify bytes, checksum, package, signature and installation before public approval. Metadata is not binary verification. Saved build records cannot be edited or deleted.</p><p id="apk-error" class="error" role="alert"></p><button class="button primary">Save private candidate</button></form></section>
            <section class="panel"><h2>Release registry</h2>${releaseState.releases.length ? [...releaseState.releases].reverse().map(r => `<article class="apk-record"><div class="action-row"><h3>${esc(r.version)} +${number(r.build)}</h3><span class="status-pill">${esc(r.status)}</span></div><p>${esc(r.package)} · API ${number(r.minSdk)}+ · ${number(r.bytes)} bytes · ${esc(r.signing)} signing</p><p class="release-notes">${esc(r.notes)}</p><code>SHA-256 ${esc(r.sha256)}</code><p class="release-url">${esc(r.url)}</p><p>Recorded ${esc(r.createdAt)} by ${esc(r.createdBy)}</p><div class="action-row"><button class="button" data-apk-id="${esc(r.id)}" data-apk-status="published" ${releaseState.distributionEnabled && session.canPublish && r.signing === 'release' && r.status !== 'published' ? '' : 'disabled'}>Publish download</button><button class="button" data-apk-id="${esc(r.id)}" data-apk-status="withdrawn" ${session.canPublish && r.status !== 'withdrawn' ? '' : 'disabled'}>Withdraw</button></div><details><summary>Status history</summary><ul>${(r.events ?? []).map(e => `<li>${esc(e.status)} · ${esc(e.at)} · ${esc(e.by)}</li>`).join('') || '<li>Private candidate created.</li>'}</ul></details></article>`).join('') : '<p>No APK releases recorded. Existing local APK files remain untouched.</p>'}</section>`;
        $('#apk-form').addEventListener('input', () => { dirty = true; });
        $('#apk-form').addEventListener('submit', async event => {
            event.preventDefault(); if (busy || operationPending()) return;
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
    $('#page').innerHTML=pageHead('PROGRESSION','Stages','Stages, unlocks and rewards.')+'<div id="stages-root"></div>';
    mountStageEditor($('#stages-root'),state.catalog,{
        dirty:()=>{dirty=true;},
        save:async stages=>{
            if(busy)throw Error('Another operation is still running.');
            busy=true;
            try {state=await request('save',{catalog:{...structuredClone(state.catalog),stages},revision:state.revision});dirty=false;render();}
            finally{busy=false;}
        },
    });
}

function renderUpgrades(){
 $('#page').innerHTML=pageHead('PROGRESSION','Upgrades',state.upgradeHistoryUncertain?'Historical IDs may be absent after rollback. Saved types stay fixed; use a successor.':'Future unlocks only. Existing shops stay frozen.')+'<div id="upgrades-root"></div>';
 mountUpgradeEditor($('#upgrades-root'),state.catalog,{publishedUpgrades:state.upgradeHistoryUncertain?state.catalog.upgrades:state.publishedUpgrades,dirty:()=>{dirty=true;},save:async upgrades=>{
  if(busy)throw Error('Another operation is running.');busy=true;
  try{state=await request('save',{catalog:{...structuredClone(state.catalog),upgrades},revision:state.revision});dirty=false;render();}
  finally{busy=false;}
 }});
}

function renderPrestige(){
 $('#page').innerHTML=pageHead('PERMANENT PROGRESSION','Rebirth','Future rewards only. Earned bonuses stay.')+'<div id="prestige-root"></div>';
 mountPrestigeEditor($('#prestige-root'),state.catalog,{dirty:()=>{dirty=true;},save:async prestige=>{
  if(busy)throw Error('Another operation is running.');busy=true;
  try{state=await request('save',{catalog:{...structuredClone(state.catalog),prestige},revision:state.revision});dirty=false;render();}
  finally{busy=false;}
 }});
}

function renderWorlds(){
 $('#page').innerHTML=pageHead('LINEAR PROGRESSION','Worlds','Stage thresholds and pack pools.')+'<div id="worlds-root"></div>';
 mountWorldEditor($('#worlds-root'),state.catalog,{dirty:()=>{dirty=true;},save:async worlds=>{if(busy)return;busy=true;try{state=await request('save',{catalog:{...structuredClone(state.catalog),worlds},revision:state.revision});dirty=false;render();}finally{busy=false;}},upload:async file=>{if(file.size>5*1024*1024)throw Error('Artwork must be at most 5 MB.');const body=new FormData();body.append('art',file);const result=await uploadRequest(body);return result.art;}});
}

function showPackEditor(id,duplicate){
 clearOperationStatus();
 const revision=state.revision,catalog=state.catalog;
 currentEditor={type:'pack',id:duplicate?undefined:id};
 $('#delete-record').hidden=true;$('#editor-title').textContent=duplicate?'Duplicate pack':id?'Edit pack':'Create pack';
 $('#editor-error').textContent='';$('#editor-error').tabIndex=-1;$('#save-editor').disabled=false;
 $('#editor-fields').oninput=null;dirty=false;
 const body=document.createElement('div');$('#editor-fields').replaceChildren(body);
 mountPackEditor(body,catalog,{id:duplicate?undefined:id,copyId:duplicate?id:undefined,dirty:()=>{dirty=true;},save:async draft=>{
  if(busy)throw Error('Another operation is running.');busy=true;
  try{state=await request('save',{catalog:draft,revision});dirty=false;$('#editor').close();render();}finally{busy=false;}
 }});
 $('#editor').showModal();$('#editor-fields [name=name]').focus({preventScroll:true});$('#editor').scrollTop=0;
}
