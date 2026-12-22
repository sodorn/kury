-- 15.2.1: JEDNO wklejenie w Supabase -> SQL Editor -> New query -> Run.
-- 1) Kopie ferm co 15 minut, tylko fermy, ktore sie zmienily (BK1).
-- 2) Wyniki konkursow pieknosci liczone przez baze co 5 minut (KW2 A).
-- Mozna wkleic wiele razy - nic sie nie zdubluje.

-- === 1. KOPIE ===============================================================
create index if not exists saves_snapshots_farm_saved
  on public.saves_snapshots (player_id, updated_at);

create or replace function public.snapshot_ferm()
returns integer
language plpgsql
as $$
declare
  ile integer;
begin
  -- Tylko wiersze, ktorych dokladnie tej wersji (updated_at) jeszcze nie ma.
  insert into public.saves_snapshots (player_id, payload, updated_at)
    select s.player_id, s.payload, s.updated_at
      from public.saves s
     where not exists (select 1 from public.saves_snapshots sn
                        where sn.player_id = s.player_id
                          and sn.updated_at = s.updated_at);
  get diagnostics ile = row_count;
  -- Starsze niz 7 dni kasujemy, ale NAJNOWSZA kopia fermy zostaje zawsze.
  delete from public.saves_snapshots sn
   where sn.taken_at < now() - interval '7 days'
     and exists (select 1 from public.saves_snapshots n
                  where n.player_id = sn.player_id
                    and n.taken_at > sn.taken_at);
  return ile;
end;
$$;

select cron.unschedule(jobid) from cron.job
 where jobname in ('snapshot-ferm-co-godzine', 'snapshot-ferm-co-15-min');
select cron.schedule('snapshot-ferm-co-15-min', '*/15 * * * *',
                     $$select public.snapshot_ferm()$$);

-- === 2. WYNIKI KONKURSOW ====================================================
-- Ten sam ranking co w grze (ContestRules.rank) i w tools/konkurs_wyniki.py:
-- uroda (bird.t[1]) malejaco, remis md5('<id konkursu>:<kod fermy>') rosnaco.
-- Rozstrzyga konkursy "ogloszony", ktorych koniec minal >= 2 minuty temu.
create or replace function public.rozstrzygnij_konkursy()
returns integer
language plpgsql
as $$
declare
  p      jsonb;
  lista  jsonb;
  c      jsonb;
  wyniki jsonb;
  i      integer;
  ile    integer := 0;
  teraz  double precision := extract(epoch from now());
begin
  select payload into p from public.saves
   where player_id = 'konkursy' for update;
  if p is null then
    return 0;
  end if;
  lista := coalesce(p->'lista', '[]'::jsonb);
  for i in 0 .. jsonb_array_length(lista) - 1 loop
    c := lista->i;
    if c->>'status' = 'ogloszony'
       and (c->>'koniec')::double precision + 120 <= teraz then
      select coalesce(jsonb_agg(jsonb_build_object(
               'p', x.p, 'f', x.f, 'id', x.id, 'u', x.u, 'm', x.m) order by x.m),
             '[]'::jsonb)
        into wyniki
        from (select s.player_id as p,
                     coalesce(s.payload->>'farm_name', '') as f,  -- 15.3.0 (KW3): bez kodu
                     coalesce((s.payload->'contest_entry'->'bird'->>'id')::numeric::int, 0) as id,
                     coalesce((s.payload->'contest_entry'->'bird'->'t'->>1)::numeric::int, 1) as u,
                     row_number() over (
                       order by coalesce((s.payload->'contest_entry'->'bird'->'t'->>1)::numeric::int, 1) desc,
                                md5((c->>'id') || ':' || s.player_id) collate "C") as m
                from public.saves s
               where s.payload->'contest_entry'->>'c' = c->>'id'
                 and jsonb_typeof(s.payload->'contest_entry'->'bird') = 'object') x;
      c := c || jsonb_build_object('wyniki', wyniki, 'status', 'rozstrzygniety',
                                   'rozstrzygnieto', teraz);
      lista := jsonb_set(lista, array[i::text], c);
      ile := ile + 1;
    end if;
  end loop;
  if ile > 0 then
    update public.saves
       set payload = p || jsonb_build_object('lista', lista, 'zapisano', teraz),
           updated_at = teraz::bigint
     where player_id = 'konkursy';
  end if;
  return ile;
end;
$$;

select cron.unschedule(jobid) from cron.job
 where jobname = 'konkursy-wyniki-co-5-min';
select cron.schedule('konkursy-wyniki-co-5-min', '*/5 * * * *',
                     $$select public.rozstrzygnij_konkursy()$$);

-- === SPRAWDZENIE ============================================================
select jobname, schedule, active from cron.job order by jobname;
