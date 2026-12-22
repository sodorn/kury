# KONKURSY I WALKI — plan end-game / multiplayer (KW1)

Status: PLAN - odpowiedzi właściciela z 13.12, 20:01 wpisane niżej
(sekcja 0 - one WYGRYWAJĄ z resztą planu tam, gdzie się różnią). Nic z tego
nie jest jeszcze w grze. Proponowana wersja: **15.x** (duża zmiana mechaniki
stada i zapisu — MAJOR/MINOR do uzgodnienia z właścicielem).

## 0. Decyzje właściciela (13.12, 20:01)

1. Trzecia cecha: **odporność na zarazę** (mniejsza szansa zarażenia).
2. Życie ptaków: **21-30 dni zegara, kury i koguty tak samo** (biologicznie
   kury i koguty żyją podobnie - podział na płeć skreślony).
3. Rozmnażanie: gracz **sam wybiera parę rozpłodową** w rasie - 1 kogut
   i 1 kura. Tylko jaja tej kury od tej pary są zapłodnione i tylko takie
   można włożyć do inkubatora. Bez wybranej pary - jaja niezapłodnione.
   Gra rozróżnia osobniki i ich jaja. Brak automatu „najlepsza para”.
4. Konkurs piękności - **niedziela 10:00-20:00** (w tych godzinach można
   zgłosić ptaka). Przy zgłoszeniu przyjeżdża furgonetka - **niebieski
   polski Żuk** - ptak dumnie kroczy i wsiada, auto odjeżdża; ptaka nie ma
   na fermie do wyników. 20:00 - wyniki spośród wszystkich zgłoszonych.
   - Ptak bez nagrody wraca Żukiem, wysiada, maszeruje wokół wybiegu
     i wraca do kurnika.
   - Zwycięzca wysiada i staje na środku wybiegu: stroszy ogon, rozkłada
     skrzydła, złoty medal na szyi, krąg złotego światła; przy wysiadaniu
     z kurnika strzelają fajerwerki (rozbłyski w powietrzu) - do północy
     (4 h). Ptak zostaje na środku przez 3 dni zegara, w tym czasie
     odporny na zarazę i lisa.
   - 2. miejsce - tak samo ze srebrnym medalem, 3. - z brązowym.
5. Nagrody: **60 000 zł** złoto, **10 000 zł** srebro, **3 000 zł** brąz.
   Udział **płatny: 1000 zł** (wpisowe).
Walki kogutów - później (osobne wydanie).

Dopowiedzenia (13.12, 20:07):
6. Kolejność: najpierw 14.9.0 (poprawki), potem SAME CECHY PTAKÓW (osobniki,
   cechy, para rozpłodowa, wiek, UI stada) jako osobne wydanie - bez
   konkursu, żeby sprawdzić, czy działa; konkurs dopiero potem.
7. Para rozpłodowa znosi TYLKO jaja do inkubacji (zapłodnione); pozostałe
   kury znoszą jaja tylko na sprzedaż. Bez koguta kury znoszą (na sprzedaż).
8. Konkursy osobno: **kury - środa**, **koguty - niedziela** (10:00-20:00,
   wyniki 20:00), osobne medale i nagrody w każdej kategorii.

Decyzje 14-16.12:
13. Rasa konkursu losowana ze WSZYSTKICH ras po kolei grupami kurnika (od
    najniższego), bez powtórek, gra pamięta; osobno kury i koguty.
    Ogłoszenie rano dzień po konkursie (czwartek kury, poniedziałek koguty):
    okienko + wpis WAŻNY w dzienniku + baner.
14. Medalista na środku wybiegu przez TYDZIEŃ (do następnego konkursu tej
    kategorii), przez ten czas odporny na zarazę i lisa.
15. Medal na zawsze w OSIĄGNIĘCIACH - zakładka „Medale”.
16. Tryb konkursów: przełącznik admina „Konkursy automatycznie” - DOMYŚLNIE
    WYŁ.; przycisk „Ogłoś konkurs” (dzień 7 dni do przodu, godzina, kura /
    kogut, rasa); wyniki zawsze 10 h po początku (automat 10:00-20:00);
    wyłączenie automatu nie odwołuje ogłoszonych; przycisk „Odwołaj konkursy”
    (wszystkie zaplanowane, wpisowe i ptaki wracają).
17. Nagrody (16.12): mnożnik ceny ptaka - kury złoto 250x, srebro 100x, brąz
    40x ceny kury; koguty 100x / 40x / 16x ceny koguta (= tyle samo co kury). Max: Ayam Cemani
    złoto 1 000 000 zł.

Decyzje do wydania 15.0.0 (14.12, 02:26 - "robimy od razu 15.0.0
i wprowadzamy statystyki ptaków", bez konkursu):
9. **1 zapłodnione jajo = 1 pisklę.**
10. Zapłodnione jaja pary lądują **na wybiegu** (inne jajko, ze znakiem),
    zbiera się je jak zwykłe, w magazynie są osobną pozycją.
11. Zapłodnionych jaj **nie sprzedaje się** - tylko do wylęgu.
12. Ptak umierający ze starości zostawia **zwłoki na wybiegu** (jak przy
    głodzie).

## 1. Cel

- Danie graczom celu po rozbudowie fermy (end-game) i kontaktu z innymi
  graczami (multiplayer).
- Co tydzień dwa eventy dla wszystkich ferm:
  - **sobota — walki kogutów**,
  - **niedziela — konkurs piękności** (osobno kategoria koguty i kury).
- Gracz hoduje i selekcjonuje ptaki z lepszymi cechami, wystawia najlepsze.
- Najlepsze ptaki nie żyją wiecznie — trzeba hodować dalej (brak stagnacji).

## 2. Co jest dziś w kodzie (analiza 13.12, wersja 14.8.7)

| Obszar | Stan | Wniosek |
|---|---|---|
| Ptak (`core/model/chicken.gd`) | rasa, kogut tak/nie, licznik jaja, choroba, szczepienie. **Brak** cech, wieku, imienia, id. | Trzeba dodać cechy, wiek, id — łatwe, zapis ma migracje (`core/save_game.gd`, VERSION 13 → 14). |
| Jaja (`state.eggs`) | słownik **rasa → liczba**, bez rodziców. | Jajo nie wie, z jakiej pary pochodzi — dziedziczenie wymaga uproszczenia (pkt 4.2). |
| Inkubator (`EggBatch`, `Chick`) | partia: rasa + liczba; pisklę: rasa, wzrost, kogut. | Pisklę dostaje cechy w chwili wyklucia — tu wpinamy dziedziczenie. |
| Kupno / sprzedaż (`Game.buy_hen`, `sell_hen`) | po rasie: „sprzedaj kurę rasy X” — gra bierze dowolną. | Trzeba: sprzedaż konkretnego ptaka + ochrona ulubionych przy sprzedaży hurtowej. |
| Psy | mają wiek i losowe życie (`dog_age`, `dog_life`, Gauss) — działa (sprawdzone 13.12). | Ten sam mechanizm dla ptaków. |
| Serwer (Supabase, jedna tabela zapisów) | wiersze fermy + wiersze rozkazów (`lis_`, `prezent_`, …) + przelewy; lista ferm czyta wszystkie zapisy. | Zgłoszenia do konkursu = nowe wiersze (`konkurs_…`); wyniki liczy workflow GitHub (jak kopia farm). |
| Automaty (GitHub Actions) | `kopia-farm`, `rozkaz-dla-fermy`, `raport-zarazy` itd., `gh` działa. | Rozstrzygnięcie konkursu = nowy workflow z harmonogramem (cron). |
| Bezpieczeństwo | zapis liczy klient (przeglądarka) — da się go podrobić (BZ1). | Cechy ptaków też da się podrobić — patrz pkt 9. |
| Wielkość stad | największe stada ok. 200–270 ptaków (kopia 12.12). | Cechy per ptak nie zwiększą zapisu ponad rozsądek (+ok. 30 B/ptak). |

Wniosek: **realne**, bez przepisywania gry od zera. Największa praca: UI
stada (wybór konkretnych ptaków) i rozstrzyganie konkursów po stronie serwera.

## 3. Cechy ptaka

Każdy ptak (kura i kogut) ma trzy cechy, poziomy **1–10**:

| Cecha | Do czego | Uwagi |
|---|---|---|
| **Siła** | walki kogutów | u kur też jest (dziedziczy się na koguty). |
| **Uroda** | konkurs piękności | kury i koguty. |
| **Odporność** | gra codzienna: mniejsza szansa zarażenia (np. −5% na poziom) | daje sens hodowli także graczom, którzy nie startują w konkursach. |

- Ptaki z obecnych zapisów i kupione w sklepie: losowo **1–3** w każdej cesze.
- Ptaki z inkubatora: z dziedziczenia (pkt 4).
- Pokazywane jako małe gwiazdki / liczby na karcie ptaka.

## 4. Hodowla i dziedziczenie

### 4.1 Zasada właściciela
**Stan od 15.3.0 (KR2, KR3, KP1, KW3):** cechy pisklęcia losuje WYKLUCIE
od pary z tej chwili, każda cecha równo z [średnia−1, średnia+1], ale
najwyżej słabszy rodzic + 1 (5+3 → 3/4; 6 tylko gdy oboje ≥ 5). Bez pary
rasy wylęg czeka. Kupione i startowe ptaki 1/1/1. W wynikach konkursu tylko
nazwy ferm („ferma bez nazwy”). Poniżej - dawny projekt.

Z koguta 3 i kury 3: najczęściej 3, czasem 2, czasem 4.

Propozycja dla każdej cechy osobno:
- baza = zaokrąglona średnia rodziców,
- rzut: **−1 (20%)**, **0 (60%)**, **+1 (20%)**,
- ograniczenie 1–10; powyżej 7 szansa na +1 maleje (np. 15% na 8, 10% na 9),
  żeby 10 było rzadkie i trzeba było na nie pracować tygodniami.

### 4.2 Problem: jaja nie znają rodziców
Jaja leżą w magazynie jako „rasa → liczba”. Propozycja (najprostsza,
czytelna dla dziecka):
- w karcie rasy gracz wybiera **parę hodowlaną**: 1 kogut + 1 kura tej rasy
  („Rodzice” — przycisk „Ustaw jako rodziców” na karcie ptaka),
- każde jajo tej rasy włożone do inkubatora dziedziczy po tej parze,
- bez ustawionej pary: rodzice = najlepszy kogut i najlepsza kura rasy
  (po sumie cech) — gracz nic nie musi robić, ale świadomy wybór pomaga,
- gdy para padnie / zostanie sprzedana — wraca automat.

Alternatywa (dokładniejsza, droższa): każde jajo z identyfikatorem matki
i ojca — wymaga przebudowy magazynu jaj i sprzedaży jaj; **nie polecam**.

## 5. Wiek i życie ptaków (anty-stagnacja)

- Każdy ptak ma wiek i losowe życie jak pies (Gauss w przedziale), czas
  zegara przy domyślnym tempie, grupa tempa nowa „starzenie”.
- Propozycja: **kury 30–60 dni**, **koguty 25–45 dni** (do ustalenia).
- Ostatnie 20% życia: „seniorka” — znosi o połowę rzadziej (opcjonalnie).
- Śmierć ze starości: wpis zbiorczy w dzienniku („3 kury odeszły ze
  starości”), bez okienka; ciało znika samo (nie zwłoki — bez zarazy).
- Zakup w sklepie: ptak w wieku 0 (dorosły od razu, jak dziś).
- Uwaga: to też zmienia ekonomię całej gry (stado trzeba odnawiać) — do
  sprawdzenia botem 24 h / dłuższym (SIM1) przed wdrożeniem.

## 6. Selekcja — nowe UI „Stado”

- Nowy panel z kurnika: lista ptaków rasy, sortowanie po urodzie / sile /
  odporności / wieku; filtr kury / koguty.
- Na karcie ptaka: cechy, wiek, „zostało ok. X dni”, przyciski
  **Sprzedaj**, **Ulubiony** (serduszko — nie sprzeda się hurtowo, lis
  i zaraza dalej mogą go zabrać), **Ustaw jako rodzica**.
- Sprzedaż hurtowa (obecne przyciski) sprzedaje najpierw **najsłabsze**
  ptaki nie-ulubione — dziś sprzedaje dowolne.
- Wydajność: lista pokazuje po 30 ptaków (stronicowanie) — stada do ~300.
- Imię ptaka (opcjonalnie, później): gracz nadaje imię wystawianemu ptakowi.

## 7. Eventy tygodniowe

### 7.1 Kalendarz (czas zegara, Polska)
| Dzień | Event | Zgłoszenia | Rozstrzygnięcie |
|---|---|---|---|
| sobota | Walki kogutów | pt 18:00 – sb 18:00 | sb 20:00 |
| niedziela | Konkurs piękności (koguty, kury) | sb 18:00 – nd 18:00 | nd 20:00 |

Godziny w nowym pliku `data/konkursy.json` (do zmiany bez kodu).

### 7.2 Zgłoszenie
- W grze baner „Jutro walki kogutów — zgłoś koguta!” (od piątku).
- Gracz wybiera 1 ptaka na kategorię. Ptak **zostaje na fermie** (dalej
  znosi), ale nie można go sprzedać do końca eventu.
- Zapis zgłoszenia: wiersz `konkurs_<rrrr-mm-dd>_<kategoria>_<kod>` z kopią
  cech ptaka (rasa, płeć, siła/uroda, id ptaka, nazwa fermy).

### 7.3 Rozstrzygnięcie
- Workflow GitHub „Konkurs” (cron sb/nd 20:00): czyta zgłoszenia, sprawdza
  je z aktualnym zapisem fermy (czy ptak istnieje, czy cechy się zgadzają),
  układa ranking: wyższy poziom wygrywa; remis — **jury losuje** (ziarno
  losowania zapisane w wyniku, żeby dało się sprawdzić).
- Walki: drabinka turniejowa (pary losowe, wygrywa wyższa siła, remis —
  los) — ładniej wygląda niż sama lista; wynik ten sam co ranking + los.
- Wynik: wiersz `wyniki_<data>_<kategoria>` + nagrody jako zwykłe rozkazy
  `prezent` (pieniądze) — mechanizm już istnieje.

### 7.4 Nagrody (propozycja)
| Miejsce | Pieniądze | Inne |
|---|---|---|
| 1 | 5000 zł | puchar w osiągnięciach, korona przy nazwie fermy na liście ferm do następnego eventu |
| 2 | 2500 zł | medal srebrny |
| 3 | 1000 zł | medal brązowy |
| każdy uczestnik | 100 zł | — |

Bez śmierci i ran w walkach (gra dla dzieci) — przegrany kogut wraca cały.

### 7.5 Ekran wyników
- Okienko przy wejściu po evencie: podium (3 ptaki z portretami rasy, nazwy
  ferm), miejsce gracza.
- Nowa zakładka w osiągnięciach: „Konkursy” — historia pucharów fermy.

## 8. Zmiany w danych i zapisie

- `Chicken`: `id` (krótki), `str`, `beauty`, `res`, `age`, `life`, `fav`.
- `Chick`: te same cechy (z wyklucia), wiek liczony od dorosłości.
- `FarmState`: `breed_parents` {rasa: [id koguta, id kury]},
  `contest_entries`, `trophies`.
- Migracja zapisu v13 → v14: istniejące ptaki dostają losowe cechy 1–3
  i losowy wiek (0–50% życia), żeby nie padły wszystkie naraz.
- Nowe pliki danych: `data/konkursy.json` (kalendarz, nagrody, szanse
  dziedziczenia), czas życia w `data/czas.json` („starzenie”).
- Dokumentacja: OPISY w `tools/gen_dokumentacja.py` dla nowych kluczy.

## 9. Uczciwość (ważne)

Dziś zapis liczy przeglądarka gracza — ktoś obeznany może wpisać kurze
urodę 10. Bez BZ1 (konta i zapis po stronie serwera) pełnej ochrony nie ma.
Do czasu BZ1:
- workflow odrzuca zgłoszenia niemożliwe (np. poziom wyższy niż pozwala
  historia hodowli: ptak 8 bez rodziców ≥ 7),
- limit: wzrost maksymalnego poziomu na fermie najwyżej o 1 na kilka dni,
- admin widzi ranking przed ogłoszeniem i może zgłoszenie odrzucić.

## 10. Etapy wdrożenia (proponowane)

| Etap | Zakres | Ryzyko |
|---|---|---|
| 1 | Cechy ptaków + migracja + pokazywanie na karcie + odporność w zarazie | małe |
| 2 | Panel „Stado”: lista, sortowanie, sprzedaż konkretnego, ulubione, sprzedaż najsłabszych | średnie (UI) |
| 3 | Dziedziczenie + para hodowlana | małe |
| 4 | Wiek i życie ptaków (po symulacji botem) | średnie (ekonomia) |
| 5 | Konkurs piękności: zgłoszenia, workflow, wyniki, nagrody | średnie (serwer) |
| 6 | Walki kogutów (drabinka, animacja walki: dwa koguty, kurz, bez krwi) | średnie |
| 7 | Uczciwość / BZ1 | duże |

Każdy etap osobne wydanie i osobna akceptacja. Szacunkowo etapy 1–3 to
jedno większe wydanie, 4 osobno (balans), 5–6 kolejne.

## 11. Pytania do właściciela

1. Trzecia cecha „odporność” (pomaga w codziennej grze) — tak / inna?
2. Czas życia kur 30–60 dni, kogutów 25–45 dni — tak / inaczej?
3. Para hodowlana ustawiana ręcznie + automat „najlepsza para” — tak?
4. Ptak zgłoszony do konkursu zostaje na fermie (nie znika na weekend) — tak?
5. Nagrody jak w 7.4 — tak / inne kwoty?
