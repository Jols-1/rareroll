-- LOCAL DRAFT ONLY. Review live Storage policies and object collisions before applying.
begin;

create table rareroll_private.asset (
    id text primary key check (id ~ '^[a-f0-9]{32}\.(png|jpg|webp)$'),
    sha256 text not null check (sha256 ~ '^[a-f0-9]{64}$'),
    bytes integer not null check (bytes between 1 and 5242880),
    mime text not null check (mime in ('image/png','image/jpeg','image/webp')),
    staged_by uuid not null references auth.users(id),
    created_at timestamptz not null default now()
);
create index asset_staged_by_idx on rareroll_private.asset(staged_by);
create table rareroll_private.release_asset (
    version integer not null references rareroll_private.catalog_release(version),
    asset_id text not null references rareroll_private.asset(id),
    primary key (version, asset_id)
);
create index release_asset_id_idx on rareroll_private.release_asset(asset_id);
alter table rareroll_private.asset enable row level security;
alter table rareroll_private.release_asset enable row level security;
revoke all on rareroll_private.asset, rareroll_private.release_asset from public, anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('rr-art', 'rr-art', false, 5242880, array['image/png','image/jpeg','image/webp']);

create function rareroll_private.invited_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
    if auth.uid() is null or not exists (select 1 from rareroll_private.admin_member where user_id = auth.uid()) then
        raise exception 'Invitation required' using errcode = '42501';
    end if;
    return '{}'::jsonb;
end;
$$;
create function rareroll_private.admin_session() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
    perform rareroll_private.require_admin(false);
    return (select jsonb_build_object('canPublish', can_publish) from rareroll_private.admin_member where user_id = auth.uid());
end;
$$;

create function rareroll_private.stage_asset(p_id text, p_sha256 text, p_bytes integer, p_mime text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare actor uuid := rareroll_private.require_admin(false); existing rareroll_private.asset;
begin
    insert into rareroll_private.asset(id,sha256,bytes,mime,staged_by)
    values(p_id,p_sha256,p_bytes,p_mime,actor) on conflict(id) do nothing;
    select * into existing from rareroll_private.asset where id=p_id;
    if existing.sha256 <> p_sha256 or existing.bytes <> p_bytes or existing.mime <> p_mime then
        raise exception 'Artwork identity conflict' using errcode='22023';
    end if;
    return exists(select 1 from storage.objects where bucket_id='rr-art' and name=p_id || '/' || p_sha256);
end;
$$;

create function rareroll_private.asset_access(p_path text, p_write boolean) returns boolean
language sql stable security definer set search_path = '' as $$
    select exists (
        select 1 from rareroll_private.asset a where p_path=a.id || '/' || a.sha256 and (
            (not p_write and exists(select 1 from rareroll_private.release_asset r where r.asset_id=a.id))
            or (auth.jwt()->>'aal'='aal2' and exists(select 1 from rareroll_private.admin_member m where m.user_id=auth.uid())
                and (not p_write or a.staged_by=auth.uid()))
        )
    );
$$;
create policy rr_art_insert on storage.objects for insert to authenticated
with check (bucket_id='rr-art' and rareroll_private.asset_access(name,true));
create policy rr_art_read on storage.objects for select to anon, authenticated
using (bucket_id='rr-art' and rareroll_private.asset_access(name,false));
-- Intentionally no UPDATE/DELETE policies: no replacement, even by the uploader.

create function rareroll_private.valid_art(p_art text) returns boolean
language sql stable security invoker set search_path = '' as $$
    select coalesce(p_art ~ '^/assets/(sprout|moon|ember|grove|compass|crown|sun)\.svg$',false)
    or exists (
        select 1 from rareroll_private.asset a join storage.objects o on o.bucket_id='rr-art' and o.name=a.id || '/' || a.sha256
        where p_art='/art.php?id=' || a.id
          and (o.metadata->>'size')::bigint = a.bytes and o.metadata->>'mimetype'=a.mime
    );
$$;

-- Release insertion binds assets atomically. Public access starts only at commit.
create function rareroll_private.bind_release_assets() returns trigger
language plpgsql security invoker set search_path = '' as $$
begin
    insert into rareroll_private.release_asset(version,asset_id)
    select distinct new.version,a.id from jsonb_array_elements(new.payload->'cards') c
    join rareroll_private.asset a on c->>'art'='/art.php?id=' || a.id;
    return new;
end;
$$;
create trigger rr_bind_release_assets after insert on rareroll_private.catalog_release
for each row execute function rareroll_private.bind_release_assets();

create function rareroll_private.resolve_asset(p_id text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
    return (select jsonb_build_object('path',a.id || '/' || a.sha256,'mime',a.mime,'bytes',a.bytes,'sha256',a.sha256)
        from rareroll_private.asset a where a.id=p_id and rareroll_private.asset_access(a.id || '/' || a.sha256,false));
end;
$$;

create function public.rr_admin_invited() returns jsonb language sql stable security invoker set search_path='' as $$ select rareroll_private.invited_admin(); $$;
create function public.rr_admin_session() returns jsonb language sql stable security invoker set search_path='' as $$ select rareroll_private.admin_session(); $$;
create function public.rr_admin_asset(p_id text,p_sha256 text,p_bytes integer,p_mime text) returns boolean
language sql security invoker set search_path='' as $$ select rareroll_private.stage_asset(p_id,p_sha256,p_bytes,p_mime); $$;
create function public.rr_asset_v1(p_id text) returns jsonb language sql stable security invoker set search_path='' as $$ select rareroll_private.resolve_asset(p_id); $$;

revoke all on function public.rr_admin_invited(),public.rr_admin_session(),public.rr_admin_asset(text,text,integer,text),public.rr_asset_v1(text) from public,anon,authenticated;
revoke all on all functions in schema rareroll_private from public;
revoke all on function rareroll_private.invited_admin(),rareroll_private.admin_session(),rareroll_private.stage_asset(text,text,integer,text),rareroll_private.resolve_asset(text),rareroll_private.valid_art(text),rareroll_private.bind_release_assets(),rareroll_private.asset_access(text,boolean) from anon,authenticated;
grant execute on function public.rr_admin_invited(), public.rr_admin_session(),public.rr_admin_asset(text,text,integer,text),rareroll_private.invited_admin(),rareroll_private.admin_session(),rareroll_private.stage_asset(text,text,integer,text) to authenticated;
grant execute on function public.rr_asset_v1(text),rareroll_private.resolve_asset(text),rareroll_private.asset_access(text,boolean) to anon,authenticated;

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


-- Include the draft associated with the actual active release, including rollback.
create or replace function rareroll_private.read_draft()
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
    perform rareroll_private.require_admin(false);
    return (select jsonb_build_object('revision',d.revision,'catalog',d.payload,'editedAt',d.edited_at,
        'publishedRevision',r.draft_revision)
        from rareroll_private.catalog_draft d cross join rareroll_private.catalog_current c
        left join rareroll_private.catalog_release r on r.version=c.version where d.singleton and c.singleton);
end;
$$;

alter table rareroll_private.catalog_release add column legacy_version integer check(legacy_version >= 0);
create function rareroll_private.record_legacy_version() returns trigger
language plpgsql security invoker set search_path='' as $$
declare legacy jsonb;
begin
    if new.draft_revision is not null then
        select payload->'_legacyVersion' into legacy from rareroll_private.catalog_draft where revision=new.draft_revision;
        if rareroll_private.integer_between(legacy,0,2147483647) then new.legacy_version := (legacy::text)::integer; end if;
    else
        select legacy_version into new.legacy_version from rareroll_private.catalog_release where version=new.restored_from;
    end if;
    return new;
end;
$$;
create trigger rr_record_legacy_version before insert on rareroll_private.catalog_release
for each row execute function rareroll_private.record_legacy_version();
revoke all on function rareroll_private.record_legacy_version() from public,anon,authenticated;

create or replace function rareroll_private.release_history(p_before integer default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
    perform rareroll_private.require_admin(false);
    return (select coalesce(jsonb_agg(to_jsonb(history) order by version desc), '[]'::jsonb)
            from (select version, draft_revision, restored_from, published_at, published_by, legacy_version
                  from rareroll_private.catalog_release
                  where p_before is null or version < p_before order by version desc limit 50) history);
end;
$$;


commit;
