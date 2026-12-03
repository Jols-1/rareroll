-- The sole temporary account is provisioned separately by its verified Auth UUID.
-- Existing members remain MFA-required; no client can edit membership flags.
begin;

alter table rareroll_private.admin_member
    add column test_mfa_exempt boolean not null default false;
create unique index admin_member_one_test_exemption
    on rareroll_private.admin_member ((true)) where test_mfa_exempt;

create or replace function rareroll_private.require_admin(p_publish boolean)
returns uuid language plpgsql stable security invoker set search_path = '' as $$
declare actor uuid := auth.uid();
begin
    if actor is null or not exists (
        select 1 from rareroll_private.admin_member m
        where m.user_id = actor and (not p_publish or m.can_publish)
          and (auth.jwt()->>'aal' = 'aal2'
               or (m.test_mfa_exempt and auth.jwt()->>'aal' = 'aal1'))
    ) then
        raise exception 'RareRoll admin access denied' using errcode = '42501';
    end if;
    return actor;
end;
$$;

create or replace function rareroll_private.invited_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare needs_mfa boolean;
begin
    select not test_mfa_exempt into needs_mfa
    from rareroll_private.admin_member where user_id = auth.uid();
    if needs_mfa is null then
        raise exception 'Invitation required' using errcode = '42501';
    end if;
    return jsonb_build_object('mfaRequired', needs_mfa);
end;
$$;

-- The existing INSERT/SELECT policies delegate to this helper. Published reads
-- remain public; staging still requires live membership and uploader ownership.
create or replace function rareroll_private.asset_access(p_path text, p_write boolean) returns boolean
language sql stable security definer set search_path = '' as $$
    select exists (
        select 1 from rareroll_private.asset a where p_path = a.id || '/' || a.sha256 and (
            (not p_write and exists(select 1 from rareroll_private.release_asset r where r.asset_id = a.id))
            or (exists(
                select 1 from rareroll_private.admin_member m
                where m.user_id = auth.uid()
                  and (auth.jwt()->>'aal' = 'aal2'
                       or (m.test_mfa_exempt and auth.jwt()->>'aal' = 'aal1'))
            ) and (not p_write or a.staged_by = auth.uid()))
        )
    );
$$;

-- CREATE OR REPLACE preserves existing restricted ACLs. No tables/schemas or
-- new functions are exposed; Storage UPDATE/DELETE remain forbidden.
commit;
