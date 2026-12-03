-- Phase 6.5A draft. Apply only after comparing the live project inventory.
begin;

-- Live audit 2026-12-03: the platform's automatic-RLS event-trigger helper
-- inherited PUBLIC execution. Keep its definition and event trigger intact;
-- remove only client execution. A fresh local database may not have it.
do $$
begin
    if to_regprocedure('public.rls_auto_enable()') is not null then
        if not exists (
            select 1 from pg_catalog.pg_proc
            where oid = 'public.rls_auto_enable()'::regprocedure
              and prorettype = 'pg_catalog.event_trigger'::regtype
              and prosecdef
        ) then
            raise exception 'Unexpected public.rls_auto_enable definition; repeat the live review';
        end if;
        revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
    end if;
end;
$$;

create schema rareroll_private;
revoke all on schema rareroll_private from public, anon, authenticated;

create table rareroll_private.admin_member (
    user_id uuid primary key references auth.users(id) on delete cascade,
    can_publish boolean not null default false
);

create table rareroll_private.catalog_draft (
    singleton boolean primary key default true check (singleton),
    revision integer not null default 0 check (revision >= 0),
    payload jsonb,
    edited_at timestamptz not null default now(),
    edited_by uuid,
    check (payload is null or
           (jsonb_typeof(payload) = 'object' and octet_length(payload::text) <= 1800000))
);
insert into rareroll_private.catalog_draft (singleton) values (true);

create table rareroll_private.catalog_release (
    version integer generated always as identity primary key,
    draft_revision integer,
    restored_from integer references rareroll_private.catalog_release(version),
    payload jsonb not null check (jsonb_typeof(payload) = 'object'),
    published_at timestamptz not null default now(),
    published_by uuid not null,
    check ((draft_revision is not null) <> (restored_from is not null))
);
create index catalog_release_restored_from_idx
    on rareroll_private.catalog_release(restored_from) where restored_from is not null;

create table rareroll_private.catalog_current (
    singleton boolean primary key default true check (singleton),
    version integer unique references rareroll_private.catalog_release(version)
);
insert into rareroll_private.catalog_current (singleton) values (true);

alter table rareroll_private.admin_member enable row level security;
alter table rareroll_private.catalog_draft enable row level security;
alter table rareroll_private.catalog_release enable row level security;
alter table rareroll_private.catalog_current enable row level security;
-- Default deny. Clients receive function privileges, never table privileges.
revoke all on all tables in schema rareroll_private from public, anon, authenticated;
revoke all on all sequences in schema rareroll_private from public, anon, authenticated;

commit;
