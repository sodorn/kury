-- =============================================================================
-- KONTA GRACZY - DLA WSZYSTKICH (15.3.6, właściciel 30.12.2026)
-- Wkleja się RAZ w Supabase -> SQL Editor -> New query -> Run, PO skrypcie
-- 15.4_konta_pilot.sql (który już jest w bazie). Można uruchomić ponownie.
--
-- Co robi:
--  * każdą fermę wolno przypisać do konta (kod + PIN), nie tylko 111111;
--  * rola ADMINA na koncie: admin (panel admina w grze) może zmieniać
--    każdą fermę, także przypisaną do czyjegoś konta;
--  * nadaj_admina('nazwa_gracza') - nadaje rolę admina kontu o tej nazwie.
-- Po założeniu swojego konta w grze właściciel uruchamia JEDEN raz:
--     select public.nadaj_admina('twoja_nazwa_gracza');
-- =============================================================================

insert into public.konta_pilot (code) values ('*') on conflict do nothing;

create table if not exists public.konta_admini (uid uuid primary key);
alter table public.konta_admini enable row level security;

create or replace function public.konta_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from konta_admini where uid = auth.uid())
$$;

-- Strażnik: jak w pilocie + admin wolno wszystko.
create or replace function public.saves_straznik() returns trigger
language plpgsql as $$
declare
  ja uuid := auth.uid();
  przypisanie boolean := coalesce(current_setting('kury.przypisanie', true), '') = '1';
begin
  if public.konta_serwis() or public.konta_admin() then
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
  if old.owner is not null and (ja is null or ja <> old.owner) and not przypisanie then
    raise exception 'KONTA: to nie twoja ferma' using errcode = '42501';
  end if;
  if new.owner is distinct from old.owner and not przypisanie then
    raise exception 'KONTA: wlasciciela zmienia tylko claim_farm' using errcode = '42501';
  end if;
  return new;
end $$;

-- Nadanie roli admina kontu o podanej nazwie gracza (uruchamia właściciel
-- w SQL Editor; z gry nie da się tego wywołać).
create or replace function public.nadaj_admina(p_login text) returns text
language plpgsql security definer set search_path = public, auth as $$
declare
  u uuid;
begin
  select id into u from auth.users
    where lower(email) like lower(p_login) || '@%' order by created_at limit 1;
  if u is null then return 'BRAK KONTA: ' || p_login; end if;
  insert into konta_admini (uid) values (u) on conflict do nothing;
  return 'ADMIN: ' || p_login;
end $$;
revoke all on function public.nadaj_admina(text) from public, anon, authenticated;
-- konta_admin() wola strażnik przy KAŻDYM zapisie (także gry bez logowania
-- i automatów) - musi być dostępna dla wszystkich ról (dla nich zwraca false).
grant execute on function public.konta_admin() to anon, authenticated, service_role;

select 'KONTA DLA WSZYSTKICH: gotowe' as wynik;
