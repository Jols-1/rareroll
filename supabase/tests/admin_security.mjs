import assert from 'node:assert/strict';
import {readFileSync,readdirSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {PGlite} from '@electric-sql/pglite';
const db=new PGlite();
const withPlatformHelper=process.env.RR_NO_PLATFORM_HELPER!=='1';
await db.exec(`
 create role anon; create role authenticated; create role service_role;
 ${withPlatformHelper ? ` create function public.rls_auto_enable() returns event_trigger
 language plpgsql security definer set search_path=pg_catalog as $fn$
 declare cmd record;
 begin
  for cmd in select * from pg_event_trigger_ddl_commands()
   where command_tag='CREATE TABLE' and schema_name='public' and object_type='table'
  loop
   execute format('alter table %s enable row level security',cmd.object_identity);
  end loop;
 end;
 $fn$;
 create event trigger ensure_rls on ddl_command_end when tag in ('CREATE TABLE')
 execute function public.rls_auto_enable();
` : ''}
 create schema storage;
 create table storage.buckets(id text primary key,name text not null unique,public boolean default false,file_size_limit bigint,allowed_mime_types text[],versioning_status text not null default 'DISABLED',lifecycle_configuration jsonb,lifecycle_configuration_generation uuid);
 create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text references storage.buckets(id),name text,metadata jsonb,version text,archived_at timestamptz,is_delete_marker boolean not null default false,is_versioned boolean not null default false);
 create unique index objects_current_version on storage.objects(bucket_id,name collate \"C\") where archived_at is null;
 alter table storage.objects enable row level security;
 grant usage on schema storage to anon,authenticated;
 grant select,insert,update,delete on storage.objects to anon,authenticated;
 create schema auth; create table auth.users(id uuid primary key);
 create function auth.uid() returns uuid language sql stable as $$
 select (nullif(current_setting('request.jwt.claims',true),'')::jsonb->>'sub')::uuid $$;
 create function auth.jwt() returns jsonb language sql stable as $$
 select nullif(current_setting('request.jwt.claims',true),'')::jsonb $$;
 create index auth_stub_id on auth.users(id);
`);
for (const file of readdirSync('supabase/migrations').sort()) {
 await db.exec(readFileSync('supabase/migrations/'+file,'utf8'));
}
if (withPlatformHelper) {
// The audited platform helper remains automatic after its client grants are revoked.
await db.exec('create table public.rr_rls_permission_probe(id integer)');
assert.equal((await db.query("select relrowsecurity from pg_class where oid='public.rr_rls_permission_probe'::regclass")).rows[0].relrowsecurity,true);
for (const role of ['anon','authenticated']) {
 assert.equal((await db.query("select has_function_privilege($1,'public.rls_auto_enable()','execute') as allowed",[role])).rows[0].allowed,false);
}
assert.equal((await db.query("select evtenabled from pg_event_trigger where evtname='ensure_rls'")).rows[0].evtenabled,'O');
}
const id='00000000-0000-0000-0000-000000000001';
const other='00000000-0000-0000-0000-000000000002';
await db.query('insert into auth.users values ($1),($2)',[id,other]);
await db.query('insert into rareroll_private.admin_member(user_id,can_publish) values ($1,true),($2,false)',[id,other]);
const sql=async(q,args)=>(await db.query(q,args)).rows[0]?.value;
const deny=async(q,code,args)=>assert.rejects(db.query(q,args), e=>e.code===code);
const as=async(role,user,aal)=>{
 await db.exec('reset role');
 await db.query("select set_config('request.jwt.claims',$1,false)",[JSON.stringify({sub:user,aal})]);
 await db.exec('set role '+role);
};
const fixture=JSON.parse(readFileSync('test/features/pack_opening/catalog_fixture.json','utf8')).catalog;
fixture.privateNote='remove from release';
fixture.cards[0].draftNote='remove from release';
await as('anon');
assert.equal(await sql('select public.rr_catalog_v1() as value'),null);
await deny('select public.rr_admin_draft()','42501');
await deny('select * from rareroll_private.catalog_draft','42501');
await as('authenticated',id,'aal1');await deny('select public.rr_admin_draft()','42501');
await as('authenticated','00000000-0000-0000-0000-000000000003','aal2');await deny('select public.rr_admin_draft()','42501');
await as('authenticated',other,'aal2');
assert.equal(await sql('select public.rr_admin_save(0,$1::jsonb) as value',[fixture]),1);
await deny('select public.rr_admin_release(null,1,null)','42501');
await deny('select public.rr_admin_save(0,$1::jsonb)','40001',[fixture]);
await deny('insert into rareroll_private.catalog_release(payload,published_by) values (\'{}\',$1)','42501',[id]);
await as('authenticated',id,'aal2');
assert.equal(await sql('select public.rr_admin_release(null,1,null) as value'),1);
await deny('select public.rr_admin_release(null,1,null)','40001');
const invalid=structuredClone(fixture);invalid.packs[0].odds.common=0;
assert.equal(await sql('select public.rr_admin_save(1,$1::jsonb) as value',[invalid]),2);
await deny('select public.rr_admin_release(1,2,null)','22023');
const removed=structuredClone(fixture);removed.cards[0].enabled=false;
assert.equal(await sql('select public.rr_admin_save(2,$1::jsonb) as value',[removed]),3);
await deny('select public.rr_admin_release(1,3,null)','22023');
assert.equal(await sql('select public.rr_admin_release(1,null,1) as value'),2);
assert.equal((await sql('select public.rr_admin_history() as value')).length,2);
await as('anon');
const publicCatalog=await sql('select public.rr_catalog_v1() as value');
assert.equal(publicCatalog.version,2);
assert.equal(publicCatalog.catalog.privateNote,undefined);
assert.equal(publicCatalog.catalog.cards[0].draftNote,undefined);
assert.equal(publicCatalog.catalog.cards.length,fixture.cards.filter(c=>c.enabled).length);

await as('authenticated',other,'aal2');
assert.deepEqual(await sql('select public.rr_admin_session() as value'),{canPublish:false});
const asset='12345678901234567890123456789012.png', digest='a'.repeat(64), object=asset+'/'+digest;
assert.equal(await sql('select public.rr_admin_asset($1,$2,80,\'image/png\') as value',[asset,digest]),false);
await db.query('insert into storage.objects(bucket_id,name,metadata) values (\'rr-art\',$1,$2)',[object,{size:80,mimetype:'image/png'}]);
assert.equal(await sql('select public.rr_admin_asset($1,$2,80,\'image/png\') as value',[asset,digest]),true);
await deny('select public.rr_admin_asset($1,$2,80,\'image/png\')','22023',[asset,'b'.repeat(64)]);
await deny('insert into storage.objects(bucket_id,name) values (\'rr-art\',\'unregistered.png\')','42501');
assert.equal((await db.query('delete from storage.objects where name=$1',[object])).affectedRows,0);
await as('anon');
assert.equal((await db.query('select * from storage.objects')).rows.length,0);
assert.equal(await sql('select public.rr_asset_v1($1) as value',[asset]),null);
await as('authenticated',id,'aal2');
const uploaded=structuredClone(fixture); uploaded.cards[0].art='/art.php?id='+asset;
await sql('select public.rr_admin_save(3,$1) as value',[uploaded]);
assert.equal(await sql('select public.rr_admin_release(2,4,null) as value'),3);
await as('anon');
assert.equal((await db.query('select * from storage.objects')).rows.length,1);
assert.equal((await sql('select public.rr_asset_v1($1) as value',[asset])).path,object);
await as('authenticated',id,'aal2');
assert.equal((await db.query('update storage.objects set name=\'replace\' where name=$1',[object])).affectedRows,0);
await deny('delete from rareroll_private.catalog_release','42501');
await as('authenticated',other,'aal1'); await deny('select public.rr_admin_session()','42501');
await as('authenticated','00000000-0000-0000-0000-000000000003','aal1'); await deny('select public.rr_admin_invited()','42501');

// Temporary access uses one UUID membership flag, never user metadata or alias.
await db.exec('reset role; begin');
const temporary='00000000-0000-0000-0000-000000000004';
const temporaryDeny=async(q,code,args)=>{
 await db.exec('savepoint temporary_denial');
 await deny(q,code,args);
 await db.exec('rollback to temporary_denial; release temporary_denial');
};
await db.query('insert into auth.users values ($1)',[temporary]);
await db.query('insert into rareroll_private.admin_member(user_id,can_publish,test_mfa_exempt) values ($1,true,true)',[temporary]);
await as('authenticated',id,'aal1');
assert.equal((await sql('select public.rr_admin_invited() as value')).mfaRequired,true);
await temporaryDeny('select public.rr_admin_session()','42501');
await as('authenticated',temporary,'aal1');
assert.equal((await sql('select public.rr_admin_invited() as value')).mfaRequired,false);
assert.equal((await sql('select public.rr_admin_session() as value')).canPublish,true);
const privateAsset='c'.repeat(32)+'.png', privateDigest='c'.repeat(64), privatePath=privateAsset+'/'+privateDigest;
assert.equal(await sql('select public.rr_admin_asset($1,$2,80,\'image/png\') as value',[privateAsset,privateDigest]),false);
await db.query('insert into storage.objects(bucket_id,name,metadata) values (\'rr-art\',$1,$2)',[privatePath,{size:80,mimetype:'image/png'}]);
assert.equal((await db.query('select * from storage.objects where name=$1',[privatePath])).rows.length,1);
assert.equal((await db.query('update storage.objects set name=\'replace\' where name=$1',[privatePath])).affectedRows,0);
const currentDraft=await sql('select public.rr_admin_draft() as value');
assert.equal(await sql('select public.rr_admin_save($1,$2) as value',[currentDraft.revision,currentDraft.catalog]),currentDraft.revision+1);
assert.equal(await sql('select public.rr_admin_release(3,$1,null) as value',[currentDraft.revision+1]),4);
assert.equal(await sql('select public.rr_admin_release(4,null,3) as value'),5);
await as('authenticated',id,'aal1');
assert.equal((await db.query('select * from storage.objects where name=$1',[privatePath])).rows.length,0);
await as('authenticated',id,'aal2');
assert.equal((await sql('select public.rr_admin_session() as value')).canPublish,true);
await db.exec('reset role; savepoint single_exception');
await temporaryDeny('update rareroll_private.admin_member set test_mfa_exempt=true where user_id=$1','23505',[other]);
await db.exec('rollback to single_exception');
await db.query('update rareroll_private.admin_member set can_publish=false where user_id=$1',[temporary]);
await as('authenticated',temporary,'aal1');
assert.equal((await sql('select public.rr_admin_session() as value')).canPublish,false);
await db.exec('savepoint publisher_denial');
await temporaryDeny('select public.rr_admin_release(5,null,3)','42501');
await db.exec('rollback to publisher_denial; reset role');
await db.query('delete from rareroll_private.admin_member where user_id=$1',[temporary]);
await as('authenticated',temporary,'aal1');
await db.exec('savepoint revoked');
await temporaryDeny('select public.rr_admin_session()','42501');
await db.exec('rollback to revoked');
assert.equal((await db.query('select * from storage.objects where name=$1',[privatePath])).rows.length,0);
await as('anon');
assert.equal(await sql('select public.rr_asset_v1($1) as value',[privateAsset]),null);
await db.exec('reset role; rollback');
console.log('Temporary UUID publisher at AAL1, main MFA, private Storage, single exemption, publisher restriction and immediate membership revocation passed.');

if (process.env.RR_LEGACY_BUNDLE) {
 const folder=process.env.RR_LEGACY_BUNDLE;
 const bundle=JSON.parse(readFileSync(folder+'/content.json','utf8'));
 await as('authenticated',id,'aal2');
 for(const a of bundle.assets) {
  const bytes=readFileSync(folder+'/art/'+a.id);
  assert.equal(createHash('sha256').update(bytes).digest('hex'),a.sha256);
  await sql('select public.rr_admin_asset($1,$2,$3,$4) as value',[a.id,a.sha256,a.bytes,a.mime]);
  await db.query('insert into storage.objects(bucket_id,name,metadata) values (\'rr-art\',$1,$2)',[a.id+'/'+a.sha256,{size:a.bytes,mimetype:a.mime}]);
 }
 const parity={...bundle.published,_legacyVersion:bundle.publishedRevision};
 await sql('select public.rr_admin_save(4,$1) as value',[parity]);
 assert.equal(await sql('select public.rr_admin_release(3,5,null) as value'),4);
 assert.equal((await sql('select public.rr_admin_history() as value'))[0].legacy_version,bundle.publishedRevision);
 await as('anon');
 assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog,bundle.published);
 console.log('Actual disposable MySQL export imported into SQL release with exact payload/artwork parity and legacy version mapping.');
}
// Phase 8: same authenticated publishing/history/artwork transaction, additive V1 fields.
await as('authenticated',id,'aal2');
await db.exec('begin');
let spawnRevision=(await sql('select public.rr_admin_draft() as value')).revision;
const beforeSpawn=await sql('select public.rr_catalog_v1() as value');
const spawn=structuredClone(fixture);
spawn.packs.forEach((p,i)=>{p.spawnEnabled=i===1;p.spawnWeight=i===1?3.5:0;});
spawn.packs[0].privateSpawnNote='never expose';
spawnRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[spawnRevision,spawn]);
const spawnVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[beforeSpawn.version,spawnRevision]);
await as('anon');
const spawned=await sql('select public.rr_catalog_v1() as value');
assert.equal(spawned.catalog.schemaVersion,1);
assert.equal(spawned.catalog.packs[1].spawnWeight,3.5);
assert.equal(spawned.catalog.packs[0].spawnEnabled,false);
assert.equal(spawned.catalog.packs[0].privateSpawnNote,undefined);
assert.deepEqual(spawned.catalog.packs.map(p=>p.price),fixture.packs.map(p=>p.price));
await as('authenticated',id,'aal2');
for (const mutate of [
 d=>d.packs.forEach(p=>p.spawnEnabled=false),
 d=>d.packs.forEach(p=>p.spawnWeight=0),
 d=>{d.packs[0].spawnWeight=-1;},
 d=>{d.packs[0].spawnWeight=1000001;},
 d=>{d.packs[0].spawnWeight='1';},
 d=>{d.packs[0].spawnWeight=null;},
 d=>{d.packs[0].spawnEnabled='true';},
 d=>{d.packs[0].odds.common=0;}
]) {
 const bad=structuredClone(spawn);mutate(bad);
 spawnRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[spawnRevision,bad]);
 await db.exec('savepoint invalid_spawn');
 await deny('select public.rr_admin_release($1,$2,null)','22023',[spawnVersion,spawnRevision]);
 await db.exec('rollback to invalid_spawn');
 assert.equal((await sql('select public.rr_catalog_v1() as value')).version,spawnVersion);
}
const restoredVersion=await sql('select public.rr_admin_release($1,null,$2) as value',[spawnVersion,beforeSpawn.version]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog,beforeSpawn.catalog);
assert.ok(restoredVersion>spawnVersion);
await db.exec('rollback');
console.log('Phase 8 spawn fields, malformed/empty pool rejection, separate rarity validation, legacy prices, projection and historical rollback passed.');
// Phase 9: real SQL stage validation, additive projection and historical rollback.
await as('authenticated',id,'aal2');await db.exec('begin');
const preStages=await sql('select public.rr_catalog_v1() as value');
let stageRevision=(await sql('select public.rr_admin_draft() as value')).revision;
const staged=structuredClone(fixture);staged.stages=JSON.parse(readFileSync('test/features/pack_opening/stage_contract_fixture.json','utf8'));
stageRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[stageRevision,staged]);
const stageVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[preStages.version,stageRevision]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog.stages,staged.stages);
for(const mutate of [
 d=>{d.stages.ranges[0].from=2;},
 d=>{d.stages.ranges[0].to=999999;},
 d=>{d.stages.ranges[0].durability.growth=-1;},
 d=>{d.stages.ranges[0].rewards.cap=101;},
 d=>{d.stages.packUnlocks.beginner=2;},
 d=>{d.stages.overrides=[{stage:2,eligiblePacks:['legendary']}];},
 d=>{d.stages.overrides=[{stage:1,spawnWeights:{beginner:0}}];},
 d=>{d.stages.overrides=[{stage:5},{stage:5}];},
 d=>{d.stages.milestones=[{stage:5,coins:1,cards:{unknown:1}}];},
 d=>{d.stages.milestones=[{stage:5,coins:1000000001}];},
 d=>{d.stages.privateNote='do not project';},
 d=>{d.stages.ranges[0].durability.privateNote='do not project';},
 d=>{d.stages.schemaVersion=2;},
]) {
 const bad=structuredClone(staged);mutate(bad);
 stageRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[stageRevision,bad]);
 await db.exec('savepoint invalid_stage');
 await deny('select public.rr_admin_release($1,$2,null)','22023',[stageVersion,stageRevision]);
 await db.exec('rollback to invalid_stage');
 assert.equal((await sql('select public.rr_catalog_v1() as value')).version,stageVersion);
}
const stageRestore=await sql('select public.rr_admin_release($1,null,$2) as value',[stageVersion,preStages.version]);
assert.ok(stageRestore>stageVersion);assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog,preStages.catalog);
await db.exec('rollback');
console.log('Phase 9 stage ranges, curves, future pool softlocks, milestones, privacy projection and historical rollback passed.');
// Phase 10: reusable upgrade rules, bounded completion paths and historical rollback.
await as('authenticated',id,'aal2');await db.exec('begin');
const preUpgrades=await sql('select public.rr_catalog_v1() as value');
let upgradeRevision=(await sql('select public.rr_admin_draft() as value')).revision;
const upgradeFixture=structuredClone(fixture);upgradeFixture.upgrades=JSON.parse(readFileSync('test/features/pack_opening/upgrade_contract_fixture.json','utf8'));
upgradeRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[upgradeRevision,upgradeFixture]);
const upgradeVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[preUpgrades.version,upgradeRevision]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog.upgrades,upgradeFixture.upgrades);
for(const mutate of [
 d=>{d.upgrades.completionPercent=0;},
 d=>{d.upgrades.shops[0].upgrades=[];},
 d=>{d.upgrades.definitions[0].costGrowth=.9;},
 d=>{d.upgrades.definitions[0].costGrowth=10;d.upgrades.definitions[0].maxLevel=1000;},
 d=>{d.upgrades.definitions[1].intervalMs=0;},
 d=>{d.upgrades.definitions[0].privateToken='must not leak';},
 d=>{d.upgrades.definitions[0].type='tapPercent';},
 d=>{d.upgrades.shops[0].upgrades.shift();d.upgrades.shops[1].upgrades.push('legacy_tap');},
 d=>{delete d.upgrades;},
]){
 const bad=structuredClone(upgradeFixture);mutate(bad);
 upgradeRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[upgradeRevision,bad]);
 await db.exec('savepoint invalid_upgrade');await deny('select public.rr_admin_release($1,$2,null)','22023',[upgradeVersion,upgradeRevision]);await db.exec('rollback to invalid_upgrade');
 assert.equal((await sql('select public.rr_catalog_v1() as value')).version,upgradeVersion);
}
const upgradeChanged=structuredClone(upgradeFixture);upgradeChanged.upgrades.definitions[0].powerPerLevel=.1;upgradeChanged.upgrades.definitions[0].maxLevel=2;upgradeChanged.upgrades.shops.reverse();
upgradeRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[upgradeRevision,upgradeChanged]);
const upgradeChangedVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[upgradeVersion,upgradeRevision]);
assert.equal((await sql('select public.rr_catalog_v1() as value')).catalog.upgrades.definitions[0].maxLevel,2);
const restoredUpgrade=await sql('select public.rr_admin_release($1,null,$2) as value',[upgradeChangedVersion,preUpgrades.version]);
assert.ok(restoredUpgrade>upgradeChangedVersion);assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog,preUpgrades.catalog);
await db.exec('reset role');
for(const role of ['anon','authenticated'])for(const fn of ['rareroll_private.validate_upgrades(jsonb)','rareroll_private.upgrade_compatibility(jsonb,jsonb)'])assert.equal((await db.query("select has_function_privilege($1,$2,'execute') as allowed",[role,fn])).rows[0].allowed,false);
await db.exec('rollback');
console.log('Phase 10 upgrade ownership, costs, completion budget, privacy, safe edits and historical rollback passed.');
await as('authenticated',id,'aal2');await db.exec('begin');
const beforePrestige=await sql('select public.rr_catalog_v1() as value');
let prestigeRevision=(await sql('select public.rr_admin_draft() as value')).revision;
const prestigeFixture=structuredClone(fixture);prestigeFixture.prestige=JSON.parse(readFileSync('test/features/pack_opening/prestige_contract_fixture.json','utf8'));
prestigeRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[prestigeRevision,prestigeFixture]);
const prestigeVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[beforePrestige.version,prestigeRevision]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog.prestige,prestigeFixture.prestige);
for(const change of [{firstStage:1},{stageIncrease:-1},{coinBonus:2},{specialChanceBonus:.5},{privateToken:'must not leak'},{schemaVersion:2}]){
 const bad=structuredClone(prestigeFixture);Object.assign(bad.prestige,change);
 prestigeRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[prestigeRevision,bad]);
 await db.exec('savepoint invalid_prestige');await deny('select public.rr_admin_release($1,$2,null)','22023',[prestigeVersion,prestigeRevision]);await db.exec('rollback to invalid_prestige');
 assert.equal((await sql('select public.rr_catalog_v1() as value')).version,prestigeVersion);
}
await sql('select public.rr_admin_release($1,null,$2) as value',[prestigeVersion,beforePrestige.version]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog,beforePrestige.catalog);
await db.exec('reset role');for(const role of ['anon','authenticated'])assert.equal((await db.query("select has_function_privilege($1,'rareroll_private.validate_prestige(jsonb)','execute') as allowed",[role])).rows[0].allowed,false);
await db.exec('rollback');console.log('Phase 11 prestige validation, optional historical projection, privacy, rollback and private helper denial passed.');
// Additive delivery must preserve independently edited, unpublished drafts.
await as('authenticated',id,'aal2');await db.exec('begin');
const deliveryBase=await sql('select public.rr_catalog_v1() as value');
const ownerDraft=structuredClone(fixture);ownerDraft.cards[0].name+=' unpublished';
let deliveryRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[(await sql('select public.rr_admin_draft() as value')).revision,ownerDraft]);
const publishedCandidate=structuredClone(deliveryBase.catalog);publishedCandidate.prestige=prestigeFixture.prestige;
deliveryRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[deliveryRevision,publishedCandidate]);
const deliveredVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[deliveryBase.version,deliveryRevision]);
const restoredOwner={...ownerDraft,prestige:prestigeFixture.prestige};
await sql('select public.rr_admin_save($1,$2::jsonb) as value',[deliveryRevision,restoredOwner]);
const delivered=(await sql('select public.rr_catalog_v1() as value')).catalog;
const retained=(await sql('select public.rr_admin_draft() as value')).catalog;
assert.deepEqual(delivered.prestige,prestigeFixture.prestige);delete delivered.prestige;
assert.deepEqual(delivered,deliveryBase.catalog);assert.deepEqual(retained,restoredOwner);
assert.ok(deliveredVersion>deliveryBase.version);await db.exec('rollback');
console.log('Additive prestige publication preserves owner unpublished draft edits atomically.');
// Phase 12: optional worlds, all future stage intersections, immutable world-only artwork.
await as('authenticated',id,'aal2');await db.exec('begin');
const beforeWorlds=await sql('select public.rr_catalog_v1() as value');
let worldRevision=(await sql('select public.rr_admin_draft() as value')).revision;
const worldFixture=structuredClone(fixture);worldFixture.worlds=JSON.parse(readFileSync('test/features/pack_opening/world_contract_fixture.json','utf8'));
const worldAsset='eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee.png',worldHash='e'.repeat(64);
await sql('select public.rr_admin_asset($1,$2,$3,$4) as value',[worldAsset,worldHash,100,'image/png']);
await db.query("insert into storage.objects(bucket_id,name,metadata) values ('rr-art',$1,$2)",[worldAsset+'/'+worldHash,{size:100,mimetype:'image/png'}]);
worldFixture.worlds.worlds[1].background='/art.php?id='+worldAsset;
worldRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[worldRevision,worldFixture]);
const worldVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[beforeWorlds.version,worldRevision]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog.worlds,worldFixture.worlds);
await as('anon');assert.equal((await sql('select public.rr_asset_v1($1) as value',[worldAsset])).sha256,worldHash);
await as('authenticated',id,'aal2');
for(const change of [
 d=>{d.worlds.worlds[0].startStage=2;},d=>{d.worlds.worlds[1].id='workshop';},d=>{d.worlds.worlds[2].startStage=25;},d=>{d.worlds.worlds[0].eligiblePacks=['legendary'];},d=>{d.worlds.worlds[1].coins=0;},d=>{d.worlds.worlds[1].durability=101;},d=>{d.worlds.worlds[1].spawnWeights={missing:1};},d=>{d.worlds.worlds[1].background='https://evil.test/a.png';},d=>{d.worlds.worlds[1].privateToken='reject';},d=>{d.worlds.worlds.pop();},d=>{delete d.worlds;},
 d=>{d.stages=JSON.parse(readFileSync('test/features/pack_opening/stage_contract_fixture.json','utf8'));d.stages.overrides=[{stage:26,eligiblePacks:['basic']}];d.worlds.worlds[1].eligiblePacks=['beginner'];},
]){
 const bad=structuredClone(worldFixture);change(bad);worldRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[worldRevision,bad]);
 await db.exec('savepoint bad_world');await deny('select public.rr_admin_release($1,$2,null)','22023',[worldVersion,worldRevision]);await db.exec('rollback to bad_world');
 assert.equal((await sql('select public.rr_catalog_v1() as value')).version,worldVersion);
}
const expanded=structuredClone(worldFixture);expanded.worlds.worlds.push({...expanded.worlds.worlds.at(-1),id:'fourth_world',startStage:100});
worldRevision=await sql('select public.rr_admin_save($1,$2::jsonb) as value',[worldRevision,expanded]);
const expandedVersion=await sql('select public.rr_admin_release($1,$2,null) as value',[worldVersion,worldRevision]);
const earlierWorld=await sql('select public.rr_admin_release($1,null,$2) as value',[expandedVersion,worldVersion]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog.worlds,worldFixture.worlds);
const worldRollback=await sql('select public.rr_admin_release($1,null,$2) as value',[earlierWorld,beforeWorlds.version]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog,beforeWorlds.catalog);
await sql('select public.rr_admin_release($1,null,$2) as value',[worldRollback,worldVersion]);
assert.deepEqual((await sql('select public.rr_catalog_v1() as value')).catalog.worlds,worldFixture.worlds);
await db.exec('reset role');for(const role of ['anon','authenticated'])for(const fn of ['rareroll_private.validate_worlds(jsonb)','rareroll_private.world_compatibility(jsonb,jsonb)'])assert.equal((await db.query("select has_function_privilege($1,$2,'execute') as allowed",[role,fn])).rows[0].allowed,false);
await db.exec('rollback');console.log('Phase 12 world validation, future pools, immutable IDs, world-only assets, history, rollback and private helper denial passed.');
// An unexpectedly repurposed platform helper must stop the first migration.
const incompatible=new PGlite();
await incompatible.exec('create role anon; create role authenticated; create function public.rls_auto_enable() returns integer language sql as $$ select 1 $$;');
await assert.rejects(incompatible.exec(readFileSync('supabase/migrations/20261202184317_rareroll_catalog_storage.sql','utf8')), /Unexpected public\.rls_auto_enable definition/);
await incompatible.exec('rollback');
assert.equal((await incompatible.query("select to_regnamespace('rareroll_private') as schema")).rows[0].schema,null);
await incompatible.close();
await db.close();
console.log('Local PostgreSQL VM passed catalog fixture publish, rollback, grants, MFA, revision, odds, compatibility and field projection checks.');
