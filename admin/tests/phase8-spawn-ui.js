async page => {
 const errors=[]; page.on('pageerror', e=>errors.push(e.message));
 const catalog={"schemaVersion": 1, "startingCoins": 30, "rarities": [{"id": "common", "name": "Common", "color": "#69766a"}, {"id": "uncommon", "name": "Uncommon", "color": "#36815c"}, {"id": "rare", "name": "Rare", "color": "#3778bd"}, {"id": "epic", "name": "Epic", "color": "#b05286"}, {"id": "legendary", "name": "Legendary", "color": "#b47c20"}], "packs": [{"id": "beginner", "name": "Beginner Pack", "price": 10, "minCards": 1, "maxCards": 1, "tapsRequired": 10, "odds": {"common": 84, "uncommon": 14, "rare": 2, "epic": 0, "legendary": 0}}, {"id": "basic", "name": "Basic Pack", "price": 60, "minCards": 1, "maxCards": 2, "tapsRequired": 18, "odds": {"common": 70, "uncommon": 23, "rare": 6, "epic": 0.9, "legendary": 0.1}}, {"id": "advanced", "name": "Advanced Pack", "price": 300, "minCards": 2, "maxCards": 3, "tapsRequired": 30, "odds": {"common": 55, "uncommon": 31, "rare": 11, "epic": 2.7, "legendary": 0.3}}, {"id": "premium", "name": "Premium Pack", "price": 1500, "minCards": 3, "maxCards": 4, "tapsRequired": 50, "odds": {"common": 40, "uncommon": 36, "rare": 17, "epic": 6, "legendary": 1}}, {"id": "legendary", "name": "Legendary Pack", "price": 7500, "minCards": 4, "maxCards": 5, "tapsRequired": 80, "odds": {"common": 25, "uncommon": 35, "rare": 25, "epic": 12, "legendary": 3}}], "cards": [{"id": "pocket_sprout", "name": "Pocket Sprout", "rarity": "common", "saleValue": 12, "description": "A tiny start. A stubborn little spark of life.", "art": "/assets/sprout.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "moon_fragment", "name": "Moon Fragment", "rarity": "common", "saleValue": 14, "description": "A piece of midnight, small enough to keep.", "art": "/assets/moon.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "sleepy_ember", "name": "Sleepy Ember", "rarity": "common", "saleValue": 16, "description": "Still warm from a long-forgotten campfire.", "art": "/assets/ember.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "moss_guardian", "name": "Moss Guardian", "rarity": "uncommon", "saleValue": 30, "description": "The quiet keeper of a forgotten grove.", "art": "/assets/grove.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "tidal_compass", "name": "Tidal Compass", "rarity": "rare", "saleValue": 120, "description": "Always points toward an undiscovered shore.", "art": "/assets/compass.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "sunken_crown", "name": "Sunken Crown", "rarity": "epic", "saleValue": 600, "description": "A kingdom remembered by the tide.", "art": "/assets/crown.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "solar_relic", "name": "Solar Relic", "rarity": "legendary", "saleValue": 3000, "description": "A little daylight from another world.", "art": "/assets/sun.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}]};
 let state={catalog, revision:1, currentVersion:9, publishedRevision:1, issues:[], summary:[], needsImport:false};
 let lastSave;
 await page.route('**/api.php?**',async route=>{
   const action=new URL(route.request().url()).searchParams.get('action');
   let reply;
   if(action==='session') reply={user:'fixture@example.invalid',csrf:'fixture',backend:'supabase',canPublish:true};
   else if(action==='catalog') reply=state;
   else if(action==='save') {
     const body=route.request().postDataJSON();lastSave=body.catalog;
     state={...state,catalog:lastSave,revision:state.revision+1};reply=state;
   } else throw Error('Unexpected API '+action);
   await route.fulfill({json:reply});
 });
 await page.goto('http://127.0.0.1:8248/');
 await page.locator('[data-nav=packs]').click();
 await page.getByRole('heading',{name:'Pack spawning',exact:true}).waitFor();
 if(!await page.locator('#page').innerText().then(t=>t.includes('60% spawn chance'))) throw Error('Default probabilities missing');
 if(await page.locator('#page').innerText().then(t=>/\d coins/.test(t)))throw Error('Price still displayed');
 await page.locator('[data-action=edit-pack][data-id=basic]').click();
 if(await page.locator('[name=price]').count())throw Error('Price editor remains');
 await page.getByLabel('Spawn weight',{exact:true}).fill('7.5');
 await page.getByLabel('Enabled for automatic spawning',{exact:true}).uncheck();
 await page.getByLabel('Pack durability',{exact:true}).fill('22');
 await page.getByRole('button',{name:'Save draft',exact:true}).click();
 await page.waitForFunction(()=>document.querySelector('#revision-label').textContent==='Draft v2');
 const basic=lastSave.packs.find(p=>p.id==='basic');
 if(basic.spawnEnabled!==false || basic.spawnWeight!==7.5 || basic.tapsRequired!==22 || basic.price!==60)throw Error('Saved spawn or V1 price contract incorrect');
 if(JSON.stringify(basic.odds)!==JSON.stringify(catalog.packs[1].odds))throw Error('Spawn editor changed rarity odds');
 const row=page.locator('.pack-row').filter({has:page.getByRole('heading',{name:'Basic Pack',exact:true})});
 if(!await row.innerText().then(t=>t.includes('Disabled / weight 7.5 / 0% spawn chance')))throw Error('Effective probability excludes disabled incorrectly');
 await page.screenshot({path:'docs/qa/phase8/admin-spawning.png',fullPage:true});
 await page.locator('[data-action=edit-pack][data-id=basic]').click();
 await page.getByLabel('Spawn weight',{exact:true}).fill('-1');
 if(await page.locator('[name=spawnWeight]').evaluate(e=>e.checkValidity()))throw Error('Negative weight accepted by form');
 if(errors.length)throw Error(errors.join('\n'));
 return {checks:['default weights and probabilities','no price workflow','enabled status','fractional weight','durability','unchanged rarity odds','preserved hidden V1 price','negative form validation'],pageErrors:errors};
}
