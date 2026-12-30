# POMYSŁY — bez decyzji

Pomysły, o których jeszcze nie zdecydowano. Zatwierdzone przechodzą do
ZADANIA.md. (Starsze punkty 1-2 oznaczone ZROBIONE zostają dla historii.)

# Pomysły na pogłębienie rozgrywki

Diagnoza Tomka: „gra jest beznadziejnie prosta, nie klikasz tylko to,
jak zbierasz, i za wiele nie można się wykazać".

Zgadza się. Dzisiaj gra ma jeden tryb działania: poczekaj, naciśnij
oczywisty przycisk. **Nie ma decyzji, w których można się pomylić, więc
nie ma też takich, w których można się wykazać.** Poniżej pomysły
uszeregowane od tych, które dają najwięcej za najmniej roboty.

---

## 1. Lisa da się przegonić, a pod nieobecność broni pies — ZROBIONE (7.0)

**Problem:** lis jest dziś czystą karą. Nie da się go uniknąć, nie da się
przygotować, nie da się zareagować. Losowa strata bez żadnej odpowiedzi
to najgorszy możliwy rodzaj zdarzenia w grze.

**Pomysł:**
- Lis biegnie przez wybieg ~6 sekund. **Jeśli jesteś w grze i trafisz
  w niego trzy razy, ucieka z niczym.** Nagle bycie obecnym przy grze
  coś znaczy, a animacja, która już istnieje, staje się mini-grą.
- Na czas, gdy cię nie ma: **pies w sklepie** (jednorazowy zakup, np.
  4000 zł) zmniejsza częstotliwość wizyt o połowę. Albo mocniejszy płot
  jako ulepszenie budynku.
- Wtedy lis przestaje być podatkiem, a staje się pytaniem: inwestować
  w obronę czy w kolejne kury?

**Koszt:** mały. Lis już ma scenę i animację, trzeba dodać obszar dotyku
i licznik trafień.

---

## 2. Kurnik ma pojemność, którą się rozbudowuje — ZROBIONE (7.0)

**Problem:** dziś stado może rosnąć w nieskończoność. Nie ma żadnego
powodu, żeby cokolwiek budować — a „co rozbudować jako następne" to
kręgosłup wszystkich gier tego typu.

**Pomysł:** kurnik mieści np. 12 kur. Rozbudowa do 25, 50, 100 za
rosnące kwoty. Przepełniony kurnik = kury chorują częściej. Do tego
magazyn paszy (większy zapas = zakup hurtem taniej) i poidło
(zmniejsza ryzyko chorób).

Nagle pieniądze mają kilka konkurencyjnych zastosowań zamiast jednego.

**Koszt:** średni. Budynki już stoją na mapie, trzeba im dodać poziomy.

---

## 3. Zamówienia

**Problem:** gra nie mówi graczowi, po co ma cokolwiek robić. Cel jest
jeden i odległy — milion.

**Pomysł:** co jakiś czas pojawia się zamówienie z terminem:
„Restauracja: 40 jaj araukany w ciągu 2 dni — 2,5-krotna cena",
„Hodowca: 3 dorosłe czubatki w ciągu 3 dni — 1,8-krotna cena".

Przyjmujesz albo odrzucasz. Niewykonane przepada. To daje:
- powód, żeby trzymać konkretną rasę, a nie tylko najdroższą,
- powód, żeby zaglądać do gry o określonej porze,
- decyzję: sprzedać jaja teraz czy odłożyć pod zamówienie?

**Koszt:** średni. Nowa tabelka w `data/`, panel w UI, licznik czasu.

---

## 4. Każda kura jest inna

**Problem:** wszystkie kury danej rasy są identyczne. Inkubator to
przycisk, a nie hodowla.

**Pomysł:** każda kura dostaje niewielkie odchylenia — znosi o 10%
szybciej, żyje dłużej, rzadziej choruje. Widać to w kurniku. **Pisklę
dziedziczy uśrednione cechy rodziców z lekkim losowaniem**, więc
wybierając, z których jaj wykluwać, faktycznie hodujesz.

Dobre sztuki sprzedajesz drożej. Najlepsze zostawiasz na rozpłód.
To jest dokładnie to, na czym polega prawdziwa hodowla ozdobna, i to
jest mechanika, która potrafi wciągnąć na miesiące.

**Koszt:** duży — zmiana modelu danych, formatu zapisu i UI. Ale to
jest ten pomysł, który z „klikania jajek" robi grę o hodowli.

---

## 5. Ceny się wahają

**Pomysł:** cena skupu jaj i kur zmienia się z dnia na dzień o ±30%,
z zapowiedzią na jeden dzień do przodu. Sprzedaż przestaje być
„naciśnij, gdy się uzbiera", a staje się „sprzedaj, gdy się opłaca".

**Koszt:** mały. Jeden mnożnik w stanie gry plus wykres w sklepie.

---

## 6. Wystawy drobiu

**Pomysł:** raz na kilka dni wystawa. Zgłaszasz jedną kurę; ocena zależy
od rasy, rzadkości i (jeśli powstanie pomysł 4) jakości sztuki. Nagroda
pieniężna i puchary na półce w kurniku.

To pasuje do tematu lepiej niż cokolwiek innego — rasy ozdobne istnieją
w prawdziwym świecie właśnie po to, żeby je pokazywać, a nie po to, żeby
na nich zarabiać na jajach.

**Koszt:** średni, ale ma sens dopiero razem z pomysłem 4.

---

## 7. Pory roku

**Pomysł:** zima — kury znoszą rzadziej i jedzą więcej. Lato — upał
zwiększa ryzyko chorób. Wiosna — najlepszy czas na wykluwanie.
Gra dostaje rytm, a plan „co robić teraz" zmienia się w czasie.

**Koszt:** mały, bo licznik dni już jest.

---

## Co dalej

Pomysły 1 i 2 weszły w wersji 7.0, razem z trzecim budynkiem (magazyn
z hurtem na paszę).

Następny w kolejce: **3** (zamówienia), bo daje grze cel na krótką metę.

**4** (genetyka) to osobny, duży etap. Jeśli gra ma mieć jedną rzecz,
która sprawia, że wraca się do niej miesiącami, to właśnie ta — ale nie
ma sensu zaczynać od niej, zanim reszta nie stoi stabilnie.


---------------------------------------------------------------------------

# Pomysły bez decyzji (przeniesione z ZADANIA.md w 13.8.0)

## A7 / A11

A7. (CZESCIOWO w 13.3.0: kamper, szopa kryta papa, zardzewialy Zuk, kurzy
    palacyk, jajeczny palac.) Niewykorzystane pomysly wlasciciela: "stary
    namiot wojskowy", "rozpadajaca sie chata z bali" - do decyzji, czy
    podmienic ktorys niski poziom.

A11. Gesi-straznicy (pomysl wlasciciela): realnie gesi glosno alarmuja na
    lisa i czesto go odstraszaja same - gesi sa duze i agresywne. Propozycja:
    gesi kupowane jak pies; gdy lis sie czai, gesi gegaja (dzwiek + ikonka)
    i z szansa X% same przeganiaja go jeszcze w krzakach; do tego alarm
    wydluza czas czajenia, wiec gracz ma wiecej czasu na klikanie.

## Etap C — pomysły kolegów i nowe mechaniki

C2. Zamówienia od klientów: np. „40 jaj araukany w 2 dni za podwójną
    cenę”. Cel na krótką metę + powód trzymania wielu ras (pasuje do
    zarazy jednej rasy).

C4a. Cena Zbyszka i Grazynki musi pasowac do tempa znoszenia (przy 300 jajach
    na godzine na kure jaj jest bardzo duzo) - policzyc przed wdrozeniem.
C4. Zbieranie jaj po staremu, ale szybko (pomysl kolegi): jeden klik =
    jedno jajo, bez czekania na animacje, klik gdziekolwiek za plotem.
    Do zatrudnienia Zbyszek i Grazynka - mnoznik 2, 4, 8 jaj na klik.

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

## Etap F — większe pomysły na później

F1. Genetyka (cechy dziedziczone po rodzicach), potem wystawy drobiu.
F2. Wahania cen kur ±30% (tylko kury, nie pasza).
F3. Pogoda dnia zamiast pór roku (doba w grze = 24 h realne).
F4. Obrońca droższy od owczarka: alpaka albo gęsi (nie głuszec —
    gatunek chroniony, nie broni kur).
F5. Jednorazowa pomoc „sąsiad myśliwy” jako nagroda, nie za gotówkę.
F6. Dwie mapy, minigra z głuszcem — dopiero po wszystkim powyżej.
F7. APK na Androida — brak Android SDK w środowisku Claude.
F8. ODRZUCONE (właściciel 1.12, 18:50) - zdjęcia ras w sklepie, zostaje jak jest.

## LOG STANU FERMY W BAZIE (właściciel 30.11, 20:17)

Pomysł: każda ferma zapisuje w bazie dziennik - zdarzenia (lis, zaraza,
noc / dzień, zakupy...) ORAZ co jakiś czas (minuta / 5 min / godzina) pełny
stan: kury i koguty (szczepione / nie), pisklęta, chore, martwe, jaja,
pieniądze, pasza. Cel: dać się sprawdzić, co działo się na fermie
w dowolnej chwili (np. „czy zaraza była mimo szczepienia”).

Uwagi Claude'a (30.11):
- Większość już mamy: kopie godzinowe saves_snapshots (pełny stan co
  godzinę, 7 dni; odczyt kluczem serwisowym - workflow „Przywroc ferme”
  w trybie podglądu). Brakuje sekretu SUPABASE_SERVICE_KEY w GitHubie.
- Zdarzenia: najprościej połączyć z C3 (dziennik fermy w grze) - wpisy
  dziennika zapisują się w stanie fermy, więc trafiają do bazy razem
  z zapisem i do kopii godzinowych. Bez nowej tabeli.
- Pełny stan co minutę dla ~30 ferm to ok. 43 tys. wierszy na dobę -
  darmowy Supabase (500 MB) zapełni się w kilka-kilkanaście dni. Rozsądniej:
  krótki „licznik” (kilkanaście liczb, nie cały zapis) co 15 min, trzymany
  7 dni, w osobnej tabeli z RLS jak kopie.
- Kolejność: najpierw sekret (kopie godzinowe da się oglądać od razu),
  potem C3, potem ewentualnie licznik co 15 min.

---

## Na co wydawać pieniądze na dalszym etapie gry (właściciel 30.12, 16:40)

**Problem:** na dalszych etapach gry, gdy ma się już wszystkie budynki, nie ma
co robić z pieniędzmi - jest ich za dużo. Trzeba wymyślić sposób ich wydawania.

**Ustalenie właściciela:** rozbudowa budynków na poziom 11 i 12 ma być droga -
kilka milionów za rozbudowę. (Dziś: kurnik 3 mln / 8 mln, magazyn 3,5 mln /
9 mln, ale inkubator tylko 250 tys. / 600 tys. - do podniesienia.)

Pomysły do wyboru - do wymyślenia razem z właścicielem.

