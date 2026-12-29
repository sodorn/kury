# BEZPIECZEŃSTWO — co masz zrobić dziś wieczorem (instrukcja krok po kroku)

Ten plik jest dla Ciebie (Tomek). Czytasz od góry do dołu i robisz po kolei.
Szczegóły techniczne planu są w `SECURITY.md` — tam nie musisz zaglądać.

Cała Twoja robota zajmie ok. 15–20 minut. Resztę robię ja (Claude).

---

## Najważniejsza zasada

**Żadnego hasła, tokenu ani adresu bazy NIE wklejasz do czatu ze mną.**
Wklejasz je TYLKO w GitHubie, w miejscu „Secrets” (opisane niżej).
Ja ich nie potrzebuję widzieć — workflowy na GitHubie same je odczytają.

---

## 0. Codzienna kopia CAŁEJ bazy (działa od 22.12 — nic nie musisz robić)

- Workflow **„Kopia calej bazy”** codziennie ok. 03:23 (czas polski) robi kopię
  wszystkich tabel bazy: wszystkie fermy, ustawienia gry, konkursy, rozkazy,
  wiadomości, zgłoszenia i kopie co 15 minut (`saves` + `saves_snapshots`).
- Kopia jest **zaszyfrowana** (AES-256). Hasło = klucz serwisowy Supabase
  (sekret `SUPABASE_SERVICE_KEY`). Bez niego pliku nie da się otworzyć, więc
  może leżeć w publicznym repo.
- Gdzie: gałąź **`kopie-bazy`** w repo (30 ostatnich dni) oraz Actions →
  „Kopia calej bazy” → przebieg → Artifacts (90 dni).
- Ręcznie: Actions → „Kopia calej bazy” → **Run workflow**.
- Pierwsza kopia: 22.12, 19:50 (~9 MB po zaszyfrowaniu, 64 MB danych).

**Ważne:** jeśli kiedyś zmienisz (zresetujesz) klucz serwisowy Supabase,
STARE kopie otwiera się STARYM kluczem. Przed zmianą zapisz stary klucz
w menedżerze haseł.

Jak otworzyć kopię (tylko gdyby trzeba było odtwarzać bazę — zwykle robię to ja
workflowem):
1. Pobierz plik `kopia-....tar.gz.enc` z prywatnego repo `kury-backups`
   (gałąź `dzienne` albo `godzinowe`).
2. W terminalu (Linux / Mac / Git Bash na Windows):
   `openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in kopia-RRRR-MM-DD.tar.gz.enc -out kopia.tar.gz`
   — zapyta o hasło: wklej klucz serwisowy Supabase.
3. `tar -xzf kopia.tar.gz` → plik `baza.json` (wszystkie tabele).

Odtworzenie JEDNEJ fermy z tej kopii bez terminala (od 15.3.1):
Actions → **„Odtworz z kopii bazy”** → Run workflow → kod fermy, dzień kopii
(puste = najnowsza), najpierw **tylko_pokaz = true** (pokazuje, co jest
w kopii i co teraz w bazie), potem to samo z **tylko_pokaz = false**.
Do ćwiczeń: ferma testowa **111111**, PIN **0000**.

Od 15.3.2 (23.12) wszystkie kopie leżą w PRYWATNYM repo `kury-backups`:
co godzinę kopia ferm (od 15.3.4 naprawdę co godzinę, trzymane 30 dni),
codziennie cała baza (90 dni), a stare
kopie z folderu `kopie/` w `archiwum/kopie/`. Folder `kopie/` i gałąź
`kopie-bazy` zniknęły z publicznego repo (w historii publicznego repo stare
kopie nadal są - wymazanie historii tylko za osobną zgodą właściciela).

---

## 0a. Spis sekretów i kluczy (co trzeba kiedyś odnawiać)

- `KOPIE_TOKEN` (repo kury → Settings → Secrets → Actions) — token GitHub do
  prywatnego repo `kury-backups`. **Wygasa 22.01.2027.** Przypomnienie
  (zadanie zaplanowane „UPDATE KURY-BACKUP TOKEN”) przyjdzie 08.01.2027.
  Najlepiej przy odnowieniu ustawić ważność na rok.
- `SUPABASE_SERVICE_KEY` — klucz serwisowy Supabase (pełny dostęp do bazy,
  hasło zaszyfrowanych kopii). Nie wygasa sam; zmieniać tylko po wycieku.
- `SUPBASE_SERVICE_KEY` (z literówką) — stary duplikat, żaden automat go nie
  używa. Można usunąć koszem.
- Klucz publikowalny w grze (`data/backend.json`) — nie wygasa, nie jest
  tajny (musi być w grze).
- `GITHUB_TOKEN` — dawany automatom przez GitHub sam, nic nie trzeba robić.
- `SUPABASE_DB_URL` — jeszcze nie ma; będzie potrzebny przy kontach graczy.

Procedury wymiany: DOKUMENTACJA_TECHNICZNA.md, rozdział 13.

---

## 1. Po co to wszystko (w 4 zdaniach)

1. Dziś każdy, kto zna 6 cyfr kodu fermy, może ją wczytać i nadpisać.
2. Baza pozwala każdemu czytać i zmieniać każdą fermę (klucz w grze jest publiczny — musi być, bo gra działa w przeglądarce).
3. Kopie ferm i zgłoszenia graczy leżą w publicznym repo — każdy może je pobrać.
4. Po zmianach: gracz ma konto (nazwa + hasło), swoją fermę zmienia tylko on, kopie leżą w prywatnym repo, a przelewy sprawdza serwer, nie telefon gracza.

---

## 2. Co robisz TY (4 zadania)

Odhaczaj po kolei. Jeśli coś już kiedyś zrobiłeś — sprawdź, czy jest, i idź dalej.

### Zadanie A — prywatne repo na kopie ferm (3 minuty)

1. Wejdź na **github.com** i zaloguj się jako `sodorn`.
2. Prawy górny róg: kliknij **+** (plusik) → **New repository**.
3. W polu **Repository name** wpisz: `kury-kopie`
4. Zaznacz kropkę **Private** (NIE „Public”).
5. Zaznacz kwadracik **Add a README file**.
6. Kliknij zielony przycisk **Create repository**.

Sprawdzenie: na stronie nowego repo, obok nazwy, ma być napis **Private**.

Jeśli repo `kury-kopie` już istnieje — sprawdź tylko, czy jest **Private**, i idź do zadania B.

### Zadanie B — klucz dostępu do tego repo, sekret `KOPIE_TOKEN` (5 minut)

1. Kliknij swoje zdjęcie (prawy górny róg GitHuba) → **Settings**.
2. Lewe menu, na samym dole: **Developer settings**.
3. **Personal access tokens** → **Fine-grained tokens** → **Generate new token**.
4. **Token name:** `kury-kopie`
5. **Expiration:** wybierz najdłuższy okres (np. 1 rok albo „Custom” na rok).
6. **Resource owner:** `sodorn`
7. **Repository access:** zaznacz **Only select repositories** → z listy wybierz `kury-kopie`.
8. Niżej **Permissions** → **Repository permissions** → znajdź **Contents** → ustaw **Read and write**.
9. Na dole kliknij **Generate token**.
10. Pokaże się długi tekst zaczynający się od `github_pat_...` — kliknij ikonkę kopiowania. **Drugi raz go nie zobaczysz**, więc nie zamykaj strony, dopóki nie zrobisz kroków 11–15.
11. Otwórz repo gry: **github.com/sodorn/kury**.
12. **Settings** (zakładka na górze repo, z zębatką).
13. Lewe menu: **Secrets and variables** → **Actions**.
14. Zielony przycisk **New repository secret**.
15. **Name:** `KOPIE_TOKEN` (dokładnie tak, wielkimi literami), **Secret:** wklej skopiowany token → **Add secret**.

Sprawdzenie: na liście „Repository secrets” widać `KOPIE_TOKEN`.

### Zadanie C — adres bazy z hasłem, sekret `SUPABASE_DB_URL` (5 minut)

To potrzebne, żebym mógł zmieniać zasady w bazie (RLS) przez workflow, bez wklejania czegokolwiek do czatu.

1. Wejdź na **supabase.com** → **Dashboard** → kliknij projekt gry.
2. Na górze strony projektu kliknij przycisk **Connect**.
3. Wybierz **Session pooler** (NIE „Direct connection” — GitHub łączy się tylko przez IPv4, a Session pooler to obsługuje).
4. Skopiuj adres. Wygląda tak:
   `postgresql://postgres.XXXXX:[YOUR-PASSWORD]@aws-0-....pooler.supabase.com:5432/postgres`
5. Wklej go np. do notatnika i zamień `[YOUR-PASSWORD]` (razem z nawiasami kwadratowymi) na hasło bazy.
   - Nie pamiętasz hasła? W Supabase: **Project Settings** → **Database** → **Reset database password**. Ustaw nowe, zapisz sobie. Gra tego hasła nie używa — reset jej NIE zepsuje.
6. Repo **sodorn/kury** → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**.
7. **Name:** `SUPABASE_DB_URL`, **Secret:** cały adres z hasłem → **Add secret**.
8. Skasuj adres z notatnika.

Sprawdzenie: na liście sekretów widać `SUPABASE_DB_URL` (obok `SUPABASE_SERVICE_KEY` i `KOPIE_TOKEN`).

Jeśli `SUPABASE_DB_URL` już jest na liście — nic nie rób, idź dalej.

### Zadanie D — logowanie bez potwierdzania maila (1 minuta)

Konta graczy będą bez e-maila (nazwa + hasło), więc Supabase nie może wymagać potwierdzenia maila.

1. Supabase → projekt gry → lewe menu **Authentication**.
2. **Sign In / Providers** → kliknij **Email**.
3. Przełącznik **Confirm email** → **wyłącz**.
4. Kliknij **Save**.

### Na koniec

Napisz mi w czacie jedno słowo: **gotowe** (i ewentualnie, które zadanie się nie udało).
Jeśli w aplikacji wyskoczy prośba o zgodę na dostęp do repo `kury-kopie` — zatwierdź.

---

## 3. Co robię JA po Twoim „gotowe”

Każdy krok osobno, z kopią wszystkich ferm przed zmianą i gotową drogą powrotu.

1. **Sprawdzenie** — workflow, który tylko łączy się z nowym repo i z bazą. Niczego nie zmienia. Dostaniesz wynik: działa / nie działa.
2. **Kopie do prywatnego repo** — kopie ferm (co 15 min) i przywracanie ferm zaczną używać `kury-kopie`. Stare kopie przeniosę. Folder `kopie/` zniknie z publicznego repo. Tak samo `ZGLOSZENIA.md` przeniosę do prywatnego repo.
   - Wymazanie starych kopii z HISTORII publicznego repo robię tylko po Twojej osobnej zgodzie (to przepisanie historii).
3. **Konta graczy** — ekran startowy „Zaloguj / Załóż konto” (nazwa + hasło). Przy pierwszym wejściu po aktualizacji gra poprosi o założenie konta i przypisze do niego fermę z tego telefonu.
4. **Zasady w bazie** — fermę czyta i zmienia tylko jej właściciel. Ustawienia gry i konkursy zmienia tylko admin. Wiadomości, przelewy i uroki — każdy może wysłać, czyta tylko adresat.
5. **Przelewy i uroki przez serwer** — serwer sam zdejmuje pieniądze nadawcy, więc nie da się przelać pieniędzy, których się nie ma.
6. **Admin** — panel admina tylko dla konta z rolą admina (nie dla każdego, kto zna 000000). Nowy przycisk „Resetuj hasło gracza”.
7. **Furtki awaryjne** — workflowy „Zresetuj hasło” i „Nadaj admina”, gdyby ktoś (także Ty) stracił dostęp.

Wdrożenie zawsze z przerwą techniczną (czas stoi, wejście zablokowane), jak przy każdym wydaniu.

---

## 4. Co musisz zdecydować (zanim zacznę krok 3)

- Panel admina: osobne konto admina dla fermy 000000, czy rola admina na Twoim koncie (ferma 666478)?
- Ferma kolegi 130090: kolega sam zakłada konto i przejmuje fermę swoim kodem (tak było ustalone) — potwierdź.

---

## 5. Gdyby coś poszło źle

- Każda zmiana w bazie ma gotowy plik cofający (w `docs/sql/`), uruchamiany workflowem.
- Fermę z kopii przywraca workflow „Przywroc ferme” (jak przy 564321).
- Najgorszy przypadek: wracamy do ostatniego działającego wydania gry.

---

## 6. NOTATKI I PLAN (22.12, wieczór) — kopie, odtwarzanie, konta

Tu zbieramy zagadnienia, problemy i pomysły. Czytasz na spokojnie, potem
razem decydujemy. Nic z tego nie jest jeszcze robione (poza tym, co
oznaczone „DZIAŁA”).

### 6.1. Supabase — co naprawdę grozi (sprawdzone w dokumentacji)

- Darmowy plan Supabase **usypia (pauzuje)** projekt po **7 dniach** małej
  aktywności — nie po 1 dniu i **nie kasuje** danych. Uśpiony projekt można
  obudzić przyciskiem „Resume project” w panelu Supabase — przez 90 dni
  (część stron dokumentacji podaje nawet rok). Dopiero potem dane z panelu
  już nie wrócą.
- U nas usypianie praktycznie nie grozi: gracze grają codziennie, a workflow
  „Utrzymaj baze Supabase przy zyciu” DZIAŁA i codziennie pyta bazę.
- **Największe ryzyko jest inne:** darmowy plan **nie ma żadnych kopii
  zapasowych** po stronie Supabase. Jeśli ktoś skasuje albo popsuje dane
  (włamanie, błąd w grze, błąd mój), Supabase sam ich nie odtworzy.
  Dlatego własne kopie są obowiązkowe — tu masz rację w 100%.
- Plan płatny (Pro, 25 USD/mies.) ma codzienne kopie z 7 dni i nigdy nie
  usypia. Na razie niepotrzebny — nasze kopie robią to samo za darmo.

### 6.2. Kopie — trzy warstwy (proponuję tak)

1. **Kopie co 15 minut W BAZIE** (tabela `saves_snapshots`) — DZIAŁA.
   Szybkie cofnięcie JEDNEJ fermy (np. 564321). Ale leżą w tej samej bazie,
   więc przy włamaniu / skasowaniu bazy znikną razem z nią.
2. **Codzienna pełna kopia POZA bazą** (GitHub, zaszyfrowana, 30 dni na
   gałęzi + 90 dni w Actions) — DZIAŁA od 22.12. To jest „ratunek przy
   katastrofie”.
3. **Po zabezpieczeniach (BZ1):** kopie lądują w PRYWATNYM repo
   `kury-kopie` (dalej szyfrowane — podwójna ochrona):
   - **co godzinę** sama tabela fermy (`saves`, mała — kilka MB),
     trzymamy 48 godzin → przy katastrofie tracimy najwyżej godzinę gry;
   - **codziennie** cała baza (z kopiami co 15 min), trzymamy 30 dni.

Twój pomysł „druga prywatna baza / prywatna tabela w Supabase co 15 min”:
- prywatna TABELA w tej samej bazie — nie chroni przed utratą całego
  projektu (to samo miejsce, ten sam klucz);
- DRUGI projekt Supabase (darmowy plan pozwala na 2) — chroni lepiej, ale
  to druga baza do pilnowania (też usypia, też trzeba ją zabezpieczyć).
- Moim zdaniem prościej i pewniej: kopia co godzinę do prywatnego repo
  (pkt 3). Co 15 minut do GitHuba to faktycznie przesada.

### 6.3. Test odtwarzania (disaster recovery) — ferma bota 111111

Kopia, której nikt nie odtworzył, to tylko nadzieja. Plan testu (zadanie
DR1, przy najbliższym wdrożeniu):
1. Tworzę fermę **111111** („ferma bota” — później zrobimy z niej
   prawdziwego bota testowego; 000000 zostaje dla admina).
2. Na fermie 111111 coś się dzieje (ja albo Ty: kupno kur, wyhodowanie
   pary, rozbudowa). Zapisuję, jak wyglądała (pieniądze, ptaki, cechy).
3. Robię kopię „Kopia calej bazy” (ręcznie).
4. Psuję fermę 111111 (np. kasuję ptaki).
5. Na Twoje hasło odtwarzam fermę z codziennej kopii (nowy workflow
   „Odtworz z kopii bazy”: odszyfrowanie → wybór fermy → zapis).
6. Porównuję: ma być dokładnie tak jak w kroku 2. Wynik dostajesz w czacie.
7. Potem raz w miesiącu taki test automatycznie (wynik w dzienniku).
Do zbudowania przy okazji: odtworzenie CAŁEJ bazy (do tego samego albo
do nowego projektu Supabase), z instrukcją krok po kroku.

### 6.4. Konta graczy zamiast kodu fermy i PIN-u

Dziś: kod fermy (6 cyfr) + PIN (4 cyfry). Słabe, bo:
- PIN ma tylko 10 000 możliwości, a baza nie blokuje zgadywania;
- kod fermy jest widoczny w różnych miejscach (lista ferm admina, kopie);
- i tak każdy, kto zna klucz z gry, może zmienić każdy wiersz w bazie
  (dziś to największa dziura — PIN tego nie zatrzyma).

DECYZJA WŁAŚCICIELA (29.12, 02:43): **własne konta gry, BEZ logowania przez
Google ani żadnej innej zewnętrznej firmy.** („Nie chcę żadnego zewnętrznego
uwierzytelniania. Chcę mieć własne konto.”)
1. **Nazwa gracza + hasło** — jedyny sposób logowania. Hasło co najmniej 8
   znaków. Konta trzyma nasza baza (moduł kont Supabase — ten sam projekt,
   w którym są fermy; żadnego Google, Facebooka itp.). Hasła są zapisane
   tylko jako skrót (nikt ich nie zobaczy, nawet admin), a baza ogranicza
   liczbę prób logowania.
   Bez e-maila na start (techniczny adres w tle, nic nie jest wysyłane).
2. (dawny punkt „Logowanie przez Google” — ODRZUCONE 29.12.)
3. **Reset hasła:** na start jak dziś — nie ma automatu; admin resetuje
   hasło z panelu (albo workflowem). E-mail z linkiem — później, jeśli będzie trzeba (D1).
4. **Baza:** każda ferma ma właściciela (konto). Zasady w bazie (RLS):
   fermę czyta i zmienia tylko właściciel; ustawienia gry i konkursy zmienia
   tylko admin; przelewy, uroki i wiadomości przez funkcję na serwerze
   (serwer sprawdza nadawcę i pieniądze). Klucz w grze przestaje dawać
   dostęp do cudzych ferm — to zamyka największą dziurę.
5. **Admin:** rola admina przypisana do konta (Twojego), nie do kodu 000000.

Jak spiąć istniejące fermy z kontami (bez utraty czyichkolwiek postępów):
- Po aktualizacji gra z zapamiętaną fermą na telefonie mówi: „Załóż konto
  albo zaloguj się, żeby zabezpieczyć fermę X” → po zalogowaniu ferma jest
  przypisana do konta. Raz i na zawsze.
- Inny telefon / komputer: logujesz się na konto → ferma jest od razu.
- Ferma, której nikt jeszcze nie przypisał: można ją przejąć kodem + PIN-em
  przez okres przejściowy (np. 60 dni). Potem tylko przez admina.
- Jeden gracz może mieć kilka ferm na jednym koncie (jak dziś na telefonie).
- Ferma 130090 (kolega): kolega sam przypisuje ją do swojego konta.

Kolejność prac (żeby niczego potem nie odkręcać):
1. Kopie do prywatnego repo + test odtwarzania (DR1) — najpierw pewność,
   że w razie wpadki wszystko wraca.
2. Konta (nazwa + hasło, własne) i przypisywanie ferm — przez jakiś czas
   działa i stare logowanie kodem, i nowe kontem.
3. Zasady w bazie (RLS) + przelewy przez serwer — dopiero gdy wszyscy
   aktywni gracze mają konta. To jest moment, od którego baza jest
   naprawdę zabezpieczona.
4. Wyłączenie logowania samym kodem + PIN-em.

### 6.5. Decyzje i rekomendacje (23.12, 00:58)

- **Kopie co godzinę → PRYWATNE REPO `kury-kopie` (rekomendacja Claude).**
  Dlaczego nie drugi projekt Supabase: to ta sama firma i to samo konto
  (awaria / blokada konta Supabase zabiera oba), drugi projekt też usypia,
  trzeba go osobno zabezpieczać i pilnować. Prywatne repo jest u innej firmy
  (GitHub), darmowe, ma historię zmian, a workflowy już tam piszą.
  Robimy w NASTĘPNYM wdrożeniu po 15.4.0 (właściciel: „w następnym już
  musimy”).
- **Okres przejściowy na przejęcie ferm kodem + PIN-em: 90 dni** (właściciel).
- **Konta: JEDNO konto na gracza, na koncie WIELE ferm** (właściciel,
  Claude się zgadza). Gracz loguje się raz, widzi listę swoich ferm, może
  założyć nową fermę albo przełączyć się na inną — wszystko w ramach konta.
  Kod fermy zostaje tylko jako numer fermy (np. do przelewów), przestaje
  być hasłem.
- **Admin:** rola admina na koncie właściciela (wtedy ferma 000000 to po
  prostu jedna z jego ferm, a panel admina działa przy każdej jego fermie).
  Do potwierdzenia przy pracach nad kontami - nie trzeba decydować teraz.
- **Logowanie: WŁASNE konta (nazwa + hasło), BEZ Google** (właściciel 29.12,
  02:43). Nie w 15.3.4 - osobny, następny etap (BZ1).

### 6.6. Jak to wdrożyć - konta (pomysł właściciela 29.12, 20:15)

Pomysł właściciela: konto gracza w grze, a konto ma dostęp tylko do „swoich”
danych - tego, co dana gra powinna móc zmieniać. Dokładnie tak to zrobimy.
Technicznie to nie są osobne bazy dla każdego gracza, tylko JEDNA baza
z regułami (RLS): baza przy każdym zapisie sprawdza, kto pisze, i wpuszcza
tylko do wierszy, których jest właścicielem. Efekt ten sam co „własna baza”,
a dużo prościej w utrzymaniu.

Jak to działa od strony gracza:
1. Pierwsze uruchomienie po aktualizacji: okno „Załóż konto / Zaloguj”
   (nazwa + hasło). Ferma z tego telefonu od razu przypisuje się do konta.
2. Gra po zalogowaniu dostaje od bazy przepustkę (token sesji, ważny
   godzinę, sama się odnawia). Każdy zapis fermy idzie z tą przepustką.
3. Inny telefon: logujesz się - masz swoje fermy (jedno konto, wiele ferm).

Co w bazie (kolejność prac):
1. Tabela saves dostaje kolumnę owner (konto właściciela). Fermy bez
   właściciela - do przejęcia kodem + PIN-em w okresie przejściowym (90 dni,
   decyzja 23.12), przez funkcję na serwerze, która sprawdza PIN i limituje
   próby.
2. Reguły (RLS) dla saves:
   - czytać: wszyscy zalogowani (podgląd innych ferm, rankingi, konkursy);
   - zapisywać / zmieniać: tylko właściciel;
   - kasować: nikt z gry (tylko admin / automaty).
3. Przesyłki, uroki, lisy, rozkazy (dziś osobne wiersze w saves wysyłane
   z gry): przez funkcję na serwerze - serwer wpisuje nadawcę z przepustki
   (nie da się podszyć) i przy przelewach sam zdejmuje pieniądze nadawcy.
4. Ustawienia gry (ustawienia_gry), czas, konkursy: zapis tylko admin
   (rola admina na koncie właściciela) i automaty z kluczem serwisowym.
5. Zgłoszenia graczy: każdy zalogowany może dodać, czyta tylko admin.
6. Po okresie przejściowym klucz publiczny z gry (bez logowania) traci
   prawo zapisu - od tej chwili obcy z kluczem z gry niczego nie zmieni.

Czego to NIE załatwia (uczciwie): gracz dalej liczy grę u siebie, więc
technicznie może oszukać na WŁASNEJ fermie (np. podmienić swój zapis).
Cudzych ferm i całej bazy już nie zepsuje - a o to chodzi. Pełna ochrona
przed oszukiwaniem na własnej fermie wymagałaby liczenia gry na serwerze
(osobny, duży projekt - na razie niepotrzebny).

Inne możliwości (rozważone, gorsze):
- osobny projekt Supabase na gracza - nierealne (limit 2 darmowych
  projektów, brak wspólnych rankingów i przesyłek);
- własny serwer pośredniczący (API) - więcej pracy i coś do utrzymywania
  i opłacania; RLS w Supabase daje to samo za darmo.

Do decyzji przed startem: ferma 130090 (kolega) - przejmuje ją sam swoim
kodem + PIN-em (było ustalone - potwierdzić).

### 6.7. Decyzje właściciela (29.12, 20:33)

- Każdy gracz MUSI mieć konto - nowi zakładają przy pierwszym wejściu,
  starzy też (wymuszone okno po aktualizacji).
- Starą fermę przypisuje się do konta później, podając kod fermy i PIN.
- Hasło: co najmniej 8 znaków, co najmniej jedna duża litera i jedna cyfra.
- Najpierw test TYLKO na fermie testowej 111111 (PIN 0000; PIN ma 4 cyfry,
  111111 się nie da). Pomysł Claude: konta i reguły w bazie wchodzą, ale
  dotyczą tylko ferm z właścicielem; okno logowania widać tylko po wejściu
  z linku testowego (np. ?konta=1). Reszta graczy gra jak dziś. Po testach
  włączenie dla wszystkich. Bez wdrożenia do „zrób deployment”.

### 6.8. Pilot kont - stan (29.12, gałąź `konta-pilot`, BEZ merge do main)

Zrobione na gałęzi (nic nie jest jeszcze na stronie ani w bazie):
- `docs/sql/15.4_konta_pilot.sql` - kolumna owner, strażnik w bazie (fermę
  z właścicielem zmienia tylko właściciel albo automaty z kluczem
  serwisowym), claim_farm(kod, PIN) z limitem 5 prób / 15 min, my_farms(),
  lista konta_pilot (na start tylko 111111). Cofnięcie:
  `docs/sql/15.4_konta_pilot_cofnij.sql`.
  Sprawdzone na lokalnym PostgreSQL 16 z rolami jak w Supabase: 22/22
  scenariuszy (m.in. obcy i niezalogowany nie zapisze przypisanej fermy,
  nie ustawi sobie właściciela ręcznie, inne fermy działają jak dziś,
  automaty dalej zapisują, limit prób PIN-u).
- Gra: `services/konta.gd` (zakładanie konta, logowanie, odświeżanie
  przepustki, przypisanie fermy, lista ferm), okno „Konto gracza”
  (wymuszone, gdy nie zalogowany), przycisk „Konto gracza” w Opcjach,
  zalogowana gra zapisuje z przepustką konta. Pole hasła z kropkami na
  telefonie. Test z atrapą serwera: 23/23, testy gry 3552 OK, test
  dymny OK.
- Konta działają tylko po wejściu z linku `https://sodorn.github.io/kury/?konta=1`
  (przeglądarka to zapamiętuje; `?konta=0` wyłącza). Bez tego gra
  wygląda i działa jak dotąd.

Kroki włączenia pilota (po zgodzie właściciela):
1. Właściciel: Supabase -> Authentication -> Sign In / Providers -> Email
   -> wyłączone „Confirm email” (inaczej konto czeka na mail, który nie
   przyjdzie).
2. Właściciel albo Claude: SQL z `docs/sql/15.4_konta_pilot.sql` w SQL
   Editor -> Run -> „KONTA PILOT: gotowe”.
3. Claude: merge `konta-pilot` do main (z przerwą techniczną) = wdrożenie.
4. Test: link ?konta=1 -> „Nie masz konta? Załóż je” -> nazwa + hasło ->
   Konto gracza -> kod 111111 + PIN 0000 -> Przypisz -> Otwórz fermę.
   Potem Claude sprawdza, że bez konta nie da się zmienić 111111.

Ograniczenia pilota (świadome):
- panel admina nie zmieni fermy przypisanej do konta (rola admina
  w następnym kroku);
- urządzenie bez logowania z otwartą fermą 111111 nie zapisze jej
  (tak ma być);
- techniczny adres konta: <nazwa>@gracze.kury-gra.pl (nic nie jest
  wysyłane) - do sprawdzenia przy pierwszym założeniu konta, czy Supabase
  przyjmuje taką domenę.

### 6.9. Konta dla wszystkich (15.3.6, 30.12)

- Gra: okno konta dla każdego gracza (bez ?konta=1). Stara ferma - przypisanie
  kodem + PIN-em, nowa ferma - sama po pierwszym zapisie.
- Baza: docs/sql/15.4_konta_wszyscy.sql - każdą fermę wolno przypisać ('*' w
  konta_pilot), rola admina (konta_admini + nadaj_admina('nazwa')).
- Okres przejściowy: fermy BEZ właściciela działają jak dotąd (zapis z klucza
  gry). Następny krok (po ok. 90 dniach albo gdy wszyscy aktywni przypiszą
  fermy): zapis tylko dla zalogowanych, przelewy i uroki przez serwer.

