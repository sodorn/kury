# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [ ] Uruchom pilota kont (fermę 111111) - 2 kroki w Supabase (5 minut)

Gra z kontami jest już wdrożona (15.3.5), ale baza jeszcze nie: Claude nie
ma dostępu do bazy (sekretu SUPABASE_DB_URL nie ma w repo), a w Supabase
jest WŁĄCZONE „Confirm email” (sprawdzone 29.12, 22:10).
NIE zakładaj konta, zanim zrobisz krok 1 - inaczej Supabase wyśle maila
na nieistniejący adres.
1. Supabase -> projekt -> Authentication -> Sign In / Providers -> Email
   -> wyłącz „Confirm email” -> Save. (Jeśli wygląda inaczej - zrzut
   ekranu do Claude'a.)
2. Supabase -> SQL Editor -> New query -> wklej CAŁĄ zawartość pliku
   docs/sql/15.4_konta_pilot.sql (repo kury, gałąź main) -> Run ->
   na dole „KONTA PILOT: gotowe”.
3. Napisz Claude'owi „baza gotowa” - sprawdzi workflowem „Konta - SQL
   i sprawdzenie” (tryb sprawdz) i poprowadzi test na 111111.
