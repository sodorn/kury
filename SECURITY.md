# SECURITY — bezpieczeństwo gry (BZ1)

Priorytet: P2. Robimy PO wydaniu 15.2.0 (plan w ZADANIA.md).
Przed zmianami w bazie: świeża kopia wszystkich ferm i gotowy SQL
cofający zmiany. Jeśli coś pójdzie źle, wracamy do stanu sprzed zmian
(gałąź `powrot-15.0.5` / ostatnie wydanie).

## Co jest dziś słabe

1. **Kopie ferm są w publicznym repo** (`kopie/`). Każdy może je pobrać,
   razem z kodami ferm.
2. **Kod fermy = hasło.** Kto zna 6 cyfr, może wczytać i nadpisać fermę.
   Klucz bazy w grze jest publiczny (musi być — gra działa w przeglądarce),
   a tabela `saves` pozwala każdemu czytać i pisać każdy wiersz.
3. **Przelewy i uroki sprawdza tylko gra nadawcy** (G3). Ktoś, kto umie
   wysłać zapytanie ręcznie, może przelać pieniądze, których nie ma, albo
   podpisać się cudzą fermą.
4. **Admin = ferma 000000.** Kto zna kod, ma panel admina.
5. **Zgłoszenia graczy (15.3.0, ZG1) są w publicznym repo** (`ZGLOSZENIA.md`,
   z kodami i nazwami ferm) i w tabeli `saves` (każdy może je czytać).
   Właściciel 21.12, 22:43: najprościej teraz, zabezpieczenie razem z BZ1
   (prywatne repo jak kopie). Czas gry od 15.3.0 jest z serwera (CZ1) -
   przestawienie zegara w telefonie nic nie daje.

## Plan (decyzje właściciela 2.12)

Logowanie: nazwa + hasło, bez e-maila (maile to D1, później).
Admin resetuje hasła graczy. Furtka awaryjna dla hasła admina.

- **Krok 0 — robi właściciel** (instrukcja niżej).
- **Krok 1 — kopie:** `kopia-farm.yml` i `przywroc-ferme.yml` piszą/czytają
  prywatne repo `sodorn/kury-kopie`. Istniejące kopie przenieść tam,
  katalog `kopie/` usunąć z repo. Usunięcie kopii z historii git
  (przepisanie historii, force push) — tylko po osobnej zgodzie.
- **Krok 2 — konta:** Supabase Auth. Nazwa gracza (a-z 0-9 _, 3–20 znaków)
  zamieniana w grze na techniczny e-mail `nazwa@<domena techniczna>`,
  żadne maile nie są wysyłane. Ekran startowy: Zaloguj / Załóż konto.
  Sesja zapamiętana w przeglądarce. Wylogowanie w Opcjach.
- **Krok 3 — baza:** tabela ferm z właścicielem (`owner_id`). Reguły RLS:
  fermę czyta i zapisuje tylko jej właściciel. Rozkazy (lis, zaraza,
  przelew, pasza, wiadomość) w osobnej tabeli: każdy zalogowany może
  dodać, czyta i kasuje tylko adresat. Ustawienia globalne i konkursy
  czyta każdy, zmienia tylko admin. Koniec dostępu po samym kodzie.
- **Krok 3a — G3, przelewy i uroki przez serwer:** funkcja w bazie
  w jednym kroku zdejmuje pieniądze nadawcy i tworzy przelew/urok;
  nadawcę bierze z zalogowanego konta, nie z tego, co przyśle gra.
  Tu też limity (np. dzienny limit przelewów, przerwa między urokami).
- **Krok 4 — przejęcie ferm:** po aktualizacji gra z zapamiętanym kodem
  prosi o założenie konta i przypisuje mu tę fermę (jeśli nikt jej nie
  przejął). Inne urządzenie: konto + jednorazowo kod fermy. Fermę 130090
  przejmuje kolega sam.
- **Krok 5 — admin:** rola admin w `app_metadata` konta (nadaje workflow).
  Panel admina tylko dla tej roli. Nowe: „Resetuj hasło gracza”.
- **Krok 6 — furtki awaryjne:** workflow `zresetuj-haslo.yml`, workflow
  `nadaj-admina.yml`, ręcznie w Supabase: Authentication → Users.
- **Krok 7 — testy** (logika + test z prawdziwą bazą przez workflow),
  release notes, dokumentacja.

Do ustalenia przed startem: osobne konto admina dla fermy 000000 czy rola
admin na koncie właściciela (ferma 666478).

## Krok 0 — instrukcja dla właściciela (klik po kliku)

Hasła, tokenu ani adresu bazy NIE wklejaj do czatu — tylko w GitHubie.

### 1. Prywatne repo na kopie

1. github.com, zaloguj się jako `sodorn`.
2. Prawy górny róg: **+** → **New repository**.
3. **Repository name:** `kury-kopie`.
4. Zaznacz **Private** (nie Public).
5. Zaznacz **Add a README file**.
6. **Create repository**.

### 2. Token `KOPIE_TOKEN`

1. Twoje zdjęcie (prawy górny róg) → **Settings**.
2. Na dole lewego menu: **Developer settings** → **Personal access tokens**
   → **Fine-grained tokens** → **Generate new token**.
3. **Token name:** `kury-kopie`. **Expiration:** najdłużej, np. 1 rok.
4. **Resource owner:** `sodorn`.
5. **Repository access:** **Only select repositories** → `kury-kopie`.
6. **Permissions** → **Repository permissions** → **Contents** →
   **Read and write**.
7. **Generate token**, skopiuj od razu (drugi raz go nie zobaczysz).
8. Repo **kury** → **Settings** → **Secrets and variables** → **Actions**.
9. **New repository secret** → Name `KOPIE_TOKEN`, Secret: token →
   **Add secret**.

### 3. Sekret `SUPABASE_DB_URL`

1. supabase.com → **Dashboard** → projekt gry.
2. Przycisk **Connect** na górze strony projektu.
3. Wybierz **Session pooler** (NIE „Direct connection” — GitHub Actions
   łączy się tylko przez IPv4, a Session pooler działa przez IPv4).
4. Skopiuj adres w postaci
   `postgresql://postgres.[PROJECT-REF]:[YOUR-PASSWORD]@[POOLER-HOST]:5432/postgres`.
5. Zamiast `[YOUR-PASSWORD]` wpisz hasło bazy (bez nawiasów).
6. Nie pamiętasz hasła: **Project Settings** → **Database** → reset hasła
   bazy. Gra tego hasła nie używa, reset jej nie zepsuje.
7. Repo **kury** → **Settings** → **Secrets and variables** → **Actions**
   → **New repository secret** → Name `SUPABASE_DB_URL`, Secret: pełny
   adres z hasłem → **Add secret**.

### 4. Logowanie bez potwierdzania maila

1. Supabase, lewe menu: **Authentication** → **Sign In / Providers** →
   **Email**.
2. **Confirm email**: wyłącz. **Save**.

Po kroku 0 napisz „gotowe” — Claude uruchomi workflow, który tylko
sprawdzi połączenie z nowym repo i bazą, bez żadnych zmian.
