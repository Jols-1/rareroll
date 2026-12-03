async page => {
 const errors=[]; page.on('pageerror',e=>errors.push(e.message));
 const catalog={"schemaVersion": 1, "startingCoins": 30, "rarities": [{"id": "common", "name": "Common", "color": "#69766a"}, {"id": "uncommon", "name": "Uncommon", "color": "#36815c"}, {"id": "rare", "name": "Rare", "color": "#3778bd"}, {"id": "epic", "name": "Epic", "color": "#b05286"}, {"id": "legendary", "name": "Legendary", "color": "#b47c20"}], "packs": [{"id": "beginner", "name": "Beginner Pack", "price": 10, "minCards": 1, "maxCards": 1, "tapsRequired": 10, "odds": {"common": 84, "uncommon": 14, "rare": 2, "epic": 0, "legendary": 0}}, {"id": "basic", "name": "Basic Pack", "price": 60, "minCards": 1, "maxCards": 2, "tapsRequired": 18, "odds": {"common": 70, "uncommon": 23, "rare": 6, "epic": 0.9, "legendary": 0.1}}, {"id": "advanced", "name": "Advanced Pack", "price": 300, "minCards": 2, "maxCards": 3, "tapsRequired": 30, "odds": {"common": 55, "uncommon": 31, "rare": 11, "epic": 2.7, "legendary": 0.3}}, {"id": "premium", "name": "Premium Pack", "price": 1500, "minCards": 3, "maxCards": 4, "tapsRequired": 50, "odds": {"common": 40, "uncommon": 36, "rare": 17, "epic": 6, "legendary": 1}}, {"id": "legendary", "name": "Legendary Pack", "price": 7500, "minCards": 4, "maxCards": 5, "tapsRequired": 80, "odds": {"common": 25, "uncommon": 35, "rare": 25, "epic": 12, "legendary": 3}}], "cards": [{"id": "pocket_sprout", "name": "Pocket Sprout", "rarity": "common", "saleValue": 12, "description": "A tiny start. A stubborn little spark of life.", "art": "/assets/sprout.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "moon_fragment", "name": "Moon Fragment", "rarity": "common", "saleValue": 14, "description": "A piece of midnight, small enough to keep.", "art": "/assets/moon.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "sleepy_ember", "name": "Sleepy Ember", "rarity": "common", "saleValue": 16, "description": "Still warm from a long-forgotten campfire.", "art": "/assets/ember.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "moss_guardian", "name": "Moss Guardian", "rarity": "uncommon", "saleValue": 30, "description": "The quiet keeper of a forgotten grove.", "art": "/assets/grove.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "tidal_compass", "name": "Tidal Compass", "rarity": "rare", "saleValue": 120, "description": "Always points toward an undiscovered shore.", "art": "/assets/compass.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "sunken_crown", "name": "Sunken Crown", "rarity": "epic", "saleValue": 600, "description": "A kingdom remembered by the tide.", "art": "/assets/crown.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "solar_relic", "name": "Solar Relic", "rarity": "legendary", "saleValue": 3000, "description": "A little daylight from another world.", "art": "/assets/sun.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}]};
 let current={catalog,revision:1,currentVersion:12,publishedRevision:0,issues:[],summary:['One draft change'],needsImport:false};
 let apk={revision:0,releases:[],distributionEnabled:false};
 let publishes=0,restores=0;
 await page.unroute('**/api.php?**');
 await page.route('**/api.php?**',async route=>{
  const action=new URL(route.request().url()).searchParams.get('action');
  const body=route.request().method()==='POST'?route.request().postDataJSON():null;
  let reply;
  if(action==='session') reply={user:'fixture@example.invalid',csrf:'fixture',backend:'supabase',canPublish:true};
  else if(action==='catalog') reply=current;
  else if(action==='history') reply={releases:[{version:12,published_at:'2026-12-03T00:00:00Z',draft_revision:1}]};
  else if(action==='save') {current={...current,catalog:body.catalog,revision:current.revision+1};reply=current;}
  else if(action==='publish'||action==='rollback') {if(body.currentVersion!==current.currentVersion)throw Error('Missing concurrency guard');current={...current,currentVersion:current.currentVersion+1,publishedRevision:current.revision};if(action==='publish')publishes++;else restores++;reply=current;}
  else throw Error('Unexpected '+action);
  await route.fulfill({json:reply});
 });
 await page.route('**/releases.php',async route=>{
  if(route.request().method()==='POST') {const body=route.request().postDataJSON();apk={...apk,revision:1,releases:[{...body,id:'fixture',status:'candidate',createdAt:'2026-12-03',createdBy:'fixture'}]};}
  await route.fulfill({json:apk});
 });
 page.removeAllListeners('dialog');
 page.on('dialog',dialog=>dialog.accept());
 await page.goto('http://127.0.0.1:8258/admin/');
 await page.getByRole('heading',{name:'RareRoll Studio',exact:true}).waitFor();
 const screenshots=[];
 for(const width of [360,768,1440]) {
  await page.setViewportSize({width,height:900});
  for(const route of ['dashboard','cards','packs','rarities','artwork','configuration','economy','history','releases','status','planned','publish']) {
   await page.locator('#mobile-navigation').isVisible() ? await page.locator('#mobile-navigation').selectOption(route) : await page.locator('[data-nav='+route+']').click();
   if(route==='releases')await page.locator('#apk-form').waitFor();
   if(route==='history')await page.getByText('Release 12',{exact:true}).waitFor();
   const overflow=await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth+1);
   if(overflow)throw Error('Horizontal page overflow '+route+' at '+width);
  }
  await page.locator('#mobile-navigation').isVisible() ? await page.locator('#mobile-navigation').selectOption('dashboard') : await page.locator('[data-nav=dashboard]').click();
  const path='docs/qa/phase85/admin-'+width+'.png';await page.screenshot({path,fullPage:true});screenshots.push(path);
 }
 await page.locator('[data-nav=configuration]').click();
 await page.getByLabel('Starting coins',{exact:true}).fill('45');
 await page.getByRole('button',{name:'Save starting coins',exact:true}).click();
 await page.waitForFunction(()=>document.querySelector('#revision-label').textContent==='Draft v2');
 if(current.catalog.startingCoins!==45)throw Error('Starting balance did not save');
 await page.locator('[data-nav=releases]').click();
 await page.locator('#apk-form').waitFor();
 const values={version:'1.0.0',build:'2',bytes:'65000000',sha256:'a'.repeat(64),url:'https://github.com/example/rareroll/releases/download/v1.0.0/app.apk',notes:'Test release candidate'};
 for(const [name,value] of Object.entries(values))await page.locator('#apk-form [name='+name+']').fill(value);
 await page.getByRole('button',{name:'Save private candidate',exact:true}).click();
 await page.locator('.apk-record').waitFor();
 if(!await page.getByRole('button',{name:'Publish download',exact:true}).isDisabled())throw Error('Public gate bypassed');
 await page.locator('[data-nav=publish]').click();
 await page.getByRole('button',{name:'Publish draft v2',exact:true}).click();
 await page.waitForFunction(()=>document.querySelector('#draft-status').textContent==='Published');
 await page.locator('[data-nav=history]').click();
 await page.getByRole('button',{name:'Restore as new release',exact:true}).click();
 await page.waitForFunction(()=>document.querySelector('#revision-label').textContent==='Draft v2');
 if(publishes!==1||restores!==1)throw Error('Publication or rollback was not invoked exactly once');
 if(errors.length)throw Error(errors.join(';'));
 const result = {routes:12,widths:[360,768,1440],checks:['configuration save','APK candidate and gate','catalog publish concurrency','append-only rollback'],screenshots,pageErrors:errors};
 await page.evaluate(result=>{document.body.dataset.phase85Result=JSON.stringify(result)},result); return result;
}
