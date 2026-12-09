/** Run with playwright-cli run-code. All APIs are mocked; artifacts stay in .tmp/studio-review/. */
async (page,options={}) => {
    options={...options,interactions:options.interactions??page.url()==='about:blank#interactions'};
    const base='http://127.0.0.1:8295';
    const desktopOnly=options.desktopOnly===true||['about:blank#desktop','about:blank#interactions'].includes(page.url());
    const routes=['dashboard','cards','packs','rarities','artwork','worlds','stages','upgrades','prestige','economy','publish','history','configuration','releases','status'];
    const summary={schemaVersion:1,fixtureOnly:true,desktopOnly,passed:0,failed:0,routeLayouts:0,findings:[],screenshots:[]};
    const errors=[];let current='setup',width=1440,historyError=false,conflict=false,saveError=false,saves=0,pending=0,uploadError=true,uploads=0;
    const check=(condition,name,detail='')=>{if(condition)summary.passed++;else{summary.failed++;summary.findings.push({route:current,width,check:name,detail});}};
    const require=(condition,message)=>{if(!condition)throw Error(message);};
    const run=async(name,callback)=>{if(options.only&&!options.only.includes(name))return;current=name;try{await callback();check(true,name);}catch(error){check(false,name,error.message);if(summary.screenshots.filter(s=>s.kind==='failure').length<2){const path=`.tmp/studio-review/failure-${summary.failed}.png`;await page.screenshot({path}).catch(()=>{});summary.screenshots.push({kind:'failure',path});}}};
    page.setDefaultTimeout(5000);
    page.on('pageerror',error=>errors.push(error.message));
    page.on('console',message=>{if(message.type()==='error'&&!/status of (409|503)/.test(message.text()))errors.push(message.text());});
    await page.unroute('**/*');
    await page.addInitScript(()=>{window.confirm=()=>true;});
    const ids=['beginner','basic','advanced','premium','legendary'];
    const catalog={schemaVersion:1,startingCoins:30,ownerNote:'Unpublished isolated fixture',
        rarities:[{id:'common',name:'Common',color:'#69766a'},{id:'rare',name:'Rare',color:'#36815c'}],
        packs:ids.map(id=>({id,name:id[0].toUpperCase()+id.slice(1)+' Pack',price:10,tapsRequired:10,minCards:1,maxCards:1,spawnEnabled:true,spawnWeight:1,odds:{common:100,rare:0}})),
        cards:Array.from({length:85},(_,i)=>({id:'card_'+i,name:'Card '+String(i).padStart(2,'0'),rarity:i%2?'rare':'common',description:'Review fixture',art:'/assets/sprout.svg',saleValue:12,enabled:i!==2,packs:['beginner','advanced'],ownerField:i})),
        stages:{schemaVersion:1,ranges:[{from:1,to:1000000,packs:{base:5,growth:0,cap:1000},durability:{base:1,growth:.04,cap:50},rewards:{base:1,growth:.01,cap:5}}],packUnlocks:Object.fromEntries(ids.map(id=>[id,1])),overrides:[{stage:10,durability:2,eligiblePacks:['basic','beginner'],spawnWeights:{basic:0,beginner:3}}],milestones:[{stage:5,coins:50,cards:{card_0:2}},{stage:10,coins:150}]},
        worlds:{schemaVersion:1,worlds:[['workshop','Workshop',1],['enchanted_forest','Enchanted Forest',25],['crystal_cavern','Crystal Cavern',50]].map(([id,name,startStage])=>({id,name,startStage,description:'',background:null,eligiblePacks:ids,spawnWeights:{},durability:1,coins:1}))}};
    if(options.interactions)catalog.upgrades={schemaVersion:1,completionPercent:70,shops:[{id:'workshop',name:'Workshop',description:'',upgrades:['published_tap']},{id:'forge',name:'Forge',description:'',upgrades:['draft_tap']}],definitions:['published_tap','draft_tap'].map(id=>({id,name:id==='published_tap'?'Tap strength':'Forge strength',description:'',type:'tapFlat',maxLevel:10,baseCost:100,costGrowth:1.2,powerPerLevel:1}))};
    let state={catalog,upgradeHistoryUncertain:false,publishedUpgrades:options.interactions?{schemaVersion:1,completionPercent:70,shops:[structuredClone(catalog.upgrades.shops[0])],definitions:[structuredClone(catalog.upgrades.definitions[0])]}:undefined,revision:7,publishedRevision:6,currentVersion:26,issues:[],summary:['Fixture changes only'],publishedCardIds:catalog.cards.map(c=>c.id)};
    const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms));
    await page.route('**/*',async route=>{
        const url=new URL(route.request().url());
        if(url.origin!==base){await route.abort();return;}
        if(url.pathname==='/api.php'){
            const action=url.searchParams.get('action');let body,status=200;
            if(action==='session')body={user:'Local review fixture',backend:'supabase',csrf:'review-fixture',canPublish:true};
            else if(action==='catalog')body=state;
            else if(action==='history'){await delay(80);if(historyError){status=503;body={error:'Fixture history unavailable. Retry loading history.'};}else body={releases:[]};}
            else if(options.interactions&&action==='preview'){await delay(400);body={catalog:state.catalog,revision:state.revision,summary:['Isolated fixture import'],issues:[]};}
            else if(action==='save'){
                pending++;const input=route.request().postDataJSON();await delay(options.interactions?550:150);
                if(route.request().headers()['x-csrf-token']!=='review-fixture'){status=403;body={error:'CSRF missing'};}
                else if(saveError){saveError=false;status=503;body={error:'Fixture save unavailable. Retry when ready.'};}
                else{
                    if(conflict){conflict=false;state={...state,revision:state.revision+1};}
                    if(input.revision!==state.revision){status=409;body={error:'Draft changed'};}
                    else{state={...state,catalog:input.catalog,revision:state.revision+1};saves++;body=state;}
                }
                pending--;
            }else{status=403;body={error:'The review never publishes, imports or changes accounts.'};}
            await route.fulfill({status,json:body});return;
        }
        if(options.interactions&&url.pathname==='/upload.php'){uploads++;await delay(400);await route.fulfill(uploadError?(uploadError=false,{status:503,json:{error:'Fixture upload unavailable.'}}):{json:{art:'/assets/grove.svg'}});return;}
        if(url.pathname==='/releases.php'){await delay(250);await route.fulfill({json:{revision:1,distributionEnabled:false,releases:[]}});return;}
        await route.continue();
    });
    await page.setViewportSize({width,height:1000});
    await page.goto(base+'/admin/?qa=studio-review#dashboard');await page.reload();
    const navigate=async route=>{
        if(width<=900)await page.locator('#mobile-navigation').selectOption(route);
        else{const link=page.locator(`nav [data-nav="${route}"]`);await link.evaluate(el=>{const group=el.closest('details');if(group)group.open=true;});await link.click();}
        await page.waitForFunction(route=>document.querySelector('[data-nav][aria-current]')?.dataset.nav===route,route);
    };
    const audit=async()=>{
        await page.locator('img[src]').evaluateAll(images=>images.forEach(img=>{img.loading='eager';}));
        await page.waitForFunction(()=>[...document.querySelectorAll('#shell img[src]')].every(img=>img.complete),null,{timeout:3000}).catch(()=>{});
        const result=await page.evaluate(()=>{
            const visible=el=>!!el.getClientRects().length&&getComputedStyle(el).visibility!=='hidden';
            const selector=el=>el.id?'#'+el.id:el.name?`${el.tagName.toLowerCase()}[name="${el.name}"]`:el.tagName.toLowerCase()+'.'+String(el.className).trim().split(/\s+/).join('.');
            const controls=[...document.querySelectorAll('#shell input,#shell select,#shell textarea,#shell button,#shell a,dialog[open] input,dialog[open] select,dialog[open] button')].filter(visible);
            const unnamed=controls.filter(el=>{
                if(el.type==='hidden')return false;
                const labelled=el.getAttribute('aria-labelledby')?.split(/\s+/).some(id=>document.getElementById(id)?.textContent.trim());
                if(el.getAttribute('aria-label')?.trim()||labelled||el.labels?.length)return false;
                return !['A','BUTTON'].includes(el.tagName)||!el.textContent.trim();
            }).map(selector);
            const clipped=[...document.querySelectorAll('#shell button,#shell h1,#shell h2,#shell label,#shell summary,dialog[open] button')].filter(visible).filter(el=>['hidden','clip'].includes(getComputedStyle(el).overflowX)&&el.scrollWidth>el.clientWidth+3).map(selector);
            const broken=[...document.querySelectorAll('#shell img[src],dialog[open] img[src]')].filter(visible).filter(img=>img.complete&&img.naturalWidth===0).map(selector);
            return{overflow:document.documentElement.scrollWidth>innerWidth+1,unnamed,clipped,broken};
        });
        check(!result.overflow,'horizontal-overflow');check(!result.unnamed.length,'accessible-names',result.unnamed.join(', '));
        check(!result.clipped.length,'clipped-content',result.clipped.join(', '));check(!result.broken.length,'broken-images',result.broken.join(', '));
    };
    const sizes=desktopOnly?[[1600,1000],[1280,900]]:[[1440,1000],[820,1000],[390,844]];
    for(const size of sizes){
        width=size[0];await page.setViewportSize({width,height:size[1]});
        for(const route of (desktopOnly?['packs','worlds','stages','upgrades','prestige','economy','cards']:routes))await run(route,async()=>{await navigate(route);require(await page.locator('#page h1').count()===1,'Expected one page heading');await audit();summary.routeLayouts++;});
    }
    if(!options.interactions){
    width=1440;await page.setViewportSize({width,height:1000});
    await run('navigation-groups',async()=>{
        const summaryNode=page.locator('nav .nav-group').filter({hasText:'Content'}).locator('summary');
        await summaryNode.click();require(!await page.locator('[data-nav=cards]').isVisible(),'Content group did not collapse');
        await summaryNode.click();await navigate('packs');await page.evaluate(()=>{location.hash='#cards?pack=beginner';});await page.locator('[name=card-pack]').waitFor();
        require(await page.locator('[name=card-pack]').inputValue()==='beginner','Pack-to-card contextual filter missing');
        require((await page.locator('#breadcrumb').textContent()).includes('Beginner Pack'),'Context breadcrumb missing');
    });
    await run('bulk-and-pack-transaction',async()=>{
        await navigate('cards');await page.getByRole('button',{name:'Select visible',exact:true}).click();
        require((await page.locator('[data-count]').textContent()).startsWith('40 selected'),'Visible count wrong');
        await page.getByRole('button',{name:'Select all filtered',exact:true}).click();await page.getByRole('button',{name:'Table view',exact:true}).click();
        await page.locator('.bulk-toolbar [name=pack]').selectOption('basic');const before=saves;
        await page.getByRole('button',{name:'Apply to 85 cards',exact:true}).click();
        await page.waitForFunction(()=>document.querySelector('.bulk-toolbar button[type=submit]')?.textContent.includes('0 cards'));
        require(saves===before+1&&state.catalog.cards[2].enabled===false,'Bulk changed status or used multiple saves');
        require(state.catalog.cards.every(c=>c.packs.includes('basic')&&c.packs.includes('advanced')),'Other pool lost');
        await navigate('packs');await page.getByRole('button',{name:'Create pack',exact:true}).click();
        await page.locator('#editor [name=name]').fill('Review Pack');await page.locator('#editor [name=id]').fill('review_pack');
        await page.locator('#editor [name=copyPool]').selectOption('beginner');await page.locator('[data-copy-pool]').click();
        await page.locator('#editor [data-card=card_3]').uncheck();await page.locator('#save-editor').click();
        require(await page.locator('#save-editor').isDisabled(),'Saving state not visible');
        await page.locator('#editor').waitFor({state:'hidden'});
        require(saves===before+2&&state.catalog.cards.filter(c=>c.packs.includes('review_pack')).length===84,'Pack/pool was not one save');
        require(state.catalog.ownerNote===catalog.ownerNote&&state.catalog.cards[2].enabled===false,'Owner or disabled fields lost');
    });
    await run('unsaved-and-revision-conflict',async()=>{
        await page.locator('[data-action=edit-pack][data-id=review_pack]').click();await page.locator('#editor [name=name]').fill('Retain this unsaved edit');
        await page.evaluate(()=>{window.confirm=()=>false;});await page.locator('#cancel-editor').click();require(await page.locator('#editor').isVisible(),'Discard guard failed');
        await page.evaluate(()=>{window.confirm=()=>true;});conflict=true;const before=saves;
        await page.locator('#save-editor').dblclick();await page.locator('#editor-error').filter({hasText:'shared draft changed'}).waitFor();
        require(saves===before&&await page.locator('#editor [name=name]').inputValue()==='Retain this unsaved edit','Conflict lost data');
        require(pending===0&&state.catalog.packs.at(-1).name==='Review Pack','Stale edit or repeat submit applied');
        await page.locator('#cancel-editor').click();await page.locator('#conflict-notice [data-action=reload]').click();
    });
    await run('structured-stage-roundtrip',async()=>{
        await navigate('stages');require(await page.locator('#stages-root textarea').count()===0,'Stage JSON editor remains');
        const original=JSON.stringify(state.catalog.stages),before=saves;
        if(await page.locator('dialog[open]').count())await page.locator('dialog[open] [data-record-close]').click();await page.locator('#save-stages').click();await page.waitForFunction(revision=>document.querySelector('#revision-label').textContent.includes(String(revision)),state.revision+1);
        require(saves===before+1&&JSON.stringify(state.catalog.stages)===original,'No-op structured save changed serialization');
        await page.locator('[data-override] [name=o0-stage]').evaluate(el=>{for(let p=el.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true;});
        await page.locator('[name=o0-packsRequired]').fill('8');
        await page.locator('[data-open-record="milestone:0"]').click();await page.locator('[data-milestone-cards="0"] [data-add-reward]').evaluate(el=>{for(let p=el.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true;});
        await page.locator('[data-milestone-cards="0"] [data-add-reward]').click();
        await page.locator('[data-milestone-cards="0"] [name=reward-count-1]').fill('3');
        if(await page.locator('dialog[open]').count())await page.locator('dialog[open] [data-record-close]').click();await page.locator('#save-stages').click();await page.waitForFunction(revision=>document.querySelector('#revision-label').textContent.includes(String(revision)),state.revision+1);
        require(state.catalog.stages.overrides[0].packsRequired===8&&Object.values(state.catalog.stages.milestones[0].cards).includes(3),'Structured changes did not serialize');
        await audit();
    });
    await run('loading-empty-error-success',async()=>{
        await navigate('cards');await page.locator('#card-workspace [name=card-search]').fill('no-matching-review-fixture');require(await page.getByText('No matching cards. Adjust the filters.').isVisible(),'Empty state missing');
        await page.locator('#card-workspace [name=card-search]').fill('');
        historyError=true;await navigate('history');await page.getByText('Fixture history unavailable. Retry loading history.').waitFor();
        historyError=false;await page.locator('#more-history').click();await page.getByText('No releases yet.').waitFor();
        await navigate('releases');require(await page.getByText('Loading release registry…').isVisible(),'Loading state missing');
        await page.getByText('No APK releases recorded. Existing local APK files remain untouched.').waitFor();
        check(saves>=4,'success-states');
    });
    if(!desktopOnly)await run('representative-screenshots',async()=>{
        await page.locator('#toast').waitFor({state:'hidden',timeout:6000});
        await navigate('stages');await page.locator('#stage-overrides').evaluate(el=>{for(let p=el.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true;});
        await page.locator('#stage-overrides').scrollIntoViewIfNeeded();
        await page.screenshot({path:'.tmp/studio-review/stages-desktop.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/stages-desktop.png'});
        width=390;await page.setViewportSize({width,height:844});await navigate('cards');await page.evaluate(()=>window.scrollTo(0,0));await audit();
        await page.screenshot({path:'.tmp/studio-review/cards-mobile.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/cards-mobile.png'});
    });
    if(desktopOnly)await run('desktop-art-and-tuning',async()=>{
        width=1600;await page.setViewportSize({width,height:1000});await navigate('packs');await page.evaluate(()=>window.scrollTo(0,0));
        require(await page.locator('.pack-object .pack-preview img').count()===state.catalog.packs.length,'Pack thumbnails missing');
        await page.waitForFunction(()=>[...document.querySelectorAll('img[data-pack-art]')].every(img=>img.complete&&img.naturalWidth>0));
        await audit();await page.screenshot({path:'.tmp/studio-review/packs-desktop.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/packs-desktop.png'});
        await page.getByRole('button',{name:'Create pack',exact:true}).click();require(await page.locator('#editor .pack-preview img').isVisible(),'Create preview missing');
        await page.locator('#editor .pack-preview img').evaluate(img=>img.dispatchEvent(new window.Event('error')));
        require((await page.locator('#editor .pack-preview img').getAttribute('src')).endsWith('pack-placeholder.svg'),'Missing artwork fallback failed');await page.locator('#cancel-editor').click();
        await page.locator('[data-action=edit-pack][data-id=beginner]').click();await audit();
        await page.screenshot({path:'.tmp/studio-review/pack-editor-desktop.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/pack-editor-desktop.png'});await page.locator('#cancel-editor').click();
        const canonical=value=>JSON.stringify(value,(_,v)=>v&&typeof v==='object'&&!Array.isArray(v)?Object.fromEntries(Object.entries(v).sort(([a],[b])=>a.localeCompare(b))):v);
        for(const [route,root,key,module,defaults] of [['worlds','worlds-root','worlds',null,null],['stages','stages-root','stages',null,null],['upgrades','upgrades-root','upgrades','upgrades','upgradeDefaults'],['prestige','prestige-root','prestige','prestige','prestigeDefaults']]){
            await navigate(route);await page.evaluate(()=>window.scrollTo(0,0));
            const container=page.locator('#'+root);if(route!=='prestige')await container.locator('[data-open-record]').first().click();
            if(route==='upgrades')await container.locator('.record-child-edit').first().click();
            const controls=await container.locator('input[type=number]').evaluateAll(inputs=>inputs.filter(el=>el.getClientRects().length).map(el=>({name:el.name,width:el.getBoundingClientRect().width})));
            require(controls.every(el=>el.width<=200),'Oversized tuning control: '+JSON.stringify(controls.filter(el=>el.width>200)));
            await audit();await page.screenshot({path:'.tmp/studio-review/'+route+'-desktop.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/'+route+'-desktop.png'});
            const before=state.catalog[key]??await page.evaluate(async({module,defaults})=>(await import('/admin/assets/'+module+'.mjs'))[defaults](),{module,defaults});
            const beforeSaves=saves;
            if(route==='prestige'){
                const input=container.locator('[name=coinBonus]'),value=await input.inputValue();await input.fill('101');await container.locator('[type=submit]').click();
                require(saves===beforeSaves&&!await input.evaluate(el=>el.validity.valid),'Invalid percentage saved');await input.fill(value);
            }
            await container.locator(route==='prestige'?'[type=submit]':'dialog[open] [data-record-save]').click();await page.waitForFunction(revision=>document.querySelector('#revision-label').textContent.includes(String(revision)),state.revision+1);
            require(canonical(state.catalog[key])===canonical(before),'Simplified '+route+' save changed values');
        }
        require(await page.locator('#prestige-root [name=coinBonus]').inputValue()==='5','Percentage display conversion regressed');
    });
    }
    if(options.interactions){
        const open=async key=>page.locator(`[data-open-record="${key}"]`).click();
        const close=async()=>page.locator('dialog[open] [data-record-close]').click();
        const saveRecord=async()=>{const revision=state.revision;await page.locator('dialog[open] [data-record-save]').click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),revision+1);};
        width=1600;await page.setViewportSize({width,height:1000});
        await run('categorization-and-inline-settings',async()=>{
            await navigate('upgrades');
            require(await page.locator('[name=completionPercent]').isVisible(),'Global unlock hidden');
            require(await page.locator('#preview-upgrades').isVisible(),'Cost preview hidden');
            require(await page.locator('[data-open-record=unlock],[data-open-record=preview]').count()===0,'Simple shop settings use popups');
            await page.locator('[name=completionPercent]').fill('75');await open('shop:forge');await open('upgrade:draft_tap');
            await page.locator('[name=d1-cost]').fill('125');await close();
            require(await page.locator('[name=completionPercent]').inputValue()==='75','Inline setting lost on close');
            await page.locator('[name=previewId]').selectOption('draft_tap');await page.locator('#preview-upgrades').click();
            require((await page.locator('#upgrade-preview').textContent()).includes('125 coins'),'Inline preview did not use edited record');
            await page.locator('#save-upgrades').click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);
            require(state.catalog.upgrades.completionPercent===75&&state.catalog.upgrades.definitions[1].baseCost===125,'Combined inline/record save lost values');
            await page.evaluate(()=>{document.activeElement?.blur();window.scrollTo(0,0);});await page.screenshot({fullPage:true,path:'.tmp/studio-review/e-upgrades.png'});
            await navigate('stages');
            const heads=await page.locator('.workspace-category h2').allTextContents();
            require(JSON.stringify(heads)===JSON.stringify(['Stage ranges','Milestone rewards','Pack unlock requirements','Advanced stage exceptions']),'Stage categories wrong: '+heads);
            require(await page.locator('[name=unlock-basic]').isVisible()&&await page.locator('[name=unlock-basic]').evaluate(el=>!el.closest('details,dialog')),'Pack requirement hidden or collapsed');
            require(await page.locator('#stage-preview,#preview-stages,[data-open-record=unlocks]').count()===0,'Stage preview or unlock popup remains');
            const original=JSON.stringify(state.catalog.stages);await page.locator('#save-stages').click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);
            require(JSON.stringify(state.catalog.stages)===original,'Stage no-op changed serialization');
            await page.locator('[name=unlock-basic]').fill('3');await open('range:0');await page.locator('[name=r0-packs-base]').fill('6');await close();
            await page.locator('#add-stage-milestone').click();require(await page.locator('dialog[open]').count()===1,'New milestone did not open dedicated editor');
            await page.locator('[name=m2-stage]').fill('15');await close();require(await page.locator('[name=unlock-basic]').inputValue()==='3','Structural edit lost inline unlock');
            await page.locator('[data-override] summary').first().click();await page.locator('[name=o0-packsRequired]').fill('8');
            await open('milestone:0');await page.locator('[data-milestone-cards="0"] [data-add-reward]').click();await page.locator('[name=reward-count-1]').fill('3');await saveRecord();
            require(state.catalog.stages.packUnlocks.basic===3&&state.catalog.stages.ranges[0].packs.base===6&&state.catalog.stages.overrides[0].packsRequired===8&&Object.values(state.catalog.stages.milestones[0].cards).includes(3),'Categorized stage save lost data');
            await page.evaluate(()=>{document.activeElement?.blur();window.scrollTo(0,0);});await page.screenshot({fullPage:true,path:'.tmp/studio-review/e-stages.png'});await audit();
            await navigate('prestige');require(await page.locator('#prestige-root dialog,#prestige-root details').count()===0,'Rebirth still nested');
            require(await page.locator('#prestige-root input:visible').count()===6,'Rebirth settings missing');
            require(await page.locator('[name=coinBonus]').inputValue()==='5','Rebirth percent conversion wrong');
            await page.locator('[name=coinBonus]').fill('6');await page.locator('#prestige-root [type=submit]').click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);
            require(state.catalog.prestige.coinBonus===.06&&state.catalog.prestige.specialChanceBonus===.001,'Rebirth units or save wrong');
            await page.evaluate(()=>{document.activeElement?.blur();window.scrollTo(0,0);});await page.screenshot({fullPage:true,path:'.tmp/studio-review/e-rebirth.png'});await audit();
        });
        await run('inline-settings-safety',async()=>{
            await navigate('prestige');const original=JSON.stringify(state.catalog.prestige),before=saves;
            await page.locator('[name=coinBonus]').fill('101');await page.locator('#prestige-root [type=submit]').click();require(saves===before&&!await page.locator('[name=coinBonus]').evaluate(el=>el.validity.valid),'Invalid inline percentage saved');
            await page.locator('[name=coinBonus]').fill('6');await page.locator('#prestige-root [type=submit]').click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);require(JSON.stringify(state.catalog.prestige)===original,'Inline no-op changed data');
            await page.locator('[name=firstStage]').fill('60');await page.evaluate(()=>{window.confirm=()=>false;});await navigate('economy').catch(()=>{});require(await page.locator('[name=firstStage]').inputValue()==='60'&&await page.locator('[data-nav=prestige]').getAttribute('aria-current')==='page','Inline navigation discarded unsaved edit');
            await page.evaluate(()=>{window.confirm=()=>true;});saveError=true;await page.locator('#prestige-root [type=submit]').click();await page.locator('#operation-feedback').filter({hasText:'Fixture save unavailable'}).waitFor();require(await page.locator('[name=firstStage]').inputValue()==='60','Failed inline save lost input');
            await page.locator('[name=firstStage]').fill('61');await page.locator('#operation-feedback').getByRole('button',{name:'Retry',exact:true}).click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);require(state.catalog.prestige.firstStage===61,'Inline retry used stale payload');
        });
        await run('economy-and-pack-simplification',async()=>{
            await navigate('economy');require(await page.locator('#economy-rebirths,[data-economy-level],#preview-economy-upgrades').count()===0,'Large scenario remains');
            require(await page.locator('#page input').count()===1&&await page.locator('#economy-stage').isVisible(),'Economy selector not compact');
            await page.locator('#economy-stage').fill('5');await page.locator('#economy-stage').dispatchEvent('change');
            const expected=await page.evaluate(async catalog=>{const {stagePreview}=await import('/admin/assets/stages.mjs');const {worldAt}=await import('/admin/assets/worlds.mjs');return stagePreview(catalog,catalog.stages,5,worldAt(catalog.worlds,5));},state.catalog);
            require((await page.locator('.stats strong').first().textContent())===(expected.expectedStageIncome===null?'Invalid pool':new Intl.NumberFormat('en',{maximumFractionDigits:2}).format(expected.expectedStageIncome)),'Economy baseline differs from calculation module');
            require(await page.locator('meter').count()===state.catalog.packs.length+expected.rows.filter(row=>row.sale!==null).length,'Pack comparison charts missing');
            await page.evaluate(()=>{document.activeElement?.blur();window.scrollTo(0,0);});await page.screenshot({fullPage:true,path:'.tmp/studio-review/e-economy.png'});await audit();
            await navigate('packs');await page.locator('[data-action=edit-pack][data-id=beginner]').click();await page.locator('#editor [name=name]').fill('Keep unsaved');await page.evaluate(()=>{window.confirm=()=>false;});await page.getByRole('button',{name:'Duplicate pack',exact:true}).click();require(await page.locator('#editor [name=name]').inputValue()==='Keep unsaved','Duplicate bypassed discard guard');await page.evaluate(()=>{window.confirm=()=>true;});await page.getByRole('button',{name:'Duplicate pack',exact:true}).click();require(await page.locator('#editor [name=name]').inputValue()==='Beginner Pack copy','Duplicate lost saved pack');await page.locator('#cancel-editor').click();require(await page.locator('.pack-object .record-menu').count()===0,'Pack More menu remains');
            const bars=await page.locator('.pack-object .probability-bar').evaluateAll(nodes=>nodes.map(el=>({height:el.getBoundingClientRect().height,text:el.textContent,label:el.getAttribute('aria-label'),title:el.title})));
            require(bars.every(b=>b.height>=5&&b.height<=7&&!b.text&&b.label&&b.title),'Rarity bars not thin, empty or accessible');
            await page.evaluate(()=>{document.activeElement?.blur();window.scrollTo(0,0);});await page.screenshot({fullPage:true,path:'.tmp/studio-review/e-packs.png'});await audit();
        });
        await run('spawn-chances-qol',async()=>{
            await navigate('packs');const original=JSON.stringify(state.catalog),before=saves;
            require(await page.getByRole('heading',{name:'Spawn chances',exact:true}).isVisible(),'Spawn chances title missing');
            require(await page.locator('[name^=spawn-weight-],[data-effective],[data-source]').count()===0,'Raw weight/source fields remain');
            await page.getByRole('button',{name:'Save spawn chances',exact:true}).click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);require(saves===before+1&&JSON.stringify(state.catalog)===original,'No-op changed exact weights or optional fields');
            await page.locator('#spawn-root [data-prob-lock=advanced]').check();const fixed=state.catalog.packs.find(p=>p.id==='advanced').spawnWeight;
            await page.locator('#spawn-root [name=odds-beginner]').fill('40');require(await page.locator('#spawn-root [name=odds-advanced]').inputValue()==='20','Locked chance moved');
            require((await page.locator('#spawn-root [data-prob-total]').textContent())==='100% total','Configured chances lost total');
            await page.locator('[name=spawn-stage]').fill('10');await page.locator('[name=spawn-stage]').dispatchEvent('input');require((await page.locator('[data-spawn-pack=basic] [data-eligibility]').textContent())==='Zero chance','Absolute zero override lost');
            await page.locator('[name=spawn-world]').selectOption('enchanted_forest');require(await page.locator('[name=spawn-stage]').inputValue()==='25','World selector failed');
            await page.locator('[name=spawn-enabled-premium]').uncheck();require(await page.locator('#spawn-root [name=odds-premium]').isDisabled(),'Disabled chance editable');
            await page.locator('[name=spawn-enabled-premium]').check();require(await page.locator('#spawn-root [name=odds-premium]').inputValue()==='0','Re-enabled pack did not start at zero');
            await page.locator('#spawn-root [name=odds-beginner]').fill('100');require(!await page.locator('#spawn-root [name=odds-beginner]').evaluate(el=>el.validity.valid),'Lock capacity ignored');await page.locator('#spawn-root [name=odds-beginner]').fill('40');
            const stages=JSON.stringify(state.catalog.stages),worlds=JSON.stringify(state.catalog.worlds);await page.getByRole('button',{name:'Save spawn chances',exact:true}).click();require(await page.getByRole('button',{name:/Saving draft/}).isDisabled(),'Spawn save feedback missing');await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);
            require(state.catalog.packs.find(p=>p.id==='advanced').spawnWeight===fixed,'Locked raw weight changed');require(JSON.stringify(state.catalog.stages)===stages&&JSON.stringify(state.catalog.worlds)===worlds,'Spawn conversion rewrote absolute overrides');
            const mass=state.catalog.packs.filter(p=>p.spawnEnabled!==false).reduce((n,p)=>n+p.spawnWeight,0);require(Math.abs(mass-5)<1e-12,'Base scale changed');
            await page.locator('#spawn-root').scrollIntoViewIfNeeded();await audit();await page.evaluate(()=>{document.activeElement?.blur();window.scrollTo(0,0);});await page.screenshot({fullPage:true,path:'.tmp/studio-review/f-spawn-chances.png'});summary.screenshots.push({kind:'qol',path:'.tmp/studio-review/f-spawn-chances.png'});
            width=1280;await page.setViewportSize({width,height:900});await audit();width=1600;await page.setViewportSize({width,height:1000});
        });
        await run('spawn-chances-feedback-and-zero',async()=>{
            await navigate('packs');await page.locator('#spawn-root [name=odds-beginner]').fill('35');saveError=true;const before=saves;await page.getByRole('button',{name:'Save spawn chances',exact:true}).click();await page.locator('#operation-feedback').filter({hasText:'Fixture save unavailable'}).waitFor();require(await page.locator('#spawn-root [name=odds-beginner]').inputValue()==='35'&&saves===before,'Failed spawn save lost edits');await page.locator('#spawn-root [name=odds-beginner]').fill('36');await page.locator('#operation-feedback').getByRole('button',{name:'Retry',exact:true}).click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);require(Math.abs(state.catalog.packs[0].spawnWeight/5*100-36)<.000002,'Spawn retry used stale percentages');
            await page.locator('#spawn-root [name=odds-beginner]').fill('37');conflict=true;await page.getByRole('button',{name:'Save spawn chances',exact:true}).click();await page.locator('#operation-feedback').filter({hasText:'shared draft changed'}).waitFor();require(await page.locator('#spawn-root [name=odds-beginner]').inputValue()==='37'&&await page.locator('#operation-feedback').getByRole('button',{name:'Retry',exact:true}).count()===0,'Spawn conflict lost input or allows unsafe retry');await page.locator('#conflict-notice [data-action=reload]').click();
            const saved=structuredClone(state.catalog);state.catalog.packs.forEach(p=>{p.spawnEnabled=false;p.spawnWeight=0;});
            // Reload through the existing owner action, without saving this invalid fixture.
            await navigate('upgrades');await page.locator('.record-overview [data-action=reload]').click();await navigate('packs');await page.locator('[name=spawn-enabled-beginner]').check();require(await page.locator('#spawn-root [name=odds-beginner]').inputValue()==='100','All-disabled fixture cannot recover');await page.locator('[name=spawn-enabled-beginner]').click();require(await page.locator('[name=spawn-enabled-beginner]').isChecked(),'Last enabled pack was disabled');
            state.catalog=saved;await navigate('upgrades');await page.locator('.record-overview [data-action=reload]').click();
        });
        await run('upgrade-effects-qol',async()=>{
            await navigate('upgrades');await open('shop:forge');await open('upgrade:draft_tap');require(!await page.locator('select[name=d1-type]').isDisabled(),'Existing unpublished definition is frozen');await page.locator('select[name=d1-type]').selectOption('tapPercent');await page.locator('[name=d1-power]').fill('7');await saveRecord();require(state.catalog.upgrades.definitions[1].type==='tapPercent'&&state.catalog.upgrades.definitions[1].powerPerLevel===.07,'Existing draft effect did not save');
            await open('shop:forge');await open('upgrade:draft_tap');await page.locator('select[name=d1-type]').selectOption('autoTapper');await page.locator('[name=d1-interval]').fill('750');await saveRecord();require(state.catalog.upgrades.definitions[1].intervalMs===750,'Auto interval not preserved');
            await open('shop:workshop');await open('upgrade:published_tap');require(await page.locator('select[name=d0-type]').isDisabled(),'Published type editable');require(await page.locator('[data-remove-definition="0"]').isVisible()&&await page.locator('[data-remove-definition="0"]').isDisabled(),'Published Delete action not visible/protected');require((await page.locator('#upgrade-protection-0').textContent()).includes('versioned contract migration'),'Published blocker not explained');require(await page.locator('[data-successor]').count()===0,'Manual successor workaround remains');
            await audit();await page.screenshot({path:'.tmp/studio-review/f-published-upgrade.png'});summary.screenshots.push({kind:'qol',path:'.tmp/studio-review/f-published-upgrade.png'});await close();
            state.upgradeHistoryUncertain=true;await page.locator('.record-overview [data-action=reload]').click();await open('shop:forge');await open('upgrade:draft_tap');require(await page.locator('select[name=d1-type]').isDisabled()&&(await page.locator('#upgrade-protection-1').textContent()).includes('history is unverified'),'Rollback provenance guard missing');await close();state.upgradeHistoryUncertain=false;await page.locator('.record-overview [data-action=reload]').click();
        });
        await run('delete-upgrade-qol',async()=>{
            await navigate('upgrades');await open('shop:forge');await open('upgrade:draft_tap');await page.locator('[data-remove-definition="1"]').click();require((await page.locator('#upgrade-error').textContent()).includes('last offer'),'Empty shop deletion was not blocked');await close();
            await open('shop:forge');await page.locator('[data-add-definition="1"]').click();require((await page.locator('dialog[open] [data-record-title]').textContent()).includes('New upgrade'),'New editor context lost');
            await page.evaluate(()=>{window.confirm=()=>false;});await page.locator('[data-remove-definition="2"]').click();require(await page.locator('dialog[open] [name=d2-id]').count()===1,'Cancelled delete changed draft');
            await page.evaluate(()=>{window.confirm=message=>{window.__deleteMessage=message;return true;};});await page.locator('[data-remove-definition="2"]').click();require((await page.evaluate(()=>window.__deleteMessage)).includes('require 1 of 1'),'Completion impact missing');require((await page.locator('dialog[open] [data-record-title]').textContent())==='Forge','Delete lost shop context');await saveRecord();require(state.catalog.upgrades.definitions.length===2&&state.catalog.upgrades.shops[1].upgrades.length===1,'Delete did not clean definition and reference');
            // Delete a previously saved unpublished offer, not just a new unsaved row.
            await open('shop:forge');await page.locator('[data-add-definition="1"]').click();await saveRecord();require(state.catalog.upgrades.definitions.length===3,'Fixture offer not saved');await open('shop:forge');await open('upgrade:upgrade_1');await page.locator('[data-remove-definition="2"]').click();await saveRecord();require(state.catalog.upgrades.definitions.length===2&&!state.catalog.upgrades.shops.some(s=>s.upgrades.includes('upgrade_1')),'Saved unpublished offer could not be deleted');
            require(state.catalog.upgrades.definitions[0].id==='published_tap'&&state.catalog.upgrades.definitions[0].type==='tapFlat','Historical definition changed');
            width=1280;await page.setViewportSize({width,height:900});await open('shop:forge');await open('upgrade:draft_tap');await audit();await close();width=1600;await page.setViewportSize({width,height:1000});await page.evaluate(()=>{window.confirm=()=>true;});
        });
        await run('upgrade-context-and-compatibility',async()=>{
            await navigate('upgrades');await open('shop:forge');
            await page.locator('[data-add-definition="1"]').click();
            require((await page.locator('dialog[open] [data-record-title]').textContent()).includes('Forge / New upgrade'),'New upgrade lost Forge context');
            await page.locator('[name=d2-cost]').fill('321');await page.locator('[name=d2-type]').selectOption('tapPercent');
            await page.locator('[name=d2-power]').fill('7');
            await page.locator('dialog[open] header [data-record-back]').click();require((await page.locator('dialog[open] [data-record-title]').textContent())==='Forge','Back lost shop');
            await close();await open('shop:forge');await open('upgrade:upgrade_1');
            require(await page.locator('[name=d2-cost]').inputValue()==='321'&&await page.locator('[name=d2-type]').inputValue()==='tapPercent','Closing editor discarded values');
            await close();await open('shop:forge');await open('upgrade:draft_tap');
            require(!await page.locator('select[name=d1-type]').isDisabled(),'Unpublished saved definition type remains frozen');
            await page.locator('select[name=d1-type]').selectOption('autoTapper');await page.locator('[name=d1-interval]').fill('750');
            await close();await open('shop:workshop');await open('upgrade:published_tap');
            require(await page.locator('select[name=d0-type]').isDisabled(),'Published type editable');
            require(await page.locator('[data-remove-definition="0"]').isDisabled(),'Published retirement editable');await close();await open('shop:forge');await open('upgrade:draft_tap');
            await saveRecord();require(state.catalog.upgrades.definitions[0].type==='tapFlat'&&state.catalog.upgrades.definitions[1].intervalMs===750,'Compatibility or interval lost');
            require(state.catalog.upgrades.definitions[2].baseCost===321&&state.catalog.upgrades.definitions[2].powerPerLevel===.07,'Added upgrade changed values');
        });
        await run('feedback-delay-failure-retry-conflict',async()=>{
            await open('shop:forge');await open('upgrade:draft_tap');await page.locator('[name=d1-cost]').fill('456');saveError=true;
            const before=saves;await page.locator('dialog[open] [data-record-save]').click();
            require(await page.locator('dialog[open] [data-record-save]').isDisabled(),'Save did not disable immediately');
            require((await page.locator('dialog[open] [data-operation-status]').textContent()).includes('Saving'),'Saving feedback missing');
            require(await page.locator('.operation-spinner').count()>0,'Spinner missing');
            await page.getByRole('button',{name:'Retry',exact:true}).filter({visible:true}).first().waitFor().catch(()=>{});
            await page.locator('dialog[open] [data-operation-status]').filter({hasText:'Fixture save unavailable'}).waitFor();
            require(saves===before&&await page.locator('[name=d1-cost]').inputValue()==='456','Failure lost edits or saved');
            await page.locator('[name=d1-cost]').fill('457');await page.locator('dialog[open] [data-operation-status] button').click();
            await page.locator('dialog[open]').waitFor({state:'hidden'});require(state.catalog.upgrades.definitions[1].baseCost===457&&saves===before+1,'Retry replayed stale payload');
            await open('shop:forge');await open('upgrade:draft_tap');await page.locator('[name=d1-cost]').fill('458');conflict=true;
            await page.locator('dialog[open] [data-record-save]').click();await page.locator('dialog[open] [data-operation-status]').filter({hasText:'shared draft changed'}).waitFor();
            require(await page.locator('[name=d1-cost]').inputValue()==='458'&&await page.locator('dialog[open] [data-operation-status] button').count()===0,'Conflict lost input or offers unsafe retry');
            await close();await page.locator('#conflict-notice [data-action=reload]').click();
        });
        await run('probability-pool-and-pack-transaction',async()=>{
            await navigate('packs');await page.getByRole('button',{name:'Create pack',exact:true}).click();
            require(await page.locator('[name=odds-common]').inputValue()==='100'&&await page.locator('[name=odds-rare]').inputValue()==='0','Common defaults missing');
            await page.locator('#editor [name=name]').fill('Review Pack');await page.locator('#editor [name=id]').fill('review_pack');
            await page.locator('[name=odds-rare]').fill('25');require(await page.locator('[name=odds-common]').inputValue()==='75','Auto balance missing');
            require((await page.locator('.probability-row').last().textContent()).includes('No eligible cards'),'Empty pool warning missing');
            await page.locator('[data-prob-lock=common]').check();await page.locator('[name=odds-rare]').fill('30');
            require(!await page.locator('[name=odds-rare]').evaluate(el=>el.validity.valid),'Insufficient capacity not blocked');
            await page.locator('[name=odds-rare]').fill('25');await page.locator('[data-prob-lock=common]').uncheck();
            await page.locator('[name=prob-auto]').uncheck();await page.locator('[name=odds-rare]').fill('10');require(await page.locator('[name=odds-common]').inputValue()==='75','Manual odds unexpectedly balanced');
            await page.locator('[name=prob-auto]').check();await page.locator('[name=odds-rare]').fill('25');
            await page.locator('#editor [name=copyPool]').selectOption('beginner');await page.locator('[data-copy-pool]').click();
            await page.locator('#editor [data-card=card_3]').uncheck();
            await page.locator('#editor').evaluate(el=>el.scrollTop=0);await audit();await page.screenshot({path:'.tmp/studio-review/rarity-editor-desktop.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/rarity-editor-desktop.png'});
            const before=saves;await page.locator('#save-editor').click();await page.locator('#editor').waitFor({state:'hidden'});
            require(saves===before+1&&state.catalog.cards.filter(c=>c.packs.includes('review_pack')).length===84,'Pack pool not atomic');
            require(state.catalog.cards[2].enabled===false&&state.catalog.ownerNote===catalog.ownerNote,'Disabled/owner data lost');
            const odds=JSON.stringify(state.catalog.packs.at(-1).odds);await page.locator('[data-action=edit-pack][data-id=review_pack]').click();await page.locator('#save-editor').click();await page.locator('#editor').waitFor({state:'hidden'});require(JSON.stringify(state.catalog.packs.at(-1).odds)===odds,'Unedited odds changed');
        });
        await run('spawn-batch-preview-and-preservation',async()=>{
            const stages=JSON.stringify(state.catalog.stages),worlds=JSON.stringify(state.catalog.worlds);const before=saves;await page.locator('[name=spawn-world]').selectOption('enchanted_forest');require(await page.locator('[name=spawn-stage]').inputValue()==='25','World preview selection reset');
            await page.locator('#spawn-root [name=odds-beginner]').fill('3');await page.locator('[name=spawn-enabled-advanced]').uncheck();
            await page.locator('[name=spawn-stage]').fill('10');await page.locator('[name=spawn-stage]').dispatchEvent('input');
            require((await page.locator('[data-spawn-pack=basic] [data-eligibility]').textContent())==='Zero chance','Stage zero override ignored');

            await page.getByRole('button',{name:'Save spawn chances',exact:true}).click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);
            require(saves===before+1&&state.catalog.packs[0].spawnWeight>0&&state.catalog.packs[2].spawnEnabled===false,'Batch did not save once');
            require(JSON.stringify(state.catalog.stages)===stages&&JSON.stringify(state.catalog.worlds)===worlds,'Spawn save changed overrides');
            await audit();await page.locator('#spawn-root').scrollIntoViewIfNeeded();await page.screenshot({path:'.tmp/studio-review/packs-controller-desktop.png'});summary.screenshots.push({kind:'representative',path:'.tmp/studio-review/packs-controller-desktop.png'});
        });
        await run('focused-progression-roundtrip',async()=>{
            for(const [route,key,record]of [['worlds','worlds','world:enchanted_forest'],['stages','stages','milestone:0']]){
                await navigate(route);await open(record);const before=JSON.stringify(state.catalog[key]);await audit();await close();await open(record);await saveRecord();
                if(before!==undefined)require(JSON.stringify(state.catalog[key])===before,'No-op changed '+route);
            }
            await navigate('stages');await page.locator('[name=o0-packsRequired]').evaluate(el=>{for(let p=el.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true;});await page.locator('[name=o0-packsRequired]').fill('8');await open('milestone:0');await page.locator('dialog[open] [data-add-reward]').click();await page.locator('dialog[open] [name=reward-count-1]').fill('3');await saveRecord();require(state.catalog.stages.overrides[0].packsRequired===8&&Object.values(state.catalog.stages.milestones[0].cards).includes(3),'Structured controls regressed');
        });
        await run('editor-focus-selection-scroll',async()=>{
            await navigate('upgrades');await open('shop:forge');await open('upgrade:draft_tap');
            await page.locator('[name=d1-name]').evaluate(el=>{for(let p=el.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true;el.value='Retained focus';el.focus();el.setSelectionRange(2,7);});
            await page.locator('.record-dialog-body').evaluate(el=>{el.style.maxHeight='140px';el.scrollTop=80;});
            const before=await page.locator('.record-dialog-body').evaluate(el=>el.scrollTop);await close();await open('shop:forge');await open('upgrade:draft_tap');
            const focus=await page.evaluate(()=>({name:document.activeElement.name,start:document.activeElement.selectionStart,end:document.activeElement.selectionEnd,scroll:document.querySelector('.record-dialog-body').scrollTop}));
            require(focus.name==='d1-name'&&focus.start===2&&focus.end===7&&Math.abs(focus.scroll-before)<=1,'Focus, selection or scroll lost: '+JSON.stringify(focus));await close();
            await page.locator('.record-overview [data-action=reload]').click();
        });
        await run('rollback-type-guard',async()=>{
            state.upgradeHistoryUncertain=true;await navigate('upgrades');await page.locator('.record-overview [data-action=reload]').click();await open('shop:forge');await open('upgrade:draft_tap');require(await page.locator('select[name=d1-type]').isDisabled(),'Ambiguous saved type editable');await close();state.upgradeHistoryUncertain=false;await page.locator('.record-overview [data-action=reload]').click();
        });
        await run('upload-and-import-feedback',async()=>{
            await navigate('worlds');await open('world:workshop');
            const upload=page.locator('dialog[open] [name=upload]');await upload.evaluate(el=>{for(let p=el.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true;});await upload.focus();
            await upload.setInputFiles({name:'fixture.png',mimeType:'image/png',buffer:Buffer.from([137,80,78,71])});
            require(await upload.isDisabled(),'Upload did not disable input');await page.locator('dialog[open] [data-operation-status]').filter({hasText:'Fixture upload unavailable'}).waitFor();
            require(await upload.evaluate(el=>el.files.length)===1&&uploads===1,'Failed upload lost file or repeated');await page.locator('dialog[open] [data-operation-status] button').click();
            await page.waitForFunction(()=>document.querySelector('dialog[open] [name=background]')?.value==='/assets/grove.svg');require(uploads===2,'Upload retry repeated unexpectedly');await close();await page.locator('.record-overview [data-action=reload]').click();
            await navigate('configuration');const file=page.locator('#import-content');await file.focus();await file.setInputFiles({name:'fixture.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify({catalog:state.catalog}))});
            require(await file.isDisabled(),'Import preview did not disable input');await page.locator('#import-preview').filter({hasText:'Isolated fixture import'}).waitFor();
            const before=saves;await page.locator('#apply-import').click();await page.waitForFunction(r=>document.querySelector('#revision-label').textContent.includes(String(r)),state.revision+1);require(saves===before+1,'Import submitted twice');
        });
        await run('laptop-focused-editors',async()=>{
            width=1280;await page.setViewportSize({width,height:900});
            await navigate('packs');await page.locator('[data-action=edit-pack][data-id=beginner]').click();await audit();await page.locator('#cancel-editor').click();
            for(const [route,record]of [['worlds','world:workshop'],['stages','range:0'],['upgrades','shop:forge']]){await navigate(route);await open(record);if(route==='upgrades')await open('upgrade:draft_tap');await audit();await close();}
        });
        await run('bulk-card-regression',async()=>{
            await navigate('cards');await page.getByRole('button',{name:'Select all filtered',exact:true}).click();await page.getByRole('button',{name:'Table view',exact:true}).click();await page.locator('.bulk-toolbar [name=pack]').selectOption('basic');
            const before=saves;await page.getByRole('button',{name:'Apply to 85 cards',exact:true}).click();await page.waitForFunction(()=>document.querySelector('.bulk-toolbar button[type=submit]')?.textContent.includes('0 cards'));require(saves===before+1&&state.catalog.cards.every(c=>c.packs.includes('basic')&&c.packs.includes('advanced'))&&state.catalog.cards[2].enabled===false,'Bulk regression');
        });

    }
    if(options.only?.includes('categorization-and-inline-settings'))for(const name of ['upgrades','stages','rebirth','economy','packs'])summary.screenshots.push({kind:'categorization',path:'.tmp/studio-review/e-'+name+'.png'});
    check(errors.length===0,'browser-errors', [...new Set(errors)].join('; '));
    summary.widths=sizes.map(size=>size[0]);summary.saves=saves;
    const download=page.waitForEvent('download');
    await page.evaluate(summary=>{const url=URL.createObjectURL(new Blob([JSON.stringify(summary,null,2)],{type:'application/json'}));const a=document.createElement('a');a.href=url;a.download='studio-review.json';a.click();URL.revokeObjectURL(url);},summary);
    await (await download).saveAs('.tmp/studio-review/summary.json');
    return summary;
}
