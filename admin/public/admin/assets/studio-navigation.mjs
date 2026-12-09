import {escapeHtml as esc} from './content-workspace.mjs?v=phase12-5d';

export const navigationGroups = [
    ['Overview',[['dashboard','Overview']]],
    ['Content',[['cards','Cards'],['packs','Packs'],['rarities','Rarities'],['artwork','Artwork']]],
    ['Progression',[['worlds','Worlds'],['stages','Stages'],['upgrades','Upgrades'],['prestige','Rebirth'],['economy','Economy']]],
    ['Operations',[['publish','Review & publish'],['history','Catalog history'],['configuration','Settings & transfer'],['releases','Android releases'],['status','System status']]],
];
const icons = {
    dashboard:'M3 3h7v7H3z M14 3h7v7h-7z M3 14h7v7H3z M14 14h7v7h-7z',
    cards:'M6 3h12v18H6z M9 7h6 M9 11h6 M9 15h4',
    packs:'M4 6l8-3 8 3v12l-8 3-8-3z M4 6l8 3 8-3 M12 9v12',
    rarities:'M12 3l8 9-8 9-8-9z',artwork:'M3 4h18v16H3z M3 16l5-5 4 4 4-6 5 7',
    worlds:'M3 5l6-2 6 2 6-2v16l-6 2-6-2-6 2z M9 3v16 M15 5v16',
    stages:'M4 20h5v-5h5v-5h6V4',upgrades:'M12 21V3 M5 10l7-7 7 7',
    prestige:'M20 7a9 9 0 1 0 1 9 M20 2v5h-5',economy:'M4 3v18h17 M8 17v-5 M13 17V8 M18 17V5',
    publish:'M5 12l5 5L20 5 M3 3h10 M3 3v18h18V11',history:'M3 12a9 9 0 1 0 3-7 M3 3v5h5 M12 7v5l4 2',
    configuration:'M4 6h16 M4 12h16 M4 18h16 M8 3v6 M16 9v6 M10 15v6',
    releases:'M8 3h8v18H8z M10 17h4',status:'M3 12h4l3-8 4 16 3-8h4',
};
export function routeContext(hash) {
    const url=new URL('https://studio.invalid/'+hash.replace(/^#/,''));
    const page=url.pathname.slice(1)||'dashboard';const n=Number(url.searchParams.get('stage'));const stage=Number.isInteger(n)&&n>=1&&n<=1000000?String(n):'';
    return {page,pack:url.searchParams.get('pack')??'',rarity:url.searchParams.get('rarity')??'',card:url.searchParams.get('card')??'',world:url.searchParams.get('world')??'',stage};
}
export function mountNavigation(root) {
    document.querySelector('#mobile-navigation').innerHTML=navigationGroups.map(([group,items])=>`<optgroup label="${esc(group)}">${items.map(([id,label])=>`<option value="${id}">${esc(label)}</option>`).join('')}</optgroup>`).join('');
    root.innerHTML='<a href="#dashboard" data-nav="dashboard"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true"><path d="'+icons.dashboard+'"></path></svg><span>Overview</span></a>'+navigationGroups.filter(([name])=>name!=='Overview').map(([group,items])=>`<details class="nav-group" open><summary>${esc(group)}</summary>${items.map(([id,label])=>`<a href="#${id}" data-nav="${id}"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true"><path d="${icons[id]}"></path></svg><span>${esc(label)}</span>${id==='cards'?'<span id="nav-card-count" class="nav-count">0</span>':''}</a>`).join('')}</details>`).join('');
}
export function syncNavigation(page, context, catalog) {
    const group=navigationGroups.find(([,items])=>items.some(([id])=>id===page));
    const label=group?.[1].find(([id])=>id===page)?.[1]??page;
    const record=context.pack?catalog.packs.find(pack=>pack.id===context.pack)?.name:context.card?catalog.cards.find(card=>card.id===context.card)?.name:context.rarity?catalog.rarities.find(row=>row.id===context.rarity)?.name:context.world?catalog.worlds?.worlds.find(world=>world.id===context.world)?.name:'';
    document.querySelector('#breadcrumb').innerHTML=`<span>${esc(group?.[0]??'Workspace')}</span><span aria-hidden="true"> / </span><a href="#${page}">${esc(label)}</a>${record?`<span aria-hidden="true"> / </span><strong>${esc(record)}</strong>`:''}`;
    document.querySelectorAll('[data-nav]').forEach(link=>{
        if(link.dataset.nav===page){link.setAttribute('aria-current','page');const group=link.closest('details');if(group)group.open=true;}
        else link.removeAttribute('aria-current');
    });
}
