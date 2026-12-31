# ZADANIA — kolejka

Tylko to, co zatwierdzone albo następne w kolejce. Pomysły bez decyzji:
`POMYSLY.md`. Co już zrobione: `release_notes/` i historia git.

Zasady:
- WSZYSTKO, co nie jest jeszcze zrobione (zadania, uwagi, błędy, decyzje do
  podjęcia), trafia tu albo do POMYSLY.md od razu — żeby nic nie zginęło.
- Najpierw planujemy, potem wdrażamy całym etapem.
- Nowe zgłoszenia trafiają do „SKRZYNKI” na dole; przy przeglądzie
  przenosimy je do kolejki, do POMYSLY.md albo odrzucamy (z powodem).

Stan na 2.12.2026: wersja 14.4.0 (etap A wydany; CZ1 -> 14.4.1; BZ1 -> 15.0.0). Co zrobione w każdej wersji:
release_notes/.

## ZASADA PRZERWY PRZY WDROŻENIU (właściciel 21.12, 22:39 - ZAWSZE)
Na początku KAŻDEGO wdrożenia: zatrzymać czas gry i zablokować wejście
graczom (jak przycisk admina „blokada logowania”: ustawienia_gry -> blokada
= true + otwarty odcinek w „pauzy”). Po zakończeniu zmian i sprawdzeniu
wdrożenia: odblokować wejście i puścić czas (zamknąć odcinek pauzy).
Narzędzie: workflow z kluczem serwisowym (do zrobienia przy 15.3.0:
tools/przerwa_techniczna.py + .github/workflows/przerwa-techniczna.yml,
tryby WŁ / WYŁ / tylko pokaż).

## ZASADA WDROŻEŃ (właściciel 17.12, 17:03)
Każde najbliższe wdrożenie zawiera WSZYSTKIE otwarte P1 i P2 - zawsze jako
pierwsze, niezależnie od tego, co jeszcze ma wejść do tego wydania.

## NASTĘPNE WDROŻENIE - otwarte P1/P2

ZROBIONE 15.3.7 (30.12, ok. 09:30, właściciel: „napraw natychmiast”): na PC nie dało się
pisać w polach konta; okno konta blokowało grę (dodane „Graj bez konta”);
logowanie konta „tester” z 29.12 nie działa - DO WYJAŚNIENIA (okno pokazuje
teraz kod błędu serwera).

ZROBIONE 15.3.6 (30.12, wdrożenie od ~01:00, właściciel 00:12: „wdrażamy konta
dla wszystkich i wszystkie poprawki P1-P4”): BZ1 konta dla wszystkich (+ rola
admina), MG1 poziomy 11-12, IN2 inkubator, PWA1 gra jako aplikacja (sam
manifest, bez service workera).
NIE weszło (świadomie): AD4 [P3 - do potwierdzenia przez właściciela],
SIM1 [P4 - symulacje balansu, osobny duży projekt].
Po wdrożeniu: właściciel wkleja docs/sql/15.4_konta_wszyscy.sql i nadaje
sobie admina (ZADANIA_dla_Tomka.md).

WK2. [P2] PODEJRZENIE: przycinanie co jakiś czas przez wysyłanie całej fermy na
serwer (właściciel 31.12, 19:36). Gra przycina się regularnie, w odstępach.
Dziś gra co 30 s (i przy akcjach gracza) zamienia CAŁY stan fermy na tekst JSON
(ok. 100-250 KB po 15.3.8) i wysyła go do bazy; co 8 s zapisuje go też na
urządzeniu. Na telefonie samo zamienianie na JSON może zatrzymać grę na chwilę.
Do zrobienia:
- zmierzyć, czy przycięcia pokrywają się z zapisem/wysyłką (czas klatki,
  czas SaveGame.to_dict + JSON.stringify na telefonie);
- przeanalizować zmianę architektury: wysyłanie tylko różnic (diff JSON),
  rzadsze zapisy, zapis w tle bez zatrzymywania gry, mniejszy stan;
- uwaga: kopie na GitHubie robi serwer GitHuba z bazy (co godzinę / raz dziennie),
  nie telefon gracza - one nie wpływają na płynność gry.

WK1. [P2] Przycinanie przy wkładaniu jaj do inkubatora (właściciel 30.12, 19:21):
gra na telefonie zaczyna ciąć, gdy wiele razy kliknie się „Włóż jajo”.
Do analizy i naprawy. Tropy do sprawdzenia (jeszcze nie zmierzone):
- każde kliknięcie = Game.incubate() -> Events.resources_changed (12 odbiorców),
  m.in. pełne odświeżenie panelu budynku;
- każde jajo to osobna partia EggBatch w state.incubating (setki partii przy
  dużym inkubatorze) - pętle symulacji, rysowanie inkubatora i rozmiar zapisu;
- czy kliknięcie wywołuje zapis/wysyłkę na serwer.
Zmierzyć (profiler / czas klatki) i poprawić, np. łączyć jaja tej samej rasy
w jedną partię i odświeżać panel raz na klatkę.

PS1. ZROBIONE 15.3.11 (nowe rysunki wilczura i kangala od właściciela). [P3] Poprawa wizerunku psa Kangal (właściciel 30.12, 16:40): kangal wygląda
fatalnie, wilczur (owczarek) jest dużo lepszy. Narysować kangala od nowa w stylu
wilczura (wyższy, masywny, dłuższy pysk z czarną maską, opadające czarne uszy,
ogon sierpem, kolczatka) - też wersję w skoku (dog_kangal_leap.svg).
Propozycja 2 z 30.12 pokazana w czacie, czeka na ocenę; właściciel może narysować sam.

IN2. [P2] Inkubator - liczba jaj w przyciskach i Totleger (właściciel 30.12, 00:06,
zrzut z inkubatora): przyciski „Włóż 1 zapłodnione jajo — pisklę rasy X
(masz N)” pokazują bzdurne liczby (np. Kura pawłowska 2238, Feniks 2139,
Totleger 4788, Sułtanka 2839) - podejrzenie: liczy WSZYSTKIE jaja tej rasy
w magazynie, a nie tylko zapłodnione. Do tego jaj Totlegera nie da się
włożyć do inkubatora (przycisk wyszarzony) - przyczyna nieznana.
Do sprawdzenia i naprawy: co znaczy „masz N”, czy przycisk włącza się tylko
dla zapłodnionych jaj, dlaczego Totleger jest zablokowany.

MG1. [P2 - do następnego wdrożenia, właściciel 29.12, 22:58] Poziomy 11 i 12
dla kurnika, magazynu i inkubatora + ładniejsze obrazki.
Powód: ostatni poziom magazynu „Jajeczny pałac” wygląda źle (gracze: „jak
gówno” / „jak sanktuarium w Świebodzinie”).
Szkice: gałąź mg1-poziomy, docs/propozycje/poziomy_11_12.png (29.12, 23:15).
Nazwy ZATWIERDZONE (właściciel 29.12, 23:05-23:09):
- kurnik 11 „Kurza Twierdza: kamienny kurnik z basztami i wybiegiem za murem”,
  kurnik 12 „Kurze Królestwo: pałac na wzgórzu z ogrodem dla kur”
  (zamkowe - zostają jak na szkicu); drzwi w stałym miejscu (pochód kur);
- magazyn ma być MAGAZYNEM - bez wieżyczek, kamienny, silosy, fort/bastion:
  11 „Jajeczny Fort: kamienna hala z chłodnią w podziemiach”,
  12 „Jajeczny Bastion: kamienna twierdza z silosami i skarbcem na jaja”;
- inkubator 11 „Wylęgarnia przemysłowa: hala na 500 jaj z klimatyzacją”,
  inkubator 12 „Laboratorium szalonego kurzego genetyka” (kolby, zbiornik
  ze świecącym jajem, cewka, kolorowy dym) - NIE rakieta, NIE kopuła;
- poziom 10 wszystkich budynków ZOSTAJE (wygląd i nazwa).
Do zrobienia: rozbudowy.json (ceny, czasy, miejsca / jaja / pasza dla
poziomów 10-11, zasady: każde miejsce droższe niż poprzednie, pasza =
miejsca × 20 kg), kod zakładający 10 poziomów (odznaka, testy drabinek,
panel budynku), obrazki dopracowane w gen_levels.py, testy, podręczniki.

ZROBIONE 15.3.5 (29.12, wieczór): BZ1 - pilot kont (tylko ?konta=1, ferma 111111).
Następnie: test pilota przez właściciela, potem rola admina na koncie
i włączenie kont dla wszystkich (konta_pilot = '*', wymuszone okno bez ?konta=1).

ZROBIONE 15.3.4 (29.12, wdrożenie od 02:51): KB1, ZM3, PZ2, KN1 (SW4 odrzucone).

PLAN WYDANIA 15.3.4 (29.12, właściciel 02:40: „przygotowujemy plan wdrożenia
na dziś”). Start wieczorem, po „zrób deployment”; przerwa techniczna na czas
wdrożenia. Kolejność:
1. KB1 - kopie ferm CO GODZINĘ (naprawdę co godzinę) do prywatnego repo
   kury-backups (właściciel 29.12, 02:48: zostajemy przy repo i co godzinę).
   Przebieg robi kopię, czeka godzinę, kolejna... przez ok. 5 h 50 min,
   potem sam uruchamia następny przebieg; cron jako zapas. Trzymamy 30 dni
   (właściciel 02:50; 720 kopii x 160 KB = ok. 115 MB; limit 30 dni / 720
   plików / 200 MB). Sprawdzenie: po 3 h w repo są 3 nowe.
2. ZM3 - zamówienie ważne od początku do końca polskiej doby.
3. PZ2 - spalony magazyn: blokada kupna paszy, jaja przepadają; pasza
   wysłana na fermę ze spalonym magazynem WRACA do nadawcy z informacją, że
   magazyn tamtej fermy spłonął i nie może przyjąć paszy (właściciel 02:43).
4. (SW4 ODRZUCONE przez właściciela 29.12, 02:51 - nie robimy.)
4a. KN1 - więcej miejsc w kurnikach od poziomu 4 (96/125/160/280/450/680/1200),
   ceny i czasy bez zmian; sprawdzić, czy inkubator nie za mały.
5. Testy, test dymny, release notes, podręczniki, wdrożenie, sprawdzenie.

ZM3. [P2] Zamówienie specjalne ważne do końca doby (właściciel 29.12, 02:25:
„one powinny być do zrealizowania przez całą dobę. Jest dzisiaj zamówienie,
realizujemy do końca doby. Kolejne pojawia się kolejnej doby. I w innych
godzinach też chyba to nie działa”; zrzut: 02:25, „Dziś nie ma jeszcze
zamówienia… między 8 a 20, ważne 24 godziny”).
Jak działa dziś (Game.check_special_order, 15.3.3):
- zamówienie losuje się dopiero, gdy gracz ma grę otwartą danego dnia;
  godzina pojawienia losowa 8-20, ważne 24 h od pojawienia - więc wisi
  do następnego dnia, a nowe pojawia się dopiero po wygaśnięciu starego;
- gracz, który wejdzie o 02:25, widzi „Dziś nie ma jeszcze” do 8-20;
- kto nie grał wczoraj, traci wczorajsze zamówienie i nie dostaje nowego
  od razu.
Ma być (do potwierdzenia szczegółów):
- jedno zamówienie na polską dobę, dostępne OD POCZĄTKU doby (00:00, albo
  od pierwszego wejścia tego dnia), ważne DO KOŃCA tej doby (23:59:59);
- o północy stare przepada (wpis w dzienniku), nowe losuje się od razu
  przy wejściu / o północy w trakcie gry;
- tekst w sklepie: „Zamówienie ważne do końca dnia (zostało X h Y min)”;
  bez „między 8 a 20”; balance: hour_from/hour_to/valid_hours do usunięcia
  albo zamiana na „do końca doby”;
- sprawdzić przy okazji: przejście doby w czasie gry, gra w tle, wejście
  po kilku dniach, ferma bez pasujących ptaków (brak zamówienia).
Test: wejście 02:25 -> zamówienie jest; 23:59 -> ważne; 00:00 -> nowe.

KB1. [P2] Kopie godzinowe NIE są co godzinę (sprawdzone 29.12, 02:30):
workflow „Kopia godzinowa ferm” (cron co godzinę) GitHub uruchamia tylko
3-5 razy na dobę (23-28.12: 4,3,5,4,4,3 przebiegi) - harmonogram GitHuba
nie gwarantuje terminów. W repo kury-backups jest 17 kopii po ok. 160 KB.
Kopie co 15 min W BAZIE (saves_snapshots) działają osobno.
Propozycja: jeden przebieg robi kopię co 15 min przez ok. 5 h 50 min,
a na końcu sam uruchamia następny (workflow_dispatch) - ciągłość nie zależy
od harmonogramu; cron zostaje jako zapas (concurrency: jeden naraz).
Trzymać 2 doby (192 kopie x 160 KB = ok. 31 MB). Minuty Actions w publicznym
repo są darmowe. DECYZJA 29.12, 02:48-02:50: co godzinę, nie co 15 min; trzymamy 30 dni.

PZ2. [P2] Spalony magazyn - bez paszy i jaj do odbudowy (właściciel 27.12, 02:43:
„jeśli spłonie magazyn, znika cały zapas paszy. Tak musi być. I nie można
kupić, jeśli się go nie odbuduje. Tak samo dzieje się z jajami”).
Stan w kodzie (15.3.3): przy wybuchu pożaru magazynu pasza i jaja już znikają
(Game.start_fire, "storage") - to zostaje. Brakuje blokady: dziś w czasie
pożaru i na ruinach magazynu da się kupić paszę (buy_feed nie sprawdza
building_broken("storage")), a jaja dalej trafiają do magazynu.
Ma być, dopóki magazyn płonie albo jest ruiną (do odbudowy):
- kupno paszy zablokowane - komunikat „Magazyn spalony - odbuduj go, żeby
  kupić paszę”; pasza przysłana przez innego gracza WRACA do nadawcy
  z informacją „magazyn fermy X spłonął i nie może przyjąć paszy”
  (właściciel 29.12, 02:43);
- zniesione jaja przepadają (nie ma ich gdzie trzymać), sprzedaż jaj
  niemożliwa; do sprawdzenia, co z zamówieniami na jaja i inkubatorem;
- kury bez paszy głodują jak zwykle - gracz musi szybko odbudować magazyn.
Test: pożar magazynu -> kupno paszy odmowa, jaja nie przybywają; po
odbudowie wszystko działa.

SW4. [ODRZUCONE 29.12, 02:51 - właściciel: „brednia, wykreślona”] Część graczy nie dostała świątecznej paczki (właściciel 25.12, 16:13:
„paczki powinny czekać aż do rozpakowania”).
Jak działa dziś (kod 15.3.3): paczka czeka bez limitu czasu, dopóki święta
są włączone na fermie. Gracz NIE dostaje paczki, gdy:
1) jego ferma ma już zapisane „paczka otwarta” z wcześniejszych świąt
   (np. testy 10-11.12) - ponowne święta dają tylko „Znowu święta na
   fermie.”, bez paczki; rozkaz „Święta na fermę…” też nie daje nowej;
2) admin kliknął „Koniec eventów wszędzie” - wyłącza święta i paczki na
   wszystkich fermach, także nieotwarte;
3) nikt nie wszedł na fermę w ciągu 7 dni od „Święta wszędzie”.
Do sprawdzenia: stan ferm (xmas_on, xmas_opened, xmas_since) - workflow
tylko do odczytu, za zgodą właściciela.
SPRAWDZONE 25.12, 16:17 (workflow „Stan swiat na fermach”, raport
STAN_SWIAT.md w kury-backups): wszystkie 8 aktywnych ferm graczy dostało
i otworzyło paczkę. 4 fermy (996833, 387680, 980639, 541879) mają 3 jaja
ZEBRANE, ale nie włożone do inkubatora - gracze nie wiedzą, że trzeba
w Inkubatorze kliknąć „Włóż tajemnicze jaja”. Pomysł: wyraźna podpowiedź
po zebraniu jaj (okienko / strzałka na inkubator).
Propozycja poprawki: każde nowe „Święta wszędzie” = nowa paczka dla każdej
fermy (zapamiętać, z którego eventu była otwarta paczka).

ZROBIONE 15.3.3 (24.12, 16:40): SW3 - świąteczne jaja (smok i jednorożce) wykluwają
się 3 h zamiast 7 min (data/czas.json swieta.wyklucie).

ZROBIONE 15.3.2 (23.12): kopie do prywatnego repo kury-backups (godzinowa + dzienna +
archiwum, zgłoszenia), RO1 (plik gry 47 -> ok. 7 MB), KK1 (nazwy zamiast kodów).
Następny etap bezpieczeństwa: konta graczy (BEZPIECZENSTWO.md, punkt 6.4).

ZROBIONE 15.3.1 (23.12): ZM2, KR4, PR2, OS3, DR1 (ferma 111111 + workflow odtwarzania;
test odtwarzania robi właściciel). Opis: release_notes/15.3.1_2026-12-23_01-45.md.
Czeka: PWA1 (po BZ1), KN1 (decyzja), BZ1 (następne wdrożenie: kopie co godzinę do prywatnego repo).

KK1. [P3] Kody ferm nadal widać w wielu komunikatach (właściciel 23.12, 03:28:
„słabo to zabezpieczyłeś”). Przejrzeć wszystkie miejsca w grze (dziennik,
przelewy, uroki, wiadomości, konkursy, lista ferm, okienka), gdzie pokazuje się
kod CUDZEJ fermy, i zamienić na nazwę fermy („ferma bez nazwy”, gdy brak).
Własny kod gracz widzi tylko w Opcjach; admin widzi kody wszędzie.

RO1. [P1] Gra waży za dużo i WYSYŁA GRACZOM KOPIE WSZYSTKICH FERM (23.12, 02:45 -
właściciel: „gra zajmuje 500 MB”). Sprawdzone w pakiecie 15.3.1 (47 MB):
- 20,5 MB to folder kopie/ (codzienne kopie wszystkich ferm, z kodami ferm
  i skrótami PIN-ów) - eksport Godota bierze wszystkie pliki .json jako
  zasoby. Każdy gracz ściąga to do przeglądarki. To jest i problem wagi,
  i wyciek danych.
- 25,5 MB to obrazki; sam arkusz gr2_portrety.jpg ma 5 MB (sprawdzić, czy
  gra go używa, czy to tylko źródło do wycinania).
Do zrobienia (najbliższe wdrożenie):
- export_presets.cfg: exclude_filter += "kopie/*" - TYLKO z paczki gry, którą
  ściągają gracze. W REPO NIC SIĘ NIE KASUJE: kopie i wszystkie release notes
  zostają (właściciel 23.12, 02:53: chce mieć wszystkie release notes i kilka
  ostatnich kopii). Release notes i tak nie trafiają do paczki (pliki .md).
  Sprawdzić rozmiar nowej paczki i że gra działa (test dymny);
- usunąć z pakietu nieużywane duże obrazki / zmniejszyć te za duże;
- test w workflow wdrożenia: pakiet bez kopie/ i nie większy niż np. 30 MB.
Dlaczego na telefonie 500 MB: każda wersja gry ma pakiet pod nową nazwą
(pack-<wersja>.txt, ~47 MB), a przeglądarka trzyma stare w pamięci
podręcznej, aż sama je wyrzuci - ok. 10 wersji = ok. 500 MB. Po
wyczyszczeniu danych strony gra ściąga raz ok. 57 MB (pakiet 47 + silnik
10). Po poprawce pakiet ok. 25 MB albo mniej. Sprzątanie starych wersji
w przeglądarce da się zrobić przy PWA1 (service worker).

NASTĘPNE WYDANIE (właściciel 22.12, 12:12):

ZM2. [P1] Zamówienia specjalne - dopasowane do gracza (właściciel 22.12, 13:48:
"Zamówienia spierdoliłeś całkowicie").
Błąd: zamówienie liczone tylko ze średniego poziomu budynków. Przykład z
ekranu: 17 kogutów Sebright złocista z siłą 6+ w 24 h, a gracz nie miał
żadnego pasującego ptaka - nie da się tego wyhodować ani w czasie, ani
w jakości.
Ma być:
- Rasa i płeć tylko z tych, które gracz realnie ma (ptaki w stadzie, najlepiej
  rasy z parą rozpłodową) i może trzymać przy obecnym poziomie kurnika.
- Poziom cechy realny: liczony z jego obecnych ptaków tej rasy i płci
  (np. najlepsza cecha, jaką już ma, albo +1, jeśli w 24 h zdąży wyhodować
  jedno pokolenie z obecnej pary - sprawdzić czas wylęgu i odchowu).
- Liczba ptaków realna: tyle, ile ma pasujących teraz + ile zdąży wyhodować
  w czasie ważności (pojemność inkubatora, czas wylęgu i dorastania, wolne
  miejsca w kurniku), z rozsądnym górnym limitem.
- Gdy gracz nie ma żadnej rasy, z której da się coś zrobić - brak zamówienia
  tego dnia (komunikat „Dziś brak zamówienia”).
- Obecne nierealne zamówienia: po wdrożeniu przeliczyć albo anulować.
- Testy: kilka typowych ferm (nowa, średnia, duża jak na zrzucie: 394/500,
  14 mln zł) - każde wylosowane zamówienie musi być do zrealizowania.
- Zaktualizować podręcznik, balance (zamowienia.*), opis wydania.
Wzór na czas hodowli i limit ustalam wieczorem (analiza wieczorem).

OS3. [P3, na dziś wieczór] Osiągnięcia - lista „Pokaż inne fermy” (właściciel
22.12, 13:50; zastępuje wcześniejszą koncepcję z 12:12).
DOBRY (zostaje bez zmian): podgląd jednej fermy - „Podgląd fermy „X””,
zakładki Rasy / Medale tej fermy, statystyki, karty ras albo medale.
DO ZMIANY: sama lista ferm po „Pokaż inne fermy”:
- Bez zakładek Rasy / Medale nad listą (nic tam nie robią).
- U góry MOJE fermy (z tego telefonu), pod nimi WSZYSTKIE inne fermy
  posortowane wg ostatniej aktywności - najświeższa na górze.
- Każdy wiersz: nazwa, karty ras X/18, medale, kiedy ostatnio grano.
- Dotknięcie fermy otwiera jej podgląd (ten dobry widok z Rasy / Medale).
- Ranking medali ZOSTAJE (właściciel 22.12, 14:00) - na górze listy, jak teraz.
- Test dymny + zrzut ekranu.

DR1. [P2] Test odtwarzania z kopii - ferma bota 111111 (właściciel 22.12, 21:41).
Przy najbliższym wdrożeniu: utworzyć fermę 111111 (docelowo ferma bota
testowego; 000000 zostaje admina). Potem test: zmiany na fermie → ręczna
„Kopia calej bazy” → popsucie fermy → odtworzenie z kopii (nowy workflow
„Odtworz z kopii bazy”: odszyfrowanie, wybór fermy, zapis; tylko na wyraźne
polecenie właściciela) → porównanie. Opis: BEZPIECZENSTWO.md, punkt 6.3.

PR2. [P3] Zamiana w parze rozpłodowej jednym dotknięciem (właściciel 22.12, 21:34).
Dziś: gdy para tej rasy ma już kurę (albo koguta), przycisk „Para” przy innym
ptaku nic nie da - trzeba zjechać, wyjąć starego ptaka z pary i dodać nowego.
Ma być: dotykam „Para” przy innym ptaku tej samej rasy i płci → okienko
„W parze jest już [kura/kogut] #123 (siła 5, uroda 4, odporność 3).
Zamienić na #456 (…)?” → Tak / Anuluj. Tak = stary wychodzi z pary, nowy
wchodzi. Anuluj = nic się nie zmienia. Test + zrzut ekranu.

KR4. [P3] Cechy do poziomu 20 i coraz trudniej o wyższy poziom
(właściciel 22.12, 21:34 - kury mają już 8 przy maksimum 10).
Plan ZAAKCEPTOWANY przez właściciela 22.12, 21:41:
1. Maksimum cech 10 → 20 (siła, uroda, odporność). Siła i uroda liczą się
   tylko w konkursach i zamówieniach - balansu nie psują.
2. Odporność: do poziomu 10 bez zmian (+5% na poziom, 10 = 45%), dalej
   +4,5% na poziom → poziom 20 = 90% szansy, że kura sama odeprze zarazę.
3. Zasada zostaje: dziecko najwyżej słabszy rodzic + 1 (6 tylko gdy oboje
   rodzice mają co najmniej 5) - jest tak od 15.3.0, sprawdzone testem.
4. Szansa na WYŻSZY poziom (dziecko = słabszy rodzic + 1) maleje równo
   z poziomem słabszego rodzica: od 1/3 przy 1+1 do 2% przy 19+19:
     1+1  ->  2: 33.3%
     2+2  ->  3: 31.6%
     3+3  ->  4: 29.8%
     4+4  ->  5: 28.1%
     5+5  ->  6: 26.3%
     6+6  ->  7: 24.6%
     7+7  ->  8: 22.9%
     8+8  ->  9: 21.1%
     9+9  -> 10: 19.4%
    10+10 -> 11: 17.6%
    11+11 -> 12: 15.9%
    12+12 -> 13: 14.2%
    13+13 -> 14: 12.4%
    14+14 -> 15: 10.7%
    15+15 -> 16:  9.0%
    16+16 -> 17:  7.2%
    17+17 -> 18:  5.5%
    18+18 -> 19:  3.7%
    19+19 -> 20:  2.0%
   Szansa na NIŻSZY poziom (słabszy rodzic − 1): 1/3 jak dziś (przy 1+1
   niemożliwe). Reszta = taki sam poziom jak słabszy rodzic.
   Przykład 19+19: 2% → 20, ok. 65% → 19, 33% → 18.
   Rodzice różni (np. 6+4): wynik powyżej słabszego (5) też liczy się jako
   „wyższy” i ma szansę z listy dla słabszego (4+4: 28,1%); reszta jak dziś.
5. Liczby w balance.json (traits.level_max, traits.up_chance_min/max,
   traits.down_chance, traits.resist_*), podręcznik, testy rozkładu.
Ptaki, które gracze już mają, się nie zmieniają.

PWA1. [P3] Gra jako „aplikacja” z Chrome (PWA) - kolega właściciela 22.12.
KIEDY: dopiero PO poprawkach bezpieczeństwa (BZ1) - właściciel 22.12, 21:24.
O co chodzi (prosto): Chrome (i inne przeglądarki) potrafi „zainstalować”
stronę jak aplikację. To NIE jest aplikacja ze Sklepu Play - to ta sama gra
ze strony sodorn.github.io/kury, tylko:
- w Chrome raz: ⋮ → „Zainstaluj aplikację” → na telefonie pojawia się ikona
  gry obok innych aplikacji,
- po kliknięciu ikony: ekran z logo, potem gra na PEŁNYM EKRANIE, bez paska
  adresu i przycisków przeglądarki, jako osobne okno na liście aplikacji
  (jak na zrzutach kolegi z GitLabem).
Bez zmian: te same fermy i zapis w bazie, aktualizacje dochodzą same (bez
sklepu), dalej można grać zwykle w przeglądarce, nie trzeba konta
dewelopera Google.
Do zrobienia:
- export_presets.cfg: progressive_web_app/enabled=true, display fullscreen
  (albo standalone), orientacja pionowa, kolor tła w stylu gry.
- Ikony 144x144, 180x180, 512x512 (kurka w stylu gry) + ekran startowy.
- Sprawdzić, że „zainstalowana” gra dostaje nowe wersje (service worker nie
  może trzymać starej wersji; updater gry musi dalej działać).
- Testy: Android (Chrome, Brave), iPhone (Safari: Udostępnij → „Do ekranu
  początkowego”), komputer (Chrome: ikona instalacji w pasku adresu).
- Krótka instrukcja „Jak zainstalować grę” w podręczniku gracza i w „Co nowego”.

BZ1. [P2] Bezpieczeństwo - instrukcja dla właściciela w BEZPIECZENSTWO.md
(22.12). Start po „gotowe” od właściciela.
DECYZJA 29.12, 02:43: WŁASNE konta (nazwa + hasło), BEZ Google i innych
zewnętrznych logowań. Nie w 15.3.4 - następny etap; Claude przygotowuje
plan (BEZPIECZENSTWO.md, punkt 6.4).

ZROBIONE 15.3.0 (wdrożenie 22.12 w nocy, przerwa techniczna od 23:21): CZ1, LJ1,
OS2, IN1, SO2, SO3, PR1, ZG1, KR2, KR3, KP1, LS1, SP1, NF1, NF2, KW3, RB2, AD4,
LR1, OC1, ZM1, DOK2, workflow „Przerwa techniczna”. Czeka: KN1 (pojemność
kurnika - decyzja właściciela), BZ1 security, ocena IN1 po wdrożeniu.
Szczegóły: release_notes/15.3.0_2026-12-22_01-10.md.
(Dawny plan poniżej - do wglądu.)

PLAN WYDANIA 15.3.0 - start 21.12 o 23:20 (właściciel 23:12; wcześniej 00:00 i 23:00):
- już gotowe na gałęzi v15.3.0-zegar (testy OK): CZ1 zegar z serwera [P1],
  LJ1 wpis lisa w dzienniku [P2], OS2 karty ras [P2];
- do zrobienia WIECZOREM (właściciel 13:49: w dzień tylko zadania, praca
  i wdrożenie wieczorem; 14:00: wszystko, co nie wymaga właściciela i nie
  jest bardzo złożone, wchodzi do dzisiejszego wydania):
  SP1 dwa przyciski sprzedaży 80% [P2], SO2 przycisk-filtr „Ulubione” [P2],
  KR2 skok dziedziczenia o 1 [P2], NF1 obowiązkowa nazwa nowej fermy [P2],
  NF2 okno „Nazwij swoją fermę” dla ferm bez nazwy [P2], KW3 nazwy ferm
  w wynikach konkursu [P2], PR1 przewijanie w Stadzie [P2], RB2 pasek
  rozbudowy na fermie [P2], AD4 „Nazwij fermę” w panelu admina [P3],
  LR1 rzeź po śmierci psa [P2], OC1 ochrona nowej fermy [P2],
  ZM1 zamówienia specjalne [P2];
  KOLEJNOŚĆ od 23:20: IN1, SO3, ZG1, KR2, KR3, KP1, LS1, SP1, SO2, NF1+NF2, KW3, PR1, RB2, AD4, LR1,
  OC1, ZM1 (największe na końcu); po każdym punkcie testy; na końcu test
  dymny, zrzuty, release notes, podręczniki, wdrożenie;
- DOK2 [P2] (właściciel 20:43): przed wdrożeniem uaktualnić WSZYSTKIE
  używane pliki dokumentacji o zmiany z tego wydania:
  PODRECZNIK_GRACZA.txt (podręcznik w grze, tools/gen_podrecznik.py),
  PODRECZNIK_ADMINA.md (admin), DOKUMENTACJA_TECHNICZNA.md
  (tools/gen_dokumentacja.py), README.md, PROJECT_STATE.md, ZADANIA.md,
  POMYSLY.md (jeśli coś z niego zrobione/zmienione), KONKURSY_WALKI.md
  (KW3, KR2), SECURITY.md (CZ1 - zegar), release_notes/15.3.0_*.md,
  data/nowosci.json (okno „Co nowego” - jeśli zmiany są ważne dla graczy);
  sprawdzić też docs/ - pliki nieaktualne poprawić albo usunąć;
  (szkic SP1/KR2/AD4 i starego SO2 odłożony w git stash, nieprzetestowany);
- testy logiki + test dymny + zrzuty, release notes, podręczniki;
- start pracy 23:20 21.12 (właściciel 23:12), wdrożenie po zakończeniu i testach
  (właściciel 13:45: Claude może wdrożyć sam), sprawdzenie version.json.
Poza wydaniem (czekają na decyzje / większe): BZ1 security (krok 0
właściciela), rzeź przy psie, ceny rzadkich kur, propozycje 4.12 (rozstrzygnięte 21.12: LR1, OC1, ZM1), konkurs
etap 2, DOK reszta, D1, SIM1.

SP1. [P2] (właściciel 21.12, 13:38) Przycisk „Sprzedaj 80% kur i kogutów
    (N szt.) za X zł” rozdzielić na dwa: „Sprzedaj 80% kogutów” i „Sprzedaj
    80% kur” (każdy z własną liczbą sztuk i kwotą). (Przywrócone 20:40 -
    wpis wypadł przy edycji 13:49.)
ZG1. [P2] (właściciel 21.12, 22:41) ZGŁOŚ BŁĄD / POMYSŁ.
    - Opcje gracza: przycisk „Zgłoś błąd / pomysł” -> okno z polem tekstu
      (max 1000 znaków) i „Wyślij” / „Anuluj”; potwierdzenie „Dziękujemy”.
      Limit: najwyżej 5 zgłoszeń na dobę z jednej fermy (ochrona przed spamem).
    - Zapis w bazie jako osobny wiersz (jak przelewy/wiadomości):
      „zgloszenie_<kod>_<czas>”, treść + kod + nazwa fermy + czas (serwera)
      + wersja gry.
    - Panel admina -> LOKALNIE: przycisk „Zgłoszenia (N)” -> lista
      (nr, data i godzina, kod i nazwa fermy, początek treści, od
      najnowszych); dotknięcie otwiera pełną treść; przycisk „Przeczytane”.
    - Dla Claude (właściciel 22:43: najprościej przy obecnym setupie):
      workflow „Zgłoszenia graczy” co godzinę (i ręcznie) dopisuje nowe
      zgłoszenia z bazy do pliku ZGLOSZENIA.md w repo (same .md - nie
      uruchamia wdrożenia gry). Claude czyta plik po git pull. Zabezpieczenie
      (prywatne repo) razem z BZ1.
IN1. [P2] (właściciel 21.12, 22:24-22:27) Inkubator / kurnik - BEZ zmiany
    mechaniki: sprawdzić, że liczenie działa dobrze, i pokazać jasno.
    Przypadek właściciela: licznik u góry 174/270, a inkubator „Wolne miejsca
    w kurniku 0 (w drodze: 96)” i przyjmuje tylko kilka jaj; w oknie widać
    5 jaj i kilka piskląt, resztę zwinięte „Dalsze pisklęta 85” - nie widać,
    gdzie jest 96. Do zrobienia: (1) test: miejsca w drodze = jaja
    w inkubatorze + pisklęta na odchowie, bez podwójnego liczenia;
    (2) licznik u góry pokazuje też pisklęta (np. „174 + 96 / 270”);
    (3) w Inkubatorze jedna jasna linia: „Kurnik: 174 ptaki + 91 piskląt
    na odchowie + 5 jaj w inkubatorze = 270 z 270 miejsc”; (4) gdy jaj nie
    da się włożyć - komunikat z tym rachunkiem; (5) zwinięta lista
    piskląt z liczbą przy nagłówku.
KN1. [P2 - ZATWIERDZONE 29.12, 02:46: „Twoja propozycja jest ok” - wariant C, liczby poniżej; w 15.3.4] (właściciel 21.12, 22:15) Pojemność kurnika nie pasuje
    do opisu. Dziś: 4×6 m = 80 miejsc (3,3/m²), 5×6 = 110 (3,7), 5×7 = 150
    (4,3), 8×8 = 200 (3,1), 10×10 = 270 (2,7), 12×12 = 360 (2,5), 12×20 =
    500 (2,1) - im większy kurnik, tym luźniej. Norma UE: chów ściółkowy
    max 9 kur/m², ekologiczny max 6/m². Warianty: A) pojemność wg 6/m²
    (144, 180, 210, 384, 600, 864, 1440 - duża zmiana ekonomii: więcej jaj,
    paszy, większe inkubatory/magazyny?), B) zostawić pojemność, zmienić
    wymiary w nazwach (ok. 6/m²), C) coś pomiędzy.
    WYBRANE C (właściciel 22:19), propozycja Claude: gęstość rośnie
    z poziomem (lepsza technika: automaty, woliera, wentylacja), zawsze
    poniżej normy eko 6/m²; poziomy 1-3 (bez wymiarów) bez zmian:
    4 garaż 4×6: 80 -> 96 (4,0/m²); 5 płyta 5×6: 110 -> 125 (4,2);
    6 murowany 5×7: 150 -> 160 (4,6); 7 murowany 8×8: 200 -> 280 (4,4);
    8 10×10: 270 -> 450 (4,5); 9 12×12: 360 -> 680 (4,7);
    10 ekoferma 12×20: 500 -> 1200 (5,0).
    Ceny i czasy budowy bez zmian. Koszt jednego nowego miejsca dalej
    rośnie z poziomem (poz. 8: 150 000 / 180 nowych = 833 zł; poz. 9:
    420 000 / 230 = 1826 zł; poz. 10: 1,2 mln / 520 = 2308 zł), więc kolejne
    poziomy dalej są coraz trudniejsze. Do sprawdzenia przy wdrożeniu:
    inkubator (270/360 miejsc) - czy nie za mały dla kurnika 450-1200.
LS1. [P2 - POTWIERDZONE 22:12: A, B, C, D z liczbami poniżej] (właściciel 21.12, 22:07) SILNIEJSZY LIS.
    A) Płot: poziom 10 (Fort) 90% zamiast 95%, 9 -> 80%, 8 -> 70% ...
       czyli poziom n = 10*(n-1)%, poziom 1 (płotek z palet) 0%.
       Kurnik w nocy: poziom 10 95% zamiast 98%, niżej po 10 pkt
       (9 -> 85%, 8 -> 75%, ..., 1 -> 5%) - interpretacja Claude.
    B) Lis zabiera więcej przy dobrych psach na dużych fermach: limit ofiar
       = większe z (dzisiejszy limit sztuk, % stada): duży kundel 4%,
       owczarek 2,5%, kangal 1% (270 kur: 11 / 7 / 3) - propozycja Claude.
    C) Noc: szansa lisa 1/3 zamiast 1/6.
    D) (właściciel 22:11) Noc łagodniej: lis w kurniku zabiera 10-100% kur,
       rozkład Gaussa - zwykle przeciętnie, 100% bardzo rzadko. Propozycja
       Claude: średnio 30%, odchylenie 15 pkt, obcięte do 10-100%, plus 1%
       szansy na pełną rzeź 100% (dziś: 30-100%, średnio 65%, 5% szans na
       100% i 5% na 30%).
    Skutki (średnio na tydzień, przed/po) w odpowiedzi z 22:07+ w czacie
    i do release notes.
KP1. [P2] (właściciel 21.12, 20:47) Ptaki KUPIONE w sklepie mają zawsze
    wszystkie cechy na 1 (siła 1, uroda 1, odporność 1) - dziś losowo 1-3.
    Ptaki już kupione zostają bez zmian. Ptaki STARTOWE nowej fermy też
    1/1/1 (właściciel 21:01). Po tej zmianie każda cecha powyżej 1 pochodzi
    wyłącznie z hodowli (para rozpłodowa).
KR3. [P2] (właściciel 21.12, 20:53) Rozmnaża się TYLKO para rozpłodowa.
    Jaja zapłodnione znosi tylko kura z pary (OK), ale leżą w magazynie i po
    rozwiązaniu pary (albo śmierci/sprzedaży ptaka z pary) dalej można je
    włożyć do inkubatora i wykluć - wtedy pisklę dostaje dziś cechy 1-3.
    Poprawka: bez pary danej rasy wylęg czeka (inkubator nie przyjmuje jaj
    tej rasy, a te już w środku stoją), aż gracz wybierze nową parę;
    cechy zawsze od pary z chwili wyklucia. Napis w inkubatorze/Stadzie.
LR1. [P2] (właściciel 21.12, 20:35) RZEŹ PO ŚMIERCI PSA. Przy psie nadal
    nigdy nie ma rzezi. NOWE: gdy pies zdechnie ze starości, a gracz nie
    kupi nowego przez 6 h (zegar, czas z serwera), w każdej kolejnej pełnej
    godzinie bez psa losowanie 1/3: lis wchodzi i robi RZEŹ (całe stado,
    jak dziś rzeź bez psa). Losowanie co godzinę, dopóki nie ma psa; kupno
    psa kończy. Dotyczy tylko śmierci ze starości (nie fermy, która psa
    nigdy nie miała). PŁOT CHRONI NORMALNIE (właściciel 20:42): lis musi
    przejść przez płot jak przy zwykłej wizycie (szansa zatrzymania wg
    poziomu płotu); zatrzymany - nie ma rzezi. Działa też w tle (gracz poza grą). Wpis
    w dzienniku. Testy: 6 h bez kary, potem średnio 1/3 godzin z rzezią,
    nowy pies = koniec.
OC1. [P2] (właściciel 21.12, 20:35) OCHRONA NOWEJ FERMY: przez pierwsze
    3 dni (zegar, czas z serwera) od założenia fermy nie ma lisa ani
    zarazy (zwykłych; admin i uroki od graczy działają). Ochrona kończy się
    WCZEŚNIEJ, gdy gracz ma jednocześnie psa, kurnik poziom 3+ i płot
    poziom 3+. Nowe pole: czas założenia fermy (stare fermy go nie mają =
    bez ochrony). Informacja dla gracza: w dzienniku „Ferma pod ochroną do
    …” i „Ochrona nowej fermy się skończyła”.
ZM1. [P2] (właściciel 21.12, 20:35) ZAMÓWIENIA SPECJALNE - nowa zakładka
    „Zamówienia” w sklepie. Projekt Claude (wymagające, ale realistyczne):
    - raz na dzień (polski dzień) losowo jedno zamówienie, pojawia się
      o losowej godzinie 8-20, ważne 24 h; potem przepada;
    - treść: N ptaków jednej rasy i płci (kury ALBO koguty), z rasy, którą
      gracz może trzymać (poziom kurnika), z MINIMALNĄ cechą (np. uroda
      co najmniej L) - kupione w sklepie ptaki mają cechy 1-3, więc trzeba
      je wyhodować (bez tego zamówienie byłoby kupnem i sprzedażą z zyskiem);
    - zapłata: 3 × zwykła cena ptaka w sklepie za sztukę;
    - wielkość zależy od średniego poziomu budynków (kurnik, magazyn,
      inkubator, płot): N = zaokr(2 + 1,5 × średnia), L = 3 + średnia/3
      (zaokr. w dół, najwyżej 7); np. średnia 2 -> 5 ptaków z cechą 3+,
      średnia 6 -> 11 ptaków z cechą 5+;
    - „Zrealizuj” aktywny, gdy gracz ma tyle pasujących ptaków (zdrowe,
      nie ulubione, nie z pary); oddaje te z najniższą sumą cech;
    - wpis w dzienniku (nowe zamówienie, zrealizowane, przepadło); liczby
      w balance.json (zamowienia.*), opis w podręczniku gracza i admina.
SKREŚLONE 21.12 (właściciel 20:35): ceny kur rzadkich ras bez zmian.
SKREŚLONE 21.12 (właściciel 20:35): rzeź przy żywym psie - nie ma (bez zmian).
ODRZUCONE na razie 21.12: lis/koszty rosnące z wielkością fermy (bez SIM1);
    zadania z nagrodami na start (zamiast nich ZM1).

SO3. [P2] (właściciel 21.12, 22:30) SORTOWANIE w Stadzie - kolejność cech:
    Uroda -> uroda, siła, odporność; Siła -> siła, uroda, odporność;
    Odporność -> odporność, SIŁA, uroda (dziś: odporność, uroda, siła - błąd).
    Zawsze malejąco (najlepsze na górze). Test dla każdego przycisku.
SO2. [P2] (właściciel 21.12, 13:42; ZMIANA 13:49) Stado: przycisk „Ulubione”
    obok filtrów „Kury / Koguty / Wszystkie” - przełącznik (wł./wył.),
    NIE sortowanie. Włączony: lista pokazuje tylko ulubione w ramach
    wybranego filtra: Kury + Ulubione = tylko ulubione kury; Koguty +
    Ulubione = tylko ulubione koguty; Wszystkie + Ulubione = ulubione kury
    i koguty. Wyłączony: lista jak dziś.
    WYGLĄD (właściciel 22:31): przycisk BEZ tekstu - tylko gwiazdka, taka sama
    jak gwiazdka dodawania do ulubionych (FavStarIcon), mały, żeby nie
    zajmował miejsca; włączony = wyróżniony (jak aktywny filtr).
RB2. [P2] (właściciel 21.12, 13:58) Trwająca rozbudowa nie ma paska
    postępu na widoku fermy (z daleka) - widać go tylko w oknie budynku.
    Zrzuty: okno Kurnik pokazuje „Trwa budowa - jeszcze 2 dni 22 godz.”
    i pasek, na fermie nad kurnikiem/płotem brak paska.
    Do sprawdzenia przy okazji: w oknie Kurnik opis budowy to
    „Fort Kurczakowo: mur, drut kolczasty i reflektory” (= poziom PŁOTU) -
    albo okno kurnika pokazuje budowę płotu (błąd opisu), albo nazwy
    poziomów się pomieszały. Pasek na fermie przy budynku, który się
    buduje (jak przy innych budowach).
PR1. [P2] (właściciel 21.12, 13:55) Stado (wybór kur i kogutów):
    przewijanie działa tylko paskiem po prawej. Ma działać też zwykłe
    przeciągnięcie palcem w dowolnym miejscu listy (jak w innych oknach).
KW3. [P2] (właściciel 21.12, 13:53) Okno „Wyniki konkursu piękności” -
    podium niespójne: raz nazwa fermy („ferma FermaKurzaTwarz”), raz kod
    („ferma 541879”), raz domyślny napis („ferma Ferma Bez Nazwy”).
    Ma być ZAWSZE tylko nazwa fermy (bez kodu); ferma bez nazwy -> napis
    „ferma bez nazwy”. Dotyczy okna wyników, wpisu w dzienniku i zakładki
    Medale. Przyczyna do sprawdzenia wieczorem: „f” w wynikach z bazy /
    skryptu / gry = nazwa albo kod, gdy pusta (ContestRules.rank,
    rozstrzygnij_konkursy, konkurs_wyniki.py) - wyświetlanie musi to
    rozpoznać, a nie wpisywać kod.
NF2. [P2] (właściciel 21.12, 14:00) Fermy BEZ nazwy: po wejściu do gry
    (pierwszy raz po wdrożeniu) okno „Nazwij swoją fermę” - pole tekstu
    i OK, bez zamykania X-em; gracz nie może grać, dopóki nie wpisze nazwy
    (zasady jak przy nazwie: długość, unikalność na serwerze). Admin 000000
    też (albo pominięty - do decyzji Claude: pominięty nie jest, ma nazwę).
NF1. [P2] (właściciel 21.12, 13:50) Nowa ferma: podanie nazwy fermy
    OBOWIĄZKOWE przy zakładaniu (bez nazwy nie da się założyć fermy).
    Te same zasady co dziś przy nazwie (długość, unikalność na serwerze).
KR2. [P2] (właściciel 21.12, 13:45) Dziedziczenie - skok tylko o jeden
    poziom: pisklę może mieć najwyżej poziom SŁABSZEGO rodzica + 1 (żeby
    dostać urodę 6, oboje rodzice muszą mieć min. 5). Dziś 5+3 może dać 5,
    6+4 może dać 6 - błąd. Nowy wzór: od średnia-1 do min(średnia+1,
    słabszy+1), równo prawdopodobnie (4+4 -> 3/4/5; 5+3 -> 3/4; 6+4 -> 4/5).
    Test dla wszystkich par 1-10.

ZROBIONE 15.3.0 - LJ1. [P2] (właściciel 17.12, 17:07; błąd potwierdzony w kodzie) Wizyta lisa
    w GRZE AKTYWNEJ nie daje wpisu w dzienniku - wpis „Lis wszedł na wybieg.
    Zabrał ptaków: N. Pies go przegonił/zagryzł” powstaje tylko dla wizyt
    rozegranych w tle (Simulation._fox_visit_offline -> _log "fox"). Dodać
    ten sam wpis na końcu wizyty w grze (liczba porwanych + co zrobił pies).
    Połowa ofiar znika bez zwłok (fox.carcass_share 0,5), więc bez wpisu
    gracz nie widzi strat.
ZROBIONE 15.3.0 - CZ1. [P1] (właściciel 20.12, 12:37; P1 12:45) OSZUSTWO ZEGAREM.
    Ferma 564321 („Ferma Bez Nazwy”, nowy gracz): o 03:41 UTC cechy max 3,
    o 11:39 UTC dorosłe leghorny z cechami 7-10 (3 ptaki z urodą 10).
    Dowód: wpisy w dzienniku mają czas 11:35-17:13 UTC, a serwer zapisał
    fermę o 11:37 UTC - zegar urządzenia był ok. 6 h w PRZÓD. Gra liczy
    nadrabianie nieobecności z zegara telefonu, więc przestawienie zegara
    = godziny wylęgu i dorastania w chwilę; między skokami gracz wybiera
    nowe pary (pokolenie leghorna ~3 h 15 min zegara). Do zrobienia:
    czas z serwera (nagłówek Date z Supabase / zapytanie o now()), skok
    zegara w przód ponad czas serwera = ignorowany; wpis w dzienniku admina.
    ZROBIONE 20.12 14:50 (decyzja właściciela 14:47): ferma 564321 przywrócona
    z kopii 20.12 09:00 (5 ptaków, 80 zł; założona ok. 08:56, oszustwo od
    ~09:15 - dziennik ~9 h w przód). Wysłana wiadomość od admina z
    wyjaśnieniem. Uwaga: do wdrożenia CZ1 przestawiony zegar dalej działa.
    Dziś: core/save_game.gd liczy elapsed = zegar telefonu - saved_at
    (też zegar telefonu). Plan naprawy:
    1. Zegar serwera: każda odpowiedź Supabase ma nagłówek Date. Cloud
       zapamiętuje różnicę serwer - telefon (z odpowiedzi na zapis/odczyt
       i co ~15 s przy ustawieniach). Game.now() = zegar telefonu + różnica.
    2. Zapis fermy niesie saved_at w czasie SERWERA. Nadrabianie
       nieobecności = czas serwera - saved_at; bez połączenia z serwerem
       nadrabianie czeka, aż serwer odpowie (gra działa, ale nie dolicza
       godzin „z przyszłości”).
    3. W trakcie gry symulacja i tak idzie krokami klatek (nie zegarem),
       więc zmiana zegara w trakcie nic nie daje - do sprawdzenia testem.
    4. Wykrycie: różnica telefon - serwer > 5 min -> cichy wpis do
       „podejrzane” w zapisie fermy (czas, różnica); admin widzi to w Inna
       ferma i w workflow sprawdz-farme. Bez kar automatycznych.
    5. Testy: przestawiony zegar (+6 h) przy wczytaniu i w trakcie gry ->
       zero dodatkowych godzin; uczciwa nieobecność liczona dalej dobrze.
    Ograniczenie: kto umie pisać prosto do bazy, dalej może wszystko - to
    zamyka dopiero BZ1 (security).
AD4. [P3 - do potwierdzenia] (właściciel 20.12, 12:37) Panel admina → Inna
    ferma: przycisk „Nazwij fermę” - admin nadaje albo zmienia nazwę
    wybranej fermy (pole tekstu, Tak / Anuluj, jak inne akcje admina).
ZASTĄPIONE przez LS1 (21.12) - PS3. Lis przy dobrych psach. Pomiar 17.12 (300 wizyt admina na
    pies, dzień, gra aktywna): stado 30 / 100 kur ->
    kundel duży 4,0 / 7,5; owczarek 1,7 / 3,4 (max 3 / 4); kangal 1,0 / 1,4
    (max 1 / 2); zero kur - 0% wizyt (pierwsza ofiara zawsze przy wejściu).
    Cel właściciela: kangal ~1, owczarek ~3. Wygląda na spełniony.
    DECYZJA 17.12 17:28: lis i psy bez zmian; wracamy do tematu po LJ1.

## 15.2.2 (właściciel 17.12, 16:17) - KRZYŻOWANIE - ZROBIONE, wdrożenie na polecenie
KR1. Jajo zapłodnione to po prostu jajo; cechy pisklęcia losuje WYKLUCIE od
    pary wybranej w tej chwili. Każda cecha: równo prawdopodobnie poziom
    z [średnia-1, średnia+1]: rodzice równi (4+4) -> 3/4/5 po 1/3; 4+3 ->
    3/4 (max 4); 5+3 -> 3/4/5. Błąd 15.0.0: cechy losowane przy zniesieniu
    i inkubator brał najstarsze jaja (po dawnych parach).

## PLAN WYDANIA 17.12 (dzisiejsze, po 15.2.0) — 15.2.1, NIE wdrażać bez „zrób deployment”

WDROŻONE 17.12 ok. 15:10 (właściciel 15:01: „zrob deployment”). Stan 17.12 ~14:30: punkty 1-5 zrobione na gałęzi v15.2.1-konkurs, testy OK.
KW2 A + BK1: SQL wklejony przez właściciela 17.12 15:17 - w cron.job są
`konkursy-wyniki-co-5-min` i `snapshot-ferm-co-15-min`, oba aktywne.

Plan (12:44):
1. KW2 B - wyniki liczy gra (pierwsza otwarta po końcu konkursu), ranking
   deterministyczny; ten sam ranking w tools/konkurs_wyniki.py.
2. KW2 A - SQL dla pg_cron (wyniki co 5 min w bazie) w PODRECZNIK_ADMINA.md,
   w jednym wklejeniu razem z BK1 (kopie co 15 min). Wkleja właściciel.
3. AD3 - życie ptaków do sekcji Tempo gry.
4. OD2 [P3] - w Stadzie rozróżnić „zaszczepiona” i „przeżyła zarazę /
   odporna z natury” (dziś wszystko to „odporna na zarazę”) - jeśli
   właściciel zechce.
5. Próba konkursu na serwerze testowym (lokalnie): 3 gry zgłaszają ptaki,
   wyniki liczy gra i skrypt, gry odbierają nagrody i medale. Gracze nic
   nie widzą.
6. Testy, release notes, dokumentacja, wdrożenie po „zrób deployment”.

ZROBIONE 15.2.1 - AD3. [P3] (właściciel 17.12, 12:42) Ustawienie „Życie NOWYCH kur i kogutów”
    (-5/-1/+1/+5) przenieść z Globalnie do sekcji TEMPO GRY - tam, gdzie
    inne regulacje czasu. Działanie bez zmian.
ZROBIONE 15.2.1 (A+B; A = SQL do wklejenia) - KW2. [P1 - przed pierwszym konkursem] WYNIKI KONKURSU NA CZAS. Sprawdzone
    17.12: automat GitHuba „co 10 min” uruchomił się w praktyce 2 razy
    w 13 h (03:16 i 09:57 UTC) - GitHub gubi częste zaplanowane zadania.
    Wyniki mogłyby przyjść kilka godzin po czasie. Do decyzji właściciela:
    A) wyniki liczy sama baza (pg_cron w Supabase, jak kopie ferm) -
       właściciel wkleja SQL; niezawodne, co 5-10 min;
    B) wyniki liczy gra: pierwsza gra online po końcu konkursu (admin lub
       gracz) liczy i zapisuje; ranking deterministyczny (remisy wg
       losowania z id konkursu), więc dwie gry liczą to samo;
    A + B razem = najpewniej. Automat GitHuba zostaje jako trzecia droga.

## PLAN NASTĘPNEGO WYDANIA (właściciel 17.12, 01:15) — 15.2.0, NIE wdrażać bez „zrób deployment”

WDROŻONE 17.12 ok. 03:45 (właściciel 03:28: „zrób deployment”). Stan 17.12 02:40: BN1, G4, JB1, DOK zrobione na gałęzi v15.2.0-banner (testy OK);
BK1 - SQL gotowy, wkleja właściciel; GR2 zrobione (zaakceptowane 02:49).


Kolejność: najpierw to wydanie, DOPIERO POTEM security (BZ1).

ZROBIONE 15.2.0 - BN1. [P2] BANNER OD ADMINA. Admin → Global: przycisk „Banner: WYŁ/WŁ”.
    - WŁ: potwierdzenie (Tak / Anuluj), potem okno z polem tekstu
      (max 80 znaków, licznik), Tak → banner widzą WSZYSCY gracze.
    - Wygląd: wąski pasek u samej góry ekranu, jasnoniebieskie tło,
      granatowe litery, bez przycisku zamknięcia. Gracz nie może go
      ukryć. Banner konkursu przesuwa się pod niego.
    - Wisi, dopóki admin nie da WYŁ (potwierdzenie Tak / Anuluj).
    - Zapis w wierszu ustawień gry („ustawienia_gry”), więc dochodzi
      tak jak inne ustawienia globalne (sprawdzanie co ~minutę).
    - Przykład: „Dziś o 20:00 prace techniczne”.
ZROBIONE 15.2.0 - G4. [P2] KOLEJKA ROZKAZÓW (błąd). Dziś rozkazy (lis, zaraza/urok, pin)
    zapisują się w JEDNYM wierszu na rodzaj i fermę — dwa uroki
    wysłane, zanim gracz wejdzie, nadpisują się: dochodzi tylko
    ostatni, a nadawca pierwszego zapłacił za nic. Przelewy i wiadomości
    działają dobrze (każdy to osobny wiersz). Naprawa teraz, bez BZ1:
    rozkazy też jako osobne wiersze (jak przelewy), odbiorca zbiera
    wszystkie i pamięta zrobione. Nowa gra czyta też stary wiersz,
    żeby nic wysłanego przed aktualizacją nie przepadło. Test.
ZROBIONE 15.2.0 (SQL czeka na wklejenie) - BK1. [P2] KOPIE W BAZIE CO 15 MIN (zamiast D2).
    ZMIANA 17.12: zamiast trzymać 2 doby - kopiujemy TYLKO fermy, które się
    zmieniły; dzięki temu co 15 min i dalej 7 dni, bez ryzyka 500 MB. Dziś pg_cron robi kopię
    całej tabeli co godzinę i trzyma 7 dni. Tabela ma już ok. 1 MB, więc
    7 dni co godzinę ≈ 170 MB z 500 MB darmowego planu. Co 15 min przez
    7 dni dałoby ≈ 690 MB — za dużo. Decyzja Claude: co 15 min, kopie
    trzymane 2 doby (≈ 200 MB); starsze dni są w codziennej kopii
    w repo (kopia-farm.yml). Do zrobienia: SQL zmieniający harmonogram
    i czas trzymania + instrukcja w PODRECZNIK_ADMINA.md. Wkleja
    właściciel w SQL Editor (albo workflow po kroku 0 BZ1).
JB1. [P2] (właściciel 17.12, 01:32) ŻUK PARUVEX. Bus Paruvex ma wyglądać
    jak polski Żuk (obrazek koncepcyjny właściciela), brudnożółty. Napis
    „PARUVEX SP. Z O.O.” ciemnobrązowy NA BUSIE (nie nad nim). Parówka jak
    na obrazku właściciela, bardziej „artystyczna” (jak logo z reklamy).
    ZROBIONE 15.2.0 (tools/gen_zuk.py).
ZROBIONE 15.2.0 (właściciel zaakceptował arkusze 17.12, 02:49; tools/gr2_apply.py,
    49 obrazków; propozycje/ usunięte 17.12 03:28) - GR2. [P2] WYRÓWNANIE GRAFIK. Obrazki są z różnych narzędzi: stare
    (Claude) mają stonowany brązowy kontur, nowe (właściciel) i np. bus
    Januszexu — ostry czarny. Cel: wszystko stonowane, pastelowe,
    jeden kontur (ciemnobrązowy), wyrównane nasycenie i kontrast.
    Przejrzeć WSZYSTKIE grafiki (kury, koguty, portrety, budynki,
    pojazdy, psy, lis, tła). Najpierw arkusz „przed / po” do
    akceptacji, podmiana dopiero po zgodzie. Potem usunąć propozycje/.
ZROBIONE 15.2.0 (rozdz. 6; tabele rozdz. 7 i podręcznik gracza nadal przez
    legacy_time_keys - do usunięcia przy okazji) - DOK. [P3] Porządki w DOKUMENTACJA_TECHNICZNA.md: opisać czas.json
    wprost, bez warstwy zgodności w tools/dane.py (dawne „minuty gry”);
    przepisać rozdziały 6.1–6.6 na czas natury.

Później (P2): BZ1 — bezpieczeństwo, opis w SECURITY.md (plan + krok 0
    z instrukcją klik po kliku).
Później (P3): D1 — odzyskiwanie hasła mailem (domena + Brevo), po BZ1.
Później (P4): SIM1 — symulacje balansu (opis niżej, przy SIM1).

Wyjaśnione 17.12: G1 (prezent z własnych pieniędzy) = istniejący
przelew od 14.1.0; G2 (urok od gracza) = istniejące klątwy od 14.2.0.
G3 = sprawdzanie przelewów/uroków przez SERWER — wchodzi do BZ1
(SECURITY.md). E2 skreślone (szabo ma nowe obrazki). D2 zastąpione
przez BK1.

## WYDANE 14.7.0 (9.12, plan zaakceptowany 22:47 + KL2 22:51)

Teraz w grze: 14.7.0. Wszystkie punkty niżej zrobione (szczegóły:
release_notes/14.7.0_*). Decyzje przy PZ1 do potwierdzenia przez właściciela
(opisane w notatce wydania, sekcja „Do decyzji”).
1. PV3 [P2] - Paruvex przyjeżdża w ciągu minuty (losowo 20-60 s).
2. AD1 [P2] - nowe nazwy i układ przycisków admina (lista wyżej, po akceptacji).
3. TX2 [P3] - pole tekstu w stylu gry ze spacjami zamiast czarnego okienka
   przeglądarki (sprawdzenie na telefonie).
4. PZ1 [P3] - event pożaru budynku: ogień i dym, „998”, wóz strażacki, gaszenie,
   straty, odbudowa / budowa od zera.
5. Testy (logika + dymny ze zrzutami), notatka, dokumentacja, wdrożenie.
Osobno: BZ1 (konta i bezpieczeństwo, 15.0.0) - czeka na krok 0 właściciela.

## PLAN WYDANIA 9.12 - 14.6.0 (wydane 9.12; AD1 czeka na akceptację listy, TX2 i PZ1 później)

Teraz w grze: 14.5.1 (build 14.5.1.68).
1. NT1 + NT2 - powiadomienia w kolejce na dole ekranu, nie zasłaniają ikon.
2. OS1 - Osiągnięcia / „Fermy graczy”: przewijanie do końca, w szerokości ekranu.
3. SZ2 - sklep nie kurczy się po zmianie zakładki.
4. UR2 + EV1 - „Zakończ urodziny na fermie…” (INNA FERMA) i „Wyłącz wszystkie
   eventy” (GLOBALNIE); ponowne włączenie urodzin nie daje drugiej paczki;
   kury z prezentu zostają.
5. CZ1 - obecne ustawienia tempa z serwera = domyślne (lis znów co 24 h,
   Paruvex 1-5 min); lista przed / po w zadaniu CZ1.
6. ST1 - łatwiejszy start: poziomy 2-3 budynków ok. 2× taniej, pierwsze
   poziomy budują się szybciej (×0,25 / 0,4 / 0,6 / 0,8).
6a. AD1 - przegląd przycisków admina: jedno nazewnictwo, logiczny układ,
   krótsze nazwy.
6b. PA1 - pasza: zbalansować zużycie i wprowadzić limit paszy w magazynie.
7. TX2 [P3, jeśli starczy czasu] - pole tekstu w stylu gry zamiast czarnego
   okienka przeglądarki, ze spacjami.
8. Testy (logika + dymny ze zrzutami), notatka, dokumentacja, wdrożenie.
Osobno: BZ1 (konta, 15.0.0) - czeka na krok 0 właściciela.

ZROBIONE 14.7.0 - PZ1. [P3] (właściciel 9.12, 18:43) EVENT ADMINA: POŻAR BUDYNKU.
    Uruchamianie: panel admina, INNA FERMA (i LOKALNIE do testu) „Pożar na
    fermę…” -> wybór fermy z listy -> wybór budynku (kurnik / magazyn /
    inkubator) -> Tak / Anuluj. Rozkaz jak urodziny (akcja admina działa zawsze).
    Przebieg na fermie:
    - Wybrany budynek płonie: grafika ognia i dymu. Pożar trwa 1 h zegara
      (zależne od tempa, jak inne czasy).
    - Nad budynkiem ikonka „998”. Kliknięcie = wezwanie straży: wóz strażacki
      przyjeżdża po 1-5 min (losowo), potem gaszenie 1-5 min (leje się woda).
    - Ugaszony przed upływem 1 h od początku pożaru: budynek stoi, ale jest
      NIEFUNKCJONALNY, przycisk „Odbuduj po pożarze” - koszt i czas jak
      rozbudowa do poziomu, który gracz ma. Do końca odbudowy nie działa.
    - Nie zdążył (straż nie wezwana albo nie skończyła gasić przed 1 h):
      budynek płonie doszczętnie. Przycisk „Zbuduj na nowo” - poziom 1, koszt
      3× niższy niż rozbudowa do poziomu 2; potem wszystkie rozbudowy od
      początku (budynek od zera).
    Straty (w chwili pożaru):
    - Kurnik: w NOCY giną wszystkie kury (są w kurniku), w dzień nie giną.
    - Magazyn: ginie cała pasza i wszystkie jajka w magazynie.
    - Inkubator: giną wszystkie inkubowane jaja / pisklęta w inkubatorze.
    Do ustalenia przy wdrożeniu: co robią kury bez kurnika w nocy (śpią na
    wybiegu, lis?), gdzie trafiają jaja bez magazynu, czy pożar trwa, gdy
    gracz nie gra (czas w tle - tak, jak wszystko), dziennik (ważny wpis),
    zapis stanu (pożar, straż w drodze, gaszenie, spalony, odbudowa).
    Testy: każdy budynek x (ugaszony / spalony) x dzień / noc, odbudowa, zapis.

ZROBIONE 14.7.0 - AD1. [P2] (właściciel 9.12, 07:35) PRZEGLĄD PRZYCISKÓW ADMINA.
    Ujednolicić nazewnictwo (jeden styl, np. „Lis tutaj” / „Lis na fermę…” /
    „Lis na wszystkie fermy”), logiczniejszy układ w sekcjach LOKALNIE / INNA
    FERMA / GLOBALNIE (grupy: zdarzenia, gracz, ustawienia gry, serwis),
    skrócić nazwy, gdzie się da. Lista przed / po do akceptacji.

    PROPOZYCJA AD1 (9.12, do akceptacji - jeszcze NIE wdrożone):
    Zasada: LOKALNIE „… tutaj”, INNA FERMA „… na fermę…”, GLOBALNIE
    „… wszędzie”; przełączniki „Nazwa: STAN” (dotknięcie zmienia). Kolejność w
    każdej sekcji: Zdarzenia (lis, zaraza, urodziny) -> Gracz (pieniądze,
    wiadomość, PIN, pies) -> Dzień / noc -> Gra (tempo, godziny, serwis).
    LOKALNIE:
      „Przywołaj lisa” -> „Lis tutaj”; „Wywołaj zarazę” -> „Zaraza tutaj”;
      „Urodziny tutaj: włącz / wyłącz” -> „Urodziny tutaj”; „+1000 zł” bez
      zmian; „Zabij psa” bez zmian; „Reset PIN-u (moja ferma)” -> „Reset PIN-u
      tutaj”; „Dzień” / „Noc” / „Dzień/noc: auto” -> „Dzień tutaj” / „Noc tutaj”
      / „Dzień i noc: auto”.
    INNA FERMA:
      „Lis na fermę…”, „Zaraza na fermę…” bez zmian; „Urok na fermę…” bez zmian;
      „Urodziny na fermę…”, „Zakończ urodziny na fermie…” -> „Koniec urodzin na
      fermie…”; „Przelew na fermę…” bez zmian; „Wyślij wiadomość na fermę…” ->
      „Wiadomość na fermę…”; „Reset PIN-u na fermie…” bez zmian.
    GLOBALNIE:
      „Lis na wszystkie fermy” -> „Lis wszędzie”; „Zaraza na wszystkie fermy” ->
      „Zaraza wszędzie”; „Wyłącz wszystkie eventy” -> „Koniec eventów wszędzie”;
      „Wyślij wiadomość globalnie” -> „Wiadomość wszędzie”; „Dzień na wszystkich
      fermach” / „Noc na wszystkich fermach” / „Dzień/noc normalnie (wszystkie)”
      -> „Dzień wszędzie” / „Noc wszędzie” / „Dzień i noc: auto wszędzie”;
      „Przerwa techniczna: włącz (…)” -> „Przerwa techniczna: WYŁ.”;
      „Wyłącz grę (z kopią zapasową)” -> „Gra: WŁĄCZONA (wyłącz z kopią)”;
      przełączniki: „Klątwy: WŁ.”, „Klątwa przebija szczepienie: TAK”, „Dopłaty
      ARiMR: WŁ.”, „Pies: NOWY tryb”, „Zbieranie jajek: UŁATWIONE”, „Sebright w
      sklepie: PO URODZINACH” (stan teraz, bez „– zmień na …”).

ZROBIONE 14.6.0 - PA1. [P1] (właściciel 9.12, 07:35) PASZA SCHODZI ZA WOLNO + LIMIT W MAGAZYNIE.
    Cel: przy pełnym kurniku na danym poziomie i magazynie na tym samym
    poziomie paszę kupuje się raz na 3-4 dni (czas zegara przy obecnym tempie).
    Wprowadzić maksymalny zapas paszy w magazynie (zależny od poziomu
    magazynu) = tyle, żeby pełny kurnik tego poziomu jadł 3-4 dni - nie da
    się gromadzić paszy na miesiące. Przejrzeć zużycie na kurę, pojemność,
    zakupy ponad limit (blokada / tylko do limitu), co z zapasem ponad limit
    w istniejących zapisach (zostaje, tylko nie można dokupić). Uwaga: tempo
    „pasza” ustawione w panelu (0,01875 = 64× wolniej niż w pliku) - liczyć
    razem z CZ1. Symulacja / tabela poziomów do akceptacji, testy.

ZROBIONE 14.6.0 - EV1. [P1] (właściciel 7.12, 08:24) GLOBALNIE „WYŁĄCZ WSZYSTKIE EVENTY”.
    Wyłącza wszystkie włączone wcześniej eventy (urodziny) na wszystkich
    fermach - także tych, na których nikt teraz nie gra (przy najbliższym
    wejściu). Kury z prezentów zostają.

## PLAN WYDANIA 2.12 WIECZÓR (właściciel 21:12: wszystkie P1 + P2, ew. P3)

Wersja teraz: 14.3.0 (build 14.3.0.64). Numer nowej - DO UZGODNIENIA
(major/minor tylko za zgodą właściciela). Propozycja:
- ETAP A (poprawki i drobne funkcje) = 14.4.0,
- ETAP B (BZ1: konta, baza, backupy) = 15.0.0 - osobne wydanie, bo zmienia
  logowanie wszystkim graczom i wymaga kroku 0 po stronie właściciela.

ETAP A - kolejność pracy (każdy punkt z testem):
 1. LK1 [P2] fałszywy komunikat „lis wysłany” po zapisie PIN-u.
 2. OP1 [P1] Opcje: przyciski na górze, informacje na dole, przewijanie.
 3. DZ2 [P2] Dziennik ucięty z prawej - zmieścić w szerokości telefonu.
 4. PV1 + IK2 [P1/P2] ikony sceny (Paruvex, Januszex, łopata) pod okienkami.
 5. IK1 [P2] łopata i Januszex w lewy dolny róg wybiegu, za płotem.
 6. SK1 (= E1a) [P1] nowy rysunek sklepu: wieśniak z białą kurą do góry
    nogami (zamiast obecnego kształtu).
 7. PV2 [P1] Paruvex losowo 1-5 min (skala tempa - jak inne czasy).
 8. LS1 [P1] lis po udanym ataku wraca najwcześniej po dobie (przy obecnym
    tempie ×384; zależne od tempa). Akcje admina ponad wszystkimi limitami
    - przegląd wszystkich akcji admina.
 9. CZ1 [P2] obecne ustawienia tempa z serwera = nowe domyślne w czas.json
    (lista przed / po do akceptacji w czacie przed wdrożeniem).
10. TS1 [P2] panel tempa: +/- do równych wartości (5 min -> 30, 35…),
    wartość nie łamie się w kolumnie.
11. SZ1 [P2] zakładki w sklepie: Kury / Psy / Inne (pasza, jaja, pamiątki).
12. TX1 [P3] spacje (oraz _ i -) w tytułach przelewów i nazwach ferm.
13. Bez priorytetu - tylko jeśli właściciel je dopisze: LS2 (lis domyślnie
    co 24 h), JZ1 (tryb zbierania jajek admin / gracz).
14. AW1 (nowe, właściciel 21:12) każda wersja automatycznie: workflow po
    wdrożeniu sam tworzy gałąź v<wersja> (jeśli jej nie ma) - wersja z
    project.godot; zasada opisana w PROJECT_STATE.md.
15. Testy logiki + test dymny (zrzuty: Opcje, Dziennik, Sklep z
    zakładkami, okienko nad ikonami), release notes, PROJECT_STATE,
    dokumentacja, podręczniki, push, sprawdzenie version.json.

ETAP B - BZ1 (plan niżej, kroki 1-7). Warunki startu:
- właściciel potwierdza krok 0 (repo sodorn/kury-kopie, sekrety
  KOPIE_TOKEN i SUPABASE_DB_URL, Supabase Auth bez potwierdzania maili) -
  sesja Claude nie widzi sekretów ani prywatnego repo, trzeba je dopiąć
  do sesji (add_repo sodorn/kury-kopie),
- decyzja: osobne konto admina (ferma 000000) czy rola admina na koncie
  właściciela (666478),
- ETAP A wdrożony i sprawdzony.

## PLAN NA 2.12 WIECZÓR - BZ1 (decyzje właściciela 2.12, 10:09)

Decyzje: backupy wariant A1 (prywatne repo). Logowanie od razu, pełne:
nazwa + hasło, BEZ e-maila i bez samodzielnej zmiany hasła (na razie).
Admin resetuje hasła graczy. Furtka awaryjna dla hasła admina.

KROK 0 - robi właściciel PRZED wieczorem (instrukcja w czacie 2.12):
    sodorn/kury-kopie (prywatne), sekret KOPIE_TOKEN, sekret
    SUPABASE_DB_URL, Supabase Auth: e-mail bez potwierdzania.
KROK 1 - BACKUPY: kopia-farm.yml i przywroc-ferme.yml piszą/czytają
    sodorn/kury-kopie; jednorazowo przenieść tam istniejące kopie;
    katalog kopie/ usunąć z repo. Usunięcie kopii z HISTORII git
    (przepisanie historii main i gałęzi v*, force push) - tylko po
    osobnej zgodzie właściciela; zmieni numery commitów.
KROK 2 - KONTA: Supabase Auth. Nazwa gracza (a-z 0-9 _, 3-20 znaków)
    zamieniana w grze na techniczny e-mail nazwa@<domena techniczna>,
    żadne maile nie są wysyłane. Ekran startowy: Zaloguj / Załóż konto.
    Sesja zapamiętana w przeglądarce. Wylogowanie w Opcjach.
KROK 3 - BAZA: nowa tabela ferm z owner_id; RLS - ferma tylko dla
    właściciela; rozkazy (lis, zaraza, przelew, pasza, wiadomość) w
    osobnej tabeli: każdy zalogowany może dodać, czyta i kasuje tylko
    adresat; ustawienia globalne czyta każdy, zmienia tylko admin.
    Koniec PIN-ów i dostępu po samym kodzie fermy.
KROK 4 - PRZEJĘCIE FERM: po aktualizacji gra z zapamiętanym kodem
    prosi o założenie konta i przypisuje mu tę fermę (jeśli nikt jej
    nie przejął). Inne urządzenie: konto + jednorazowo kod fermy.
    Fermę 130090 przejmuje kolega sam.
KROK 5 - ADMIN: rola admin w app_metadata konta (nadaje workflow).
    Panel admina widoczny tylko dla tej roli. Nowe w panelu: „Resetuj
    hasło gracza” (nazwa gracza + nowe hasło; funkcja w bazie sprawdza
    rolę admina).
KROK 6 - FURTKI AWARYJNE: (1) workflow „zresetuj-haslo.yml” (nazwa +
    nowe hasło, klucz serwisowy w sekretach) - działa też dla admina;
    (2) workflow „nadaj-admina.yml”; (3) ręcznie w panelu Supabase:
    Authentication -> Users. Opisać w PODRECZNIK_ADMINA.md.
KROK 7 - testy (logika + test z prawdziwą bazą przez workflow),
    release notes, PROJECT_STATE, dokumentacja (rozdział 17 do
    przepisania).
Do ustalenia z właścicielem przed startem: osobne konto admina dla
fermy 000000 czy rola admin na jego koncie (ferma 666478).

## NASTĘPNE (zatwierdzone)

!!! PRIORYTET
ZROBIONE 14.7.0 - KL2. (właściciel 9.12, 22:51) KLĄTWA I POŻAR - INFORMACJA DLA GRACZA.
    Przeklęty gracz: okienko (także przy wejściu do gry), wpis w dzienniku
    z nazwą fermy, która rzuciła klątwę (admin = „Admin gry”), znaczek
    „Klątwa!” do końca zarazy. Pożar: okienko, dziennik i znaczek „Pożar!”
    bez informacji, że to admin.

Skala priorytetów (właściciel 1.12, 15:41): P1 najważniejsze ... P4 najmniej.

ZROBIONE 14.7.0 - PV3. [P2] (właściciel 9.12, 22:42) PARUVEX DO 1 MINUTY.
    Za długie czekanie (teraz losowo 1-5 min zegara, balance.json paruvex
    arrive_min 60 / arrive_max 300). Ma przyjeżdżać w ciągu minuty, np.
    losowo 20-60 s. Do ustalenia: czy dalej zależne od tempa (grupa zwłoki).

ZROBIONE 14.6.0 - ST1. [P1] (właściciel 4.12, 14:30-14:32 / 6.12 „tak”) ŁATWIEJSZY START - BUDYNKI.
    Gracze: „na początku chuja zrobisz i trzeba czekać do następnego dnia”.
    - Ceny poziomów 2 i 3 (kurnik, magazyn, inkubator, płot) ok. 2× taniej:
      kurnik 300->150, 900->450; magazyn 200->100; płot 100->50, 250->125.
      Garaż blaszany i inkubatory ×0,6 (realizm): garaż 700->420, inkubator
      150->90, 350->210. Od poziomu 4 bez zmian.
    - Czasy budowy bez skoków: poziom 2 ×0,25, 3 ×0,4, 4 ×0,6, 5 ×0,8, od 6 bez
      zmian (wszystkie budynki). Mnożniki w rozbudowy.json, łatwe do zmiany.
    - Nazwy poziomów mają pasować do cen (reguła właściciela).
    - Do decyzji później: ochrona nowej fermy przez 3 dni, zadania z nagrodami
      na start, lis / koszty rosnące z wielkością fermy (propozycje 4.12).

ZROBIONE 14.5.1 - TR1. [P1] (właściciel 6.12, 15:41) BRAK TŁUMACZENIA „BUILDING_GUARD_NAME”.
    Kronika fermy / dziennik po budowie płotu: „Skończyła się budowa:
    BUILDING_GUARD_NAME: sztachety z rozbiórki stodoły wujka.” W strings.csv
    brak klucza BUILDING_GUARD_NAME (są COOP / INCUBATOR / STORAGE / SHOP).
    Dodać „Płot” i test: każdy budynek ma przetłumaczoną nazwę.

ZROBIONE 14.6.0 - NT2. [P2] (właściciel 4.12, 14:27) POWIADOMIENIA W KOLEJCE NA DOLE EKRANU.
    Gdy wyskakują 2 naraz, jedno przykrywa drugie. Powiadomienia mają się
    kolejkować na dole ekranu i zjeżdżać (nowe pod / nad starymi, każde
    widoczne, znikają po kolei). Razem z NT1 (komunikaty zasłaniają górne
    ikony) - przeniesienie na dół rozwiązuje oba. Uwaga na przyciski na dole
    (łopata, Paruvex, dolne budynki) i paski okienek.

ZROBIONE 14.6.0 - SZ2. [P2] (właściciel 4.12, 14:27) SKLEP KURCZY SIĘ PO ZMIANIE ZAKŁADKI.
    Otwarcie sklepu -> „Inne” -> okno sklepu się zmniejsza; potem „Kury” -> okno
    zostaje małe, nie wraca do pełnej wysokości (trzeba zamknąć i otworzyć
    sklep). Okno ma mieć stały rozmiar niezależnie od zakładki (albo wracać do
    pełnego). Test w smoke: rozmiar panelu po Kury -> Inne -> Kury taki sam.

ZROBIONE 14.6.0 - OS1. [P1] (właściciel 4.12, 13:49) OSIĄGNIĘCIA → „FERMY GRACZY” UCIĘTE.
    Lista ferm (Twoje fermy / Fermy innych graczy) nie przewija się do końca -
    dolne fermy schowane za „Wróć na fermę”. Okno jest też ucięte z prawej:
    długie wiersze („…· karty 16/18 · grasz tu…”, „…· 04.12, 13:48”) wychodzą
    poza ekran razem z ramką panelu. Do zrobienia: przewijanie całej listy,
    wiersze zawijane / skracane do szerokości telefonu, panel w ekranie.
    Test w smoke: dużo ferm, ostatni wiersz osiągalny, panel w szerokości
    ekranu.

ZROBIONE 14.6.0 - UR2. [P1] (właściciel 3.12, 12:17 / 12:20) PRZYCISK „ZAKOŃCZ URODZINY NA FERMIE…”.
    Zamiast automatycznego końca po 1 dniu: w panelu admina, INNA FERMA, obok
    „Urodziny na fermę…” przycisk „Zakończ urodziny na fermie…” (wybór fermy z
    listy, Tak / Anuluj) - wysyła rozkaz, ferma wyłącza dekoracje i paczkę.
    Kury i kogut z prezentu zostają na zawsze, rasa w sklepie też (gracz ją ma).
    UWAGA (błąd w 14.5.0): ponowne „Urodziny na fermę…” zeruje „paczka
    otwarta” - druga paczka = kolejne 35 kur i kogut. Przy wdrożeniu: ponowne
    włączenie nie daje drugiej paczki (chyba że admin świadomie zresetuje).

ZROBIONE 14.6.0 - NT1. [P1, DZIŚ 3.12] (właściciel 3.12, 12:17) KOMUNIKATY ZASŁANIAJĄ GÓRNE IKONY.
    Dymki z informacjami (np. „Pod twoją nieobecność kury zniosły…”, „wysłano
    urodziny”, „wysłano klątwę”) pojawiają się na wysokości ikon gwiazdki /
    zębatki i przy kilku naraz zasłaniają je. Przesunąć komunikaty niżej (pod
    ikony) albo ikony - tak, żeby nic nie zasłaniało. Sprawdzić przy kilku
    komunikatach naraz (zrzut w smoke).

ZROBIONE 14.4.0 - OP1. [P1, DZIŚ 2.12] (właściciel 2.12, 15:26) OPCJE GRACZA UCIĘTE - PRZYCISKI
    NA GÓRĘ, INFORMACJE NA DÓŁ, PRZEWIJANIE.
    Okno Opcji (zrzut z telefonu, 14.3.0.64) jest ucięte: czasy tempa gry
    (leghorn znosi jajo co…, lis losuje wizytę co… itd.) zajmują środek,
    przyciski są niżej i nie da się do nich przewinąć.
    - Całe okno ma się przewijać w dół.
    - Kolejność: na górze przyciski opcji (Nowa ferma, Nazwij fermę, PIN,
      Wczytaj fermę z kodu, Samouczek, …), NA SAMYM DOLE informacje: wersja
      gry, tempo gry z listą czasów, kod i nazwa fermy itp. (najmniej ważne).
    - Sprawdzić na wąskim ekranie telefonu (zrzut w smoke) - ostatni
      przycisk i ostatnia linijka informacji osiągalne przewijaniem.

ZROBIONE 14.4.0 - LS2. [P?] (właściciel 2.12, 15:40) LIS DOMYŚLNIE CO 24 H.
    Teraz w Opcjach: „lis losuje wizytę co 13 min” (tempo ×384). Domyślna
    częstość przychodzenia lisa = 24 h (przy obecnym tempie gry), nadal
    regulowana w ustawieniach tempa (grupa lis). Ustalić relację z LS1
    (po udanym ataku nie wcześniej niż po dobie) i z fox.roll_seconds /
    min_roll_real_seconds w balance.json.

ZROBIONE 14.7.0 - TX2. [P3] (właściciel 3.12, 08:42) OKIENKO PRZEGLĄDARKI DO TEKSTU WYGLĄDA ŹLE.
    Od 14.4.0/14.4.1 na telefonie pole tekstu (tytuł przelewu, nazwa fermy,
    wiadomość) otwiera systemowe czarne okienko „Komunikat ze strony
    sodorn.github.io” (window.prompt). Działa, ale wygląda brzydko - wcześniej
    było lepiej: okienko i pole na tytuł w stylu gry. Wrócić do pola w grze,
    ale z działającymi spacjami / _ / - (np. ukryte pole HTML <input> nad
    polem gry albo włączona wirtualna klawiatura Godota - sprawdzić na
    telefonie, Brave/Chrome Android).

ZROBIONE 14.6.0 - CZ1. [P2]
    Kopia 3.12: ustawienia z 2.12 16:42 - tempo ×384; grupy (plik -> serwer):
    jaja 2,4 -> 2,4; pasza 1,2 -> 0,01875; inkubacja 2,4 -> 2,83; dorastanie
    2,4 -> 2,83; psucie 1,2 -> 0,24; lis 0,6 -> 0,0074; choroba 0,6 -> 0,6;
    budowy 1,2 -> 0,3; pies 1,2 -> 1,2; zwłoki 1,0 -> 2,0.
    UWAGA: czasy zapisane jako „X zegara” (budowy, lis 24 h, przerwa po ataku,
    Paruvex, zwłoki, życie psa) liczą się od tempa z pliku - przy tempie z
    serwera teraz: lis co ok. 81 dni zamiast 24 h, Paruvex 0,5-2,5 min,
    zwłoki -> zaraza po 12 h, kurnik poz. 2 buduje się 20 min.
    Plan: czas.json = wartości z serwera; czasy „zegara” przeliczone tak, żeby
    w grze zostało to, co jest teraz (budowy ×4, zwłoki 12 h), poza ustalonymi
    2.12: lis 24 h, przerwa 24 h, Paruvex 1-5 min. (właściciel 2.12, 16:51) OBECNE USTAWIENIA ADMINA = NOWE DOMYŚLNE.
    Właściciel podregulował w panelu admina czasy niektórych zdarzeń. W
    następnym wydaniu wartości ustawione TERAZ na serwerze (wiersz
    ustawien_gry: tempo_gry + mnożniki grup) przepisać do czas.json jako
    domyślne, tak żeby „Domyślne” / „Wszystko domyślne” dawały to, co jest
    teraz, a gracze widzieli te same czasy. Odczytać z serwera tuż przed
    wdrożeniem, pokazać właścicielowi listę przed / po.

ZROBIONE 14.4.0 - TS1. [P2, DZIŚ 2.12] (właściciel 2.12, 15:40 / 16:51) RÓWNE WARTOŚCI W USTAWIENIACH TEMPA.
    (16:51) Plus / minus ma dawać sensowne wartości: przy skoku 5 min z 33 min
    „+” daje 35, „-” daje 30 (dalej 40, 45…); co minutę - skok o minutę; co
    godzinę - do równej godziny. Bez dziwnych wartości. Sprawdzić każdą grupę.
    W panelu tempa (TempoSheet) wartości wychodzą krzywe, np. „wylęg leghorna
    trwa 28 min” albo 33 min, a skok +/- to 5 min. Po kliknięciu +/- (i dla
    wartości wyjściowej, o ile się da bez psucia domyślnych) zaokrąglać do
    pełnego skoku: 20, 25, 30… min (przy skoku 1 min do pełnych minut, 15 min
    do kwadransów, 1 h do pełnych godzin). ÷2 / ×2 i „Domyślne” bez zmian albo
    też do skoku - do ustalenia.
    + (15:42) Długa wartość łamie się w wąskiej kolumnie („11 dni 12 godz.
      (domyśl / ne)”, przyciski rozciągnięte w pionie) - wartość w jednej
      linii albo „(domyślne)” pod spodem / mniejszą czcionką.

ZROBIONE 14.4.0 - TX1. [P3] (właściciel 2.12, 15:54) SPACJE W TYTUŁACH PRZELEWÓW I NAZWACH FERM.
    - Tytuł przelewu / wysyłki paszy: pozwolić na spacje, a co najmniej na
      „_” i „-”.
    - Nazwa fermy: pozwolić na spacje (unikalność nazw - Cloud.check_name -
      porównywać tak samo, np. bez wielokrotnych spacji / spacji na końcach).
    - Sprawdzić filtr znaków i klawiaturę na telefonie.

ZROBIONE 14.4.0 - SZ1. [P2] (właściciel 2.12, 18:45; uwaga od kolegi) ZAKŁADKI W SKLEPIE.
    Podzielić sklep na zakładki: Kury / Psy / Inne (pasza, jaja, pamiątki
    itp.). Do ustalenia przy wdrożeniu: gdzie koguty, która zakładka otwiera
    się domyślnie, czy pamiętać ostatnią.

ZROBIONE 14.4.0 - JZ1. [P?] (właściciel 2.12, 13:55) TRYB ZBIERANIA JAJEK: UŁATWIONE / RĘCZNE.
    - Admin, sekcja GLOBALNIE: przełącznik „Zbieranie jajek: ułatwione /
      ręczne” (jak inne przełączniki, działa od razu na wszystkie fermy).
      Ręczne = jak na początku gry: trzeba kliknąć każde jajko osobno.
      Ułatwione = jak teraz.
    - Gracz, Opcje: wybór „Pojedyncze (ręczne)” / „Ułatwione” / „Domyślne”.
      Wybór gracza nadpisuje ustawienie globalne; „Domyślne” = to, co ustawi
      admin. Wybór gracza zapisany w jego fermie.

ZROBIONE 14.4.0 - LS1. [P1] (właściciel 2.12, 13:49 / 13:51) LIS PO UDANYM ATAKU WRACA NAJWCZEŚNIEJ
    PO 1 DOBIE PRZY OBECNYM TEMPIE GRY. Sztywna reguła: jeśli lis porwał choć
    1 ptaka, następna wizyta nie wcześniej niż po 1 d przy tempie gry z 2.12
    (sprawdzić tempo na serwerze; jeśli inne niż domyślne w czas.json,
    przeliczyć wpis tak, żeby przy obecnym tempie wyszła doba). Zależne od
    tempa: tempo ×2 → 12 h, ×4 → 6 h itd. Wpis w czas.json / balance.json
    (np. fox.min_comeback_after_kill), dotyczy też wizyt w tle (offline).
    Lis z panelu admina (lokalnie, na fermę, na wszystkie fermy) przychodzi
    ZAWSZE - ta reguła go nie blokuje.

REGUŁA (właściciel 2.12, 13:51): każde wywołanie z panelu admina działa
    zawsze i nadpisuje wszystkie reguły i limity gry. Przy wdrożeniu sprawdzić
    obecne akcje admina (lis, zaraza, urok...) pod tym kątem.

ZROBIONE 14.4.0 - PV2. [P1] (właściciel 2.12, 13:46) PARUVEX PRZYJEŻDŻA LOSOWO W 1-5 MINUT.
    Teraz balance.json paruvex arrive_min 600 / arrive_max 1800 (10-30 min
    zegara, skalowane tempem grupy zwłoki). Zmienić na losowo 1-5 min
    (arrive_min 60, arrive_max 300). Do ustalenia: czy skalowane tempem.

ZROBIONE 14.4.0 - PV1. [P1] (właściciel 2.12, 13:45; zgłaszał już wcześniej) IKONA PARUVEXU
    WYSTAJE NAD OKIENKA. Okrągły przycisk z furgonetką i licznikiem (np.
    „26:08”, ParuvexButton obok łopaty) jest rysowany nad otwartymi
    okienkami (zrzut: panel magazynu, na przycisku „Wyślij przelew”).
    Ma być pod okienkami / chowany, gdy okienko jest otwarte - jak inne
    przyciski na farmie. Sprawdzić też inne pływające ikony (łopata, licznik)
    i dodać test w smoke (ikona niewidoczna nad otwartym SheetPanel).

ZROBIONE 14.4.0 - SK1. [P1] (właściciel 2.12, 11:02) ZMIENIĆ RYSUNEK NA SKLEPIE.
    Beżowy kształt z „Y” na zielonym tle (najpewniej worek w
    assets/sprites/buildings/shop.svg) wygląda jak kobiece krocze, a w grę
    mogą grać dzieci. Usunąć i dać w to miejsce wieśniaka trzymającego białą
    kurę do góry nogami za nogi. Przy wdrożeniu sprawdzić zrzut sklepu.

BZ1. [P1] (właściciel 2.12, 09:03) BEZPIECZEŃSTWO: UWIERZYTELNIANIE, BAZA, BACKUPY.
    Do ogarnięcia całościowo. Zasada: żaden gracz nie może czytać ani
    zmieniać cudzej fermy; backupy nie mogą być publiczne.
    Stan dziś (2.12):
    - Repo publiczne (musi być - GitHub Pages na darmowym planie).
    - kopie/saves-*.json (workflow kopia-farm.yml) = pełne zrzuty tabeli
      saves w publicznym repo: wszystkie fermy, rozkazy, hash+sól PIN-ów.
    - PIN 4 cyfry (10 000 kombinacji) - hash z publicznej kopii łamie się
      w sekundy. Kod admina 000000 jest jawnie w kodzie gry.
    - RLS using(true): każdy z kluczem z gry czyta i nadpisuje każdą fermę
      bezpośrednio przez API Supabase (PIN chroni tylko w samej grze).
    Opcje (do decyzji właściciela):
    A) BACKUPY (pilne, niezależne od logowania):
       A1. Osobne PRYWATNE repo (np. sodorn/kury-kopie); kopia-farm.yml
           pisze tam (token w sekretach). Darmowe, przywroc-ferme.yml
           czyta stamtąd.
       A2. Kopie szyfrowane (gpg/age, klucz w sekretach GitHuba) i dalej
           w tym repo. Najmniej zmian, ale pliki nadal publiczne
           (zaszyfrowane).
       Do obu: usunąć kopie/ z historii git (git filter-repo + force push
       na main i gałęzie v*). Traktować dotychczasowe dane jako wyciekłe:
       zmienić PIN admina PO zmianie backupów.
    B) BAZA I KONTA:
       B1. Pełne D1 (wyżej): konto nazwa+hasło w Supabase Auth, ferma
           przypisana do owner_id, RLS - tylko właściciel; admin przez
           rolę w app_metadata, nie przez kod 000000. Docelowe.
       B2. Etap przejściowy bez kont: zamknąć bezpośredni dostęp do
           tabeli (RLS bez using(true)), zapis/odczyt tylko przez funkcje
           w bazie (RPC), które sprawdzają kod + sekret fermy po stronie
           serwera; dłuższy sekret zamiast 4-cyfrowego PIN-u. Szybsze,
           ale do wyrzucenia po D1.
       Rozkazy (lis, zaraza, przelew, wiadomość): osobna tabela, gracz
       może tylko DODAĆ rozkaz; odczytać i skasować - tylko adresat.
       (Przy tym zamknąć też notatkę „rozkazy do osobnej tabeli przy G4”.)
    Zależności: zastępuje D3; D2 (historia zapisów w bazie) po B.
    DECYZJA 2.12 10:09: A1 + B1 (bez B2) - plan: „PLAN NA 2.12 WIECZÓR”.

ZROBIONE 14.4.0 - DZ2. [P2] (właściciel 2.12, 08:10) BŁĄD UI: OKNO „DZIENNIK FERMY” UCIĘTE Z PRAWEJ.
    Tekst wpisów, nagłówek i przyciski „Pokaż tylko ważne” / „Zamknij”
    wychodzą poza ekran. Okno ma się mieścić w szerokości telefonu.

ZROBIONE 14.4.0 - IK1. [P2] (właściciel 2.12, 08:10) ŁOPATA I JANUSZEX NA WYBIEG.
    Ikony łopaty i januszexu (ciężarówka przelewów) są za nisko -
    przenieść do środka wybiegu, w lewy dolny róg, za płot (wewnątrz
    ogrodzenia).

ZROBIONE 14.4.0 - IK2. [P2] (właściciel 2.12, 08:10) BŁĄD GRAFIKI: JANUSZEX NAD POPUPEM.
    Ikona januszexu rysuje się nad otwartym okienkiem (np. Magazyn - wisi
    na przycisku „Wyślij paszę”). Okienka muszą przykrywać wszystkie
    ikony sceny.

ZROBIONE 14.4.0 - LK1. [P2] (właściciel 2.12, 08:10) BŁĄD: FAŁSZYWY KOMUNIKAT „LIS WYSŁANY NA FERMĘ …”.
    Nikt nie wysyła lisa. Przyczyna (wstępnie): Game._on_order_sent()
    ma domyślny klucz HINT_ADMIN_FOX_SENT, a rozkaz "pin" (ustawienie /
    usunięcie / reset PIN-u przez Cloud.send_order) nie ma swojego case'a
    w match - po udanym zapisie PIN-u pokazuje się tekst o lisie. Lis się
    nie pojawia. Poprawka: rozkaz "pin" bez tego komunikatu (HINT_PIN_SET /
    HINT_PIN_REMOVED już jest), klucz lisa tylko dla "lis"; dodać test.

SIM1. [P4 - najniższy] (właściciel 1.12; zdecydowane 17.12) SYMULACJE
    BALANSU. Wrażenie właściciela: na niskich poziomach gra jest za
    trudna. Więcej niż mini zadanie, więc czeka.
    Jak to widzę:
    - Podstawa jest: tests/bot_24h.gd (bot 24 h, wynik 14.12 w
      docs/BOT_24H_15.0.txt). Rozszerzyć go na 7 i 14 dni gry z
      przyspieszonym zegarem (bez okna, jak testy).
    - 3 style gracza: ostrożny (szczepi, karmi, buduje płot/psa
      najpierw), przeciętny (sesje co kilka godzin), zaniedbujący
      (wchodzi raz dziennie, zapomina o paszy). Każdy z dopłatami
      ARiMR i bez, po 20 losowych prób.
    - Mierzyć: pieniądze w czasie, dzień bankructwa (czy w ogóle),
      przyczyny śmierci ptaków (lis, zaraza, starość, głód), czas do
      kolejnych poziomów kurnika, zarobek z jaj vs koszty paszy.
    - Wynik: docs/SYMULACJE.md - tabele + lista „co zabija gracza”
      + propozycje zmian liczb (tylko do akceptacji, nic samo).
    - Do rozważenia przy okazji: uruchamiać skrócony wariant
      w testach, żeby duża zmiana balansu od razu pokazała skutki.

ZROBIONE 14.7.0 - Z4. (właściciel 30.11, 20:11) Upewnić się, że zaraza NIE MA PRAWA wybuchnąć,
    gdy wszystkie dorosłe kury i koguty są zaszczepione.
    - Ognisko może powstać tylko, gdy jest choć jeden NIEZASZCZEPIONY
      dorosły ptak (kura albo kogut). Dopiero wtedy zaraza roznosi się
      dalej w znany sposób (na pisklęta tej rasy, mutacja na inne rasy).
    - Pisklęta same zarazy nie zaczynają - zarażają się tylko od chorej
      dorosłej kury swojej rasy.
    - Potwierdzone przez właściciela (20:29) - tak jak działa od 13.8.0:
      pisklę rodzi się nieszczepione; po dorośnięciu jest NIESZCZEPIONĄ
      kurą (liczy się do puli niezaszczepionych, może zacząć zarazę) -
      dorosłe trzeba szczepić. Pisklęta się nie szczepi. Gdy wszystkie
      dorosłe danej rasy są zaszczepione, pisklę tej rasy nie zachoruje.
    - Od 13.8.0 (Z1-Z3) kod i testy mówią, że tak jest. Mimo to sprawdzić
      jeszcze raz WSZYSTKIE drogi na prawdziwych danych: losowanie wybuchu
      (czy w ogóle rzuca kostką, gdy nie ma kogo zarazić), mutacja na inną
      rasę, admin „Wywołaj zarazę” / „Rzuć urok” / rozkaz zaraza z innej
      fermy, nadrabianie nieobecności, dorastanie pisklęcia w trakcie
      ogniska (nieszczepione), wczytanie starego zapisu (czy flaga
      szczepienia nie ginie), ferma 666478 jeśli właściciel widział
      zarazę przy pełnym szczepieniu - poprosić o zrzut / godzinę.

P2/P3. OBRAZKI - reszta (po GR1 w 14.0): nowe miniaturki z Gemini mają
    tylko 4 kury (szabo, jedwabista, czubatka, pawłowska); pozostałe kury
    i wszystkie koguty na wybiegu to dalej SVG. Nowe portrety brakują dla
    araukany, seramy, brahmy, feniksa. Gdy wszystko będzie: usunąć
    katalog propozycje/.
D1. [P3] (17.12: po BZ1, pomyślimy później) Logowanie z e-mailem. Robimy PÓŹNIEJ. Pełny
    przepływ (a–j) i setup maili: niżej, sekcja „D1 — szczegóły”.
SKREŚLONE 17.12 (overkill, zamiast tego BK1) - D2. Historia zapisów w bazie: trigger kopiuje poprzednią wersję farmy do
    tabeli historii przy każdej zmianie (dziś są kopie co godzinę).
D3. -> przeniesione do BZ1 (backupy).
E1a. ZROBIONE 14.4.0 (SK1) - obrazek sklepu.
ZROBIONE 14.7.1 - E1c. Kundle 1–3 mają sprajt kundla przeskalowany i przyciemniony — każdy
    potrzebuje własnej grafiki (siwy stary kundel, mały chudy tchórzliwy,
    duży kudłaty agresor).
SKREŚLONE 17.12 - E2. Kura szabo od nowa (ma nowy portret i obrazek).
A3. SKREŚLONE 9.12 (zastąpione przez PA1 w 14.6.0) - Pasza: wrócić po tygodniu gry z nocą — jeśli dalej za drogo,
    zmniejszyć zużycie 1,5–2 razy (data/czas.json, pasza).
DOK. (13.8.0, niezrobione) DOKUMENTACJA_TECHNICZNA.md nadal liczy część
    wartości przez warstwę zgodności w tools/dane.py (dawne klucze
    „minuty gry”). Plan zakładał opisanie czas.json wprost, bez tej
    warstwy — do zrobienia przy następnym większym przeglądzie
    dokumentacji (razem z przepisaniem rozdziałów 6.1–6.6 na czas natury).

## D1 — szczegóły (logowanie)

    a) Wejście do gry: jeśli przeglądarka ma zapamiętaną sesję (token
       Supabase w localStorage) - gra loguje od razu, bez pytania.
    b) Jeśli nie: ekran "Załóż konto": nazwa gracza + hasło (min. 6) +
       e-mail OPCJONALNIE. Obok "Mam już konto - zaloguj" (nazwa + hasło)
       i "Zapomniałem hasła".
    c) Bez e-maila: gra wyraźnie ostrzega "bez e-maila nie odzyskasz
       hasła". Awaryjnie właściciel może zresetować hasło GitHub Action
       "Zresetuj hasło" (klucz serwisowy tylko w sekretach GitHuba).
    d) Z e-mailem: "Zapomniałem hasła" -> mail z LINKIEM -> ekran "Nowe
       hasło". Supabase: resetPasswordForEmail z redirectTo = adres gry,
       potem updateUser({password}) po zdarzeniu PASSWORD_RECOVERY. Adres
       gry dodać do Redirect URLs w ustawieniach Auth.
    e) WYMAGANE: własny serwer SMTP (np. darmowy Brevo/Resend). Domyślny
       mailer Supabase wysyła tylko do członków zespołu projektu.
       Potwierdzanie e-maila przy zakładaniu konta WYŁĄCZONE.
    f) Konto Supabase: e-mail logowania = prawdziwy e-mail, a bez e-maila
       sztuczny nazwa@kury.invalid. Nazwa gracza w tabeli profiles
       (unikalna, a-z 0-9 _, 3-20 znaków). Logowanie po nazwie: Edge
       Function zamienia nazwę na e-mail po stronie serwera.
    g) Baza: farms.owner_id = auth.uid(); RLS - swoją fermę czyta
       i zapisuje tylko właściciel. Kod fermy przestaje być hasłem.
    h) Migracja: gracz zakłada konto i raz podaje stary kod - funkcja
       w bazie przypisuje mu fermę, jeśli nikt jej nie przejął. Fermę
       130090 przejmuje kolega sam.
    i) Admin 000000: rola w app_metadata.
    j) Później opcjonalnie "Zaloguj przez Google".
    Odrzucone: konto anonimowe na start.
    SETUP MAILI (robi właściciel, PRZED D1; status: NIE ZROBIONE):
    1. Domena (ok. 10-60 zł/rok).  2. Darmowe konto Brevo.
    3. Brevo > Senders, Domains > rekordy DNS > Authenticate.
    4. Brevo > SMTP & API > Generate SMTP key (smtp-relay.brevo.com:587).
    5. Supabase > Authentication > SMTP Settings (klucza NIE wklejać na
       czat).  6. Dać znać Claude'owi: domena + "SMTP ustawiony".

## ETAP G — prezenty i uroki dla graczy (plan właściciela 29.11, po D1)

ZAMKNIĘTE 17.12 (= przelew od 14.1.0; limit dzienny -> BZ1 krok 3a) - G1. Prezent od gracza z WŁASNYCH pieniędzy, limit dzienny, nadawca po
    nazwie fermy. Do decyzji: limity, czy kury/jaja też.
ZAMKNIĘTE 17.12 (= klątwy od 14.2.0) - G2. Urok od gracza: płatny, cooldown nadawcy, ochrona celu. Do decyzji:
    anonimowo czy jawnie, czy jest "odczynianie".
PRZENIESIONE 17.12 do BZ1 krok 3a (SECURITY.md) - G3. Wymagane przed G1/G2: logowanie (D1) i funkcja po stronie serwera
    (RPC), która sprawdza nadawcę i pilnuje limitów.
ZROBIONE 15.2.0 (osobne wiersze zamiast tabeli) - G4. Kolejka rozkazów: osobna tabela "orders" zamiast jednego wiersza na
    rodzaj i fermę (dziś dwa prezenty przed wejściem -> dochodzi ostatni).
G5. (właściciel 1.12, 18:50) Filtr brzydkich słów - ODRZUCONE (dopisek
    Claude, właściciel go nie chciał). Unikalność nazw -> NZ1 (dziś).

## ODRZUCONE

- Kara za niecelne kliknięcie w lisa (telefon nie złapie dotyku).
- Zmniejszenie zużycia paszy 3+ razy bez nocy — patrz A3.

---------------------------------------------------------------------------

ZROBIONE 14.7.1 - WS1. [P2] (właściciel 9.12, 23:57) WÓZ STRAŻACKI ZASŁONIĘTY.
    Przy pożarze wóz bywa częściowo poza ekranem / zasłonięty (zrzut:
    inkubator poz. 10, wóz ucięty przy lewej krawędzi). Wóz ma ZAWSZE
    parkować na środku wybiegu dla kur, żeby był dobrze widoczny; strumień
    wody stamtąd do płonącego budynku. Wjazd z boku planszy jak teraz.

ZROBIONE 14.7.1 - OP2. [P2] (właściciel 10.12, 00:00) ODBUDOWA PO POŻARZE TAKŻE W NOCY.
    Wyjątek od zasady „budowy tylko za dnia”: „Odbuduj po pożarze”
    (budynek UGASZONY) wolno zacząć też w nocy. Budynek SPALONY („Zbuduj na
    nowo”) i zwykłe rozbudowy na kolejne poziomy - dalej tylko za dnia.
    (Game.upgrade_block_reason: pominąć regułę nocy, gdy ruin_of == "damaged".)

ZROBIONE 14.7.1 - OP3. [P2] (właściciel 10.12, 00:03) SZYBSZA ODBUDOWA UGASZONEGO BUDYNKU.
    „Odbuduj po pożarze” (budynek ugaszony): czas = czas budowy jego
    obecnego poziomu / 12 (teraz pełny czas). Cena bez zmian. Spalony
    („Zbuduj na nowo”) bez zmian. (FarmState.rebuild_entry, build_seconds.)

ZROBIONE 14.8.0 - SW1. (właściciel 10.12, 08:24) EVENT ŚWIĄTECZNY.
    Mikołaj saniami z 6 reniferami staje na środku wybiegu z paczką; po
    dotknięciu paczka wybucha, wypada 7 tajemniczych świecących jaj (złote
    gwiazdki), Mikołaj odlatuje. W inkubatorze 7 min zegara → 3 smoki
    (zielony, czerwony, złoty) i 4 różowe jednorożce z tęczowym rogiem.
    Admin: Święta tutaj / na fermę… / wszędzie. Stworzenia = ozdoba
    (decyzja właściciela 10.12): nie jedzą, nie niosą, nie chorują, lis ich
    nie bierze, nie zajmują kurnika, nie do sprzedania.

ZROBIONE 14.8.3 - SW2. [P2] (właściciel 10.12, 11:11) STWORZENIA ŚWIĄTECZNE - POPRAWKI.
    CZEKA NA OBRAZKI OD WŁAŚCICIELA (smoki zielony/czerwony/złoty, jednorożec)
    - po ich dostaniu wdrożyć całość naraz:
    1. Nowe obrazki właściciela zamiast rysunków z tools/gen_magic.py.
    2. Rozmiar: jednorożec ok. 3× większy od kury, smok jeszcze 3× większy
       od jednorożca (ok. 9× kura). Sprawdzić, czy mieszczą się na wybiegu.
    3. Sklep: stworzenia widoczne jak pies - nie do kupienia, z przyciskiem
       „Odeślij” (jak oddanie psa do schroniska; Tak / Anuluj).
    4. „Koniec eventów wszędzie” (i wyłączenie świąt): stworzenia odbiegają
       w prawo poza planszę i znikają z fermy (zmiana decyzji z 14.8.0, gdzie
       zostawały na zawsze). Do ustalenia przy wdrożeniu: czy też jaja na
       wybiegu / w inkubatorze znikają.
    5. (właściciel 10.12, 11:13) Paczka: tylko 3 jaja - 1 smok i 2 jednorożce
       (zamiast 3 smoków i 4 jednorożców). Jajo smoka czerwono-złote; jaja
       jednorożców różowe z mieniącą się poświatą w kolorach tęczy. Jeden
       smok (kolor wg obrazka właściciela).

ZROBIONE 14.8.4 - OB1. [P2] (właściciel 10.12, 13:57) NOWE OBRAZKI DO NASTĘPNEGO WYDANIA.
    Przygotowane na gałęzi `do-wydania` (NIE na main - nie wdrażać osobno):
    przy następnym wydaniu scalić `git merge origin/do-wydania` i sprawdzić
    w osiągnięciach / sklepie.
    - araukana: nowy portret kury (zastępuje stary) i portret koguta (nowy),
      assets/portraits/araukana_{kura,kogut}_portret.webp, 720x720.
    - serama: nowy portret kury (zastępuje stary) i portret koguta (nowy),
      assets/portraits/serama_{kura,kogut}_portret.webp, 720x720.
    Właściciel doda wkrótce kolejne obrazki - dopisywać tutaj i na tę gałąź.

ZROBIONE 14.8.4 - PLAN 14.8.4 - WDROŻENIE 10.12 (właściciel 14:20):
    1. OB1: portrety araukana, serama, feniks (kura + kogut) - gałąź do-wydania.
    2. Sebright złocista: 150 zł / sprzedaż 105 zł (było 5500 / 3850),
       wymagany kurnik poziom 2 (było 9).
    3. Niestabilny test dymny (rozbudowa inkubatora, chore kury) - dłuższe
       czekanie, żeby wdrożenie nie padało.
    4. Bot 24 h naprawiony małym kosztem (kupuje paszę, która mieści się
       w magazynie) - na gałęzi do-wydania; chodzi sam (~8 min), wyniki
       10.12 w docs/BOT_24H_14.8.txt. Bez zmian w grze.
    5. Wersja, notatka wydania, dokumentacja, test logiki i dymny, zrzuty.
    Poza planem: jaja po końcu świąt dalej znikają (bez zmian).

ZROBIONE 14.8.7 - PS1. [P2] (właściciel 11.12, 11:22) WILCZUR SŁABSZY OD KANGALA.
    Teraz owczarek niemiecki (wilczur) i kangal zagryzają lisa w 100%.
    Zmiana: owczarek zagryza_proc 75 (było 100), kangal bez zmian (100).
    Plik data/rozbudowy.json, lista „pies”, poziom 4. Do następnego wdrożenia.

ZROBIONE 14.9.0 - PV4. [P3] (właściciel 11.12, 15:28) PARUVEX STOI DŁUŻEJ.
    Po przyjeździe auto Paruvexu ma stać na miejscu i ładować padłe kurczaki
    co najmniej 5 min zegara (przy domyślnym tempie), żeby gracz je zauważył
    i nie przegapił; potem odjeżdża. Do ustalenia przy wdrożeniu: czy kury
    znikają od razu, czy stopniowo w trakcie ładowania (np. po jednej).

ZROBIONE 14.9.0 - OD1. [P2] (właściciel 11.12, 15:35) PRZYCISK ADMINA „ODBUDUJ PO POŻARZE”.
    Admin odbudowuje budynki po pożarze na fermie - także spalone do zera -
    do poziomu SPRZED pożaru. Przy pożarze zapisywać poprzedni poziom
    budynku (zostaje w pamięci także po spaleniu do poziomu 1). Gracz
    dostaje informację (okienko + dziennik), że budynek odbudowali
    wolontariusze. (14.8.7: rozkaz „naprawa” z "odbudowa": true już gasi
    i odbudowuje, ale poziom trzeba podać ręcznie - brak pamięci poziomu.)

ZROBIONE 14.9.0 - AD2. [P2] (właściciel 11.12, 15:35) PORZĄDEK W PANELU ADMINA.
    1. Zakładki (taby): LOKALNIE / INNA FERMA / GLOBALNIE.
    2. W każdej zakładce przyciski w kategoriach, od najważniejszych:
       prace administracyjne (przerwa techniczna itd.), eventy, ... -
       przejrzyście, bez mieszania.
    3. Dwa przyciski przerwy:
       - „Przerwa techniczna” jak teraz (zatrzymuje czas gry),
       - NOWY: blokada wejścia dla graczy BEZ zatrzymywania czasu (krótkie
         prace - czas leci dalej). Krótka nazwa do ustalenia, np.
         „Blokada wejścia”.

ZROBIONE 14.9.0 - LG1. [P2] (właściciel 13.12, 19:20) KOD FERMY BEZ WPISYWANIA PO ODŚWIEŻENIU.
    Teraz kod fermy trzeba wpisywać przy każdym wejściu, nawet po zwykłym
    przeładowaniu strony. Ma się zapamiętywać w przeglądarce (ciasteczko /
    pamięć strony): kod fermy + PIN pytane tylko na nowym urządzeniu albo
    po wyczyszczeniu danych przeglądania. Sprawdzić przy okazji, czemu
    obecne zapamiętywanie nie działa (np. Brave czyści dane). Powiązane
    z BZ1 (konta i bezpieczeństwo).

ZROBIONE 14.9.0 - JZ2. [P2] (kolega właściciela 13.12, 19:23) ZAMRAŻANIE PRZY ZBIERANIU JAJEK.
    Zgłoszenie: przy domyślnym trybie (zbieranie „ułatwione” - jedno
    dotknięcie zgarnia jajka w promieniu) i dużej liczbie jajek kliknięcie
    zamraża grę (przeglądarka).
    Przyczyna (sprawdzone w kodzie 13.12): każde zebrane jajko osobno woła
    Game.collect_egg_of_breed -> Events.resources_changed, czyli odświeżenie
    całego HUD i paneli PO KAŻDYM JAJKU; przy setkach jajek - setki
    odświeżeń w jednej klatce (przy pełnym magazynie dodatkowo dymek
    „magazyn pełny” na każde jajko).
    Naprawa (łatwa): zbieranie partią - jedno resources_changed i jeden
    dymek na całe dotknięcie (ground_egg._collect_around).
    Tryb „pojedynczo”: wg kopii z 12.12 używa go 0 ferm (domyślny 32,
    ułatwiony 5) - po naprawie USUNĄĆ opcję „Pojedyncze” z Opcji gracza
    (właściciel: jeśli nikt nie używa - wyrzucić). Przełącznik admina
    „Zbieranie jajek UŁATWIONE / RĘCZNE” do decyzji przy wdrożeniu.

ZROBIONE 14.9.0 - KG1. [P3] (właściciel 13.12, 19:30) OKIENKO „BRAKUJE KOGUTA” MAX 5 RAZY.
    Okienko „Brakuje koguta” (ALERT_NO_ROOSTER_*) pokazuje się każdemu
    graczowi najwyżej 5 razy w ogóle (licznik w zapisie fermy, nowe pole
    z wartością domyślną 0), potem już nie wyskakuje. Informacja w panelu
    rasy / kurnika (PANEL_NO_ROOSTER) zostaje.

ZROBIONE 14.9.0 - ZR1. [P2] (właściciel 13.12, 19:32) ZARAZA WOLNIEJSZA, RZADSZA MUTACJA.
    Problem: kury zarażają się za szybko (praktycznie od razu cała
    populacja rasy) i zaraza za często mutuje na inną rasę.
    Stan dziś (sprawdzone 13.12): kolejne zarażenie co czas.json
    choroba.zarazanie_co (48 min natury), ale dzielone przez współczynnik
    wielkości stada (rośnie wykładniczo powyżej 50 ptaków) i przez
    mutation_speedup^etap (x2 na każdą mutację), z dolnym limitem 48 s
    natury - w dużych stadach zarażenia lecą co kilkadziesiąt sekund.
    Mutacja: zawsze, gdy rasa ogniska wymrze (Simulation._mutate_outbreak).
    Zmiana (właściciel):
    1. Kolejne zarażenie: jedna kura, następna po 30-120 min zegara
       (losowo, przy domyślnym tempie, grupa choroba), potem następna itd.
       - nigdy cała populacja naraz.
    2. Mutacja na inną rasę tylko z szansą 1/3 (gdy rasa ogniska wymrze
       albo wyzdrowieje); inaczej ognisko się kończy (spokój jak teraz).
    3. Zarażają się tylko niezaszczepione (jak teraz).
    ZAAKCEPTOWANE 13.12, 19:33: wielkość stada dalej podnosi
    szansę WYBUCHU zarazy, ale już nie tempo zarażania; mutacja nie
    przyspiesza zarażania (mutation_speedup 1). Czasy w czas.json
    (np. zarazanie_min / zarazanie_max), balance.json mutation_chance 0.33.

ZROBIONE 14.9.0 - PZ2. [P2] (właściciel 13.12, 19:33) CZY PSY ZDYCHAJĄ NA CZAS - SPRAWDZONE.
    Sprawdzone 13.12 na kopiach fermy 666478: kangal kupiony 9.12, wylosowane
    życie 276,7 mln s natury = ok. 10,4 dnia zegara (kangal: 6-12 d) -
    zgodnie z danymi. Wiek rośnie też w tle (Simulation, grupa pies), ale
    zapis tej fermy stoi od 11.12 15:30 (ferma nieotwierana) - wiek dogoni
    przy wejściu. Przy obecnym tempie kangal padnie ok. 19-20.12 (licząc
    czas od kupna). ZAAKCEPTOWANE 13.12, 19:43 (P2): pokazać w panelu psa „wiek /
    zostało ok. X dni”, żeby było widać.

KW1. [P2] (właściciel 13.12, 19:43) KONKURSY PIĘKNOŚCI I WALKI KOGUTÓW.
    End-game / multiplayer: cechy ptaków (siła, uroda, odporność 1-10),
    dziedziczenie, selekcja, wiek ptaków, eventy sobota (walki) / niedziela
    (konkurs piękności). Analiza kodu i pełny plan: KONKURSY_WALKI.md
    (decyzje właściciela w sekcji 0).
    ZROBIONE 15.0.0 (14.12): etapy 1-4 - cechy, Stado, para rozpłodowa,
    jaja zapłodnione (1 jajo = 1 pisklę), dziedziczenie, odporność, starość.
    ZROBIONE 15.1.0 (17.12) - WSTĘPNY KONKURS: admin ogłasza (dzień 7 dni
    do przodu, godzina, kury/koguty, rasa) i odwołuje; okienko + wpis WAŻNY
    + złoty baner; zgłoszenie jednego ptaka z wpisowym (cena ptaka
    zaokrąglona w górę do pierwszej cyfry), ptak wyjeżdża z fermy; wyniki
    po 10 h (workflow konkurs-wyniki.yml co 10 min, ranking po urodzie,
    remis losowo); nagrody wg mnożników, medal w Osiągnięciach (zakładka
    Medale); odwołanie - ptak i wpisowe wracają.
    DALEJ (kolejne wydanie): tryb automatyczny (przełącznik, losowanie po
    grupach kurnika, ogłoszenie dzień po konkursie), Żuk, marsz wokół
    wybiegu, medalista na środku wybiegu przez tydzień z odpornością,
    fajerwerki.
    SPECYFIKACJA KONKURSU PIĘKNOŚCI (właściciel 13-16.12; szczegóły
    i decyzje: KONKURSY_WALKI.md):
    1. Kategorie i dni (tryb automatyczny): KURY - środa, KOGUTY -
       niedziela. Zgłoszenia 10:00-20:00 (czas polski), wyniki 20:00.
    2. Rasa losowana ze wszystkich ras PO KOLEI GRUPAMI KURNIKA, bez
       powtórek: najpierw rasy z najniższego wymaganego kurnika, potem
       z wyższego itd.; po wszystkich - od nowa. Gra pamięta (na serwerze)
       wylosowane. Osobna kolejka dla kur i kogutów. Zgłosić można tylko
       ptaka wylosowanej rasy i kategorii.
    3. Ogłoszenie: rasa na następny konkurs ogłaszana rano dzień po
       konkursie - czwartek rano (kury), poniedziałek rano (koguty).
       Gracze dostają OKIENKO z ogłoszeniem (rasa, kategoria, dzień,
       godziny, wpisowe, nagrody) i wpis WAŻNY w dzienniku; do konkursu
       baner z rasą w grze.
    4. Zgłoszenie: wpisowe = cena zgłaszanego ptaka zaokrąglona W GÓRĘ do
       pierwszej cyfry (właściciel 16.12: 2351 zł → 3000 zł); przyjeżdża niebieski Żuk, ptak dumnie wsiada, ptaka nie ma
       na fermie do wyników.
    5. Wyniki zawsze 10 h po początku konkursu: ranking po urodzie, remis -
       losuje jury. NAGRODY (właściciel 16.12): mnożnik ceny ptaka
       wylosowanej rasy, x5 względem propozycji z 15.12:
         kury:    złoto 250 x cena kury, srebro 100 x, brąz 40 x
         koguty:  złoto 100 x cena koguta, srebro 40 x, brąz 16 x
       (kogut kosztuje 2,5 x kura, więc nagrody w obu kategoriach są
       RÓWNE). Najwyższa: Ayam Cemani złoto = 1 000 000 zł.
       Ptaki bez nagrody wracają Żukiem i maszerują wokół wybiegu.
    6. Medalista (złoto / srebro / brąz) staje na środku wybiegu z medalem,
       stroszy ogon, rozkłada skrzydła w kręgu złotego światła;
       fajerwerki do północy. Zostaje tam CAŁY TYDZIEŃ - do rana dnia
       następnego konkursu tej samej kategorii - i przez ten tydzień jest
       ODPORNY na zarazę i lisa. Potem wraca do stada.
    7. Medal zostaje NA ZAWSZE w OSIĄGNIĘCIACH - nowa zakładka „Medale”:
       data, kategoria, rasa, numer ptaka, miejsce, nagroda.
    8. Panel admina → Globalnie:
       * „Konkursy automatycznie: WŁ. / WYŁ.” - DOMYŚLNIE WYŁ. (na
         początku admin sam ogłasza konkursy).
       * „Ogłoś konkurs” (działa zawsze): z list DZIEŃ (7 dni do przodu),
         GODZINA POCZĄTKU, KATEGORIA (kura / kogut), RASA; Tak / Anuluj.
         Wyniki 10 h po początku. Gracze: to samo okienko, wpis WAŻNY,
         baner.
       * Wyłączenie automatu NIE odwołuje ogłoszonych konkursów.
       * „Odwołaj konkursy” (Tak / Anuluj): odwołuje WSZYSTKIE zaplanowane;
         okienko i wpis WAŻNY dla graczy; zgłoszone ptaki wracają, wpisowe
         wraca w całości. Automat losuje dalej wg harmonogramu.
    Walki kogutów - później.

ZROBIONE 14.9.0 - PG1. [P3] (właściciel 13.12, 19:43) PODRĘCZNIK GRACZA W GRZE.
    W Opcjach przycisk „Podręcznik gracza” - otwiera ładnie sformatowany
    podręcznik na cały ekran, z X do zamknięcia, przewijany, wygodny do
    czytania na telefonie. Treść z aktualnego podręcznika (tools/
    gen_podrecznik.py) - przed wdrożeniem sprawdzić, że opisuje obecną grę
    (pożar, święta, psy, pasza, Paruvex, stworzenia...).

ZROBIONE 14.9.0 - DK1. [P3] (właściciel 13.12, 19:43) AKTUALIZACJA CAŁEJ DOKUMENTACJI.
    Dokumentacja techniczna i wszystkie inne dokumenty (PROJECT_STATE,
    PODRECZNIK_ADMINA, podręcznik gracza, opisy w danych, README, POMYSLY)
    zgodne z obecnym stanem gry; wyczyścić nieaktualne fragmenty.

## SKRZYNKA (nowe zgłoszenia — dopisuj tutaj)

PRZEGLĄD 17.12 (12:46) - co z tej skrzynki jeszcze wisi:
- POMYŁKA w przeglądzie: opcja „pojedyncze” zbieranie jaj została usunięta
  już w 14.9.0 (JZ2; przycisk i przełącznik admina ukryte).
- Do decyzji właściciela: rzeź (100% stada) też przy psie?; ceny kur
  rzadkich ras - podnieść?; propozycje 4.12 (ochrona nowej fermy 3 dni,
  zadania z nagrodami na start, lis/koszty rosnące z fermą).
- Do sprawdzenia przez właściciela na telefonie (stare, pewnie
  nieaktualne): łopata na małym ekranie, polskie litery w „Nazwij fermę”,
  pasza w nocy, „Wyślij na wszystkie fermy”, tylny płot na poziomie 4.
- Wchłonięte: łup lisa / ekonomia -> SIM1; wiersze rozkazów w kopiach -> BZ1.

- (13.8.0) Łopata stoi w lewym dolnym rogu nad krzakami — na małym
  telefonie sprawdzić, czy nie zasłania magazynu.
- (13.8.1) Przycisk „Wyślij na wszystkie fermy”: sprawdzić na prawdziwej
  bazie (gracze w grze ≤ 15 s, nieaktywni przy wejściu). Jeśli przy wysyłce
  pojawi się komunikat z „HTTP …” — podać jego treść.
- (13.8.0) Stałe godziny dnia: dzień musi obejmować południe (od ≤ 12,
  do ≥ 13), bo „noc” liczy się od południa do południa (lis raz na noc).
- (13.6.0) Pole "Nazwij fermę" to zwykłe pole tekstowe Godota - na
  telefonie sprawdzić klawiaturę systemową i polskie litery.
- (13.0.6) Właściciel zgłosił, że kury jedzą paszę w nocy. Kod tego nie
  robi. Jeśli dalej widać spadek paszy w nocy: zrzut ekranu + godzina +
  numer wersji z gry.
- (13.0.6) Wiersze lis_/zaraza_/prezent_/naprawa_<kod> w tabeli saves
  trafiają też do kopii - przy G4 przenieść rozkazy do osobnej tabeli.
- (13.0.4) Lup lisa 30-100% stada jest bardzo ciężki dla ekonomii -
  puścić bota i zobaczyć, czy gracz bez psa/płotu nie bankrutuje za
  szybko (od 13.8.0 łagodzi to dopłata ARiMR).
- (13.0.4) Rzeź (100% stada, 5% wejść) w dzień nadal tylko na fermie BEZ
  psa - potwierdzić z właścicielem, czy ma być też przy psie.
- (13.0.2) Ceny KUR rzadkich ras bez zmian - do decyzji, czy podnieść.
- (13.0.2) Tylny płot na poziomie 4 zasłania doły kurnika i inkubatora -
  jeśli będzie razić, obniżyć tylny płot albo przesunąć budynki.
- (12.12, od kolegi) Zbieranie jajek po sztuce: sprawdzić, ilu graczy ma
  to włączone. Jeśli nikt albo prawie nikt — usunąć opcję. Powód: gdy jest
  wyłączona (domyślnie) i jajek jest dużo, kliknięcie robi freeze
  (przynajmniej w przeglądarce).

ZROBIONE 15.0.3 - ST1. [P1] (właściciel 14.12, 11:24-11:28) Stado czytelne:
    para na zielonej karcie, ulubione z dużą złotą gwiazdką i na górze listy,
    zajęte miejsce w parze - komunikat „najpierw wyjmij”, przycisk Stado na
    górze kurnika, bez zapowiedzi konkursów w „Co nowego” i podręczniku.
ZROBIONE 15.0.2 - SB1. [P2] (właściciel 14.12, 11:08) jajo sebright rynkowe:
    8 zł (było 20 zł).

ZROBIONE 15.0.4 - RB1. [P2] (właściciel 14.12, 14:37) PRZERWIJ ROZBUDOWĘ BUDYNKU.
    Po co: gracz zaczął rozbudowę (np. inkubatora na 2 dni), w tym czasie
    budynek nie działa (nie włoży jaj), a gracz zmienia zdanie.
    Jak ma działać:
    - W panelu budynku w trakcie rozbudowy (kurnik, magazyn, inkubator -
      wszędzie, gdzie jest pasek „trwa rozbudowa”) jest przycisk
      „Przerwij rozbudowę”.
    - Dotknięcie pyta: „Przerwać rozbudowę <nazwa>? Odzyskasz <kwota> zł,
      budynek zostaje na poziomie <N>.” - Tak / Anuluj.
    - Tak: rozbudowa znika, gracz dostaje z powrotem CAŁĄ zapłaconą kwotę,
      budynek zostaje na obecnym poziomie i od razu działa jak przed
      rozbudową. Wpis w dzienniku: „Przerwano rozbudowę <nazwa>, zwrot X zł”.
    - Zwracamy kwotę faktycznie zapłaconą (zapamiętana przy starcie
      rozbudowy), nie obecną cenę - gdyby admin w międzyczasie zmienił ceny.
      Stare rozbudowy (zaczęte przed tą wersją, bez zapamiętanej kwoty):
      zwrot według obecnej ceny tego poziomu.
    - Nie dotyczy odbudowy po pożarze (tam budynek i tak nie działa) -
      tam przycisku nie ma.
    - Czy można przerwać na sekundę przed końcem: tak, zawsze pełny zwrot.
    Dla admina: wpis w PODRECZNIK_ADMINA.md; test logiki (zwrot, poziom,
    budynek działa) i test interfejsu (przycisk, Tak / Anuluj).

ZROBIONE 15.0.4 - KL1. [P3] (właściciel 14.12, 14:37) KALKULATOR ZAROBKU W OKNIE TEMPA
    (włączany i wyłączany w panelu admina).
    Po co: admin zmienia tempo (znoszenie jaj, wysiadywanie, paszę...)
    i chce zobaczyć skutek dla zarobków, ZANIM wyśle zmiany na wszystkie
    fermy.
    Jak ma działać:
    - Panel admina → Globalnie → Przełączniki: „Kalkulator zarobku”
      WŁ./WYŁ. Wyłączony = okno tempa wygląda jak dziś.
    - Włączony: w oknie „Tempo gry” pod ustawieniami jest ramka
      „Szacunkowy zarobek” liczona na żywo przy każdej zmianie suwaka,
      dla 3 wzorcowych ferm:
        mała    - 20 leghornów + kogut, kurnik 1, magazyn 1, inkubator 1
        średnia - 60 kur 3 ras (marans, araukana, brahma) + pary,
                  kurnik 4, magazyn 4, inkubator 4
        duża    - 200 kur 5 ras z wyższych kurników + pary, poziomy 8
      Dla każdej: zarobek na godzinę ZEGARA i na dobę - osobno jaja,
      pisklęta (sprzedaż dorosłych ptaków z pary), koszt paszy i wynik
      na czysto. Obok: ta sama liczba przy OBECNYCH ustawieniach i różnica
      w % (np. „jaja: 120 zł/h → 150 zł/h, +25%”).
    - Liczy to sama gra wzorem (od razu, bez symulacji i bez serwera), bez
      wpływu na prawdziwe fermy. Bez lisa, zarazy, starości i limitu skupu
      - do porównywania ustawień.
    - Działa tylko u admina; gracze niczego nie widzą.

ZROBIONE 15.0.4 - SK1. [P3] (właściciel 14.12, 14:37) OGRANICZONY SKUP JAJ
    (włączany i wyłączany w panelu admina).
    Po co: hamulec zarobku bez ruszania cen - cena jajka zostaje rynkowa,
    ale skup nie bierze nieskończenie wielu jaj dziennie, jak prawdziwy
    odbiorca.
    Jak ma działać:
    - Panel admina → Globalnie → Przełączniki: „Ograniczony skup” WŁ./WYŁ.
      Wyłączony = jak dziś (każda ilość po pełnej cenie).
    - Włączony: każda ferma ma dzienny limit sprzedaży jaj po PEŁNEJ
      cenie (liczba sztuk na dobę zegara, liczona od północy czasu
      polskiego). Limit rośnie z poziomem magazynu (np. magazyn 1 - 300
      szt., magazyn 10 - 5000 szt.; dokładne liczby w balance.json, do
      ustalenia z właścicielem).
    - Po przekroczeniu limitu skup dalej kupuje, ale za ułamek ceny
      (np. 30%, ustawiane w balance.json) - jaja „na przemiał”. Nic nie
      przepada i gracz zawsze może sprzedać.
    - Gracz widzi to w sklepie / magazynie przy przycisku sprzedaży:
      „Dziś skup przyjmie jeszcze 120 jaj po pełnej cenie, reszta po 30%”.
      Przy sprzedaży ponad limit przycisk pokazuje dwie kwoty (część po
      pełnej, część po obniżonej cenie).
    - Dotyczy tylko jaj na sprzedaż (nie kur, nie jaj zapłodnionych).
    - Limit i ułamek ceny admin zmienia bez nowej wersji gry (ustawienia
      z panelu admina, jak tempo), wysyłane na wszystkie fermy.
    - Wpis w podręczniku gracza i w „Co nowego” przy wdrożeniu.

ZROBIONE 15.0.4 - OS1. [P2] (właściciel 14.12, 14:45) OCHRONA PARY I ULUBIONYCH PRZED SPRZEDAŻĄ.
    Po co: gracz szybko klikający „Sprzedaj” nie może przez pomyłkę
    sprzedać ptaka, którego oznaczył jako ulubionego albo włożył do pary.
    Stan dziś (15.0.3): sprzedaż w sklepie już pomija parę i ulubione
    i pokazuje tylko mały dymek; na karcie w Stadzie można sprzedać
    każdego ptaka (z pytaniem Tak / Anuluj).
    Jak ma działać:
    - Ptak w parze rozpłodowej LUB ulubiony (albo jedno i drugie) jest
      ZABLOKOWANY do sprzedaży - wszędzie: sklep (kura / kogut), sprzedaż
      części stada, karta w Stadzie.
    - Sklep: lista bez zmian. „Sprzedaj” sprzedaje najsłabsze
      niezablokowane ptaki. Gdy zostały już tylko zablokowane, nic się nie
      sprzedaje i wyskakuje OKIENKO (nie dymek), zamykane „Rozumiem”/X:
        „Nie sprzedano: kura #67 jest w parze rozpłodowej.
         Żeby ją sprzedać, wyjmij ją z pary (Kurnik → Stado).”
      Odpowiednio: „…jest ulubiona. Żeby ją sprzedać, usuń gwiazdkę
      (Kurnik → Stado).” / „…jest w parze i ulubiona. Żeby ją sprzedać,
      wyjmij ją z pary i usuń gwiazdkę (Kurnik → Stado).” Przy kilku
      zablokowanych ptakach - jedno okienko z krótką listą.
    - Stado: na karcie zablokowanego ptaka przycisk „Sprzedaj” jest
      wyszarzony z dopiskiem „w parze” / „ulubiony”; dotknięcie pokazuje
      to samo okienko z wyjaśnieniem.
    - Odblokowanie dopiero, gdy ptak NIE jest ani w parze, ani ulubiony.
    - Chore ptaki: zablokowane tak samo (właściciel 14.12, 14:48: chory
      może wyzdrowieć, 0-30% szansy - gracz sam decyduje, czy odblokować
      i oddać do McDonalda, czy czekać ryzykując zarażenie innych).
    - Testy: logika (sklep i Stado nie sprzedają zablokowanych, po zdjęciu
      ochrony - sprzedają) i interfejs (okienko, wyszarzony przycisk).

ZROBIONE 15.0.5 - ZY1. [P3] (właściciel 14.12, 15:39-15:40) DŁUGOŚĆ ŻYCIA PTAKÓW W PANELU ADMINA.
    - Panel admina → Globalnie → Ustawienia gry: „Najdłuższe życie ptaka”
      w DNIACH zegara, krok 1 dzień (- / +, np. 20, 21, 30, 40).
    - Najkrótsze życie proporcjonalnie: min = 70% max (dziś 21-30 dni;
      40 → 28, 20 → 14; zaokrąglone do pełnych dni).
    - Zmiana idzie na wszystkie fermy. Domyślnie 30.
    - Dotyczy TYLKO NOWYCH ptaków - żyjące zachowują wylosowane życie.
    - Niezależne od grupy tempa „Starzenie” w oknie tempa.

ZROBIONE 15.0.5 - JZ3. [P3] (właściciel 14.12, 19:40) ZNAK JAJA ZAPŁODNIONEGO - PLEMNIK.
    - Jajo zapłodnione na wybiegu zamiast złotej gwiazdki obok ma W ŚRODKU
      skorupki mały obrazek plemnika (główka + ogonek), kontrastowy
      (ciemny z jasnym obrysem), widoczny na jasnych i ciemnych jajach.
    - Teksty (panele, „Co nowego”, podręcznik): „ze znakiem plemnika”.
    - Złota gwiazdka zostaje TYLKO dla ulubionych ptaków w Stadzie.

ZROBIONE 15.0.5 - SO1. [P2] (właściciel 15.12, 09:57-10:11) SORTOWANIE W STADZIE PO WSZYSTKICH CECHACH.
    - Najpierw wybrana cecha (malejąco), przy remisie kolejne cechy
      w stałej kolejności URODA → SIŁA → ODPORNOŚĆ (bez wybranej):
        Uroda:      uroda, siła, odporność
        Siła:       siła, uroda, odporność
        Odporność:  odporność, uroda, siła
        Wiek:       NAJMŁODSZE na górze, potem uroda, siła, odporność
      Pełny remis - po numerze ptaka.
    - Przy zaznaczonym sortowaniu ulubione i para NIE są przypięte na
      górze (kolory - zielona karta pary, złota gwiazdka - zostają).
    - Zaznaczony przycisk sortowania można ODZNACZYĆ (drugie dotknięcie).
      Bez sortowania: najpierw ULUBIONE, potem reszta; w grupach uroda →
      siła → odporność, na końcu numer.
    - Po otwarciu Stada: sortowanie po URODZIE zaznaczone (jak dziś).
    - Test: kolejność z remisami w każdej opcji i bez sortowania.

ZROBIONE 15.0.5 - JZ4. [P2] (właściciel 15.12, 10:11-10:20) BŁĄD: NIE DA SIĘ ZEBRAĆ JAJ ZAPŁODNIONYCH.
    Objaw: zwykłe jaja się zbierają, zapłodnione zostają na wybiegu.
    Przyczyna: limit 60 jaj zapłodnionych NA RASĘ (traits.fert_max_per_breed,
    dodany w 15.0.0 bez zgody właściciela) i przerywanie zbierania na
    pierwszym jajku, którego nie da się zebrać.
    Jak ma działać: JEDEN limit - pojemność magazynu jaj, wspólna dla
    wszystkich jaj. Jest miejsce = zbieram KAŻDE jajo (zwykłe i zapłodnione,
    każdej rasy); zapłodnione wliczają się do pojemności. Limit na rasę -
    USUNĄĆ. Jedno niezebrane jajko nie blokuje pozostałych.
    Test: wybieg z jajami zwykłymi i zapłodnionymi - zbierają się
    wszystkie, dopóki jest miejsce; przy pełnym magazynie zostają wszystkie.
