# Podręcznik admina — Symulator Hodowli Kurczaków

Dla właściciela gry. Od 13.8.0 jeden plik zamiast czterech: dawne
SCIAGAWKA.md, INSTRUKCJA_SERWER.md, WERSJE.md i docs/SNAPSHOTY.md.
Podręcznik gracza: `PODRECZNIK_GRACZA.txt`. Szczegóły techniczne:
`DOKUMENTACJA_TECHNICZNA.md`.

## Spis treści

1. Ferma admina (kod 000000) i GitHub Actions — w skrócie
2. Przywróć fermę z kopii (GitHub Actions, od 13.8.0)
3. Ściągawka — wersje, git, baza danych
4. Wersje i cofanie się do nich
5. Serwer na zapisy gry (Supabase)
6. Snapshoty ferm co 15 minut (pg_cron; od 15.2.0)

## 1. Ferma admina (kod 000000) i GitHub Actions — w skrócie

Od 14.1.2 wszystkie przyciski admina są w **Panelu admina** — złoty
heksagram w kółku obok zębatki (widać go tylko na fermie `000000`).
Na dole ekranu nie ma już paska przycisków. Od 14.2.0 panel ma trzy części.
Od 14.7.0 (AD1) jedno nazewnictwo: LOKALNIE „… tutaj”, INNA FERMA
„… na fermę…”, GLOBALNIE „… wszędzie”; przełączniki „Nazwa: STAN”
(dotknięcie pyta „Teraz / Po zmianie”, Tak / Anuluj).

- **LOKALNIE** (zielone) — tylko Twoja ferma, w tej kolejności: Lis tutaj,
  Zaraza tutaj, Urodziny tutaj, Święta tutaj, Pożar tutaj… (14.7.0: wybór budynku, Tak /
  Anuluj), +1000 zł, Reset PIN-u tutaj, Zabij psa, Dzień tutaj, Noc tutaj,
  Dzień i noc: auto.
- **INNA FERMA** (niebieskie) — jedna ferma WYBRANA Z LISTY, potem Tak /
  Anuluj: Lis na fermę…, Zaraza na fermę…, Urok na fermę… (działa zawsze
  i przebija szczepienie), Urodziny na fermę…, Koniec urodzin na fermie…,
  Święta na fermę…, Pożar na fermę… (14.7.0), Przelew na fermę… (z polem „Tytułem”),
  Wiadomość na fermę… (gracz dostaje okienko i wpis w dzienniku), Reset
  PIN-u na fermie….
- **GLOBALNIE** (złote) — wszystkie fermy, bez wyjątków. Najpierw akcje: Lis
  wszędzie, Zaraza wszędzie (każda ferma raz; ferma, która wejdzie po ponad
  6 h, już jej nie dostanie), Święta wszędzie, Koniec eventów wszędzie, Wiadomość wszędzie,
  Banner: WYŁ/WŁ (15.2.0)
  (każda ferma pokazuje ją raz, do 7 dni), Dzień wszędzie, Noc wszędzie,
  Dzień i noc: auto wszędzie. Potem gra i serwis: tempo gry, godziny dnia
  i nocy, Wyślij na wszystkie fermy, Przerwa techniczna: WYŁ. / TRWA, Gra:
  WŁĄCZONA / WYŁĄCZONA, Stara pauza. Na końcu przełączniki: Klątwy WYŁ. /
  WŁ., Klątwa przebija szczepienie NIE / TAK, Dopłaty ARiMR WYŁ. / WŁ., Pies
  STARY / NOWY tryb, Zbieranie jajek UŁATWIONE / RĘCZNE (gracz może to
  nadpisać w Opcjach), Sebright w sklepie PO URODZINACH / WSZĘDZIE.
  Przełączniki i akcje działają OD RAZU (bez „Wyślij na wszystkie fermy”).

**Zakładki (14.9.0, AD2).** Panel admina ma trzy zakładki u góry:
**Lokalnie**, **Inna ferma**, **Globalnie**. W każdej przyciski są
pogrupowane w kategorie (Akcje, Zdarzenia, Gracz, Dzień i noc; w Globalnie
najpierw „Prace administracyjne”, potem „Ustawienia gry”, Akcje, Zdarzenia,
Wiadomości, Dzień i noc, Przełączniki). Nowe przyciski:
- **Odbuduj po pożarze tutaj** / **Odbuduj po pożarze na fermie…** (OD1) —
  przywraca spalone i uszkodzone budynki do poziomu sprzed pożaru (gra
  pamięta najwyższy poziom), gasi ogień i kasuje ruiny. Gracz dostaje
  okienko „wolontariusze odbudowali”. Gdy nie ma czego odbudować — nic się
  nie dzieje.
- **Blokada wejścia (czas leci)** (AD2) — gracze nie wejdą do gry, ale czas
  na fermach płynie normalnie (bez pauzy). Inaczej niż „Przerwa techniczna
  (czas stoi)”.
- Przełącznik „Zbieranie jajek” zniknął (JZ2) — zawsze jedno dotknięcie
  zbiera jajka w pobliżu.

**Zmiany zasad gry w 14.9.0:** zaraza przechodzi na kolejną kurę co 30 min –
2 h zegara (losowo, czas.json `choroba.zarazanie_min/max`), po przejściu przez
rasę mutuje tylko w 1/3 przypadków (balance.json `disease.mutation_chance`);
Paruvex stoi na wybiegu 5 min (`paruvex.stand_seconds`) i ładuje zwłoki po
jednej; kod fermy nie jest już wymagany przy każdym wejściu
(`session.require_code: false`); przypomnienie o koguće najwyżej 5 razy;
panel psa pokazuje, ile mu zostało życia; w Opcjach gracza „Podręcznik gracza”.

**Stado i cechy ptaków (15.0.0, KW1).** Każdy ptak ma numer, cechy siła /
uroda / odporność (1-10), wiek i życie (21-30 dni zegara, czas.json „ptaki”,
grupa tempa „starzenie” w oknie tempa). Gracz wybiera parę rozpłodową
w Kurnik → Stado (przycisk „Para”); tylko kura z pary znosi jaja zapłodnione
(znak plemnika na jajku), 1 jajo = 1 pisklę, pisklę dziedziczy cechy (balance.json
„traits”). Odporność: każdy poziom ponad 1 = 5% szansy, że kura nie złapie
zarazy (Twoja zaraza / klątwa z przebiciem to omija). Stare fermy: losowe
cechy 1-3 i wiek 0-50% życia; pary nie ma, gracz wybiera sam.

**Konkurs piękności (15.1.0).** Globalnie → „Konkurs piękności”:
- **Ogłoś konkurs** - wybierasz dzień (7 dni do przodu), godzinę początku,
  kury / koguty i rasę; Tak / Anuluj. Wszyscy gracze dostają okienko
  i ważny wpis w dzienniku, na górze ekranu złoty baner. Zgłoszenia trwają
  10 h (balance.json contest.hours).
- **Odwołaj konkursy** - odwołuje WSZYSTKIE ogłoszone (bez wyników);
  zgłoszone ptaki i wpisowe wracają graczom.
- Nad przyciskami lista ogłoszonych konkursów.
- Wyniki (od 15.2.1 trzy drogi, każda liczy DOKŁADNIE to samo - remisy
  rozstrzyga md5 z id konkursu i kodu fermy, nie los):
  1. baza: funkcja `rozstrzygnij_konkursy()` co 5 minut (pg_cron) - po
     wklejeniu `docs/sql/15.2.1_kopie_i_konkursy.sql` (rozdział 6);
  2. gra: pierwsza otwarta gra (admina albo gracza) 2 min po końcu sama
     liczy i zapisuje wyniki;
  3. workflow „Wyniki konkursow pieknosci” (GitHub uruchamia go dużo
     rzadziej niż co 10 min - 17.12: 2 razy w 13 h; tylko zapas). Ręcznie:
     Actions → Wyniki konkursow pieknosci → Run workflow („Tylko pokaż” =
     bez zapisu).
- Od 15.2.1 ogłoszenie / odwołanie najpierw pobiera ŚWIEŻĄ listę konkursów
  z bazy - stara kopia w grze admina nie nadpisze już wyników.
- Nagrody (mnożnik ceny ptaka): kury 250x / 100x / 40x ceny kury, koguty
  100x / 40x / 16x ceny koguta - równe kwoty; Ayam Cemani złoto 1 000 000 zł.
  Wpisowe = cena ptaka zaokrąglona w górę do pierwszej cyfry.
- Tryb automatyczny (losowanie, ogłoszenia dzień po konkursie), Żuk
  i medalista na wybiegu - w następnym wydaniu.

**Od 15.2.1** suwak życia jest w oknie **Tempo gry** (pod przykładem,
działa od razu, bez „Zapisz”). **Nowe w 15.0.5.** Globalnie → Ustawienia gry: „Życie NOWYCH kur
i kogutów” - przyciski -5 / -1 / +1 / +5 dni zmieniają najdłuższe życie
(najkrótsze = 70%, pełne dni). Działa od razu na wszystkich fermach, tylko
dla ptaków, które wyrosną albo zostaną kupione po zmianie. Domyślnie 30
dni (czas.json ptaki.zycie_max).

**Nowe w 15.0.4.**
- **Przełącznik „Ograniczony skup”** (Globalnie → Przełączniki, domyślnie
  WYŁ.). Włączony: każda ferma sprzedaje dziennie (doba czasu polskiego)
  po pełnej cenie najwyżej `limit_base + limit_per_level × poziom magazynu`
  jaj (balance.json „egg_market”, dziś 300 + 500 × poziom), resztę po
  `over_price_share` ceny (dziś 30%). Najpierw po pełnej idą najdroższe
  jaja. Gracz widzi w sklepie, ile jeszcze dziś.
- **Przełącznik „Kalkulator zarobku”** (domyślnie WYŁ.). Włączony: w oknie
  „Tempo gry” pod suwakami tabelka dla 3 wzorcowych ferm (mała 20 leghornów,
  średnia 60 kur 3 ras, duża 200 kur 5 drogich ras): jaja, pisklęta (z pary),
  pasza, na czysto - na godzinę zegara i dobę, „teraz → po zmianie” i %.
  Szacunek wzorem (bez lisa, zarazy, starości i limitu skupu) - do
  porównywania ustawień, nie prognoza.
- **Przerwij rozbudowę** - gracz w panelu budynku; pełny zwrot zapłaconej
  kwoty, poziom bez zmian. Nie dotyczy odbudowy po pożarze.
- **Ochrona pary i ulubionych** - takich ptaków (także chorych) nie da się
  sprzedać ani oddać do McDonalda, dopóki gracz ich nie odblokuje.

Zasady (od 14.4.0): każda akcja admina działa zawsze — lis wchodzi mimo płotu
i przerwy po ataku, zaraza przebija szczepienie. Urodziny (14.5.0 / 14.6.0):
dekoracje i paczka z 35 kurami i kogutem Sebright; ponowne urodziny nie dają
drugiej paczki, kury z prezentu zostają po końcu urodzin.

**Klątwa (14.7.0, KL2).** Przeklęty gracz dostaje okienko (także przy wejściu
do gry), wpis w dzienniku z nazwą fermy, która rzuciła klątwę (Twój urok
podpisany „Admin gry”), i fioletowy znaczek „Klątwa!” na ekranie do końca
zarazy. Odbita klątwa (zaszczepione stado, przełącznik „przebija: NIE”) — też
okienko i wpis, bez znaczka.

**Święta (14.8.0, SW1; 14.8.3, SW2).** Święta tutaj (włącz / wyłącz u siebie,
paczka od nowa - do podglądu), Święta na fermę… (wybór farmy, Tak / Anuluj),
Święta wszędzie (każda ferma raz, gdy ktoś na niej zagra w ciągu 7 dni; Twoja
od razu). Mikołaj saniami z 6 reniferami staje na środku wybiegu z paczką;
dotknięcie → wybuch, gwiazdy lecą w niebo i spadają jako 3 jaja: czerwone
oplecione złotym wężem (smok) oraz różowe i białe z tęczową aurą
(jednorożce). Gracz zbiera je dotknięciem, w inkubatorze „Włóż tajemnicze
jaja” → paski „Wykluwa się: nieznana kura” → po 3 h zegara (czas.json
swieta.wyklucie) czerwono-złoty smok, różowy i biały jednorożec (obrazki
właściciela). Jednorożec ok. 3× kura, smok największy, jaki mieści się na
wybiegu. Ozdoba: nie jedzą, nie niosą, nie chorują, lis ich nie bierze.
W sklepie, zakładka Psy, „Magiczne stworzenia” z przyciskiem „Odeślij”.
Koniec eventów wszędzie / wyłączenie świąt: stworzenia odbiegają w prawo
i znikają, jaja (na wybiegu, zebrane, w inkubatorze) też.

**Pożar (14.7.0, PZ1).** Pożar tutaj… / Pożar na fermę… → budynek (kurnik,
magazyn, inkubator) → Tak / Anuluj. Gracz NIE dowiaduje się, że to admin:
widzi „Pożar!” (okienko, dziennik, czerwony znaczek). Budynek płonie 1 h
zegara (czas.json pozar.plonie, tempo „budowy”). Straty od razu: kurnik
w nocy — wszystkie kury (w dzień nic), magazyn — cała pasza i jaja,
inkubator — jaja i pisklęta. Czerwony przycisk „998” obok budynku (i w jego
panelu) wzywa straż: dojazd 1-5 min, gaszenie 1-5 min (losowo). Zdążyli —
budynek stoi, ale nie działa do „Odbuduj po pożarze” (cena i czas rozbudowy
do posiadanego poziomu; od 14.7.1 czas 12× krótszy i odbudowę wolno zacząć
także w nocy). Wóz staje na środku wybiegu (14.7.1). Nie zdążyli — spłonął: poziom 1, „Zbuduj na nowo”
3× taniej i 3× szybciej niż rozbudowa do poziomu 2. Niedziałający budynek:
kurnik nie chroni w nocy przed lisem i nie przyjmuje nowych ptaków, magazyn
nie przyjmuje jaj (przepadają) i trzyma paszę tylko jak poziom 1 (400 kg),
inkubator ma 0 miejsc. Pożar trwa też, gdy nikt nie gra.

Ustawienia całej gry (od 13.8.1) — w Panelu admina, część GLOBALNIE:
1. **Tempo gry** — tempo całej gry to mnożnik („+” / „−” o 1, „÷2” / „×2”).
   Od 14.2.0 każda grupa w PRAWDZIWYM czasie (np. „leghorn znosi jajo co
   4 min”, „kurnik poziom 2 buduje się 10 min”): „+” / „−” o krok, „÷2” /
   „×2” czas, „Domyślne” (z data/czas.json = Twoje ustawienia z 1.12:
   ×384 i grupy 2,4 / 1,2 / 0,6). Zmiana tempa całej gry zmienia wszystkie
   czasy razem. „Zapisz” tylko chowa zmianę u Ciebie.
2. **Godziny dnia i nocy** — według słońca albo stałe godziny (czas
   polski, dzień musi obejmować południe; według słońca godziny są
   wyszarzone). Też tylko szkic.
3. **Wyślij na wszystkie fermy** — dopiero ten przycisk wysyła tempo
   i godziny wszystkim. Gracze w grze dostają zmianę w ciągu 15 s,
   pozostali przy następnym wejściu (zanim gra nadrobi ich nieobecność).
   Napis „(są niewysłane zmiany)” = coś czeka na wysłanie. Gdy wysyłka się
   nie uda, komunikat podaje powód, a zmiany dalej czekają.

Automaty w zakładce **Actions** repozytorium (Run workflow):

| automat (nazwa w Actions) | co robi |
|---|---|
| Buduj i wdroz gre | sam po każdym pushu na main: testy, build, wdrożenie |
| Rozkaz dla fermy | lis / zaraza / prezent / naprawa na jednej fermie (pożar tylko z panelu admina) |
| Przywroc ferme | stan fermy z kopii godzinowej (rozdział 2) |
| Sprawdz farme w bazie | podsumowanie jednej fermy i lista wszystkich |
| Konta - SQL i sprawdzenie | konta (pilot od 15.3.5, dla wszystkich od 15.3.6 - SQL docs/sql/15.4_konta_wszyscy.sql wkleja się ręcznie; admin: select public.nadaj_admina('nazwa_gracza') w SQL Editor): tryb wlacz = wgrywa docs/sql/15.4_konta_pilot.sql, cofnij = wyłącza strażnika i zdejmuje właścicieli, sprawdz = stan w bazie i ustawienie Confirm email |
| Kopia godzinowa ferm | co godzinę zaszyfrowana kopia ferm do prywatnego repo kury-backups, trzymane 30 dni (od 15.3.2; od 15.3.4 jeden przebieg działa ok. 6 h i sam uruchamia następny - dlatego w Actions zawsze jeden „w toku”; zatrzymanie: Disable workflow) |
| Sprawdz zapis warunkowy | próba zapisu warunkowego na prawdziwej bazie |
| Utrzymaj baze Supabase przy zyciu | codzienne zapytanie, żeby darmowy projekt nie zasnął |
| Zgloszenia graczy | co godzinę (i ręcznie) dopisuje nowe zgłoszenia graczy do ZGLOSZENIA.md (od 15.3.0) |
| Przerwa techniczna | WL - zatrzymuje czas i blokuje wejście, WYL - odwrotnie, POKAZ - stan (od 15.3.0) |
| Kopia calej bazy | codziennie ok. 03:23 zaszyfrowana kopia wszystkich tabel do prywatnego repo kury-backups (od 15.3.2; wcześniej gałąź kopie-bazy) |
| Odtworz z kopii bazy | odtwarza JEDNĄ fermę z kopii godzinowej albo dziennej (kod, źródło, data, tylko pokaż) (od 15.3.1) |
| Ferma bota | jednorazowo zakłada fermę testową 111111 z PIN-em 0000 (od 15.3.1) |

## 1d. Nowe w 15.3.0 - co admin widzi i może

- **Zgłoszenia graczy.** Gracz: Opcje → „Zgłoś błąd / pomysł” (do 1000 znaków,
  5 dziennie z fermy). Admin: panel admina → LOKALNIE → „Zgłoszenia (N)”
  (N = nieprzeczytane). Lista od najnowszych (nr, data i godzina, kod i nazwa
  fermy, początek treści); dotknięcie - cały tekst i wersja gry; „Przeczytane”
  zaznacza. Workflow „Zgloszenia graczy” co godzinę dopisuje nowe do
  ZGLOSZENIA.md w repo (Claude czyta ten plik). Plik w publicznym repo jest
  widoczny dla każdego - zabezpieczenie razem z BZ1 (SECURITY.md).
- **Nazwij fermę (Inna ferma).** Panel admina → INNA FERMA → „Nazwij fermę”:
  wybór fermy z listy, nowa nazwa, Tak / Anuluj. Ferma bez nazwy i tak dostaje
  u siebie okienko „Nazwij swoją fermę” (nie da się go zamknąć bez nazwy).
- **Przerwa techniczna przy wdrożeniu (zasada stała).** Przed wdrożeniem:
  Actions → „Przerwa techniczna” → WL (czas stoi, wejście zablokowane). Po
  wdrożeniu i sprawdzeniu: WYL. Tak samo działa przycisk admina „Blokada”.
- **Ochrona nowej fermy.** 3 dni bez zwykłego lisa i zarazy (od założenia,
  czas serwera). Lis i zaraza z panelu admina oraz klątwy działają mimo to.
  Stare fermy (sprzed 15.3.0) ochrony nie mają.
- **Rzeź po śmierci psa.** Pies zdechł ze starości (także „Zabij psa” admina),
  6 h bez nowego psa → co godzinę 1/3 na rzeź. Płot chroni normalnie.
- **Zamówienia specjalne.** Liczby w balance.json → `zamowienia`
  (godziny, ważność, wzory na liczbę ptaków i cechę, mnożnik ceny).

## 1c. Przestawiony zegar w telefonie (od 15.3.0)

Gra liczy czas według serwera, więc przestawienie zegara nic graczowi nie daje.
Gdy zegar telefonu różni się od serwera o ponad 5 minut, ferma dostaje wpis
(klucz `zegar` w zapisie, najwyżej 1 na godzinę). Na liście ferm (Inna ferma,
Osiągnięcia → Pokaż inne fermy) przy takiej fermie jest „⚠ zegar przestawiany
(N)”. To tylko informacja - bez kar. Czy ferma urosła nieuczciwie przed
15.3.0, sprawdza workflow „Sprawdz farme” i kopie w bazie (rozdział 6);
cofnięcie: workflow „Przywroc ferme”.

## 1b. Banner u wszystkich graczy (od 15.2.0)

Panel admina → GLOBALNIE → Wiadomości → **Banner: WYŁ**.

- Dotknij, gdy WYŁ: okno z polem tekstu (max 80 znaków, licznik), **Wyślij**,
  potem **Tak / Anuluj**. Banner widzą wszyscy gracze u góry ekranu:
  jasnoniebieski pasek, granatowe litery, nie da się go zamknąć.
- Dotknij, gdy WŁ: pytanie o wyłączenie (**Tak / Anuluj**) — znika wszędzie.
- Dochodzi jak inne ustawienia globalne (co ok. 15 s gry u gracza).
- Przykład: „Dziś o 20:00 prace techniczne”.
- Technicznie: klucz `banner` w wierszu `ustawienia_gry`.

## 1a. Zatrzymanie gry, blokada logowania, wyłączenie (od 14.1.1)

W Panelu admina (heksagram), część GLOBALNIE, są trzy przyciski. Działają OD RAZU na wszystkie
fermy (gry sprawdzają co 15 s), każdy pyta Tak / Anuluj:

- **Zatrzymaj grę globalnie** — czas na wszystkich fermach staje. Gracze
  widzą zasłonę „Gra wstrzymana przez admina” i nic nie zrobią. Po
  wznowieniu czas zatrzymania nie liczy się do niczego — także graczom,
  których wtedy nie było w grze.
- **Zablokuj logowanie** — gracze widzą „przerwa techniczna” i nie wejdą
  (nowi też nie). Czas stoi. Od 14.2.1 na zasłonie jest „Wejście admina” – wpuszcza
  tylko na fermę 000000, żebyś mógł odblokować grę.
- **Wyłącz grę** — wszystkie otwarte gry zapisują się, po 20 s serwer robi
  kopię zapasową wszystkich ferm, gra stoi. Wynik kopii pokaże się
  w okienku.

Ten sam przycisk włącza z powrotem (napis się zmienia). Czas stoi, dopóki
choć jedno z trzech jest włączone. Twoja ferma admina też stoi, ale Ty
widzisz wszystko i możesz grę wznowić.

### Jednorazowo: żeby „Wyłącz grę” mogło zrobić kopię

Kopię robi funkcja `public.snapshot_ferm()` (rozdział 6). Gra wywołuje ją
z kluczem publicznym, więc trzeba jej na to pozwolić. Supabase → SQL Editor
→ wklej i **Run**:

```sql
alter function public.snapshot_ferm() security definer;
grant execute on function public.snapshot_ferm() to anon;
```

Oczekiwany wynik: „Success. No rows returned”. Bez tego „Wyłącz grę”
działa, ale okienko powie, że kopia nie wyszła — zostają kopie godzinowe.

## 2. Przywróć fermę z kopii (GitHub Actions, od 13.8.0)

Kopie robi baza co godzinę (rozdział 6), trzyma 7 dni. Automat „Przywróć
fermę” bierze NAJNOWSZĄ kopię zrobioną nie później niż podana godzina.

### Jednorazowo: klucz serwisowy w sekretach GitHuba

Kopie są schowane za RLS — kluczem z gry ich nie widać. Automat potrzebuje
klucza `service_role`. **Nie wklejaj go nikomu, także Claude'owi.**

1. Supabase → projekt gry → **Project Settings** (zębatka na dole po lewej)
   → **API Keys**.
2. Skopiuj klucz **service_role** (stary panel: „service_role secret”;
   nowy panel: zakładka „Secret keys” → klucz `sb_secret_…`). Kliknij
   „Reveal”, potem „Copy”.
3. GitHub → repozytorium `sodorn/kury` → **Settings** → **Secrets and
   variables** → **Actions** → **New repository secret**.
4. Name: `SUPABASE_SERVICE_KEY`, Secret: wklej klucz → **Add secret**.

### Użycie

1. GitHub → **Actions** → po lewej **Przywroc ferme** → **Run workflow**.
2. `kod` — 6 cyfr; `kiedy` — czas polski, np. `2026-11-29 18:00`.
3. Najpierw zostaw `tylko_pokaz` zaznaczone: w logu zobaczysz godzinę
   kopii, pieniądze, kury, koguty i kurnik — oraz stan obecny.
4. Pasuje? Uruchom drugi raz z ODZNACZONYM `tylko_pokaz`. Pełny stan
   sprzed przywrócenia zostaje w logu tego uruchomienia.
5. `nadrabiaj` (domyślnie odznaczone): gra NIE nadrabia czasu od godziny
   kopii — bez lisa i głodu za te godziny.

Otwarta gra gracza w ciągu kilku sekund wykryje zmianę, wczyta
przywrócony stan i pokaże komunikat. Ferm innych ludzi (np. 130090) nie
ruszaj bez ich zgody.


## 3. Ściągawka — wersje, git, baza danych

Wszystkie komendy PowerShell są pisane pod Windows PowerShell 5.1
i katalog `D:\GIT\kury`.

```
================================================================================
 1. JAK TO JEST POSKLADANE
================================================================================

  D:\GIT\kury                 zrodla na Twoim dysku
         |
         | git push / git pull
         v
  github.com/sodorn/kury      galaz "main"      = zrodla, najnowsze
                              galaz "gh-pages"  = ZBUDOWANA gra
                              galezie "v11.6-*" = zamrozone wydania
         |
         | GitHub Pages buduje strone z gh-pages
         v
  sodorn.github.io/kury       gra, w ktora gracie
         |
         | HTTPS, zapis i odczyt farm
         v
  Supabase                    baza danych z fermami graczy

  Zapisy graczy NIE sa w grze ani w repozytorium. Siedza w Supabase.
  Dlatego cofniecie wersji gry nie kasuje nikomu fermy.


================================================================================
 2. WERSJONOWANIE
================================================================================

  Numer:  11.6
          |  \__ druga cyfra: kazde wydanie (poprawki, interfejs, balans)
          \____ pierwsza: ZMIANA FORMATU ZAPISU - uwaga na stare fermy

  Numer widac na dole ekranu powitalnego w grze.
  Jesli jest inny, niz oczekujesz -> Ctrl+Shift+R (przegladarka trzyma stara).

  Kazde wydanie dostaje galaz:   v11.6-rozpakowanie-odpowiedzi
  Galaz jest zamrozona. "main" idzie dalej, ona zostaje.

  Numer siedzi w trzech plikach (docelowo bumpowane jedna komenda):
    core/util/game_data.gd   const VERSION     <- to czyta gra
    project.godot            config/version
    PROJECT_STATE.md         naglowek


================================================================================
 3. GIT - KOMENDY, KTORYCH UZYWASZ
================================================================================

  Sciagnac najnowsze zrodla:
      git pull

  Zobaczyc, na czym stoisz:
      git log --oneline -5
      git status

  Lista wszystkich wydan:
      git fetch
      git branch -r

  "Your local changes would be overwritten" - najczesciej project.godot,
  bo edytor Godota dopisuje tam swoje przy zamykaniu:
      git diff project.godot        <- zobacz, co to
      git checkout -- project.godot <- wyrzuc to
      git pull

  Chcesz zachowac swoja zmiane zamiast ja wyrzucac:
      git stash
      git pull
      git stash pop


================================================================================
 4. COFANIE SIE DO STARSZEJ WERSJI
================================================================================

  A) Tylko obejrzec stara wersje u siebie
     ------------------------------------
      git checkout v11.5-do-testow
      git checkout main              <- powrot

  B) COFNAC GRE NA STRONIE  (ten wazny przypadek)
     --------------------------------------------
     Nie trzeba niczego budowac. Galaz gh-pages trzyma gotowa gre
     z kazdego wydania osobno.

      git fetch
      git checkout gh-pages
      git log --oneline -10

     Zobaczysz:
      cf2253f Wersja 11.6 na GitHub Pages
      4003a82 Wersja 11.5 na GitHub Pages
      3f65932 Wersja 11.4 na GitHub Pages

     Bierzesz skrot wersji, do ktorej wracasz:
      git reset --hard 4003a82
      git push --force origin gh-pages
      git checkout main

     Minuta i strona chodzi na 11.5. Sprawdz numer na ekranie powitalnym.

     Od wersji 12.14 cofniecie dociera tez do OTWARTYCH kart: gra co
     minute sprawdza version.json na serwerze i sama sie przeladowuje,
     gdy numer sie rozni - w gore i w dol.

  C) WDROZYC NOWA WERSJE  (od 12.15 - SAMO)
     ---------------------------------------
     Push na main = GitHub sam testuje, buduje i wdraza
     (zakladka Actions -> "Buduj i wdroz gre", 5-8 minut).
     Otwarte karty przejda na nowa wersje same, w ciagu minuty.

     Recznie, tylko gdy automat nie dziala:
      tools/build_web.sh /tmp/web_build
      tools/deploy_pages.sh /tmp/web_build

  D) SAMEMU ZMIENIC CENE / CZAS / SZANSE
     ----------------------------------
      1. https://github.com/sodorn/kury/blob/main/data/balance.json
         (rasy: data/breeds.json)
      2. olowek "Edit this file"
      3. zmien liczbe - bez ruszania cudzyslowow i przecinkow
      4. "Commit changes..." -> "Commit changes"
      5. zakladka Actions: zielony = w grze, czerwony = nic nie
         wdrozono, a linie "BLAD: ..." mowia, co poprawic.
     Co oznacza kazda liczba: DOKUMENTACJA_TECHNICZNA.md, rozdzial 7.

     Co to psuje: nic poza galezia gh-pages (sama zbudowana gra).
     Zrodla zostaja. Fermy graczy zostaja - sa w Supabase.


================================================================================
 5. BAZA DANYCH - CO TO WLASCIWIE JEST
================================================================================

  Supabase = hostowany PostgreSQL + gotowe REST API nad nim.
  Gra nie ma zadnego sterownika bazy. Wysyla zwykle zapytania HTTP.

  Projekt:   https://xrhehgxmaspopvvflcrn.supabase.co
  Tabela:    saves
  Panel:     supabase.com/dashboard -> wybierz projekt

  Tabela ma trzy kolumny:

      player_id   text    KOD FERMY, szesc cyfr. Klucz glowny.
      payload     jsonb   caly stan fermy jako JSON
      updated_at  bigint  czas uniksowy ostatniego zapisu

  Kod fermy = player_id. Kto zna kod, ten ma dostep do fermy.
  Zadnych hasel - swiadomy kompromis, zeby dalo sie przerzucic ferme
  z telefonu na komputer bez zakladania konta.

  updated_at sluzy do rozstrzygania, kto wygrywa: gdy gra widzi na
  serwerze nowszy zapis niz u siebie, bierze ten z serwera.
  Wyjatek: gdy WPISUJESZ kod recznie, serwer wygrywa zawsze.

  KLUCZ. W pliku data/backend.json siedzi:
      sb_publishable_0aXf0Dby-fL_aOqkylCMcA_kUz7VG93

  To klucz PUBLIKOWALNY i on MA prawo byc jawny - siedzi w gotowej grze
  u kazdego gracza, kazdy moze go odczytac. Dziala jako rola "anon".
  Klucza sb_secret_... NIGDY nie wolno wpisac do gry ani wrzucic do repo.

  RLS (Row Level Security). Postgres domyslnie nie pokazuje roli anon
  niczego. Trzeba jawnie napisac polityki, co wolno. Nasze (plik
  docs/supabase.sql) mowia: anon moze czytac, wstawiac i nadpisywac
  wszystkie wiersze. Bez tych polityk odczyt zwraca pusta liste,
  a zapis leci 401 albo 403.

  Co gra naprawde wysyla:
      zapis:   POST /rest/v1/saves?on_conflict=player_id
               Prefer: resolution=merge-duplicates,return=minimal
      odczyt:  GET  /rest/v1/saves?player_id=eq.327733&select=payload,updated_at


================================================================================
 6. BAZA - JAK SPRAWDZIC, CZY ZYJE
================================================================================

  SPOSOB 1: z przegladarki, najszybszy
  ------------------------------------
  Wklej w pasek adresu (dziala takze na telefonie):

  https://xrhehgxmaspopvvflcrn.supabase.co/rest/v1/saves?select=player_id&limit=5&apikey=sb_publishable_0aXf0Dby-fL_aOqkylCMcA_kUz7VG93

  Widzisz JSON z kodami farm -> baza zyje i czyta.
  Widzisz blad albo nic nie przychodzi -> szukaj w punkcie 7.

  SPOSOB 2: z PowerShella
  -----------------------
      $key = "sb_publishable_0aXf0Dby-fL_aOqkylCMcA_kUz7VG93"
      $h   = @{ apikey = $key; Authorization = "Bearer $key" }
      $url = "https://xrhehgxmaspopvvflcrn.supabase.co/rest/v1/saves?select=player_id,updated_at"
      Invoke-RestMethod -Uri $url -Headers $h

  Jedna konkretna ferma:
      $url = "https://xrhehgxmaspopvvflcrn.supabase.co/rest/v1/saves?player_id=eq.327733&select=player_id,updated_at"
      Invoke-RestMethod -Uri $url -Headers $h

  UWAGA: w PowerShellu 5.1 "curl" to nie jest prawdziwy curl, tylko alias
  na Invoke-WebRequest i zachowuje sie inaczej. Uzywaj Invoke-RestMethod.

  SPOSOB 3: przez GitHub Actions, bez wpisywania czegokolwiek
  -----------------------------------------------------------
      github.com/sodorn/kury/actions
      -> po lewej "Sprawdz ferme w bazie"
      -> "Run workflow" -> wpisz kod fermy -> "Run workflow"
      -> odswiez, kliknij przebieg, kliknij "sprawdz"

  Powie, czy ferma jest w bazie, kiedy byla zapisana i ile farm jest
  w ogole. Nie pokazuje zawartosci zapisu.

  SPOSOB 4: w panelu Supabase
  ---------------------------
      supabase.com/dashboard -> projekt -> SQL Editor

      select count(*) from public.saves;
      select player_id, to_timestamp(updated_at) as kiedy
      from public.saves order by updated_at desc limit 20;


================================================================================
 7. BAZA - CO SIE PSUJE I CO WTEDY
================================================================================

  OBJAW: gra mowi "Serwer nie odpowiada"
  --------------------------------------
  W panelu Kurnika, pod przyciskiem "Sprawdz polaczenie z serwerem",
  gra wypisuje dokladny powod z numerem. TEN NUMER JEST NAJWAZNIEJSZY -
  przyslij mi go, a nie sam fakt, ze nie dziala.

  Co znacza numery (to kody HTTPRequest z Godota):
      2   nie udalo sie polaczyc
      3   nie rozwiazano nazwy serwera (DNS)
      4   polaczenie zerwane
      5   blad szyfrowania TLS
      6   serwer nic nie odpowiedzial
      8   odpowiedz PRZYSZLA, ale nie dalo sie jej rozpakowac
          <- to byl blad z 21.11, naprawiony w 11.6
      13  minal czas oczekiwania

  Kody HTTP, jesli sie pojawia:
      401/403  klucz zly albo polityki RLS nie pozwalaja
      404      nie ma takiej tabeli
      409      brak klucza glownego na player_id

  PRZYCZYNA: darmowy projekt zasnal
  ---------------------------------
  Darmowy Supabase usypia projekt po TYGODNIU bez ruchu w bazie.
  Uspiony nie przyjmuje polaczen.

  Zabezpieczenie juz dziala: zadanie w GitHub Actions pinguje baze
  codziennie o 04:17 UTC. Jak przestanie dzialac, GitHub przysle Ci maila.
  Mozesz je odpalic recznie:
      github.com/sodorn/kury/actions
      -> "Utrzymaj baze Supabase przy zyciu" -> "Run workflow"

  Obudzic recznie mozna tez wchodzac do panelu Supabase i klikajac
  "Restore" / "Resume" na projekcie.

  PRZYCZYNA: tabela nie istnieje albo zle polityki
  ------------------------------------------------
  Wklej CALY plik docs/supabase.sql do SQL Editor w panelu Supabase
  i uruchom. Jest napisany tak, ze mozna go puscic ponownie bez szkody.

  Dwie rzeczy, na ktorych latwo sie przewrocic:
    - updated_at MUSI byc bigint, nie timestamptz (inaczej zapis leci 400)
    - player_id MUSI byc kluczem glownym (inaczej on_conflict leci 409)


================================================================================
 8. BAZA - KOPIA ZAPASOWA
================================================================================

  AUTOMAT (od 15.3.2): "Kopia godzinowa ferm" co godzine i "Kopia calej
  bazy" codziennie zapisuja ZASZYFROWANE kopie w PRYWATNYM repo
  sodorn/kury-backups. Stare kopie (kopie/, do 23.12.2026) leza tam
  w archiwum/kopie/. Odtwarzanie: Actions -> "Odtworz z kopii bazy".

  Recznie, z PowerShella - caly stan bazy do pliku:

      $key = "sb_publishable_0aXf0Dby-fL_aOqkylCMcA_kUz7VG93"
      $h   = @{ apikey = $key; Authorization = "Bearer $key" }
      $url = "https://xrhehgxmaspopvvflcrn.supabase.co/rest/v1/saves?select=*"
      $data = Invoke-RestMethod -Uri $url -Headers $h
      $stamp = Get-Date -Format "yyyy-MM-dd_HHmm"
      $data | ConvertTo-Json -Depth 20 | Out-File "D:\GIT\kopie\saves_$stamp.json" -Encoding utf8

  Recznie, z panelu Supabase:
      SQL Editor -> select * from public.saves;  -> przycisk pobrania CSV


================================================================================
 8a. JAK GRA ZAPISUJE (od 13.6.0)
================================================================================

  - Co 8 s (i przy wyjsciu z karty) zapis lokalny + wysylka na serwer.
  - Kolumna updated_at to "stempel" wiersza. Gra pamieta stempel, od
    ktorego wyszla, i nadpisuje wiersz TYLKO, gdy na serwerze dalej lezy
    ten sam stempel (PATCH ...&updated_at=eq.<stempel>).
  - Ktos zapisal w miedzyczasie (drugi telefon, stara karta, stara wersja
    gry)? Serwer zwraca 0 wierszy -> gra wczytuje nowszy stan z serwera
    i pokazuje "Ferma byla zmieniona na innym urzadzeniu".
  - Do pierwszego udanego pobrania z serwera gra nic nie wysyla.
  - Wczesniej (do 13.5) wygrywal zegar urzadzenia - stara karta zapisywala
    sie ze swiezym czasem i cofala ferme (tak stracila stan 784697).


================================================================================
 8b. FERMA ADMINA (kod 000000) I ROZKAZY
================================================================================

  Pasek przyciskow na dole ekranu fermy 000000:
    +1000 zl, Przywolaj lisa, Lis na innej fermie, Zaraza na innej fermie,
    Prezent, Rzuc urok, Zabij psa, Wywolaj zaraze, Dzien, Noc, Auto.

  Prezent   - lista ferm (nazwa + kod) -> kwota -> gracz dostaje pieniadze
              i okienko "prezent od fermy <nazwa fermy admina>". 7 dni.
  Rzuc urok - lista ferm -> potwierdzenie -> zaraza wg normalnej mechaniki
              choroby. 6 h.
  Lis/Zaraza na innej fermie - wpisanie kodu z klawiatury.

  Admin w panelu osiagniec widzi nazwy I kody ferm. Gracze - tylko nazwy.

  Jak to dziala: rozkaz to wiersz "<rodzaj>_<kod>" w tabeli saves
  (lis_, zaraza_, naprawa_, prezent_). Gra gracza pyta o rozkazy co
  minute i wykonuje kazdy raz. Dwa rozkazy tego samego rodzaju na te
  sama ferme przed jej wejsciem do gry -> dojdzie tylko ostatni.

  Bez gry: Actions -> "Rozkaz dla fermy" -> Run workflow:
    rodzaj naprawa, kod 784697,
    dane {"coop_level": 2, "incubator_level": 2, "hens": {"leghorn": 7}}
  naprawa: poziomy tylko w gore, kury dokladane, "money" dodaje zlote.


================================================================================
 9. CZEGO NIE ROBIC
================================================================================

  - Nie wpisuj do backend.json klucza sb_secret_... Tylko publishable.
  - Nie rob "git push --force" na galezi main ani na galeziach v*.
    Force jest dopuszczalny WYLACZNIE na gh-pages (to sama zbudowana gra).
  - Nie kasuj galezi v* - to jedyne zamrozone kopie wydan.
  - Nie zmieniaj typu kolumny updated_at na timestamptz.
  - Nie kasuj polityk RLS "zeby bylo prosciej" - bez nich gra przestaje
    czytac i pisac.
```

## 4. Wersje i cofanie się do nich

Ściągawka na wypadek, gdyby nowa wersja okazała się gorsza od poprzedniej.
Wszystko tutaj działa w PowerShellu na Windowsie, w katalogu `D:\GIT\kury`.

### Ważne punkty

- **12.31 — ostatnia wersja przed 13.0.** Commit `36eb94e`, gałąź
  `v12.31-final-przed-13`. Powrót: `git checkout v12.31-final-przed-13`.

### Jak numerujemy

```
11.6
│  └─ druga cyfra: każde wydanie (poprawki, interfejs, balans)
└──── pierwsza: zmiana formatu zapisu — uwaga na stare farmy
```

Każde wydanie dostaje gałąź `vNUMER-krótki-opis`, na przykład
`v11.6-rozpakowanie-odpowiedzi`. Gałąź jest zamrożona: `main` idzie dalej,
ona zostaje tam, gdzie była.

Numer widać na dole ekranu powitalnego w grze. Jeśli tam jest co innego,
niż się spodziewasz, przeglądarka podsunęła starą wersję z pamięci —
wtedy `Ctrl+Shift+R`.

### Jakie wersje w ogóle są

```
git fetch
git branch -r
```

### Chcę tylko zobaczyć starą wersję u siebie

```
git checkout v11.5-do-testow
```

Powrót do najnowszej:

```
git checkout main
```

Jeśli git narzeka, że nadpisze lokalne zmiany (najczęściej `project.godot`,
bo edytor Godota dopisuje tam swoje), to najpierw:

```
git checkout -- project.godot
```

### Chcę cofnąć GRĘ NA STRONIE do starszej wersji

To jest ten ważny przypadek — gdy na `sodorn.github.io/kury` coś jest
zepsute, a Claude akurat nie odpowiada.

Nie trzeba niczego budować. Gałąź `gh-pages` trzyma **gotową, zbudowaną grę
z każdego wydania osobno**. Wystarczy cofnąć ją na wcześniejszy wpis.

```
git fetch
git checkout gh-pages
git log --oneline -10
```

Zobaczysz listę w stylu:

```
cf2253f Wersja 11.6 na GitHub Pages
4003a82 Wersja 11.5 na GitHub Pages
3f65932 Wersja 11.4 na GitHub Pages (poprawka ponownego wczytania kodu)
```

Wybierz wersję, do której chcesz wrócić, i weź jej skrót z lewej:

```
git reset --hard 4003a82
git push --force origin gh-pages
git checkout main
```

Po minucie (tyle GitHub buduje stronę) `sodorn.github.io/kury` chodzi na
11.5. Zrób `Ctrl+Shift+R` i sprawdź numer na dole ekranu powitalnego.

#### Co to psuje, a czego nie

- `--force` przepisuje historię gałęzi `gh-pages`. To jest branch z samym
  zbudowaną grą, nie ze źródłami — nic z Twojej pracy tam nie ginie.
- Kod źródłowy (`main` i gałęzie `v*`) zostaje nietknięty.
- **Farmy graczy zostają nietknięte.** Zapisy leżą w Supabase, nie w grze.
  Cofnięcie strony nie kasuje niczyjej farmy.
- Jedyny wyjątek: gdyby kiedyś zmienił się format zapisu (pierwsza cyfra
  wersji), starsza gra może nie zrozumieć nowszych zapisów. Dlatego ta
  cyfra w ogóle istnieje.

### Jak wrócić do przodu

Nic nie jest stracone — nowsze wydanie nadal siedzi w gałęzi `vNUMER-...`
i w `main`. Powiedz Claude'owi „wróć na 11.6", albo zbuduj ponownie
z `main` i wypchnij na `gh-pages` tą samą metodą co wyżej.

## 5. Serwer na zapisy gry — instrukcja krok po kroku

Po co: żeby postęp gry nie siedział w przeglądarce, tylko na serwerze.
Wtedy ta sama ferma działa na telefonie i na komputerze, a wyczyszczenie
przeglądarki niczego nie kasuje.

Czas: około 20 minut. Nie trzeba karty kredytowej.

---

### Czy to jest darmowe i wieczne?

Darmowe — tak. Wieczne — prawie, ale jest jeden haczyk.

Plan Free w Supabase jest stały i nie wymaga karty. Dostajesz dwa projekty,
500 MB bazy, 5 GB transferu miesięcznie. Zapis gry to jakieś 2 KB, więc
500 MB starczy na około 250 tysięcy zapisów. Limitów nie dotkniesz.

**Haczyk: projekt na planie Free zostaje wstrzymany po 7 dniach bez ruchu
w bazie.** Liczy się każde zapytanie do bazy — czyli każde wejście do gry.
Jeśli ty albo dziewczyna zagracie choć raz w tygodniu, projekt nigdy się
nie wstrzyma. Jeśli odpuścicie na dwa tygodnie, projekt zaśnie: dane
zostają, ale baza przestaje odpowiadać, dopóki nie klikniesz "Restore"
w panelu. Od wstrzymania rusza 90-dniowy licznik do skasowania projektu.

Czyli: gra raz w tygodniu = działa w nieskończoność za darmo.
Dłuższa przerwa = jedno kliknięcie po powrocie.

Jeśli kiedyś to zacznie przeszkadzać, Pro za 25 USD miesięcznie znosi
wstrzymywanie. Dla gry dla dwóch osób to wyrzucanie pieniędzy.

---

### Krok 1 — załóż konto

1. Wejdź na https://supabase.com
2. Kliknij **Start your project** (prawy górny róg).
3. Zaloguj się przez GitHub — masz już konto `sodorn`, więc to jedno
   kliknięcie. Pojawi się ekran "Authorize Supabase" → **Authorize**.

### Krok 2 — stwórz projekt

1. Kliknij **New project**.
2. Jeśli poprosi o organizację: **New organization**, nazwa dowolna
   (np. `sodorn`), plan **Free**.
3. Wypełnij:
   - **Name:** `kury`
   - **Database Password:** kliknij **Generate a password** i zapisz je
     w menedżerze haseł. Do gry nie będzie potrzebne, ale bez niego nie
     wejdziesz później do bazy przez SQL-a z zewnątrz.
   - **Region:** `Central EU (Frankfurt)` — najbliżej Polski.
4. **Create new project**. Stawianie bazy trwa 2-3 minuty.

### Krok 3 — stwórz tabelę

1. W lewym menu kliknij ikonę **SQL Editor** (kartka z napisem SQL).
2. Kliknij **New query**.
3. Wklej dokładnie to:

```sql
create table if not exists public.saves (
  player_id  text primary key,
  payload    jsonb not null,
  updated_at bigint not null default (extract(epoch from now())::bigint)
);

alter table public.saves enable row level security;

create policy "gra moze czytac swoj zapis"
  on public.saves for select
  using (true);

create policy "gra moze zapisywac"
  on public.saves for insert
  with check (true);

create policy "gra moze nadpisywac"
  on public.saves for update
  using (true) with check (true);
```

4. Kliknij **Run** (albo Ctrl+Enter). Na dole ma się pojawić
   **Success. No rows returned**. Jeśli jest czerwony błąd — zrób zrzut
   ekranu i wyślij mi.

To samo siedzi w pliku `docs/supabase.sql` w repo, gdybyś wolał
wkleić z pliku.

### Krok 4 — przepisz mi dwie rzeczy

1. W lewym menu na dole: **Project Settings** (zębatka).
2. Wejdź w **API Keys** (albo **API**, zależnie od wersji panelu).
3. Skopiuj i wyślij mi:

```
Project URL:  https://xxxxxxxxxxxx.supabase.co
anon public:  eyJhbGciOi... (długi ciąg znaków)
```

**Klucz `anon public` wyślij spokojnie — jest przeznaczony do tego, żeby
siedzieć w aplikacji u gracza.** Natomiast klucza oznaczonego
`service_role` / `secret` NIE wysyłaj nigdzie i nikomu. Ten jeden daje
pełną władzę nad bazą.

### Krok 5 — reszta jest po mojej stronie

Wpiszę te dwie wartości do `data/backend.json`, przestawię `enabled` na
`true`, przebuduję grę i wgram na stronę. Potem sprawdzę w prawdziwej
przeglądarce, czy zapis faktycznie ląduje na serwerze — tak jak przy
poprzednich etapach, na atrapie serwera.

---

### Jak to będzie działać od strony gracza

Każde urządzenie dostaje przy pierwszym uruchomieniu **kod fermy** —
coś w rodzaju `7K73-ABGC-63CK`. Widać go w Magazynie. Kod jest
identyfikatorem konta: kto go zna, ten ma dostęp do tej fermy.

Żeby grać tą samą fermą na telefonie i na komputerze, trzeba będzie
przepisać kod z jednego urządzenia na drugie. **Okienka do wpisania kodu
jeszcze nie ma** — to następna rzecz do zrobienia po podpięciu serwera.
Bez niego każde urządzenie ma własną, osobną fermę, tyle że trzymaną
na serwerze zamiast w przeglądarce.

Uwaga na przyszłość, o której pamiętam: przy wpisywaniu cudzego kodu na
urządzeniu, które ma nowszy zapis lokalny, trzeba wymusić pobranie
z serwera — inaczej wygra lokalny i przepisze cudzą fermę. Zrobię to
przy okazji tego okienka.

---

### Gdyby Supabase ci nie pasował

Gra gada z serwerem zwykłym HTTP-em (POST i GET z JSON-em). Supabase
jest tylko najprostszą opcją bez stawiania czegokolwiek. Pod ten sam
adres można podstawić własny serwer — jeśli masz gdzieś VPS-a albo
chcesz to trzymać u siebie, powiedz, przepiszę adres i napiszę
kilkadziesiąt linii backendu. Protokół jest w `services/cloud.gd`.

---

### Darmowy Supabase zasypia — i co z tym zrobiłem (wersja 11.4)

Darmowy projekt Supabase **usypia po tygodniu bez ruchu w bazie**. Uśpiona
baza nie przyjmuje żadnych połączeń, więc gra pokazuje „serwer nie
odpowiada" i nie da się wczytać fermy z kodu. Po Twoim pomyśle, żeby
pingować bazę automatycznie, wstawiłem do repozytorium zadanie, które to
robi za nas:

**Plik:** `.github/workflows/supabase-keepalive.yml`

Co robi: raz dziennie o 04:17 UTC wysyła jedno zapytanie do tabeli
`saves`. Czyta adres i klucz prosto z `data/backend.json`, więc jeśli
kiedyś przeniesiesz bazę gdzie indziej, zadanie samo pójdzie za nią —
nie ma nic do poprawienia w dwóch miejscach.

Jeśli baza nie odpowie poprawnie, zadanie kończy się błędem, a GitHub
przyśle Ci maila. To znaczy, że dostaniesz ostrzeżenie **zanim** projekt
zaśnie na dobre, a nie dopiero wtedy, gdy ktoś nie będzie mógł wczytać
fermy.

#### Jak sprawdzić, że działa (klikalnie, bez zgadywania)

1. Wejdź na `https://github.com/sodorn/kury/actions`
2. Po lewej kliknij **„Utrzymaj bazę Supabase przy życiu"**
3. Po prawej kliknij szary przycisk **„Run workflow"**, a potem zielony
   **„Run workflow"** w rozwiniętym okienku
4. Odśwież stronę. Pojawi się nowy wpis na liście. Kliknij w niego,
   potem w **„ping"** — zobaczysz linijkę `HTTP 200` i zdanie
   „Baza odpowiada".

Jeśli zamiast tego zobaczysz `HTTP 000` albo czerwony krzyżyk —
to znaczy, że baza już śpi albo klucz jest zły. Przyślij mi zrzut
ekranu z tej strony, tam jest napisany dokładny powód.

#### Czego to NIE naprawia

To zadanie trzyma bazę obudzoną. Nie tworzy kopii zapasowej zapisów —
jeśli kiedyś skasujesz tabelę albo Supabase coś zgubi, fermy przepadają.
Osobna kopia zapasowa jest na liście do zrobienia
(`POMYSLY_BUGI_SUGESTIE.TXT`, punkt 4.3).

## 6. Snapshoty ferm co godzinę — instrukcja krok po kroku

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

### Jak wkleić zapytanie

1. Wejdź na https://supabase.com/dashboard i otwórz projekt gry.
2. Po lewej: **SQL Editor** → **New query**.
3. Wklej JEDEN krok, kliknij **Run** (albo Ctrl+Enter).
4. Na dole pojawi się wynik albo komunikat. Zielone „Success” = dobrze.
5. Następny krok wklejasz w to samo okno (zastąp poprzedni tekst).

Każdy krok można bezpiecznie uruchomić drugi raz.

### Krok 1 — włącz zegar w bazie (pg_cron)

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

### Krok 2 — tabela na kopie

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

### Krok 3 — funkcja robiąca kopię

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

### Krok 4 — pierwsza kopia ręcznie (próba)

```sql
-- Proba reczna: zwraca liczbe skopiowanych ferm (dzis ok. 28).
select public.snapshot_ferm();
```

Oczekiwany wynik: jedna liczba — ile ferm skopiowano (dziś ok. 28).
W Table Editor → `saves_snapshots` zobaczysz tyle samo wierszy.

### Krok 5 — uruchamiaj co godzinę

```sql
-- Zadanie co godzine, w 5. minucie (UTC).
select cron.schedule('snapshot-ferm-co-godzine', '5 * * * *',
                     $$select public.snapshot_ferm()$$);
```

Oczekiwany wynik: jedna liczba (numer zadania, np. 1). `5 * * * *` znaczy
„w 5. minucie każdej godziny” (czyli 14:05, 15:05, 16:05...).

### Krok 6 — sprawdzenie (po pierwszej pełnej godzinie)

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

### Awaria: przywrócenie fermy z kopii ręcznie w SQL (prościej: rozdział 2)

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

### Wyłączenie

```sql
select cron.unschedule('snapshot-ferm-co-godzine');
```

Źródła: supabase.com/docs/guides/cron, supabase.com/docs/guides/database/extensions/pgcron

### 15.2.1: JEDNO wklejenie - kopie co 15 min + wyniki konkursów co 5 min

Cały SQL jest w pliku `docs/sql/15.2.1_kopie_i_konkursy.sql` (w repo na
GitHubie: otwórz plik → przycisk **Copy raw file**). Wklej go w **SQL
Editor** → **New query** → **Run**. Zawiera kroki A-D z sekcji niżej (kopie)
i funkcję wyników konkursów. Można wkleić drugi raz - nic się nie zdubluje.
Na końcu wynik: dwa wiersze `konkursy-wyniki-co-5-min` i
`snapshot-ferm-co-15-min`, oba `true`. Sprawdzone 17.12 na lokalnym
PostgreSQL 16 (ta sama wersja co Supabase) z atrapą pg_cron.

### 15.2.0 (BK1): kopie co 15 minut, tylko to, co się zmieniło

Dlaczego: kopia co godzinę kopiowała CAŁĄ tabelę (dziś ok. 1 MB), czyli
7 dni ≈ 170 MB. Co 15 minut w ten sam sposób byłoby ≈ 690 MB — więcej niż
darmowe 500 MB. Nowa funkcja kopiuje tylko fermy, które się zmieniły od
ostatniej kopii (fermy, na których nikt nie gra, nie zajmują miejsca).
Każda ferma ma więc kopię „co 15 minut, gdy się zmienia”, przez 7 dni.
Najnowsza kopia fermy zostaje zawsze, nawet starsza niż 7 dni.
Przywracanie (rozdział 2 i SQL wyżej) działa bez zmian: bierze najnowszą
kopię fermy sprzed wskazanej godziny.

Wklej w **SQL Editor** → **New query** po kolei (każdy krok osobno, **Run**).

Krok A — szybkie wyszukiwanie kopii po czasie zapisu:

```sql
create index if not exists saves_snapshots_farm_saved
  on public.saves_snapshots (player_id, updated_at);
```

Krok B — nowa funkcja kopii (zastępuje starą, ta sama nazwa):

```sql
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
```

Krok C — próba (zwraca liczbę skopiowanych ferm; zaraz po starej kopii może
być 0 albo kilka — to dobrze):

```sql
select public.snapshot_ferm();
```

Krok D — zegar: co 15 minut zamiast co godzinę:

```sql
select cron.unschedule(jobid) from cron.job
 where jobname = 'snapshot-ferm-co-godzine';
select cron.schedule('snapshot-ferm-co-15-min', '*/15 * * * *',
                     $$select public.snapshot_ferm()$$);
```

Sprawdzenie po pół godzinie: `select jobname, schedule, active from cron.job;`
→ `snapshot-ferm-co-15-min`, `*/15 * * * *`, `true`; oraz zapytanie z kroku 6
wyżej (`status = succeeded`).

Cofnięcie (powrót do kopii co godzinę): wklej jeszcze raz SQL z kroku 3
i kroku 5 wyżej (stara funkcja i harmonogram), a potem:

```sql
select cron.unschedule(jobid) from cron.job
 where jobname = 'snapshot-ferm-co-15-min';
```

