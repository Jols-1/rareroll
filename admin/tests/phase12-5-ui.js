async page => {
    const assert = (value, message) => { if (!value) throw Error(message); };
    const packs = ['beginner','basic','advanced','premium','legendary'];
    const catalog = {schemaVersion:1, startingCoins:30, ownerNote:'Unpublished owner content',
        rarities:[{id:'common',name:'Common',color:'#69766a'},{id:'rare',name:'Rare',color:'#36815c'}],
        packs:packs.map(id=>({id,name:id+' pack',price:10,minCards:1,maxCards:2,tapsRequired:10,spawnEnabled:true,spawnWeight:1,odds:{common:100,rare:0}})),
        cards:Array.from({length:85},(_,i)=>({id:'card_'+i,name:'Card '+String(i).padStart(2,'0'),rarity:i%2?'rare':'common',saleValue:12,description:'Isolated fixture',enabled:i!==2,packs:['beginner','advanced'],art:'/assets/sprout.svg',ownerField:i}))};
    let state={catalog,revision:7,currentVersion:26,publishedRevision:6,issues:[],summary:['Fixture change'],publishedCardIds:catalog.cards.map(c=>c.id)}, saves=0, attempts=0, conflictNext=false;
    const errors=[];page.on('pageerror',error=>errors.push(error.message));
    await page.unroute('**/api.php?action=*');
    await page.unroute('**/releases.php');
    await page.addInitScript(()=>{window.confirm=()=>true;});
    await page.route('**/api.php?action=*', async route=>{
        const action=new URL(route.request().url()).searchParams.get('action');let body,status=200;
        if(action==='session')body={user:'Isolated fixture',backend:'supabase',canPublish:true,csrf:'fixture'};
        else if(action==='catalog')body=state;
        else if(action==='history')body={releases:[]};
        else if(action==='save'){
            attempts++;const input=route.request().postDataJSON();
            assert(route.request().headers()['x-csrf-token']==='fixture','CSRF missing');
            await new Promise(resolve=>setTimeout(resolve,100));
            if(conflictNext){conflictNext=false;state={...state,revision:state.revision+1};}
            if(input.revision!==state.revision){status=409;body={error:'Draft changed'};}
            else {state={...state,catalog:input.catalog,revision:state.revision+1};saves++;body=state;}
        }else throw Error('Unexpected API action '+action);
        await route.fulfill({status,json:body});
    });
    await page.route('**/releases.php',route=>route.fulfill({json:{revision:1,distributionEnabled:false,releases:[]}}));
    await page.setViewportSize({width:1440,height:1000});
    await page.goto('http://127.0.0.1:8295/admin/?qa=phase12-5#cards');await page.reload();
    await page.getByRole('heading',{name:'Cards',exact:true}).waitFor();
    await page.getByRole('button',{name:'Select visible',exact:true}).click();
    assert((await page.locator('[data-count]').textContent()).startsWith('40 selected'),'Visible selection not paginated');
    await page.getByRole('button',{name:'Select all filtered',exact:true}).click();
    assert((await page.locator('[data-count]').textContent()).startsWith('85 selected'),'Filtered selection does not span pages');
    await page.getByRole('button',{name:'Table view',exact:true}).click();
    assert(await page.locator('[data-results] tbody tr').count()===40,'Table pagination failed');
    await page.locator('.bulk-toolbar [name=pack]').selectOption('basic');
    await page.getByRole('button',{name:'Apply to 85 cards',exact:true}).click();
    await page.waitForFunction(()=>document.querySelector('#revision-label').textContent.includes('8'));
    assert(saves===1&&state.catalog.cards.every(c=>c.packs.includes('basic')&&c.packs.includes('advanced')),'Bulk assignment must be one save preserving other pools');
    assert(state.catalog.cards[2].enabled===false&&state.catalog.ownerNote===catalog.ownerNote,'Bulk assignment changed disabled state or owner fields');
    const before=structuredClone(state.catalog);
    await page.locator('nav [data-nav=packs]').click();
    await page.getByRole('button',{name:'Create pack',exact:true}).click();
    await page.locator('#editor [name=name]').fill('Studio pack');await page.locator('#editor [name=id]').fill('studio_pack');
    await page.locator('#editor [name=copyPool]').selectOption('beginner');
    await page.getByRole('button',{name:'Replace selection with pool',exact:true}).click();
    await page.locator('#editor [data-card=card_3]').uncheck();
    assert((await page.locator('[data-pool-review]').textContent()).includes('84 selected'),'Pool selection summary failed');
    await page.locator('#save-editor').click();await page.locator('#editor').waitFor({state:'hidden'});
    assert(saves===2&&state.catalog.packs.length===6,'Pack creation did not use one save');
    assert(state.catalog.cards.filter(c=>c.packs.includes('studio_pack')).length===84,'Pack pool saved incorrectly');
    state.catalog.cards.forEach((card,i)=>assert(JSON.stringify({...card,packs:card.packs.filter(p=>p!=='studio_pack')})===JSON.stringify(before.cards[i]),'Unrelated card changed'));
    assert(state.catalog.cards[2].enabled===false,'Disabled assigned card reactivated');
    // Revision conflict preserves inputs and cannot retry with a silently advanced revision.
    await page.locator('[data-action=edit-pack][data-id=studio_pack]').click();
    await page.locator('#editor [name=name]').fill('Unsaved conflict edit');conflictNext=true;
    const attemptBefore=attempts;
    await page.locator('#save-editor').dblclick();
    await page.locator('#editor-error').filter({hasText:'shared draft changed'}).waitFor();
    assert(attempts===attemptBefore+1&&saves===2,'Repeated submit or stale save applied');
    assert(await page.locator('#editor [name=name]').inputValue()==='Unsaved conflict edit','Conflict lost editor values');
    assert(state.catalog.packs.at(-1).name==='Studio pack','Conflict overwrote server');
    await page.locator('#cancel-editor').click();await page.locator('#conflict-notice [data-action=reload]').click();
    await page.getByRole('heading',{name:'Packs',exact:true}).waitFor();
    // Duplicate pack keeps its source pool and demands a new ID.
    await page.locator('[data-action=duplicate-pack][data-id=studio_pack]').click();
    await page.locator('#editor [name=id]').fill('studio_pack_copy');
    await page.locator('#save-editor').click();await page.locator('#editor').waitFor({state:'hidden'});
    assert(saves===3&&state.catalog.cards.filter(c=>c.packs.includes('studio_pack_copy')).length===84,'Pack duplicate pool failed');
    await page.locator('nav [data-nav=cards]').click();
    await page.locator('[data-action=duplicate-card][data-id=card_2]').click();
    await page.locator('#editor [name=id]').fill('card_copy');await page.locator('#save-editor').click();
    await page.locator('#editor').waitFor({state:'hidden'});
    assert(saves===4&&state.catalog.cards.at(-1).enabled===false&&state.catalog.cards.at(-1).ownerField===2,'Card duplicate lost disabled or extension data');
    // Unsaved navigation must retain the form when discard is declined.
    await page.getByRole('button',{name:'Add card',exact:true}).click();await page.locator('#editor [name=name]').fill('Unsaved');
    await page.evaluate(()=>{window.confirm=()=>false;});await page.locator('#cancel-editor').click();
    assert(await page.locator('#editor').isVisible(),'Unsaved dialog closed without approval');
    await page.evaluate(()=>{window.confirm=()=>true;});await page.locator('#cancel-editor').click();
    const pages=['dashboard','rarities','artwork','configuration','history','releases','status','stages','worlds','upgrades','prestige','economy','publish'];
    for(const route of pages){await page.locator(`nav [data-nav=${route}]`).click();await page.waitForTimeout(80);assert(await page.locator('#page h1').count()===1,'Page missing '+route);}
    assert(await page.locator('#import-content').count()===0&&await page.locator('#release-history').count()===0,'Publish duplicates transfer/history');
    await page.locator('nav [data-nav=prestige]').click();
    assert(await page.locator('[name=coinBonus]').inputValue()==='5','Rebirth percentage not human-readable');
    await page.locator('#prestige-root details').first().evaluate(el=>el.open=true);
    await page.locator('[name=coinBonus]').fill('7.5');await page.locator('#prestige-root [type=submit]').click();
    await page.waitForFunction(()=>document.querySelector('#revision-label').textContent.includes('13'));
    assert(state.catalog.prestige.coinBonus===.075&&state.catalog.prestige.specialChanceBonus===.001,'Percent serialization changed');
    await page.locator('nav [data-nav=upgrades]').click();
    // Reveal the actual percentage input through its nested details.
    const percentName=await page.locator('#upgrades-root input[name$="-power"]').evaluateAll(inputs=>inputs.find(input=>input.parentElement.textContent.includes('(%)')).name);
    await page.locator(`[name="${percentName}"]`).evaluate(input=>{let p=input.parentElement;while(p){if(p.tagName==='DETAILS')p.open=true;p=p.parentElement;}});
    await page.locator(`[name="${percentName}"]`).fill('2.5');
    await page.locator('#save-upgrades').click();await page.waitForFunction(()=>document.querySelector('#revision-label').textContent.includes('14'));
    const definitionIndex=Number(percentName.match(/^d(\d+)-/)[1]);
    assert(state.catalog.upgrades.definitions[definitionIndex].powerPerLevel===.025,'Upgrade percentage serialized incorrectly');
    await page.locator('nav [data-nav=economy]').click();
    assert(await page.locator('[data-economy-level]').count()>0&&await page.locator('#economy-upgrade-levels').count()===0,'Visual upgrade controls missing');
    // Responsive navigation and focused checks, with no additional screenshot set.
    for(const width of [1440,1024,768,390]){
        await page.setViewportSize({width,height:900});
        if(width<=768)await page.locator('#mobile-navigation').selectOption('packs');
        assert(!await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth),'Page overflow at '+width);
    }
    assert(errors.length===0,errors.join('; '));
    return {mocked:true,cards:85,packAndMembershipSingleSave:true,disabledPreserved:true,ownerFieldsPreserved:true,conflictInputsRetained:true,duplicateSubmissionBlocked:true,duplicates:true,percentRoundTrip:true,routes:pages.length+2,widths:[1440,1024,768,390],saves,errors};
}
