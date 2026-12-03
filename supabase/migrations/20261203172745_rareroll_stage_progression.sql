-- Phase 9 additive stage contract. PREPARED ONLY: live application requires approval.
begin;
do $guard$
begin
 if (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure) is distinct from '8130ffd03d7146939a3ebe79a5bfd0c3'
 or (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='rareroll_private.release_catalog(integer,integer,integer)'::regprocedure) is distinct from '500dee4a322f9ff20b36dfdada209834' then
  raise exception 'Catalog functions changed since Phase 9 review; inspect before applying';
 end if;
end;
$guard$;

create function rareroll_private.stage_keys(value jsonb, allowed text[])
returns boolean language sql immutable security invoker set search_path='' as $$
 select case when jsonb_typeof(value)='object' then not exists(select 1 from jsonb_object_keys(value) k where not k=any(allowed)) else false end;
$$;
create function rareroll_private.stage_number(value jsonb, lo numeric, hi numeric)
returns boolean language sql immutable security invoker set search_path='' as $$
 select case when jsonb_typeof(value)='number' then (value::text)::numeric between lo and hi else false end;
$$;
create function rareroll_private.validate_stages(candidate jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare
 data jsonb := candidate->'stages';
 r jsonb; o jsonb; item jsonb; p jsonb; entry jsonb; v jsonb;
 section text; k text; id text; finish integer; expected integer := 1;
 n integer; boundary integer; boundaries integer[] := array[1,1000000]; seen integer[];
 lim numeric; base numeric; eligible jsonb; weights jsonb; unlocks jsonb; positive boolean;
begin
 if not candidate ? 'stages' then return; end if;
 if not coalesce(rareroll_private.stage_keys(data,array['schemaVersion','ranges','packUnlocks','overrides','milestones']),false) or data->'schemaVersion' is distinct from '1'::jsonb then
  raise exception 'Invalid stage contract' using errcode='22023';
 end if;
 if jsonb_typeof(data->'ranges') is distinct from 'array' or jsonb_array_length(data->'ranges') not between 1 and 64 then
  raise exception 'Invalid stage ranges' using errcode='22023';
 end if;
 for r in select value from jsonb_array_elements(data->'ranges') loop
  if not coalesce(rareroll_private.stage_keys(r,array['from','to','packs','durability','rewards','eligiblePacks','spawnWeights']),false)
   or not rareroll_private.integer_between(r->'from',1,1000000) or (r->>'from')::integer <> expected
   or not rareroll_private.integer_between(r->'to',expected,1000000) then
   raise exception 'Stage ranges must be ordered and contiguous' using errcode='22023';
  end if;
  boundaries := array_append(boundaries,expected);
  expected := (r->>'to')::integer + 1;
  foreach k in array array['packs','durability','rewards'] loop
   lim := case k when 'packs' then 1000000 when 'durability' then 1000 else 100 end;
   item := r->k;
   if not coalesce(rareroll_private.stage_keys(item,array['base','growth','cap']),false)
    or not coalesce(rareroll_private.stage_number(item->'base',1,lim),false)
    or not coalesce(rareroll_private.stage_number(item->'growth',0,lim),false) then
    raise exception 'Invalid stage curve' using errcode='22023';
   end if;
   base := (item->>'base')::numeric;
   if not coalesce(rareroll_private.stage_number(item->'cap',base,lim),false) then raise exception 'Invalid stage curve cap' using errcode='22023'; end if;
  end loop;
 end loop;
 if expected <> 1000001 then raise exception 'Ranges must cover stages 1 through 1000000' using errcode='22023'; end if;
 unlocks := coalesce(data->'packUnlocks','{}'::jsonb);
 if jsonb_typeof(unlocks) is distinct from 'object' then raise exception 'Invalid stage unlock object' using errcode='22023'; end if;
 for id,v in select key,value from jsonb_each(unlocks) loop
  if not exists(select 1 from jsonb_array_elements(candidate->'packs') q where q->>'id'=id)
   or not rareroll_private.integer_between(v,1,1000000) then raise exception 'Invalid stage pack unlock' using errcode='22023'; end if;
  boundaries := array_append(boundaries,(v::text)::integer);
 end loop;
 foreach section in array array['overrides','milestones'] loop
  if jsonb_typeof(data->section) is distinct from 'array' or jsonb_array_length(data->section)>256 then raise exception 'Invalid stage override/milestone list' using errcode='22023'; end if;
  seen := array[]::integer[];
  for item in select value from jsonb_array_elements(data->section) loop
   if not rareroll_private.integer_between(item->'stage',1,1000000) then raise exception 'Invalid explicit stage' using errcode='22023'; end if;
   n := (item->>'stage')::integer;
   if n=any(seen) then raise exception 'Duplicate explicit stage' using errcode='22023'; end if;
   seen := array_append(seen,n);
   if section='overrides' then
    if not rareroll_private.stage_keys(item,array['stage','packsRequired','durability','rewards','eligiblePacks','spawnWeights']) then raise exception 'Unknown stage override field' using errcode='22023'; end if;
    if item ? 'packsRequired' and not rareroll_private.integer_between(item->'packsRequired',1,1000000) then raise exception 'Invalid pack requirement override' using errcode='22023'; end if;
    foreach k in array array['durability','rewards'] loop
     if item ? k and not rareroll_private.stage_number(item->k,1,case k when 'durability' then 1000 else 100 end) then raise exception 'Invalid stage multiplier override' using errcode='22023'; end if;
    end loop;
    boundaries := array_append(boundaries,n);
    if n<1000000 then boundaries := array_append(boundaries,n+1); end if;
   else
    if not rareroll_private.stage_keys(item,array['stage','coins','cards']) or not rareroll_private.integer_between(item->'coins',0,1000000000) then raise exception 'Invalid milestone reward' using errcode='22023'; end if;
    entry := coalesce(item->'cards','{}'::jsonb);
    if jsonb_typeof(entry) is distinct from 'object' then raise exception 'Invalid milestone card object' using errcode='22023'; end if;
    for id,v in select key,value from jsonb_each(entry) loop
     if not rareroll_private.integer_between(v,1,100) or not exists(select 1 from jsonb_array_elements(candidate->'cards') card where card->>'id'=id and card->'enabled'='true'::jsonb) then raise exception 'Invalid milestone card reward' using errcode='22023'; end if;
    end loop;
   end if;
  end loop;
 end loop;
 for item in select value from jsonb_array_elements((data->'ranges')||(data->'overrides')) loop
  if item ? 'eligiblePacks' then
   entry := item->'eligiblePacks';
   if jsonb_typeof(entry) is distinct from 'array' or jsonb_array_length(entry) not between 1 and 100 then raise exception 'Invalid stage pack list' using errcode='22023'; end if;
   if (select count(distinct value) from jsonb_array_elements(entry)) <> jsonb_array_length(entry) then raise exception 'Duplicate stage pack' using errcode='22023'; end if;
   for v in select value from jsonb_array_elements(entry) loop
    if jsonb_typeof(v) <> 'string' or not exists(select 1 from jsonb_array_elements(candidate->'packs') q where q->'id'=v) then raise exception 'Unknown stage pack' using errcode='22023'; end if;
   end loop;
  end if;
  entry := coalesce(item->'spawnWeights','{}'::jsonb);
  if jsonb_typeof(entry) is distinct from 'object' then raise exception 'Invalid stage weights object' using errcode='22023'; end if;
  for id,v in select key,value from jsonb_each(entry) loop
   if not rareroll_private.stage_number(v,0,1000000) or not exists(select 1 from jsonb_array_elements(candidate->'packs') q where q->>'id'=id) then raise exception 'Invalid stage pack weight' using errcode='22023'; end if;
  end loop;
 end loop;
 for boundary in select distinct unnest(boundaries) loop
  select value into r from jsonb_array_elements(data->'ranges') where boundary between (value->>'from')::integer and (value->>'to')::integer;
  select value into o from jsonb_array_elements(data->'overrides') where (value->>'stage')::integer=boundary;
  eligible := coalesce(o->'eligiblePacks',r->'eligiblePacks');
  weights := coalesce(r->'spawnWeights','{}'::jsonb)||coalesce(o->'spawnWeights','{}'::jsonb);
  positive := false;
  for p in select value from jsonb_array_elements(candidate->'packs') loop
   id := p->>'id';
   if coalesce((p->>'spawnEnabled')::boolean,true)
    and coalesce((unlocks->>id)::integer,1)<=boundary
    and (eligible is null or eligible ? id)
    and coalesce((weights->>id)::numeric,(p->>'spawnWeight')::numeric,case id when 'beginner' then 60 when 'basic' then 25 when 'advanced' then 10 when 'premium' then 4 when 'legendary' then 1 else 1 end)>0 then positive := true; end if;
  end loop;
  if not positive then raise exception 'Stage % has no unlocked positive-weight pool',boundary using errcode='22023'; end if;
 end loop;
end;
$$;
revoke all on function rareroll_private.stage_keys(jsonb,text[]), rareroll_private.stage_number(jsonb,numeric,numeric), rareroll_private.validate_stages(jsonb) from public, anon, authenticated;

create or replace function rareroll_private.validate_catalog(candidate jsonb, old_catalog jsonb)
returns void language plpgsql security invoker set search_path = '' as $$
declare
    section text;
    item jsonb;
    weight jsonb;
    section_limit integer;
    odds_total numeric;
    rarity_id text;
    pack_id text;
begin
    if candidate->'schemaVersion' is distinct from '1'::jsonb
       or not rareroll_private.integer_between(candidate->'startingCoins', 0, 1000000000) then
        raise exception 'Invalid V1 catalog header' using errcode = '22023';
    end if;
    foreach section in array array['rarities', 'packs', 'cards'] loop
        section_limit := case section when 'rarities' then 20 when 'packs' then 100 else 2000 end;
        if jsonb_typeof(candidate->section) is distinct from 'array'
           or jsonb_array_length(candidate->section) not between 1 and section_limit then
            raise exception 'Invalid % array', section using errcode = '22023';
        end if;
        if exists (
            select 1 from jsonb_array_elements(candidate->section) as entries(entry)
            where jsonb_typeof(entry->'id') is distinct from 'string'
               or coalesce(entry->>'id', '') !~ '^[a-z][a-z0-9_]{0,63}$'
               or jsonb_typeof(entry->'name') is distinct from 'string'
               or length(btrim(entry->>'name')) = 0 or octet_length(entry->>'name') > 100
        ) or exists (
            select 1 from jsonb_array_elements(candidate->section) as entries(entry)
            group by entry->>'id' having count(*) > 1
        ) then
            raise exception 'Duplicate or invalid % entries', section using errcode = '22023';
        end if;
        if old_catalog is not null and exists (
            select 1 from jsonb_array_elements(old_catalog->section) as previous(entry)
            where not exists (
                select 1 from jsonb_array_elements(candidate->section) as incoming(entry)
                where incoming.entry->>'id' = previous.entry->>'id'
            )
        ) then
            raise exception 'Published % IDs must be retained for save compatibility', section using errcode = '22023';
        end if;
    end loop;
    for item in select value from jsonb_array_elements(candidate->'rarities') loop
        if coalesce(item->>'color', '') !~ '^#[0-9a-fA-F]{6}$' then
            raise exception 'Invalid rarity color' using errcode = '22023';
        end if;
    end loop;
    for item in select value from jsonb_array_elements(candidate->'cards') loop
        if not rareroll_private.integer_between(item->'saleValue', 0, 1000000000)
           or jsonb_typeof(item->'description') is distinct from 'string'
           or octet_length(item->>'description') > 1000
           or not rareroll_private.valid_art(item->>'art')
           or item->'enabled' is distinct from 'true'::jsonb
           or jsonb_typeof(item->'packs') is distinct from 'array'
           or not exists (
              select 1 from jsonb_array_elements(candidate->'rarities') r
              where r->'id' = item->'rarity'
           ) or exists (
              select 1 from jsonb_array_elements(item->'packs') membership
              where not exists (
                  select 1 from jsonb_array_elements(candidate->'packs') p where p->'id' = membership
              )
           ) then
            raise exception 'Invalid published card %', item->>'id' using errcode = '22023';
        end if;
    end loop;
    if not exists (
        select 1 from jsonb_array_elements(candidate->'packs') p where p->>'id' = 'beginner'
    ) then
        raise exception 'Missing Beginner Pack' using errcode = '22023';
    end if;
    for item in select value from jsonb_array_elements(candidate->'packs') loop
        if item ? 'spawnEnabled' and jsonb_typeof(item->'spawnEnabled') is distinct from 'boolean' then
            raise exception 'Invalid spawn status' using errcode = '22023';
        end if;
        if item ? 'spawnWeight' then
            if jsonb_typeof(item->'spawnWeight') is distinct from 'number' then
                raise exception 'Invalid spawn weight' using errcode = '22023';
            end if;
            if (item->>'spawnWeight')::numeric not between 0 and 1000000 then
                raise exception 'Invalid spawn weight' using errcode = '22023';
            end if;
        end if;
    end loop;
    if not exists (
        select 1 from jsonb_array_elements(candidate->'packs') p
        where coalesce(p->'spawnEnabled', 'true'::jsonb) = 'true'::jsonb
          and coalesce((p->>'spawnWeight')::numeric, 1) > 0
    ) then
        raise exception 'Spawn pool must contain an enabled positive-weight pack' using errcode = '22023';
    end if;
    for item in select value from jsonb_array_elements(candidate->'packs') loop
        pack_id := item->>'id';
        if not rareroll_private.integer_between(item->'price', 1, 1000000000)
           or not rareroll_private.integer_between(item->'minCards', 1, 100)
           or not rareroll_private.integer_between(item->'maxCards', 1, 100)
           or not rareroll_private.integer_between(item->'tapsRequired', 1, 1000000)
           or (item->>'minCards')::integer > (item->>'maxCards')::integer
           or jsonb_typeof(item->'odds') is distinct from 'object' then
            raise exception 'Invalid pack %', pack_id using errcode = '22023';
        end if;
        if pack_id = 'beginner' and (
            (item->>'minCards')::integer <> 1 or (item->>'maxCards')::integer <> 1
            or (item->>'price')::integer > (candidate->>'startingCoins')::integer
        ) then
            raise exception 'Beginner Pack must be affordable and contain one card' using errcode = '22023';
        end if;
        if (select count(*) from jsonb_object_keys(item->'odds')) <> jsonb_array_length(candidate->'rarities') then
            raise exception 'Odds must cover every rarity in pack %', pack_id using errcode = '22023';
        end if;
        odds_total := 0;
        for rarity_id, weight in select key, value from jsonb_each(item->'odds') loop
            if jsonb_typeof(weight) is distinct from 'number' or weight::numeric not between 0 and 100
               or not exists (select 1 from jsonb_array_elements(candidate->'rarities') r where r->>'id' = rarity_id) then
                raise exception 'Invalid odds in pack %', pack_id using errcode = '22023';
            end if;
            odds_total := odds_total + weight::numeric;
            if weight::numeric > 0 then
                if not exists (
                    select 1 from jsonb_array_elements(candidate->'cards') card
                    where card->>'rarity' = rarity_id and (card->'packs') ? pack_id
                ) then
                    raise exception 'Empty positive-odds pool in pack %', pack_id using errcode = '22023';
                end if;
                if pack_id = 'beginner' and exists (
                    select 1 from jsonb_array_elements(candidate->'cards') card
                    where card->>'rarity' = rarity_id and (card->'packs') ? pack_id
                    and (card->>'saleValue')::integer < (item->>'price')::integer
                ) then
                    raise exception 'Beginner Pack pool violates recovery floor' using errcode = '22023';
                end if;
            end if;
        end loop;
        if odds_total <> 100 then
            raise exception 'Odds must total 100 in pack %', pack_id using errcode = '22023';
        end if;
    end loop;
    perform rareroll_private.validate_stages(candidate);
end;
$$;

create or replace function rareroll_private.release_catalog(p_expected_current integer, p_draft integer, p_restore integer)
returns integer language plpgsql security definer set search_path = '' as $$
declare
    actor uuid := rareroll_private.require_admin(true);
    current_version integer;
    next_version integer;
    candidate jsonb;
    previous jsonb;
begin
    if (p_draft is null) = (p_restore is null) then
        raise exception 'Select one release source' using errcode = '22023';
    end if;
    select version into current_version from rareroll_private.catalog_current where singleton for update;
    if current_version is distinct from p_expected_current then
        raise exception 'Published version conflict' using errcode = '40001';
    end if;
    if p_restore is null then
        select payload into candidate from rareroll_private.catalog_draft
        where singleton and revision = p_draft for update;
        if not found then raise exception 'Draft revision conflict' using errcode = '40001'; end if;
        if jsonb_typeof(candidate->'cards') = 'array' then
            select jsonb_set(candidate, '{cards}', coalesce(
                jsonb_agg(card order by position) filter (where card->'enabled' = 'true'::jsonb), '[]'::jsonb))
            into candidate from jsonb_array_elements(candidate->'cards') with ordinality as pool(card, position);
        end if;
    else
        select payload into candidate from rareroll_private.catalog_release where version = p_restore;
    end if;
    select payload into previous from rareroll_private.catalog_release where version = current_version;
    if candidate is null then raise exception 'Release source is missing' using errcode = '22023'; end if;
    perform rareroll_private.validate_catalog(candidate, previous);
    -- Project the public contract explicitly. Draft metadata and extra record
    -- fields must never leak into the mobile payload.
    select jsonb_build_object(
        'schemaVersion', candidate->'schemaVersion', 'startingCoins', candidate->'startingCoins',
        'rarities', (select jsonb_agg(jsonb_build_object(
            'id', e->'id', 'name', e->'name', 'color', e->'color') order by n)
            from jsonb_array_elements(candidate->'rarities') with ordinality as t(e, n)),
        'packs', (select jsonb_agg(jsonb_build_object(
            'id', e->'id', 'name', e->'name', 'price', e->'price', 'minCards', e->'minCards',
            'maxCards', e->'maxCards', 'tapsRequired', e->'tapsRequired', 'odds', e->'odds')
            || case when e ? 'spawnEnabled' then jsonb_build_object('spawnEnabled', e->'spawnEnabled') else '{}'::jsonb end
            || case when e ? 'spawnWeight' then jsonb_build_object('spawnWeight', e->'spawnWeight') else '{}'::jsonb end order by n)
            from jsonb_array_elements(candidate->'packs') with ordinality as t(e, n)),
        'cards', (select jsonb_agg(jsonb_build_object(
            'id', e->'id', 'name', e->'name', 'description', e->'description', 'rarity', e->'rarity',
            'saleValue', e->'saleValue', 'art', e->'art', 'packs', e->'packs', 'enabled', true) order by n)
            from jsonb_array_elements(candidate->'cards') with ordinality as t(e, n))
    ) || case when candidate ? 'stages' then jsonb_build_object('stages',candidate->'stages') else '{}'::jsonb end into candidate;
    insert into rareroll_private.catalog_release (draft_revision, restored_from, payload, published_by)
    values (p_draft, p_restore, candidate, actor) returning version into next_version;
    update rareroll_private.catalog_current set version = next_version where singleton;
    return next_version;
end;
$$;

commit;
