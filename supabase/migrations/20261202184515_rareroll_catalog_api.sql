begin;

create function rareroll_private.require_admin(p_publish boolean)
returns uuid language plpgsql stable security invoker set search_path = '' as $$
declare actor uuid := auth.uid();
begin
    if actor is null or auth.jwt()->>'aal' is distinct from 'aal2'
       or not exists (
           select 1 from rareroll_private.admin_member
           where user_id = actor and (not p_publish or can_publish)
       ) then
        raise exception 'RareRoll admin access denied' using errcode = '42501';
    end if;
    return actor;
end;
$$;

create function rareroll_private.integer_between(value jsonb, low integer, high integer)
returns boolean language sql immutable security invoker set search_path = '' as $$
    select case when jsonb_typeof(value) = 'number' and value::text ~ '^[0-9]+$'
                then value::numeric between low and high else false end;
$$;

-- V1 publisher accepts bundled artwork. Legacy PHP artwork needs an explicit
-- compatible asset delivery path before import can be released.
create function rareroll_private.validate_catalog(candidate jsonb, old_catalog jsonb)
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
           or coalesce(item->>'art', '') !~ '^/assets/(sprout|moon|ember|grove|compass|crown|sun)\.svg$'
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

create function rareroll_private.active_catalog()
returns jsonb language sql stable security definer set search_path = '' as $$
    select jsonb_build_object('version', r.version, 'publishedAt', r.published_at, 'catalog', r.payload)
    from rareroll_private.catalog_current c join rareroll_private.catalog_release r using (version)
    where c.singleton;
$$;

create function rareroll_private.read_draft()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
    perform rareroll_private.require_admin(false);
    return (select jsonb_build_object('revision', revision, 'catalog', payload, 'editedAt', edited_at)
            from rareroll_private.catalog_draft where singleton);
end;
$$;

create function rareroll_private.save_draft(p_expected integer, p_catalog jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare
    actor uuid := rareroll_private.require_admin(false);
    next_revision integer;
begin
    if jsonb_typeof(p_catalog) is distinct from 'object' then
        raise exception 'Draft must be an object' using errcode = '22023';
    end if;
    update rareroll_private.catalog_draft
       set payload = p_catalog, revision = revision + 1, edited_at = now(), edited_by = actor
     where singleton and revision = p_expected returning revision into next_revision;
    if not found then
        raise exception 'Draft revision conflict' using errcode = '40001';
    end if;
    return next_revision;
end;
$$;

create function rareroll_private.release_catalog(p_expected_current integer, p_draft integer, p_restore integer)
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
            'maxCards', e->'maxCards', 'tapsRequired', e->'tapsRequired', 'odds', e->'odds') order by n)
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

create function rareroll_private.release_history(p_before integer default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
    perform rareroll_private.require_admin(false);
    return (select coalesce(jsonb_agg(to_jsonb(history) order by version desc), '[]'::jsonb)
            from (select version, draft_revision, restored_from, published_at, published_by
                  from rareroll_private.catalog_release
                  where p_before is null or version < p_before order by version desc limit 50) history);
end;
$$;

-- Public schema wrappers are invokers. The private schema must stay out of
-- the Data API exposed schemas list. No application uses a service key.
create function public.rr_catalog_v1() returns jsonb
language sql stable security invoker set search_path = '' as $$ select rareroll_private.active_catalog(); $$;
create function public.rr_admin_draft() returns jsonb
language sql stable security invoker set search_path = '' as $$ select rareroll_private.read_draft(); $$;
create function public.rr_admin_save(p_expected integer, p_catalog jsonb) returns integer
language sql security invoker set search_path = '' as $$ select rareroll_private.save_draft(p_expected, p_catalog); $$;
create function public.rr_admin_release(p_expected_current integer, p_draft integer, p_restore integer) returns integer
language sql security invoker set search_path = '' as $$
    select rareroll_private.release_catalog(p_expected_current, p_draft, p_restore);
$$;
create function public.rr_admin_history(p_before integer default null) returns jsonb
language sql stable security invoker set search_path = '' as $$ select rareroll_private.release_history(p_before); $$;

revoke all on all functions in schema rareroll_private from public, anon, authenticated;
revoke all on function public.rr_catalog_v1(), public.rr_admin_draft(),
    public.rr_admin_save(integer,jsonb), public.rr_admin_release(integer,integer,integer),
    public.rr_admin_history(integer) from public, anon, authenticated;
grant usage on schema rareroll_private to anon, authenticated;
grant execute on function public.rr_catalog_v1(), rareroll_private.active_catalog() to anon, authenticated;
grant execute on function public.rr_admin_draft(), public.rr_admin_save(integer,jsonb),
    public.rr_admin_release(integer,integer,integer), public.rr_admin_history(integer),
    rareroll_private.read_draft(), rareroll_private.save_draft(integer,jsonb),
    rareroll_private.release_catalog(integer,integer,integer),
    rareroll_private.release_history(integer) to authenticated;

commit;
