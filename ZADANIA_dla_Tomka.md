# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [ ] Konta dla wszystkich - rola admina (kroki 1-2 ZROBIONE 30.12 ok. 12:00, zostały 3 i 4; fermę admina 000000 dodajesz w oknie konta: „Dodaj fermę do konta” → kod 000000 + PIN → „Przypisz fermę”)

1. Supabase -> SQL Editor (trzecia ikonka „>_” w lewym pasku) -> New query.
2. Otwórz https://raw.githubusercontent.com/sodorn/kury/main/docs/sql/15.4_konta_wszyscy.sql
   -> Ctrl+A, Ctrl+C -> wklej w zapytanie -> Run. Na dole:
   „KONTA DLA WSZYSTKICH: gotowe”.
3. W grze załóż SWOJE konto (to, którym będziesz grał i adminował) i przypisz
   do niego swoje fermy (666478, 000000 - kod + PIN).
4. W SQL Editor w nowym zapytaniu wpisz (zamiast twoja_nazwa - nazwa gracza
   z kroku 3) i Run:
       select public.nadaj_admina('twoja_nazwa');
   Ma się pokazać „ADMIN: twoja_nazwa”. Od tej chwili panel admina może
   zmieniać także fermy przypisane do kont innych graczy.

