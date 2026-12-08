-- Phase 11 prepared only. Requires owner approval before any live application.
begin;
create function rareroll_private.validate_prestige(candidate jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare d jsonb:=candidate->'prestige'; k text;
begin
 if not candidate ? 'prestige' then return; end if;
 if not rareroll_private.stage_keys(d,array['schemaVersion','firstStage','stageIncrease','coinBonus','tapBonus','specialChanceBonus','maxSpecialChanceBonus'])
 or (select count(*) from jsonb_object_keys(d))<>7
 or d->'schemaVersion' is distinct from '1'::jsonb
 or not rareroll_private.integer_between(d->'firstStage',2,1000000)
 or not rareroll_private.integer_between(d->'stageIncrease',0,1000000) then
  raise exception 'Invalid prestige schema or stages' using errcode='22023';
 end if;
 foreach k in array array['coinBonus','tapBonus','specialChanceBonus','maxSpecialChanceBonus'] loop
  if not rareroll_private.stage_number(d->k,0,1) then raise exception 'Invalid prestige bonus' using errcode='22023'; end if;
 end loop;
 if (d->>'specialChanceBonus')::numeric>(d->>'maxSpecialChanceBonus')::numeric then raise exception 'Prestige chance increment exceeds cap' using errcode='22023'; end if;
end;
$$;
revoke all on function rareroll_private.validate_prestige(jsonb) from public,anon,authenticated;

-- Known local reviewed bodies and actual Phase 10 dashboard body hashes.
-- Fresh Phase 11 preflight hashes were verified equal to reviewed logic after
-- stripping line indentation only; no migration operation/body changed.
-- Preserve existing function signatures, security modes, grants and locking.
do $migration$
declare definition text; body text;
begin
 select prosrc into body from pg_proc where oid='rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure;
 if md5(replace(body,chr(13),'')) not in ('1407c30deb68c790975b6ff30b28807d','313c84fa07346778aefbeab5beab17c7','35685dc2f338c2a55aa95035f58c1335') then
  raise exception 'Catalog validation changed since Phase 10; review before applying Phase 11';
 end if;
 select pg_get_functiondef('rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure) into definition;
 if position('perform rareroll_private.validate_upgrades(candidate);' in definition)=0 then raise exception 'Missing validation anchor'; end if;
 definition:=replace(definition,'perform rareroll_private.validate_upgrades(candidate);','perform rareroll_private.validate_upgrades(candidate); perform rareroll_private.validate_prestige(candidate);');
 execute definition;
 select prosrc into body from pg_proc where oid='rareroll_private.release_catalog(integer,integer,integer)'::regprocedure;
 if md5(replace(body,chr(13),'')) not in ('514febc64489f6afc06268fb0043fbc0','5628a5cbc5fed3c32c30331e3f015a45','5e39569d67309413e673b9a8840af569') then
  raise exception 'Publication changed since Phase 10; review before applying Phase 11';
 end if;
 select pg_get_functiondef('rareroll_private.release_catalog(integer,integer,integer)'::regprocedure) into definition;
 if position('end into candidate;' in definition)=0 then raise exception 'Missing publication anchor'; end if;
 definition:=replace(definition,'end into candidate;',$projection$end || case when candidate ? 'prestige' then jsonb_build_object('prestige',candidate->'prestige') else '{}'::jsonb end into candidate;$projection$);
 execute definition;
end;
$migration$;
commit;
