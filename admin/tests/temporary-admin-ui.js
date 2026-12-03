async page => {
    const assert = (condition, message) => { if (!condition) throw new Error(message); };
    const baseCard = {id:'pocket_sprout',name:'Pocket Sprout',description:'A test card.',art:'/assets/sprout.svg',rarity:'common',packs:['beginner'],enabled:true,saleValue:12};
    let catalog = {schemaVersion:1,startingCoins:30,rarities:[{id:'common',name:'Common',color:'#69766a'}],packs:[{id:'beginner',name:'Beginner Pack',price:10,tapsRequired:10,minCards:1,maxCards:1,odds:{common:100}}],cards:[baseCard,{...baseCard,id:'unpublished_probe',name:'Unpublished Probe'}]};
    let signedIn = false, revision = 1, loginCalls = 0;
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await page.addInitScript(() => { window.confirm = () => true; });
    const state = () => ({catalog,revision,currentVersion:1,publishedCardIds:['pocket_sprout'],issues:[],summary:[],needsImport:false});
    await page.route('**/api.php?*', async route => {
        const action = new URL(route.request().url()).searchParams.get('action');
        let reply;
        if (action === 'session') reply = {backend:'supabase',loginAlias:true,user:signedIn?'test@example.invalid':null,canPublish:signedIn,csrf:'fixture-csrf',setup:false};
        else if (action === 'login') {
            const body = route.request().postDataJSON();
            assert(body.username === 'admin', 'Alias was not submitted to PHP');
            assert(route.request().headers()['x-csrf-token'] === 'fixture-csrf', 'Missing CSRF on alias login');
            loginCalls++;
            signedIn = true;
            reply = {user:'test@example.invalid',canPublish:true,mfa:null,csrf:'fixture-csrf'};
        } else if (action === 'catalog') reply = state();
        else if (action === 'save') {
            const body = route.request().postDataJSON();
            assert(body.revision === revision, 'Revision guard changed');
            catalog = body.catalog; revision++;
            reply = state();
        } else throw new Error(`Unexpected action: ${action}`);
        await route.fulfill({contentType:'application/json',body:JSON.stringify(reply)});
    });
    await page.goto('http://127.0.0.1:8097/');
    const login = page.getByRole('textbox',{name:'Email Address or admin',exact:true});
    await login.waitFor();
    await login.fill('malformed');
    await page.locator('[name=password]').fill('fixture-password');
    await page.getByRole('button',{name:'Sign in',exact:true}).click();
    assert(loginCalls === 0, 'Malformed email was sent');
    await login.fill('admin');
    await page.getByRole('button',{name:'Sign in',exact:true}).click();
    await page.getByRole('heading',{name:'Card library',exact:true}).waitFor();
    assert(!await page.locator('#mfa-form').isVisible(), 'Test account was sent to MFA');
    await page.getByRole('button',{name:'Edit Unpublished Probe',exact:true}).click();
    await page.getByRole('button',{name:'Delete draft card',exact:true}).click();
    await page.locator('#editor').waitFor({state:'hidden'});
    assert(!catalog.cards.some(card => card.id === 'unpublished_probe'), 'Draft deletion failed');
    await page.getByRole('button',{name:'Edit Pocket Sprout',exact:true}).click();
    await page.getByRole('button',{name:'Disable card',exact:true}).click();
    await page.locator('#editor').waitFor({state:'hidden'});
    assert(catalog.cards.length === 1 && catalog.cards[0].id === 'pocket_sprout' && !catalog.cards[0].enabled, 'Published ID was removed rather than disabled');
    assert(errors.length === 0, errors.join('\n'));
    await page.unroute('**/api.php?*');
    return {checks:['alias validation and CSRF','test login without MFA','unpublished card deletion','published card save compatibility'],pageErrors:errors};
}
