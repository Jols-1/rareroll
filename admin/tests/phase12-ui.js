async page=>{
 const ids=['beginner','basic','advanced','premium','legendary'];
 const catalog={schemaVersion:1,startingCoins:30,ownerNote:'Unpublished owner fixture',rarities:[{id:'common',name:'Common',color:'#69766a'}],packs:ids.map((id,i)=>({id,name:id,price:10,minCards:1,maxCards:1,tapsRequired:10+i,odds:{common:100},spawnEnabled:true,spawnWeight:1})),cards:[{id:'pocket_sprout',name:'Pocket Sprout',rarity:'common',saleValue:12,description:'Fixture',art:'/assets/sprout.svg',packs:ids,enabled:true}]};
 const original=JSON.stringify(catalog);let state={catalog,revision:7,currentVersion:22,issues:[],summary:[],publishedCardIds:['pocket_sprout']},saves=0;
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.route('**/api.php?action=*',async route=>{const action=new URL(route.request().url()).searchParams.get('action');let body;
  if(action==='session')body={user:'Local fixture',csrf:'fixture',backend:'supabase',canPublish:true};
  else if(action==='catalog')body=state;
  else if(action==='save'){const input=route.request().postDataJSON();if(input.revision!==state.revision||route.request().headers()['x-csrf-token']!=='fixture')throw Error('Revision/CSRF regression');state={...state,catalog:input.catalog,revision:state.revision+1};saves++;body=state;}
  else throw Error('Unexpected mock API: '+action);
  await route.fulfill({json:body});});
 await page.setViewportSize({width:390,height:844});await page.goto('http://127.0.0.1:8282/admin/?qa=phase12#worlds');await page.reload();
 await page.getByRole('heading',{name:'World Management',exact:true}).waitFor();
 await page.locator('[data-index="1"] [data-move="-1"]').click();
 await page.evaluate(()=>{window.prompt=()=> 'sky_archive';});await page.getByRole('button',{name:'Add world',exact:true}).click();
 await page.locator('[data-index="1"] [name=startStage]').fill('1');await page.getByRole('button',{name:'Save worlds to draft',exact:true}).click();
 await page.locator('#worlds-root [role=alert]').filter({hasText:'World stages must increase'}).waitFor();if(saves!==0)throw Error('Invalid worlds saved');
 await page.locator('[data-index="1"] [name=startStage]').fill('25');await page.locator('[data-index="3"] [name=name]').fill('Sky Archive');
 await page.locator('[data-index="2"] [name=background]').selectOption('/assets/grove.svg');await page.locator('[data-index="2"] [name=coins]').fill('1.5');
 await page.getByRole('button',{name:'Save worlds to draft',exact:true}).click();await page.waitForFunction(()=>document.querySelector('#revision-label').textContent.includes('8'));
 const {worlds,...other}=state.catalog;if(saves!==1||JSON.stringify(other)!==original||worlds.worlds.length!==4||worlds.worlds[0].id!=='enchanted_forest'||worlds.worlds[3].id!=='sky_archive'||worlds.worlds[2].coins!==1.5)throw Error('Shared draft/order regression');
 for(const width of [320,390,430]){await page.setViewportSize({width,height:844});if(await page.evaluate(()=>document.documentElement.scrollWidth>window.innerWidth))throw Error('Horizontal overflow at '+width);}
 await page.setViewportSize({width:390,height:844});await page.evaluate(()=>window.scrollTo(0,0));await page.screenshot({path:'docs/qa/phase12/admin-worlds-390.png'});
 if(errors.length)throw Error(errors.join(';'));
 return{mockedApis:true,creation:true,reordering:true,backgroundEditing:true,invalidThresholdRejected:true,unrelatedOwnerFieldsPreserved:true,revision:state.revision,saves,widths:[320,390,430],pageErrors:errors};
}
