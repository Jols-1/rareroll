import {escapeHtml as esc} from './content-workspace.mjs?v=phase12-5d';

export const isPercentEffect = type => ['tapPercent','autoPercent','criticalChance','criticalBonus'].includes(type);

/** Collapse existing controls without changing their names, values or event ownership. */
export function decorateProgression(root, {timeline = [], catalog} = {}) {
    if (!root.dataset.validationBound) {
        root.dataset.validationBound = 'true';
        root.addEventListener('invalid', event => {
            let node = event.target.parentElement;
            while (node && node !== root) { if (node.tagName === 'DETAILS') node.open = true; node = node.parentElement; }
        }, true);
    }
    const sections = [...root.querySelectorAll('fieldset.stage-range, section.panel, form.panel, [data-index]')];
    for (const section of sections) {
        if(section.tagName==='SECTION'&&section.querySelector('fieldset.stage-range'))continue;
        if (section.dataset.compact || !section.querySelector('input,textarea,select')) continue;
        const heading = section.querySelector(':scope > h2, :scope > legend');
        if (!heading) continue;
        section.dataset.compact = 'true';
        const details = document.createElement('details'), summary = document.createElement('summary');
        details.className = 'editor-section';
        const name = heading.textContent;
        const stage = section.querySelector('[name=startStage]')?.value;
        summary.textContent = name + (stage ? ` · Stage ${stage}` : '');
        details.append(summary);
        if (heading.tagName === 'LEGEND') heading.classList.add('sr-only'); else heading.remove();
        for (const child of [...section.childNodes]) if (child !== heading) details.append(child);
        section.append(details);
        if(root.id==='worlds-root'){
            const id=section.querySelector('legend code')?.textContent??'',value=name.replace(id,'').trim();
            const hp=section.querySelector('[name=durability]')?.value,coins=section.querySelector('[name=coins]')?.value;
            summary.innerHTML=`<span>${esc(value)}</span><span class="metric-pill">Stage ${esc(stage)}</span><span class="metric-pill">×${esc(hp)} HP</span><span class="metric-pill">×${esc(coins)} coins</span>`;
        }
    }
    if (timeline.length && !root.querySelector('.timeline')) {
        const list = document.createElement('ol'); list.className = 'timeline'; list.setAttribute('aria-label','Progression summary');
        list.innerHTML = timeline.map(row => `<li><strong>${esc(row.name)}</strong><small>${esc(row.detail)}</small></li>`).join('');
        root.prepend(list);
    }
    for (const select of root.querySelectorAll('select[name=background]')) {
        if (select.dataset.artworkBound) continue;
        select.dataset.artworkBound = 'true';
        const choices = document.createElement('details'); choices.className = 'editor-section';
        choices.innerHTML = '<summary>Browse referenced artwork</summary><div class="asset-choices"></div>';
        for (const option of select.options) {
            if (!option.value) continue;
            const button = document.createElement('button'); button.type = 'button';
            button.setAttribute('aria-label', 'Use background ' + option.textContent);
            const image = document.createElement('img'); image.src = option.value; image.alt = ''; image.width = 60; image.height = 60;
            button.append(image); choices.querySelector('div').append(button);
            button.onclick = () => {select.value = option.value; select.dispatchEvent(new window.Event('input',{bubbles:true}));};
        }
        select.closest('label').after(choices);
    }
    if(catalog&&root.id==='worlds-root')for(const [i,world] of catalog.worlds.worlds.entries()){
        const section=root.querySelector(`[data-index="${i}"] details`);if(!section||section.querySelector('.record-links'))continue;
        const links=document.createElement('div');links.className='record-links';links.innerHTML=`<a href="#stages?stage=${world.startStage}">Stage ${world.startStage} rules</a>${world.eligiblePacks.map(id=>`<a href="#packs?pack=${encodeURIComponent(id)}">${esc(catalog.packs.find(pack=>pack.id===id)?.name??id)}</a>`).join('')}`;section.append(links);
    }
    for (const button of root.querySelectorAll('[type=submit]')) {
        if (button.closest('.editor-savebar')) continue;
        const bar = document.createElement('div'); bar.className = 'editor-savebar';
        const form = button.closest('form');
        const error = form.querySelector('[role=alert]');
        if (error) form.append(error);
        form.append(bar); bar.append(button);
    }
    root.querySelectorAll('input[type=number]').forEach(input=>{
        if(root.id==='prestige-root')input.title=({coinBonus:'Additive coin bonus per rebirth.',tapBonus:'Additive manual power per rebirth.',specialChanceBonus:'Percentage points added per rebirth.',maxSpecialChanceBonus:'Maximum accumulated bonus in percentage points.',firstStage:'First rebirth requirement.',stageIncrease:'Extra stages required for each previous rebirth.'})[input.name]??input.title;
        if(root.id==='worlds-root'&&['durability','coins'].includes(input.name))input.title='Applied once with stage scaling.';
        if(root.id==='upgrades-root'&&input.name.endsWith('-growth'))input.title='Next level cost = ceil(previous cost × growth).';
    });
    root.querySelectorAll('[role=alert]').forEach(target => { target.tabIndex = -1; });
}
