# ZADANIA — plan dalszych wersji

Wszystkie pomysły, zadania i następne kroki do gry. Właściciel dopisuje tu
pomysły „od czapy” (albo prosi o to Claude), a przed kolejną wersją przeglądamy
listę i wdrażamy całe etapy naraz — bez commitów co chwilę z drobiazgami.

Zasady:
- WSZYSTKO, co nie jest jeszcze zrobione (pomysly, uwagi, bledy, decyzje do
  podjecia), trafia do tego pliku od razu - zeby nic nie zginelo.
- Najpierw planujemy, potem wdrażamy całym etapem.
- Nowe pomysły trafiają do sekcji „SKRZYNKA” na dole; przy przeglądzie
  przenosimy je do właściwego etapu albo odrzucamy (z powodem).
- Zrobione pozycje przenosimy do PROJECT_STATE.md i usuwamy stąd.
- Kolejność etapów: od najmniejszej roboty i największego zysku.

Stan na 29.11.2026: wersja 13.7.0 (nowy system czasu, tempo admina, suwak/klik). Wczesniej 13.6.0 (nazwy ferm, prezent, urok, bezpieczny zapis).
Wczesniej 13.5.0 (wyglad budynkow wedlug poziomow). Wczesniej 13.4.0 (pochod kur, drzwi kurnika).
Wczesniej 13.3.0 (owczarek i kangal, nazwy poziomow).
Wczesniej 13.2.0 (lis schowany w krzakach). Wczesniej 13.1.0
(zasady i przyciski) - szczegoly w release_notes/.
Wczesniej 13.0.5 (psy wedlug skutecznosci 50/65/80/90/~99%,
ceny rynkowe, kangal zamiast teriera). Wczesniej 13.0.4 (lis zabija 30-100% stada, w krzakach
odskakuje do innych krzakow i wraca po 2-6 min, w nocy wchodzi do
kurnika). Wczesniej 13.0.3 (piec psow z nazwami wlasciciela,
pies biegnie glowa do przodu). Wczesniej 13.0.2 (ploty z kazdej strony wedlug poziomu,
wiecej krzakow, prawdziwa niesnosc ras, zycie lisa 5-50 z czerwonym
paskiem). Wczesniej 13.1.1 (lis w krzakach do klikania, poprawki
admina). Wczesniej 13.0.1 (poprawki po 13.2; numer na prosbe
wlasciciela). Wczesniej 13.2 (magazyny skokami: 200 / 1 000 / 3 000 /
10 000 / 25 000 / 60 000 / 150 000 / 350 000 / 800 000 / 2 000 000 jaj). Kopia linii 12: gałąź
`v12.31-final-przed-13` (12.31, commit 36eb94e).

---------------------------------------------------------------------------

## PROGRAM WDROZENIA 13.8.0 (zaakceptowany z uwagami 29.11, 16:34)

Wlasciciel: "Jeszcze nic nie wdrazamy" - ponizej program i checklista.
Wdrozenie dopiero na jego sygnal.

CO ZMIENIAMY
P1. Dokumentacja (przeglad zrobiony 29.11):
      README.md                   krotko: co to jest, mapa plikow
      ZADANIA.md                  tylko kolejka: zatwierdzone, nastepne
      POMYSLY.md                  pomysly bez decyzji (C2-C7, F, G, A11,
                                  stare POMYSLY 3-7, SKRZYNKA bez decyzji)
      PODRECZNIK_GRACZA.txt       zamiast INSTRUKCJA.txt (ASCII, generator
                                  tools/gen_podrecznik.py), caly przejrzany;
                                  nowe: nazwy ferm, Opcje, suwak/klik, czas
                                  natury i tempo, prezenty i uroki
      DOKUMENTACJA_TECHNICZNA.md  zamiast .txt (Markdown), wszystkie 17
                                  rozdzialow przejrzane; czas.json opisany
                                  wprost (bez warstwy zgodnosci w dane.py);
                                  rozkazy, ustawienia_gry, zapis warunkowy,
                                  nazwy, suwak/klik
      PODRECZNIK_ADMINA.md        NOWY: SCIAGAWKA.md + INSTRUKCJA_SERWER.md
                                  + WERSJE.md + docs/SNAPSHOTY.md: ferma
                                  000000, Actions, cofanie wersji, pliki do
                                  samodzielnej edycji, serwer, kopie
      PROJECT_STATE.md            z 1845 do ok. 100 wierszy (stan, zasady
                                  pracy, wskazniki; historia w git
                                  i release_notes/)
    Usuwamy: UWAGI.md, WERSJE.md, SCIAGAWKA.md, INSTRUKCJA_SERWER.md,
      docs/BOT_24H_12.18.txt, tools/supabase_setup.sql (STARSZA kopia -
      aktualna jest docs/supabase.sql), tools/balance_model.py,
      tools/economy_model.py, tools/upgrade_pacing.py, INSTRUKCJA.txt,
      DOKUMENTACJA_TECHNICZNA.txt, propozycje/ (po wdrozeniu grafik).
P2/P3. OBRAZKI (miniaturki kur i kogutow, portrety w Osiagnieciach) -
    PRZESUNIETE na pozniej (wlasciciel 29.11 23:42). Prompty dla ChatGPT
    i obecne obrazki leza na Dysku wlasciciela.
P4. Male rzeczy:
    A6  Martwe kury leza do doby; lopata = pochowaj wszystkie; ofiary
        zarazy zielonkawe, bez krwi.
    A8  Wyzszy magazyn wydluza psucie jaj (do 3 x na najwyzszym).
    A9  Lis bez psa i plotu grasuje 2 x dluzej.
    B2a "Wczytaj ferme z kodu" z panelu kurnika do Opcji.
    B2c Opcja "Stale godziny dnia i nocy" (7:00-20:00, do zmiany).
    T1  (wlasciciel 29.11 23:07) Panel "Tempo gry" (admin): przyciski
        "-" / "+" maja zmieniac tempo o DOKLADNIE 1 (dzis x0,8 / x1,25 -
        wychodza nierowne liczby jak x59). Wartosci zawsze calkowite;
        ÷2 / x2 tez zaokraglane do calosci (najmniej 1). Test.
    Z1  (wlasciciel 29.11 23:07, "mam doniesienia, ze jest inaczej")
        Zaraza NIGDY nie dotyka szczepionych kur. Sprawdzic wszystkie
        drogi: start ogniska, zarazanie, mutacja na inna rase, admin
        "Wywolaj zaraze" / "Rzuc urok" (Game._summon_outbreak), nadrabianie
        nieobecnosci. Podejrzenie do sprawdzenia: pisklęta szczepionej
        fermy dorastaja NIESZCZEPIONE - gracz moze myslec, ze cale stado
        jest szczepione. Test na kazda droge.
    Z2  Zaraza nigdy nie ZACZYNA sie od pisklat (ognisko tylko w doroslych).
    Z3  Pisklęta moga sie zarazic od chorych kur SWOJEJ rasy (to samo
        zarazanie co u doroslych); zarazone pisklę ZAWSZE zdycha (po
        czasie choroby, bez szansy na wyzdrowienie). Pokazac chore pisklę
        na wybiegu/w panelu; zwloki jak u kur. Testy.
    M1  (wlasciciel 29.11 17:14) Rozbudowa magazynu NIE wymaga juz
        oproznienia magazynu z jaj - za bardzo utrudnia gre. Usunac warunek
        z Game.upgrade_block_reason (noc i inne blokady zostaja), poprawic
        teksty w strings.csv, testy i podrecznik.
P6. Dobrane z kolejki 29.11 23:44 (wazne, malo pracy):
    A2  "Doplata z ARiMR": ferma bez kur i bez pieniedzy na 2 kury
        i koguta najtanszej rasy - raz na dobe darmowy zestaw startowy
        (2 leghorny + kogut + worek paszy). Wazne po spowolnieniu gry.
    B3  Samouczek przy nowej fermie: kilka okienek po kolei (jaja ->
        sklep -> pasza -> kogut -> inkubator -> lis -> zaraza -> noc)
        + przycisk "?" w Opcjach do ponownego obejrzenia.
    D4  Przycisk "Przywroc ferme" w GitHub Actions (kod + data/godzina ->
        najblizsza kopia z saves_snapshots). Wymaga od wlasciciela
        sekretu SUPABASE_SERVICE_KEY w ustawieniach repo (klucza NIE
        wklejac do czatu).
    L1  Pasek zycia lisa przy krawedzi ekranu bywa uciety - przesuwac do
        srodka (SKRZYNKA 13.0.4).
    E1b Pies przy zmianie kierunku odwraca sie jak lis (jak karta).
P5. Snapshoty co godzine: robi WLASCICIEL wg docs/SNAPSHOTY.md (SQL
    sprawdzony na lokalnym PostgreSQL 16; pg_cron sprawdzi krok 6).
    Po nich: D4 "Przywroc ferme" jako GitHub Action (wymaga klucza
    serwisowego w sekretach GitHuba) - w kolejnej wersji.

CHECKLISTA WDROZENIA 13.8.0
  [ ] P4 A6, A8, A9, B2a, B2c, M1, T1, Z1, Z2, Z3 + testy logiki do kazdego
  [ ] P6 A2, B3, D4 (+ sekret od wlasciciela), L1, E1b + testy
  [ ] P1 nowe pliki, generatory (gen_podrecznik.py, gen_dokumentacja -> .md),
      test "podrecznik aktualny", CI (buduj-i-wdroz.yml: nazwy plikow,
      paths-ignore), usuniete smieci, brak martwych odnosnikow (grep)
  [ ] wersja 13.8.0 w game_data.gd i project.godot
  [ ] testy logiki 0 bledow (takze KURY_BEZ_SERWERA=1), test dymny OK
  [ ] release_notes/13.8.0_<data>_<godzina>.md, PROJECT_STATE.md
  [ ] commit + push, galaz v13.8.0-..., CI zielone
  [ ] version.json na gh-pages = 13.8.0.N, paczka zawiera nowe pliki
  [ ] krotka odpowiedz dla wlasciciela

## PLAN WDROZENIA 29.11 (z notatki wlasciciela "v13.1.0" + przeglad tygodnia)

Kazda wersja ma plik w release_notes/ (nazwa wersji, data, godzina).
Status: [ ] do zrobienia, [x] zrobione (z numerem wersji).

Juz bylo zrobione przed ta notatka (dla porzadku):
- [x] Lis w krzakach odskakuje do innych krzakow, wraca po 2-6 min (13.0.4)
- [x] Lis zabija 30-100% stada, Gauss, 5% rzezi (13.0.4; rzez tylko bez psa)
- [x] Plot losowany dopiero gdy lis z krzakow dojdzie pod plot (od 12.x) -
      na zywo tak jest; w tle (gra zamknieta) krzakow nie ma, od razu plot.

### 13.1.0 - zasady gry i przyciski
- [x] (13.1.0) Opcje (zebatka): wersja gry + kod fermy (pierwszy krok B1/B2a)
- [x] (13.1.0) release_notes/ + podsumowanie wersji 13.0.x
- [x] (13.1.0) Magazyn: rozbudowa tylko gdy pusty (0 jaj i 0 paszy)
- [x] (13.1.0) Rozbudowy (wszystkie budynki, plot, pies) tylko za dnia
- [x] (13.1.0) Sklep: "Sprzedaj 80% kur" pod "Sprzedaj 80% jaj" - 80% kur i 80%
      kogutow kazdej rasy, zostaje min. 3 kury i 1 kogut kazdej rasy
- [x] (13.1.0) Lis w nocy: najwyzej raz na noc, szansa = 1% na kure (10 kur 10%,
      20 kur 20%...), najwyzej 90%
- [x] (13.1.0) W nocy kurnik dziala jak plot: poziom kurnika 1 = 10% ... 10 = 100%
- [x] (13.1.0) Zaraza: powyzej 50 kur szansa wybuchu i tempo roznoszenia rosna
      wykladniczo (100 kur ~100x czesciej niz 20); gdy rasa wymrze, zaraza
      przeskakuje na inna rase i mutuje (szybciej, grozniej); po drugim
      przeskoku smiertelnosc 100%
- [x] (13.1.0) Przyciski pasza/jaja: kup zielone po lewej, sprzedaj zolte po prawej,
      male ilosci u gory, wieksze nizej; nowe: "Kup 10 T paszy" (suwak)
      i "Sprzedaj wszystkie jaja"
- [x] (13.1.0) Duze liczby skrocone: 50 T paszy, 500k zl, 12k jaj
- [x] (13.1.0) Pasek zycia lisa nie wychodzi poza ekran (skrzynka 13.0.4)
- [x] (13.1.0) A5: w nocy "Kury spia do 7:12" (godzina wschodu)

### 13.2.0 - lis schowany w krzakach (pomysl 5.7 + notatka)
- [x] (13.2.0) Lis w krzaku niewidoczny albo wystaje (losowo)
- [x] (13.2.0) Klik w krzak = krzak sie trzesie; jesli lis tam jest - wyskakuje
- [x] (13.2.0) Po wyskoczeniu: bicie palcem (pasek zycia), trafiony skacze do innego
      krzaka; psy i plot jak dotad
- [x] (13.2.0) Pies (owczarek+) naprawde biegnie do krzaka i goni lisa - zamiast
      samego napisu

### 13.3.0 - psy i nazwy poziomow
- [x] (13.3.0) Owczarek: czarny podpalany, kanciasty, zgrabny (nowy rysunek)
- [x] (13.3.0) Kangal: wiekszy, jasny plowy, czarna maska, kolczatka (nowy rysunek)
- [x] (13.3.0) Nazwy poziomow kurnika, magazynu, inkubatora rosna z poziomem
      (najwyzszy inkubator nie moze byc "mala wylegarnia"); zabawne nazwy
      na dole (A7)

### 13.4.0 - pochod kur
- [x] (13.4.0) Kury chodza trasa: z kurnika, zygzakiem dookola wybiegu, z powrotem
- [x] (13.4.0) Na wybiegu naraz najwyzej 40, reszta czeka w kurniku i wychodzi po
      kolei - kazda kura to prawdziwy obiekt (sznurek przy 200 kurach)
- [x] (13.4.0) Rano drzwi kurnika sie otwieraja i kury wychodza, drzwi zostaja
      otwarte; wieczorem kury wracaja i drzwi zamykaja sie po ostatniej

### 13.5.0 - wyglad budynkow wedlug poziomow (E1)
- [x] (13.5.0) Kazdy z 10 poziomow kurnika, magazynu i inkubatora ma wlasny
      rysunek pasujacy do nazwy (od budy z palet do palacyku)

### 13.6.0 - nazwy ferm, prezent, urok, bezpieczny zapis (notatka 29.11 12:29)
- [x] (13.6.0) PRIORYTET: zapis na serwer warunkowy (stempel updated_at) -
      stara karta/urzadzenie nie cofa juz fermy; nic nie leci przed
      pierwszym pobraniem; zapis co 8 s (czesciej niz zadane 1 min)
- [x] (13.6.0) PRIORYTET: naprawa fermy 784697 (kurnik poziom 2 "drewniany
      kurnik", inkubator 1->2, +7 kur leghorn/rhode/szabo) - rozkaz
      "naprawa_784697", dziala po wejsciu gracza na 13.6.0 (do 7 dni)
- [x] (13.6.0) Opcje -> "Nazwij ferme"; inni widza tylko nazwe (albo "Ferma
      Bez Nazwy"), admin nazwy i kody
- [x] (13.6.0) Admin: "Prezent" (lista ferm -> kwota) i "Rzuc urok" (lista
      ferm -> zaraza)
- [x] (13.6.0) Workflow "Rozkaz dla fermy" (naprawa/prezent/zaraza/lis bez gry)
- [x] (13.6.0) Poradniki: INSTRUKCJA.txt (gen_instrukcja.py), SCIAGAWKA.md 8/8a/8b

Dalej (bez zmian): A2, A3, A6, A8, A9?, A11, B (reszta), C, C2, C3, D, E1a,
E1b (kundle), E2, F, G (prezenty i uroki dla graczy), T (nowy system czasu).

---------------------------------------------------------------------------

## ETAP A — małe rzeczy, decyzje już zapadły (ok. 1 sesja)

A2. Ochrona przed bankructwem nieaktywnych: „dopłata z ARiMR” — gdy na
    fermie nie ma ani jednej kury, a pieniędzy nie starcza na 2 kury
    i koguta najtańszej rasy, raz na dobę darmowy zestaw startowy
    (2 leghorny + kogut + worek paszy). Bez zarabiania na tym.
A3. Pasza: na razie BEZ zmian zużycia (na jajo w grze kura je już ~3,5 raza
    mniej niż w realu, ok. 43 g vs ok. 150 g). Noc (13.1) tnie zużycie
    o kilka godzin na dobę. Wrócić po tygodniu gry z nocą: jeśli dalej za
    drogo — zmniejszyć 1,5–2 razy (feed_per_hen_minute w balance.json).
(A4 ZROBIONE w 13.0.4: w nocy lis wchodzi do kurnika.)
A5. Noc w interfejsie: ikonka księżyca / napis „Kury śpią do 7:12”
    (godzina wschodu z Daylight), żeby gracz wiedział, czemu wybieg pusty.

A6. Martwe kury leza do doby; ikonka lopaty (brazowa, lewy dolny rog,
    w krzakach) = pochowaj wszystkie. Ofiary zarazy w calosci, bez krwi,
    zgnilozielone; ofiary lisa jak teraz.
A7. (CZESCIOWO w 13.3.0: kamper, szopa kryta papa, zardzewialy Zuk, kurzy
    palacyk, jajeczny palac.) Niewykorzystane pomysly wlasciciela: "stary
    namiot wojskowy", "rozpadajaca sie chata z bali" - do decyzji, czy
    podmienic ktorys niski poziom.

A8. Magazyn wydluza czas, po jakim jaja sie psuja: rosnie lagodnie z
    poziomem, na najwyzszym 3 x czas poczatkowy (np. mnoznik 1,0 ... 3,0).
A9. Lis bez ochrony grasuje 2 x dluzej (wiecej ofiar bez psa i plotu) -
    razem z nowa drabinka psow (A10), sprawdzic botem.
(A10 ZROBIONE w 13.0.3: piec psow z nazwami wlasciciela - patrz PROJECT_STATE.)
A11. Gesi-straznicy (pomysl wlasciciela): realnie gesi glosno alarmuja na
    lisa i czesto go odstraszaja same - gesi sa duze i agresywne. Propozycja:
    gesi kupowane jak pies; gdy lis sie czai, gesi gegaja (dzwiek + ikonka)
    i z szansa X% same przeganiaja go jeszcze w krzakach; do tego alarm
    wydluza czas czajenia, wiec gracz ma wiecej czasu na klikanie.

## ETAP B — ustawienia i samouczek (1–2 sesje)

B1. Zębatka z opcjami (prawy górny róg).
B2. W opcjach: dla każdego typu przycisku osobno „suwak / zwykły klik”
    (kupno ptaka, rozbudowy, pasza, szczepienie, sprzedaż...). Zapis
    w ustawieniach urządzenia, nie w farmie.
B2a. Kod fermy i "wczytaj ferme z kodu" przeniesc z kurnika do opcji.
B2b. Nocny motyw interfejsu: wszystkie okienka (panele budynkow, kronika,
    alerty) w ciemnych, stonowanych granatach i fioletach zamiast bieli
    i zolci - dobre dla oczu w nocy. Dobrac palete (np. z gotowych palet
    nocnych online). Na farmie w nocy wiecej niebieskiego swiatla,
    mniej szarosci.
B2c. Opcja "Stale godziny dnia i nocy" (wl./wyl.). Wlaczona: dzien zawsze
    od 7:00 do 20:00, godziny do zmiany w dwoch polach. Wylaczona: czas
    astronomiczny jak teraz.
B3. Samouczek przy nowej fermie: kilka okienek po kolei (jaja → sklep →
    pasza → kogut → inkubator → lis → zaraza → noc) + przycisk „?” do
    ponownego przejrzenia. Właściciel chce go od początku projektu.

## ETAP C — pomysły kolegów 1 i 2 (1–2 sesje)

C1. (ZROBIONE w 13.1.1: lisa w krzakach klika sie 20 razy, z owczarkiem raz.)
C2. Zamówienia od klientów: np. „40 jaj araukany w 2 dni za podwójną
    cenę”. Cel na krótką metę + powód trzymania wielu ras (pasuje do
    zarazy jednej rasy).

## ETAP C2 — kronika i dziennik (1 sesja)

C3. Dziennik wszystkich zdarzen gry: zlota ikonka dwoch "chevronow" (jak
    belki sierzanta) w prawym dolnym rogu; rozwija liste: tytul wiekszymi
    literami ("Uwaga, zaraza"), pod spodem opis i godzina. Okienka
    (kronika, zaraza, pies...) zamykasz OK, a tresc zostaje w dzienniku.
    Do tego przycisk w kurniku. Wpisy: rozbudowy, uklady gwiazd, nowe
    rasy, zarazy, lisy - wszystko istotne. (Kronika od 13.0.1 pokazuje
    sie po kazdym powrocie, od 6 minut nieobecnosci.)
C4a. Cena Zbyszka i Grazynki musi pasowac do tempa znoszenia (przy 300 jajach
    na godzine na kure jaj jest bardzo duzo) - policzyc przed wdrozeniem.
C4. Zbieranie jaj po staremu, ale szybko (pomysl kolegi): jeden klik =
    jedno jajo, bez czekania na animacje, klik gdziekolwiek za plotem.
    Do zatrudnienia Zbyszek i Grazynka - mnoznik 2, 4, 8 jaj na klik.

## ETAP C3 — nowe mechaniki (do przemyslenia przed wdrozeniem)

C5. Astrologia: uklady gwiazd dobre/zle dla jednej rasy z danego poziomu
    rzadkosci. Dobre: x3 jaj, inkubacja 3 razy krotsza, odpornosc na
    zaraze. Zle: 3 razy wolniej, 10 razy wieksza szansa zarazy. Ikonka:
    bialy heptagram z niebieska poswiata, pod nia opis obecnego ukladu.
C6. Hormony w sklepie, zuzywane jak pasza: +50% ceny w skupie (tylko na
    mieso), kurczaki dorastaja o 30% szybciej. Kurnik: hormony od poziomu
    7, moc rosnie z poziomem.
C7. Cztery najwyzsze poziomy kazdego budynku daja duze premie. Inkubator
    poziomy 7-10: wylegi szybsze o 10/20/30/50%. Kurnik: hormony (C6).
    Magazyn: do wymyslenia (propozycja: wolniejsze psucie jaj).

## ETAP D — konta i kopie zapasowe (1–2 sesje, ważne dla bezpieczeństwa)

D1. Logowanie (decyzja wlasciciela 28.11, 01:08). Robimy POZNIEJ.
    Przeplyw:
    a) Wejscie do gry: jesli przegladarka ma zapamietana sesje (token
       Supabase w localStorage) - gra loguje od razu, bez pytania.
    b) Jesli nie: ekran "Zaloz konto": nazwa gracza + haslo (min. 6) +
       e-mail OPCJONALNIE. Obok "Mam juz konto - zaloguj" (nazwa + haslo)
       i "Zapomnialem hasla".
    c) Bez e-maila: gra wyraznie ostrzega "bez e-maila nie odzyskasz
       hasla". Awaryjnie wlasciciel moze zresetowac haslo GitHub Action
       "Zresetuj haslo" (nazwa -> nowe haslo, klucz serwisowy tylko
       w sekretach GitHuba).
    d) Z e-mailem: "Zapomnialem hasla" -> wpisujesz e-mail -> przychodzi
       mail z LINKIEM -> link otwiera gre na ekranie "Nowe haslo" -> gra
       ustawia haslo i loguje. Supabase to obsluguje: resetPasswordForEmail
       z redirectTo = adres gry, potem updateUser({password}) po zdarzeniu
       PASSWORD_RECOVERY. Adres gry trzeba dodac do Redirect URLs
       w ustawieniach Auth.
    e) WYMAGANE: wlasny serwer SMTP (np. darmowy Brevo/Resend). Domyslny
       mailer Supabase wysyla tylko do czlonkow zespolu projektu i ma
       limit kilku maili na godzine - graczom nic by nie doszlo.
       Potrzebny adres nadawcy (domena albo skrzynka wlasciciela).
       Potwierdzanie e-maila przy zakladaniu konta WYLACZONE (gra od razu).
    Technicznie:
    f) Konto Supabase: e-mail logowania = prawdziwy e-mail, a bez e-maila
       sztuczny nazwa@kury.invalid. Nazwa gracza w tabeli profiles
       (unikalna, a-z 0-9 _, 3-20 znakow). Logowanie po nazwie: mala
       Edge Function zamienia nazwe na e-mail po stronie serwera i loguje
       - e-maile graczy nigdy nie wychodza do przegladarki. Dopisanie
       e-maila pozniej pod zebatka (updateUser email).
    g) Baza: farms.owner_id = auth.uid(); RLS - czytac i zapisywac swoja
       ferme moze tylko wlasciciel. Podglad cudzej fermy tylko widokiem do
       odczytu. Kod fermy przestaje byc haslem (zostaje do pokazania).
    h) Migracja: istniejacy gracz zaklada konto i raz podaje stary kod -
       funkcja w bazie przypisuje mu ferme, jesli nikt jej nie przejal.
       Ferme 130090 przejmuje kolega sam.
    i) Admin 000000: rola w app_metadata (ustawiana kluczem serwisowym).
    j) Pozniej opcjonalnie "Zaloguj przez Google".
    Odrzucone: konto anonimowe na start (gra ginie po wyczyszczeniu
    przegladarki).
    SETUP MAILI (robi wlasciciel, PRZED etapem D; status: NIE ZROBIONE):
    1. Domena (ok. 10-60 zl/rok, np. OVH, home.pl, Cloudflare) - adres
       nadawcy z gmaila Brevo odradza (laduje w spamie).
    2. Darmowe konto Brevo (300 maili/dzien, bez karty).
    3. Brevo > Senders, Domains > dodaj domene > wkleic pokazane rekordy
       DNS u rejestratora domeny > Authenticate.
    4. Brevo > SMTP & API > SMTP > Generate SMTP key. Serwer
       smtp-relay.brevo.com, port 587, login z tej strony.
    5. Supabase > Authentication > SMTP Settings > Enable custom SMTP:
       host, port, login, haslo = klucz SMTP, nadawca noreply@domena,
       nazwa "Symulator Hodowli Kurczakow". Klucza NIE wklejac na czat.
    6. Dac znac Claude'owi: nazwa domeny + "SMTP ustawiony".
    Zrodla: supabase.com/docs/guides/auth/auth-smtp,
    supabase.com/docs/guides/auth/rate-limits.
D2. Historia zapisów w bazie: trigger (funkcja, którą baza sama odpala przy
    każdej zmianie wiersza) kopiuje poprzednią wersję farmy do tabeli
    historii; trzymamy 30 dni.
D3. Codzienny zrzut do PRYWATNEGO miejsca (dziś katalog kopie/ jest
    w publicznym repo — wszystkie zapisy są publiczne).
D4. GitHub Action „Przywróć farmę” (pola: kod, data).

## ETAP E — grafiki (kilka sesji, właściciel zatwierdza wygląd)

(E1 ZROBIONE w 13.5.0: 30 rysunkow budynkow wedlug nazw poziomow,
    tools/gen_levels.py. Do oceny wlasciciela - poprawki wygladu dopisywac
    do SKRZYNKI.)
E1a. Obrazek sklepu: handlarz trzymajacy kure za nogi do gory nogami
    (obecny wyglada zle).
E1b. Pies jak lis: przy zmianie kierunku odwraca sie jak karta (w 13.0.3
    naprawiony tylko kierunek - pies biegnie glowa do przodu, ale odwraca
    sie od razu, bez animacji karty). Owczarek - nowy wyglad: czarny
    podpalany, ostre uszy, wyzszy, mniej wydluzony, ostrzejsze ksztalty
    (wilczur). Kundle 1-3 i jagdterier maja na razie sprajt kundla
    przeskalowany i przyciemniony, kangal to przeskalowany plowy owczarek -
    kazdy potrzebuje wlasnej grafiki (siwy stary kundel, maly chudy
    tchorzliwy kundel, duzy kudlaty agresor, kangal: ogromny, plowy, czarna
    maska, kolczatka na szyi).
(E1c ZROBIONE w 13.0.4: lis znika w drzwiach kurnika, piora i krew z drzwi, pies
    wbiega za nim i znika; zagryziony lis lezy przed kurnikiem.)
E2. Kura szabo od nowa według prawdziwych zdjęć: duża, bardzo pierzasta,
    bez sterczących „dzyndzli” (portret w osiągnięciach i sprite na
    wybiegu).

## ETAP F — większe pomysły na później

F1. Genetyka (cechy dziedziczone po rodzicach), potem wystawy drobiu.
F2. Wahania cen kur ±30% (tylko kury, nie pasza).
F3. Pogoda dnia zamiast pór roku (doba w grze = 24 h realne).
F4. Obrońca droższy od owczarka: alpaka albo gęsi (nie głuszec —
    gatunek chroniony, nie broni kur).
F5. Jednorazowa pomoc „sąsiad myśliwy” jako nagroda, nie za gotówkę.
F6. Dwie mapy, minigra z głuszcem — dopiero po wszystkim powyżej.
F7. APK na Androida — brak Android SDK w środowisku Claude.
F8. Zdjęcia ras w sklepie — brak plików.

## ETAP T — nowy system czasu — ZROBIONE w 13.7.0 (wariant A, tempo 48)

Zgloszenie wlasciciela 29.11 13:35/13:40: spowolnic cala gre; "dzien to
dzien astronomiczny"; jedno pokretlo tempa + podobna kontrola kazdego
parametru.

Dzis (13.6.0) sa DWA zegary - stad balagan:
- czas gry = zegar / 3 (offline.scale): jaja, pasza, inkubacja, piskleta,
  licznik dni (600 s gry = 30 min = "dzien");
- zegar scienny: lis, choroba, budowy, psucie jaj, zycie psa, noc.
Zmiana scale spowalnia tylko polowe gry.

PROPOZYCJA:
T1. Jeden zegar: prawdziwy czas (zegar telefonu). `scale` znika.
T2. Jeden plik data/czas.json - WSZYSTKIE czasy gry w jednym miejscu,
    pisane po ludzku: "30 s", "15 min", "6 h", "21 d".
T3. Pokretlo glowne `tempo_gry` + pokretlo na kazda grupe:
        tempo_gry: 1.0
        tempo: { jaja, pasza, inkubacja, dorastanie, lis, choroba,
                 budowy, psucie_jaj, pies }   (domyslnie 1.0)
    Czas trwania = czas_bazowy / (tempo_gry * tempo_grupy).
    Czestosc (lis na godzine, choroba na godzine) = baza * tempo.
    tempo_gry 0.5 = cala gra 2 razy wolniej; tempo.lis 0.5 = tylko lis
    przychodzi 2 razy rzadziej.
T4. WARIANT A (polecany): czasy bazowe = biologia z natury, a tempo_gry
    mowi, ile razy gra jest szybsza od natury. Np. inkubacja kurzych jaj
    21 dni, nioska ok. 1 jajo na dobe; przy tempo_gry 48 inkubacja trwa
    ok. 10,5 h, jajo co ok. 30 min. Lis/choroba/budowy - wartosci
    projektowe w godzinach (w naturze nie ma "co ile lis").
    WARIANT B: czasy bazowe = dzisiejsze liczby, tempo_gry 1 = jak teraz,
    0.25 = 4 razy wolniej. Prostsze przejscie, mniej realizmu.
T5. Licznik dni = dni kalendarzowe od zalozenia fermy (polska strefa).
    Noc jak dzis - prawdziwy wschod i zachod slonca.
T6. Zapis trzyma POSTEP (0-1) zamiast sekund: zmiana tempa w trakcie gry
    nie zrobi skoku (kura w polowie jajka zostaje w polowie). Migracja
    zapisu v7 -> v8.
T7. Ekonomia: wolniejsza gra = mniej zl na godzine. Do wyboru:
    a) zostawic (gra wolniejsza i biedniejsza),
    b) przelacznik "zarobek_na_godzine_staly" - ceny jaj/kur i koszty
       przeliczaja sie same razem z tempem.
T8. Test pilnujacy: tempo_gry 0.5 musi wydluzyc 2x KAZDY czas i zmniejszyc
    2x kazda czestosc - zaden system nie ucieknie spod pokretla.
T9. Tabela wszystkich czasow generowana do INSTRUKCJA.txt i
    DOKUMENTACJA_TECHNICZNA.txt (gen_instrukcja.py / gen_dokumentacja.py).
T10. Admin: podglad tempa w Opcjach; na fermie 000000 lokalny suwak tempa
     do testow (nie zmienia gry innym).
Decyzje wlasciciela: wariant A czy B, docelowe tempo, T7 a/b.

## ETAP G — prezenty i uroki dla graczy (plan wlasciciela 29.11)

Dzis (13.6.0) "Prezent" i "Rzuc urok" ma tylko admin. Docelowo gracze:
G1. Prezent od gracza: z WLASNYCH pieniedzy (odejmowane nadawcy przed
    wyslaniem), limit dzienny (np. 1 prezent/dobe, max X zl), nadawca
    widziany po nazwie fermy. Do decyzji: limity, czy kury/jaja tez.
G2. Urok od gracza: platny (np. "u znachorki" za X zl), cooldown na
    nadawce i ochrona celu (np. raz na 24 h, nie na fermie juz chorej, nie
    na fermie bez internetu > 6 h). Ofiara widzi "urok od fermy <nazwa>"?
    Do decyzji: anonimowo czy jawnie, czy jest "odczynianie".
G3. Wymagane przed G1/G2: logowanie (D1). Dzis rozkaz moze wyslac kazdy,
    kto zna klucz publiczny - przy graczach trzeba to robic funkcja po
    stronie serwera (RPC), ktora sprawdza nadawce, odejmuje mu pieniadze
    i pilnuje limitow.
G4. Kolejka rozkazow: dzis jeden wiersz na rodzaj i ferme ("prezent_<kod>"),
    wiec dwa prezenty przed wejsciem gracza -> dochodzi tylko ostatni.
    Przy G1 osobna tabela "orders" (id, kod, rodzaj, dane, wykonany).
G5. Nazwy ferm: dzis bez filtra brzydkich slow i bez unikalnosci (dwie
    fermy moga sie nazywac tak samo). Przy graczach dodac filtr.

## ODRZUCONE

- Kara za niecelne kliknięcie w lisa (telefon nie złapie dotyku,
  gracz uzna to za błąd gry).
- Zmniejszenie zużycia paszy 3+ razy bez nocy (pasza przestałaby być
  kosztem) — patrz A3.

---------------------------------------------------------------------------

## SKRZYNKA (nowe pomysły — dopisuj tutaj)

- (13.6.0) Zapis warunkowy dziala tylko w nowych wersjach gry. Karta ze
  stara wersja (do 13.5) wciaz nadpisuje bez sprawdzania, dopoki sie nie
  przeladuje (Updater robi to sam przy nastepnej wersji).
- (13.6.0) Pierwsze uruchomienie 13.6.0: gra nie zna jeszcze stempla, wiec
  bierze stan z serwera (moze zgubic najwyzej kilka sekund gry sprzed
  aktualizacji).
- (13.6.0) Pole "Nazwij ferme" to zwykle pole tekstowe Godota - na
  telefonie sprawdzic, czy klawiatura systemowa sie pokazuje i polskie
  litery wchodza. Jesli nie - wlasna klawiatura liter jak przy kodzie.
- (13.6.0) Dodatkowe "zabezpieczenie" z notatki: historia zapisow (D2)
  i przywracanie fermy z kopii (D4) - nadal do zrobienia.
- (13.6.0) Wiersze rozkazow naprawa_/prezent_ beda widoczne na liscie ferm
  w starych wersjach gry (filtr znal tylko lis_/zaraza_) - znika po
  aktualizacji.

- (13.0.6) Wlasciciel zglosil, ze kury jedza pasze w nocy. Kod wdrozony
  tego nie robi (sprawdzone na paczce z serwera). Jesli dalej widac
  spadek paszy w nocy: zrzut ekranu + godzina + numer wersji z gry.
- (13.0.6/13.0.7) Wiersze lis_<kod> i zaraza_<kod> w tabeli saves trafiaja tez do dziennych
  kopii - nieszkodliwe; przy etapie D przeniesc rozkazy do osobnej tabeli.

- (13.0.4) Lup lisa 30-100% stada jest bardzo ciezki dla ekonomii - puscic
  bota i zobaczyc, czy gracz bez psa/plotu nie bankrutuje za szybko.
- (13.0.4) Pasek zycia lisa przy krawedzi ekranu bywa uciety - przesuwac
  go do srodka.
- (13.0.4) Rzez (100% stada, 5% wejsc) nadal tylko na fermie BEZ psa -
  potwierdzic z wlascicielem, czy ma byc tez przy psie.

- (13.0.2) Ceny KUR rzadkich ras zostaly bez zmian - nowa oplacalnosc
  zalatwia cena jaja. Do decyzji: czy podniesc tez cene kur (pawlowska,
  feniks, onagadori) - sprawdzic botem po kilku dniach gry wlasciciela.
- (13.0.2) Tylny plot na poziomie 4 (beton + siatka) zaslania doly
  kurnika i inkubatora - jesli bedzie razic, obnizyc tylny plot albo
  przesunac budynki wyzej.

- 
