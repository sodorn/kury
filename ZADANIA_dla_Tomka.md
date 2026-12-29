# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [ ] Kiedy zechcesz włączyć pilota kont (fermę 111111) - 2 kroki w Supabase

Nic pilnego. Szczegóły: BEZPIECZENSTWO.md, punkt 6.8.
1. Supabase -> Authentication -> wyłącz „Confirm email”.
2. Supabase -> SQL Editor -> New query -> wklej całą zawartość pliku
   docs/sql/15.4_konta_pilot.sql (z gałęzi konta-pilot) -> Run ->
   ma się pokazać „KONTA PILOT: gotowe”.
Potem napisz Claude'owi - zrobi wdrożenie (merge do main) i test.
