-- Cofnięcie pilota kont (BZ1). Fermy i zapisy zostają, znika tylko pilnowanie
-- właściciela. Supabase -> SQL Editor -> wklej -> Run.
drop trigger if exists saves_straznik on public.saves;
update public.saves set owner = null where owner is not null;
select 'KONTA PILOT: wylaczone' as wynik;
-- (15.3.6) lista ferm do przypisania z powrotem tylko 111111:
delete from public.konta_pilot where code = '*';
