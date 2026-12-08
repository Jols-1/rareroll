-- Phase 10 prepared only. Apply after consolidated deployment approval.
begin;
do $guard$
begin
 if (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure) is distinct from '1e90b0c0f21b4a7334bd9709b4cf3510'
 or (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='rareroll_private.release_catalog(integer,integer,integer)'::regprocedure) is distinct from '8b23e6a75a3a108d456265b375a0fe67' then
  raise exception 'Catalog functions changed since Phase 9; review before applying Phase 10';
 end if;
end;
$guard$;

create function rareroll_private.validate_upgrades(candidate jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare
 data jsonb:=candidate->'upgrades'; d jsonb; s jsonb; item jsonb;
 definitions jsonb:='{}'; costs jsonb:='{}'; seen text[]:='{}'; shop_ids text[]:='{}';
 key text; kind text; max_level integer; cost bigint; total bigint; growth double precision;
 percent integer; required integer; options bigint[]; unlock_cost numeric;
begin
 if not candidate ? 'upgrades' then return; end if;
 if not rareroll_private.stage_keys(data,array['schemaVersion','completionPercent','shops','definitions'])
 or data->'schemaVersion' is distinct from '1'::jsonb
 or not rareroll_private.integer_between(data->'completionPercent',1,100)
 or jsonb_typeof(data->'definitions') is distinct from 'array'
 or jsonb_array_length(data->'definitions') not between 1 and 128
 or jsonb_typeof(data->'shops') is distinct from 'array'
 or jsonb_array_length(data->'shops') not between 1 and 32 then
  raise exception 'Invalid upgrade header or lists' using errcode='22023';
 end if;
 for d in select value from jsonb_array_elements(data->'definitions') loop
  key:=d->>'id'; kind:=d->>'type';
  if not rareroll_private.stage_keys(d,array['id','name','description','type','maxLevel','baseCost','costGrowth','powerPerLevel','intervalMs'])
   or jsonb_typeof(d->'id') is distinct from 'string' or coalesce(key,'') !~ '^[a-z][a-z0-9_]{0,63}$'
   or definitions ? key or jsonb_typeof(d->'name') is distinct from 'string' or length(btrim(d->>'name'))=0 or octet_length(d->>'name')>80
   or jsonb_typeof(d->'description') is distinct from 'string' or octet_length(d->>'description')>300
   or kind is null or not kind=any(array['tapFlat','tapPercent','criticalChance','criticalBonus','autoTapper','autoPercent'])
   or not rareroll_private.integer_between(d->'maxLevel',1,1000)
   or not rareroll_private.integer_between(d->'baseCost',1,1000000000)
   or not rareroll_private.stage_number(d->'costGrowth',1,10)
   or not rareroll_private.stage_number(d->'powerPerLevel',0.000001,1000000) then
   raise exception 'Invalid upgrade definition' using errcode='22023';
  end if;
  if (d->>'name') ~ '[\x01-\x08\x0b\x0c\x0e-\x1f]' or (d->>'description') ~ '[\x01-\x08\x0b\x0c\x0e-\x1f]' then raise exception 'Invalid upgrade text' using errcode='22023'; end if;
  if kind='autoTapper' then
   if not rareroll_private.integer_between(d->'intervalMs',50,60000) then raise exception 'Invalid attack interval' using errcode='22023'; end if;
  elsif d ? 'intervalMs' then raise exception 'Intervals require an Auto Tapper' using errcode='22023'; end if;
  max_level:=(d->>'maxLevel')::integer; cost:=(d->>'baseCost')::bigint; growth:=(d->>'costGrowth')::double precision; total:=0;
  for n in 1..max_level loop
   if cost>9007199254740991-total then raise exception 'Maximum level not numerically affordable' using errcode='22023'; end if;
   total:=total+cost;
   cost:=case when cost>9007199254740991::double precision/growth then 9007199254740992 else ceil(cost::double precision*growth)::bigint end;
  end loop;
  definitions:=definitions||jsonb_build_object(key,d); costs:=costs||jsonb_build_object(key,total);
 end loop;
 for s in select value from jsonb_array_elements(data->'shops') loop
  key:=s->>'id';
  if not rareroll_private.stage_keys(s,array['id','name','description','completionPercent','upgrades'])
   or jsonb_typeof(s->'id') is distinct from 'string' or coalesce(key,'') !~ '^[a-z][a-z0-9_]{0,63}$' or key=any(shop_ids)
   or jsonb_typeof(s->'name') is distinct from 'string' or length(btrim(s->>'name'))=0 or octet_length(s->>'name')>80
   or jsonb_typeof(s->'description') is distinct from 'string' or octet_length(s->>'description')>300
   or (s ? 'completionPercent' and not rareroll_private.integer_between(s->'completionPercent',1,100))
   or jsonb_typeof(s->'upgrades') is distinct from 'array' or jsonb_array_length(s->'upgrades') not between 1 and 32 then
   raise exception 'Invalid upgrade shop' using errcode='22023';
  end if;
  if (s->>'name') ~ '[\x01-\x08\x0b\x0c\x0e-\x1f]' or (s->>'description') ~ '[\x01-\x08\x0b\x0c\x0e-\x1f]' then raise exception 'Invalid shop text' using errcode='22023'; end if;
  shop_ids:=array_append(shop_ids,key); options:='{}';
  for item in select value from jsonb_array_elements(s->'upgrades') loop
   key:=item#>>'{}';
   if jsonb_typeof(item) is distinct from 'string' or not definitions ? key or key=any(seen) then raise exception 'Invalid or duplicated upgrade ownership' using errcode='22023'; end if;
   seen:=array_append(seen,key); options:=array_append(options,(costs->>key)::bigint);
  end loop;
  percent:=coalesce((s->>'completionPercent')::integer,(data->>'completionPercent')::integer);
  required:=ceil(jsonb_array_length(s->'upgrades')*percent/100.0);
  select sum(c) into unlock_cost from (select c from unnest(options) c order by c limit required) cheapest;
  if unlock_cost>1000000000000 then raise exception 'Shop unlock path exceeds provisional budget' using errcode='22023'; end if;
 end loop;
 if cardinality(seen)<>jsonb_array_length(data->'definitions') then raise exception 'Every upgrade definition needs a shop' using errcode='22023'; end if;
end;
$$;

create function rareroll_private.upgrade_compatibility(candidate jsonb, previous jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare s jsonb; d jsonb; current_shop jsonb;
begin
 if previous is null or not previous ? 'upgrades' then return; end if;
 if not candidate ? 'upgrades' then raise exception 'Keep upgrade definitions; use historical rollback for recovery' using errcode='22023'; end if;
 for s in select value from jsonb_array_elements(previous->'upgrades'->'shops') loop
  select value into current_shop from jsonb_array_elements(candidate->'upgrades'->'shops') where value->>'id'=s->>'id';
  if current_shop is null or not ((current_shop->'upgrades') @> (s->'upgrades')) then raise exception 'Keep existing shops and upgrade ownership' using errcode='22023'; end if;
 end loop;
 for d in select value from jsonb_array_elements(previous->'upgrades'->'definitions') loop
  if not exists(select 1 from jsonb_array_elements(candidate->'upgrades'->'definitions') n where n->>'id'=d->>'id' and n->>'type'=d->>'type') then raise exception 'Keep existing upgrade IDs and effect types' using errcode='22023'; end if;
 end loop;
end;
$$;
revoke all on function rareroll_private.validate_upgrades(jsonb), rareroll_private.upgrade_compatibility(jsonb,jsonb) from public, anon, authenticated;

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
    perform rareroll_private.validate_upgrades(candidate);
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
    if p_draft is not null then perform rareroll_private.upgrade_compatibility(candidate, previous); end if;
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
    ) || case when candidate ? 'stages' then jsonb_build_object('stages',candidate->'stages') else '{}'::jsonb end
      || case when candidate ? 'upgrades' then jsonb_build_object('upgrades',candidate->'upgrades') else '{}'::jsonb end into candidate;
    insert into rareroll_private.catalog_release (draft_revision, restored_from, payload, published_by)
    values (p_draft, p_restore, candidate, actor) returning version into next_version;
    update rareroll_private.catalog_current set version = next_version where singleton;
    return next_version;
end;
$$;


commit;
