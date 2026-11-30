# ZADANIA — kolejka

Tylko to, co zatwierdzone albo następne w kolejce. Pomysły bez decyzji:
`POMYSLY.md`. Co już zrobione: `release_notes/` i historia git.

Zasady:
- WSZYSTKO, co nie jest jeszcze zrobione (zadania, uwagi, błędy, decyzje do
  podjęcia), trafia tu albo do POMYSLY.md od razu — żeby nic nie zginęło.
- Najpierw planujemy, potem wdrażamy całym etapem.
- Nowe zgłoszenia trafiają do „SKRZYNKI” na dole; przy przeglądzie
  przenosimy je do kolejki, do POMYSLY.md albo odrzucamy (z powodem).

Stan na 30.11.2026: wersja 13.8.2 (hotfix lisa, tempo grup ×10); 13.8.1 (komunikaty rozkazów raz, tempo i godziny
dnia wysyłane na wszystkie fermy); wcześniej 13.8.0 (lis w nocy k6, zaraza a szczepienie
i pisklęta, dopłata ARiMR, łopata, magazyn a psucie, Opcje: kod, godziny
dnia, samouczek; przywracanie fermy z kopii w Actions; porządek
w dokumentacji). Szczegóły: release_notes/.

## PLAN NA 30.11 WIECZÓR (zaakceptowany przez właściciela 20:26)

Kolejność (ustalona 20:59, uzupełniona 22:43):
0. GR1 nowe grafiki kur (miniaturki + portrety, zmiana nazw plików).
1. Z4 (priorytet) - zaraza przy pełnym szczepieniu: przegląd wszystkich
   dróg + kopie godzinowe FermaKurzaTwarz (klucz dodany 20:59).
2. PL1 płot - 10 poziomów, start od poziomu 1 (10%), budowa trwa.
3. NF1 nowa ferma w Opcjach.
4. T2 tempo gry widoczne w Opcjach.
5. I1 inkubator: „Włóż po 3 jaja każdej rasy”.
6. K1 krzaki.
7. GO1 game over + przełącznik dopłaty ARiMR.
8. A12 panel admina (heksagram, lokalnie / globalnie).
9. C3 dziennik fermy - NA KONIEC (przynajmniej ograniczony).

GR1. (właściciel 30.11, 22:43, DZIŚ) NOWE GRAFIKI KUR.
    - Miniaturki z Gemini (4 szt., tylko kury): szabo, pawlowska (= id
      pavlovskaya), jedwabista, czubatka - JPEG ok. 1,3-1,5 MB, bez
      przezroczystości. Zastąpić nimi kury na wybiegu i w sklepie.
      Wyciąć tło, zmniejszyć (ok. 256 px), zapisać jako PNG / WebP z alfą.
    - Portrety z ChatGPT: 26 szt. (13 ras x kura + kogut) do Osiągnięć.
      Brak: araukana, serama, brahma, feniks (zostają stare). Nazwa
      ayam_cemani_* -> cemani_* (id rasy). PNG ok. 2 MB - skonwertować
      do WebP ok. 512 px (dziś cały katalog portretów to 3 MB).
    - Konwencja nazw właściciela w CAŁEJ grze:
      <id rasy>_<kura|kogut>_<miniaturka|portret>.<rozszerzenie>,
      np. leghorn_kura_miniaturka.svg, leghorn_kogut_portret.webp.
      Zmienić nazwy obecnych plików (hen_white.svg -> leghorn_kura_
      miniaturka.svg, rooster_leghorn.svg -> leghorn_kogut_miniaturka.svg,
      leghorn.webp -> leghorn_kura_portret.webp ...), poprawić
      data/breeds.json, testy, generatory, dokumentację.
    - Pliki z Drive: konektor nie pobiera ich do repo (prywatne, ok. 60 MB)
      - właściciel wgrywa je do repo (katalog grafiki_wejscie/).

PL1. (właściciel 30.11, 20:26, DZIŚ) PŁOT - 10 POZIOMÓW jak kurnik.
    - Dziś płot ma 4 poziomy (50 / 65 / 80 / 95% - sprawdzić) i buduje się
      od razu. Kurnik w nocy chroni 10% na poziom, poziom 10 = 98%.
    - Nowy płot: 10 poziomów. Ochrona w dzień: poziom 1 = 10%, 2 = 20% ...
      9 = 90%, poziom 10 = 95% (trochę mniej niż kurnik 10 = 98%).
    - Każdy poziom: śmieszna nazwa (w stylu kurnika i magazynu) i WŁASNA
      grafika (10 grafik płotu).
    - Budowa płotu trwa - połowę czasu budowy kurnika na tym samym
      poziomie (np. płot 6 = połowa kurnika 6).
    - Ceny 10 poziomów - rozpisać (dziś 1 200 / 3 000 / 7 500 / 18 000 zł).
    - USTALONE (20:59): ferma zaczyna z płotem poziomu 1 (10%), jak
      kurnik i magazyn. Skoro poziom 1 jest startowy jak w kurniku,
      budowa płotu N = połowa budowy kurnika N (płot 2 = 2 h, płot 6 =
      9 h 12 min, płot 10 = 24 h - czas natury).
      Zapisy: dzisiejsze płoty przenieść na najbliższy poziom o tej samej
      lub wyższej ochronie; farmy bez płotu -> poziom 1.

## NASTĘPNE (zatwierdzone)

!!! PRIORYTET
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
I1. (właściciel 30.11, 12:44) Inkubator: na górze listy przycisk „Włóż po
    3 jaja każdej rasy” — jednym kliknięciem wkłada 3 jaja (= jedno
    pisklę) każdej rasy, dla której są jaja w magazynie. Dziś trzeba
    klikać osobno przy każdej rasie.

P2/P3. OBRAZKI — przesunięte przez właściciela 29.11 23:42. Miniaturki
    kur i kogutów w sklepie, portrety ras w Osiągnięciach. Właściciel robi
    je w ChatGPT (prompty i obecne obrazki na jego Dysku). Po wdrożeniu:
    usunąć katalog propozycje/.
C3. DZIENNIK FERMY (właściciel 30.11, 13:01 - rozszerza dawne C3).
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
T2. (właściciel 30.11, 13:01) W Opcjach dla KAŻDEGO gracza nieedytowalny
    wiersz „Tempo gry: ×48” - aktualne tempo (×48 = czas w grze płynie
    48 razy szybciej niż w naturze). Wartość zawsze aktualna, po zmianie
    przez admina odświeża się sama. Jeśli admin ustawi inne tempo dla
    grupy (np. lis ×2), pokazać to pod spodem.
A12. (właściciel 30.11, 13:07) PANEL ADMINA zamiast przycisków na dole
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
GO1. (właściciel 30.11, 13:11) GAME OVER tylko wtedy, gdy realnie nie da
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
A13. (właściciel 30.11, 15:06, NASTĘPNY RELEASE) „PARUVEX SP. Z O.O.” -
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
NF1. (właściciel 30.11, 15:09) NOWA FERMA z Opcji, z własnym kodem.
    - W Opcjach (zębatka) na samej górze przycisk „Nowa ferma”.
    - Kliknięcie -> okienko „Czy chcesz założyć nową fermę?” [Tak] [Anuluj].
    - Po „Tak”: pole „Kod nowej fermy” (można wpisać własny, łatwy do
      zapamiętania kod, np. 123123) albo zostawić losowy.
    - Jeśli ferma o tym kodzie już istnieje na serwerze: komunikat np.
      „Ferma o kodzie 123123 już istnieje - wybierz inny kod.” i nic się
      nie zakłada.
    - Jeśli kod jest wolny: zakładamy nową fermę pod tym kodem.
    - Obecna ferma zostaje na serwerze pod starym kodem - da się do niej
      wrócić przez „Wczytaj fermę z kodu” (przed założeniem przypomnieć
      stary kod w okienku).
    - Do ustalenia: format kodu (dziś 6 cyfr; czy dopuszczać litery /
      dłuższe), zarezerwowane kody (000000 admin, 130090 kolegi).
    - ZASADA dla całej gry: każde okienko potwierdzenia ma przyciski
      „Tak” i „Anuluj”.
    - Cel (właściciel 15:14): gracz sam nadaje fermie łatwy do zapamiętania
      kod - o ile jest wolny.
B2b. Nocny motyw interfejsu: wszystkie okienka w ciemnych, stonowanych
    granatach i fioletach zamiast bieli i żółci. Na farmie w nocy więcej
    niebieskiego światła, mniej szarości.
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
G5. Nazwy ferm: filtr brzydkich słów i unikalność.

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
