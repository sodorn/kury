# Snapshoty ferm co godzinę — instrukcja krok po kroku

Co to daje: baza sama, co godzinę, kopiuje wszystkie fermy do osobnej
tabeli `saves_snapshots` i trzyma kopie z ostatnich 7 dni. Gdy ferma się
cofnie albo zepsuje, wybierasz kopię z wybranej godziny i ją przywracasz.

Jak to działa (w skrócie):
- `pg_cron` to zegar wbudowany w bazę — sam uruchamia zapytanie o zadanej
  porze, bez GitHuba i bez gry.
- Co godzinę uruchamia funkcję `snapshot_ferm()`: ona kopiuje całą tabelę
  `saves` do `saves_snapshots` i kasuje kopie starsze niż 7 dni.
- Gra kopii nie widzi (tabela ma włączone RLS bez żadnych reguł dostępu),
  widzisz je tylko Ty w panelu Supabase.
- Rozmiar: dziś cała tabela to ok. 130 KB, 24 × 7 kopii ≈ 22 MB. Darmowy
  plan ma 500 MB.

Sprawdzone przeze mnie na lokalnym PostgreSQL 16 z kopią ferm z 29.11:
tabela, funkcja, lista kopii, przywrócenie i kasowanie starych kopii.
NIE sprawdzone: sam `pg_cron` (lokalnie go nie ma) — dlatego krok 6.

## Jak wkleić zapytanie

1. Wejdź na https://supabase.com/dashboard i otwórz projekt gry.
2. Po lewej: **SQL Editor** → **New query**.
3. Wklej JEDEN krok, kliknij **Run** (albo Ctrl+Enter).
4. Na dole pojawi się wynik albo komunikat. Zielone „Success” = dobrze.
5. Następny krok wklejasz w to samo okno (zastąp poprzedni tekst).

Każdy krok można bezpiecznie uruchomić drugi raz.

## Krok 1 — włącz zegar w bazie (pg_cron)

```sql
-- Wlacza pg_cron - zegar wewnatrz bazy, ktory sam uruchamia zapytania.
create extension if not exists pg_cron with schema pg_catalog;
```

Oczekiwany wynik: „Success. No rows returned”.

BEZ linii `grant ...` z dokumentacji Supabase: Supabase nadaje te uprawnienia
sam (wewnetrzny automat), a ponowne `grant` na schemacie `cron` konczy sie
bledem `2BP01: dependent privileges exist` (29.11 u wlasciciela).

Sprawdzenie, czy zegar jest wlaczony:

```sql
select extname, extversion from pg_extension where extname = 'pg_cron';
```

Jeden wiersz `pg_cron` = krok 1 zrobiony.

## Krok 2 — tabela na kopie

```sql
-- Tabela na kopie. Jeden wiersz = jedna ferma w jednej chwili.
create table if not exists public.saves_snapshots (
  id          bigserial   primary key,
  taken_at    timestamptz not null default now(),
  player_id   text        not null,
  payload     jsonb       not null,
  updated_at  bigint      not null
);
create index if not exists saves_snapshots_farm_time
  on public.saves_snapshots (player_id, taken_at desc);
-- RLS wlaczone i ZERO polityk = gra (klucz publiczny) nie widzi kopii.
-- Widzisz je tylko Ty w panelu i zadanie cron (dziala jako wlasciciel bazy).
alter table public.saves_snapshots enable row level security;
```

Oczekiwany wynik: „Success. No rows returned”. Po lewej, w **Table
Editor**, pojawi się tabela `saves_snapshots` (na razie pusta).

## Krok 3 — funkcja robiąca kopię

```sql
-- Funkcja: kopiuje WSZYSTKIE wiersze z saves (fermy, rozkazy, ustawienia
-- gry) i kasuje kopie starsze niz 7 dni. Dzis cala tabela to ok. 130 KB,
-- czyli 24 x 7 kopii = ok. 22 MB (darmowy plan ma 500 MB).
create or replace function public.snapshot_ferm()
returns integer
language plpgsql
as $$
declare
  ile integer;
begin
  insert into public.saves_snapshots (player_id, payload, updated_at)
    select player_id, payload, updated_at from public.saves;
  get diagnostics ile = row_count;
  delete from public.saves_snapshots
    where taken_at < now() - interval '7 days';
  return ile;
end;
$$;
```

Oczekiwany wynik: „Success. No rows returned”.

## Krok 4 — pierwsza kopia ręcznie (próba)

```sql
-- Proba reczna: zwraca liczbe skopiowanych ferm (dzis ok. 28).
select public.snapshot_ferm();
```

Oczekiwany wynik: jedna liczba — ile ferm skopiowano (dziś ok. 28).
W Table Editor → `saves_snapshots` zobaczysz tyle samo wierszy.

## Krok 5 — uruchamiaj co godzinę

```sql
-- Zadanie co godzine, w 5. minucie (UTC).
select cron.schedule('snapshot-ferm-co-godzine', '5 * * * *',
                     $$select public.snapshot_ferm()$$);
```

Oczekiwany wynik: jedna liczba (numer zadania, np. 1). `5 * * * *` znaczy
„w 5. minucie każdej godziny” (czyli 14:05, 15:05, 16:05...).

## Krok 6 — sprawdzenie (po pierwszej pełnej godzinie)

```sql
-- Sprawdzenie (mozna w kazdej chwili).
select jobid, jobname, schedule, active from cron.job;

select status, return_message, start_time
  from cron.job_run_details order by start_time desc limit 5;

select taken_at, count(*) as fermy
  from public.saves_snapshots
  group by taken_at order by taken_at desc limit 10;
```

Oczekiwany wynik:
- pierwsze zapytanie: zadanie `snapshot-ferm-co-godzine`, `active = true`,
- drugie: wiersze ze `status = succeeded`,
- trzecie: co godzinę nowa grupa z liczbą ferm.

Jeśli w drugim zapytaniu jest `failed` — skopiuj `return_message` i daj mi.

## Awaria: przywrócenie fermy z kopii

Najpierw lista kopii jednej fermy (zmień kod `784697` na właściwy):

```sql
select id, taken_at,
       payload->>'farm_name'                     as nazwa,
       round((payload->>'money')::numeric)       as pieniadze,
       jsonb_array_length(payload->'chickens')   as kury,
       payload->>'coop_level'                    as kurnik,
       payload->>'days'                          as dni
  from public.saves_snapshots
  where player_id = '784697'
  order by taken_at desc
  limit 48;
```

Wybierz wiersz z dobrą godziną (pieniądze, kury, kurnik się zgadzają),
zapamiętaj jego `id`. Potem:

```sql
--    updated_at dostaje "teraz", wiec otwarta gra wykryje zmiane, wczyta
--    przywrocony stan i nie nadpisze go swoim.
update public.saves s
   set payload    = sn.payload,
       updated_at = extract(epoch from now())::bigint
  from public.saves_snapshots sn
 where sn.id = 0                -- <- tu id kopii
   and s.player_id = sn.player_id;
```

Wpisz to `id` zamiast `0` w linii `where sn.id = 0`. Wynik: „Success. 1 row
affected”. Gra gracza w ciągu kilku sekund wykryje zmianę, wczyta
przywrócony stan i pokaże komunikat.

Uwaga: przywrócenie zastępuje CAŁY stan fermy stanem z kopii (wszystko, co
gracz zrobił po tej godzinie, przepada).

## Wyłączenie

```sql
select cron.unschedule('snapshot-ferm-co-godzine');
```

Źródła: supabase.com/docs/guides/cron, supabase.com/docs/guides/database/extensions/pgcron
