#!/usr/bin/env python3
"""Sklada DOKUMENTACJA_TECHNICZNA.md - dokumentacje dla programisty (13.8.0:
Markdown, dawniej .txt).

Tekst opisowy siedzi tutaj. Wszystko, co sie zmienia - wartosci konfiguracji,
tabele ras i budynkow, lista sygnalow, wersja formatu zapisu, lista
workflowow - jest czytane z plikow projektu przy kazdym uruchomieniu.

    python3 -I tools/gen_dokumentacja.py           # przegeneruj plik
    python3 -I tools/gen_dokumentacja.py --check   # tylko sprawdz

Tryb --check konczy sie bledem, gdy:
  * w balance.json albo breeds.json jest klucz bez opisu w OPISY ponizej,
  * w OPISY jest opis klucza, ktorego juz nie ma (martwy opis),
  * DOKUMENTACJA_TECHNICZNA.md nie zgadza sie z tym, co skrypt by wygenerowal.
Uzywa go GitHub Actions przed kazdym wdrozeniem.
"""

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "DOKUMENTACJA_TECHNICZNA.md"
# 13.8.0: znaczniki wierszy dla zamiany na Markdown (render_md).
P = "\x00P"
H2 = "\x00H2"
H3 = "\x00H3"
BAL = json.loads((ROOT / "data" / "balance.json").read_text(encoding="utf-8"))
# 13.7.0: czasy przeniesione do data/czas.json - dawne klucze (sekundy zegara
# przy tempie z pliku) dokladamy, zeby opisy i tabele dalej sie zgadzaly.

sys.path.insert(0, str(ROOT / "tools"))
import dane  # noqa: E402  (data/rozbudowy.json nalozone na balance - tak jak w grze)
dane.legacy_time_keys(BAL)
BAL["offline"]["scale"] = 1.0
ROZ = dane.rozbudowy()
BALX = dane.load_balance()
BREEDS = dane.load_breeds()
BACKEND = json.loads((ROOT / "data" / "backend.json").read_text(encoding="utf-8"))
SCALE = float(BAL["offline"]["scale"])
W = 78
# 15.2.0 (DOK): czasy wprost z data/czas.json (czas NATURY albo "X zegara").
CZ = dane.czas_cfg()


def zegar(sec: float) -> str:
    """Sekundy zegara -> krotko po polsku: 45 s, 12 min, 3 h 20 min, 2 d 4 h."""
    sec = float(sec)
    if sec < 90:
        return "%s s" % fmt(round(sec, 1))
    if sec < 5400:
        return "%s min" % fmt(round(sec / 60.0, 1))
    if sec < 172800:
        h, m = divmod(int(round(sec / 60.0)), 60)
        return "%d h" % h if m == 0 else "%d h %d min" % (h, m)
    d, h = divmod(int(round(sec / 3600.0)), 24)
    return "%d d" % d if h == 0 else "%d d %d h" % (d, h)


def czw(section: str, key: str, group: str) -> str:
    """'"24 h" (czas.json lis.karencja_na_starcie, tempo lis) = 19 min zegara'."""
    raw = CZ[section][key]
    src = "czas.json %s.%s" % (section, key)
    if "zegar" in str(raw):
        return "\"%s\" (%s - zegar, bez tempa)" % (raw, src)
    return "\"%s\" natury (%s, tempo %s) = %s zegara" % (raw, src, group, zegar(dane.real(group, raw)))

# ===========================================================================
# OPISY KLUCZY KONFIGURACJI
#   klucz: (jednostka, opis, gdzie uzywane)
# Jednostki czasu:
#   ZEGAR - czas rzeczywisty (to, co pokazuje zegarek)
#   GRA   - czas gry; plynie `offline.scale` razy szybciej... a konkretnie
#           1 s zegara = offline.scale s gry, wiec X s GRY = X / scale s zegara
# Klucze zaczynajace sie od "_" w plikach JSON to komentarze - gra je pomija.
# ===========================================================================
OPISY = {
    # ---------------------------------------------------------------- start
    "start.money": ("zl", "Pieniadze nowej fermy.", "Game.new_game"),
    "start.eggs": ("szt.", "Jaja w magazynie nowej fermy.", "Game.new_game"),
    "start.feed": ("kg", "Pasza w magazynie nowej fermy.", "Game.new_game"),
    "start.hens": ("lista id ras", "Kury nowej fermy - po jednym wpisie na sztuke. Id z breeds.json.",
                   "Game.new_game"),
    "start.roosters": ("lista id ras", "Koguty nowej fermy. Bez koguta danej rasy jej kury nie znosza.",
                       "Game.new_game"),
    # -------------------------------------------------------------- economy
    "economy.rooster_price_multiplier": ("mnoznik", "Cena koguta = cena kury tej samej rasy razy ta "
                                         "liczba. 2.5 oznacza 250%.", "FarmState.hen_buy_price"),
    "economy.feed_per_hen_minute": ("kg / min GRY", "Ile paszy zjada jeden dorosly ptak (kura albo "
                                    "kogut) na minute GRY. Na godzine zegara: wartosc * 60 * scale.",
                                    "FarmState.feed_per_minute, Simulation._step"),
    "economy.chick_feed_multiplier": ("mnoznik", "Pisklę zjada tyle razy wiecej niz dorosly ptak "
                                      "(0.5 = polowe).", "FarmState.feed_per_minute"),
    "economy.egg_sale_lot": ("szt.", "Ile jaj sprzedaje jedno dotkniecie przycisku w sklepie. "
                             "Najstarsze najpierw, bez wzgledu na rase. Mniej jaj niz partia = "
                             "sprzedaje resztke.", "Game.sell_eggs, Game.egg_sale_lot"),
    "offline.report_hours": ("h ZEGARA", "Po przerwie co najmniej tylu godzin gra pokazuje KRONIKE "
                             "FERMY z podsumowaniem i dziennikiem zdarzen.",
                             "Game._apply_elapsed, AwayReportPanel"),
    "economy.egg_spoil_hours": ("h ZEGARA", "Po tylu godzinach niesprzedane jajo w magazynie gnije "
                                "i znika. 0 wylacza gnicie. Wiek jaj trzyma FarmState.egg_ages.",
                                "Simulation._advance_egg_spoilage, FarmState.age_eggs"),
    # ------------------------------------------------------------------ run
    "run.max_eggs_on_ground": ("szt.", "Ile jaj moze lezec naraz na trawie do zebrania palcem. "
                               "Nadmiar idzie prosto do magazynu (o ile jest miejsce).",
                               "Simulation._lay_eggs"),
    "run.max_visible_hens": ("szt.", "Ile kur najwyzej rysujemy na wybiegu. Stado moze byc wieksze - "
                             "reszta jest w kurniku. Chroni wydajnosc na telefonach.",
                             "scenes/farm/farm.gd"),
    "run.area.x": ("px", "Lewa krawedz wybiegu we wspolrzednych sceny 1080x1920.", "scenes/farm/*"),
    "run.area.y": ("px", "Gorna krawedz wybiegu.", "scenes/farm/*"),
    "run.area.w": ("px", "Szerokosc wybiegu.", "scenes/farm/*"),
    "run.area.h": ("px", "Wysokosc wybiegu.", "scenes/farm/*"),
    "run.pickup_radius": ("px", "Dotkniecie zbiera wszystkie jaja w tym promieniu, a nie tylko jedno.",
                          "scenes/farm/ground_egg.gd"),
    # -------------------------------------------------------------- offline
    "offline.max_hours": ("h ZEGARA", "Najdluzsza przerwa rozliczana po powrocie. Dluzsza nieobecnosc "
                          "liczy sie jak ta liczba godzin.", "Game._apply_elapsed"),
    "offline.scale": ("mnoznik", "TEMPO GRY. Sekunda zegara to tyle sekund gry. 1/3 = gra plynie trzy "
                      "razy wolniej od zegara. Zmiana przelicza WSZYSTKIE czasy oznaczone GRA - "
                      "zmieniaj ostroznie.", "GameData.time_scale, wszedzie"),
    # ------------------------------------------------------------------ day
    # ------------------------------------------------------------ incubator
    "incubator.eggs_per_chick": ("szt.", "Ile jaj tej samej rasy idzie na jedno pisklę (15.0.0: 1 - "
                                 "tylko jaja ZAPLODNIONE od pary rozplodowej).",
                                 "Game.incubate"),
    "incubator.rooster_share": ("0..1", "Jaka czesc wyklutych piskląt to kogutki. 0.5 = jak w naturze, "
                                "pol na pol. Plec losowana przy wykluciu, zapisywana w pisklęciu "
                                "(\"rooster\" w zapisie).", "Chick.roll_rooster, Simulation._advance_incubator"),
    # --------------------------------------------------------------- hunger
    "hunger.grace_minutes": ("min GRY", "Po skonczeniu paszy przez tyle minut nic sie nie dzieje. "
                             "Potem zaczynaja padac kury.", "Simulation._advance_hunger"),
    "hunger.death_interval_seconds": ("s GRY", "Odstep miedzy kolejnymi padnieciami z glodu przy stadzie "
                                      "o wielkosci reference_hens. Wieksze stado pada proporcjonalnie "
                                      "szybciej: odstep = ta liczba / max(1, stado / reference_hens).",
                                      "Simulation._advance_hunger"),
    "hunger.corpse_seconds": ("s ZEGARA", "13.8.0 (A6): jak dlugo zwloki (z glodu, choroby, lisa) leza "
                              "na wybiegu - czas zegara, bez tempa (czas.json psucie."
                              "zwloki_leza_na_zegarku, doba). Lopata (Game.bury_corpses) chowa wszystkie.",
                              "core/model/corpse.gd"),
    "magic.hatch_seconds": ("s NATURY", "14.8.0 (SW1): jak dlugo tajemnicze jajo z paczki swiatecznej "
                            "siedzi w inkubatorze (czas.json swieta.wyklucie, grupa inkubacja).",
                            "Simulation._advance_magic"),
    "birds.life_seconds_min": ("s NATURY", "15.0.0 (KW1): najkrotsze zycie doroslej kury i koguta "
                               "(czas.json ptaki.zycie_min, 21 d zegara; grupa starzenie).", "BirdTraits.roll_life"),
    "birds.life_days_max": ("dni", "15.0.5 (ZY1): najdluzsze zycie w dniach zegara z czas.json (domyslne "
                            "dla ustawienia admina 'Zycie nowych kur i kogutow'; najkrotsze = 70%).",
                            "Game.bird_life_max_days"),
    "birds.life_seconds_max": ("s NATURY", "15.0.0 (KW1): najdluzsze zycie doroslego ptaka "
                               "(czas.json ptaki.zycie_max, 30 d zegara). Losowanie Gaussa, srodek "
                               "najczesciej. Po zyciu ptak pada - zwloki 'old'.", "Simulation._advance_birds"),
    "contest.hours": ("h", "15.1.0 (KW1): ile godzin trwaja zgloszenia do konkursu pieknosci; wyniki "
                      "po tym czasie (workflow konkurs-wyniki.yml co 10 min).", "ContestRules.duration"),
    "contest.prize_mult_hen": ("x ceny x3", "15.1.0 (KW1): nagrody konkursu kur - zloto, srebro, braz jako "
                               "mnoznik ceny kury wylosowanej rasy.", "ContestRules.prize"),
    "contest.prize_mult_rooster": ("x ceny x3", "15.1.0 (KW1): nagrody konkursu kogutow - mnoznik ceny "
                                   "koguta (2,5 x kura), tak by nagrody byly rowne kurom.",
                                   "ContestRules.prize"),
    "egg_market.limit_base": ("szt./dobe", "15.0.4 (SK1): ograniczony skup (przelacznik admina "
                              "'skup_limit') - dzienny limit jaj po pelnej cenie przy magazynie 0.",
                              "Game.market_limit"),
    "egg_market.limit_per_level": ("szt./dobe", "15.0.4 (SK1): o tyle rosnie limit z kazdym poziomem "
                                   "magazynu.", "Game.market_limit"),
    "egg_market.over_price_share": ("0-1", "15.0.4 (SK1): ponad limit skup placi taki ulamek pelnej "
                                    "ceny (najpierw po pelnej ida najdrozsze jaja).", "Game.sale_worth"),
    "traits.up_chance_max": ("ulamek", "15.3.1 (KR4): szansa na poziom wyzszy niz slabszy rodzic przy 1+1.",
                             "BirdTraits.up_chance"),
    "traits.up_chance_min": ("ulamek", "15.3.1 (KR4): ta sama szansa przy 19+19 (miedzy nimi rowno).",
                             "BirdTraits.up_chance"),
    "traits.down_chance": ("ulamek", "15.3.1 (KR4): szansa na poziom nizszy o 1 niz slabszy rodzic (gdy mozliwy).",
                           "BirdTraits.weights"),
    "traits.resist_per_level_high": ("ulamek", "15.3.1 (KR4): przyrost odpornosci na poziom od resist_high_from.",
                                     "BirdTraits.resist_chance"),
    "traits.resist_high_from": ("poziom", "15.3.1 (KR4): od tego poziomu odpornosc rosnie o resist_per_level_high.",
                                "BirdTraits.resist_chance"),
    "traits.resist_max": ("ulamek", "15.3.1 (KR4): najwyzsza szansa odporności (poziom 20 = 90%).",
                          "BirdTraits.resist_chance"),
    "traits.level_min": ("poziom", "15.0.0 (KW1): najnizszy poziom cechy (sila, uroda, odpornosc).", "BirdTraits"),
    "traits.level_max": ("poziom", "15.0.0 (KW1): najwyzszy poziom cechy.", "BirdTraits"),
    "traits.start_min": ("poziom", "15.0.0 (KW1): kupione ptaki i ptaki ze starych zapisow - "
                         "najnizszy losowany poziom cechy.", "BirdTraits.roll_start"),
    "traits.start_max": ("poziom", "15.0.0 (KW1): jw. - najwyzszy losowany poziom.", "BirdTraits.roll_start"),
    "traits.resist_per_level": ("0-1", "15.0.0 (KW1): kazdy poziom odpornosci ponad 1 - tyle szansy, ze "
                                "kura nie zlapie zarazy (i jest odporna do konca zycia). Klatwa / "
                                "zaraza admina (pierce) to omija; pierwsza chora ogniska zawsze choruje.",
                                "Simulation._spread_outbreak"),
    "paruvex.stand_seconds": ("s", "14.9.0 (PV4): ile sekund auto Paruvexu stoi na wybiegu i laduje zwloki "
                              "po jednej (5 min).", "Game._paruvex_loading_tick"),
    "fire.burn_seconds": ("s NATURY", "14.7.0 (PZ1): jak dlugo plonie budynek, zanim splonie calkiem "
                          "(czas.json pozar.plonie, grupa tempa budowy).", "Simulation._advance_fire"),
    "fire.truck_min": ("s NATURY", "14.7.0 (PZ1): najkrotszy dojazd strazy po telefonie 998 "
                       "(pozar.straz_dojazd_min).", "Game.call_firefighters"),
    "fire.truck_max": ("s NATURY", "14.7.0 (PZ1): najdluzszy dojazd strazy (pozar.straz_dojazd_max).",
                       "Game.call_firefighters"),
    "fire.extinguish_min": ("s NATURY", "14.7.0 (PZ1): najkrotsze gaszenie po przyjezdzie strazy "
                            "(pozar.gaszenie_min).", "Simulation._advance_fire"),
    "fire.extinguish_max": ("s NATURY", "14.7.0 (PZ1): najdluzsze gaszenie (pozar.gaszenie_max).",
                            "Simulation._advance_fire"),
    "hunger.offline_max_share": ("0-1", "Przy nadrabianiu nieobecnosci stado moze stracic najwyzej taki "
                                 "ulamek (glod + choroba + lis RAZEM). Powrot do gry nie moze oznaczac "
                                 "pustego wybiegu.", "Simulation.advance (loss_budget)"),
    "hunger.reference_hens": ("szt.", "Wielkosc stada, dla ktorej obowiazuje goly death_interval_seconds.",
                              "Simulation._advance_hunger"),
    # -------------------------------------------------------------- disease
    "disease.death_minutes": ("min ZEGARA", "Chora kura pada po tylu minutach REALNYCH. Leku nie ma "
                              "(od 12.20).", "Simulation._advance_disease"),
    "disease.vaccine_price": ("zl", "Stala czesc ceny szczepienia calego stada (niezalezna od liczby "
                              "kur). Cena = ta liczba + vaccine_price_per_hen * zdrowe niezaszczepione.",
                              "Game.vaccine_price"),
    "disease.vaccine_price_per_hen": ("zl / szt.", "Zmienna czesc ceny szczepienia, za kazdego "
                                      "ZDROWEGO niezaszczepionego ptaka. Szczepionka nie leczy.",
                                      "Game.vaccine_price, Game.buy_vaccine"),
    "disease.grace_minutes": ("min ZEGARA", "Przez tyle minut od zalozenia fermy nikt nie choruje.",
                              "Simulation._advance_disease"),
    "disease.mcdonalds_price": ("zl", "Ile skup placi za chora kure (kazda rasa tyle samo). Jedyne "
                                "wyjscie z chora sztuka.", "Game.cull_hen, Game.mcdonalds_price"),
    "disease.roll_seconds": ("s ZEGARA", "Co tyle sekund leci kostka na wybuch choroby (gra aktywna "
                             "i w tle tak samo).", "Simulation._advance_disease"),
    "disease.rate_per_hour": ("lista [ptaki, szansa/h]", "Krzywa szansy na wybuch na GODZINE od "
                              "wielkosci stada (dorosle ptaki). Miedzy punktami liniowo, ponizej "
                              "pierwszego i powyzej ostatniego plasko. Szansa jednej kostki = "
                              "szansa/h * roll_seconds / 3600.",
                              "FarmState.disease_rate_per_hour"),
    "disease.spread_seconds": ("s ZEGARA", "W trakcie ogniska co tyle sekund zaraza przechodzi na "
                               "kolejna zdrowa, niezaszczepiona kure.", "Simulation._spread_outbreak"),
    "disease.survive_share_min": ("0-1", "Najmniejsza szansa, ze chory ptak wyzdrowieje (losowana "
                                  "raz na ognisko).", "Simulation._start_outbreak"),
    "disease.survive_share_max": ("0-1", "Najwieksza szansa wyzdrowienia (0.3 = do 30% chorych przezywa).",
                                  "Simulation._start_outbreak"),
    "disease.survive_share_step": ("0-1", "Krok losowania szansy wyzdrowienia (0.1 = 0%, 10%, 20%, 30%). "
                                   "Ozdrowialy ptak jest odporny do konca zycia (jak zaszczepiony).",
                                   "Simulation._advance_disease"),
    "disease.calm_hours_min": ("h ZEGARA", "Najkrotszy spokoj po wygasnieciu ogniska (kostka nie "
                               "rzuca).", "Simulation._end_outbreak"),
    "disease.calm_hours_max": ("h ZEGARA", "Najdluzszy spokoj po ognisku. Losowany z przedzialu "
                               "min..max.", "Simulation._end_outbreak"),
    "disease.exp_from_hens": ("ptakow", "Od tylu ptakow na fermie zaraza rosnie wykladniczo (13.1.0): "
                              "szansa wybuchu i tempo roznoszenia.", "FarmState.disease_size_factor"),
    "disease.exp_double_hens": ("ptakow", "Co tyle ptakow ponad prog szansa i tempo zarazy sie "
                                "podwajaja (15 -> 100 ptakow ok. 100x czesciej niz 20).",
                                "FarmState.disease_size_factor"),
    "disease.spread_rand_min": ("s NATURY", "14.9.0 (ZR1): w ognisku kolejna kura zaraza sie najwczesniej "
                                "po tylu sekundach (czas.json choroba.zarazanie_min, 30 min zegara).",
                                "Simulation._spread_outbreak"),
    "disease.spread_rand_max": ("s NATURY", "14.9.0 (ZR1): najpozniej po tylu (choroba.zarazanie_max, 2 h zegara). "
                                "Losowo z przedzialu; wielkosc stada i mutacja nie przyspieszaja.",
                                "Simulation._spread_outbreak"),
    "disease.mutation_chance": ("0-1", "14.9.0 (ZR1): szansa, ze gdy rasa ogniska wymrze, zaraza przeskoczy "
                                "na inna rase (inaczej ognisko sie konczy).", "Simulation._advance_disease"),
    "disease.spread_min_seconds": ("s", "Najszybsze roznoszenie: zaraza nie przechodzi czesciej niz "
                                   "co tyle sekund.", "Simulation._spread_outbreak"),
    "disease.mutation_speedup": ("x", "Po kazdym przeskoku na inna rase (mutacji) zaraza roznosi sie "
                                 "tyle razy szybciej; po pierwszym przezywa polowa mniej, po drugim "
                                 "nikt.", "Simulation._mutate_outbreak"),
    # ------------------------------------------------------------------ fox
    "fox.grace_minutes": ("min ZEGARA", "Przez tyle minut od zalozenia fermy lis nie przychodzi.",
                          "Simulation._advance_fox"),
    "fox.min_hens": ("szt.", "Przy mniejszym stadzie lis nie przychodzi.", "Simulation._advance_fox"),
    "fox.roll_minutes": ("min ZEGARA", "Co tyle minut leci kostka na przyjscie lisa - w grze i w tle "
                         "tak samo (od 12.21).", "Simulation._advance_fox"),
    "fox.chance": ("0-1", "Szansa, ze kostka przyprowadzi lisa.", "Simulation._advance_fox"),
    "fox.scare_taps": ("szt.", "Stara pula trafien palcem (sprzed 13.0.2). Zostaje jako zapas, "
                       "od 13.0.2 lisa przegania jego zycie (fox.hp_*).",
                       "Game.poke_fox"),
    "fox.hp_min": ("pkt", "Najmniejsze zycie lisa. Palec zabiera 1 pkt, pies wiecej "
                   "(pies[].obrazenia_*). Pasek nad lisem pokazuje, ile zostalo.",
                   "FarmState.roll_fox_hp, scenes/farm/fox.gd (pasek)"),
    "fox.hp_max": ("pkt", "Najwieksze zycie lisa.", "FarmState.roll_fox_hp"),
    "fox.hp_mean": ("pkt", "Srodek rozkladu Gaussa zycia lisa - tyle ma zwykle.",
                    "FarmState.roll_fox_hp"),
    "fox.hp_sd": ("pkt", "Odchylenie Gaussa zycia lisa. Im mniejsze, tym lisy bardziej podobne.",
                  "FarmState.roll_fox_hp"),
    "fox.hand_return_factor": ("mnoznik 0.01-1", "Lis przegoniony PALCEM wraca tyle razy szybciej "
                               "(odstep kostki mnozony przez te liczbe). Nie dziala, gdy ferma ma psa "
                               "albo plot.", "Simulation._advance_fox"),
    "fox.carcass_share": ("0-1", "Szansa, ze zabita przez lisa kura zostanie na wybiegu jako zwloki. "
                          "Reszte lis wynosi.", "Simulation._fox_grabs_one"),
    "fox.kill_interval_min": ("s ZEGARA", "Najkrotszy odstep miedzy kolejnymi zabitymi kurami. Kazdy "
                              "odstep losowany od nowa z przedzialu min..max.", "Simulation._advance_fox"),
    "fox.kill_interval_max": ("s ZEGARA", "Najdluzszy taki odstep.", "Simulation._advance_fox"),
    "fox.kill_share_min": ("%", "Najmniejszy lup lisa w procentach stada (13.0.4). Losowany przy wejsciu "
                           "rozkladem Gaussa i przycinany do min..max.", "FarmState.roll_fox_share"),
    "fox.kill_share_max": ("%", "Najwiekszy lup w procentach stada (100 = cale stado; zwykle tylko rzez).",
                           "FarmState.roll_fox_share"),
    "fox.kill_share_mean": ("%", "Srodek Gaussa lupu - tyle procent stada lis zabiera zwykle.",
                            "FarmState.roll_fox_share"),
    "fox.kill_share_sd": ("%", "Odchylenie Gaussa lupu w punktach procentowych.", "FarmState.roll_fox_share"),
    "fox.kill_all_seconds": ("s", "W ile mniej wiecej sekund lis zabiera caly lup. Przy duzym stadzie "
                             "odstepy kill_interval_* sa skracane, zeby sie zmiescil.",
                             "Simulation._fox_arrives (fox_kill_speed)"),
    "fox.lurk_comeback_min_minutes": ("min", "Lis wygoniony z krzakow wraca NA PEWNO (bez kostki) po "
                                      "losowym czasie min..max minut zegara.",
                                      "Game.poke_lurking_fox, Simulation._advance_fox"),
    "fox.lurk_comeback_max_minutes": ("min", "Najdluzszy czas powrotu lisa wygonionego z krzakow.",
                                      "Game.poke_lurking_fox"),
    "fox.night_chance": ("ulamek", "Noc (13.8.0): lis przychodzi najwyzej raz na noc - kostka k6, "
                         "szansa 1/6 bez wzgledu na wielkosc stada.",
                         "FarmState.night_fox_chance, Simulation._advance_fox"),
    "fox.night_coop_block_per_level": ("ulamek", "W nocy plot nie dziala i pies spi - chroni kurnik: "
                                       "tyle na poziom (poziom 1 = 10% ... 9 = 90%).",
                                       "FarmState.night_coop_block"),
    "fox.night_coop_block_top_level": ("poziom", "15.4 (MG1): poziom kurnika (liczony od 0), na ktorym ochrona w nocy "
                                       "wynosi night_coop_block_max (9 = poziom 10).", "FarmState.night_coop_block"),
    "fox.night_coop_block_above": ("ulamek", "15.4 (MG1): ile ochrony w nocy dochodzi za kazdy poziom kurnika "
                                   "powyzej night_coop_block_top_level (11: 97%, 12: 99%).", "FarmState.night_coop_block"),
    "fox.night_coop_block_max": ("ulamek", "Gorna granica ochrony kurnika w nocy (0,98 na poziomie 10 - "
                                 "lis zawsze ma 2%).", "FarmState.night_coop_block"),
    "fox.night_kill_mean": ("%", "Lis w kurniku w nocy: srodek Gaussa lupu (procent stada).",
                            "FarmState.roll_night_share"),
    "fox.night_kill_sd": ("%", "Odchylenie Gaussa nocnego lupu (punkty procentowe).",
                          "FarmState.roll_night_share"),
    "fox.night_kill_min": ("%", "15.3.0 (LS1 D): najmniejszy nocny lup (procent stada); Gauss jest "
                           "przycinany do night_kill_min..100%.", "FarmState.roll_night_share"),
    "fox.night_kill_full_chance": ("ulamek", "15.3.0 (LS1 D): szansa, ze lis w kurniku wybije cale stado.",
                                   "FarmState.roll_night_share"),
    "fox.dog_gone_wait_seconds": ("s ZEGARA (serwer)", "15.3.0 (LR1): po tylu sekundach od smierci psa ze "
                                  "starosci (bez nowego psa) zaczynaja sie godzinne losowania rzezi.",
                                  "Simulation._dog_gone_raid"),
    "fox.dog_gone_every_seconds": ("s ZEGARA (serwer)", "15.3.0 (LR1): co tyle sekund kolejne losowanie rzezi "
                                   "na fermie bez psa.", "Simulation._dog_gone_raid"),
    "fox.dog_gone_chance": ("ulamek", "15.3.0 (LR1): szansa jednego losowania - lis podchodzi pod plot i robi "
                            "rzez (plot / w nocy kurnik chroni normalnie).", "Simulation._dog_gone_raid"),
    "start.protect_days": ("dni (serwer)", "15.3.0 (OC1): nowa ferma tyle dni bez zwyklego lisa i zarazy; "
                           "konczy sie wczesniej przy psie + kurniku 3 + plocie 3.", "FarmState.protected_at"),
    "zamowienia.on": ("tak/nie", "15.3.0 (ZM1): zamowienia specjalne wlaczone.", "Game.check_special_order"),
    "zamowienia.n_base": ("szt", "15.3.0 (ZM1): N najwyzej round(n_base + n_per_level * srednia poziomow).",
                          "Game.order_size"),
    "zamowienia.n_per_level": ("szt", "15.3.0 (ZM1): przyrost N na poziom sredniej (kurnik, magazyn, "
                               "inkubator, plot; od 1).", "Game.order_size"),
    "zamowienia.min_max": ("poziom", "15.3.0 (ZM1): najwyzsza wymagana cecha.", "Game.order_options"),
    "zamowienia.n_min": ("szt", "15.3.1 (ZM2): zamowienie co najmniej na tyle ptakow (mniej - ta rasa/plec odpada).",
                         "Game.order_options"),
    "zamowienia.min_level": ("poziom", "15.3.1 (ZM2): najnizsza wymagana cecha (nizsza - zamowienie za latwe, odpada).",
                             "Game.order_options"),
    "zamowienia.breed_time_share": ("ulamek", "15.3.1 (ZM2): wyhodowane ptaki licza sie, gdy wyleg + odchow trwa "
                                    "najwyzej tyle czasu waznosci zamowienia.", "Game.order_production"),
    "zamowienia.price_factor": ("x", "15.3.0 (ZM1): zaplata = tyle razy cena ptaka w sklepie za sztuke.",
                                "Game._roll_order"),
    "fox.min_roll_real_seconds": ("s ZEGARA", "13.8.2 (L2): kostka lisa idzie z tempem gry, ale nie czesciej "
                                  "niz co tyle sekund zegara (przy tempie 48 bez znaczenia, przy 384 "
                                  "zamiast co 7,5 min - co 20 min).", "FarmState.fox_roll_floor"),
    "fox.min_comeback_real_seconds": ("s ZEGARA", "13.8.2 (L2): wyploszony z krzakow lis wraca nie szybciej niz "
                                      "po tyle (do 3 x tyle) sekund zegara.", "FarmState.roll_fox_comeback"),
    "fox.max_comebacks": ("razy", "13.8.2 (L2): ile razy z rzedu wyploszony lis wraca na pewno; przegnany "
                          "przez owczarka nie wraca na pewno.", "Game._fox_comes_back_soon"),
    "fox.unguarded_visit_factor": ("x", "13.8.0 (A9): ferma bez psa i bez plotu - wizyta lisa tyle "
                                   "razy dluzsza.", "Simulation._fox_arrives"),
    "buildings.storage.spoil_slowdown_max": ("x", "13.8.0 (A8): na najwyzszym poziomie magazynu jaja "
                                             "psuja sie tyle razy wolniej (liniowo od poziomu 0 = x1).",
                                             "FarmState.egg_spoil_slowdown"),
    "curse.cost": ("zł", "14.1.0: klatwa gracza (zaraza na inna ferme) - koszt; raz na dobe "
                   "kalendarzowa (FarmState.curse_day).", "Game.cast_curse"),
    "subsidy.per_hen": ("zl", "14.2.0 (GO1): dzienna doplata ARiMR za kazda dorosla kure.", "Game.check_subsidy"),
    "subsidy.rescue_per_coop_level": ("zl", "Pomoc interwencyjna dla fermy z 0 kur: tyle x poziom kurnika, jednorazowo (14.2.4).",
            "Game.check_subsidy"),
    "paruvex.arrive_min": ("s ZEGARA", "14.2.0 (A13): Janusz przyjezdza najwczesniej po tylu sekundach.",
            "Game.call_paruvex"),
    "paruvex.arrive_max": ("s ZEGARA", "Najpozniej po tylu sekundach.", "Game.call_paruvex"),
    "paruvex.price_per_corpse": ("zl", "Ile Paruvex placi za jedna padla kure.", "Game.paruvex_collect"),
    "fox.visit_max_minutes": ("min ZEGARA", "Bezpiecznik: lis nie zostaje dluzej, nawet gdy nie zebral "
                              "lupu (np. przez limit strat przy nadrabianiu).",
                              "FarmState.fox_visit_seconds"),
    "fox.lurk_min_seconds": ("s ZEGARA", "Najkrocej, ile lis czai sie w krzakach (gra AKTYWNA), zanim "
                             "ruszy pod plot. Przy grze w tle faza jest pomijana.",
                             "FarmState.fox_lurk_seconds, FarmFox.lurk"),
    "fox.lurk_max_seconds": ("s ZEGARA", "Najdluzej, ile lis czai sie w krzakach. Czas losowany "
                             "z przedzialu min..max.", "FarmState.fox_lurk_seconds"),
    "fox.approach_seconds": ("s ZEGARA", "Ile trwa droga lisa z krzaka pod plot. Dopiero gdy dojdzie, "
                             "plot losuje (block_chance), czy go zawroci. Wszystkie trzy na 0 "
                             "wylaczaja faze - lis wchodzi od razu.", "Simulation._fox_at_fence"),
    "fox.killed_return_multiplier": ("mnoznik", "Po ZAGRYZIENIU lisa przez psa odstep do nastepnej "
                                     "kostki jest tyle razy dluzszy.", "Simulation._advance_fox"),
    "fox.massacre_chance": ("0-1", "Szansa, ze lis, ktory wszedl na wybieg fermy BEZ psa, wybije cale "
                            "stado (rzez). Z psem nigdy.", "Simulation._fox_arrives"),
    "fox.massacre_pace_factor": ("mnoznik 0.05-1", "W rzezi odstep miedzy ofiarami jest mnozony przez "
                                 "te liczbe (lis zabija szybciej).", "Simulation._fox_kill_gap"),
    # ------------------------------------------------------------------ win
    "win.money": ("zl", "Wygrana po uzbieraniu tylu pieniedzy.", "Simulation.check_win"),
    "win.collection": ("tak/nie", "true = wygrana takze za zebranie wszystkich ras.",
                       "Simulation.check_win"),
    # -------------------------------------------------------------- buildings
    # --------------------------------------------------------------- session
    "session.require_code": ("tak/nie", "true = przy wejsciu do gry trzeba wpisac kod fermy, a stan "
                             "przychodzi z serwera. Dziala tylko przy wlaczonym backendzie.",
                             "Game.must_enter_code"),
    "session.require_code_after_minutes": ("min ZEGARA", "0 = kod przy KAZDYM wejsciu. Liczba > 0 = "
                                           "dopiero po takiej przerwie.", "Game.must_enter_code"),
}

OPISY_RAS = {
    "id": ("tekst", "Identyfikator rasy. Uzywany w zapisach graczy - NIE ZMIENIAC istniejacych."),
    "name": ("klucz tekstu", "Nazwa rasy (data/strings.csv)."),
    "desc": ("klucz tekstu", "Krotki opis w sklepie."),
    "lore": ("klucz tekstu", "Dluzszy opis w oknie nowej rasy."),
    "rarity": ("klucz tekstu", "Rzadkosc (RARITY_COMMON itp.) - tylko napis."),
    "sprite": ("sciezka res://", "Miniaturka kury (wybieg, sklep): <id>_kura_miniaturka.svg/.png "
               "(PNG 280x260 z alfa - rysowany w 2x, gra zmniejsza do 140x130)."),
    "rooster_sprite": ("sciezka res://", "Miniaturka koguta: <id>_kogut_miniaturka.svg."),
    "photo": ("sciezka res://", "Zdjecie rasy (zapasowe - plikow na razie nie ma)."),
    "portrait": ("sciezka res://", "Portret kury (<id>_kura_portret.webp, 720x720) - Osiagniecia i okno "
                 "nowej rasy. 14.0: malowane obrazy wlasciciela; 4 rasy maja jeszcze stary z "
                 "tools/gen_portraits.py."),
    "rooster_portrait": ("sciezka res://", "14.0: portret koguta (<id>_kogut_portret.webp). Opcjonalny - "
                         "Osiagniecia pokazuja kure i koguta obok siebie, gdy jest."),
    "facts": ("lista kluczy tekstu", "Trzy ciekawostki o rasie w oknie nowej rasy (sprawdzone "
              "w zrodlach)."),
    "egg_seconds": ("s ZEGARA", "Co tyle sekund zegara kura znosi jajo przy tempie z data/czas.json "
                    "(liczone z czas.json rasy.*.jaj_rocznie; w breeds.json tego pola nie ma)."),
    "eggs_per_year": ("szt./rok", "Niesnosc w naturze (czas.json rasy.*.jaj_rocznie)."),
    "egg_value": ("zl", "Cena sprzedazy jednego jaja."),
    "price": ("zl", "Cena kupna kury. Kogut = price * economy.rooster_price_multiplier."),
    "sell_price": ("zl", "Cena sprzedazy zdrowej doroslej sztuki. Zwyczajowo 70% price."),
    "incubate_seconds": ("s ZEGARA", "Czas w inkubatorze przy tempie z pliku (czas.json "
                         "rasy.*.wysiadywanie)."),
    "grow_seconds": ("s ZEGARA", "Odchow pisklecia przy tempie z pliku (czas.json rasy.*.dojrzewanie)."),
    "coop_level": ("poziom", "Od tego poziomu kurnika rasa jest w sklepie."),
    "event": ("tekst", "14.5.0: rasa z eventu (np. urodziny) - w sklepie / albumie dopiero po evencie na fermie albo po wlaczeniu przelacznika rasa_<event>."),
    "egg_tint": ("kolor #RRGGBB, opcjonalne", "Kolor skorupki jaja tej rasy na wybiegu. Brak pola = "
                 "jajo biale."),
    "feather_colors": ("lista kolorow #RRGGBB", "Kolory piór, ktore sypia sie fontanna, gdy lis "
                       "dopadnie kure tej rasy. Brak pola = biale."),
    "incubation_bonus": ("liczba, opcjonalne", "Kazda DOROSLA kura tej rasy na fermie przyspiesza "
                         "inkubator: predkosc = 1 + suma bonusow, najwyzej 2,5 raza "
                         "(FarmState.incubation_speed). Ma je jedwabista - kwoka."),
}

# ===========================================================================
L = []


# ===========================================================================
# OPISY POL data/rozbudowy.json (od 12.22). Plik do recznej edycji: polskie
# klucze, nazwy poziomow zwyklym tekstem. GameData.apply_upgrades przepisuje go
# na balance.buildings.* / balance.incubator / economy.feed_pack_*.
# ===========================================================================
OPISY_ROZ = {
    "kurnik[].poziom": ("nr", "Numer poziomu, 0 = start. Kolejne liczby od 0 - inaczej gra zglasza "
                        "blad (test).", "GameData.apply_upgrades"),
    "kurnik[].nazwa": ("tekst", "Nazwa poziomu kurnika, pokazywana w panelu i kronice.", "panel kurnika"),
    "kurnik[].cena": ("zl", "Cena przejscia NA ten poziom (poziom 0: pomijana).", "Game.upgrade_building"),
    "kurnik[].budowa": ("czas NATURY", "Ile trwa budowa (np. \"4 h\"); na zegarku / tempo "
                        "(tempo_gry x tempo.budowy z czas.json). Przy tempie 48: 5-60 min, rosnaco - test. "
                            "Placi sie od razu, w trakcie budynek dziala na starym poziomie.",
                            "Simulation._advance_construction"),
    "kurnik[].miejsc": ("szt.", "Dorosle ptaki (kury i koguty), ktore mieszcza sie w kurniku.",
                        "FarmState.coop_capacity"),
    "magazyn[].pasza_kg": ("kg", "14.6.0 (PA1): najwiecej paszy w magazynie = miejsca kurnika tego samego poziomu x 20 kg (zapas na 3-4 dni pelnego kurnika). Ponad limit nie da sie dokupic.", "FarmState.feed_capacity, Game.buy_feed"),
    "magazyn[].poziom": ("nr", "Numer poziomu, 0 = start.", "GameData.apply_upgrades"),
    "magazyn[].nazwa": ("tekst", "Nazwa poziomu magazynu.", "panel magazynu"),
    "magazyn[].cena": ("zl", "Cena przejscia NA ten poziom.", "Game.upgrade_building"),
    "magazyn[].budowa": ("czas NATURY", "Czas budowy jak w kurniku.", "Simulation._advance_construction"),
    "magazyn[].jaj": ("szt.", "Limit jaj w magazynie; nadmiar przepada przy znoszeniu.",
                      "FarmState.egg_capacity"),
    "pasza_zl_kg": ("zl", "Cena kilograma paszy bez znizki.", "FarmState.feed_pack"),
    "pasza_do_kupienia[].nazwa": ("tekst", "Nazwa opakowania na przycisku paszy w sklepie (worek, "
                                  "big-bag).", "FarmState.feed_pack, panel sklepu"),
    "pasza_do_kupienia[].kg": ("kg", "Ile paszy kupuje ten przycisk.", "FarmState.feed_pack, Game.buy_feed"),
    "pasza_do_kupienia[].znizka_proc": ("%", "O ile taniej za kg niz pasza_zl_kg. Zalezy od wielkosci "
                                        "opakowania, NIE od magazynu (wlasciciel 25.11).",
                                        "GameData.apply_upgrades, FarmState.feed_pack"),
    "inkubator[].poziom": ("nr", "Numer poziomu, 0 = start.", "GameData.apply_upgrades"),
    "inkubator[].nazwa": ("tekst", "Nazwa poziomu inkubatora.", "panel inkubatora"),
    "inkubator[].cena": ("zl", "Cena przejscia NA ten poziom.", "Game.upgrade_building"),
    "inkubator[].budowa": ("czas NATURY", "Czas budowy jak w kurniku.", "Simulation._advance_construction"),
    "inkubator[].jaj": ("szt.", "Ile jaj grzeje sie naraz. Miejsca (pisklęta naraz) = jaj / "
                        "incubator.eggs_per_chick, w dol.", "FarmState.incubator_slots"),
    "plot[].poziom": ("nr", "Numer plotu, 0 = startowy plotek (14.0). Musza byc 10 (0..9) - tyle jest "
                      "grafik (tools/gen_fence.py, fence_front_N / fence_side_N).", "GameData.apply_upgrades"),
    "plot[].nazwa": ("tekst", "Nazwa plotu w panelu kurnika.", "panel kurnika"),
    "plot[].cena": ("zl", "Cena przejscia NA ten poziom (poziom 0: pomijana).", "Game.upgrade_building"),
    "plot[].budowa": ("czas NATURY", "14.0: plot sie buduje jak kurnik; czas = polowa kurnika na tym "
                      "samym poziomie (test). W trakcie dziala stary plot.", "Simulation._advance_construction"),
    "plot[].lis_zawraca_proc": ("%", "W ilu procentach podejsc lis zawraca przy plocie i w ogole nie "
                                "wchodzi.", "FarmState.fox_block_chance"),
    "pies[].poziom": ("nr", "Numer psa, od 1. Musza byc 2: kundel i owczarek (od numeru zalezy "
                      "grafika).", "GameData.apply_upgrades"),
    "pies[].nazwa": ("tekst", "Nazwa psa w panelu kurnika.", "panel kurnika"),
    "pies[].cena": ("zl", "Cena psa.", "Game.buy_dog"),
    "pies[].kurnik_od": ("poziom", "14.2.0 (PS1): od tego poziomu kurnika (1-10) pies jest w sklepie.",
            "Game.dog_allowed"),
    "pies[].probuje_co_s": ("s ZEGARA", "Co tyle sekund wizyty lisa pies rzuca kostka.",
                            "FarmState.dog_interval"),
    "pies[].przegania_proc": ("%", "Szansa, ze rzut sie uda i lis wyleci z wybiegu.",
                              "FarmState.dog_chance"),
    "pies[].zagryza_proc": ("%", "Gdy lisowi skonczy sie zycie: szansa, ze pies go ZAGRYZIE (inaczej lis ucieka). Kundle 0, owczarek i kangal 100.",
                            "FarmState.dog_kill_chance"),
    "pies[].dobiega_s": ("s", "14.3.0: po tylu sekundach pogoni pies dopada lisa - od tej chwili lis nie "
                         "zabija kur (do przegonienia albo ucieczki psa). Dziala, gdy przelacznik admina "
                         "pies_dobieg jest wlaczony (nowy tryb).", "FarmState.dog_reach_seconds, Simulation"),
    "pies[].lis_bierze_max_kur": ("szt", "14.2.7: pies, ktory ruszyl na lisa, w koncu go przegania - lis zabiera "
                                  "najwyzej tyle kur. Bez limitu, gdy pies nie uslyszy, spi (noc) albo stchorzy.",
                                  "FarmState.dog_fox_cap, Simulation._fox_arrives"),
    "pies[].lis_bierze_min_proc": ("%", "15.3.0 (LS1 B): na duzej fermie lis zabiera co najmniej tyle % stada "
                                   "(wieksze z limitu sztuk i tego procentu). Duzy kundel 4, owczarek 2,5, kangal 1.",
                                   "FarmState.dog_fox_cap"),
    "pies[].lis_bierze_max_proc": ("%", "14.2.7: to samo jako % stada (zaokraglone w gore); liczy sie mniejsza "
                                   "z dwoch granic.", "FarmState.dog_fox_cap"),
    "pies[].nie_slyszy_proc": ("%", "Szansa, ze pies w ogole nie uslyszy lisa przy danej wizycie "
                               "(stary gluchy kundel 50%). Losowane przy wejsciu lisa.",
                               "FarmState.roll_dog_visit"),
    "pies[].tchorzy_proc": ("%", "Szansa, ze pies po tchorzy_po_s sekundach pogoni sam ucieknie do budy "
                            "(maly tchorzliwy kundel 33%).", "FarmState.roll_dog_visit, Simulation"),
    "pies[].tchorzy_po_s": ("s", "Po ilu sekundach pogoni tchorzliwy pies ucieka.",
                            "FarmState.dog_quit_left"),
    "pies[].obrazenia_min": ("pkt", "Najslabsze udane ugryzienie: tyle zycia zabiera lisu. Gdy zycie "
                             "spadnie do zera, lis ucieka albo (zagryza_proc) ginie.",
                             "FarmState.dog_damage, Simulation"),
    "pies[].obrazenia_max": ("pkt", "Najmocniejsze ugryzienie (losowo rowno z przedzialu).",
                             "FarmState.dog_damage"),
    "pies[].zyje_min": ("czas", "14.2.6: najkrotsze zycie psa, np. \"7 d zegara\" = 7 dni zegara przy "
                        "DOMYSLNYM tempie (tempo gry i grupa pies skracaja / wydluzaja). Losowane przy zakupie "
                        "rozkladem Gaussa (srodek przedzialu).", "FarmState.roll_dog_life"),
    "pies[].zyje_max": ("czas", "Najdluzsze zycie psa. Po nim pies umiera (Simulation._advance_dog).",
                        "FarmState.roll_dog_life"),
}


def raw(text=""):
    L.append(text)


def rule(ch="="):
    L.append(ch * W)


def title(text):
    if L and L[-1].strip():
        L.append("")
    L.append(H2 + text)


def head(text):
    if L and L[-1].strip():
        L.append("")
    L.append(H3 + text)


def para(text, indent="  "):
    for block in text.strip("\n").split("\n\n"):
        block = " ".join(block.split())
        if not block:
            continue
        if L and L[-1].strip():
            L.append("")
        line = indent
        for word in block.split():
            if len(line) + len(word) > W and line.strip():
                L.append(P + line.rstrip())
                line = indent
            line += word + " "
        L.append(P + line.rstrip())


def block(text):
    """Tekst wstawiany znak w znak (schematy, kod, tabele)."""
    if L and L[-1].strip():
        L.append("")
    for line in text.strip("\n").split("\n"):
        L.append(line.rstrip())


def table(headers, rows, align=""):
    cols = len(headers)
    align = (align + "l" * cols)[:cols]
    widths = [len(str(h)) for h in headers]
    for r in rows:
        for i, c in enumerate(r):
            widths[i] = max(widths[i], len(str(c)))

    def line(ch):
        return "  +" + "+".join(ch * (w + 2) for w in widths) + "+"

    def row(cells):
        out = []
        for i, c in enumerate(cells):
            t = str(c)
            out.append(" " + (t.rjust(widths[i]) if align[i] == "r" else t.ljust(widths[i])) + " ")
        return "  |" + "|".join(out) + "|"

    if L and L[-1].strip():
        L.append("")
    L.append(line("="))
    L.append(row(headers))
    L.append(line("="))
    for r in rows:
        L.append(row(r))
    L.append(line("-"))


def wrap_into(text, indent):
    out, line = [], indent
    for word in text.split():
        if len(line) + len(word) > W and line.strip():
            out.append(line.rstrip())
            line = indent
        line += word + " "
    out.append(line.rstrip())
    return out


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        if abs(v - round(v)) < 1e-9:
            return "%.1f" % v
        return ("%.4f" % v).rstrip("0")
    if isinstance(v, list):
        return json.dumps(v, ensure_ascii=False)
    return str(v)


# --------------------------------------------------------------------------
def leaves(node, prefix=""):
    """Wszystkie klucze konfiguracji. Listy slownikow -> klucz[]."""
    out = []
    if isinstance(node, dict):
        for k, v in node.items():
            if k.startswith("_"):
                continue
            path = prefix + "." + k if prefix else k
            if isinstance(v, list) and v and isinstance(v[0], dict):
                fields = []
                for entry in v:
                    for f in entry:
                        if not f.startswith("_") and f not in fields:
                            fields.append(f)
                for f in fields:
                    out.append((path + "[]." + f, [e.get(f) for e in v]))
            elif isinstance(v, dict):
                out.extend(leaves(v, path))
            else:
                out.append((path, v))
    return out


def project_version():
    m = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8"))
    return m.group(1) if m else "?"


def save_version():
    m = re.search(r"^const VERSION := (\d+)", (ROOT / "core" / "save_game.gd").read_text(encoding="utf-8"), re.M)
    return m.group(1) if m else "?"


def signals():
    out = []
    for line in (ROOT / "services" / "events.gd").read_text(encoding="utf-8").splitlines():
        m = re.match(r"^signal\s+(.+)$", line.strip())
        if m:
            out.append(m.group(1))
    return out


def autoloads():
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    sec = text.split("[autoload]", 1)[1].split("\n[", 1)[0]
    return re.findall(r'^(\w+)="\*?(res://[^"]+)"', sec, re.M)


def workflows():
    out = []
    for f in sorted((ROOT / ".github" / "workflows").glob("*.yml")):
        text = f.read_text(encoding="utf-8")
        name = re.search(r"^name:\s*(.+)$", text, re.M)
        cron = re.search(r'cron:\s*"([^"]+)"', text)
        trig = []
        if cron:
            trig.append("cron " + cron.group(1) + " (UTC)")
        if re.search(r"^\s*push:", text, re.M):
            trig.append("push na main")
        if "workflow_dispatch" in text:
            trig.append("recznie")
        out.append((f.name, name.group(1).strip() if name else "?", ", ".join(trig)))
    return out


def check_keys():
    """Zwraca (brakujace opisy, martwe opisy)."""
    have = {k for k, _ in leaves(BAL)}
    missing = sorted(have - set(OPISY))
    dead = sorted(set(OPISY) - have)
    breed_fields = set()
    for b in BREEDS:
        breed_fields |= {k for k in b if not k.startswith("_")}
    roz = {k for k, _ in leaves(ROZ)}
    missing += sorted("rozbudowy.json:" + k for k in roz - set(OPISY_ROZ))
    dead += sorted("rozbudowy.json:" + k for k in set(OPISY_ROZ) - roz)
    missing += sorted("breeds.json:" + f for f in breed_fields - set(OPISY_RAS))
    dead += sorted("breeds.json:" + f for f in set(OPISY_RAS) - breed_fields)
    return missing, dead


# ===========================================================================
def build():
    L.clear()
    v = project_version()
    L.append("\x00H1")
    para("gra w wersji %s   *   format zapisu w wersji %s   *   Godot 4.7.2" % (v, save_version()))
    para("Dokument dla programisty: jak gra jest zbudowana, jak dzialaja mechaniki, co oznacza kazda "
         "liczba w konfiguracji, jak dziala serwer i jak gra trafia do graczy. Plik generuje "
         "tools/gen_dokumentacja.py - nie poprawiaj go recznie. Wszystkie wartosci w tabelach sa "
         "wziete z plikow gry w chwili generowania.")
    block("""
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
    17. Znane ryzyka i ograniczenia""")

    # ------------------------------------------------------------------ 1
    title("1. Z czego sklada sie gra")
    block("""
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
   +------------------+""")
    para("Gra to projekt Godot 4.7.2 w GDScript, eksportowany do przegladarki (WebAssembly, bez "
         "watkow, bez rozszerzen GDExtension). Uklad pionowy 1080x1920, renderer GL Compatibility. "
         "Nie ma wlasnego serwera aplikacji: gra jest zestawem plikow statycznych na GitHub Pages, "
         "a stan farm lezy w bazie PostgreSQL w Supabase, do ktorej przegladarka gada bezposrednio "
         "przez REST.")
    para("Cala logika gry dziala w przegladarce gracza. Serwer tylko przechowuje zapisy - niczego "
         "nie liczy i niczego nie sprawdza.")

    # ------------------------------------------------------------------ 2
    title("2. Katalogi i pliki")
    block("""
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
  release_notes/         co nowego w kazdej wersji""")

    # ------------------------------------------------------------------ 3
    title("3. Start gry krok po kroku")
    head("Autoloady (w tej kolejnosci tworzy je Godot)")
    table(["nazwa", "plik"], autoloads())
    para("Autoload to wezel tworzony przez silnik przed scena glowna i dostepny z kazdego skryptu po "
         "nazwie (Game.state, Cloud.push(...)). Kolejnosc ma znaczenie: Game korzysta z Cloud "
         "i Events w swoim _ready, wiec musza istniec wczesniej.")
    head("Sekwencja")
    block("""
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
                      (zasady scalania w rozdziale 11)""")
    para("Dopoki panel startowy jest otwarty, symulacja stoi (Game.pause_simulation). Czas, ktory "
         "minal, nie przepada - zostaje rozliczony po zamknieciu panelu.")

    # ------------------------------------------------------------------ 4
    title("4. Czas: natura, tempo, zegar, nieobecnosc")
    cz = dane.czas_cfg()
    para("Od 13.7.0 jest JEDEN system czasu (core/util/czas.gd, klasa Czas). Wszystkie czasy w "
         "danych - data/czas.json oraz budowa i zycie psa w data/rozbudowy.json - to czas W NATURZE. "
         "Gra liczy na prawdziwym zegarze, a kazda grupa zdarzen biegnie tempo_gry x tempo[grupa] "
         "razy szybciej niz natura.")
    block("""
  czas na zegarku  =  czas natury / (tempo_gry x tempo[grupa])
  tempo_gry z pliku = %s   (1 = jak w naturze)
  grupy: %s""" % (fmt(cz["tempo_gry"]), ",\n         ".join(
        ",".join(list(cz["tempo"].keys())[i:i + 6]) for i in range(0, len(cz["tempo"]), 6))))
    para("Stan gry trzyma liczniki w czasie natury (postep jajka, wylegu, dorastania, budowy, "
         "liczniki lisa i choroby, wiek jaj i psa). Simulation.advance(state, delta) dostaje "
         "sekundy ZEGARA; Simulation._step pyta Czas.factors_at(chwila) i kazda mechanike posuwa o "
         "krok x mnoznik jej grupy. Zmiana tempa w trakcie gry niczego nie przeskakuje.")
    para("Akcja na zywo NIE jest czasem biologicznym i idzie zawsze zwyklym zegarem: wizyta lisa, "
         "czajenie w krzakach, odstepy zabijania, proby psa. Noc to prawdziwy wschod i zachod "
         "slonca nad Polska (Daylight) - tempo jej nie zmienia. Licznik dni to dni KALENDARZOWE od "
         "zalozenia fermy (FarmState.founded_day).")
    head("Tempo od admina - dla calej gry")
    para("Ferma admina (000000), Opcje -> Tempo gry: tempo glowne i kazdej grupy osobno. "
         "\"Zapisz dla wszystkich\" dopisuje wpis {od, tempo_gry, tempo} do historii w wierszu "
         "\"ustawienia_gry\" tabeli saves. Kazda ferma pobiera go co minute (Cloud.fetch_settings) "
         "i trzyma kopie w user://ustawienia_gry.json. Dzieki historii nieobecnosc rozlicza sie "
         "odcinkami - kazdy tempem, ktore wtedy obowiazywalo. Brak wiersza = tempo z czas.json. "
         "Uwaga: wiersz da sie zmienic samym kluczem publicznym (do uszczelnienia z logowaniem).")
    para("15.2.0 (DOK): rozdzial 6 podaje czasy WPROST z data/czas.json - wartosc z pliku, grupe "
         "tempa i wynik na zegarze przy tempie z pliku. Tabele kluczy w rozdziale 7 nadal "
         "pokazuja dawne klucze w sekundach zegara (tools/dane.py legacy_time_keys - tylko dla "
         "zgodnosci tabel i podrecznika gracza); zrodlem prawdy jest data/czas.json.")
    head("Petla czasu w Game._process")
    block("""
  co klatke:  elapsed = teraz - _last_tick         (ZEGAR, Time.get_unix_time)
              Game.apply_gap(elapsed, okno_aktywne)
                okno aktywne    -> rozlicz _away_seconds + elapsed:
                                   do %s s jako gra aktywna (advance),
                                   wiecej jako nieobecnosc (_apply_elapsed)
                okno nieaktywne -> NIE liczy, tylko dopisuje do
                                   _away_seconds (dlug czasu)
              autozapis co %s s ZEGARA (Game.AUTOSAVE_SECONDS)""" % (
        _const("MAX_LIVE_STEP"), _autosave()))
    para("Dlug czasu (_away_seconds) jedzie razem z zapisem: SaveGame.to_dict(state, unpaid_seconds) "
         "zapisuje saved_at = teraz - dlug. Pole saved_at oznacza wiec OSTATNIA POLICZONA chwile "
         "gospodarstwa, a nie moment zapisu pliku. Do wersji 12.11 kazdy autozapis wbijal swiezy "
         "stempel i noc spedzona z karta w tle przepadala.")
    head("Nieobecnosc (gra w tle, zamknieta karta)")
    block("""
  przy wczytaniu zapisu:   elapsed = teraz - saved_at        (ZEGAR)
  Game._apply_elapsed:     ogranicz do offline.max_hours = %s h
                           Simulation.advance(state, elapsed,
                                              offline = true)""" % fmt(BAL["offline"]["max_hours"]))
    para("Tryb offline zmienia trzy rzeczy: (1) lis nie czai sie w krzakach, cala wizyta "
         "rozgrywa sie od razu i lis znika, bez bezpiecznika strat (od 12.21), (2) jaja ida "
         "prosto do magazynu, nie na trawe, "
         "(3) straty z glodu, choroby i lisa RAZEM sa ograniczone do hunger.offline_max_share stada "
         "(loss_budget). Lis przy grze w tle rozgrywa cala wizyte od razu - z psem, ale bez "
         "klikania (Simulation._fox_visit_offline).")
    para("Dlugi krok jest dzielony na kawalki: Simulation.STEP = 1 s zegara, przy przerwie dluzszej "
         "niz 600 s krok rosnie do najwyzej MAX_STEP = 10 s zegara.")

    # ------------------------------------------------------------------ 5
    title("5. Petla symulacji")
    para("Simulation._step(state, krok) - kolejnosc ma znaczenie i jest celowa:")
    block("""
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
  10. _lay_eggs              znoszenie jaj""")
    para("Rozbudowa kurnika, magazynu i inkubatora trwa build_minutes minut zegara (5-60). "
         "Game.upgrade_building placi od razu i wpisuje FarmState.construction[id] = [zostalo, "
         "calosc]; budynek dziala na starym poziomie. Budowa idzie takze w tle i przezywa zapis "
         "(klucz \"construction\"). Plot i pies nie maja build_minutes - sa od razu. Na fermie nad "
         "budynkiem wisi tabliczka z zegarem (farm.gd _sync_construction).")
    para("Transakcje, ktore kiedys pytaly \"na pewno?\", i cala rozbudowa to SUWAK "
         "(scenes/ui/panels/slide_button.gd, klasa SlideButton dziedziczy po Button). Zwykle "
         "dotkniecie jest polykane w _gui_input, a sygnal pressed leci dopiero po przeciagnieciu "
         "do konca - kod podlaczony do pressed nic nie wie o suwaku. Zwykle przyciski zostaly "
         "przy sprzedazy jaj, paszy i wkladaniu jaj do inkubatora (klika sie je co chwile).")
    para("Wynik Simulation.advance to slownik licznikow (eggs_laid, hatched, grown_up, died_hunger, "
         "died_disease, got_sick, fox_took, fox_arrived, fox_blocked, fox_chased, fox_killed, "
         "rotted, eggs_spoiled ...). Game zamienia go na komunikaty i sygnaly (Game._report).")

    # ------------------------------------------------------------------ 6
    title("6. Mechaniki zdarzen - szczegolowo")
    fox, dis, hun = BAL["fox"], BAL["disease"], BAL["hunger"]

    head("6.1 Znoszenie jaj")
    para("Kazda kura ma licznik since_last_egg. Odstep miedzy jajami = rok natury / "
         "czas.json rasy.<rasa>.jaj_rocznie, dzielony przez tempo jaja (tabela ras, rozdzial 7). "
         "NIE znosza: koguty, chore kury, kury rasy bez koguta, cale stado bez paszy. Jajo w grze "
         "aktywnej laduje na trawie (do run.max_eggs_on_ground), reszta i wszystko w tle - "
         "w magazynie.")
    para("15.0.5 (JZ4): magazyn ma JEDEN limit na wszystkie jaja - zwykle i zaplodnione razem "
         "(FarmState.egg_capacity; miejsce = pojemnosc - jaja - zaplodnione). Jajo, ktore sie nie "
         "miesci, przepada. Zaplodnione jaja (para rozplodowa, 15.0.0) nie ida do sprzedazy.")
    para("Gnicie: jajo w magazynie gnije po %s; lepszy magazyn spowalnia to do "
         "buildings.storage.spoil_slowdown_max razy. Sklep sprzedaje partiami po "
         "economy.egg_sale_lot (%s) - najpierw NAJSTARSZE jaja (FarmState.oldest_eggs)."
         % (czw("psucie", "jaja_psuja_sie_po", "psucie"), BAL["economy"]["egg_sale_lot"]))
    head("6.1a Pasza: dwa przyciski, znizka za wielkosc opakowania")
    para("W sklepie sa przyciski z data/rozbudowy.json -> pasza_do_kupienia (zwykle przyciski, bez "
         "suwaka). Cena = kg * pasza_zl_kg * (1 - znizka_proc/100). Magazyn ceny NIE zmienia "
         "(od 12.26). W tekstach gry nie ma slow \"rabat\" ani \"hurt\" (wlasciciel 25.11).")
    base = ROZ["pasza_zl_kg"]
    table(["opakowanie", "kg", "znizka", "zl/kg", "cena"],
          [[o["nazwa"], fmt(o["kg"]), "%s%%" % fmt(o["znizka_proc"]),
            "%.2f" % (base * (1 - o["znizka_proc"] / 100.0)),
            "%.2f" % (o["kg"] * base * (1 - o["znizka_proc"] / 100.0))]
           for o in ROZ["pasza_do_kupienia"]], "lrrrr")

    head("6.2 Pasza i glod")
    pz = CZ["pasza"]
    para("Zuzycie: dorosly ptak zjada czas.json pasza.kura_dziennie_kg (%s kg) na dobe natury "
         "x pasza.mnoznik_zuzycia (%s); pisklę pasza.piskle_czesc_porcji (%s) tego. Doba natury "
         "trwa na zegarze 24 h / tempo pasza." % (fmt(pz["kura_dziennie_kg"]), fmt(pz["mnoznik_zuzycia"]),
                                                 fmt(pz["piskle_czesc_porcji"])))
    para("Brak paszy: przez %s nic sie nie dzieje. Potem co %s / max(1, stado / "
         "hunger.reference_hens = %s) pada jedna kura." % (
        czw("pasza", "glod_karencja", "pasza"), czw("pasza", "glod_padniecie_co", "pasza"),
        fmt(hun["reference_hens"])))
    para("Bez paszy stoi tez inkubator i odchow - inaczej stado odnawialoby sie szybciej, niz "
         "gloduje. Zwloki z glodu znikaja same po %s; od lisa i zarazy leza, az ktos je pochowa, "
         "a po %s roznosza zaraze." % (czw("psucie", "zwloki_leza_na_zegarku", "zwloki"),
                                      czw("zwloki", "zaraza_po", "zwloki")))

    head("6.3 Choroba (od 12.20: ogniska)")
    ch = CZ["choroba"]
    pts = ", ".join("%s ptakow -> %s%%" % (p[0], fmt(p[1] * 100)) for p in ch["szansa_na_dobe"])
    para("Karencja: %s - nikt nie choruje." % czw("choroba", "karencja_na_starcie", "choroba"))
    para("Kostka: co %s. Szansa na DOBE natury wg wielkosci stada: %s (miedzy punktami "
         "liniowo)." % (czw("choroba", "losowanie_co", "choroba"), pts))
    para("Wybuch: losuje JEDNA rase i zaraza jej zdrowe, niezaszczepione dorosle ptaki; pierwszy "
         "od razu, kolejne co losowo %s .. %s." % (czw("choroba", "zarazanie_min", "choroba"),
                                                   czw("choroba", "zarazanie_max", "choroba")))
    para("Przebieg: chory nie znosi; po %s pada albo zdrowieje (odporny do konca zycia). Szansa "
         "wyzdrowienia %s..%s co %s (raz na ognisko). Leku BRAK - chora mozna tylko sprzedac do "
         "McDonalda za %s zl." % (czw("choroba", "smierc_chorej_po", "choroba"),
                                  fmt(dis["survive_share_min"]), fmt(dis["survive_share_max"]),
                                  fmt(dis["survive_share_step"]), fmt(dis["mcdonalds_price"])))
    para("Koniec ogniska: spokoj %s .. %s. Szczepienie: %s + %s zl za kazdego niezaszczepionego "
         "doroslego; chroni zdrowe do konca zycia, chorych NIE leczy." % (
        czw("choroba", "spokoj_po_ognisku_min", "choroba"), czw("choroba", "spokoj_po_ognisku_max", "choroba"),
        fmt(dis["vaccine_price"]), fmt(dis["vaccine_price_per_hen"])))
    para("Stan ogniska (outbreak_on, outbreak_left, outbreak_timer, outbreak_dead, outbreak_breed, "
         "outbreak_survive, outbreak_saved) i spokoj (disease_calm) ida do zapisu. Przy grze w tle "
         "zaraza staje, gdy straty plus chore dobija do loss_budget - po powrocie gracza ognisko "
         "rusza dalej. Uroki (klatwy) to rozkaz \"zaraza\"; od 15.2.0 (G4) kazdy rozkaz jest osobnym "
         "wierszem, a urok, ktory przyjdzie w czasie trwajacej zarazy, czeka na jej koniec "
         "(do 6 h od wyslania).")

    head("6.4 Lis - maszyna stanow")
    block("""
   [BRAK LISA]
       |  co klatke: fox_roll_timer += krok (ZEGAR)
       |  karencja (ponizej) i stado >= %s, inaczej czekaj
       |  odstep = losowanie (ponizej), w grze i w tle
       |           * hand_return_factor (%s), gdy ostatni lis przegoniony
       |             PALCEM i ferma nie ma ani psa, ani plotu
       |           * fox_next_multiplier (%s po zagryzieniu, potem 1)
       v  minal odstep -> kostka: chance
   [KOSTKA UDANA]
       |  randf() < block_chance plotu ? -> zawraca (fox_blocked)
       v
   [WIZYTA]  lup = PROCENT stada: Gauss kill_share_mean (%s%%), przyciety
       |     do kill_share_min..max (%s..%s%%); cale zabijanie w ok.
       |     kill_all_seconds (%s s) - przy duzym stadzie odstepy krotsze
       |     licznik trafien = scare_taps (%s)
       |     PIERWSZA kura ginie od razu
       |     kolejne co losowe kill_interval_min..max (%s..%s s ZEGARA)
       |     kazda ofiara: zwloki z szansa carcass_share (%s), inaczej znika
       |
       |  konczy wizyte to, co nastapi pierwsze:
       |     - gracz trafil scare_taps razy     -> fox_scared (hand_scared)
       |     - pies: co interval s rzut chance;  -> fox_chased
       |       przy sukcesie rzut kill_chance    -> fox_killed (rozszarpany)
       |     - lup zebrany                       -> fox_left
       |     - minelo visit_max_minutes (%s)     -> fox_left
       v
   [BRAK LISA]   (Simulation._fox_leaves zeruje caly stan wizyty)

   RZEZ: przy wejsciu na ferme BEZ psa z szansa massacre_chance (%s)
   lup = cale stado, odstepy * massacre_pace_factor (%s), wizyta
   wydluzona tak, zeby zdazyl. Przegonienie palcem ja przerywa.""" % (
        fmt(fox["min_hens"]),
        fmt(fox["hand_return_factor"]),
        fmt(fox["killed_return_multiplier"]), fmt(fox["kill_share_mean"]), fmt(fox["kill_share_min"]),
        fmt(fox["kill_share_max"]), fmt(fox["kill_all_seconds"]), fox["scare_taps"],
        fmt(fox["kill_interval_min"]), fmt(fox["kill_interval_max"]), fmt(fox["carcass_share"]),
        fmt(fox["visit_max_minutes"]), fmt(fox["massacre_chance"]), fmt(fox["massacre_pace_factor"])))
    para("Czasy lisa (data/czas.json): karencja %s; losowanie %s; przerwa po ataku %s; powrot "
         "z krzakow %s .. %s." % (
        czw("lis", "karencja_na_starcie", "lis"), czw("lis", "losowanie_co", "lis"),
        czw("lis", "przerwa_po_ataku", "lis"),
        czw("lis", "powrot_z_krzakow_min", "lis"), czw("lis", "powrot_z_krzakow_max", "lis")))
    para("Przy grze w tle ta sama wizyta jest rozgrywana natychmiast na osi czasu "
         "(_fox_visit_offline): kolejne zabojstwa i rzuty psa sa ukladane w kolejnosci ich czasow, "
         "wygrywa wczesniejsze zdarzenie. Nie ma tylko klikania.")
    para("Na raz moze byc tylko jeden lis. Scena lisa (scenes/farm/fox.gd) trzyma wlasny zegar "
         "zycia, ale zawsze slucha sygnalow fox_scared / fox_chased / fox_killed - bez tego "
         "skrocona wizyta zostawiala lisa na wybiegu (blad z 12.x: trzy niesmiertelne lisy).")

    head("6.5 Pies i plot")
    para("Plot i pies dzialaja niezaleznie. PLOT decyduje, czy lis w ogole wejdzie (block_chance). "
         "PIES skraca wizyte lisa, ktory juz wszedl. Pies stoi w FarmState.dog_level (0 = brak, "
         "1 = kundel, 2 = owczarek), plot w guard_level (0-9; 14.0: 0 = startowy plotek 10%, potem co 10% do 90%, poziom 9 = 95%). Od 14.0 plot sie BUDUJE jak kurnik (polowa jego czasu); w trakcie dziala stary plot.")
    dogs = BALX["buildings"]["dog"]["upgrades"]
    table(["poz.", "cena", "rzut co", "szansa", "zagryza"],
          [[i + 1, "%s zl" % fmt(d["price"]), "%s s" % fmt(d["interval"]),
            "%.0f%%" % (d["chance"] * 100), "%.0f%%" % (d["kill_chance"] * 100)]
           for i, d in enumerate(dogs)], "rrrrr")
    para("Nazwy psow: rozbudowy.json -> pies (rozdzial 7).")

    head("6.6 Inkubator i odchow")
    para("15.0.0: 1 jajo = 1 pisklę (incubator.eggs_per_chick = %s), miejsca inkubatora = jaja. "
         "Do inkubatora ida jaja ZAPLODNIONE od pary rozplodowej (FarmState.breed_pairs). Wylęg "
         "trwa czas.json rasy.<rasa>.wysiadywanie (tempo inkubacja), odchow "
         "rasy.<rasa>.dojrzewanie (tempo dorastanie) - wartosci na zegarze w tabeli ras, "
         "rozdzial 7. Pisklę dziedziczy cechy po parze (BirdTraits). Pisklę, dla ktorego brak "
         "miejsca w kurniku, czeka. Bez paszy oba liczniki stoja." % BAL["incubator"]["eggs_per_chick"])
    para("Starzenie (15.0.0): dorosly ptak zyje losowo %s .. %s; admin moze zmienic "
         "najdluzsze zycie nowych ptakow (15.0.5, ZY1)." % (czw("ptaki", "zycie_min", "starzenie"),
                                                         czw("ptaki", "zycie_max", "starzenie")))

    head("6.7 Wygrana")
    para("Simulation.check_win: pieniadze >= win.money (%s zl), a przy win.collection = true "
         "takze komplet ras. Wygrana ustawia state.won i pokazuje panel." % fmt(BAL["win"]["money"]))

    head("6.8 Lis w nocy (13.8.0)")
    block("""
  kiedy:     najwyzej raz na noc (FarmState.fox_night_key = Daylight.night_key)
             kostka k6: fox.night_chance (%s) bez wzgledu na stado
  plot:      NIE dziala (kury w kurniku) - Simulation._fox_at_fence
  pies:      spi (dog_off_visit = true, scena chowa psa w nocy)
  kurnik:    zatrzymuje z szansa night_coop_block() =
             min((coop_level + 1) * %s, %s)  -> poziom 10 = %s
  lup:       roll_night_share(): z szansa %s rowno 30%%, z taka sama 100%%
             (rzez), inaczej Gauss %s / %s %% przyciety do 30..100%%""" % (
        fmt(fox.get("night_chance", 0)), fmt(fox.get("night_coop_block_per_level", 0.1)),
        fmt(fox.get("night_coop_block_max", 0.98)), fmt(fox.get("night_coop_block_max", 0.98)),
        fmt(fox.get("night_kill_edge_chance", 0.05)), fmt(fox.get("night_kill_mean", 65)),
        fmt(fox.get("night_kill_sd", 15))))
    para("W dzien wszystko jak w 6.4; dodatkowo (A9) ferma bez psa i bez plotu ma wizyte "
         "fox.unguarded_visit_factor (%s) razy dluzsza." % fmt(fox.get("unguarded_visit_factor", 2)))

    head("6.9 Zaraza a szczepienie i pisklęta (13.8.0)")
    block("""
  Z1  szczepiona kura NIGDY nie choruje: _pick_for_infection pomija
      vaccinated na kazdej drodze (start, roznoszenie, mutacja, admin
      _summon_outbreak, nadrabianie w tle). Pisklęta NIE dziedzicza
      szczepienia - po dorosnieciu sa nieszczepione.
  Z2  ognisko zaczyna sie zawsze od DOROSLEJ kury (start i mutacja).
  Z3  Chick.sick: pisklę rasy ogniska zaraza sie tylko, gdy jest chora
      dorosla kura tej rasy (FarmState.has_sick_adult); losowanie rowne
      dla doroslych i pisklat. Chore pisklę nie rosnie i po
      death_seconds ZAWSZE pada (bez outbreak_survive), zwloki "disease".
      Cel ogniska (outbreak_left) liczy dorosle + pisklęta rasy.""")

    head("6.10 Drobne zasady 13.8.0")
    block("""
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
      ...023,98765), przez co naprawa wracala po kazdym wczytaniu.""")

    # ------------------------------------------------------------------ 7
    title("7. KONFIGURACJA - wszystkie zmienne")
    para("Cala liczbowa konfiguracja jest w data/balance.json i data/breeds.json. Kod nie ma "
         "wpisanych na sztywno cen ani czasow - zmiana liczby w pliku zmienia gre. Klucze "
         "zaczynajace sie od podkreslnika (\"_opis\") to komentarze; gra je pomija.")
    block("""
  JEDNOSTKI:   ZEGAR = czas rzeczywisty     GRA = czas gry (rozdzial 4)
               0-1   = prawdopodobienstwo (0.25 = 25%)
               zl, kg, szt., px - jak w nazwie""")
    para("Plik JSON nie znosi literowek: kazdy klucz w cudzyslowie, przecinek miedzy elementami, "
         "brak przecinka po ostatnim, kropka (nie przecinek) w liczbach dziesietnych. Zly plik = gra "
         "sie nie uruchomi - dlatego automat na GitHubie najpierw uruchamia testy i przy bledzie NIC "
         "nie wdraza.")
    section = None
    for key, value in leaves(BAL):
        top = key.split(".")[0]
        if top != section:
            section = top
            head("balance.json -> %s" % top)
        unit, desc, where = OPISY.get(key, ("?", "BRAK OPISU - uzupelnij tools/gen_dokumentacja.py", "?"))
        if L and L[-1].strip() and not L[-1].startswith("  --"):
            L.append("")
        L.append("  " + key)
        L.extend(wrap_into("= %s   [%s]" % (fmt(value), unit), "      "))
        L.extend(wrap_into(desc, "      "))
        L.extend(wrap_into("uzycie: " + where, "      "))

    head("rozbudowy.json - poziomy budynkow (plik do recznej edycji)")
    para("Od 12.22 wszystkie poziomy kurnika, magazynu, inkubatora, plotu i psa sa w jednym pliku "
         "data/rozbudowy.json: polskie klucze, nazwy zwyklym tekstem (bez strings.csv). Na gorze "
         "pliku jest instrukcja \"_jak_edytowac\". GameData.apply_upgrades przepisuje go przy "
         "starcie gry na balance.buildings.coop/storage/guard/dog, balance.incubator i "
         "economy.feed_options/feed_pack_size/price - reszta kodu czyta stare pola. Zly numer poziomu albo "
         "pusta nazwa = blad w tescie i nic sie nie wdraza.")
    for key, (unit, desc, where) in OPISY_ROZ.items():
        L.append("")
        L.append("  " + key + "   [%s]" % unit)
        L.extend(wrap_into(desc, "      "))
        L.extend(wrap_into("uzycie: " + where, "      "))
    head("rozbudowy.json - aktualne wartosci")
    nazwy = {"kurnik": "miejsc", "magazyn": "jaj", "inkubator": "jaj"}
    for lista, pole in nazwy.items():
        L.append("")
        L.append("  %s:" % lista.upper())
        for lv in ROZ[lista]:
            L.extend(wrap_into("%d. %s - %s %s, %s zl, %s min" % (
                lv["poziom"], lv["nazwa"], fmt(lv[pole]), pole, fmt(lv["cena"]),
                fmt(round(dane.real("budowy", lv.get("budowa", 0)) / 60.0, 1))),
                "    "))
    L.append("")
    L.append("  PLOT:")
    for lv in ROZ["plot"]:
        L.extend(wrap_into("%d. %s - %s zl, lis zawraca w %s%%, %s min" % (
            lv["poziom"], lv["nazwa"], fmt(lv["cena"]), fmt(lv["lis_zawraca_proc"]),
            fmt(round(dane.real("budowy", lv.get("budowa", 0)) / 60.0, 1))), "    "))
    L.append("")
    L.append("  PIES:")
    for lv in ROZ["pies"]:
        L.extend(wrap_into("%d. %s - %s zl, co %s s, przegania %s%%, zagryza %s%%" % (
            lv["poziom"], lv["nazwa"], fmt(lv["cena"]), fmt(lv["probuje_co_s"]),
            fmt(lv["przegania_proc"]), fmt(lv["zagryza_proc"])), "    "))

    head("breeds.json - pola kazdej rasy")
    for f, (unit, desc) in OPISY_RAS.items():
        L.append("")
        L.append("  %-18s [%s]" % (f, unit))
        L.extend(wrap_into(desc, "      "))
    head("breeds.json - aktualne wartosci")
    rows = []
    for b in BREEDS:
        rows.append([b["id"], b["price"], b["sell_price"], fmt(b["egg_value"]),
                     "%d" % b["eggs_per_year"], fmt(round(b["egg_seconds"] / 60.0, 1)),
                     fmt(round(b["incubate_seconds"] / 3600.0, 1)), fmt(round(b["grow_seconds"] / 3600.0, 1)),
                     b.get("coop_level", 0)])
    table(["id", "cena", "sprz", "jajo", "j/rok", "j.min", "wyl.h", "ros.h", "lvl"],
          rows, "lrrrrrrrr")
    para("Czasy w tej tabeli sa na ZEGARKU przy tempie z data/czas.json (tempo_gry x tempo grupy). "
         "W naturze: jaja wg jaj/rok, wyleg i dorastanie wg czas.json rasy.*.")

    head("buildings.json")
    para("Lista budynkow stojacych na fermie: id (coop, incubator, storage, shop) i klucze tekstow "
         "nazwy i opisu. Liczby budynkow sa w data/rozbudowy.json (wyzej). Wyglad "
         "budynku zmienia sie na poziomach 3 i 6 (scenes/farm/farm.gd: LOOK_STEPS, grafiki "
         "z tools/gen_buildings.py).")

    head("strings.csv")
    para("Wszystkie teksty gry: kolumna keys (klucz) i pl (tekst). Tekst z %s albo %d to szablon "
         "- liczbe wstawia kod. Po zmianie tego pliku Godot musi przeliczyc tlumaczenie: "
         "godot --headless --path . --import (automat robi to sam). Bez tego gra pokazuje stare "
         "teksty.")

    head("backend.json")
    block("""
  enabled           %s       false = gra tylko lokalnie, bez serwera
  url               %s
  api_key           sb_publishable_...  klucz PUBLIKOWALNY (rozdzial 10)
  table             %s
  timeout_seconds   %s""" % (fmt(BACKEND.get("enabled")), BACKEND.get("url"), BACKEND.get("table"),
                            BACKEND.get("timeout_seconds")))

    # ------------------------------------------------------------------ 8
    title("8. Model danych")
    head("FarmState (core/model/farm_state.gd) - najwazniejsze pola")
    block("""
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
  won / win_reason      wygrana""")
    head("Chicken (core/model/chicken.gd)")
    block("""
  breed_id, is_rooster, since_last_egg (s GRY), sick, sick_seconds (s GRY),
  vaccinated""")
    head("Sygnaly (services/events.gd)")
    for s in signals():
        L.append("  " + s)

    # ------------------------------------------------------------------ 9
    title("9. Zapis gry - format i migracje")
    para("Zapis to jeden dokument JSON (SaveGame.to_dict). Lokalnie lezy w user://save.json - w "
         "przegladarce Godot mapuje user:// na IndexedDB strony. Ten sam dokument jedzie na serwer "
         "jako pole payload. Aktualna wersja formatu: %s (SaveGame.VERSION)." % save_version())
    block("""
  {
    "version": %s,                 wersja FORMATU (nie gry)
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
  }""" % save_version())
    para("Migracje (SaveGame._migrate) podnosza stary zapis krok po kroku do aktualnej wersji: "
         "1 -> 2 inkubator, piskleta, dni; 2 -> 3 jaja wedlug rasy, choroby, glod, lis; 3 -> 4 "
         "poziomy budynkow; 4 -> 5 koguty (kazda rasa dostaje jednego w prezencie); 5 -> 6 obrona "
         "rozbita na plot i psa (stary poziom 0-5 przeliczony hojnie na pare plot+pies); 6 -> 7 piec psow zamiast dwoch; 7 -> 8 liczniki w czasie natury (13.7.0); 8 -> 9 (14.0) plot z 4 na 10 poziomow: guard_level 0/1/2/3/4 -> 0/4/6/7/9 (ta sama albo lepsza ochrona).")
    para("ZASADA: dodajesz pole do zapisu -> czytaj je w from_dict z wartoscia domyslna. Zmieniasz "
         "znaczenie istniejacego pola -> podnies SaveGame.VERSION i dopisz krok w _migrate. Zapisy "
         "graczy nie moga przestac sie wczytywac.")

    # ------------------------------------------------------------------ 10
    title("10. Serwer: Supabase od podstaw")
    head("Co to jest")
    para("Supabase to uslugowa baza PostgreSQL z gotowym interfejsem REST. Postgres to zwykla baza "
         "SQL: dane sa w tabelach, tabela ma kolumny o stalych typach, wiersze to rekordy. Supabase "
         "dodaje do niej PostgREST - program, ktory kazda tabele wystawia pod adresem HTTP. Dzieki "
         "temu gra nie potrzebuje wlasnego serwera: wysyla zwykle zapytania HTTPS prosto do bazy.")
    block("""
  projekt:  %s
  tabela:   public.%s
  panel:    https://supabase.com/dashboard -> projekt -> Table Editor""" % (BACKEND.get("url"), BACKEND.get("table")))
    head("Tabela saves")
    block("""
  kolumna      typ      znaczenie
  -----------  -------  --------------------------------------------------
  player_id    text     KOD FERMY, 6 cyfr. PRIMARY KEY = unikalny; jeden
                        wiersz na ferme. Po nim baza wie, ktory wiersz
                        nadpisac przy zapisie.
  payload      jsonb    caly zapis gry (rozdzial 9). jsonb = JSON
                        przechowywany binarnie; da sie po nim szukac SQL.
  updated_at   bigint   czas ostatniego zapisu, unix (sekundy). MUSI byc
                        bigint - gra wysyla liczbe, kolumna timestamptz
                        odrzucilaby zapis kodem 400.""")
    para("Pelna definicja tabeli i polityk: docs/supabase.sql (wklejana w Supabase -> SQL Editor -> "
         "Run).")
    head("Klucze i bezpieczenstwo (RLS)")
    para("Supabase daje dwa rodzaje kluczy. Klucz PUBLIKOWALNY (sb_publishable_..., dawniej anon) "
         "jest przeznaczony do siedzenia w aplikacji u gracza - jest w data/backend.json i w kazdej "
         "kopii gry. Klucz SEKRETNY (sb_secret_..., dawniej service_role) omija wszystkie "
         "zabezpieczenia i NIGDY nie moze trafic do repozytorium ani do gry.")
    para("Co wolno kluczowi publikowalnemu, decyduje RLS (Row Level Security) - reguly zapisane "
         "w bazie przy tabeli. Bez zadnej polityki tabela jest dla niego zamknieta: odczyt zwraca "
         "pusta liste, zapis konczy sie 401/403. Tabela saves ma trzy polityki dla roli anon: "
         "SELECT using (true), INSERT with check (true), UPDATE using (true). DELETE nie ma "
         "- przez API nie da sie skasowac fermy.")
    para("W praktyce znaczy to: KAZDY, kto ma klucz z gry, moze przeczytac WSZYSTKIE fermy i "
         "nadpisac dowolna z nich. To swiadomy kompromis (gra bez logowania, kod fermy jako "
         "jedyny identyfikator). Ochrona przed utrata danych to codzienne kopie (rozdzial 13). "
         "Uwaga: komentarz w dawnym tools/supabase_setup.sql twierdzil kiedys, ze polityki nie pozwalaja "
         "listowac cudzych farm - to nieprawda, using (true) pozwala.")
    head("Zapytania, ktore wysyla gra (services/cloud.gd)")
    block("""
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
    -> 201 albo 204 = zapisane""")
    head("To samo z wiersza polecen (curl)")
    block("""
  URL=%s
  KEY=$(python3 -c "import json;print(json.load(
        open('data/backend.json'))['api_key'])")

  # jedna ferma
  curl -s "$URL/rest/v1/saves?player_id=eq.130090&select=payload" \\
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY"

  # lista wszystkich kodow z data zapisu
  curl -s "$URL/rest/v1/saves?select=player_id,updated_at" \\
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY\"""" % BACKEND.get("url"))
    head("Przydatne SQL (Supabase -> SQL Editor)")
    block("""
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
   where player_id = '130090';""")
    para("Operator ->> wyciaga pole JSON jako tekst, -> jako JSON; jsonb_set podmienia jedno pole. "
         "Uwaga przy recznej edycji: otwarta u gracza gra przy nastepnym autozapisie nadpisze zmiane "
         "swoim stanem. Gracz musi miec zamknieta gre, a po zmianie wczytac ferme kodem.")
    head("Darmowy plan i keepalive")
    para("Darmowy projekt Supabase jest wstrzymywany po tygodniu bez ruchu. Workflow "
         "supabase-keepalive.yml raz dziennie robi jedno zapytanie, zeby do tego nie doszlo. "
         "Wstrzymany projekt wznawia sie recznie w panelu Supabase - dane nie gina.")
    head("Odtwarzanie fermy z kopii")
    block("""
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
  curl -s -X POST "$URL/rest/v1/saves?on_conflict=player_id" \\
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY" \\
       -H "Content-Type: application/json" \\
       -H "Prefer: resolution=merge-duplicates,return=minimal" \\
       --data @/tmp/przywroc.json""")
    para("Gracz musi miec zamknieta gre, a potem wczytac ferme kodem. Z tego srodowiska (Claude) "
         "adres supabase.co jest zablokowany - takie operacje robi sie z wlasnego komputera albo "
         "przez workflow GitHub Actions.")

    # ------------------------------------------------------------------ 11
    title("11. Synchronizacja z serwerem")
    head("Kiedy gra wysyla stan (Game.save -> Cloud.push)")
    block("""
  - autozapis co %s s ZEGARA (odliczany zegarem, nie klatkami)
  - odejscie od karty / okna (FOCUS_OUT) - natychmiast
  - zamkniecie gry, pauza aplikacji, wyjscie ze sceny
  - po kazdym wczytaniu fermy z serwera
  - przed przeladowaniem przy aktualizacji (Updater)""" % _autosave())
    head("Kiedy NIE wysyla (Game.may_push_to_cloud - cztery bezpieczniki)")
    block("""
  1. trwa wczytywanie fermy po kodzie (_force_pull) - lokalny stan jest
     jeszcze stary i nadpisalby ferme, na ktora gracz czeka
  2. kod urzadzenia (Cloud.player_id) nie jest kodem, ktory ta sesja
     faktycznie zdobyla (_owned_code) - np. po nieudanym wczytaniu
  3. gracz nie przeszedl ekranu powitalnego (intro_seen = false) -
     swieza ferma po wyczyszczeniu przegladarki nie leci na serwer,
     zanim gracz wybierze "Nowa ferma" albo wpisze kod
  4. ferma jest pusta (zero ptakow, zero pieniedzy...) - pusta ferma
     nigdy nie nadpisze prawdziwej""")
    head("Zasady scalania przy odczycie (Game._on_cloud_pulled)")
    block("""
  start gry (Cloud.pull):     serwer wygrywa TYLKO gdy jego saved_at jest
                              nowszy niz lokalnego zapisu
  wpisany kod (restore):      serwer wygrywa ZAWSZE; dopiero po udanej
                              odpowiedzi urzadzenie przyjmuje ten kod
  brak fermy / brak sieci:    komunikat, stan lokalny bez zmian""")
    para("Kod fermy: 6 cyfr, losowany przy \"Nowa ferma\" (Cloud.new_player_id, %d..%d), "
         "trzymany w user://player_id.txt. Wyczyszczenie danych strony kasuje go - dlatego gracz "
         "musi zapisac kod. Zakres przyjmuje tez stare 12-znakowe kody (LEGACY_*)." % (100000, 999999))

    # ------------------------------------------------------------------ 12
    title("12. Budowanie, wdrazanie, aktualizacje w otwartych kartach")
    head("tools/build_web.sh <katalog>")
    block("""
  1. godot --export-release "Web"   -> index.html, index.js, index.wasm,
                                       index.pck, ikony, worklety audio
  2. index.wasm (~40 MB) -> gzip -> engine-<wersja Godota>.txt (~10 MB)
     GitHub Pages przyjmuje pliki do 20 MB i serwuje .txt; plik
     rozpakowuje w przegladarce tools/web/wasm_gz_loader.js
  3. index.pck -> pack-<wersja gry>.txt, wskazany w index.html (mainPack)
  4. skrypty dostaja ?v=<wersja> w adresie
  5. version.json  {"version": "<wersja gry>"}
  6. kazda podmiana jest sprawdzana grepem - brak = build przerwany""")
    para("Nazwy z numerem wersji sa po to, zeby przegladarka nie podala starej gry z pamieci "
         "podrecznej. Silnik ma w nazwie wersje GODOTA, wiec 10 MB pobiera sie tylko przy zmianie "
         "silnika.")
    head("tools/deploy_pages.sh <katalog>")
    para("Klonuje galaz gh-pages, podmienia pliki, zostawia TRZY ostatnie pack-*.txt (index.html "
         "z pamieci podrecznej sprzed kilku minut musi dalej znalezc swoj pakiet), commit, push. "
         "Zmienne: DEPLOY_REMOTE (adres repo z tokenem w Actions), DEPLOY_AUTHOR.")
    head("Aktualizacja w otwartej karcie (services/updater.gd)")
    block("""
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
     odswiezenie zamiast petli przeladowan""")
    para("Cofniecie wersji (reset galezi gh-pages na starszy commit) tez dociera do otwartych kart "
         "- updater reaguje na kazda roznice numeru, w gore i w dol.")
    head("Numer wersji")
    para("Bazowy numer siedzi w DWOCH miejscach i musza byc rowne: project.godot "
         "(config/version) i core/util/game_data.gd (VERSION). Automat na GitHubie dokleja do niego "
         "numer przebiegu (np. 12.15 -> 12.15.37) tylko w kopii do budowania - dzieki temu KAZDE "
         "wdrozenie ma inna wersje i otwarte karty zawsze je zauwaza, takze gdy zmieniles sama "
         "cene bez podbijania numeru.")

    # ------------------------------------------------------------------ 13
    title("13. GitHub Actions")
    for plik, nazwa, kiedy in workflows():
        L.append("")
        L.append("  " + plik)
        L.append("      " + nazwa)
        L.append("      uruchamia sie: " + kiedy)
    head("buduj-i-wdroz.yml - kroki")
    block("""
  1. pobierz Godota 4.7.2 i szablon web_nothreads (pamiec podreczna
     Actions - pobiera sie raz, potem z cache)
  2. godot --import            (tlumaczenia z strings.csv)
  3. gen_podrecznik.py, gen_dokumentacja.py
  4. testy logiki              -> musi byc "0 BLEDOW"
  5. test dymny (xvfb + opengl3) -> musi byc "TEST DYMNY: OK"
  6. przegenerowane PODRECZNIK/DOKUMENTACJA -> commit na main
  7. numer wersji + numer przebiegu -> build_web.sh -> deploy_pages.sh
  Ktorykolwiek krok sie wysypie = NIC nie trafia do graczy.""")
    para("Nie uruchamia sie przy zmianach w kopie/, w plikach .md/.TXT ani w samych "
         "wygenerowanych dokumentach - codzienna kopia farm nie wdraza gry. Wynik: zakladka "
         "Actions w repozytorium na GitHubie.")
    head("Pozostale")
    para("kopia-godzinowa.yml - co godzine zaszyfrowana tabela saves do prywatnego repo "
         "kury-backups (galaz godzinowe, 30 dni). Od 15.3.4 (KB1) jeden przebieg dziala ok. 5 h 45 min "
         "(kopia, czekanie do :07, kopia...) i sam uruchamia nastepce - harmonogram GitHuba nie "
         "gwarantuje godzin (w 15.3.2 kopie robily sie 3-5 razy na dobe); cron co 3 h jako zapas. "
         "Zatrzymanie lancucha: Actions -> Kopia godzinowa ferm -> Disable workflow. kopia-bazy.yml - codziennie cala baza (galaz dzienne). "
         "odtworz-z-kopii.yml - jedna ferma z tych kopii. sprawdz-ferme.yml - recznie, podajesz kod, dostajesz podsumowanie fermy "
         "i liste wszystkich farm. supabase-keepalive.yml - codzienne zapytanie podtrzymujace "
         "darmowy projekt. Wszystkie biora adres i klucz z data/backend.json.")
    head("Sekrety repozytorium i ich wymiana (rotacja)")
    para("Sekrety leza w repo kury: Settings -> Secrets and variables -> Actions. Workflowy "
         "czytaja je jako ${{ secrets.NAZWA }}; nikt (takze wlasciciel) nie zobaczy ich "
         "tresci po zapisaniu - mozna je tylko nadpisac. Nazwa sekretu: tylko wielkie litery, "
         "cyfry i podkreslenie (bez myslnikow). Tokenow i hasel NIE wkleja sie do czatu "
         "ani na zrzuty ekranu.")
    block("""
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
  wymaga wdrozenia gry.""")

    # ------------------------------------------------------------------ 14
    title("14. Testy i reguly pilnowane w konfiguracji")
    block("""
  testy logiki:  godot --headless --path . --quit-after 2000 tests/tests.tscn
                 ostatnia linia: "TESTY: N OK, 0 BLEDOW"
  test dymny:    xvfb-run -a godot --path . --rendering-driver opengl3 \\
                     --quit-after 40000 tests/smoke_ui.tscn \\
                     [-- katalog_na_zrzuty]
                 ostatnia linia: "TEST DYMNY: OK\"""")
    para("Testy logiki (~1300 sprawdzen) uruchamiaja core/ bez grafiki: zakupy, symulacje, lis, "
         "psy, choroby, glod, zapis i migracje, bezpieczniki synchronizacji, updater. Test dymny "
         "uruchamia cala gre z grafika, klika przyciski, wywoluje lisa i robi zrzuty ekranu.")
    head("Testy nie dotykaja bazy produkcyjnej (od 12.17)")
    para("Oba zestawy testow na starcie wolaja Cloud.use_test_server(), ktore podmienia adres "
         "Supabase na http://127.0.0.1:9 (nic tam nie slucha, kazde zapytanie od razu sie nie udaje), "
         "i sprawdzaja Cloud.is_test_server(). Workflow ustawia dodatkowo zmienna KURY_BEZ_SERWERA=1, "
         "ktora robi to samo juz w _ready() autoloadu Cloud. Przed 12.17 testy w CI pisaly do "
         "prawdziwej bazy - zostaly po tym fermy 399975 i 439267 (smieci) i zmieniona ferma 327733.")
    para("tests/bot_24h.tscn to tez pomiar: bot gra pierwsza dobe nowej fermy na prawdziwej logice "
         "(Simulation.advance + akcje Game) w trzech stylach - zaangazowany (sesja co 1,5 h), niedzielny "
         "(5 sesji) i maniak (16 h). Po \"--\" mozna podac katalog z innymi balance.json/breeds.json, "
         "zeby porownac dwie ekonomie. Wynik: wartosc fermy co godzine, przychody, pasza, straty, "
         "godzina pierwszego zakupu kazdego ulepszenia.")
    para("tests/fox_lab.tscn to nie test, tylko pomiar: 60 prob po 24 h na kilku fermach (bez "
         "obrony, plot, owczarek, oba), dwa style gry. Wypisuje pierwszego lisa, lisy na dobe, "
         "kury na lisa i na dobe. Trwa okolo 12 minut, nie jest uruchamiany w CI.")
    head("Reguly konfiguracji, ktore zatrzymaja wdrozenie")
    para("Od wersji 12.15 testy NIE trzymaja konkretnych cen ani czasow - mozna je zmieniac. "
         "Pilnuja tylko, zeby konfiguracja miala sens:")
    block("""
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
    w tym dokumencie""")

    # ------------------------------------------------------------------ 15
    title("15. Narzedzia w tools/")
    block("""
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
  liczyly stary czas gry; sa w historii git.""")

    # ------------------------------------------------------------------ 16
    title("16. Przepisy: typowe zmiany krok po kroku")
    head("Zmiana ceny / czasu / szansy - przez przegladarke, bez instalowania niczego")
    block("""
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
                   Popraw plik tak samo (krok 1-4).""")
    head("To samo z wlasnego komputera")
    block("""
  git pull
  (edycja data/balance.json)
  git commit -am "Psy drozsze"
  git push""")
    para("Przed pushem warto zrobic git pull: automat sam dopisuje na main przegenerowane "
         "dokumenty, wiec lokalna kopia moze byc o commit w tyle.")
    head("Nowa rasa")
    block("""
  1. data/breeds.json - nowy wpis (wszystkie pola z rozdzialu 7, nowe id)
  2. data/strings.csv - klucze name, desc, lore
  3. grafiki (konwencja wlasciciela, 14.0):
     assets/sprites/animals/<id>_kura_miniaturka.svg|png,
     <id>_kogut_miniaturka.svg, assets/portraits/<id>_kura_portret.webp,
     <id>_kogut_portret.webp
  4. testy maja na sztywno liczbe ras (17) i opis rasy w sklepie -
     do poprawy w tests/run_tests.gd""")
    head("Nowy poziom budynku")
    para("Dopisz wpis na koncu listy w data/rozbudowy.json (te same pola, kolejny numer "
         "\"poziom\"). Kurnik, magazyn, inkubator - dowolna liczba poziomow, ale testy pilnuja "
         "teraz dokladnie 10 (do poprawy w tests/run_tests.gd). Plot i pies - nie, bo maja "
         "grafike na kazdy poziom. Nie usuwaj poziomow ze srodka: zapis gry pamieta numer poziomu.")
    head("Nowe pole w zapisie gry")
    para("FarmState: nowe pole z wartoscia domyslna. SaveGame.to_dict: zapisz. SaveGame.from_dict: "
         "odczytaj z domyslna (stare zapisy go nie maja). Jesli zmieniasz znaczenie starego pola: "
         "SaveGame.VERSION + 1 i krok w _migrate. Test w run_tests.gd: zapis -> odczyt -> to samo.")
    head("Nowy tekst")
    para("Wiersz w data/strings.csv (KLUCZ,\"tekst\"), w kodzie tr(\"KLUCZ\"). Potem import "
         "(automat robi sam).")
    head("Nowa wersja Godota")
    para("Zmien 4.7.2 w .github/workflows/buduj-i-wdroz.yml (zmienna GODOT_VERSION i klucz cache). "
         "Silnik dostanie nowa nazwe pliku sam (build_web.sh czyta wersje z godot --version).")

    # ------------------------------------------------------------------ 17
    title("17. Znane ryzyka i ograniczenia")
    block("""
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
    limity miejsca i ruchu planu darmowego.""")
    raw("")
    para("Koniec dokumentu - wygenerowano z wersji %s." % v)
    return render_md(L)


def render_md(lines):
    """13.8.0: Markdown. Akapity (para) zostaja tekstem, title/head to
    naglowki ## / ###, a wszystko inne (schematy, tabele, listy wyrownane
    spacjami) idzie w bloki ``` - zeby wyrownanie przetrwalo na GitHubie."""
    out = []
    code = False

    def next_kind(i):
        for line in lines[i:]:
            if line.strip():
                return "pre" if not line.startswith("\x00") else "md"
        return "end"

    for i, line in enumerate(lines):
        if line.startswith("\x00"):
            if code:
                out.append("```")
                code = False
            if line == "\x00H1":
                out.append("# Symulator Hodowli Kurczakow - dokumentacja techniczna")
            elif line.startswith(H2):
                if out and out[-1]:
                    out.append("")
                out.append("## " + line[len(H2):])
            elif line.startswith(H3):
                if out and out[-1]:
                    out.append("")
                out.append("### " + line[len(H3):])
            else:
                out.append(line[len(P):].strip())
            continue
        if not line.strip():
            if code and next_kind(i + 1) != "pre":
                out.append("```")
                code = False
            out.append("")
            continue
        if not code:
            if out and out[-1]:
                out.append("")
            out.append("```")
            code = True
        out.append(line)
    if code:
        out.append("```")
    text = "\n".join(out)
    while "\n\n\n" in text:
        text = text.replace("\n\n\n", "\n\n")
    return text.strip("\n") + "\n"


def _const(name):
    m = re.search(r"const %s := ([0-9.]+)" % name, (ROOT / "services" / "game.gd").read_text(encoding="utf-8"))
    return m.group(1) if m else "?"


def _autosave():
    m = re.search(r"const AUTOSAVE_SECONDS := ([0-9.]+)", (ROOT / "services" / "game.gd").read_text(encoding="utf-8"))
    return m.group(1) if m else "?"


if __name__ == "__main__":
    args = sys.argv[1:]
    missing, dead = check_keys()
    bad = False
    if missing:
        print("BLAD: klucze bez opisu w tools/gen_dokumentacja.py (OPISY / OPISY_RAS):")
        for k in missing:
            print("   ", k)
        bad = True
    if dead:
        print("BLAD: opisy kluczy, ktorych nie ma juz w konfiguracji:")
        for k in dead:
            print("   ", k)
        bad = True
    text = build()
    too_long = [i + 1 for i, line in enumerate(text.splitlines()) if len(line) > W + 4]
    if too_long:
        print("BLAD: wiersze dluzsze niz %d znakow: %s" % (W, too_long[:10]))
        bad = True
    if "--check-keys" in args:
        sys.exit(1 if bad else 0)
    if "--check" in args:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print("BLAD: DOKUMENTACJA_TECHNICZNA.md jest nieaktualna - uruchom tools/gen_dokumentacja.py")
            bad = True
        sys.exit(1 if bad else 0)
    if bad:
        sys.exit(1)
    OUT.write_text(text, encoding="utf-8")
    print("zapisano %s (%d wierszy)" % (OUT.name, len(text.splitlines())))
