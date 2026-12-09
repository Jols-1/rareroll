-- Phase 12 prepared only. Fresh live preflight, private backups and owner approval required.
begin;
create function rareroll_private.validate_worlds(candidate jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare d jsonb:=candidate->'worlds'; w jsonb; p jsonb; r jsonb; o jsonb; item jsonb; v jsonb; id text; key text; prior integer:=0;
 stages jsonb:=candidate->'stages';unlocks jsonb:='{}'; weights jsonb; eligible jsonb; n integer; points integer[]:=array[1,1000000]; seen text[]:=array[]::text[];found boolean;weight numeric;
begin
 if not candidate ? 'worlds' then return;end if;
 if not coalesce(rareroll_private.stage_keys(d,array['schemaVersion','worlds']),false) or d->'schemaVersion' is distinct from '1'::jsonb or jsonb_typeof(d->'worlds') is distinct from 'array' then raise exception 'Invalid worlds schema' using errcode='22023';end if;
 if jsonb_array_length(d->'worlds') not between 1 and 64 then raise exception 'Invalid world count' using errcode='22023';end if;
 for w in select value from jsonb_array_elements(d->'worlds') loop
  id:=w->>'id';
  if not coalesce(rareroll_private.stage_keys(w,array['id','name','description','startStage','eligiblePacks','spawnWeights','background','durability','coins']),false) or jsonb_typeof(w->'id') is distinct from 'string' or id !~ '^[a-z][a-z0-9_]{0,63}$' or id=any(seen)
   or jsonb_typeof(w->'name') is distinct from 'string' or length(btrim(w->>'name'))=0 or length(w->>'name')>80 or jsonb_typeof(w->'description') is distinct from 'string' or length(w->>'description')>1000
   or not coalesce(rareroll_private.integer_between(w->'startStage',1,1000000),false) then raise exception 'Invalid world identity or stage' using errcode='22023';end if;
  seen:=array_append(seen,id);n:=(w->>'startStage')::integer;
  if (prior=0 and n<>1) or n<=prior then raise exception 'World stages must increase from 1' using errcode='22023';end if;prior:=n;points:=array_append(points,n);
  if jsonb_typeof(w->'eligiblePacks') is distinct from 'array' then raise exception 'Invalid world pool' using errcode='22023';end if;
  if jsonb_array_length(w->'eligiblePacks') not between 1 and 100 or (select count(distinct value) from jsonb_array_elements(w->'eligiblePacks'))<>jsonb_array_length(w->'eligiblePacks') then raise exception 'Invalid world pool' using errcode='22023';end if;
  for v in select value from jsonb_array_elements(w->'eligiblePacks') loop
   if jsonb_typeof(v) is distinct from 'string' or not exists(select 1 from jsonb_array_elements(candidate->'packs') q where q->'id'=v) then raise exception 'Unknown world pack' using errcode='22023';end if;
  end loop;
  if jsonb_typeof(w->'spawnWeights') is distinct from 'object' then raise exception 'Invalid world weights' using errcode='22023';end if;
  for key,v in select * from jsonb_each(w->'spawnWeights') loop
   if not w->'eligiblePacks' ? key or not coalesce(rareroll_private.stage_number(v,0,1000000),false) then raise exception 'Invalid world weight' using errcode='22023';end if;
  end loop;
  if not coalesce(rareroll_private.stage_number(w->'durability',.1,100),false) or not coalesce(rareroll_private.stage_number(w->'coins',.1,100),false) then raise exception 'Invalid world multiplier' using errcode='22023';end if;
  if w->'background' is distinct from 'null'::jsonb and (jsonb_typeof(w->'background') is distinct from 'string' or not rareroll_private.valid_art(w->>'background')) then raise exception 'World background unavailable' using errcode='22023';end if;
 end loop;
 if stages is not null then
  unlocks:=coalesce(stages->'packUnlocks','{}'::jsonb);
  for item in select value from jsonb_array_elements(stages->'ranges') loop points:=array_append(points,(item->>'from')::integer);end loop;
  for item in select value from jsonb_array_elements(stages->'overrides') loop n:=(item->>'stage')::integer;points:=array_append(points,n);if n<1000000 then points:=array_append(points,n+1);end if;end loop;
 else
  for p in select value from jsonb_array_elements(candidate->'packs') loop id:=p->>'id';unlocks:=unlocks||jsonb_build_object(id,case id when 'beginner' then 1 when 'basic' then 3 when 'advanced' then 6 when 'premium' then 10 when 'legendary' then 15 else 1 end);end loop;
  if not exists(select 1 from jsonb_array_elements(candidate->'packs') q where coalesce((q->>'spawnEnabled')::boolean,true) and coalesce((q->>'spawnWeight')::numeric,1)>0 and (unlocks->>(q->>'id'))::integer=1) then
   select value into p from jsonb_array_elements(candidate->'packs') q where coalesce((value->>'spawnEnabled')::boolean,true) and coalesce((value->>'spawnWeight')::numeric,1)>0 limit 1;unlocks:=unlocks||jsonb_build_object(p->>'id',1);
  end if;
 end if;
 for key,v in select * from jsonb_each(unlocks) loop points:=array_append(points,(v::text)::integer);end loop;
 for n in select distinct unnest(points) loop
  select value into w from jsonb_array_elements(d->'worlds') where (value->>'startStage')::integer<=n order by (value->>'startStage')::integer desc limit 1;
  select value into r from jsonb_array_elements(stages->'ranges') where n between (value->>'from')::integer and (value->>'to')::integer;
  select value into o from jsonb_array_elements(stages->'overrides') where (value->>'stage')::integer=n;
  eligible:=coalesce(o->'eligiblePacks',r->'eligiblePacks');weights:=coalesce(r->'spawnWeights','{}'::jsonb)||coalesce(o->'spawnWeights','{}'::jsonb);found:=false;
  for p in select value from jsonb_array_elements(candidate->'packs') loop
   id:=p->>'id';weight:=coalesce((weights->>id)::numeric,(p->>'spawnWeight')::numeric,case id when 'beginner' then 60 when 'basic' then 25 when 'advanced' then 10 when 'premium' then 4 else 1 end);
   if coalesce((p->>'spawnEnabled')::boolean,true) and coalesce((unlocks->>id)::integer,1)<=n and (eligible is null or eligible ? id) and weight>0 and w->'eligiblePacks' ? id and coalesce((w->'spawnWeights'->>id)::numeric,weight)>0 then found:=true;end if;
  end loop;
  if not found then raise exception 'World at stage % has no eligible free pack',n using errcode='22023';end if;
 end loop;
end;
$$;
create function rareroll_private.world_compatibility(candidate jsonb, previous jsonb)
returns void language plpgsql security invoker set search_path='' as $$
begin
 if previous ? 'worlds' and (not candidate ? 'worlds' or exists(select 1 from jsonb_array_elements(previous->'worlds'->'worlds') old_world where not exists(select 1 from jsonb_array_elements(candidate->'worlds'->'worlds') new_world where new_world->>'id'=old_world->>'id'))) then raise exception 'Published world IDs must remain' using errcode='22023';end if;
end;
$$;
revoke all on function rareroll_private.validate_worlds(jsonb),rareroll_private.world_compatibility(jsonb,jsonb) from public,anon,authenticated;

-- The three existing bodies must match the reviewed Phase 11 baseline.
do $migration$
declare definition text;
begin
 if (select md5(btrim(regexp_replace(replace(prosrc,chr(13),''),'^[ \t]+','','gn'),E' \t\n\r')) from pg_proc where oid='rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure) is distinct from '3d3cd3155a966e3f3d33ac076d5c4b0b' then raise exception 'Phase 11 validate_catalog(jsonb,jsonb) changed; repeat preflight review';end if;
 if (select md5(btrim(regexp_replace(replace(prosrc,chr(13),''),'^[ \t]+','','gn'),E' \t\n\r')) from pg_proc where oid='rareroll_private.release_catalog(integer,integer,integer)'::regprocedure) is distinct from '311e5c1f718ee474cb8bd868a9f9c525' then raise exception 'Phase 11 release_catalog(integer,integer,integer) changed; repeat preflight review';end if;
 if (select md5(btrim(regexp_replace(replace(prosrc,chr(13),''),'^[ \t]+','','gn'),E' \t\n\r')) from pg_proc where oid='rareroll_private.bind_release_assets()'::regprocedure) is distinct from '3a1d3520ff85bfb03a54e82df0b963e1' then raise exception 'Phase 11 bind_release_assets() changed; repeat preflight review';end if;
 select pg_get_functiondef('rareroll_private.validate_catalog(jsonb,jsonb)'::regprocedure) into definition;
 if position('perform rareroll_private.validate_prestige(candidate);' in definition)=0 then raise exception 'Missing prestige validation anchor';end if;
 execute replace(definition,'perform rareroll_private.validate_prestige(candidate);','perform rareroll_private.validate_prestige(candidate); perform rareroll_private.validate_worlds(candidate);');
 select pg_get_functiondef('rareroll_private.release_catalog(integer,integer,integer)'::regprocedure) into definition;
 if position('end into candidate;' in definition)=0 then raise exception 'Missing release projection anchor';end if;
 if position('if p_draft is not null then perform rareroll_private.upgrade_compatibility(candidate, previous); end if;' in definition)=0 then raise exception 'Missing publication compatibility anchor';end if;
 definition:=replace(definition,'if p_draft is not null then perform rareroll_private.upgrade_compatibility(candidate, previous); end if;','if p_draft is not null then perform rareroll_private.upgrade_compatibility(candidate, previous); perform rareroll_private.world_compatibility(candidate, previous); end if;');
 execute replace(definition,'end into candidate;',$projection$end || case when candidate ? 'worlds' then jsonb_build_object('worlds',candidate->'worlds') else '{}'::jsonb end into candidate;$projection$);
 select pg_get_functiondef('rareroll_private.bind_release_assets()'::regprocedure) into definition;
 if position('    return new;' in definition)=0 then raise exception 'Missing asset binding anchor';end if;
 execute replace(definition,'    return new;',$assets$    insert into rareroll_private.release_asset(version,asset_id)
    select distinct new.version,a.id from jsonb_array_elements(new.payload->'worlds'->'worlds') w
    join rareroll_private.asset a on w->>'background'='/art.php?id=' || a.id
    on conflict do nothing;
    return new;$assets$);
end;
$migration$;
commit;
