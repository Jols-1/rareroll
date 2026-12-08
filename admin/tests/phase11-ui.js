async page => {
  const catalog={schemaVersion:1,startingCoins:30,rarities:[],packs:[],cards:[]};
  const original=JSON.stringify(catalog);let state={catalog,revision:1,currentVersion:19,issues:[],summary:[]},saves=0;
  const errors=[];page.on('pageerror',error=>errors.push(error.message));
  await page.route('**/api.php?action=*',async route=>{
    const action=new URL(route.request().url()).searchParams.get('action');let body;
    if(action==='session')body={user:'Local fixture',csrf:'fixture',backend:'supabase',canPublish:true};
    else if(action==='catalog')body=state;
    else if(action==='save'){
      const request=route.request().postDataJSON();if(request.revision!==state.revision)throw Error('Wrong revision');
      state={...state,catalog:request.catalog,revision:state.revision+1};saves++;body=state;
    }else throw Error('Unexpected mock action: '+action);
    await route.fulfill({json:body});
  });
  await page.setViewportSize({width:390,height:844});
  await page.goto('http://127.0.0.1:8261/admin/?qa=phase11#prestige');
  await page.reload();
  await page.getByRole('heading',{name:'Prestige Management',exact:true}).waitFor();
  if(await page.locator('[name=firstStage]').inputValue()!=='50')throw Error('Wrong default');
  await page.locator('[name=specialChanceBonus]').fill('.5');
  await page.getByRole('button',{name:'Save prestige to draft'}).click();
  await page.getByRole('alert').filter({hasText:'Acquisition increment exceeds cap.'}).waitFor();
  if(saves!==0)throw Error('Invalid config saved');
  await page.locator('[name=specialChanceBonus]').fill('.002');
  await page.locator('[name=firstStage]').fill('60');
  await page.getByRole('button',{name:'Save prestige to draft'}).click();
  await page.waitForFunction(()=>document.querySelector('#revision-label').textContent.includes('2'));
  const {prestige,...other}=state.catalog;
  if(saves!==1||prestige.firstStage!==60||JSON.stringify(other)!==original)throw Error('Shared draft overwritten');
  for(const width of [320,390,430]){await page.setViewportSize({width,height:844});if(await page.evaluate(()=>document.documentElement.scrollWidth>window.innerWidth))throw Error('Horizontal overflow');}
  if(errors.length)throw Error(errors.join(';'));
  return {checks:['historical defaults','invalid cap rejected','shared draft/revision preserved','Prestige navigation'],widths:[320,390,430],saves,pageErrors:errors};
}
