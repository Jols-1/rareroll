-- Phase 8: additive V1 spawn configuration. PREPARED ONLY; approval required for live application.
-- No table/release/draft mutation. Existing grants, MFA and artwork triggers remain.
begin;

-- Refuse to replace functions changed since the read-only Phase 8 review.
do $preflight$
begin
    if (select md5(replace(prosrc, chr(13), '')) from pg_proc where oid = 'rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure)
       is distinct from 'aef485e637da9743fa18b9f468ccf924'
       or (select md5(replace(prosrc, chr(13), '')) from pg_proc where oid = 'rareroll_private.release_catalog(integer,integer,integer)'::regprocedure)
       is distinct from 'a0dc6210e2e8c497fc11c0cfbe66d337' then
        raise exception 'Catalog functions changed since Phase 8 review; inspect before migrating';
    end if;
end;
$preflight$;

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
    ) into candidate;
    insert into rareroll_private.catalog_release (draft_revision, restored_from, payload, published_by)
    values (p_draft, p_restore, candidate, actor) returning version into next_version;
    update rareroll_private.catalog_current set version = next_version where singleton;
    return next_version;
end;
$$;

commit;
