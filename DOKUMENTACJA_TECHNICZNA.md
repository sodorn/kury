# Symulator Hodowli Kurczakow - dokumentacja techniczna

gra w wersji 15.3.10 * format zapisu w wersji 15 * Godot 4.7.2

Dokument dla programisty: jak gra jest zbudowana, jak dzialaja mechaniki, co
oznacza kazda liczba w konfiguracji, jak dziala serwer i jak gra trafia do
graczy. Plik generuje tools/gen_dokumentacja.py - nie poprawiaj go recznie.
Wszystkie wartosci w tabelach sa wziete z plikow gry w chwili generowania.

```
  SPIS TRESCI
     1. Z czego sklada sie gra
     2. Katalogi i pliki
     3. Start gry krok po kroku
     4. Czas: zegar, czas gry, nieobecnosc
     5. Petla symulacji
     6. Mechaniki zdarzen - szczegolowo
     7. KONFIGURACJA - wszystkie zmienne
     8. Model danych
     9. Zapis gry - format i migracje
    10. Serwer: Supabase od podstaw
    11. Synchronizacja z serwerem
    12. Budowanie, wdrazanie, aktualizacje w otwartych kartach
    13. GitHub Actions
    14. Testy i reguly pilnowane w konfiguracji
    15. Narzedzia w tools/
    16. Przepisy: typowe zmiany krok po kroku
    17. Znane ryzyka i ograniczenia
```

## 1. Z czego sklada sie gra

```
   +------------------+   pobiera gre    +--------------------------------+
   |  PRZEGLADARKA    | <--------------- |  GitHub Pages                  |
   |  gracza          |   (HTTPS)        |  galaz gh-pages repo sodorn/   |
   |                  |                  |  kury: index.html, pack-*.txt, |
   |  Godot 4.7.2     |                  |  engine-*.txt, version.json    |
   |  jako WebAssembly|                  +--------------------------------+
   |                  |                                ^
   |  zapis lokalny:  |                                | wdraza
   |  user:// =       |                  +--------------------------------+
   |  IndexedDB       |                  |  GitHub Actions                |
   +------------------+                  |  test -> build -> wdrozenie    |
            |  ^                         |  po kazdym pushu na main       |
   zapis    |  | odczyt                  +--------------------------------+
   (POST)   v  | (GET)                                 ^
   +------------------+                                | git push
   |  Supabase        |                  +--------------------------------+
   |  PostgreSQL +    |                  |  repo sodorn/kury, galaz main  |
   |  REST (PostgREST)|                  |  zrodla gry + data/*.json      |
   |  tabela "saves"  |                  +--------------------------------+
   +------------------+
```

Gra to projekt Godot 4.7.2 w GDScript, eksportowany do przegladarki
(WebAssembly, bez watkow, bez rozszerzen GDExtension). Uklad pionowy
1080x1920, renderer GL Compatibility. Nie ma wlasnego serwera aplikacji: gra
jest zestawem plikow statycznych na GitHub Pages, a stan farm lezy w bazie
PostgreSQL w Supabase, do ktorej przegladarka gada bezposrednio przez REST.

Cala logika gry dziala w przegladarce gracza. Serwer tylko przechowuje
zapisy - niczego nie liczy i niczego nie sprawdza.

## 2. Katalogi i pliki

```
  project.godot          ustawienia projektu, WERSJA GRY (config/version),
                         lista autoloadow
  export_presets.cfg     ustawienia eksportu (Web, Android)
  data/
    balance.json         CALA liczbowa konfiguracja mechanik (rozdzial 7)
    rozbudowy.json       poziomy budynkow, plot, pies: nazwy, ceny, czasy
    breeds.json          17 ras: ceny, czasy, grafiki
    buildings.json       budynki na fermie: id + klucze tekstow
    backend.json         adres i klucz Supabase, wlacznik backendu
    strings.csv          wszystkie teksty (klucz -> tekst po polsku)
  core/                  LOGIKA BEZ GRAFIKI - da sie testowac bez okna
    simulation.gd        Simulation.advance(): jeden krok swiata gry
    save_game.gd         zapis/odczyt JSON, migracje starych zapisow
    model/farm_state.gd  caly stan fermy (pieniadze, stado, poziomy...)
    model/chicken.gd     jeden ptak
    model/corpse.gd      zwloki na wybiegu
    util/game_data.gd    wczytuje data/*.json, GameData.VERSION
  services/              AUTOLOADY - zyja przez cala gre
    events.gd            szyna sygnalow miedzy logika a scenami
    game.gd              "mozg": czas, zakupy, zapis, synchronizacja
    cloud.gd             rozmowa z Supabase (HTTP)
    updater.gd           dowozenie nowej wersji do otwartych kart
  scenes/
    main/                scena glowna
    farm/                ferma: kury, lis, pies, budynki, jaja, zwloki
    ui/hud/              pasek zasobow na gorze
    ui/panels/           panele: budynki, sklep, start, nowa rasa, wygrana
  assets/                grafiki SVG, zdjecia ras, czcionki, motyw
  tests/
    run_tests.gd         testy logiki (bez okna), tests.tscn
    smoke_ui.gd          test dymny: prawdziwa gra z grafika, smoke_ui.tscn
    fox_lab.gd           laboratorium lisa (tylko pomiar, poza CI):
                         godot --headless --path . tests/fox_lab.tscn
    bot_24h.gd           bot gra pierwsza dobe trzema stylami (pomiar balansu,
                         poza CI): ... --path . tests/bot_24h.tscn
  tools/                 skrypty pomocnicze (rozdzial 15)
  docs/supabase.sql      definicja tabeli i polityk w bazie
  (kopie ferm: od 15.3.2 w PRYWATNYM repo sodorn/kury-backups)
  .github/workflows/     automaty GitHub Actions (rozdzial 13)
  README.md              krotka mapa repozytorium
  ZADANIA.md             kolejka zadan (zatwierdzone, nastepne)
  POMYSLY.md             pomysly bez decyzji
  PROJECT_STATE.md       stan projektu i zasady pracy (krotko)
  PODRECZNIK_GRACZA.txt  podrecznik dla gracza (generowany)
  PODRECZNIK_ADMINA.md   dla wlasciciela: ferma admina, Actions, serwer, kopie
  DOKUMENTACJA_TECHNICZNA.md  ten plik (generowany)
  release_notes/         co nowego w kazdej wersji
```

## 3. Start gry krok po kroku

### Autoloady (w tej kolejnosci tworzy je Godot)

```
  +=========+===========================+
  | nazwa   | plik                      |
  +=========+===========================+
  | Cloud   | res://services/cloud.gd   |
  | Konta   | res://services/konta.gd   |
  | Events  | res://services/events.gd  |
  | Game    | res://services/game.gd    |
  | Updater | res://services/updater.gd |
  +---------+---------------------------+
```

Autoload to wezel tworzony przez silnik przed scena glowna i dostepny z
kazdego skryptu po nazwie (Game.state, Cloud.push(...)). Kolejnosc ma
znaczenie: Game korzysta z Cloud i Events w swoim _ready, wiec musza istniec
wczesniej.

### Sekwencja

```
  1. Cloud._ready      czyta data/backend.json i kod fermy
                      z user://player_id.txt
  2. Game._ready      Game.load_or_start():
                        - jest lokalny zapis -> wczytaj, rozlicz czas od
                          zapisu (rozdzial 4), potem Cloud.pull() w tle
                        - brak zapisu -> nowa ferma w pamieci,
                          is_new_player = true (NIE pobiera z serwera,
                          bo nie wie, o jaki kod chodzi)
  3. Updater._ready   sprawdza znacznik "to bylo przeladowanie po
                      aktualizacji" (localStorage "kury_update")
  4. scena glowna     panel startowy pyta Game.should_show_intro() -
                      po aktualizacji NIE pokazuje sie wcale
  5. panel startowy   "Nowa ferma" -> Game.start_new_farm()
                      wpisany kod  -> Game.restore_from_code(kod)
                      Gdy session.require_code = true, przy kazdym
                      wejsciu trzeba wpisac kod (Game.must_enter_code)
  6. Cloud.pulled     odpowiedz serwera -> Game._on_cloud_pulled()
                      (zasady scalania w rozdziale 11)
```

Dopoki panel startowy jest otwarty, symulacja stoi (Game.pause_simulation).
Czas, ktory minal, nie przepada - zostaje rozliczony po zamknieciu panelu.

## 4. Czas: natura, tempo, zegar, nieobecnosc

Od 13.7.0 jest JEDEN system czasu (core/util/czas.gd, klasa Czas). Wszystkie
czasy w danych - data/czas.json oraz budowa i zycie psa w
data/rozbudowy.json - to czas W NATURZE. Gra liczy na prawdziwym zegarze, a
kazda grupa zdarzen biegnie tempo_gry x tempo[grupa] razy szybciej niz
natura.

```
  czas na zegarku  =  czas natury / (tempo_gry x tempo[grupa])
  tempo_gry z pliku = 384   (1 = jak w naturze)
  grupy: jaja,pasza,inkubacja,dorastanie,psucie,lis,
         choroba,budowy,pies,zwloki,starzenie
```

Stan gry trzyma liczniki w czasie natury (postep jajka, wylegu, dorastania,
budowy, liczniki lisa i choroby, wiek jaj i psa). Simulation.advance(state,
delta) dostaje sekundy ZEGARA; Simulation._step pyta Czas.factors_at(chwila)
i kazda mechanike posuwa o krok x mnoznik jej grupy. Zmiana tempa w trakcie
gry niczego nie przeskakuje.

Akcja na zywo NIE jest czasem biologicznym i idzie zawsze zwyklym zegarem:
wizyta lisa, czajenie w krzakach, odstepy zabijania, proby psa. Noc to
prawdziwy wschod i zachod slonca nad Polska (Daylight) - tempo jej nie
zmienia. Licznik dni to dni KALENDARZOWE od zalozenia fermy
(FarmState.founded_day).

### Tempo od admina - dla calej gry

Ferma admina (000000), Opcje -> Tempo gry: tempo glowne i kazdej grupy
osobno. "Zapisz dla wszystkich" dopisuje wpis {od, tempo_gry, tempo} do
historii w wierszu "ustawienia_gry" tabeli saves. Kazda ferma pobiera go co
minute (Cloud.fetch_settings) i trzyma kopie w user://ustawienia_gry.json.
Dzieki historii nieobecnosc rozlicza sie odcinkami - kazdy tempem, ktore
wtedy obowiazywalo. Brak wiersza = tempo z czas.json. Uwaga: wiersz da sie
zmienic samym kluczem publicznym (do uszczelnienia z logowaniem).

15.2.0 (DOK): rozdzial 6 podaje czasy WPROST z data/czas.json - wartosc z
pliku, grupe tempa i wynik na zegarze przy tempie z pliku. Tabele kluczy w
rozdziale 7 nadal pokazuja dawne klucze w sekundach zegara (tools/dane.py
legacy_time_keys - tylko dla zgodnosci tabel i podrecznika gracza); zrodlem
prawdy jest data/czas.json.

### Petla czasu w Game._process

```
  co klatke:  elapsed = teraz - _last_tick         (ZEGAR, Time.get_unix_time)
              Game.apply_gap(elapsed, okno_aktywne)
                okno aktywne    -> rozlicz _away_seconds + elapsed:
                                   do 30.0 s jako gra aktywna (advance),
                                   wiecej jako nieobecnosc (_apply_elapsed)
                okno nieaktywne -> NIE liczy, tylko dopisuje do
                                   _away_seconds (dlug czasu)
              autozapis co 8.0 s ZEGARA (Game.AUTOSAVE_SECONDS)
```

Dlug czasu (_away_seconds) jedzie razem z zapisem: SaveGame.to_dict(state,
unpaid_seconds) zapisuje saved_at = teraz - dlug. Pole saved_at oznacza wiec
OSTATNIA POLICZONA chwile gospodarstwa, a nie moment zapisu pliku. Do wersji
12.11 kazdy autozapis wbijal swiezy stempel i noc spedzona z karta w tle
przepadala.

### Nieobecnosc (gra w tle, zamknieta karta)

```
  przy wczytaniu zapisu:   elapsed = teraz - saved_at        (ZEGAR)
  Game._apply_elapsed:     ogranicz do offline.max_hours = 72 h
                           Simulation.advance(state, elapsed,
                                              offline = true)
```

Tryb offline zmienia trzy rzeczy: (1) lis nie czai sie w krzakach, cala
wizyta rozgrywa sie od razu i lis znika, bez bezpiecznika strat (od 12.21),
(2) jaja ida prosto do magazynu, nie na trawe, (3) straty z glodu, choroby i
lisa RAZEM sa ograniczone do hunger.offline_max_share stada (loss_budget).
Lis przy grze w tle rozgrywa cala wizyte od razu - z psem, ale bez klikania
(Simulation._fox_visit_offline).

Dlugi krok jest dzielony na kawalki: Simulation.STEP = 1 s zegara, przy
przerwie dluzszej niz 600 s krok rosnie do najwyzej MAX_STEP = 10 s zegara.

## 5. Petla symulacji

Simulation._step(state, krok) - kolejnosc ma znaczenie i jest celowa:

```
   0. Czas.factors_at        mnozniki tempa grup w tej chwili
   1. _advance_days          licznik dni (dni kalendarzowe)
   2. JESLI JEST PASZA:
        _advance_incubator   partie w inkubatorze -> piskleta
        _advance_chicks      piskleta rosna -> dorosle ptaki
   3. _advance_corpses       zwloki znikaja po hunger.corpse_seconds
      _advance_construction  budowy (czas ZEGARA) - koniec = poziom+1,
                             id do wyniku "built" (od 12.19)
   4. _advance_egg_spoilage  jaja starsze niz egg_spoil_hours gnija
                             (PRZED wyjsciem dla pustej fermy - jaja
                             gnija takze bez stada)
   5. _advance_fox           wizyta w toku / kostka na nowego lisa
   6. pasza                  jest -> zjedz feed_per_minute * krok,
                                     wyzeruj licznik glodu
                             brak -> _advance_hunger (glod zabija)
   7. pusta ferma?           koniec kroku
   8. _advance_disease       choroba: przebieg u chorych + kostka
   9. brak paszy?            koniec kroku (glodne kury nie znosza)
  10. _lay_eggs              znoszenie jaj
```

Rozbudowa kurnika, magazynu i inkubatora trwa build_minutes minut zegara
(5-60). Game.upgrade_building placi od razu i wpisuje
FarmState.construction[id] = [zostalo, calosc]; budynek dziala na starym
poziomie. Budowa idzie takze w tle i przezywa zapis (klucz "construction").
Plot i pies nie maja build_minutes - sa od razu. Na fermie nad budynkiem
wisi tabliczka z zegarem (farm.gd _sync_construction).

Transakcje, ktore kiedys pytaly "na pewno?", i cala rozbudowa to SUWAK
(scenes/ui/panels/slide_button.gd, klasa SlideButton dziedziczy po Button).
Zwykle dotkniecie jest polykane w _gui_input, a sygnal pressed leci dopiero
po przeciagnieciu do konca - kod podlaczony do pressed nic nie wie o suwaku.
Zwykle przyciski zostaly przy sprzedazy jaj, paszy i wkladaniu jaj do
inkubatora (klika sie je co chwile).

Wynik Simulation.advance to slownik licznikow (eggs_laid, hatched, grown_up,
died_hunger, died_disease, got_sick, fox_took, fox_arrived, fox_blocked,
fox_chased, fox_killed, rotted, eggs_spoiled ...). Game zamienia go na
komunikaty i sygnaly (Game._report).

## 6. Mechaniki zdarzen - szczegolowo

### 6.1 Znoszenie jaj

Kazda kura ma licznik since_last_egg. Odstep miedzy jajami = rok natury /
czas.json rasy.<rasa>.jaj_rocznie, dzielony przez tempo jaja (tabela ras,
rozdzial 7). NIE znosza: koguty, chore kury, kury rasy bez koguta, cale
stado bez paszy. Jajo w grze aktywnej laduje na trawie (do
run.max_eggs_on_ground), reszta i wszystko w tle - w magazynie.

15.0.5 (JZ4): magazyn ma JEDEN limit na wszystkie jaja - zwykle i
zaplodnione razem (FarmState.egg_capacity; miejsce = pojemnosc - jaja -
zaplodnione). Jajo, ktore sie nie miesci, przepada. Zaplodnione jaja (para
rozplodowa, 15.0.0) nie ida do sprzedazy.

Gnicie: jajo w magazynie gnije po "8 d" natury (czas.json
psucie.jaja_psuja_sie_po, tempo psucie) = 4 h 10 min zegara; lepszy magazyn
spowalnia to do buildings.storage.spoil_slowdown_max razy. Sklep sprzedaje
partiami po economy.egg_sale_lot (100) - najpierw NAJSTARSZE jaja
(FarmState.oldest_eggs).

### 6.1a Pasza: dwa przyciski, znizka za wielkosc opakowania

W sklepie sa przyciski z data/rozbudowy.json -> pasza_do_kupienia (zwykle
przyciski, bez suwaka). Cena = kg * pasza_zl_kg * (1 - znizka_proc/100).
Magazyn ceny NIE zmienia (od 12.26). W tekstach gry nie ma slow "rabat" ani
"hurt" (wlasciciel 25.11).

```
  +============+=======+========+=======+==========+
  | opakowanie |    kg | znizka | zl/kg |     cena |
  +============+=======+========+=======+==========+
  | worek      |    20 |     0% |  2.00 |    40.00 |
  | big-bag    |   500 |    20% |  1.60 |   800.00 |
  | cysterna   | 10000 |    20% |  1.60 | 16000.00 |
  +------------+-------+--------+-------+----------+
```

### 6.2 Pasza i glod

Zuzycie: dorosly ptak zjada czas.json pasza.kura_dziennie_kg (0.12 kg) na
dobe natury x pasza.mnoznik_zuzycia (22.7); pisklę pasza.piskle_czesc_porcji
(0.5) tego. Doba natury trwa na zegarze 24 h / tempo pasza.

Brak paszy: przez "7 h 12 min" natury (czas.json pasza.glod_karencja, tempo
pasza) = 2 h zegara nic sie nie dzieje. Potem co "2 h" natury (czas.json
pasza.glod_padniecie_co, tempo pasza) = 33.3 min zegara / max(1, stado /
hunger.reference_hens = 10) pada jedna kura.

Bez paszy stoi tez inkubator i odchow - inaczej stado odnawialoby sie
szybciej, niz gloduje. Zwloki z glodu znikaja same po "12 h zegara"
(czas.json psucie.zwloki_leza_na_zegarku - zegar, bez tempa); od lisa i
zarazy leza, az ktos je pochowa, a po "12 h zegara" (czas.json
zwloki.zaraza_po - zegar, bez tempa) roznosza zaraze.

### 6.3 Choroba (od 12.20: ogniska)

Karencja: "24 h" natury (czas.json choroba.karencja_na_starcie, tempo
choroba) = 6.3 min zegara - nikt nie choruje.

Kostka: co "48 min" natury (czas.json choroba.losowanie_co, tempo choroba) =
12.5 s zegara. Szansa na DOBE natury wg wielkosci stada: 10 ptakow -> 0.0%,
20 ptakow -> 2.5%, 50 ptakow -> 25.0%, 100 ptakow -> 75.0% (miedzy punktami
liniowo).

Wybuch: losuje JEDNA rase i zaraza jej zdrowe, niezaszczepione dorosle
ptaki; pierwszy od razu, kolejne co losowo "30 min zegara" (czas.json
choroba.zarazanie_min - zegar, bez tempa) .. "2 h zegara" (czas.json
choroba.zarazanie_max - zegar, bez tempa).

Przebieg: chory nie znosi; po "4 h" natury (czas.json
choroba.smierc_chorej_po, tempo choroba) = 62.5 s zegara pada albo zdrowieje
(odporny do konca zycia). Szansa wyzdrowienia 0.0..0.3 co 0.1 (raz na
ognisko). Leku BRAK - chora mozna tylko sprzedac do McDonalda za 5 zl.

Koniec ogniska: spokoj "1 d zegara" (czas.json choroba.spokoj_po_ognisku_min
- zegar, bez tempa) .. "1 d zegara" (czas.json choroba.spokoj_po_ognisku_max
- zegar, bez tempa). Szczepienie: 0 + 5 zl za kazdego niezaszczepionego
doroslego; chroni zdrowe do konca zycia, chorych NIE leczy.

Stan ogniska (outbreak_on, outbreak_left, outbreak_timer, outbreak_dead,
outbreak_breed, outbreak_survive, outbreak_saved) i spokoj (disease_calm)
ida do zapisu. Przy grze w tle zaraza staje, gdy straty plus chore dobija do
loss_budget - po powrocie gracza ognisko rusza dalej. Uroki (klatwy) to
rozkaz "zaraza"; od 15.2.0 (G4) kazdy rozkaz jest osobnym wierszem, a urok,
ktory przyjdzie w czasie trwajacej zarazy, czeka na jej koniec (do 6 h od
wyslania).

### 6.4 Lis - maszyna stanow

```
   [BRAK LISA]
       |  co klatke: fox_roll_timer += krok (ZEGAR)
       |  karencja (ponizej) i stado >= 5, inaczej czekaj
       |  odstep = losowanie (ponizej), w grze i w tle
       |           * hand_return_factor (0.1), gdy ostatni lis przegoniony
       |             PALCEM i ferma nie ma ani psa, ani plotu
       |           * fox_next_multiplier (5.0 po zagryzieniu, potem 1)
       v  minal odstep -> kostka: chance
   [KOSTKA UDANA]
       |  randf() < block_chance plotu ? -> zawraca (fox_blocked)
       v
   [WIZYTA]  lup = PROCENT stada: Gauss kill_share_mean (55%), przyciety
       |     do kill_share_min..max (30..100%); cale zabijanie w ok.
       |     kill_all_seconds (60.0 s) - przy duzym stadzie odstepy krotsze
       |     licznik trafien = scare_taps (20)
       |     PIERWSZA kura ginie od razu
       |     kolejne co losowe kill_interval_min..max (3.0..10.0 s ZEGARA)
       |     kazda ofiara: zwloki z szansa carcass_share (0.5), inaczej znika
       |
       |  konczy wizyte to, co nastapi pierwsze:
       |     - gracz trafil scare_taps razy     -> fox_scared (hand_scared)
       |     - pies: co interval s rzut chance;  -> fox_chased
       |       przy sukcesie rzut kill_chance    -> fox_killed (rozszarpany)
       |     - lup zebrany                       -> fox_left
       |     - minelo visit_max_minutes (10.0)     -> fox_left
       v
   [BRAK LISA]   (Simulation._fox_leaves zeruje caly stan wizyty)

   RZEZ: przy wejsciu na ferme BEZ psa z szansa massacre_chance (0.05)
   lup = cale stado, odstepy * massacre_pace_factor (0.25), wizyta
   wydluzona tak, zeby zdazyl. Przegonienie palcem ja przerywa.
```

Czasy lisa (data/czas.json): karencja "24 h" natury (czas.json
lis.karencja_na_starcie, tempo lis) = 18.7 min zegara; losowanie "24 h
zegara" (czas.json lis.losowanie_co - zegar, bez tempa); przerwa po ataku
"24 h zegara" (czas.json lis.przerwa_po_ataku - zegar, bez tempa); powrot z
krzakow "96 min" natury (czas.json lis.powrot_z_krzakow_min, tempo lis) =
75.0 s zegara .. "288 min" natury (czas.json lis.powrot_z_krzakow_max, tempo
lis) = 3.7 min zegara.

Przy grze w tle ta sama wizyta jest rozgrywana natychmiast na osi czasu
(_fox_visit_offline): kolejne zabojstwa i rzuty psa sa ukladane w kolejnosci
ich czasow, wygrywa wczesniejsze zdarzenie. Nie ma tylko klikania.

Na raz moze byc tylko jeden lis. Scena lisa (scenes/farm/fox.gd) trzyma
wlasny zegar zycia, ale zawsze slucha sygnalow fox_scared / fox_chased /
fox_killed - bez tego skrocona wizyta zostawiala lisa na wybiegu (blad z
12.x: trzy niesmiertelne lisy).

### 6.5 Pies i plot

Plot i pies dzialaja niezaleznie. PLOT decyduje, czy lis w ogole wejdzie
(block_chance). PIES skraca wizyte lisa, ktory juz wszedl. Pies stoi w
FarmState.dog_level (0 = brak, 1 = kundel, 2 = owczarek), plot w guard_level
(0-9; 14.0: 0 = startowy plotek 10%, potem co 10% do 90%, poziom 9 = 95%).
Od 14.0 plot sie BUDUJE jak kurnik (polowa jego czasu); w trakcie dziala
stary plot.

```
  +======+============+=========+========+=========+
  | poz. |       cena | rzut co | szansa | zagryza |
  +======+============+=========+========+=========+
  |    1 |    50.0 zl |   9.0 s |    30% |      0% |
  |    2 |   300.0 zl |   6.0 s |    40% |      0% |
  |    3 |   800.0 zl |   4.0 s |    55% |      0% |
  |    4 |  7000.0 zl |   2.0 s |    75% |     75% |
  |    5 | 22000.0 zl |   1.0 s |   100% |    100% |
  +------+------------+---------+--------+---------+
```

Nazwy psow: rozbudowy.json -> pies (rozdzial 7).

### 6.6 Inkubator i odchow

15.0.0: 1 jajo = 1 pisklę (incubator.eggs_per_chick = 1), miejsca inkubatora
= jaja. Do inkubatora ida jaja ZAPLODNIONE od pary rozplodowej
(FarmState.breed_pairs). Wylęg trwa czas.json rasy.<rasa>.wysiadywanie
(tempo inkubacja), odchow rasy.<rasa>.dojrzewanie (tempo dorastanie) -
wartosci na zegarze w tabeli ras, rozdzial 7. Pisklę dziedziczy cechy po
parze (BirdTraits). Pisklę, dla ktorego brak miejsca w kurniku, czeka. Bez
paszy oba liczniki stoja.

Starzenie (15.0.0): dorosly ptak zyje losowo "21 d zegara" (czas.json
ptaki.zycie_min - zegar, bez tempa) .. "30 d zegara" (czas.json
ptaki.zycie_max - zegar, bez tempa); admin moze zmienic najdluzsze zycie
nowych ptakow (15.0.5, ZY1).

### 6.7 Wygrana

Simulation.check_win: pieniadze >= win.money (2500000 zl), a przy
win.collection = true takze komplet ras. Wygrana ustawia state.won i
pokazuje panel.

### 6.8 Lis w nocy (13.8.0)

```
  kiedy:     najwyzej raz na noc (FarmState.fox_night_key = Daylight.night_key)
             kostka k6: fox.night_chance (0.3333) bez wzgledu na stado
  plot:      NIE dziala (kury w kurniku) - Simulation._fox_at_fence
  pies:      spi (dog_off_visit = true, scena chowa psa w nocy)
  kurnik:    zatrzymuje z szansa night_coop_block() =
             min((coop_level + 1) * 0.1, 0.95)  -> poziom 10 = 0.95
  lup:       roll_night_share(): z szansa 0.05 rowno 30%, z taka sama 100%
             (rzez), inaczej Gauss 30 / 15 % przyciety do 30..100%
```

W dzien wszystko jak w 6.4; dodatkowo (A9) ferma bez psa i bez plotu ma
wizyte fox.unguarded_visit_factor (2.0) razy dluzsza.

### 6.9 Zaraza a szczepienie i pisklęta (13.8.0)

```
  Z1  szczepiona kura NIGDY nie choruje: _pick_for_infection pomija
      vaccinated na kazdej drodze (start, roznoszenie, mutacja, admin
      _summon_outbreak, nadrabianie w tle). Pisklęta NIE dziedzicza
      szczepienia - po dorosnieciu sa nieszczepione.
  Z2  ognisko zaczyna sie zawsze od DOROSLEJ kury (start i mutacja).
  Z3  Chick.sick: pisklę rasy ogniska zaraza sie tylko, gdy jest chora
      dorosla kura tej rasy (FarmState.has_sick_adult); losowanie rowne
      dla doroslych i pisklat. Chore pisklę nie rosnie i po
      death_seconds ZAWSZE pada (bez outbreak_survive), zwloki "disease".
      Cel ogniska (outbreak_left) liczy dorosle + pisklęta rasy.
```

### 6.10 Drobne zasady 13.8.0

```
  A2  Doplata z ARiMR - Game.check_subsidy(): brak kur (bez pisklat i jaj
      w inkubatorze), pieniadze < 2 kury + kogut najtanszej rasy ->
      subsidy.hens kur + subsidy.roosters kogutow rasy subsidy.breed
      + worek paszy (feed_pack(0)); raz na dzien (FarmState.subsidy_day).
      Sprawdzane przed game over.
  A6  zwloki leza hunger.corpse_seconds ZEGARA (doba); lopata w HUD
      (ShovelButton) -> Game.bury_corpses(). Ofiary zarazy: sprajt
      hen_dead_sick.svg (cala kura, bez krwi) + zielonkawy odcien.
  A8  FarmState.egg_spoil_slowdown(): jaja starzeja sie o czas / mnoznik,
      1 na poziomie 0 .. spoil_slowdown_max na najwyzszym (liniowo).
  M1  magazyn rozbudowuje sie z jajami i pasza (bez warunku pustego).
  B2c Daylight.configure(fixed, od, do): stale godziny dnia w czasie
      polskim (CET/CEST). Od 13.8.1 GLOBALNE: Czas.hours, klucz "godziny"
      w wierszu "ustawienia_gry" (pola FarmState.fixed_hours / day_*_hour
      zostaja w zapisie, nieuzywane). Dzien musi obejmowac poludnie
      (od <= 12, do >= 13) - noc liczy sie od poludnia do poludnia.
  B3  samouczek (scenes/ui/panels/tutorial_panel.gd): 8 okienek,
      FarmState.tutorial_seen (nowa ferma false, stare zapisy true).
  T1  panel tempa admina: "+"/"-" o 1, x2 / /2 zaokraglane, min. 1.
  13.8.1 ustawienia globalne: admin zmienia tempo i godziny w SZKICU
      (Game.admin_draft, user://ustawienia_admina_szkic.json), przycisk
      "Wyslij na wszystkie fermy" (Game.admin_publish) zapisuje wiersz
      "ustawienia_gry" {historia, godziny, wyslano}. Kazda ferma pyta
      o niego co 15 s (Game.SETTINGS_POLL_SECONDS); po wczytaniu fermy
      przerwe > 60 s nadrabia dopiero po odpowiedzi (najdluzej 6 s), wiec
      nieaktywni rozliczaja nieobecnosc nowym tempem. Odpowiedz starsza
      niz wlasna wysylka admina jest pomijana.
  14.1.0 przesylki od graczy (magazyn: Wyslij przelew / Wyslij pasze,
      SendSheet): kazda przesylka to NOWY wiersz w tabeli saves
      "<przelew|pasza>_<odbiorca>_<nadawca>_<czas>" (Cloud.send_transfer)
      - dwie przesylki nic nie nadpisuja. Odbiorca co 60 s pyta
      (Cloud.check_transfers, ostatnie 7 dni) i pamieta identyfikatory
      (FarmState.transfers_done, do 300). Nadawcy odejmujemy od razu,
      nieudana wysylka = zwrot. Pole "Tytulem" (do 40 znakow). Prezent
      admina idzie ta sama droga. Kod cudzej fermy widzi tylko admin.
  14.1.1 spokoj po zarazie liczony ZEGAREM (czas.json spokoj_po_ognisku_*,
      3-6 d), niezaleznie od tempa; migracja zapisu 9 -> 10 podnosi
      trwajacy spokoj do 3 dni.
  14.2.0 (zapis v11): domyslne tempo w czas.json = x384 i grupy admina
      z 1.12; nowa grupa "zwloki"; "X zegara" w plikach (Czas.parse_for)
      = czas zegara przy domyslnym tempie. TempoSheet: grupy w czasie
      zegara (reference_nature). Budowy 10 min..24 h zegara, plot polowa.
      Spokoj po zarazie: 1 doba zegara (natura, grupa choroba).
      ZW1: zwloki lis/zaraza nie znikaja, po dobie zaraza z
      outbreak_pierce (przebija szczepienie). KL1/GO1: Czas.switches
      (klatwy, klatwa_przebija, doplaty) w wierszu ustawien
      "przelaczniki"; A12b: "akcje" {lis, zaraza} i "dzien_noc"
      (Daylight.global_force). Doplaty: 10 zl/kure dziennie, ferma
      z 0 kur - 100 zl x poziom kurnika raz na dobe; game over tylko
      przy wylaczonych doplatach. PS1: psy w sklepie (pies.kurnik_od),
      Game.buy_dog / give_dog_to_shelter, dogs_owned. PN1: wiersz
      "pin_<kod>" {hash, salt}, Game.submit_pin, user://piny.json.
      C3: FarmState.journal (7 dni, 400 wpisow). A13: paruvex_eta,
      balance.paruvex. XZ1: CloseX. NZ1: Cloud.check_name.
  14.1.2 panel admina (A12): zloty heksagram obok zebatki (OptionsPanel
      _hex, tylko Game.is_admin()), AdminSheet: LOKALNIE (BuyButton) i
      GLOBALNIE (SellButton: Tempo, DayHours, PublishAll, Global_*).
      Pasek przyciskow admina w HUD usuniety.
  14.1.1 globalna pauza (admin, panel admina): "Zatrzymaj gre globalnie",
      "Zablokuj logowanie", "Wylacz gre". Wiersz "ustawienia_gry": pauzy
      [[od, do]] (do = 0 -> trwa), pauza, blokada, wylaczona. Gra na zywo
      stoi (Game._process), nadrabianie odejmuje odcinki pauz
      (Czas.pause_overlap, Game._unpaused). Gracz widzi FrozenOverlay.
      Wylaczenie: wszystkie gry zapisuja sie, po 20 s admin wola RPC
      public.snapshot_ferm (Cloud.run_snapshot).
  14.1.0 klatwa gracza: rozkaz "zaraza" z {curse, from_name}, koszt
      curse.cost, raz na dobe (FarmState.curse_day), nieudana wysylka =
      zwrot. U celu zwykla mechanika (Z1: szczepione nie choruja) -
      szczepione stado "odbija" klatwe (okienko).
  13.8.2 L2 lis przy szybkim tempie: kostka nie czesciej niz
      fox.min_roll_real_seconds zegara, powrot z krzakow nie szybciej niz
      fox.min_comeback_real_seconds; wraca "na pewno" najwyzej
      fox.max_comebacks raz z rzedu, po owczarku wcale. Symulacja 12 h,
      tempo 384, plot 80% + owczarek, gracz klika krzaki: bylo ok. 14
      pojawien na godzine, jest ok. 1.
  13.8.2 T3 okienko tempa: grupy pokazane x10 (TempoSheet.GROUP_SCALE).
  13.8.1 rozkazy: Game.order_is_new(sent, done) = sent > done + 1 s.
      Czas rozkazu traci w JSON koncowke (np. ...023,987654 ->
      ...023,98765), przez co naprawa wracala po kazdym wczytaniu.
```

## 7. KONFIGURACJA - wszystkie zmienne

Cala liczbowa konfiguracja jest w data/balance.json i data/breeds.json. Kod
nie ma wpisanych na sztywno cen ani czasow - zmiana liczby w pliku zmienia
gre. Klucze zaczynajace sie od podkreslnika ("_opis") to komentarze; gra je
pomija.

```
  JEDNOSTKI:   ZEGAR = czas rzeczywisty     GRA = czas gry (rozdzial 4)
               0-1   = prawdopodobienstwo (0.25 = 25%)
               zl, kg, szt., px - jak w nazwie
```

Plik JSON nie znosi literowek: kazdy klucz w cudzyslowie, przecinek miedzy
elementami, brak przecinka po ostatnim, kropka (nie przecinek) w liczbach
dziesietnych. Zly plik = gra sie nie uruchomi - dlatego automat na GitHubie
najpierw uruchamia testy i przy bledzie NIC nie wdraza.

### balance.json -> contest

```
  contest.hours
      = 10 [h]
      15.1.0 (KW1): ile godzin trwaja zgloszenia do konkursu pieknosci; wyniki
      po tym czasie (workflow konkurs-wyniki.yml co 10 min).
      uzycie: ContestRules.duration

  contest.prize_mult_hen
      = [250, 100, 40] [x ceny x3]
      15.1.0 (KW1): nagrody konkursu kur - zloto, srebro, braz jako mnoznik
      ceny kury wylosowanej rasy.
      uzycie: ContestRules.prize

  contest.prize_mult_rooster
      = [100, 40, 16] [x ceny x3]
      15.1.0 (KW1): nagrody konkursu kogutow - mnoznik ceny koguta (2,5 x
      kura), tak by nagrody byly rowne kurom.
      uzycie: ContestRules.prize
```

### balance.json -> egg_market

```
  egg_market.limit_base
      = 300 [szt./dobe]
      15.0.4 (SK1): ograniczony skup (przelacznik admina 'skup_limit') -
      dzienny limit jaj po pelnej cenie przy magazynie 0.
      uzycie: Game.market_limit

  egg_market.limit_per_level
      = 500 [szt./dobe]
      15.0.4 (SK1): o tyle rosnie limit z kazdym poziomem magazynu.
      uzycie: Game.market_limit

  egg_market.over_price_share
      = 0.3 [0-1]
      15.0.4 (SK1): ponad limit skup placi taki ulamek pelnej ceny (najpierw
      po pelnej ida najdrozsze jaja).
      uzycie: Game.sale_worth
```

### balance.json -> traits

```
  traits.level_min
      = 1 [poziom]
      15.0.0 (KW1): najnizszy poziom cechy (sila, uroda, odpornosc).
      uzycie: BirdTraits

  traits.level_max
      = 20 [poziom]
      15.0.0 (KW1): najwyzszy poziom cechy.
      uzycie: BirdTraits

  traits.up_chance_max
      = 0.3333 [ulamek]
      15.3.1 (KR4): szansa na poziom wyzszy niz slabszy rodzic przy 1+1.
      uzycie: BirdTraits.up_chance

  traits.up_chance_min
      = 0.02 [ulamek]
      15.3.1 (KR4): ta sama szansa przy 19+19 (miedzy nimi rowno).
      uzycie: BirdTraits.up_chance

  traits.down_chance
      = 0.3333 [ulamek]
      15.3.1 (KR4): szansa na poziom nizszy o 1 niz slabszy rodzic (gdy
      mozliwy).
      uzycie: BirdTraits.weights

  traits.resist_per_level_high
      = 0.045 [ulamek]
      15.3.1 (KR4): przyrost odpornosci na poziom od resist_high_from.
      uzycie: BirdTraits.resist_chance

  traits.resist_high_from
      = 10 [poziom]
      15.3.1 (KR4): od tego poziomu odpornosc rosnie o resist_per_level_high.
      uzycie: BirdTraits.resist_chance

  traits.resist_max
      = 0.9 [ulamek]
      15.3.1 (KR4): najwyzsza szansa odporności (poziom 20 = 90%).
      uzycie: BirdTraits.resist_chance

  traits.start_min
      = 1 [poziom]
      15.0.0 (KW1): kupione ptaki i ptaki ze starych zapisow - najnizszy
      losowany poziom cechy.
      uzycie: BirdTraits.roll_start

  traits.start_max
      = 1 [poziom]
      15.0.0 (KW1): jw. - najwyzszy losowany poziom.
      uzycie: BirdTraits.roll_start

  traits.resist_per_level
      = 0.05 [0-1]
      15.0.0 (KW1): kazdy poziom odpornosci ponad 1 - tyle szansy, ze kura nie
      zlapie zarazy (i jest odporna do konca zycia). Klatwa / zaraza admina
      (pierce) to omija; pierwsza chora ogniska zawsze choruje.
      uzycie: Simulation._spread_outbreak
```

### balance.json -> curse

```
  curse.cost
      = 200 [zł]
      14.1.0: klatwa gracza (zaraza na inna ferme) - koszt; raz na dobe
      kalendarzowa (FarmState.curse_day).
      uzycie: Game.cast_curse
```

### balance.json -> subsidy

```
  subsidy.per_hen
      = 10 [zl]
      14.2.0 (GO1): dzienna doplata ARiMR za kazda dorosla kure.
      uzycie: Game.check_subsidy

  subsidy.rescue_per_coop_level
      = 100 [zl]
      Pomoc interwencyjna dla fermy z 0 kur: tyle x poziom kurnika,
      jednorazowo (14.2.4).
      uzycie: Game.check_subsidy
```

### balance.json -> start

```
  start.protect_days
      = 3 [dni (serwer)]
      15.3.0 (OC1): nowa ferma tyle dni bez zwyklego lisa i zarazy; konczy sie
      wczesniej przy psie + kurniku 3 + plocie 3.
      uzycie: FarmState.protected_at

  start.money
      = 150 [zl]
      Pieniadze nowej fermy.
      uzycie: Game.new_game

  start.eggs
      = 0 [szt.]
      Jaja w magazynie nowej fermy.
      uzycie: Game.new_game

  start.feed
      = 20 [kg]
      Pasza w magazynie nowej fermy.
      uzycie: Game.new_game

  start.hens
      = ["leghorn", "leghorn", "leghorn"] [lista id ras]
      Kury nowej fermy - po jednym wpisie na sztuke. Id z breeds.json.
      uzycie: Game.new_game

  start.roosters
      = ["leghorn"] [lista id ras]
      Koguty nowej fermy. Bez koguta danej rasy jej kury nie znosza.
      uzycie: Game.new_game
```

### balance.json -> economy

```
  economy.rooster_price_multiplier
      = 2.5 [mnoznik]
      Cena koguta = cena kury tej samej rasy razy ta liczba. 2.5 oznacza 250%.
      uzycie: FarmState.hen_buy_price

  economy.egg_sale_lot
      = 100 [szt.]
      Ile jaj sprzedaje jedno dotkniecie przycisku w sklepie. Najstarsze
      najpierw, bez wzgledu na rase. Mniej jaj niz partia = sprzedaje resztke.
      uzycie: Game.sell_eggs, Game.egg_sale_lot

  economy.feed_per_hen_minute
      = 0.0068 [kg / min GRY]
      Ile paszy zjada jeden dorosly ptak (kura albo kogut) na minute GRY. Na
      godzine zegara: wartosc * 60 * scale.
      uzycie: FarmState.feed_per_minute, Simulation._step

  economy.chick_feed_multiplier
      = 0.5 [mnoznik]
      Pisklę zjada tyle razy wiecej niz dorosly ptak (0.5 = polowe).
      uzycie: FarmState.feed_per_minute

  economy.egg_spoil_hours
      = 4.1667 [h ZEGARA]
      Po tylu godzinach niesprzedane jajo w magazynie gnije i znika. 0 wylacza
      gnicie. Wiek jaj trzyma FarmState.egg_ages.
      uzycie: Simulation._advance_egg_spoilage, FarmState.age_eggs
```

### balance.json -> run

```
  run.max_eggs_on_ground
      = 40 [szt.]
      Ile jaj moze lezec naraz na trawie do zebrania palcem. Nadmiar idzie
      prosto do magazynu (o ile jest miejsce).
      uzycie: Simulation._lay_eggs

  run.max_visible_hens
      = 36 [szt.]
      Ile kur najwyzej rysujemy na wybiegu. Stado moze byc wieksze - reszta
      jest w kurniku. Chroni wydajnosc na telefonach.
      uzycie: scenes/farm/farm.gd

  run.area.x
      = 110 [px]
      Lewa krawedz wybiegu we wspolrzednych sceny 1080x1920.
      uzycie: scenes/farm/*

  run.area.y
      = 975 [px]
      Gorna krawedz wybiegu.
      uzycie: scenes/farm/*

  run.area.w
      = 860 [px]
      Szerokosc wybiegu.
      uzycie: scenes/farm/*

  run.area.h
      = 550 [px]
      Wysokosc wybiegu.
      uzycie: scenes/farm/*

  run.pickup_radius
      = 300 [px]
      Dotkniecie zbiera wszystkie jaja w tym promieniu, a nie tylko jedno.
      uzycie: scenes/farm/ground_egg.gd
```

### balance.json -> offline

```
  offline.max_hours
      = 72 [h ZEGARA]
      Najdluzsza przerwa rozliczana po powrocie. Dluzsza nieobecnosc liczy sie
      jak ta liczba godzin.
      uzycie: Game._apply_elapsed

  offline.report_hours
      = 0.1 [h ZEGARA]
      Po przerwie co najmniej tylu godzin gra pokazuje KRONIKE FERMY z
      podsumowaniem i dziennikiem zdarzen.
      uzycie: Game._apply_elapsed, AwayReportPanel

  offline.scale
      = 1.0 [mnoznik]
      TEMPO GRY. Sekunda zegara to tyle sekund gry. 1/3 = gra plynie trzy razy
      wolniej od zegara. Zmiana przelicza WSZYSTKIE czasy oznaczone GRA -
      zmieniaj ostroznie.
      uzycie: GameData.time_scale, wszedzie
```

### balance.json -> incubator

```
  incubator.eggs_per_chick
      = 1 [szt.]
      Ile jaj tej samej rasy idzie na jedno pisklę (15.0.0: 1 - tylko jaja
      ZAPLODNIONE od pary rozplodowej).
      uzycie: Game.incubate

  incubator.rooster_share
      = 0.5 [0..1]
      Jaka czesc wyklutych piskląt to kogutki. 0.5 = jak w naturze, pol na
      pol. Plec losowana przy wykluciu, zapisywana w pisklęciu ("rooster" w
      zapisie).
      uzycie: Chick.roll_rooster, Simulation._advance_incubator
```

### balance.json -> hunger

```
  hunger.offline_max_share
      = 0.5 [0-1]
      Przy nadrabianiu nieobecnosci stado moze stracic najwyzej taki ulamek
      (glod + choroba + lis RAZEM). Powrot do gry nie moze oznaczac pustego
      wybiegu.
      uzycie: Simulation.advance (loss_budget)

  hunger.reference_hens
      = 10 [szt.]
      Wielkosc stada, dla ktorej obowiazuje goly death_interval_seconds.
      uzycie: Simulation._advance_hunger

  hunger.grace_minutes
      = 120.0 [min GRY]
      Po skonczeniu paszy przez tyle minut nic sie nie dzieje. Potem zaczynaja
      padac kury.
      uzycie: Simulation._advance_hunger

  hunger.death_interval_seconds
      = 2000.0 [s GRY]
      Odstep miedzy kolejnymi padnieciami z glodu przy stadzie o wielkosci
      reference_hens. Wieksze stado pada proporcjonalnie szybciej: odstep = ta
      liczba / max(1, stado / reference_hens).
      uzycie: Simulation._advance_hunger

  hunger.corpse_seconds
      = 43200.0 [s ZEGARA]
      13.8.0 (A6): jak dlugo zwloki (z glodu, choroby, lisa) leza na wybiegu -
      czas zegara, bez tempa (czas.json psucie.zwloki_leza_na_zegarku, doba).
      Lopata (Game.bury_corpses) chowa wszystkie.
      uzycie: core/model/corpse.gd
```

### balance.json -> disease

```
  disease.vaccine_price
      = 0 [zl]
      Stala czesc ceny szczepienia calego stada (niezalezna od liczby kur).
      Cena = ta liczba + vaccine_price_per_hen * zdrowe niezaszczepione.
      uzycie: Game.vaccine_price

  disease.vaccine_price_per_hen
      = 5 [zl / szt.]
      Zmienna czesc ceny szczepienia, za kazdego ZDROWEGO niezaszczepionego
      ptaka. Szczepionka nie leczy.
      uzycie: Game.vaccine_price, Game.buy_vaccine

  disease.mcdonalds_price
      = 5 [zl]
      Ile skup placi za chora kure (kazda rasa tyle samo). Jedyne wyjscie z
      chora sztuka.
      uzycie: Game.cull_hen, Game.mcdonalds_price

  disease.survive_share_min
      = 0.0 [0-1]
      Najmniejsza szansa, ze chory ptak wyzdrowieje (losowana raz na ognisko).
      uzycie: Simulation._start_outbreak

  disease.survive_share_max
      = 0.3 [0-1]
      Najwieksza szansa wyzdrowienia (0.3 = do 30% chorych przezywa).
      uzycie: Simulation._start_outbreak

  disease.survive_share_step
      = 0.1 [0-1]
      Krok losowania szansy wyzdrowienia (0.1 = 0%, 10%, 20%, 30%). Ozdrowialy
      ptak jest odporny do konca zycia (jak zaszczepiony).
      uzycie: Simulation._advance_disease

  disease.exp_from_hens
      = 50 [ptakow]
      Od tylu ptakow na fermie zaraza rosnie wykladniczo (13.1.0): szansa
      wybuchu i tempo roznoszenia.
      uzycie: FarmState.disease_size_factor

  disease.exp_double_hens
      = 15 [ptakow]
      Co tyle ptakow ponad prog szansa i tempo zarazy sie podwajaja (15 -> 100
      ptakow ok. 100x czesciej niz 20).
      uzycie: FarmState.disease_size_factor

  disease.mutation_speedup
      = 1.0 [x]
      Po kazdym przeskoku na inna rase (mutacji) zaraza roznosi sie tyle razy
      szybciej; po pierwszym przezywa polowa mniej, po drugim nikt.
      uzycie: Simulation._mutate_outbreak

  disease.mutation_chance
      = 0.33 [0-1]
      14.9.0 (ZR1): szansa, ze gdy rasa ogniska wymrze, zaraza przeskoczy na
      inna rase (inaczej ognisko sie konczy).
      uzycie: Simulation._advance_disease

  disease.roll_seconds
      = 12.5 [s ZEGARA]
      Co tyle sekund leci kostka na wybuch choroby (gra aktywna i w tle tak
      samo).
      uzycie: Simulation._advance_disease

  disease.rate_per_hour
      = [[10, 0.0], [20, 0.24], [50, 2.4], [100, 7.199999999999999]] [lista
      [ptaki, szansa/h]]
      Krzywa szansy na wybuch na GODZINE od wielkosci stada (dorosle ptaki).
      Miedzy punktami liniowo, ponizej pierwszego i powyzej ostatniego plasko.
      Szansa jednej kostki = szansa/h * roll_seconds / 3600.
      uzycie: FarmState.disease_rate_per_hour

  disease.grace_minutes
      = 6.25 [min ZEGARA]
      Przez tyle minut od zalozenia fermy nikt nie choruje.
      uzycie: Simulation._advance_disease

  disease.death_minutes
      = 1.0417 [min ZEGARA]
      Chora kura pada po tylu minutach REALNYCH. Leku nie ma (od 12.20).
      uzycie: Simulation._advance_disease

  disease.spread_seconds
      = 12.5 [s ZEGARA]
      W trakcie ogniska co tyle sekund zaraza przechodzi na kolejna zdrowa,
      niezaszczepiona kure.
      uzycie: Simulation._spread_outbreak

  disease.spread_min_seconds
      = 0.2083 [s]
      Najszybsze roznoszenie: zaraza nie przechodzi czesciej niz co tyle
      sekund.
      uzycie: Simulation._spread_outbreak

  disease.spread_rand_min
      = 1800.0 [s NATURY]
      14.9.0 (ZR1): w ognisku kolejna kura zaraza sie najwczesniej po tylu
      sekundach (czas.json choroba.zarazanie_min, 30 min zegara).
      uzycie: Simulation._spread_outbreak

  disease.spread_rand_max
      = 7200.0 [s NATURY]
      14.9.0 (ZR1): najpozniej po tylu (choroba.zarazanie_max, 2 h zegara).
      Losowo z przedzialu; wielkosc stada i mutacja nie przyspieszaja.
      uzycie: Simulation._spread_outbreak

  disease.calm_hours_min
      = 24.0 [h ZEGARA]
      Najkrotszy spokoj po wygasnieciu ogniska (kostka nie rzuca).
      uzycie: Simulation._end_outbreak

  disease.calm_hours_max
      = 24.0 [h ZEGARA]
      Najdluzszy spokoj po ognisku. Losowany z przedzialu min..max.
      uzycie: Simulation._end_outbreak
```

### balance.json -> paruvex

```
  paruvex.arrive_min
      = 20 [s ZEGARA]
      14.2.0 (A13): Janusz przyjezdza najwczesniej po tylu sekundach.
      uzycie: Game.call_paruvex

  paruvex.arrive_max
      = 60 [s ZEGARA]
      Najpozniej po tylu sekundach.
      uzycie: Game.call_paruvex

  paruvex.price_per_corpse
      = 1 [zl]
      Ile Paruvex placi za jedna padla kure.
      uzycie: Game.paruvex_collect

  paruvex.stand_seconds
      = 300 [s]
      14.9.0 (PV4): ile sekund auto Paruvexu stoi na wybiegu i laduje zwloki
      po jednej (5 min).
      uzycie: Game._paruvex_loading_tick
```

### balance.json -> fox

```
  fox.min_hens
      = 5 [szt.]
      Przy mniejszym stadzie lis nie przychodzi.
      uzycie: Simulation._advance_fox

  fox.chance
      = 0.3333 [0-1]
      Szansa, ze kostka przyprowadzi lisa.
      uzycie: Simulation._advance_fox

  fox.scare_taps
      = 20 [szt.]
      Stara pula trafien palcem (sprzed 13.0.2). Zostaje jako zapas, od 13.0.2
      lisa przegania jego zycie (fox.hp_*).
      uzycie: Game.poke_fox

  fox.hp_min
      = 5 [pkt]
      Najmniejsze zycie lisa. Palec zabiera 1 pkt, pies wiecej
      (pies[].obrazenia_*). Pasek nad lisem pokazuje, ile zostalo.
      uzycie: FarmState.roll_fox_hp, scenes/farm/fox.gd (pasek)

  fox.hp_max
      = 50 [pkt]
      Najwieksze zycie lisa.
      uzycie: FarmState.roll_fox_hp

  fox.hp_mean
      = 20 [pkt]
      Srodek rozkladu Gaussa zycia lisa - tyle ma zwykle.
      uzycie: FarmState.roll_fox_hp

  fox.hp_sd
      = 8 [pkt]
      Odchylenie Gaussa zycia lisa. Im mniejsze, tym lisy bardziej podobne.
      uzycie: FarmState.roll_fox_hp

  fox.hand_return_factor
      = 0.1 [mnoznik 0.01-1]
      Lis przegoniony PALCEM wraca tyle razy szybciej (odstep kostki mnozony
      przez te liczbe). Nie dziala, gdy ferma ma psa albo plot.
      uzycie: Simulation._advance_fox

  fox.carcass_share
      = 0.5 [0-1]
      Szansa, ze zabita przez lisa kura zostanie na wybiegu jako zwloki.
      Reszte lis wynosi.
      uzycie: Simulation._fox_grabs_one

  fox.kill_interval_min
      = 3.0 [s ZEGARA]
      Najkrotszy odstep miedzy kolejnymi zabitymi kurami. Kazdy odstep
      losowany od nowa z przedzialu min..max.
      uzycie: Simulation._advance_fox

  fox.kill_interval_max
      = 10.0 [s ZEGARA]
      Najdluzszy taki odstep.
      uzycie: Simulation._advance_fox

  fox.kill_share_min
      = 30 [%]
      Najmniejszy lup lisa w procentach stada (13.0.4). Losowany przy wejsciu
      rozkladem Gaussa i przycinany do min..max.
      uzycie: FarmState.roll_fox_share

  fox.kill_share_max
      = 100 [%]
      Najwiekszy lup w procentach stada (100 = cale stado; zwykle tylko rzez).
      uzycie: FarmState.roll_fox_share

  fox.kill_share_mean
      = 55 [%]
      Srodek Gaussa lupu - tyle procent stada lis zabiera zwykle.
      uzycie: FarmState.roll_fox_share

  fox.kill_share_sd
      = 15 [%]
      Odchylenie Gaussa lupu w punktach procentowych.
      uzycie: FarmState.roll_fox_share

  fox.kill_all_seconds
      = 60.0 [s]
      W ile mniej wiecej sekund lis zabiera caly lup. Przy duzym stadzie
      odstepy kill_interval_* sa skracane, zeby sie zmiescil.
      uzycie: Simulation._fox_arrives (fox_kill_speed)

  fox.night_coop_block_per_level
      = 0.1 [ulamek]
      W nocy plot nie dziala i pies spi - chroni kurnik: tyle na poziom
      (poziom 1 = 10% ... 9 = 90%).
      uzycie: FarmState.night_coop_block

  fox.visit_max_minutes
      = 10.0 [min ZEGARA]
      Bezpiecznik: lis nie zostaje dluzej, nawet gdy nie zebral lupu (np.
      przez limit strat przy nadrabianiu).
      uzycie: FarmState.fox_visit_seconds

  fox.killed_return_multiplier
      = 5.0 [mnoznik]
      Po ZAGRYZIENIU lisa przez psa odstep do nastepnej kostki jest tyle razy
      dluzszy.
      uzycie: Simulation._advance_fox

  fox.lurk_min_seconds
      = 10.0 [s ZEGARA]
      Najkrocej, ile lis czai sie w krzakach (gra AKTYWNA), zanim ruszy pod
      plot. Przy grze w tle faza jest pomijana.
      uzycie: FarmState.fox_lurk_seconds, FarmFox.lurk

  fox.lurk_max_seconds
      = 30.0 [s ZEGARA]
      Najdluzej, ile lis czai sie w krzakach. Czas losowany z przedzialu
      min..max.
      uzycie: FarmState.fox_lurk_seconds

  fox.approach_seconds
      = 4.0 [s ZEGARA]
      Ile trwa droga lisa z krzaka pod plot. Dopiero gdy dojdzie, plot losuje
      (block_chance), czy go zawroci. Wszystkie trzy na 0 wylaczaja faze - lis
      wchodzi od razu.
      uzycie: Simulation._fox_at_fence

  fox.massacre_chance
      = 0.05 [0-1]
      Szansa, ze lis, ktory wszedl na wybieg fermy BEZ psa, wybije cale stado
      (rzez). Z psem nigdy.
      uzycie: Simulation._fox_arrives

  fox.massacre_pace_factor
      = 0.25 [mnoznik 0.05-1]
      W rzezi odstep miedzy ofiarami jest mnozony przez te liczbe (lis zabija
      szybciej).
      uzycie: Simulation._fox_kill_gap

  fox.night_chance
      = 0.3333 [ulamek]
      Noc (13.8.0): lis przychodzi najwyzej raz na noc - kostka k6, szansa 1/6
      bez wzgledu na wielkosc stada.
      uzycie: FarmState.night_fox_chance, Simulation._advance_fox

  fox.unguarded_visit_factor
      = 2.0 [x]
      13.8.0 (A9): ferma bez psa i bez plotu - wizyta lisa tyle razy dluzsza.
      uzycie: Simulation._fox_arrives

  fox.min_roll_real_seconds
      = 1200 [s ZEGARA]
      13.8.2 (L2): kostka lisa idzie z tempem gry, ale nie czesciej niz co
      tyle sekund zegara (przy tempie 48 bez znaczenia, przy 384 zamiast co
      7,5 min - co 20 min).
      uzycie: FarmState.fox_roll_floor

  fox.min_comeback_real_seconds
      = 120 [s ZEGARA]
      13.8.2 (L2): wyploszony z krzakow lis wraca nie szybciej niz po tyle (do
      3 x tyle) sekund zegara.
      uzycie: FarmState.roll_fox_comeback

  fox.max_comebacks
      = 1 [razy]
      13.8.2 (L2): ile razy z rzedu wyploszony lis wraca na pewno; przegnany
      przez owczarka nie wraca na pewno.
      uzycie: Game._fox_comes_back_soon

  fox.night_coop_block_max
      = 0.95 [ulamek]
      Gorna granica ochrony kurnika w nocy (0,98 na poziomie 10 - lis zawsze
      ma 2%).
      uzycie: FarmState.night_coop_block

  fox.night_coop_block_top_level
      = 9 [poziom]
      15.4 (MG1): poziom kurnika (liczony od 0), na ktorym ochrona w nocy
      wynosi night_coop_block_max (9 = poziom 10).
      uzycie: FarmState.night_coop_block

  fox.night_coop_block_above
      = 0.02 [ulamek]
      15.4 (MG1): ile ochrony w nocy dochodzi za kazdy poziom kurnika powyzej
      night_coop_block_top_level (11: 97%, 12: 99%).
      uzycie: FarmState.night_coop_block

  fox.night_kill_mean
      = 30 [%]
      Lis w kurniku w nocy: srodek Gaussa lupu (procent stada).
      uzycie: FarmState.roll_night_share

  fox.night_kill_sd
      = 15 [%]
      Odchylenie Gaussa nocnego lupu (punkty procentowe).
      uzycie: FarmState.roll_night_share

  fox.night_kill_min
      = 10 [%]
      15.3.0 (LS1 D): najmniejszy nocny lup (procent stada); Gauss jest
      przycinany do night_kill_min..100%.
      uzycie: FarmState.roll_night_share

  fox.night_kill_full_chance
      = 0.01 [ulamek]
      15.3.0 (LS1 D): szansa, ze lis w kurniku wybije cale stado.
      uzycie: FarmState.roll_night_share

  fox.dog_gone_wait_seconds
      = 21600 [s ZEGARA (serwer)]
      15.3.0 (LR1): po tylu sekundach od smierci psa ze starosci (bez nowego
      psa) zaczynaja sie godzinne losowania rzezi.
      uzycie: Simulation._dog_gone_raid

  fox.dog_gone_every_seconds
      = 3600 [s ZEGARA (serwer)]
      15.3.0 (LR1): co tyle sekund kolejne losowanie rzezi na fermie bez psa.
      uzycie: Simulation._dog_gone_raid

  fox.dog_gone_chance
      = 0.3333 [ulamek]
      15.3.0 (LR1): szansa jednego losowania - lis podchodzi pod plot i robi
      rzez (plot / w nocy kurnik chroni normalnie).
      uzycie: Simulation._dog_gone_raid

  fox.roll_minutes
      = 1440.0 [min ZEGARA]
      Co tyle minut leci kostka na przyjscie lisa - w grze i w tle tak samo
      (od 12.21).
      uzycie: Simulation._advance_fox

  fox.grace_minutes
      = 18.75 [min ZEGARA]
      Przez tyle minut od zalozenia fermy lis nie przychodzi.
      uzycie: Simulation._advance_fox

  fox.lurk_comeback_min_minutes
      = 1.25 [min]
      Lis wygoniony z krzakow wraca NA PEWNO (bez kostki) po losowym czasie
      min..max minut zegara.
      uzycie: Game.poke_lurking_fox, Simulation._advance_fox

  fox.lurk_comeback_max_minutes
      = 3.75 [min]
      Najdluzszy czas powrotu lisa wygonionego z krzakow.
      uzycie: Game.poke_lurking_fox
```

### balance.json -> win

```
  win.money
      = 2500000 [zl]
      Wygrana po uzbieraniu tylu pieniedzy.
      uzycie: Simulation.check_win

  win.collection
      = false [tak/nie]
      true = wygrana takze za zebranie wszystkich ras.
      uzycie: Simulation.check_win
```

### balance.json -> buildings

```
  buildings.storage.spoil_slowdown_max
      = 3.0 [x]
      13.8.0 (A8): na najwyzszym poziomie magazynu jaja psuja sie tyle razy
      wolniej (liniowo od poziomu 0 = x1).
      uzycie: FarmState.egg_spoil_slowdown
```

### balance.json -> session

```
  session.require_code
      = false [tak/nie]
      true = przy wejsciu do gry trzeba wpisac kod fermy, a stan przychodzi z
      serwera. Dziala tylko przy wlaczonym backendzie.
      uzycie: Game.must_enter_code

  session.require_code_after_minutes
      = 0.0 [min ZEGARA]
      0 = kod przy KAZDYM wejsciu. Liczba > 0 = dopiero po takiej przerwie.
      uzycie: Game.must_enter_code
```

### balance.json -> zamowienia

```
  zamowienia.on
      = true [tak/nie]
      15.3.0 (ZM1): zamowienia specjalne wlaczone.
      uzycie: Game.check_special_order

  zamowienia.n_base
      = 2 [szt]
      15.3.0 (ZM1): N najwyzej round(n_base + n_per_level * srednia poziomow).
      uzycie: Game.order_size

  zamowienia.n_per_level
      = 1.5 [szt]
      15.3.0 (ZM1): przyrost N na poziom sredniej (kurnik, magazyn, inkubator,
      plot; od 1).
      uzycie: Game.order_size

  zamowienia.min_max
      = 20 [poziom]
      15.3.0 (ZM1): najwyzsza wymagana cecha.
      uzycie: Game.order_options

  zamowienia.price_factor
      = 3 [x]
      15.3.0 (ZM1): zaplata = tyle razy cena ptaka w sklepie za sztuke.
      uzycie: Game._roll_order

  zamowienia.n_min
      = 2 [szt]
      15.3.1 (ZM2): zamowienie co najmniej na tyle ptakow (mniej - ta
      rasa/plec odpada).
      uzycie: Game.order_options

  zamowienia.min_level
      = 2 [poziom]
      15.3.1 (ZM2): najnizsza wymagana cecha (nizsza - zamowienie za latwe,
      odpada).
      uzycie: Game.order_options

  zamowienia.breed_time_share
      = 0.6 [ulamek]
      15.3.1 (ZM2): wyhodowane ptaki licza sie, gdy wyleg + odchow trwa
      najwyzej tyle czasu waznosci zamowienia.
      uzycie: Game.order_production
```

### balance.json -> magic

```
  magic.hatch_seconds
      = 10800.0 [s NATURY]
      14.8.0 (SW1): jak dlugo tajemnicze jajo z paczki swiatecznej siedzi w
      inkubatorze (czas.json swieta.wyklucie, grupa inkubacja).
      uzycie: Simulation._advance_magic
```

### balance.json -> birds

```
  birds.life_seconds_min
      = 1814400.0 [s NATURY]
      15.0.0 (KW1): najkrotsze zycie doroslej kury i koguta (czas.json
      ptaki.zycie_min, 21 d zegara; grupa starzenie).
      uzycie: BirdTraits.roll_life

  birds.life_seconds_max
      = 2592000.0 [s NATURY]
      15.0.0 (KW1): najdluzsze zycie doroslego ptaka (czas.json
      ptaki.zycie_max, 30 d zegara). Losowanie Gaussa, srodek najczesciej. Po
      zyciu ptak pada - zwloki 'old'.
      uzycie: Simulation._advance_birds

  birds.life_days_max
      = 30 [dni]
      15.0.5 (ZY1): najdluzsze zycie w dniach zegara z czas.json (domyslne dla
      ustawienia admina 'Zycie nowych kur i kogutow'; najkrotsze = 70%).
      uzycie: Game.bird_life_max_days
```

### balance.json -> fire

```
  fire.burn_seconds
      = 3600.0 [s NATURY]
      14.7.0 (PZ1): jak dlugo plonie budynek, zanim splonie calkiem (czas.json
      pozar.plonie, grupa tempa budowy).
      uzycie: Simulation._advance_fire

  fire.truck_min
      = 60.0 [s NATURY]
      14.7.0 (PZ1): najkrotszy dojazd strazy po telefonie 998
      (pozar.straz_dojazd_min).
      uzycie: Game.call_firefighters

  fire.truck_max
      = 300.0 [s NATURY]
      14.7.0 (PZ1): najdluzszy dojazd strazy (pozar.straz_dojazd_max).
      uzycie: Game.call_firefighters

  fire.extinguish_min
      = 60.0 [s NATURY]
      14.7.0 (PZ1): najkrotsze gaszenie po przyjezdzie strazy
      (pozar.gaszenie_min).
      uzycie: Simulation._advance_fire

  fire.extinguish_max
      = 300.0 [s NATURY]
      14.7.0 (PZ1): najdluzsze gaszenie (pozar.gaszenie_max).
      uzycie: Simulation._advance_fire
```

### rozbudowy.json - poziomy budynkow (plik do recznej edycji)

Od 12.22 wszystkie poziomy kurnika, magazynu, inkubatora, plotu i psa sa w
jednym pliku data/rozbudowy.json: polskie klucze, nazwy zwyklym tekstem (bez
strings.csv). Na gorze pliku jest instrukcja "_jak_edytowac".
GameData.apply_upgrades przepisuje go przy starcie gry na
balance.buildings.coop/storage/guard/dog, balance.incubator i
economy.feed_options/feed_pack_size/price - reszta kodu czyta stare pola.
Zly numer poziomu albo pusta nazwa = blad w tescie i nic sie nie wdraza.

```
  kurnik[].poziom   [nr]
      Numer poziomu, 0 = start. Kolejne liczby od 0 - inaczej gra zglasza blad
      (test).
      uzycie: GameData.apply_upgrades

  kurnik[].nazwa   [tekst]
      Nazwa poziomu kurnika, pokazywana w panelu i kronice.
      uzycie: panel kurnika

  kurnik[].cena   [zl]
      Cena przejscia NA ten poziom (poziom 0: pomijana).
      uzycie: Game.upgrade_building

  kurnik[].budowa   [czas NATURY]
      Ile trwa budowa (np. "4 h"); na zegarku / tempo (tempo_gry x
      tempo.budowy z czas.json). Przy tempie 48: 5-60 min, rosnaco - test.
      Placi sie od razu, w trakcie budynek dziala na starym poziomie.
      uzycie: Simulation._advance_construction

  kurnik[].miejsc   [szt.]
      Dorosle ptaki (kury i koguty), ktore mieszcza sie w kurniku.
      uzycie: FarmState.coop_capacity

  magazyn[].pasza_kg   [kg]
      14.6.0 (PA1): najwiecej paszy w magazynie = miejsca kurnika tego samego
      poziomu x 20 kg (zapas na 3-4 dni pelnego kurnika). Ponad limit nie da
      sie dokupic.
      uzycie: FarmState.feed_capacity, Game.buy_feed

  magazyn[].poziom   [nr]
      Numer poziomu, 0 = start.
      uzycie: GameData.apply_upgrades

  magazyn[].nazwa   [tekst]
      Nazwa poziomu magazynu.
      uzycie: panel magazynu

  magazyn[].cena   [zl]
      Cena przejscia NA ten poziom.
      uzycie: Game.upgrade_building

  magazyn[].budowa   [czas NATURY]
      Czas budowy jak w kurniku.
      uzycie: Simulation._advance_construction

  magazyn[].jaj   [szt.]
      Limit jaj w magazynie; nadmiar przepada przy znoszeniu.
      uzycie: FarmState.egg_capacity

  pasza_zl_kg   [zl]
      Cena kilograma paszy bez znizki.
      uzycie: FarmState.feed_pack

  pasza_do_kupienia[].nazwa   [tekst]
      Nazwa opakowania na przycisku paszy w sklepie (worek, big-bag).
      uzycie: FarmState.feed_pack, panel sklepu

  pasza_do_kupienia[].kg   [kg]
      Ile paszy kupuje ten przycisk.
      uzycie: FarmState.feed_pack, Game.buy_feed

  pasza_do_kupienia[].znizka_proc   [%]
      O ile taniej za kg niz pasza_zl_kg. Zalezy od wielkosci opakowania, NIE
      od magazynu (wlasciciel 25.11).
      uzycie: GameData.apply_upgrades, FarmState.feed_pack

  inkubator[].poziom   [nr]
      Numer poziomu, 0 = start.
      uzycie: GameData.apply_upgrades

  inkubator[].nazwa   [tekst]
      Nazwa poziomu inkubatora.
      uzycie: panel inkubatora

  inkubator[].cena   [zl]
      Cena przejscia NA ten poziom.
      uzycie: Game.upgrade_building

  inkubator[].budowa   [czas NATURY]
      Czas budowy jak w kurniku.
      uzycie: Simulation._advance_construction

  inkubator[].jaj   [szt.]
      Ile jaj grzeje sie naraz. Miejsca (pisklęta naraz) = jaj /
      incubator.eggs_per_chick, w dol.
      uzycie: FarmState.incubator_slots

  plot[].poziom   [nr]
      Numer plotu, 0 = startowy plotek (14.0). Musza byc 10 (0..9) - tyle jest
      grafik (tools/gen_fence.py, fence_front_N / fence_side_N).
      uzycie: GameData.apply_upgrades

  plot[].nazwa   [tekst]
      Nazwa plotu w panelu kurnika.
      uzycie: panel kurnika

  plot[].cena   [zl]
      Cena przejscia NA ten poziom (poziom 0: pomijana).
      uzycie: Game.upgrade_building

  plot[].budowa   [czas NATURY]
      14.0: plot sie buduje jak kurnik; czas = polowa kurnika na tym samym
      poziomie (test). W trakcie dziala stary plot.
      uzycie: Simulation._advance_construction

  plot[].lis_zawraca_proc   [%]
      W ilu procentach podejsc lis zawraca przy plocie i w ogole nie wchodzi.
      uzycie: FarmState.fox_block_chance

  pies[].poziom   [nr]
      Numer psa, od 1. Musza byc 2: kundel i owczarek (od numeru zalezy
      grafika).
      uzycie: GameData.apply_upgrades

  pies[].nazwa   [tekst]
      Nazwa psa w panelu kurnika.
      uzycie: panel kurnika

  pies[].cena   [zl]
      Cena psa.
      uzycie: Game.buy_dog

  pies[].kurnik_od   [poziom]
      14.2.0 (PS1): od tego poziomu kurnika (1-10) pies jest w sklepie.
      uzycie: Game.dog_allowed

  pies[].probuje_co_s   [s ZEGARA]
      Co tyle sekund wizyty lisa pies rzuca kostka.
      uzycie: FarmState.dog_interval

  pies[].przegania_proc   [%]
      Szansa, ze rzut sie uda i lis wyleci z wybiegu.
      uzycie: FarmState.dog_chance

  pies[].zagryza_proc   [%]
      Gdy lisowi skonczy sie zycie: szansa, ze pies go ZAGRYZIE (inaczej lis
      ucieka). Kundle 0, owczarek i kangal 100.
      uzycie: FarmState.dog_kill_chance

  pies[].dobiega_s   [s]
      14.3.0: po tylu sekundach pogoni pies dopada lisa - od tej chwili lis
      nie zabija kur (do przegonienia albo ucieczki psa). Dziala, gdy
      przelacznik admina pies_dobieg jest wlaczony (nowy tryb).
      uzycie: FarmState.dog_reach_seconds, Simulation

  pies[].lis_bierze_max_kur   [szt]
      14.2.7: pies, ktory ruszyl na lisa, w koncu go przegania - lis zabiera
      najwyzej tyle kur. Bez limitu, gdy pies nie uslyszy, spi (noc) albo
      stchorzy.
      uzycie: FarmState.dog_fox_cap, Simulation._fox_arrives

  pies[].lis_bierze_min_proc   [%]
      15.3.0 (LS1 B): na duzej fermie lis zabiera co najmniej tyle % stada
      (wieksze z limitu sztuk i tego procentu). Duzy kundel 4, owczarek 2,5,
      kangal 1.
      uzycie: FarmState.dog_fox_cap

  pies[].lis_bierze_max_proc   [%]
      14.2.7: to samo jako % stada (zaokraglone w gore); liczy sie mniejsza z
      dwoch granic.
      uzycie: FarmState.dog_fox_cap

  pies[].nie_slyszy_proc   [%]
      Szansa, ze pies w ogole nie uslyszy lisa przy danej wizycie (stary
      gluchy kundel 50%). Losowane przy wejsciu lisa.
      uzycie: FarmState.roll_dog_visit

  pies[].tchorzy_proc   [%]
      Szansa, ze pies po tchorzy_po_s sekundach pogoni sam ucieknie do budy
      (maly tchorzliwy kundel 33%).
      uzycie: FarmState.roll_dog_visit, Simulation

  pies[].tchorzy_po_s   [s]
      Po ilu sekundach pogoni tchorzliwy pies ucieka.
      uzycie: FarmState.dog_quit_left

  pies[].obrazenia_min   [pkt]
      Najslabsze udane ugryzienie: tyle zycia zabiera lisu. Gdy zycie spadnie
      do zera, lis ucieka albo (zagryza_proc) ginie.
      uzycie: FarmState.dog_damage, Simulation

  pies[].obrazenia_max   [pkt]
      Najmocniejsze ugryzienie (losowo rowno z przedzialu).
      uzycie: FarmState.dog_damage

  pies[].zyje_min   [czas]
      14.2.6: najkrotsze zycie psa, np. "7 d zegara" = 7 dni zegara przy
      DOMYSLNYM tempie (tempo gry i grupa pies skracaja / wydluzaja). Losowane
      przy zakupie rozkladem Gaussa (srodek przedzialu).
      uzycie: FarmState.roll_dog_life

  pies[].zyje_max   [czas]
      Najdluzsze zycie psa. Po nim pies umiera (Simulation._advance_dog).
      uzycie: FarmState.roll_dog_life
```

### rozbudowy.json - aktualne wartosci

```
  KURNIK:
    0. budka z palet po dziadku - 20 miejsc, 0 zl, 0.0 min
    1. szopa kryta papą z dobudówką z desek - 35 miejsc, 150 zl, 5.0 min
    2. stary kamper bez kół przerobiony na kurnik - 55 miejsc, 450 zl, 24.0
    min
    3. ocieplony garaż blaszany 4×6 m - 96 miejsc, 2500 zl, 72.0 min
    4. kurnik z płyty warstwowej 5×6 m - 125 miejsc, 7000 zl, 192.0 min
    5. murowany kurnik 5×7 m stawiany ze szwagrem - 160 miejsc, 20000 zl,
    720.0 min
    6. murowany kurnik 8×8 m z wybiegiem - 255 miejsc, 55000 zl, 1440.0 min
    7. kurnik 10×10 m z automatycznym karmieniem - 450 miejsc, 150000 zl,
    2880.0 min
    8. nowoczesny kurnik 12×12 m z wolierą i wentylacją - 680 miejsc, 420000
    zl, 5760.0 min
    9. kurzy pałacyk: ekoferma 12×20 m z hektarem pastwiska - 1200 miejsc,
    1200000 zl, 11520.0 min
    10. Kurza Twierdza: kamienny kurnik z basztami i wybiegiem za murem - 2000
    miejsc, 3000000 zl, 23040.0 min
    11. Wielka Kurza Cytadela: pałac na wzgórzu z ogrodem dla kur - 3500
    miejsc, 8000000 zl, 46080.0 min

  MAGAZYN:
    0. lodówka w piwnicy - 200 jaj, 0 zl, 0.0 min
    1. zardzewiały Żuk bez kół - 1000 jaj, 100 zl, 5.0 min
    2. garaż blaszany 3×5 m - 3000 jaj, 420 zl, 24.0 min
    3. kontener z regałami - 10000 jaj, 2000 zl, 72.0 min
    4. kontener-chłodnia i silos na paszę - 25000 jaj, 6000 zl, 192.0 min
    5. magazyn z płyty warstwowej 8×10 m i silos 10 t - 60000 jaj, 18000 zl,
    720.0 min
    6. hala stalowa 12×15 m z chłodnią - 150000 jaj, 55000 zl, 1440.0 min
    7. hala 20×20 m z chłodnią i silosami 2×30 t - 350000 jaj, 160000 zl,
    2880.0 min
    8. centrum logistyczne 800 m² z sortownią jaj - 800000 jaj, 480000 zl,
    5760.0 min
    9. jajeczny pałac: hala 1500 m², silosy 2×150 t i waga - 2000000 jaj,
    1400000 zl, 11520.0 min
    10. Jajeczny Fort: kamienna hala z chłodnią w podziemiach - 4500000 jaj,
    3500000 zl, 23040.0 min
    11. Jajeczny Bastion: kamienna twierdza z silosami i skarbcem na jaja -
    10000000 jaj, 9000000 zl, 46080.0 min

  INKUBATOR:
    0. pudło ze styropianu z żarówką po babci - 9 jaj, 0 zl, 0.0 min
    1. inkubator na 18 jaj z obracaniem - 18 jaj, 90 zl, 3.0 min
    2. inkubator na 30 jaj z wyświetlaczem - 30 jaj, 210 zl, 10.0 min
    3. inkubator na 48 jaj z automatycznym nawilżaniem - 48 jaj, 800 zl, 29.0
    min
    4. inkubator na 72 jaja z alarmem i zasilaniem 12 V - 72 jaj, 1800 zl,
    80.0 min
    5. szafka lęgowa na 100 jaj z klujnikiem - 100 jaj, 4500 zl, 180.0 min
    6. szafa lęgowa na 150 jaj z klujnikiem - 150 jaj, 10000 zl, 360.0 min
    7. szafa lęgowa na 200 jaj z alarmem GSM - 200 jaj, 22000 zl, 720.0 min
    8. wylęgarnia na 270 jaj z agregatem prądotwórczym - 270 jaj, 50000 zl,
    1440.0 min
    9. profesjonalna wylęgarnia: 360 jaj, dwie szafy, klujnik i agregat - 360
    jaj, 110000 zl, 2880.0 min
    10. Wylęgarnia przemysłowa: hala na 500 jaj z klimatyzacją - 500 jaj,
    250000 zl, 5760.0 min
    11. laboratorium szalonego kurzego genetyka: kolby, zbiornik z jajem i 700
    jaj - 700 jaj, 600000 zl, 11520.0 min

  PLOT:
    0. płotek z palet od szwagra - 0 zl, lis zawraca w 0%, 0.0 min
    1. płot z trzech desek i dobrych chęci - 50 zl, lis zawraca w 10%, 2.5 min
    2. siatka na kury rozpięta na kijach od szczotki - 125 zl, lis zawraca w
    20%, 12.0 min
    3. sztachety z rozbiórki stodoły wujka - 600 zl, lis zawraca w 30%, 36.0
    min
    4. sztachety pomalowane na zielono jak u sołtysa - 1400 zl, lis zawraca w
    40%, 96.0 min
    5. siatka leśna na dębowych słupkach - 3200 zl, lis zawraca w 50%, 360.0
    min
    6. siatka z pastuchem na akumulator od Malucha - 7500 zl, lis zawraca w
    60%, 720.0 min
    7. panele ogrodzeniowe na podmurówce, prosto z marketu - 18000 zl, lis
    zawraca w 70%, 1440.0 min
    8. mur z siatką i drutem kolczastym - 45000 zl, lis zawraca w 80%, 2880.0
    min
    9. Fort Kurczakowo: mur, drut kolczasty i reflektory - 110000 zl, lis
    zawraca w 90%, 5760.0 min

  PIES:
    1. stary głuchy kundel - 50 zl, co 9 s, przegania 30%, zagryza 0%
    2. mały tchórzliwy kundel - 300 zl, co 6 s, przegania 40%, zagryza 0%
    3. duży agresywny kundel - 800 zl, co 4 s, przegania 55%, zagryza 0%
    4. owczarek niemiecki z rodowodem - 7000 zl, co 2 s, przegania 75%,
    zagryza 75%
    5. kangal — turecki pogromca wilków - 22000 zl, co 1 s, przegania 100%,
    zagryza 100%
```

### breeds.json - pola kazdej rasy

```
  id                 [tekst]
      Identyfikator rasy. Uzywany w zapisach graczy - NIE ZMIENIAC
      istniejacych.

  name               [klucz tekstu]
      Nazwa rasy (data/strings.csv).

  desc               [klucz tekstu]
      Krotki opis w sklepie.

  lore               [klucz tekstu]
      Dluzszy opis w oknie nowej rasy.

  rarity             [klucz tekstu]
      Rzadkosc (RARITY_COMMON itp.) - tylko napis.

  sprite             [sciezka res://]
      Miniaturka kury (wybieg, sklep): <id>_kura_miniaturka.svg/.png (PNG
      280x260 z alfa - rysowany w 2x, gra zmniejsza do 140x130).

  rooster_sprite     [sciezka res://]
      Miniaturka koguta: <id>_kogut_miniaturka.svg.

  photo              [sciezka res://]
      Zdjecie rasy (zapasowe - plikow na razie nie ma).

  portrait           [sciezka res://]
      Portret kury (<id>_kura_portret.webp, 720x720) - Osiagniecia i okno
      nowej rasy. 14.0: malowane obrazy wlasciciela; 4 rasy maja jeszcze stary
      z tools/gen_portraits.py.

  rooster_portrait   [sciezka res://]
      14.0: portret koguta (<id>_kogut_portret.webp). Opcjonalny - Osiagniecia
      pokazuja kure i koguta obok siebie, gdy jest.

  facts              [lista kluczy tekstu]
      Trzy ciekawostki o rasie w oknie nowej rasy (sprawdzone w zrodlach).

  egg_seconds        [s ZEGARA]
      Co tyle sekund zegara kura znosi jajo przy tempie z data/czas.json
      (liczone z czas.json rasy.*.jaj_rocznie; w breeds.json tego pola nie
      ma).

  eggs_per_year      [szt./rok]
      Niesnosc w naturze (czas.json rasy.*.jaj_rocznie).

  egg_value          [zl]
      Cena sprzedazy jednego jaja.

  price              [zl]
      Cena kupna kury. Kogut = price * economy.rooster_price_multiplier.

  sell_price         [zl]
      Cena sprzedazy zdrowej doroslej sztuki. Zwyczajowo 70% price.

  incubate_seconds   [s ZEGARA]
      Czas w inkubatorze przy tempie z pliku (czas.json rasy.*.wysiadywanie).

  grow_seconds       [s ZEGARA]
      Odchow pisklecia przy tempie z pliku (czas.json rasy.*.dojrzewanie).

  coop_level         [poziom]
      Od tego poziomu kurnika rasa jest w sklepie.

  event              [tekst]
      14.5.0: rasa z eventu (np. urodziny) - w sklepie / albumie dopiero po
      evencie na fermie albo po wlaczeniu przelacznika rasa_<event>.

  egg_tint           [kolor #RRGGBB, opcjonalne]
      Kolor skorupki jaja tej rasy na wybiegu. Brak pola = jajo biale.

  feather_colors     [lista kolorow #RRGGBB]
      Kolory piór, ktore sypia sie fontanna, gdy lis dopadnie kure tej rasy.
      Brak pola = biale.

  incubation_bonus   [liczba, opcjonalne]
      Kazda DOROSLA kura tej rasy na fermie przyspiesza inkubator: predkosc =
      1 + suma bonusow, najwyzej 2,5 raza (FarmState.incubation_speed). Ma je
      jedwabista - kwoka.
```

### breeds.json - aktualne wartosci

```
  +=============+======+======+======+=======+=======+=======+=======+=====+
  | id          | cena | sprz | jajo | j/rok | j.min | wyl.h | ros.h | lvl |
  +=============+======+======+======+=======+=======+=======+=======+=====+
  | leghorn     |   35 |   24 |  0.7 |   280 |   2.0 |   0.5 |   2.8 |   0 |
  | rhode       |   45 |   31 |  0.8 |   249 |   2.3 |   0.5 |   3.1 |   0 |
  | szabo       |   70 |   49 |  2.6 |    75 |   7.6 |   0.5 |   3.7 |   0 |
  | nagoszyja   |   90 |   63 |  5.8 |   181 |   3.2 |   0.5 |   3.4 |   1 |
  | marans      |  120 |   84 |  5.8 |   181 |   3.2 |   0.5 |   3.7 |   1 |
  | araukana    |  150 |  105 |  5.9 |   200 |   2.9 |   0.5 |   3.7 |   2 |
  | sebright    |  150 |  105 |    8 |    60 |   9.5 |   0.4 |   3.4 |   2 |
  | jedwabista  |  180 |  126 |   12 |   100 |   5.7 |   0.5 |   5.6 |   2 |
  | serama      |  220 |  154 |   11 |   120 |   4.8 |   0.5 |   3.1 |   3 |
  | brahma      |  250 |  175 |  8.5 |   149 |   3.8 |   0.5 |   4.3 |   3 |
  | czubatka    |  280 |  196 |   15 |   100 |   5.7 |   0.5 |   3.7 |   4 |
  | pavlovskaya |  400 |  280 |   19 |    75 |   7.6 |   0.5 |   4.0 |   4 |
  | feniks      |  500 |  350 |   20 |    75 |   7.6 |   0.5 |   4.0 |   5 |
  | deathlayer  |  600 |  420 |  6.7 |   224 |   2.5 |   0.5 |   3.4 |   5 |
  | sultanka    |  800 |  560 |   19 |   100 |   5.7 |   0.5 |   4.0 |   6 |
  | onagadori   | 1500 | 1050 |   39 |    70 |   8.2 |   0.5 |   4.0 |   7 |
  | dongtao     | 2500 | 1750 |   58 |    60 |   9.5 |   0.5 |   4.6 |   8 |
  | cemani      | 4000 | 2800 |   93 |    80 |   7.1 |   0.5 |   4.0 |   9 |
  +-------------+------+------+------+-------+-------+-------+-------+-----+
```

Czasy w tej tabeli sa na ZEGARKU przy tempie z data/czas.json (tempo_gry x
tempo grupy). W naturze: jaja wg jaj/rok, wyleg i dorastanie wg czas.json
rasy.*.

### buildings.json

Lista budynkow stojacych na fermie: id (coop, incubator, storage, shop) i
klucze tekstow nazwy i opisu. Liczby budynkow sa w data/rozbudowy.json
(wyzej). Wyglad budynku zmienia sie na poziomach 3 i 6 (scenes/farm/farm.gd:
LOOK_STEPS, grafiki z tools/gen_buildings.py).

### strings.csv

Wszystkie teksty gry: kolumna keys (klucz) i pl (tekst). Tekst z %s albo %d
to szablon - liczbe wstawia kod. Po zmianie tego pliku Godot musi przeliczyc
tlumaczenie: godot --headless --path . --import (automat robi to sam). Bez
tego gra pokazuje stare teksty.

### backend.json

```
  enabled           true       false = gra tylko lokalnie, bez serwera
  url               https://xrhehgxmaspopvvflcrn.supabase.co
  api_key           sb_publishable_...  klucz PUBLIKOWALNY (rozdzial 10)
  table             saves
  timeout_seconds   20
```

## 8. Model danych

### FarmState (core/model/farm_state.gd) - najwazniejsze pola

```
  money                 float   pieniadze (zl z groszami)
  feed                  float   pasza (kg)
  eggs                  {rasa: szt.}       jaja w magazynie
  egg_ages              {rasa: [wiek s]}   wiek jaj do gnicia (ZEGAR)
  eggs_on_ground        {rasa: szt.}       jaja na trawie
  chickens              [Chicken]          dorosle ptaki (kury i koguty)
  incubating            [{breed, elapsed}] partie w inkubatorze
  chicks                [{breed, grown}]   piskleta
  corpses               [Corpse]           zwloki na wybiegu
  unlocked_breeds       [rasa]             rasy juz posiadane
  coop_level / storage_level / incubator_level / guard_level / dog_level
  fox_visit_left        s ZEGARA do konca wizyty (0 = brak lisa)
  fox_kill_left         ile kur lis jeszcze zabierze
  fox_kill_timer        s do nastepnej ofiary
  fox_taps_left         ile trafien do przegonienia
  fox_roll_timer        s od ostatniej kostki
  fox_hand_scared       ostatni lis przegoniony palcem
  fox_next_multiplier   mnoznik odstepu po zagryzieniu
  dog_timer             s do nastepnego rzutu psa
  disease_timer         s od ostatniej kostki choroby
  hunger_seconds        s GRY bez paszy
  rooster_hints         {rasa: ile razy pokazano "brak koguta"} (max 3)
  intro_seen            gracz przeszedl ekran powitalny
  won / win_reason      wygrana
```

### Chicken (core/model/chicken.gd)

```
  breed_id, is_rooster, since_last_egg (s GRY), sick, sick_seconds (s GRY),
  vaccinated
```

### Sygnaly (services/events.gd)

```
  resources_changed
  building_tapped(building_id: String, picture: Texture2D)
  eggs_laid(count: int)
  hen_added(hen: Chicken)
  hen_removed(breed_id: String)
  breed_unlocked(breed_id: String)
  notice(text: String)
  fox_lurking(seconds: float)
  fox_victims(breeds: Array)
  fox_left()
  fox_arrived(count: int, seconds: float)
  fox_visited(count: int)
  fox_scared()
  fox_chased()
  fox_dog_rush()
  dog_fled()
  fox_bitten()
  fox_killed()
  fox_repelled()
  game_won(reason: String)
  alert(title: String, message: String)
  pair_refused(bird_id: int, holder_id: int)
  ask_confirm(text: String, action: Callable)
  farm_loaded()
  paruvex_arrived()
  birthday_changed()
  xmas_changed()
  xmas_gift_opened(count: int)
  magic_hatched(kind: String)
  birthday_gift_opened(count: int)
  pin_required(code: String)
  game_over()
  away_report(report: Dictionary)
```

## 9. Zapis gry - format i migracje

Zapis to jeden dokument JSON (SaveGame.to_dict). Lokalnie lezy w
user://save.json - w przegladarce Godot mapuje user:// na IndexedDB strony.
Ten sam dokument jedzie na serwer jako pole payload. Aktualna wersja
formatu: 15 (SaveGame.VERSION).

```
  {
    "version": 15,                 wersja FORMATU (nie gry)
    "saved_at": 1795508306.0,     ostatnia POLICZONA chwila (unix, ZEGAR)
    "money": 1431.0, "feed": 1040.0, "days": 12, "day_fraction": 0.4,
    "eggs": {"leghorn": 40}, "egg_ages": {"leghorn": [...]},
    "eggs_on_ground": {...}, "unlocked": ["leghorn", ...],
    "chickens": [{"breed": "leghorn", "rooster": false, "sick": false,
                  "vaccinated": true, ...}, ...],
    "incubating": [...], "chicks": [...], "corpses": [...],
    "coop_level": 2, "storage_level": 1, "incubator_level": 1,
    "guard_level": 1, "dog_level": 1,
    "fox_*", "disease_timer", "hunger_seconds", "rooster_hints",
    "intro_seen": true, "won": false, ...
  }
```

Migracje (SaveGame._migrate) podnosza stary zapis krok po kroku do aktualnej
wersji: 1 -> 2 inkubator, piskleta, dni; 2 -> 3 jaja wedlug rasy, choroby,
glod, lis; 3 -> 4 poziomy budynkow; 4 -> 5 koguty (kazda rasa dostaje
jednego w prezencie); 5 -> 6 obrona rozbita na plot i psa (stary poziom 0-5
przeliczony hojnie na pare plot+pies); 6 -> 7 piec psow zamiast dwoch; 7 ->
8 liczniki w czasie natury (13.7.0); 8 -> 9 (14.0) plot z 4 na 10 poziomow:
guard_level 0/1/2/3/4 -> 0/4/6/7/9 (ta sama albo lepsza ochrona).

ZASADA: dodajesz pole do zapisu -> czytaj je w from_dict z wartoscia
domyslna. Zmieniasz znaczenie istniejacego pola -> podnies SaveGame.VERSION
i dopisz krok w _migrate. Zapisy graczy nie moga przestac sie wczytywac.

## 10. Serwer: Supabase od podstaw

### Co to jest

Supabase to uslugowa baza PostgreSQL z gotowym interfejsem REST. Postgres to
zwykla baza SQL: dane sa w tabelach, tabela ma kolumny o stalych typach,
wiersze to rekordy. Supabase dodaje do niej PostgREST - program, ktory kazda
tabele wystawia pod adresem HTTP. Dzieki temu gra nie potrzebuje wlasnego
serwera: wysyla zwykle zapytania HTTPS prosto do bazy.

```
  projekt:  https://xrhehgxmaspopvvflcrn.supabase.co
  tabela:   public.saves
  panel:    https://supabase.com/dashboard -> projekt -> Table Editor
```

### Tabela saves

```
  kolumna      typ      znaczenie
  -----------  -------  --------------------------------------------------
  player_id    text     KOD FERMY, 6 cyfr. PRIMARY KEY = unikalny; jeden
                        wiersz na ferme. Po nim baza wie, ktory wiersz
                        nadpisac przy zapisie.
  payload      jsonb    caly zapis gry (rozdzial 9). jsonb = JSON
                        przechowywany binarnie; da sie po nim szukac SQL.
  updated_at   bigint   czas ostatniego zapisu, unix (sekundy). MUSI byc
                        bigint - gra wysyla liczbe, kolumna timestamptz
                        odrzucilaby zapis kodem 400.
```

Pelna definicja tabeli i polityk: docs/supabase.sql (wklejana w Supabase ->
SQL Editor -> Run).

### Klucze i bezpieczenstwo (RLS)

Supabase daje dwa rodzaje kluczy. Klucz PUBLIKOWALNY (sb_publishable_...,
dawniej anon) jest przeznaczony do siedzenia w aplikacji u gracza - jest w
data/backend.json i w kazdej kopii gry. Klucz SEKRETNY (sb_secret_...,
dawniej service_role) omija wszystkie zabezpieczenia i NIGDY nie moze trafic
do repozytorium ani do gry.

Co wolno kluczowi publikowalnemu, decyduje RLS (Row Level Security) - reguly
zapisane w bazie przy tabeli. Bez zadnej polityki tabela jest dla niego
zamknieta: odczyt zwraca pusta liste, zapis konczy sie 401/403. Tabela saves
ma trzy polityki dla roli anon: SELECT using (true), INSERT with check
(true), UPDATE using (true). DELETE nie ma - przez API nie da sie skasowac
fermy.

W praktyce znaczy to: KAZDY, kto ma klucz z gry, moze przeczytac WSZYSTKIE
fermy i nadpisac dowolna z nich. To swiadomy kompromis (gra bez logowania,
kod fermy jako jedyny identyfikator). Ochrona przed utrata danych to
codzienne kopie (rozdzial 13). Uwaga: komentarz w dawnym
tools/supabase_setup.sql twierdzil kiedys, ze polityki nie pozwalaja
listowac cudzych farm - to nieprawda, using (true) pozwala.

### Zapytania, ktore wysyla gra (services/cloud.gd)

```
  Naglowki przy kazdym zapytaniu:
    apikey: <klucz>
    Authorization: Bearer <klucz>
    Content-Type: application/json

  ODCZYT jednej fermy (Cloud.pull / pull_for):
    GET  <url>/rest/v1/saves?player_id=eq.130090&select=payload,updated_at
    -> 200 i  [ {"payload": {...}, "updated_at": 1795...} ]   ferma jest
    -> 200 i  []                                              nie ma takiej

  ZAPIS (Cloud.push) - "upsert": wstaw, a jesli kod istnieje, nadpisz:
    POST <url>/rest/v1/saves?on_conflict=player_id
    Prefer: resolution=merge-duplicates,return=minimal
    body: [ {"player_id": "130090", "payload": {...},
             "updated_at": 1795508306} ]
    -> 201 albo 204 = zapisane
```

### To samo z wiersza polecen (curl)

```
  URL=https://xrhehgxmaspopvvflcrn.supabase.co
  KEY=$(python3 -c "import json;print(json.load(
        open('data/backend.json'))['api_key'])")

  # jedna ferma
  curl -s "$URL/rest/v1/saves?player_id=eq.130090&select=payload" \
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY"

  # lista wszystkich kodow z data zapisu
  curl -s "$URL/rest/v1/saves?select=player_id,updated_at" \
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY"
```

### Przydatne SQL (Supabase -> SQL Editor)

```
  -- fermy od najbogatszej, z liczba ptakow i data zapisu
  select player_id,
         (payload->>'money')::numeric            as kasa,
         jsonb_array_length(payload->'chickens') as ptaki,
         to_timestamp(updated_at)                as zapisano
  from saves order by kasa desc;

  -- jedna ferma w calosci
  select payload from saves where player_id = '130090';

  -- reczna zmiana pieniedzy na fermie (NADPISUJE stan gracza!)
  update saves
     set payload = jsonb_set(payload, '{money}', '5000'::jsonb)
   where player_id = '130090';
```

Operator ->> wyciaga pole JSON jako tekst, -> jako JSON; jsonb_set podmienia
jedno pole. Uwaga przy recznej edycji: otwarta u gracza gra przy nastepnym
autozapisie nadpisze zmiane swoim stanem. Gracz musi miec zamknieta gre, a
po zmianie wczytac ferme kodem.

### Darmowy plan i keepalive

Darmowy projekt Supabase jest wstrzymywany po tygodniu bez ruchu. Workflow
supabase-keepalive.yml raz dziennie robi jedno zapytanie, zeby do tego nie
doszlo. Wstrzymany projekt wznawia sie recznie w panelu Supabase - dane nie
gina.

### Odtwarzanie fermy z kopii

```
  Od 15.3.2 kopie leza w PRYWATNYM repo sodorn/kury-backups:
    galaz godzinowe - co godzine zaszyfrowana tabela saves (30 dni; od
                      15.3.4 przebieg-lancuch, nie sam cron),
    galaz dzienne   - codziennie zaszyfrowana cala baza (30 ostatnich),
    archiwum/kopie/ - stare codzienne JSON-y (do 23.12.2026).
  Najprosciej: Actions -> "Odtworz z kopii bazy" (kod fermy, zrodlo
  godzinowa/dzienna, najpierw tylko_pokaz). Recznie ze starego JSON-a:
  archiwum/kopie/saves-RRRR-MM-DD.json = lista {player_id, payload, updated_at}

  python3 - <<'PY'
  import json
  rows = json.load(open("archiwum/kopie/saves-2026-11-24.json"))
  row = [r for r in rows if r["player_id"] == "666478"][0]
  json.dump([row], open("/tmp/przywroc.json", "w"))
  PY
  curl -s -X POST "$URL/rest/v1/saves?on_conflict=player_id" \
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY" \
       -H "Content-Type: application/json" \
       -H "Prefer: resolution=merge-duplicates,return=minimal" \
       --data @/tmp/przywroc.json
```

Gracz musi miec zamknieta gre, a potem wczytac ferme kodem. Z tego
srodowiska (Claude) adres supabase.co jest zablokowany - takie operacje robi
sie z wlasnego komputera albo przez workflow GitHub Actions.

## 11. Synchronizacja z serwerem

### Kiedy gra wysyla stan (Game.save -> Cloud.push)

```
  - autozapis co 8.0 s ZEGARA (odliczany zegarem, nie klatkami)
  - odejscie od karty / okna (FOCUS_OUT) - natychmiast
  - zamkniecie gry, pauza aplikacji, wyjscie ze sceny
  - po kazdym wczytaniu fermy z serwera
  - przed przeladowaniem przy aktualizacji (Updater)
```

### Kiedy NIE wysyla (Game.may_push_to_cloud - cztery bezpieczniki)

```
  1. trwa wczytywanie fermy po kodzie (_force_pull) - lokalny stan jest
     jeszcze stary i nadpisalby ferme, na ktora gracz czeka
  2. kod urzadzenia (Cloud.player_id) nie jest kodem, ktory ta sesja
     faktycznie zdobyla (_owned_code) - np. po nieudanym wczytaniu
  3. gracz nie przeszedl ekranu powitalnego (intro_seen = false) -
     swieza ferma po wyczyszczeniu przegladarki nie leci na serwer,
     zanim gracz wybierze "Nowa ferma" albo wpisze kod
  4. ferma jest pusta (zero ptakow, zero pieniedzy...) - pusta ferma
     nigdy nie nadpisze prawdziwej
```

### Zasady scalania przy odczycie (Game._on_cloud_pulled)

```
  start gry (Cloud.pull):     serwer wygrywa TYLKO gdy jego saved_at jest
                              nowszy niz lokalnego zapisu
  wpisany kod (restore):      serwer wygrywa ZAWSZE; dopiero po udanej
                              odpowiedzi urzadzenie przyjmuje ten kod
  brak fermy / brak sieci:    komunikat, stan lokalny bez zmian
```

Kod fermy: 6 cyfr, losowany przy "Nowa ferma" (Cloud.new_player_id,
100000..999999), trzymany w user://player_id.txt. Wyczyszczenie danych
strony kasuje go - dlatego gracz musi zapisac kod. Zakres przyjmuje tez
stare 12-znakowe kody (LEGACY_*).

## 12. Budowanie, wdrazanie, aktualizacje w otwartych kartach

### tools/build_web.sh <katalog>

```
  1. godot --export-release "Web"   -> index.html, index.js, index.wasm,
                                       index.pck, ikony, worklety audio
  2. index.wasm (~40 MB) -> gzip -> engine-<wersja Godota>.txt (~10 MB)
     GitHub Pages przyjmuje pliki do 20 MB i serwuje .txt; plik
     rozpakowuje w przegladarce tools/web/wasm_gz_loader.js
  3. index.pck -> pack-<wersja gry>.txt, wskazany w index.html (mainPack)
  4. skrypty dostaja ?v=<wersja> w adresie
  5. version.json  {"version": "<wersja gry>"}
  6. kazda podmiana jest sprawdzana grepem - brak = build przerwany
```

Nazwy z numerem wersji sa po to, zeby przegladarka nie podala starej gry z
pamieci podrecznej. Silnik ma w nazwie wersje GODOTA, wiec 10 MB pobiera sie
tylko przy zmianie silnika.

### tools/deploy_pages.sh <katalog>

Klonuje galaz gh-pages, podmienia pliki, zostawia TRZY ostatnie pack-*.txt
(index.html z pamieci podrecznej sprzed kilku minut musi dalej znalezc swoj
pakiet), commit, push. Zmienne: DEPLOY_REMOTE (adres repo z tokenem w
Actions), DEPLOY_AUTHOR.

### Aktualizacja w otwartej karcie (services/updater.gd)

```
  co 60 s ZEGARA i przy powrocie do karty:
     GET version.json?t=<teraz>
     inna wersja niz GameData.VERSION?
        -> zapis fermy + czekanie na serwer (max 5 s)
        -> 1,5 s na zapis w IndexedDB przegladarki
        -> znacznik w localStorage "kury_update" {to, attempts, at}
        -> location.replace(index.html?v=<nowa>)
  po przeladowaniu: znacznik swiezy i wersja sie zgadza
        -> brak ekranu z kodem, komunikat "zaktualizowano"
  bezpiecznik: 2 nieudane proby tej samej wersji -> prosba o reczne
     odswiezenie zamiast petli przeladowan
```

Cofniecie wersji (reset galezi gh-pages na starszy commit) tez dociera do
otwartych kart - updater reaguje na kazda roznice numeru, w gore i w dol.

### Numer wersji

Bazowy numer siedzi w DWOCH miejscach i musza byc rowne: project.godot
(config/version) i core/util/game_data.gd (VERSION). Automat na GitHubie
dokleja do niego numer przebiegu (np. 12.15 -> 12.15.37) tylko w kopii do
budowania - dzieki temu KAZDE wdrozenie ma inna wersje i otwarte karty
zawsze je zauwaza, takze gdy zmieniles sama cene bez podbijania numeru.

## 13. GitHub Actions

```
  buduj-i-wdroz.yml
      Buduj i wdroz gre
      uruchamia sie: push na main, recznie

  ferma-bota.yml
      Ferma bota
      uruchamia sie: recznie

  konkurs-wyniki.yml
      Wyniki konkursow pieknosci
      uruchamia sie: cron */10 * * * * (UTC), recznie

  konta-sql.yml
      Konta - SQL i sprawdzenie
      uruchamia sie: recznie

  kopia-bazy.yml
      Kopia calej bazy
      uruchamia sie: cron 0 3 * * * (UTC), recznie

  kopia-godzinowa.yml
      Kopia godzinowa ferm
      uruchamia sie: cron 7 */3 * * * (UTC), recznie

  odtworz-z-kopii.yml
      Odtworz z kopii bazy
      uruchamia sie: recznie

  przerwa-techniczna.yml
      Przerwa techniczna
      uruchamia sie: recznie

  przywroc-ferme.yml
      Przywroc ferme
      uruchamia sie: recznie

  raport-zarazy.yml
      Raport zarazy z kopii
      uruchamia sie: recznie

  rozkaz-dla-fermy.yml
      Rozkaz dla fermy
      uruchamia sie: recznie

  sprawdz-farme.yml
      Sprawdz farme w bazie
      uruchamia sie: recznie

  sprawdz-zapis-warunkowy.yml
      Sprawdz zapis warunkowy
      uruchamia sie: recznie

  stan-swiat.yml
      Stan swiat na fermach
      uruchamia sie: recznie

  supabase-keepalive.yml
      Utrzymaj baze Supabase przy zyciu
      uruchamia sie: cron 17 4 * * * (UTC), recznie

  zgloszenia.yml
      Zgloszenia graczy
      uruchamia sie: cron 17 * * * * (UTC), recznie
```

### buduj-i-wdroz.yml - kroki

```
  1. pobierz Godota 4.7.2 i szablon web_nothreads (pamiec podreczna
     Actions - pobiera sie raz, potem z cache)
  2. godot --import            (tlumaczenia z strings.csv)
  3. gen_podrecznik.py, gen_dokumentacja.py
  4. testy logiki              -> musi byc "0 BLEDOW"
  5. test dymny (xvfb + opengl3) -> musi byc "TEST DYMNY: OK"
  6. przegenerowane PODRECZNIK/DOKUMENTACJA -> commit na main
  7. numer wersji + numer przebiegu -> build_web.sh -> deploy_pages.sh
  Ktorykolwiek krok sie wysypie = NIC nie trafia do graczy.
```

Nie uruchamia sie przy zmianach w kopie/, w plikach .md/.TXT ani w samych
wygenerowanych dokumentach - codzienna kopia farm nie wdraza gry. Wynik:
zakladka Actions w repozytorium na GitHubie.

### Pozostale

kopia-godzinowa.yml - co godzine zaszyfrowana tabela saves do prywatnego
repo kury-backups (galaz godzinowe, 30 dni). Od 15.3.4 (KB1) jeden przebieg
dziala ok. 5 h 45 min (kopia, czekanie do :07, kopia...) i sam uruchamia
nastepce - harmonogram GitHuba nie gwarantuje godzin (w 15.3.2 kopie robily
sie 3-5 razy na dobe); cron co 3 h jako zapas. Zatrzymanie lancucha: Actions
-> Kopia godzinowa ferm -> Disable workflow. kopia-bazy.yml - codziennie
cala baza (galaz dzienne). odtworz-z-kopii.yml - jedna ferma z tych kopii.
sprawdz-ferme.yml - recznie, podajesz kod, dostajesz podsumowanie fermy i
liste wszystkich farm. supabase-keepalive.yml - codzienne zapytanie
podtrzymujace darmowy projekt. Wszystkie biora adres i klucz z
data/backend.json.

### Sekrety repozytorium i ich wymiana (rotacja)

Sekrety leza w repo kury: Settings -> Secrets and variables -> Actions.
Workflowy czytaja je jako ${{ secrets.NAZWA }}; nikt (takze wlasciciel) nie
zobaczy ich tresci po zapisaniu - mozna je tylko nadpisac. Nazwa sekretu:
tylko wielkie litery, cyfry i podkreslenie (bez myslnikow). Tokenow i hasel
NIE wkleja sie do czatu ani na zrzuty ekranu.

```
  SUPABASE_SERVICE_KEY - klucz serwisowy Supabase (pelny dostep do bazy;
    to tez haslo szyfrowania kopii bazy).
    Skad: Supabase -> Project Settings -> API Keys.
  KOPIE_TOKEN - token GitHub do prywatnego repo sodorn/kury-backups
    (Contents: Read and write).
    Skad: GitHub -> zdjecie -> Settings -> Developer settings ->
    Personal access tokens -> Fine-grained tokens.
  SUPABASE_DB_URL - adres bazy z haslem (Session pooler).
    Skad: Supabase -> Connect -> Session pooler
    (haslo: Project Settings -> Database).

  WYMIANA KOPIE_TOKEN (gdy wyciekl albo raz na jakis czas):
  1. GitHub -> zdjecie (prawy gorny rog) -> Settings -> Developer settings ->
     Personal access tokens -> Fine-grained tokens -> kury-backups.
  2. "Regenerate token" -> potwierdz -> skopiuj nowy github_pat_... (widac go
     tylko raz; stary od razu przestaje dzialac).
  3. Repo kury -> Settings -> Secrets and variables -> Actions -> KOPIE_TOKEN ->
     olowek (Update) -> wklej nowy -> "Update secret".
  4. Actions -> "Kopia calej bazy" -> Run workflow -> zielony ptaszek = dziala.

  WYMIANA SUPABASE_DB_URL (nowe haslo bazy):
  1. Supabase -> projekt -> Project Settings -> Database -> Reset database
     password -> zapisz nowe haslo (gra go nie uzywa - reset jej nie psuje).
  2. Supabase -> Connect -> Session pooler -> skopiuj adres, w miejsce
     [YOUR-PASSWORD] wpisz nowe haslo.
  3. Repo kury -> Settings -> Secrets and variables -> Actions -> SUPABASE_DB_URL
     -> Update -> wklej -> "Update secret".

  WYMIANA SUPABASE_SERVICE_KEY (ostroznie - to tez haslo kopii bazy):
  1. ZANIM zmienisz: zapisz STARY klucz w menedzerze hasel - stare kopie
     (kury-backups, artefakty) otwiera tylko stary klucz.
  2. Supabase -> Project Settings -> API Keys -> nowy klucz sekretny
     (sb_secret_...) -> skopiuj; stary wylacz dopiero po kroku 4.
  3. Repo kury -> Settings -> Secrets and variables -> Actions ->
     SUPABASE_SERVICE_KEY -> Update -> wklej -> "Update secret".
  4. Actions -> "Przerwa techniczna" -> POKAZ (sprawdza polaczenie) i
     "Kopia calej bazy" -> Run workflow; oba zielone = mozna wylaczyc stary.
  Klucz publikowalny w grze (data/backend.json) to INNY klucz - jego wymiana
  wymaga wdrozenia gry.
```

## 14. Testy i reguly pilnowane w konfiguracji

```
  testy logiki:  godot --headless --path . --quit-after 2000 tests/tests.tscn
                 ostatnia linia: "TESTY: N OK, 0 BLEDOW"
  test dymny:    xvfb-run -a godot --path . --rendering-driver opengl3 \
                     --quit-after 40000 tests/smoke_ui.tscn \
                     [-- katalog_na_zrzuty]
                 ostatnia linia: "TEST DYMNY: OK"
```

Testy logiki (~1300 sprawdzen) uruchamiaja core/ bez grafiki: zakupy,
symulacje, lis, psy, choroby, glod, zapis i migracje, bezpieczniki
synchronizacji, updater. Test dymny uruchamia cala gre z grafika, klika
przyciski, wywoluje lisa i robi zrzuty ekranu.

### Testy nie dotykaja bazy produkcyjnej (od 12.17)

Oba zestawy testow na starcie wolaja Cloud.use_test_server(), ktore
podmienia adres Supabase na http://127.0.0.1:9 (nic tam nie slucha, kazde
zapytanie od razu sie nie udaje), i sprawdzaja Cloud.is_test_server().
Workflow ustawia dodatkowo zmienna KURY_BEZ_SERWERA=1, ktora robi to samo
juz w _ready() autoloadu Cloud. Przed 12.17 testy w CI pisaly do prawdziwej
bazy - zostaly po tym fermy 399975 i 439267 (smieci) i zmieniona ferma
327733.

tests/bot_24h.tscn to tez pomiar: bot gra pierwsza dobe nowej fermy na
prawdziwej logice (Simulation.advance + akcje Game) w trzech stylach -
zaangazowany (sesja co 1,5 h), niedzielny (5 sesji) i maniak (16 h). Po "--"
mozna podac katalog z innymi balance.json/breeds.json, zeby porownac dwie
ekonomie. Wynik: wartosc fermy co godzine, przychody, pasza, straty, godzina
pierwszego zakupu kazdego ulepszenia.

tests/fox_lab.tscn to nie test, tylko pomiar: 60 prob po 24 h na kilku
fermach (bez obrony, plot, owczarek, oba), dwa style gry. Wypisuje
pierwszego lisa, lisy na dobe, kury na lisa i na dobe. Trwa okolo 12 minut,
nie jest uruchamiany w CI.

### Reguly konfiguracji, ktore zatrzymaja wdrozenie

Od wersji 12.15 testy NIE trzymaja konkretnych cen ani czasow - mozna je
zmieniac. Pilnuja tylko, zeby konfiguracja miala sens:

```
  - kazda rasa: price > sell_price > 0, 0 < egg_value < price
  - economy.rooster_price_multiplier miedzy 1 a 20
  - plot: dokladnie 10 poziomow 0-9 (tyle jest grafik), kazdy drozszy
    i nie slabszy od poprzedniego, block_chance w (0, 1]
  - psy: dokladnie 2 (kundel, owczarek - tyle jest grafik); interval > 0,
    chance i kill_chance w [0, 1]; owczarek drozszy i w niczym nie
    gorszy od kundla; kundel nie drozszy niz pierwszy plot
  - lis: odstepy kostek > 0, szanse w [0, 1],
    0 < kill_share_min <= kill_share_max <= 100,
    kill_interval_min > 0, kill_interval_max >= kill_interval_min,
    killed_return_multiplier >= 1
  - egg_spoil_hours > 0, magazyn na poziomie 0 > 50 jaj
  - magazyn: z kazdym poziomem jednostka paszy nie mniejsza
    i tanszy kilogram; teksty bez slow "rabat" i "hurt"
  - rozbudowy.json: kolejne numery poziomow, kazdy z nazwa,
    12 poziomow kurnika/magazynu/inkubatora (od 15.4, MG1), 10 plotu, psy
  - choroba: zaraza co minute, 30-100% stada co 10%, 3-6 dni zegara spokoju
  - skup, szczepienie: cena > 0; leku nie ma
  - KAZDY klucz balance.json, rozbudowy.json i breeds.json ma opis
    w tym dokumencie
```

## 15. Narzedzia w tools/

```
  build_web.sh          budowa wersji przegladarkowej (rozdzial 12)
  deploy_pages.sh       wdrozenie na GitHub Pages (rozdzial 12)
  web/wasm_gz_loader.js rozpakowuje silnik w przegladarce
  gen_podrecznik.py     PODRECZNIK_GRACZA.txt z danych gry
  gen_dokumentacja.py   ten dokument
  dane.py               wspolne czytanie danych dla generatorow
  przywroc_ferme.py     przywrocenie fermy z kopii godzinowej (D4,
                        workflow przywroc-ferme.yml)
  gen_buildings.py      warianty grafik budynkow na poziomy 3 i 6
  gen_fence.py          grafiki plotu, poziomy 0-9 (front 1-9, boki 0-9)
  gen_roosters.py       grafiki kogutow
  gen_ground.py         tlo / trawa
  pastel_pass.py        ujednolicenie palety grafik
  mock_backend.py       udawany Supabase do testow (np. odpowiedzi gzip)
  Definicja tabeli i polityk: docs/supabase.sql. Modele ekonomii
  (balance_model, economy_model, upgrade_pacing) usuniete w 13.8.0 -
  liczyly stary czas gry; sa w historii git.
```

## 16. Przepisy: typowe zmiany krok po kroku

### Zmiana ceny / czasu / szansy - przez przegladarke, bez instalowania niczego

```
  1. https://github.com/sodorn/kury/blob/main/data/rozbudowy.json
     (nazwy i ceny budynkow, plot, pies, pasza w magazynie)
     albo data/balance.json (reszta mechanik), data/breeds.json (rasy)
  2. ikona olowka "Edit this file" (prawy gorny rog podgladu pliku)
  3. zmien liczbe. Nie ruszaj cudzyslowow, przecinkow, nawiasow.
  4. "Commit changes..." -> opis zmiany -> "Commit changes"
  5. zakladka Actions: przebieg "Buduj i wdroz gre" (~5-8 min)
       zielony  -> gra wdrozona; otwarte karty przejda na nia same
                   w ciagu minuty
       czerwony -> nic nie wdrozono. Kliknij przebieg -> krok,
                   ktory sie wysypal; linie "BLAD: ..." mowia, co nie
                   pasuje (np. "plot 3 drozszy od poprzedniego").
                   Popraw plik tak samo (krok 1-4).
```

### To samo z wlasnego komputera

```
  git pull
  (edycja data/balance.json)
  git commit -am "Psy drozsze"
  git push
```

Przed pushem warto zrobic git pull: automat sam dopisuje na main
przegenerowane dokumenty, wiec lokalna kopia moze byc o commit w tyle.

### Nowa rasa

```
  1. data/breeds.json - nowy wpis (wszystkie pola z rozdzialu 7, nowe id)
  2. data/strings.csv - klucze name, desc, lore
  3. grafiki (konwencja wlasciciela, 14.0):
     assets/sprites/animals/<id>_kura_miniaturka.svg|png,
     <id>_kogut_miniaturka.svg, assets/portraits/<id>_kura_portret.webp,
     <id>_kogut_portret.webp
  4. testy maja na sztywno liczbe ras (17) i opis rasy w sklepie -
     do poprawy w tests/run_tests.gd
```

### Nowy poziom budynku

Dopisz wpis na koncu listy w data/rozbudowy.json (te same pola, kolejny
numer "poziom"). Kurnik, magazyn, inkubator - dowolna liczba poziomow, ale
testy pilnuja teraz dokladnie 10 (do poprawy w tests/run_tests.gd). Plot i
pies - nie, bo maja grafike na kazdy poziom. Nie usuwaj poziomow ze srodka:
zapis gry pamieta numer poziomu.

### Nowe pole w zapisie gry

FarmState: nowe pole z wartoscia domyslna. SaveGame.to_dict: zapisz.
SaveGame.from_dict: odczytaj z domyslna (stare zapisy go nie maja). Jesli
zmieniasz znaczenie starego pola: SaveGame.VERSION + 1 i krok w _migrate.
Test w run_tests.gd: zapis -> odczyt -> to samo.

### Nowy tekst

Wiersz w data/strings.csv (KLUCZ,"tekst"), w kodzie tr("KLUCZ"). Potem
import (automat robi sam).

### Nowa wersja Godota

Zmien 4.7.2 w .github/workflows/buduj-i-wdroz.yml (zmienna GODOT_VERSION i
klucz cache). Silnik dostanie nowa nazwe pliku sam (build_web.sh czyta
wersje z godot --version).

## 17. Znane ryzyka i ograniczenia

```
  - Kazdy z kluczem z gry moze czytac i nadpisac kazda ferme (RLS
    using(true)). Ochrona: kopie co godzine i codziennie
    w prywatnym repo kury-backups.
  - Kod fermy jest losowany bez sprawdzania, czy juz istnieje. Przy N
    fermach szansa trafienia w cudzy kod przy nowej fermie = N/900000
    (20 farm -> 0,002%%). Trafienie nadpisaloby cudza ferme.
  - Wyczyszczenie danych strony kasuje kod z urzadzenia. Bez zapisanego
    kodu fermy nie da sie odnalezc z poziomu gry (jest na serwerze;
    da sie ja znalezc przez sprawdz-ferme.yml albo SQL).
  - Kopie robia sie raz dziennie. Stan miedzy kopiami jest tylko
    w ostatnim zapisie na serwerze.
  - Gra liczy wszystko u gracza. Zmodyfikowana gra moze wyslac dowolny
    stan - serwer niczego nie sprawdza.
  - Karta w tle: przegladarki zamrazaja strone. Czas sie nie gubi
    (rozdzial 4), ale przez zamrozenie nic nie idzie na serwer, wiec
    serwer ma stan z chwili odejscia od karty.
  - Darmowy Supabase: wstrzymanie po tygodniu bez ruchu (keepalive),
    limity miejsca i ruchu planu darmowego.
```

Koniec dokumentu - wygenerowano z wersji 15.3.10.
