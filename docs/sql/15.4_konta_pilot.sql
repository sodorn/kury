-- =============================================================================
-- KONTA GRACZY - PILOT (BZ1, właściciel 29.12.2026)
-- Wkleja się RAZ w Supabase -> SQL Editor -> New query -> Run.
-- Można uruchomić ponownie (wszystko "if not exists" / "or replace").
--
-- Co robi:
--  * saves.owner - konto (auth.users.id) właściciela wiersza; puste = jak dziś.
--  * Wiersz Z właścicielem zmienia tylko właściciel (albo klucz serwisowy:
--    automaty, kopie, odtwarzanie). Wiersze BEZ właściciela - bez zmian,
--    pozostałe fermy działają dokładnie jak przed tym skryptem.
--  * claim_farm(kod, pin) - zalogowany gracz przypisuje fermę do konta,
--    podając kod i PIN (serwer sam sprawdza PIN, najwyżej 5 prób na 15 min).
--    PILOT: tylko kody z tabeli konta_pilot (na start: 111111).
--  * my_farms() - kody ferm przypisanych do zalogowanego konta.
-- Wyłączenie / cofnięcie: docs/sql/15.4_konta_pilot_cofnij.sql
-- =============================================================================

create extension if not exists pgcrypto with schema extensions;

alter table public.saves add column if not exists owner uuid;
create index if not exists saves_owner_idx on public.saves (owner) where owner is not null;

-- Kody, które wolno przypisać do konta (pilot). Pełne włączenie = wpisać '*'.
create table if not exists public.konta_pilot (code text primary key);
alter table public.konta_pilot enable row level security;
insert into public.konta_pilot (code) values ('111111') on conflict do nothing;

-- Próby przypisania (limit zgadywania PIN-u).
create table if not exists public.konta_proby (
  uid uuid not null,
  code text not null,
  at timestamptz not null default now()
);
alter table public.konta_proby enable row level security;
create index if not exists konta_proby_uid_idx on public.konta_proby (uid, at);

-- Klucz serwisowy (automaty) i administrator bazy - zawsze wolno.
create or replace function public.konta_serwis() returns boolean
language sql stable as $$
  select current_user in ('service_role', 'postgres', 'supabase_admin')
$$;

-- Strażnik wierszy z właścicielem.
create or replace function public.saves_straznik() returns trigger
language plpgsql as $$
declare
  ja uuid := auth.uid();
  przypisanie boolean := coalesce(current_setting('kury.przypisanie', true), '') = '1';
begin
  if public.konta_serwis() then
    return coalesce(new, old);
  end if;
  if tg_op = 'INSERT' then
    if new.owner is not null and not przypisanie then
      raise exception 'KONTA: wlasciciela ustawia tylko claim_farm' using errcode = '42501';
    end if;
    return new;
  end if;
  if tg_op = 'DELETE' then
    if old.owner is not null and (ja is null or ja <> old.owner) then
      raise exception 'KONTA: to nie twoja ferma' using errcode = '42501';
    end if;
    return old;
  end if;
  -- UPDATE
  if old.owner is not null and (ja is null or ja <> old.owner) and not przypisanie then
    raise exception 'KONTA: to nie twoja ferma' using errcode = '42501';
  end if;
  if new.owner is distinct from old.owner and not przypisanie then
    raise exception 'KONTA: wlasciciela zmienia tylko claim_farm' using errcode = '42501';
  end if;
  return new;
end $$;

drop trigger if exists saves_straznik on public.saves;
create trigger saves_straznik before insert or update or delete on public.saves
  for each row execute function public.saves_straznik();

-- Przypisanie fermy do konta kodem + PIN-em.
-- Wynik (tekst): ok, juz_twoja, niezalogowany, pilot, brak_fermy, zajeta,
-- zly_pin, limit. Bez wyjatkow - zla proba PIN-u MUSI zostac zapisana
-- (wyjatek cofnalby zapis i limit by nie dzialal).
create or replace function public.claim_farm(p_code text, p_pin text) returns text
language plpgsql security definer set search_path = public, extensions as $$
declare
  ja uuid := auth.uid();
  wiersz record;
  pin jsonb;
  proby int;
begin
  if ja is null then return 'niezalogowany'; end if;
  if coalesce(p_code, '') !~ '^[0-9]{6}$' then return 'brak_fermy'; end if;
  if not exists (select 1 from konta_pilot where code in (p_code, '*')) then
    return 'pilot';
  end if;
  select count(*) into proby from konta_proby
    where uid = ja and at > now() - interval '15 minutes';
  if proby >= 5 then return 'limit'; end if;
  select player_id, owner into wiersz from saves where player_id = p_code for update;
  if not found then return 'brak_fermy'; end if;
  if wiersz.owner = ja then return 'juz_twoja'; end if;
  if wiersz.owner is not null then return 'zajeta'; end if;
  select payload into pin from saves where player_id = 'pin_' || p_code;
  if pin is not null and coalesce(pin->>'hash', '') <> '' then
    if encode(digest(coalesce(pin->>'salt', '') || ':' || coalesce(p_pin, ''), 'sha256'), 'hex')
        <> pin->>'hash' then
      insert into konta_proby (uid, code) values (ja, p_code);
      return 'zly_pin';
    end if;
  end if;
  perform set_config('kury.przypisanie', '1', true);
  update saves set owner = ja where player_id in (p_code, 'pin_' || p_code);
  perform set_config('kury.przypisanie', '', true);
  delete from konta_proby where uid = ja;
  return 'ok';
end $$;

create or replace function public.my_farms() returns setof text
language sql stable security definer set search_path = public as $$
  select player_id from saves
  where owner = auth.uid() and player_id ~ '^[0-9]{6}$'
  order by updated_at desc
$$;

revoke all on function public.claim_farm(text, text) from public, anon;
grant execute on function public.claim_farm(text, text) to authenticated;
revoke all on function public.my_farms() from public, anon;
grant execute on function public.my_farms() to authenticated;

-- Zalogowany gracz (rola authenticated) ma te same prawa do tabeli co gra
-- bez logowania (anon) - strażnik pilnuje cudzych ferm.
grant select, insert, update on public.saves to authenticated;
do $$
begin
  if not exists (select 1 from pg_policies where tablename = 'saves'
                 and policyname = 'konta: zalogowany czyta') then
    create policy "konta: zalogowany czyta" on public.saves for select to authenticated using (true);
    create policy "konta: zalogowany zapisuje" on public.saves for insert to authenticated with check (true);
    create policy "konta: zalogowany nadpisuje" on public.saves for update to authenticated using (true) with check (true);
  end if;
end $$;

select 'KONTA PILOT: gotowe' as wynik;
