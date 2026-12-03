async page => {
 const catalog={"schemaVersion": 1, "startingCoins": 30, "rarities": [{"id": "common", "name": "Common", "color": "#69766a"}, {"id": "uncommon", "name": "Uncommon", "color": "#36815c"}, {"id": "rare", "name": "Rare", "color": "#3778bd"}, {"id": "epic", "name": "Epic", "color": "#b05286"}, {"id": "legendary", "name": "Legendary", "color": "#b47c20"}], "packs": [{"id": "beginner", "name": "Beginner Pack", "price": 10, "minCards": 1, "maxCards": 1, "tapsRequired": 10, "odds": {"common": 84, "uncommon": 14, "rare": 2, "epic": 0, "legendary": 0}}, {"id": "basic", "name": "Basic Pack", "price": 60, "minCards": 1, "maxCards": 2, "tapsRequired": 18, "odds": {"common": 70, "uncommon": 23, "rare": 6, "epic": 0.9, "legendary": 0.1}}, {"id": "advanced", "name": "Advanced Pack", "price": 300, "minCards": 2, "maxCards": 3, "tapsRequired": 30, "odds": {"common": 55, "uncommon": 31, "rare": 11, "epic": 2.7, "legendary": 0.3}}, {"id": "premium", "name": "Premium Pack", "price": 1500, "minCards": 3, "maxCards": 4, "tapsRequired": 50, "odds": {"common": 40, "uncommon": 36, "rare": 17, "epic": 6, "legendary": 1}}, {"id": "legendary", "name": "Legendary Pack", "price": 7500, "minCards": 4, "maxCards": 5, "tapsRequired": 80, "odds": {"common": 25, "uncommon": 35, "rare": 25, "epic": 12, "legendary": 3}}], "cards": [{"id": "pocket_sprout", "name": "Pocket Sprout", "rarity": "common", "saleValue": 12, "description": "A tiny start. A stubborn little spark of life.", "art": "/assets/sprout.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "moon_fragment", "name": "Moon Fragment", "rarity": "common", "saleValue": 14, "description": "A piece of midnight, small enough to keep.", "art": "/assets/moon.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "sleepy_ember", "name": "Sleepy Ember", "rarity": "common", "saleValue": 16, "description": "Still warm from a long-forgotten campfire.", "art": "/assets/ember.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "moss_guardian", "name": "Moss Guardian", "rarity": "uncommon", "saleValue": 30, "description": "The quiet keeper of a forgotten grove.", "art": "/assets/grove.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "tidal_compass", "name": "Tidal Compass", "rarity": "rare", "saleValue": 120, "description": "Always points toward an undiscovered shore.", "art": "/assets/compass.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "sunken_crown", "name": "Sunken Crown", "rarity": "epic", "saleValue": 600, "description": "A kingdom remembered by the tide.", "art": "/assets/crown.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}, {"id": "solar_relic", "name": "Solar Relic", "rarity": "legendary", "saleValue": 3000, "description": "A little daylight from another world.", "art": "/assets/sun.svg", "packs": ["beginner", "basic", "advanced", "premium", "legendary"], "enabled": true}]};
 const errors=[]; page.on('pageerror',e=>errors.push(e.message));
 let signed=false,mfa=false,publisher=false;
 let current={catalog,revision:1,publishedRevision:0,publishedAt:null,currentVersion:null,issues:[],summary:['Initial parity import'],needsImport:false};
 let history=[];
 await page.route('**/api.php?**',async route=>{
  const u=new URL(route.request().url()),a=u.searchParams.get('action');
  const b=route.request().method()==='POST'?route.request().postDataJSON():{};
  let reply;
  if(a==='session')reply={user:signed?'fixture@example.invalid':null,csrf:'fixture',backend:'supabase',setup:false,canPublish:publisher};
  else if(a==='login'){mfa=true;reply={mfa:{factor:'fixture',qr:null},csrf:'fixture'};}
  else if(a==='mfa'){if(!mfa)throw Error('MFA order');signed=true;reply={user:'fixture@example.invalid',csrf:'fixture',canPublish:publisher};}
  else if(a==='catalog')reply=current;
  else if(a==='history')reply={releases:history};
  else if(a==='preview')reply={catalog:b.catalog??b.draft,revision:current.revision,issues:[],summary:['Preview fixture import']};
  else if(a==='save'){current={...current,catalog:b.catalog,revision:current.revision+1};reply=current;}
  else if(a==='publish'||a==='rollback'){
   if(!publisher)throw Error('Editor must not request publication');
   if(b.currentVersion!==current.currentVersion)throw Error('Missing optimistic release version');
   current={...current,currentVersion:(current.currentVersion??0)+1,publishedRevision:a==='publish'?current.revision:null,publishedAt:'2026-12-03T00:00:00Z'};
   history=[{version:current.currentVersion,published_at:current.publishedAt,draft_revision:current.revision,restored_from:a==='rollback'?b.version:null},...history]; reply=current;
  }else if(a==='export')reply={draft:current.catalog,format:'rareroll-content-v1'};
  else if(a==='logout'){signed=false;reply={ok:true};}
  else throw Error('Unknown action '+a);
  await route.fulfill({json:reply});
 });
 await page.goto('http://127.0.0.1:8756/');
 await page.getByRole('textbox',{name:'Invited email',exact:true}).fill('fixture@example.invalid');
 await page.getByRole('textbox',{name:'Password',exact:true}).fill('fixture-password');
 await page.getByRole('button',{name:'Sign in',exact:true}).click();
 await page.getByRole('textbox',{name:'Authenticator code',exact:true}).fill('123456');
 await page.getByRole('button',{name:'Verify MFA',exact:true}).click();
 await page.getByRole('heading',{name:'Card library',exact:true}).waitFor();
 await page.getByRole('link',{name:'Publish',exact:false}).click();
 if(!await page.getByRole('button',{name:'Publish draft v1',exact:true}).isDisabled())throw Error('Editor publish enabled');
 // Editor can preview/apply catalog imports but cannot publish.
 await page.locator('#import-content').setInputFiles({name:'fixture.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify({catalog}))});
 await page.locator('#apply-import').waitFor({state:'visible'});
 await page.waitForFunction(()=>!document.querySelector('#apply-import').disabled);
 page.once('dialog',d=>d.accept());await page.locator('#apply-import').click();
 await page.waitForFunction(()=>document.querySelector('#revision-label').textContent==='Draft v2');
 // A live role promotion is represented by the next session response.
 publisher=true;await page.reload();
 await page.getByRole('button',{name:'Publish draft v2',exact:true}).waitFor();
 page.once('dialog',d=>d.accept());await page.getByRole('button',{name:'Publish draft v2',exact:true}).click();
 await page.getByRole('button',{name:'Restore as new release',exact:true}).first().waitFor();
 page.once('dialog',d=>d.accept());await page.getByRole('button',{name:'Restore as new release',exact:true}).first().click();
 await page.waitForFunction(()=>document.querySelector('#page').textContent.includes('restored from 1'));
 const downloaded=page.waitForEvent('download');await page.locator('#export-content').click();await downloaded;
 await page.screenshot({path:'docs/qa/phase65b/admin-publish.png',fullPage:true});
 if(errors.length)throw Error(errors.join('\n'));
 const result={checks:['email sign-in','MFA form','editor publish disabled','import preview/apply','publisher publish','history','rollback','export download'],pageErrors:errors};
 await page.evaluate(r=>window.phase65bQA=r,result);
 return result;
}