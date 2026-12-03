async page => {
 const catalog={"schemaVersion":1,"startingCoins":30,"rarities":[{"id":"common","name":"Common","color":"#69766a"},{"id":"uncommon","name":"Uncommon","color":"#36815c"},{"id":"rare","name":"Rare","color":"#3778bd"},{"id":"epic","name":"Epic","color":"#b05286"},{"id":"legendary","name":"Legendary","color":"#b47c20"}],"packs":[{"id":"beginner","name":"Beginner Pack","price":10,"minCards":1,"maxCards":1,"tapsRequired":10,"odds":{"common":84,"uncommon":14,"rare":2,"epic":0,"legendary":0}},{"id":"basic","name":"Basic Pack","price":60,"minCards":1,"maxCards":2,"tapsRequired":18,"odds":{"common":70,"uncommon":23,"rare":6,"epic":0.9,"legendary":0.1}},{"id":"advanced","name":"Advanced Pack","price":300,"minCards":2,"maxCards":3,"tapsRequired":30,"odds":{"common":55,"uncommon":31,"rare":11,"epic":2.7,"legendary":0.3}},{"id":"premium","name":"Premium Pack","price":1500,"minCards":3,"maxCards":4,"tapsRequired":50,"odds":{"common":40,"uncommon":36,"rare":17,"epic":6,"legendary":1}},{"id":"legendary","name":"Legendary Pack","price":7500,"minCards":4,"maxCards":5,"tapsRequired":80,"odds":{"common":25,"uncommon":35,"rare":25,"epic":12,"legendary":3}}],"cards":[{"id":"pocket_sprout","name":"Pocket Sprout","rarity":"common","saleValue":12,"description":"A tiny start. A stubborn little spark of life.","art":"/assets/sprout.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true},{"id":"moon_fragment","name":"Moon Fragment","rarity":"common","saleValue":14,"description":"A piece of midnight, small enough to keep.","art":"/assets/moon.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true},{"id":"sleepy_ember","name":"Sleepy Ember","rarity":"common","saleValue":16,"description":"Still warm from a long-forgotten campfire.","art":"/assets/ember.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true},{"id":"moss_guardian","name":"Moss Guardian","rarity":"uncommon","saleValue":30,"description":"The quiet keeper of a forgotten grove.","art":"/assets/grove.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true},{"id":"tidal_compass","name":"Tidal Compass","rarity":"rare","saleValue":120,"description":"Always points toward an undiscovered shore.","art":"/assets/compass.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true},{"id":"sunken_crown","name":"Sunken Crown","rarity":"epic","saleValue":600,"description":"A kingdom remembered by the tide.","art":"/assets/crown.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true},{"id":"solar_relic","name":"Solar Relic","rarity":"legendary","saleValue":3000,"description":"A little daylight from another world.","art":"/assets/sun.svg","packs":["beginner","basic","advanced","premium","legendary"],"enabled":true}]};
 const original=JSON.stringify(catalog);
 let current={catalog,revision:1,currentVersion:12,publishedRevision:1,issues:[],summary:[],needsImport:false};let saves=0,lastSaved;
 page.removeAllListeners('dialog');page.on('dialog',dialog=>dialog.accept());
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.unroute('**/api.php?**');
 await page.route('**/api.php?**',async route=>{
  const action=new URL(route.request().url()).searchParams.get('action');let reply;
  if(action==='session')reply={user:'fixture@example.invalid',csrf:'fixture',backend:'supabase',canPublish:true};
  else if(action==='catalog')reply=current;
  else if(action==='save'){const body=route.request().postDataJSON();if(body.revision!==current.revision)throw Error('Missing optimistic revision');lastSaved=body.catalog;saves++;current={...current,catalog:lastSaved,revision:current.revision+1};reply=current;}
  else throw Error('Unexpected API '+action);
  await route.fulfill({json:reply});
 });
 await page.goto('http://127.0.0.1:8259/admin/?qa=phase9#stages');
 await page.reload();
 await page.getByRole('heading',{name:'Stage Management',exact:true}).waitFor();
 await page.locator('[name=r0-packs-base]').fill('2');
 await page.locator('[name=m0-stage]').fill('1');await page.locator('[name=m0-coins]').fill('77');await page.locator('[name=m0-cards]').fill('{"pocket_sprout":2}');
 await page.locator('[name=overrides]').fill('[{"stage":2,"eligiblePacks":["legendary"]}]');
 await page.getByRole('button',{name:'Save stage rules to draft',exact:true}).click();
 if(!await page.locator('#stages-error').innerText().then(t=>t.includes('no unlocked positive-weight')))throw Error('Future softlock was not explained');
 if(saves)throw Error('Invalid configuration sent to save');
 await page.locator('[name=unlock-basic]').fill('2');
 await page.locator('[name=overrides]').fill('[{"stage":2,"packsRequired":3,"durability":1.5,"rewards":2,"eligiblePacks":["basic"],"spawnWeights":{"basic":7.5}}]');
 await page.locator('[name=previewStage]').fill('2');await page.getByRole('button',{name:'Validate & preview',exact:true}).click();
 const preview=await page.locator('#stage-preview').innerText();if(!preview.includes('Stage 2')||!preview.includes('3 packs')||!preview.includes('27'))throw Error('Effective preview does not match configured override');
 await page.getByRole('button',{name:'Add range',exact:true}).click();
 if(await page.locator('#stage-ranges fieldset').count()!==2)throw Error('Reusable ranges did not split');
 await page.getByRole('button',{name:'Save stage rules to draft',exact:true}).click();
 await page.waitForFunction(()=>document.querySelector('#revision-label').textContent==='Draft v2');
 if(saves!==1||lastSaved.stages.milestones[0].coins!==77||lastSaved.stages.packUnlocks.basic!==2||lastSaved.stages.ranges.length!==2)throw Error('Stage draft not saved correctly');
 const untouched={...lastSaved};delete untouched.stages;if(JSON.stringify(untouched)!==original)throw Error('Stage editor modified other authored content');
 for(const width of [390,1440]){await page.setViewportSize({width,height:900});if(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth+1))throw Error('Admin page overflow '+width);await page.screenshot({path:'docs/qa/phase9/admin-stages-'+width+'.png',fullPage:true});}
 await page.locator('[data-nav=economy]').click();await page.locator('#economy-stage').fill('2');await page.locator('#economy-stage').dispatchEvent('change');if(!await page.locator('#page').innerText().then(t=>t.includes('Stage 2: 3 packs')))throw Error('Economy did not use stage rules');
 if(errors.length)throw Error(errors.join(';'));
 const result={checks:['future softlock rejected before save','effective override preview','range split','milestones and unlocks saved','optimistic shared-draft revision','authored content unchanged','stage-aware economy'],widths:[390,1440],pageErrors:errors};
 await page.evaluate(result=>{document.body.dataset.phase9Result=JSON.stringify(result)},result);return result;
}
