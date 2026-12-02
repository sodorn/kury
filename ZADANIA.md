# ZADANIA — kolejka

Tylko to, co zatwierdzone albo następne w kolejce. Pomysły bez decyzji:
`POMYSLY.md`. Co już zrobione: `release_notes/` i historia git.

Zasady:
- WSZYSTKO, co nie jest jeszcze zrobione (zadania, uwagi, błędy, decyzje do
  podjęcia), trafia tu albo do POMYSLY.md od razu — żeby nic nie zginęło.
- Najpierw planujemy, potem wdrażamy całym etapem.
- Nowe zgłoszenia trafiają do „SKRZYNKI” na dole; przy przeglądzie
  przenosimy je do kolejki, do POMYSLY.md albo odrzucamy (z powodem).

Stan na 30.11.2026: wersja 14.0.0 (GR1 nowe grafiki kur i konwencja nazw,
PL1 płot 10 poziomów z budową, NF1 nowa ferma z własnym kodem, T2 tempo
w Opcjach, I1 jaja każdej rasy, zapis w formacie 9); wcześniej 13.8.2
(hotfix lisa, tempo grup ×10), 13.8.1, 13.8.0. Szczegóły: release_notes/.

## PLAN NA 1.12 WIECZÓR (OSTATECZNY 19:03) - ZROBIONE w 14.2.0 (1.12, ok. 21:30)

Zrobione wszystko z listy 1-18 (w tym GO1, A12b, K1). Niżej plan dla historii.

JEDNO WDROŻENIE: wersja 14.2.0 (decyzja właściciela 19:03 - bez osobnej
wersji dla każdej rzeczy). Praca na gałęzi roboczej, na main jeden push
na koniec (push na main = automatyczne wdrożenie). Przed pushem: testy
logiki (z serwerem i bez), test dymny ze zrzutami. Po: sprawdzenie
gh-pages, gałąź v14.2.0-..., release notes, PROJECT_STATE.

Kolejność pracy (P1 najpierw; jeśli czas się skończy, to co za kreską
przechodzi na następny wieczór):
0. PK1 (P1, błąd) „Wyślij paszę” w kg, nie w zł.
0b. XZ1 (P1) czerwony „X” w prawym górnym rogu KAŻDEGO okienka.
1. WK1 po wczytaniu fermy z kodu zamknąć wszystkie okienka.
2. GS1 tryb „według słońca” = godziny wyszarzone.
3. TX1 napisy „w Opcjach” -> „w Panelu admina”.
4. PA1 panel admina: LOKALNIE / INNA FERMA / GLOBALNIE, wybór fermy
   z listy wszędzie; PT1 tytuł przelewu admina.
5. LS1 sprawdzić lisa przy płocie, naprawić, jeśli źle losuje.
6. PS1 psy w sklepie, nowy pies co drugi poziom kurnika (1-2, 3-4, 5-6,
   7-8, 9-10), portrety psów, „Oddaj psa do schroniska”.
7. NZ1 unikalne nazwy ferm.
7b. OS1 statystyki ras i psów w panelu osiągnięć (czas zegara wg tempa),
    obecny pies opisany.
8. TG1 suwaki tempa w czasie zegara (najpierw odczyt AKTUALNYCH ustawień
   admina z bazy = domyślne), przycisk „Domyślne”.
9. BB1 (P1) czasy budowy 10 min ... 24 h (najwyższy kilka razy dłużej
   niż wylęg + dorastanie kury), płot połowa (załatwia PL1b).
10. SZ1 spokój po zarazie 1 dzień.
11. C3 DZIENNIK FERMY w ograniczonym zakresie (właściciel 19:03: DZIŚ,
    pomoże w weryfikacji) - najważniejsze zdarzenia z godziną, 7 dni.
12. A13 Paruvex.
13. ZW1 zwłoki leżące dobę = zaraza, suwak.
14. KL1 przełączniki klątw.
15. PN1 PIN fermy (wersja w grze).
----- jeśli starczy czasu -----
16. GO1 dopłaty ARiMR 10 zł/kura, pomoc interwencyjna, game over.
17. A12b dzień / noc / lis / zaraza na WSZYSTKIE fermy.
18. K1 krzaki.

Następny wieczór: SIM1 symulacje balansu, P2/P3 obrazki, reszta C3.

## PLAN NA 30.11 WIECZÓR (zaakceptowany przez właściciela 20:26)

Kolejność (ustalona 20:59, uzupełniona 22:43):
- ZROBIONE w 14.0.0: GR1, PL1, NF1, T2, I1.
- Z4 - odpuszczone decyzją właściciela (21:41), monitorujemy.
- Pakiet 2 (14.1): K1 krzaki; GO1 game over + przełącznik dopłaty ARiMR;
  A12 panel admina - ZROBIONE w 14.1.2 (bez dzień/noc/lis/zaraza na
  WSZYSTKICH fermach - patrz A12b); C3 dziennik fermy
  - NA KONIEC (przynajmniej ograniczony).

## NASTĘPNE (zatwierdzone)

!!! PRIORYTET
Skala priorytetów (właściciel 1.12, 15:41): P1 najważniejsze ... P4 najmniej.

DZ2. [P2] (właściciel 2.12, 08:10) BŁĄD UI: OKNO „DZIENNIK FERMY” UCIĘTE Z PRAWEJ.
    Tekst wpisów, nagłówek i przyciski „Pokaż tylko ważne” / „Zamknij”
    wychodzą poza ekran. Okno ma się mieścić w szerokości telefonu.

IK1. [P2] (właściciel 2.12, 08:10) ŁOPATA I JANUSZEX NA WYBIEG.
    Ikony łopaty i januszexu (ciężarówka przelewów) są za nisko -
    przenieść do środka wybiegu, w lewy dolny róg, za płot (wewnątrz
    ogrodzenia).

IK2. [P2] (właściciel 2.12, 08:10) BŁĄD GRAFIKI: JANUSZEX NAD POPUPEM.
    Ikona januszexu rysuje się nad otwartym okienkiem (np. Magazyn - wisi
    na przycisku „Wyślij paszę”). Okienka muszą przykrywać wszystkie
    ikony sceny.

LK1. [P2] (właściciel 2.12, 08:10) BŁĄD: FAŁSZYWY KOMUNIKAT „LIS WYSŁANY NA FERMĘ …”.
    Nikt nie wysyła lisa. Przyczyna (wstępnie): Game._on_order_sent()
    ma domyślny klucz HINT_ADMIN_FOX_SENT, a rozkaz "pin" (ustawienie /
    usunięcie / reset PIN-u przez Cloud.send_order) nie ma swojego case'a
    w match - po udanym zapisie PIN-u pokazuje się tekst o lisie. Lis się
    nie pojawia. Poprawka: rozkaz "pin" bez tego komunikatu (HINT_PIN_SET /
    HINT_PIN_REMOVED już jest), klucz lisa tylko dla "lis"; dodać test.

ZROBIONE 14.3.0 - DZ1. [P1] (właściciel 2.12, 03:30) DZIENNIK BEZ SPAMU - handel w paczkach
    co 5 min, wpisy ważne / drobne, filtr „tylko ważne”, przy limicie
    znikają drobne. Do obserwacji: czy 5 min to dobry odstęp.

ZROBIONE 14.3.0 - WD1. [P2] (właściciel 2.12, 03:14) WIADOMOŚĆ OD ADMINA DO FERMY / DO WSZYSTKICH FERM.
    - Panel admina, sekcja INNA FERMA: przycisk „Wyślij wiadomość na fermę”
      (wybór fermy z listy jak przy innych akcjach, pole tekstu, Tak/Anuluj).
    - Sekcja GLOBALNIE: „Wyślij wiadomość globalnie” - do wszystkich ferm,
      bez wyjątków.
    - Do ustalenia przy wdrożeniu: jak gracz ją widzi (okienko po wejściu /
      w grze, z X), czy trafia do dziennika fermy, czy globalna dociera też
      do ferm wczytanych później (jak akcje globalne - limit wieku).

ZROBIONE 14.3.0 - PS2. [P1] (właściciel 2.12, 03:14) PIES W POGONI = LIS NIE ZABIJA.
    Gdy pies usłyszał lisa, ruszył i nie stchórzył - lis w tym czasie nie
    zabija kur. Ocena (z symulacji 14.2.7): przy L3-L5 strata spada do
    ok. 1 kury na wizytę (pierwsza ofiara przy wejściu) w każdym stadzie -
    znika różnica między L3, owczarkiem i kangalem. Propozycja: pies
    potrzebuje czasu na dobiegnięcie (np. L1 20 s ... L5 2 s), dopiero
    potem lis przestaje zabijać; limity strat z 14.2.7 zostają.
    - (03:19) Właściciel: dobieg L1 10 s, L2 ok. 8 s, L3 6 s, owczarek 3 s,
      kangal 1 s. Symulacja (dzień, bez płotu, 400 wizyt, średnio/max kur):
      stado 10:  14.2.7  L1 4,6 L2 3,8 L3 1,9 L4 1,0 L5 1,0
                 dobieg  L1 3,7 L2 3,1 L3 1,4 L4 1,0 L5 1,0
      stado 30:  14.2.7  L1 13,7 L2 10,7 L3 4,0 L4 1,7 L5 1,0
                 dobieg  L1 9,6 L2 7,8 L3 2,2 L4 1,3 L5 1,0
      stado 100: 14.2.7  L1 37,7 L2 26,4 L3 7,6 L4 3,5 L5 1,4
                 dobieg  L1 31,3 L2 22,9 L3 5,8 L4 3,0 L5 1,4
      Bez psa: 5,7 / 17 / 57. Bez limitów 14.2.7 dobieg daje prawie to
      samo (L3 max 12, L4 max 6 przy 100 kurach). Średnie L1/L2 to głównie
      wizyty, gdy kundel nie usłyszał / stchórzył.

ZROBIONE 14.2.0 - PL1b. [P1] (właściciel 1.12, 18:07) PŁOT 10 POZIOMÓW - właściciel nie
    widzi tej zmiany. Wg kodu weszła w 14.0.0 (rozbudowy.json plot 0-9,
    fence_front_0..9 / fence_side_0..9, budowa = połowa kurnika, migracja
    zapisu 8 -> 9). Sprawdzić na żywo na fermie 666478 (bez zmian w niej):
    czy panel płotu pokazuje 10 poziomów z nazwami i cenami, czy każdy
    poziom WYGLĄDA INACZEJ na fermie, czy budowa trwa i jest widoczna.
    Uwaga: budowa liczy się czasem natury - przy tempie x384 „2 h” to ok.
    20 s zegara, więc może być niezauważalna. Wszystko, czego brakuje
    albo nie widać - naprawić w 14.1.3.
    - (18:07) Właściciel: na nowej fermie płot 2. poziomu zbudował się
      NATYCHMIAST. Przyczyna w kodzie: budowa (płot, kurnik, magazyn,
      inkubator) liczy się czasem natury / (tempo gry x grupa „budowy”).
      Przy x384 „2 h” natury = ok. 19 s zegara, „24 h” = ok. 4 min - więc
      wszystko buduje się prawie od razu. Do decyzji właściciela: czasy
      budowy w ZEGARZE (np. minimum zegarowe jak u lisa) - jakie.

ZROBIONE 14.2.0 - TG1. [P1] (właściciel 1.12, 18:19) REGULATORY TEMPA W PRAWDZIWYM CZASIE
    zamiast mnożników (ZASTĘPUJE TM1 - skala x1 / 0,5 / 0,25 odpada).
    - Tempo całej gry zostaje mnożnikiem (x384 = czas leci 384 razy
      szybciej niż w naturze).
    - Każda grupa pokazuje i ustawia się w CZASIE ZEGARA (min / h / dni),
      np. „Lis losuje co: 20 min”, „Znoszenie jaj (leghorn): co 11 min”,
      „Wysiadywanie: 1 h 40 min”, „Dorastanie pisklęcia: ...”, „Pasza -
      głód po: ...”, „Psucie jaj w magazynie: ...”, „Zaraza losuje co:
      ...”, „Budowa kurnika poz. 1: 10 min” (BB1), „Życie psa: ...”,
      „Zwłoki -> zaraza po: 1 doba” (ZW1).
    - Grupa ma wiele wartości (rasy, poziomy budynków)? Pokazujemy JEDNĄ
      wartość wzorcową (podpisaną, np. leghorn, kurnik poz. 1); zmiana jej
      przelicza proporcjonalnie całą grupę.
    - DOMYŚLNE = to, co jest TERAZ (odczyt aktualnych ustawień admina z
      bazy przy wdrożeniu, przeliczone na czas zegara). Czasy w grze w dniu
      wdrożenia się nie zmieniają.
    - Zmiana tempa całej gry dalej działa na wszystko: okienko od razu
      pokazuje nowe czasy zegara w grupach (główne tempo wpływa na
      wszystko, grupy niezależnie na swój element).
    - Przyciski: krok dopasowany do skali (np. +/- 1 min do 1 h, +/- 10 min
      do 1 dnia, +/- 1 h wyżej) albo x2 / ÷2; obok przycisk „Domyślne”.
      Wyświetlać czytelnie: „12 min”, „2 h 30 min”, „1 d 4 h”.
    - W środku dalej mnożnik (Czas.factor) - zmienia się tylko okienko,
      zapis i historia ustawień zgodne. Twarde minimum lisa (20 min)
      i spokój po zarazie (SZ1) pokazać tak, jak naprawdę działają.
    - Wykonalne: tak (opinia Claude 18:19).

ZROBIONE 14.2.0 - PA1. [P1?] (właściciel 1.12, 18:23) PANEL ADMINA - TRZY KATEGORIE:
    - LOKALNIE (zielone) = tylko ferma admina: +1000 zł, Przywołaj lisa,
      Wywołaj zarazę, Zabij psa, Dzień / Noc / Dzień-noc auto.
    - INNA FERMA (nowa kategoria pod LOKALNIE, osobny kolor) = jedna
      wskazana ferma. Krótkie nazwy, z których od razu widać, że to cudza
      ferma, np. „Lis na fermę…”, „Zaraza na fermę…”, „Przelew na fermę…”,
      „Urok na fermę…” (+ PT1 tytuł przelewu).
    - GLOBALNIE (złote) - bez zmian (+ A12b).
    - WYBÓR FERMY Z LISTY wszędzie, gdzie admin robi coś na innej fermie
      (lis, zaraza, przelew, urok) - jak w „Wyślij przelew” / „Rzuć urok”
      (_pick_farm). Koniec z wpisywaniem kodu (_ask_farm) w tych akcjach.

ZROBIONE 14.2.0 - PN1. (właściciel 1.12, 18:26) KOD PIN FERMY.
    - Opcje -> „Zabezpiecz kodem PIN”: gracz wpisuje 4 cyfry (dwa razy),
      OK. Bez PIN-u ferma otwarta jak dziś.
    - Wczytanie fermy z kodem na innym urządzeniu (albo po wyczyszczeniu
      przeglądarki) = trzeba podać PIN; zły PIN = nie wchodzi. Urządzenie,
      na którym PIN podano poprawnie, pamięta go (bez pytania co chwilę).
    - Opcje: „Zmień PIN” / „Usuń PIN” (z podaniem starego).
    - Panel admina: LOKALNIE i INNA FERMA (lista ferm) -> „Reset PIN-u”
      (Tak / Anuluj): PIN znika, ferma otwarta, właściciel może nadać nowy.
    - PIN zapisany jako skrót (hash z solą), nie jawnie.
    - Limit prób (np. 5 złych -> 15 min blokady), bo 4 cyfry to tylko
      10 000 kombinacji.
    - POZIOM OCHRONY (wyjaśnione właścicielowi 18:26): wersja w grze
      zatrzymuje zwykłych graczy, ale klucz bazy jest publiczny w grze,
      więc ktoś z wiedzą techniczną ominie PIN przez API. Pełna ochrona =
      sprawdzanie PIN-u na serwerze (funkcje Supabase + zablokowanie
      bezpośredniego odczytu / zapisu tabeli, SQL do uruchomienia przez
      właściciela; przelewy, rozkazy i automaty trzeba przepiąć) - to
      część D1, większa robota.

ZROBIONE 14.2.0 - KL1. (właściciel 1.12, 18:29, wdrażamy DZIŚ) KLĄTWY - DWA PRZEŁĄCZNIKI
    W PANELU ADMINA, część GLOBALNIE (idą przez „ustawienia_gry” jak
    tempo, na wszystkie fermy):
    - „Klątwy: włączone / wyłączone” - domyślnie WŁĄCZONE. Wyłączone =
      gracze w ogóle nie widzą przycisku „Rzuć klątwę” w magazynie
      (funkcji nie ma w grze); klątwa wysłana wcześniej, a jeszcze nie
      odebrana, też nie działa.
    - „Klątwa przebija szczepienie: tak / nie” - domyślnie TAK (klątwa to
      magia, szczepienie nie chroni; zaraza wybucha mimo szczepień - wyjątek
      od Z4 jak ZW1). NIE = jak dziś: zaszczepiona ferma odbija klątwę
      (ALERT_CURSE_FAILED).
    - Admina „Urok na fermę…” działa zawsze, niezależnie od przełączników.

ZROBIONE 14.2.0 - LS1. [P1] (właściciel 1.12, 18:37) SPRAWDZIĆ LISA PRZY PŁOCIE. Na fermie
    admina lis przywołany kilka razy z rzędu - za każdym razem płot
    wytrzymał i lis odszedł z niczym, a płot ma 50% (powinien przejść
    mniej więcej co drugi raz). Sprawdzić: czy „Przywołaj lisa” losuje
    płot tak samo jak zwykły lis, czy liczy się właściwy poziom płotu,
    dzień / noc (według zegara mogła być noc, a gra liczyła dzień - noc
    to kurnik, nie płot), pies, czy to zwykły pech (test statystyczny
    na wielu wizytach).

ZROBIONE 14.2.0 - PS1. [P1] (właściciel 1.12, 18:50, DZIŚ) PSY W SKLEPIE, POZIOM PSA ZALEŻY
    OD POZIOMU KURNIKA (koniec ścieżki kundel -> kundel -> ... po śmierci).
    - Psy znikają z panelu kurnika („Kup psa”), są w SKLEPIE na samym dole
      listy, pod kurami - działają jak kury: za niski poziom kurnika =
      pies wyszarzony (z napisem, od którego poziomu).
    - Każdego dostępnego psa można kupić od razu (bez kupowania
      słabszych). Brak psa też jest OK.
    - ZMIANA 20:34 - nowy pies CO DRUGI poziom kurnika (1-10):
      kurnik 1-2 -> stary głuchy kundel; 3-4 -> mały tchórzliwy kundel;
      5-6 -> duży agresywny kundel; 7-8 -> owczarek niemiecki; 9-10 ->
      kangal. (Zastępuje wersję 18:50: 1, 2, 3, 6, 8.)
    - PORTRETY PSÓW (właściciel 1.12, 20:34, Drive folder
      1TV1jbBJmBMzSjnwzojAbE6UmoDeA6325): 5 obrazów 2048x2048, styl jak
      portrety kur - sprawdzone OK. Plik „Gemini_Generated_Image_uujy…”
      = kangal. Wstawić jako WebP 720 q82 (assets/portraits/
      <pies>_portret.webp) - w sklepie (PS1) i w panelu osiągnięć (OS1).
    - Pies umrze -> kupujesz w sklepie dowolnego dostępnego (np. od razu
      owczarka przy kurniku 6+).
    - (19:00) „ODDAJ PSA DO SCHRONISKA” (Tak / Anuluj) - za darmo, bez
      zwrotu pieniędzy. Nowego psa kupuje się, gdy nie ma się psa (żeby
      wziąć lepszego, najpierw oddajesz obecnego).
    - Migracja zapisu: obecny pies zostaje bez zmian.

ZROBIONE 14.2.0 - NZ1. [P1] (właściciel 1.12, 18:50, DZIŚ) UNIKALNE NAZWY FERM - nie mogą
    być dwie fermy o tej samej nazwie (bez względu na wielkość liter).
    Sprawdzenie na serwerze przy nadawaniu / zmianie nazwy; zajęta =
    komunikat. Istniejące duplikaty (jeśli są): zostawić, ale nowej
    zajętej nazwy nadać się nie da.

SIM1. (właściciel 1.12, 19:00, NASTĘPNE WDROŻENIE - nie dziś) SYMULACJE
    BALANSU. Wrażenie właściciela: na niskich poziomach gra jest za trudna
    (kury giną, brakuje pieniędzy, choroby wybijają). Po dzisiejszych
    zmianach: puścić symulacje gry przez wiele dni (bot / headless, kilka
    stylów gry: ostrożny, przeciętny, zaniedbujący; z dopłatami ARiMR
    i bez), sprawdzić, czy da się ją przejść od startu, gdzie gracz
    bankrutuje i co go zabija (lis, zaraza, pasza, ceny). Raport +
    propozycje zmian liczb do akceptacji. Właściciel też testuje ręcznie.

ZROBIONE 14.2.0 - OS1. [P1] (właściciel 1.12, 19:15, DZIŚ) STATYSTYKI W PANELU OSIĄGNIĘĆ.
    Dziś gra opisuje tylko NASTĘPNEGO psa do kupienia, a o psie, którego
    mamy, nic (zrzut: kurnik pokazuje „duży agresywny kundel... 60%”, a
    posiadany to „mały tchórzliwy kundel” bez opisu).
    - Panel osiągnięć, przy każdej odkrytej rasie kur: jak często znosi
      jajo, cena jaja, wysiadywanie, dorastanie, jedzenie paszy itd. -
      w CZASIE ZEGARA przeliczonym wg aktualnie ustawionego tempa gry.
    - Na samym dole PSY: każdy pies, którego gracz miał / ma, z dokładnymi
      statystykami (co ile s rzuca się na lisa, szansa ugryzienia,
      ucieczka tchórza, ile żyje, ograniczenia - np. w nocy śpi) i
      oznaczeniem „Twój pies” przy obecnym. Jak zdobyty (kupiony kiedy).
    - Obrazki psów na razie obecne ikonki (później do wymiany - P2/P3).
    - Te same statystyki psa w sklepie (PS1) przy każdym psie.

ZROBIONE 14.2.0 - PZROBIONE 14.2.0 - K1. [P1] (właściciel 1.12, 19:50, DZIŚ) BŁĄD: „Wyślij paszę” (magazyn,
    SendSheet) pokazuje ilość w ZŁOTÓWKACH („200 zł”), a ma być w KG
    („200 kg”). Sprawdzić też komunikaty po wysłaniu / odebraniu paszy
    i potwierdzenie - wszędzie kg. Przy okazji: w tytule okienka znak
    „?” spada sam do nowej linii po nazwie fermy - poprawić zawijanie.

ZROBIONE 14.2.0 - XZ1. [P1] (właściciel 1.12, 19:53, DZIŚ) PRZYCISK „X” W KAŻDYM OKIENKU.
    Dziś np. Opcje nie mają sensownego zamykania - trzeba kliknąć obok.
    - KAŻDE wyskakujące okienko (Opcje, Panel admina, tempo, godziny,
      klawiatury kwoty / kodu, wysyłka, pytania Tak / Anuluj, nowa ferma,
      PIN, sklep itd.) dostaje „X” w prawym górnym rogu, jak w Windowsie.
    - Wygląd: czerwone wypełnione kółko, krzyżyk w kolorze tła okienka
      (kremowy / żółtawy) - jak „X” w panelach Kurnik / Magazyn.
    - X = to samo co Anuluj / Zamknij (nic się nie zapisuje ani nie wysyła).
    - Test dymny: w każdym okienku jest X i zamyka je.

ZROBIONE 14.2.0 - WK1. [P1] (właściciel 1.12, 15:39) PILNE. Po wczytaniu fermy z kodu zostają
    otwarte okienka (np. Opcje, klawiatura z kodem) i trzeba klikać
    „Anuluj”. Ma być tak: wpisuję kod, klikam „Wczytaj” / „OK”, ferma się
    wczytuje i WSZYSTKIE okienka same się zamykają.

ZROBIONE 14.2.0 - GS1. [P1] (właściciel 1.12, 15:42) Panel admina -> „Godziny dnia i nocy”:
    w trybie „według słońca” wiersze „Dzień od” / „Noc od” mają być
    ZABLOKOWANE i WYSZARZONE (godziny i przyciski - / + nieaktywne).
    Aktywne tylko w trybie „stałe godziny”. Zrzut: tryb według słońca,
    a godziny 7:00 / 21:00 dalej dają się zmieniać.

ZROBIONE 14.2.0 - BB1. [P1] (właściciel 1.12, 18:10; podniesione do P1 19:23) BALANS CZASU
    BUDOWY (kurnik, magazyn, inkubator, płot). Dziś przy obecnym tempie
    budowa trwa kilkanaście-kilkadziesiąt sekund (zrzut: inkubator
    „budowa 51 s”, płot 26 s, kurnik 32 s), a na kurę czeka się godzinami
    - bez sensu.
    - Punkt odniesienia (obecne tempo, szacunek z czas.json przy x384 i
      grupach 24 - do potwierdzenia odczytem z bazy): wylęg ok. 33 min,
      dorastanie ok. 3,3 h (leghorn) ... 6,6 h (jedwabista), czyli kura
      „od jaja” ok. 4-7 h.
    - Zasada: każdy kolejny poziom dłużej; najwyższy WIELOKROTNIE dłużej
      niż wylęg + dorastanie kury.
    - Czasy ZEGARA przy domyślnym tempie, poziom budowany 2..10:
      kurnik / magazyn / inkubator: 10 min, 20 min, 45 min, 1 h 30 min,
      3 h, 5 h, 8 h, 14 h, 24 h;
      płot (połowa): 5 min, 10 min, 23 min, 45 min, 1 h 30 min, 2 h 30 min,
      4 h, 7 h, 12 h.
    - Główne tempo gry i suwak „budowy” (TG1) dalej je skracają /
      wydłużają. W TG1 wartość wzorcowa: „Kurnik poz. 2: 10 min”.
    - Trwające budowy w zapisach graczy kończą się po staremu.
    - Test: czas budowy na zegarze = tabela wyżej przy domyślnym tempie.

ZROBIONE 14.2.0 - TX1. [P2] (właściciel 1.12, 16:53) Okienko „Tempo gry”: opis odsyła do
    „Wyślij na wszystkie fermy” „w Opcjach” - ten przycisk jest od 14.1.2
    w Panelu admina (heksagram). Poprawić napis (i podobne w godzinach dnia).

ZROBIONE 14.2.0 - SZ1. [P2] (właściciel 1.12, 16:53) Spokój po zarazie - zamiast stałych 3-6 dni
    zegara (14.1.1, za długo, „głupie”): 1 DZIEŃ wytchnienia przy
    domyślnym tempie, POWIĄZANY z regulatorem zarazy (grupa „choroba”):
    szybsza zaraza = krótszy spokój, wolniejsza = dłuższy. Nadal dłuższy
    niż zwykła przerwa między losowaniami. Migracja zapisu: trwający
    spokój przyciąć do nowej długości.
    - (18:10) Właściciel: główne tempo gry wpływa na wszystko, grupa
      „choroba” dodatkowo na zarazę - spokój skaluje się OBOMA.

TM1. ZASTĄPIONE PRZEZ TG1 (18:19). (właściciel 1.12, 16:53) NOWA SKALA mnożników grup tempa (okienko
    „Tempo gry” w Panelu admina):
    - Tempo całej gry ZOSTAJE jak jest (mnożnik względem prawdziwego
      czasu, obecna wartość = domyślna).
    - Przy wdrożeniu odczytać AKTUALNE ustawienia admina z serwera
      (wiersz ustawienia_gry - właściciel je zmieniał: np. jaja 24,
      pasza 12, inkubacja 24, dorastanie 24, psucie 12 w skali x10; resztę
      odczytać) i przyjąć je jako NOWE DOMYŚLNE wartości w czas.json.
      Prawdziwe czasy w grze NIE MOGĄ się zmienić.
    - Wszystkie grupy wyświetlają wtedy 1 (= wartość domyślna, punkt
      odniesienia). Usunąć skalę x10 (TempoSheet.GROUP_SCALE).
    - Poniżej 1 dzielenie przez 2: 2 -> „−” -> 1 -> 0,5 -> 0,25 -> ...
      Powyżej 1 jak dziś (+1 / −1, x2 / ÷2). Wyświetlać ułamki czytelnie
      (0,5; 0,25; 0,125).
    - Zgodność: historia ustawień i zapisy graczy liczą się dalej
      poprawnie (stare wpisy w starej skali przeliczyć), nadrabianie
      offline bez skoków.

ZROBIONE 14.2.0 - PT1. [P2] (właściciel 1.12, 15:41) Przelew z panelu admina („Wyślij
    przelew”, okienko „Ile złotych dla fermy ...?”) - brak pola TYTUŁEM.
    Dodać wpisanie tytułu przelewu (jak u graczy w magazynie, do 40 znaków),
    tytuł ma dojść do odbiorcy. Zrzut: okienko z klawiaturą kwoty dla
    784697 - tylko kwota, OK, Anuluj.

Z4. (właściciel 30.11, 20:11) Upewnić się, że zaraza NIE MA PRAWA wybuchnąć,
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

P1. (właściciel 30.11, 12:52, niepilne) „Wyślij przelew” i „Wyślij paszę”
    dla KAŻDEGO gracza. Prezenty działają (dochodzą po chwili - gra
    sprawdza rozkazy co 60 s).
    - Nazwa „Prezent” -> „Wyślij przelew”.
    - Dwa przyciski w panelu MAGAZYNU: „Wyślij przelew” (złote) i „Wyślij
      paszę” (kg z własnego magazynu).
    - Pola: numer fermy odbiorcy, kwota / ilość paszy i pole „Tytułem”
      (dowolny tekst, np. „prezent”, „zapomoga”, „pomoc socjalna”) -
      odbiorca widzi tytuł w okienku.
    - Odejmowane nadawcy. Powiązane: G1, G3, G4 (limity, nadawca po nazwie
      fermy, kolejka rozkazów - dziś dwa przelewy przed wejściem odbiorcy
      = dochodzi ostatni).
P2/P3. OBRAZKI - reszta (po GR1 w 14.0): nowe miniaturki z Gemini mają
    tylko 4 kury (szabo, jedwabista, czubatka, pawłowska); pozostałe kury
    i wszystkie koguty na wybiegu to dalej SVG. Nowe portrety brakują dla
    araukany, seramy, brahmy, feniksa. Gdy wszystko będzie: usunąć
    katalog propozycje/.
ZROBIONE 14.2.0 - C3. DZIENNIK FERMY (właściciel 30.11, 13:01 - rozszerza dawne C3).
    - Przycisk „Zobacz dziennik fermy” w panelu MAGAZYNU (dla każdego
      gracza). Kronika po powrocie zostaje, ale wszystko trafia też do
      dziennika na stałe.
    - Każdy wpis: data, godzina i krótki opis, najnowsze na górze.
    - Wpisy z każdego istotnego zdarzenia, np.: przyszedł lis (ile kur
      zabrał / przegoniony), zaraza (wybuch, ile padło, koniec), padłe
      z głodu, rozbudowa budynku (rozpoczęta / skończona), kupno paszy
      (ile kg za ile zł), kupno i sprzedaż ptaków, sprzedaż jaj, kury
      zniosły N jaj (zbiorczo, np. na godzinę albo dobę), wykluło się N
      piskląt, pisklęta dorosły, pies (kupiony / zmarł), szczepienie,
      dopłata ARiMR, przelew / pasza od innej fermy, naprawa / przywrócenie
      fermy, admin zmienił tempo gry lub godziny dnia, nowa wersja gry,
      nowa rasa odblokowana.
    - Rotacja: trzymamy 7 dni - wpisy starsze niż tydzień znikają.
    - Zapis w stanie fermy (z limitem wielkości, żeby nie puchł zapis na
      serwerze) - widoczny na każdym urządzeniu.
ZROBIONE 14.2.0 - A12b. (z A12, zostało po 14.1.2) W części GLOBALNIE panelu admina dodać
    (18:10: „na wszystkie” = na WSZYSTKIE fermy, bez wyjątków):
    dzień / noc / auto, lis i zaraza na WSZYSTKICH fermach naraz oraz
    dopłatę ARiMR wł./wył. (razem z GO1).
A12. ZROBIONE w 14.1.2 (1.12). (właściciel 30.11, 13:07) PANEL ADMINA zamiast przycisków na dole
    ekranu (dziś jest ich za dużo, zasłaniają wyskakujące okienka i nie da
    się nic kliknąć, wygląda średnio).
    - Obok zębatki Opcji nowy okrągły przycisk: ZŁOTY HEKSAGRAM w kółku
      (tylko ferma admina 000000).
    - Kliknięcie otwiera pełny panel jak Kurnik / Magazyn / Opcje - zasłania
      fermę, widać tylko panel.
    - Panel podzielony na DWIE kategorie (właściciel 30.11, 16:02):
      * LOKALNIE (przyciski ZIELONE jak „Kup”): efekt na fermie admina
        ALBO na jednej wskazanej fermie (podajesz numer). Np.: +1000 zł,
        dzień / noc / auto, przywołaj lisa, wywołaj zarazę, zabij psa - tu
        lub na wskazanej fermie; wyślij przelew (dawny „Prezent”) na jedną
        fermę; rzuć urok na jedną fermę.
      * GLOBALNIE (przyciski ciemnopomarańczowe / złote jak „Sprzedaj”):
        efekt na WSZYSTKICH fermach, na całą grę. Np.: tempo gry, godziny
        dnia i nocy, dopłata ARiMR wł./wył. (GO1), „Wyślij na wszystkie
        fermy”, a także dzień / noc, lis, zaraza na wszystkich fermach naraz.
      * Każda funkcja, która ma sens w obu miejscach (dzień / noc, lis,
        zaraza ...), jest w obu kategoriach.
    - Na fermie nie zostaje żaden przycisk admina poza heksagramem.
ZROBIONE 14.2.0 - GO1. (właściciel 30.11, 13:11) GAME OVER tylko wtedy, gdy realnie nie da
    się grać dalej. Sprawdzić i poprawić Simulation.check_bankrupt:
    - Gra TRWA, dopóki ferma ma kury, które mogą dać jaja (kura + kogut tej
      rasy) - nawet przy 0 zł.
    - Gra TRWA, gdy stać gracza na najtańszą kurę + koguta tej samej rasy
      (może kupić i zacząć od nowa).
    - Sama kura bez koguta, a pieniędzy na koguta brak = koniec (jaj nie
      będzie). Tak samo, gdy ostatnia kura padnie, a pieniędzy nie starcza
      na kurę + koguta.
    - Liczyć też pisklęta i jaja w inkubatorze (wyrosną z nich kury
      i koguty) oraz jaja w magazynie (można je sprzedać).
    - ZMIANA (właściciel 1.12, 18:30) - NOWA DOPŁATA ARiMR:
      * przychodzi RAZ DZIENNIE w normalnej grze, zależna od liczby kur:
        10 zł za kurę na dzień (np. 30 kur = 300 zł). Kwota w balance.json
        (do regulacji);
      * Panel admina -> GLOBALNIE: „Dopłaty ARiMR: włączone / wyłączone”
        (ustawienia_gry, na wszystkie fermy);
      * WŁĄCZONE = całkiem przegrać się nie da (bez game over);
        WYŁĄCZONE = dopłat nie ma, game over możliwy (warunki wyżej);
      * (18:37) FERMA Z 0 KUR przy włączonych dopłatach: jednorazowa
        „Pomoc interwencyjna ARiMR” zależna od poziomu kurnika: poziom 1 =
        100 zł, 2 = 200 zł ... 10 = 1000 zł. Hodowca może zacząć od nowa,
        więc przy włączonych dopłatach game over nigdy (easy mode).
      * (18:43) Pomoc interwencyjna: najwyżej RAZ NA DOBĘ i tylko gdy ferma
        ma 0 kur. Gracz nic z nią nie robi = pieniądze leżą, ferma czeka.
      * Dzienna dopłata 10 zł liczona tylko od dorosłych KUR (bez kogutów
        i piskląt) - potwierdzone przez właściciela 19:00.
      * „dziennie” = doba zegara.
      Poniżej stary opis (30.11) - zastąpiony tym, co wyżej, tam gdzie się
      różni.
    - DOPŁATA ARiMR jako przełącznik admina (właściciel 30.11, 13:13):
      * w panelu ustawień całej gry (tam gdzie tempo i godziny dnia) pole
        „Dopłata z ARiMR: włączona / wyłączona”; idzie na wszystkie fermy
        przyciskiem „Wyślij na wszystkie fermy” (wiersz „ustawienia_gry”,
        np. klucz "doplata");
      * WŁĄCZONA (tryb łatwy, na razie domyślny - właściciel nie chce, żeby
        ludzie tracili kury na zawsze): game over NIGDY. Gdy ferma nie może
        grać dalej (warunki wyżej), raz na dobę przychodzi dopłata. Jeśli
        dzisiejsza już była - zamiast game over okienko „Dopłata z ARiMR
        przyjdzie jutro (za X h)”, gra czeka;
      * WYŁĄCZONA (tryb na serio): dopłat nie ma, a gdy ferma nie może grać
        dalej - GAME OVER;
      * warunek „nie może grać dalej” ten sam w obu trybach (jedna funkcja,
        wspólna dla dopłaty i game over), żeby dopłata nie przychodziła
        fermie, która jeszcze może się odbić (np. ma kurę i koguta albo
        pieniądze na nie, pisklęta, jaja w inkubatorze lub magazynie).
K1. (właściciel 30.11, 14:13 i 14:14) KRZAKI na wybiegu.
    Zrzut z zaznaczeniami: docs/zrzuty/K1_krzaki_2026-11-30.jpg.
    - NIEBIESKIE (góra): krzaki w lewym i prawym górnym rogu zasłaniają
      przyciski gwiazdki i zębatki - przesunąć je trochę do środka, żeby
      nic się nie zasłaniało. Dolne istniejące krzaki są OK - nie ruszać.
    - CZERWONE = nowe krzaki. Zaznaczenia są przybliżone - rozplanować
      ładnie i równo tam, gdzie jest wolne miejsce:
      * u góry na trawie między kurnikiem a magazynem, nad budynkami
        (pod paskiem liczników, między gwiazdką a zębatką);
      * na dole na trawie pod dolnym płotem, po obu stronach ścieżki
        (nad inkubatorem i nad sklepem).
      Lis ma się chować także w nowych krzakach i stamtąd się go wypłasza
      (BUSH_TAP_RADIUS, lista krzaków w farm.gd / fox.gd).
ZROBIONE 14.2.0 - ZW1. [P3] (właściciel 1.12, 18:14, zmiana 18:16, wdrażamy DZIŚ)
    NIEPOCHOWANE ZWŁOKI WYWOŁUJĄ ZARAZĘ.
    - Zwłoki kur padłych na zarazę albo zabitych przez lisa, leżące
      niepochowane przez 1 DOBĘ (24 h prawdziwego czasu przy domyślnym
      tempie), wywołują zarazę na fermie - TAKŻE gdy wszystkie kury są
      zaszczepione („trupy roznoszą zarazę”). To wyjątek od Z4 - opisać
      w dokumentacji i teście.
    - Pochowanie łopatą albo odbiór przez Paruvex (A13) przed upływem doby
      = brak zarazy.
    - NOWY REGULATOR w okienku „Tempo gry” (Panel admina), osobna grupa,
      np. „Zwłoki roznoszą zarazę”: domyślnie 1 (= doba), można zwiększać
      i zmniejszać jak inne grupy (TM1). Główne tempo gry też na to działa.
    - Dziś zwłoki same znikają po 24 h zegara
      (psucie.zwloki_leza_na_zegarku) - zmienić tak, żeby nie znikały,
      zanim wywołają zarazę (np. leżą do pochowania / Paruvex).
    - Komunikat, dlaczego wybuchła zaraza, i ostrzeżenie wcześniej
      (np. kilka godzin przed: „pochowaj zwłoki, bo wybuchnie zaraza”).

ZROBIONE 14.2.0 - A13. [P3] (właściciel 30.11, 15:06; 1.12 18:14: aktualne, wdrażamy DZIŚ) „PARUVEX SP. Z O.O.” -
    odbiór padłych kur za pieniądze.
    - Obok łopaty (lewy dolny róg, widoczny tylko gdy leżą zwłoki) drugi
      okrągły przycisk: furgonetka z wielką parówką namalowaną na boku.
    - Kliknięcie -> okienko: „Zadzwonić do Janusza z firmy Paruvex Sp. z o.o.?”
      [Tak] [Anuluj] (zasada: każde potwierdzenie to „Tak” / „Anuluj”).
    - Po „Zadzwoń”: furgonetka przyjeżdża po losowym czasie 10-30 min
      (czas zegara). W tym czasie przycisk pokazuje, że Janusz jest
      w drodze (bez drugiego zamówienia).
    - Przyjazd: animacja - furgonetka z parówką wjeżdża na fermę, „wciąga”
      wszystkie zwłoki z wybiegu i odjeżdża. Za każdą padłą kurę +1 zł
      (komunikat: „Paruvex zabrał N kur, +N zł”).
    - Zabiera to, co leży w chwili przyjazdu (łopatą można dalej chować za
      darmo). Zamówienie zapisane w stanie fermy - przyjazd także po
      powrocie do gry / przy nadrabianiu nieobecności.
D1. Logowanie (decyzja właściciela 28.11, 01:08). Robimy PÓŹNIEJ. Pełny
    przepływ (a–j) i setup maili: niżej, sekcja „D1 — szczegóły”.
D2. Historia zapisów w bazie: trigger kopiuje poprzednią wersję farmy do
    tabeli historii przy każdej zmianie (dziś są kopie co godzinę).
D3. Codzienny zrzut do PRYWATNEGO miejsca (dziś katalog kopie/ jest
    w publicznym repo — wszystkie zapisy są publiczne).
E1a. Obrazek sklepu: handlarz trzymający kurę za nogi do góry nogami.
E1c. Kundle 1–3 mają sprajt kundla przeskalowany i przyciemniony — każdy
    potrzebuje własnej grafiki (siwy stary kundel, mały chudy tchórzliwy,
    duży kudłaty agresor).
E2. Kura szabo od nowa według prawdziwych zdjęć (portret i sprite).
A3. Pasza: wrócić po tygodniu gry z nocą — jeśli dalej za drogo,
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

G1. Prezent od gracza z WŁASNYCH pieniędzy, limit dzienny, nadawca po
    nazwie fermy. Do decyzji: limity, czy kury/jaja też.
G2. Urok od gracza: płatny, cooldown nadawcy, ochrona celu. Do decyzji:
    anonimowo czy jawnie, czy jest "odczynianie".
G3. Wymagane przed G1/G2: logowanie (D1) i funkcja po stronie serwera
    (RPC), która sprawdza nadawcę i pilnuje limitów.
G4. Kolejka rozkazów: osobna tabela "orders" zamiast jednego wiersza na
    rodzaj i fermę (dziś dwa prezenty przed wejściem -> dochodzi ostatni).
G5. (właściciel 1.12, 18:50) Filtr brzydkich słów - ODRZUCONE (dopisek
    Claude, właściciel go nie chciał). Unikalność nazw -> NZ1 (dziś).

## ODRZUCONE

- Kara za niecelne kliknięcie w lisa (telefon nie złapie dotyku).
- Zmniejszenie zużycia paszy 3+ razy bez nocy — patrz A3.

---------------------------------------------------------------------------

## SKRZYNKA (nowe zgłoszenia — dopisuj tutaj)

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
