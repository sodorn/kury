class_name FarmState
extends RefCounted
## Stan gospodarstwa. Czyste dane: bez wezlow, bez UI, bez dostepu do plikow.

## Gotowka w zlotowkach. Ulamkowa, bo jajko moze kosztowac 40 groszy.
var money: float = 0.0
## Jaja zebrane do magazynu, policzone wedlug rasy kury, ktora je zniosla:
## {"leghorn": 12, "cemani": 2}. Rasa decyduje o cenie sprzedazy.
var eggs: Dictionary = {}
## Metryka wieku jaj: rasa -> lista wiaderek [sztuk, wiek w sekundach
## REALNYCH], od najstarszego. Liczba sztuk w `eggs` zawsze zgadza sie
## z suma wiaderek — pilnuja tego `add_egg`, `take_eggs` i `age_eggs`.
var egg_ages: Dictionary = {}
## Jaja lezace na wybiegu, w kolejnosci zniesienia. Kazdy wpis to id rasy.
var eggs_on_ground: Array[String] = []
## Pasza w kilogramach; ulamkowa, bo zuzywa sie w sposob ciagly.
var feed: float = 0.0
## Liczba dni gospodarstwa — rosnie z czasem gry, takze offline.
var days: int = 0
## 13.7.0 (wlasciciel 29.11: "dzien to dzien astronomiczny"): numer dnia
## kalendarzowego (czas polski) zalozenia fermy; `days` = ile dob minelo.
var founded_day: int = -1
## 13.8.0 (B3): czy gracz widzial samouczek. Stare zapisy - tak (true).
var tutorial_seen: bool = true
## 15.0.0: ostatnia wersja, ktorej okienko CO NOWEGO gracz zamknal X-em
## (data/nowosci.json). Pusty = jeszcze nie widzial.
var news_seen: String = ""
## 15.0.4 (SK1): ile jaj sprzedano dzis po pelnej cenie (doba czasu polskiego).
## 15.1.0 (KW1): zgloszenie do konkursu pieknosci - {"c": id konkursu,
## "bird": Chicken.to_dict() ptaka (ptak jest wtedy POZA ferma), "fee": wpisowe}.
## Pusty = brak zgloszenia.
var contest_entry: Dictionary = {}
## 15.1.0: zdobyte medale (na zawsze): [{"t": czas, "kat", "rasa", "id": nr
## ptaka, "m": miejsce 1-3, "zl": nagroda}].
var medals: Array = []
## 15.1.0: co gracz juz widzial: id konkursu -> "ogloszony"/"odwolany"/"wyniki".
var contest_seen: Dictionary = {}
var market_day: int = 0
var market_sold: int = 0
## 13.8.0 (B2c): stale godziny dnia (czas polski) zamiast slonca.
var fixed_hours: bool = false
var day_start_hour: int = 7
var day_end_hour: int = 20
## 13.8.0 (A2): dzien (day_index) ostatniej doplaty z ARiMR - raz na dobe.
var subsidy_day: int = -1
## 14.2.0 (GO1): dzien ostatniej DZIENNEJ doplaty (10 zl za kure).
var daily_subsidy_day: int = -1
## 14.2.4: pomoc interwencyjna JEDNORAZOWA - wyplacona przy tym braku kur.
## Wraca do false, gdy ferma znow ma dorosla kure.
var rescue_used: bool = false
## 14.2.0 (A12b): ktore akcje admina "na wszystkie fermy" juz wykonane
## ({"lis": unix, "zaraza": unix}).
var global_done: Dictionary = {}


## Numer dnia kalendarzowego czasu polskiego (zimowego, jak Daylight).
static func day_index(unix: float) -> int:
	return int(floor((unix + 3600.0) / 86400.0))
## 13.7.0: ile sekund ZEGARA farma istnieje w symulacji (karencje lisa
## i choroby na starcie gry).
var played_real: float = 0.0
## 13.7.0 (wlasciciel 29.11): suwak czy zwykly przycisk - osobno dla
## kazdego rodzaju akcji (Game.BUTTON_KINDS), osobno dla kazdej fermy.
var button_modes: Dictionary = {}
## 14.4.0 (JZ1): zbieranie jajek wybrane przez gracza: "" = domyslne (jak
## ustawi admin), "single" = kazde jajko osobno, "easy" = jedno dotkniecie
## zgarnia jajka w promieniu run.pickup_radius. Zapisywane.
var egg_mode: String = ""
## 14.5.0 (UR1, wlasciciel 3.12 - urodziny jego dziewczyny): event urodzinowy
## na fermie (dekoracje, paczka z prezentem). Zapisywane.
var birthday_on: bool = false
var birthday_opened: bool = false
var birthday_name: String = ""
## 14.6.0 (EV1): kiedy urodziny wlaczono (unix) - "Wylacz wszystkie eventy"
## wylacza tylko te wlaczone przed kliknieciem.
var birthday_since: float = 0.0
## 14.7.0 (KL2, wlasciciel 9.12): kto rzucil klatwe, ktora trwa (nazwa fermy
## albo "admin gry"). Pusty = brak klatwy. Znaczek na ekranie do konca zarazy.
var cursed_by: String = ""
## 15.3.0 (CZ1): wykryte przestawienia zegara w telefonie: [[czas serwera, roznica s]].
var clock_flags: Array = []
## 15.3.0 (ZG1): kiedy gracz wyslal zgloszenie bledu / pomyslu (czas serwera,
## ostatnie 10) - limit 5 na polski dzien.
var report_log: Array = []
## 15.3.0 (LR1): kiedy pies zdechl ze starosci (czas serwera; 0 = nie dotyczy)
## i ile godzinnych losowan rzezi juz bylo (od 6 h po smierci).
var dog_died_at: float = 0.0
var dog_gone_rolls: int = 0
## 15.3.0 (LR1): ten lis robi rzez (bez zapisu - ustawiane tuz przed wejsciem).
var fox_force_massacre := false
## 15.3.0 (OC1, wlasciciel 21.12): kiedy ferma powstala (czas serwera; 0 =
## stara ferma sprzed 15.3.0 - bez ochrony) i czy ochrona juz minela.
var created_at: float = 0.0
## 15.3.0 (ZM1): zamowienie specjalne - {day, at, breed, rooster, n, trait,
## min, price, status ("" czeka / pokazane "open" / "done" / "lost")} albo {}.
var order: Dictionary = {}
var protect_over := false


## 15.3.0 (OC1): nowa ferma przez 3 dni bez zwyklego lisa i zarazy. Konczy sie
## wczesniej, gdy ferma ma psa, kurnik od poziomu 3 i plot od poziomu 3.
## Admin (lis, zaraza) i klatwy dzialaja zawsze.
func protected_at(now: float) -> bool:
	if created_at <= 0.0 or protect_over:
		return false
	var days := float(GameData.balance().get("start", {}).get("protect_days", 3.0))
	if now >= created_at + days * 86400.0:
		return false
	return not protection_ready()


## Ferma gotowa na lisa: pies + kurnik 3+ + plot 3+ (poziomy jak w grze, od 1).
func protection_ready() -> bool:
	return dog_level > 0 and coop_level >= 2 and guard_level >= 2
## 14.7.0 (PZ1): pozary w toku. id budynku -> [plonie_jeszcze, straz_jedzie,
## gaszenie] - CZAS NATURY (grupa "budowy"); straz_jedzie -1 = 998 nie wezwane.
var fires: Dictionary = {}
## 14.7.0 (PZ1): budynki po pozarze. id -> "damaged" (ugaszony, nie dziala
## do odbudowy) albo "burned" (splonal - poziom 1, buduje sie na nowo).
var ruins: Dictionary = {}
## 14.9.0 (OD1, wlasciciel 11.12): poziom budynku sprzed pozaru (id -> poziom).
## Zostaje takze po spaleniu do poziomu 1 - admin moze odbudowac do niego.
var fire_levels: Dictionary = {}
## 14.8.0 (SW1): event swiateczny (jak urodziny) i jego prezenty.
var xmas_on: bool = false
var xmas_opened: bool = false
var xmas_since: float = 0.0
## Tajemnicze jaja ZEBRANE z wybiegu, czekaja na inkubator.
var magic_eggs: Array = []
## 14.8.1: jaja lezace na wybiegu po wybuchu paczki: [rodzaj, miejsce 0..6].
## Gracz zbiera je dotknieciem (bez podpowiedzi - ma sie domyslic).
var magic_ground: Array = []
## Jaja w inkubatorze: [rodzaj, zostalo CZASU NATURY (grupa inkubacja)].
var magic_incubating: Array = []
## Wyklute stworzenia (ozdoba: nie jedza, nie niosa, nie choruja).
var creatures: Array = []
## 14.8.3 (SW2, wlasciciel 10.12): jeden smok czerwono-zloty i dwa
## jednorozce - rozowy i bialy (obrazki wlasciciela).
const MAGIC_KINDS := ["smok", "jednorozec_rozowy", "jednorozec_bialy"]
## Stare rodzaje z 14.8.0-14.8.2 (zapisy) -> nowe.
const MAGIC_LEGACY := {"smok_zielony": "smok", "smok_czerwony": "smok", "smok_zloty": "smok",
		"jednorozec": "jednorozec_rozowy"}


static func magic_kind(raw: Variant) -> String:
	var k := str(raw)
	k = String(MAGIC_LEGACY.get(k, k))
	return k if k in MAGIC_KINDS else ""
## Budynki, ktore moga sie palic.
const FIRE_BUILDINGS := ["coop", "storage", "incubator"]
## 14.7.1 (OP3): ile razy szybciej idzie odbudowa ugaszonego budynku.
const REBUILD_SPEEDUP := 12.0

## Cale stado: kury i koguty razem. `Chicken.is_rooster` rozstrzyga, kto jest kim.
var chickens: Array[Chicken] = []
## 15.0.0 (KW1): nastepny wolny numer ptaka (Chicken.id).
var next_bird_id: int = 1
## 15.0.0 (KW1, wlasciciel 13.12): para rozplodowa wybrana przez gracza -
## rasa -> [id koguta, id kury]. Tylko kura z pary znosi jaja ZAPLODNIONE
## (do inkubatora); pozostale kury - jaja na sprzedaz. Bez pary nie ma
## zaplodnionych jaj. Brak automatu.
var breed_pairs: Dictionary = {}
## 15.0.0: zaplodnione jaja w magazynie: rasa -> lista cech pisklat
## ([sila, uroda, odpornosc] wylosowane przy zniesieniu). Nie sprzedaja sie.
## 15.3.8: rasa -> liczba zaplodnionych jaj w magazynie.
var fert_eggs: Dictionary = {}
## 15.0.0: zaplodnione jaja na wybiegu (w eggs_on_ground jako "z:<rasa>"),
## cechy w kolejnosci zniesienia: rasa -> lista cech.
var fert_ground: Dictionary = {}
var incubating: Array[EggBatch] = []
var chicks: Array[Chick] = []
## Zwloki lezace na wybiegu, az sie rozloza.
var corpses: Array[Corpse] = []
## Rasy, ktore gracz odblokowal i moze kupowac.
var unlocked_breeds: Array[String] = []

## Sekundy bez paszy. Po przekroczeniu `hunger.grace_minutes` kury zaczynaja padac.
var hunger_seconds: float = 0.0
## Odliczanie do nastepnej smierci z glodu, zeby stado nie padalo naraz.
var hunger_next_death: float = 0.0
## Poziom rozbudowy inkubatora: 0 to stan poczatkowy, dalej wpisy z
## `incubator.upgrades` w balance.json.
var incubator_level: int = 0
## Ile sekund gry minelo bez lisa i bez choroby, osobno dla kazdego zdarzenia.
## Szansa na zdarzenie rosnie razem z tym licznikiem, a licznik idzie do zapisu,
## zeby granie po minucie z doskoku tez sie liczylo. Klucze: "fox", "disease".
var event_dry: Dictionary = {}
## Trwajaca wizyta lisa: ile sekund jeszcze biega po wybiegu. Dopoki trwa,
## kury sa tylko zagrozone — zabiera je dopiero na koniec wizyty. Dzieki temu
## gracz, ktory akurat patrzy na ekran, ma szanse go przegonic.
## Wizyta lisa, liczona w sekundach REALNYCH. Dotad czesc pol liczyla czas
## gry, a czesc zegarek, i na tym sie przewrocilismy — tutaj wszystko, co
## dotyczy lisa i choroby, jest w czasie realnym.
var fox_visit_left: float = 0.0
## Lis czai sie w krzakach i idzie pod plot: ile sekund REALNYCH do chwili,
## w ktorej stanie pod plotem i plot rozstrzygnie, czy wejdzie. 0 = nie ma
## lisa w krzakach. Nie idzie do zapisu, tak samo jak trwajaca wizyta.
var fox_lurk_left: float = 0.0
## Ile kur lis zamierza jeszcze porwac w tej wizycie i ile sekund zostalo do
## nastepnej. Zabija po jednej przez cala wizyte, a nie wszystkie na koniec.
var fox_kill_left: int = 0
var fox_kill_timer: float = 0.0
## Co ile sekund lis siega po kolejna kure w tej wizycie.
var fox_kill_pace: float = 1.0
## Ile jeszcze trafien palcem trzeba, zeby go przegonic.
var fox_taps_left: int = 0
## 13.1.1: ile trafien w lisa czajacego sie w krzakach (0 = jeszcze nikt nie
## kliknal). Nie zapisujemy - czajenie trwa kilkanascie sekund.
var fox_lurk_taps: int = 0
## 13.0.2 (wlasciciel 27.11): ZYCIE LISA. fox_taps_left to teraz jego punkty
## zycia (palec zabiera 1, pies wiecej), fox_hp_max - ile mial na poczatku.
var fox_hp_max: int = 0
## 13.0.4: lis wygoniony z krzakow wraca NA PEWNO po tylu sekundach (zapis).
var fox_comeback_left: float = 0.0
## 13.8.2 (L2): ile razy z rzedu lis wrocil "na pewno" po wygonieniu.
var fox_comeback_streak: int = 0
## 14.4.0 (LS1): czas natury do konca przerwy po udanym ataku lisa (gdy
## porwal choc 1 ptaka). Zapisywany. 0 = brak przerwy.
var fox_rest_left: float = 0.0
## 14.4.0: liczba kur na poczatku wizyty - zeby wiedziec, czy lis cos porwal.
var fox_visit_start_count: int = -1
## 14.4.0 (regula wlasciciela 2.12): lis z panelu admina - przychodzi zawsze
## (bez plotu / kurnika, przerwy, karencji). Nie zapisywany.
var fox_forced: bool = false
## 13.0.6: czas UNIX ostatniego wykonanego rozkazu lisa od admina (zapis).
var fox_order_done: float = 0.0
## 13.0.7: to samo dla rozkazu zarazy.
var plague_order_done: float = 0.0
## 13.6.0: czas UNIX ostatniego wykonanego rozkazu kazdego innego rodzaju
## ("naprawa", "prezent"), zeby kazdy zadzialal tylko raz (zapis).
var orders_done: Dictionary = {}
## 14.1.0: identyfikatory przyjetych przesylek od graczy (przelew, pasza).
var transfers_done: Array = []
## 14.1.0: dzien (day_index) ostatniej rzuconej klatwy - raz na dobe.
var curse_day: int = -1
## 13.6.0 (wlasciciel 29.11): nazwa fermy nadana w Opcjach. Inni gracze
## widza w panelu osiagniec tylko nazwe (pusta = "Ferma Bez Nazwy").
var farm_name: String = ""
const FARM_NAME_MAX := 24


## Nazwa po oczyszczeniu: bez skrajnych spacji, bez znakow nowej linii,
## najwyzej FARM_NAME_MAX znakow.
static func clean_farm_name(raw: String) -> String:
	var name := raw.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()
	while name.contains("  "):
		name = name.replace("  ", " ")
	return name.left(FARM_NAME_MAX)
## 13.1.0 (wlasciciel 29.11): lis w nocy najwyzej raz na noc. Klucz nocy
## (dzien kalendarza wieczoru) i czas UNIX zaplanowanej nocnej wizyty
## (0 = brak). Oba w zapisie.
var fox_night_key: int = -1
var fox_night_at: float = 0.0
## 13.1.0: ile razy zaraza przeskoczyla na inna rase w tym ognisku (0-2).
var outbreak_stage: int = 0


## Mnoznik zarazy dla duzych ferm: 1 do exp_from_hens ptakow, potem
## podwaja sie co exp_double_hens ptakow (wlasciciel 29.11).
static func disease_size_factor(flock: int) -> float:
	var disease: Dictionary = GameData.balance().get("disease", {})
	var start := float(disease.get("exp_from_hens", 50))
	if float(flock) <= start:
		return 1.0
	return pow(2.0, (float(flock) - start) / maxf(1.0, float(disease.get("exp_double_hens", 15))))


## Ochrona kurnika w nocy: poziom 1 = 10% ... poziom 10 = 100%.
## 13.8.0 (wlasciciel 29.11 23:51): w nocy chroni TYLKO kurnik. Poziom
## kurnika 1..9 (coop_level 0..8) = 10..90%, poziom 10 = 98%. Nawet na
## ostatnim poziomie lis ma 2% szansy.
## 13.8.2 (wlasciciel 30.11, L2): czasy lisa ida z tempem gry, ale przy
## bardzo szybkim tempie maja dolna granice w czasie ZEGARA - inaczej przy
## tempie 384 kostka lecialaby co 7,5 min, a wypłoszony lis wracal po 15 s.
## Zwraca czas natury (mnozony dalej przez tempo grupy "lis").
static func fox_real_floor(key: String, default_real: float) -> float:
	var fox: Dictionary = GameData.balance().get("fox", {})
	# 14.2.6: sekundy zegara przy DOMYSLNYM tempie - zmiana tempa przesuwa tez
	# te granice (wszystkie czasy gry ida z tempem).
	return maxf(0.0, float(fox.get(key, default_real))) * Czas.default_factor("lis")


## Odstep miedzy kostkami lisa (czas natury): z czas.json (razy kary
## i premie z Simulation), nie krocej niz fox.min_roll_real_seconds zegara.
static func fox_roll_floor(interval_nature: float) -> float:
	return maxf(interval_nature, fox_real_floor("min_roll_real_seconds", 1200.0))


## Lis wygoniony z krzakow wraca po czas.json powrot_z_krzakow (natura), ale
## nie szybciej niz fox.min_comeback_real_seconds zegara (do 3 x tyle).
func roll_fox_comeback() -> float:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var nature := randf_range(float(fox.get("comeback_min_seconds", 5760.0)),
			float(fox.get("comeback_max_seconds", 17280.0)))
	var floor_nature := fox_real_floor("min_comeback_real_seconds", 120.0)
	return maxf(nature, randf_range(floor_nature, floor_nature * 3.0))


func night_coop_block() -> float:
	# 14.7.0 (PZ1): kurnik po pozarze nie chroni w nocy.
	if building_broken("coop"):
		return 0.0
	var fox: Dictionary = GameData.balance().get("fox", {})
	var per := float(fox.get("night_coop_block_per_level", 0.1))
	# 15.3.0 (LS1 A): poziom 10 kurnika night_coop_block_max (95%), kazdy
	# nizszy o per mniej (9: 85%, ..., 1: 5%).
	# 15.4 (MG1): poziomy 11 i 12 - po night_coop_block_above wiecej (97%, 99%).
	var top := int(fox.get("night_coop_block_top_level", 9))
	var block := float(fox.get("night_coop_block_max", 0.95)) - per * float(top - mini(coop_level, top))
	if coop_level > top:
		block += float(fox.get("night_coop_block_above", 0.02)) * float(coop_level - top)
	return clampf(block, 0.0, 0.995)


## 13.8.0: szansa lisa na te noc - kostka k6 (1/6), niezaleznie od stada.
func night_fox_chance() -> float:
	var fox: Dictionary = GameData.balance().get("fox", {})
	# Lis wylaczony w pliku (chance 0) nie przychodzi tez w nocy.
	if float(fox.get("chance", 0.3333)) <= 0.0:
		return 0.0
	return clampf(float(fox.get("night_chance", 1.0 / 6.0)), 0.0, 1.0)


## 13.8.0: lup lisa w kurniku w nocy (czesc stada 0..1). Z szansa
## night_kill_edge_chance dokladnie 30%, z taka sama 100% (cale stado),
## inaczej Gauss wokol night_kill_mean, przyciety do 30-100%.
func roll_night_share() -> float:
	var fox: Dictionary = GameData.balance().get("fox", {})
	# 15.3.0 (LS1 D, wlasciciel 21.12): Gauss wokol night_kill_mean (30%),
	# obciety do night_kill_min..100%, plus night_kill_full_chance (1%) rzezi.
	var low := clampf(float(fox.get("night_kill_min", 10)) / 100.0, 0.0, 1.0)
	if randf() < clampf(float(fox.get("night_kill_full_chance", 0.01)), 0.0, 1.0):
		return 1.0
	return clampf(randfn(float(fox.get("night_kill_mean", 65)) / 100.0,
			float(fox.get("night_kill_sd", 15)) / 100.0), low, 1.0)
## Mnoznik odstepow miedzy ofiarami przy tej wizycie (<= 1, bez zapisu).
var fox_kill_speed: float = 1.0


## 13.0.4 (wlasciciel 27.11): lup lisa to PROCENT stada - Gauss wokol
## kill_share_mean, przyciety do kill_share_min..max. Zwraca 0..1.
func roll_fox_share() -> float:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var low := clampf(float(fox.get("kill_share_min", 30)) / 100.0, 0.0, 1.0)
	var high := clampf(float(fox.get("kill_share_max", 100)) / 100.0, low, 1.0)
	return clampf(randfn(float(fox.get("kill_share_mean", 55)) / 100.0,
			float(fox.get("kill_share_sd", 15)) / 100.0), low, high)
## 13.0.2: piec psow. Przy tej wizycie lisa pies nie pomaga: stary gluchy
## kundel go nie uslyszal albo maly tchorzliwy uciekl (bez zapisu).
var dog_off_visit: bool = false
## Ile sekund jeszcze pogoni, zanim tchorzliwy kundel ucieknie; -1 = nie ucieknie.
var dog_quit_left: float = -1.0
## 14.2.7: ofiary "wstrzymane" przez psa. Pies, ktory ruszyl na lisa, w koncu
## go przegania: lis zabiera najwyzej limit rasy (lis_bierze_max_*). Gdy pies
## stchorzy w trakcie, lis odzyskuje reszte puli.
var fox_kill_extra: int = 0
## 14.3.0 (PS2): sekundy pogoni psa w tej wizycie (akcja na zywo, bez tempa).
var dog_chase_time: float = 0.0


## Losowane przy wejsciu lisa: czy pies go uslyszy i czy nie stchorzy.
func roll_dog_visit() -> void:
	dog_off_visit = false
	dog_quit_left = -1.0
	if dog_level <= 0:
		return
	var cfg := current_building_upgrade("dog")
	dog_off_visit = randf() < float(cfg.get("deaf_chance", 0.0))
	if not dog_off_visit and randf() < float(cfg.get("quit_chance", 0.0)):
		dog_quit_left = float(cfg.get("quit_after", 3.0))


## 14.2.7: najwiecej kur, ile lis zabierze, gdy pies ruszyl do pogoni;
## -1 = brak limitu (brak psa).
func dog_fox_cap(herd: int) -> int:
	if dog_level <= 0:
		return -1
	var cfg := current_building_upgrade("dog")
	var by_count := int(cfg.get("cap_hens", -1))
	var share := float(cfg.get("cap_share", -1.0))
	var cap := -1
	if by_count >= 0:
		cap = by_count
	if share >= 0.0:
		var by_share := int(ceil(share * float(herd)))
		cap = by_share if cap < 0 else mini(cap, by_share)
	# 15.3.0 (LS1 B, wlasciciel 21.12): wieksze z (limit sztuk, % stada).
	var min_share := float(cfg.get("cap_min_share", 0.0))
	if cap >= 0 and min_share > 0.0:
		cap = maxi(cap, int(ceil(min_share * float(herd))))
	return cap


## 14.3.0 (PS2): po ilu sekundach pogoni pies dopada lisa - od tej chwili
## lis nie zabija kur. INF = stary tryb (przelacznik "pies_dobieg") albo brak psa.
func dog_reach_seconds() -> float:
	if dog_level <= 0 or not Czas.switch_on("pies_dobieg"):
		return INF
	var reach := float(current_building_upgrade("dog").get("reach_seconds", -1.0))
	return reach if reach >= 0.0 else INF


## Losuje zycie lisa: Gauss (hp_mean, hp_sd) przyciety do hp_min..hp_max -
## zwykle przecietny, bardzo slaby albo bardzo mocny rzadko.
func roll_fox_hp() -> void:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var low := int(fox.get("hp_min", 5))
	var high := maxi(low, int(fox.get("hp_max", 50)))
	fox_hp_max = clampi(int(round(randfn(float(fox.get("hp_mean", 20)), float(fox.get("hp_sd", 8))))), low, high)
	fox_taps_left = fox_hp_max


## Ile punktow zycia lisa zabiera jedno udane ugryzienie obecnego psa.
func dog_damage() -> int:
	if dog_level <= 0:
		return 0
	var cfg := current_building_upgrade("dog")
	var low := int(cfg.get("damage_min", 5))
	return randi_range(low, maxi(low, int(cfg.get("damage_max", low))))
## Sekundy uzbierane do nastepnego losowania i znacznik, ze ostatnim razem
## gracz przegonil lisa recznie — wtedy wraca szybciej.
var fox_roll_timer: float = 0.0
var fox_hand_scared: bool = false
## Mnoznik odstepu do nastepnego lisa. Rosnie, gdy pies zagryzie lisa —
## zagryziony nie wraca, a nastepny dlugo sie nie pokazuje.
var fox_next_multiplier: float = 1.0
## Sekundy do nastepnej proby psa.
var dog_timer: float = 0.0
## Ile razy pokazalismy juz ostrzezenie "ta rasa potrzebuje koguta",
## osobno dla kazdej rasy. Po kilku razach gracz wie i okienko tylko
## przeszkadza.
var rooster_hints: Dictionary = {}
## Sekundy REALNE uzbierane do nastepnego rzutu kostka na nowa chorobe
## (rzut co `disease.roll_seconds`).
var disease_timer: float = 0.0
## Ognisko choroby (12.20, wlasciciel 25.11). `outbreak_left` = ile kur
## choroba jeszcze zarazi w tym ognisku; `outbreak_timer` = sekundy REALNE do
## nastepnego zarazenia; `outbreak_dead` = ile kur padlo w tym ognisku
## (do komunikatu na koniec); `outbreak_on` = ognisko trwa (sa chore albo
## zostali kandydaci do zarazenia). `disease_calm` = sekundy REALNE spokoju po
## wygasnieciu ogniska — wtedy kostka nie rzuca.
var outbreak_on: bool = false
var outbreak_left: int = 0
var outbreak_timer: float = 0.0
var outbreak_dead: int = 0
## 12.22: ognisko atakuje JEDNA rase (`outbreak_breed`); inne sa odporne.
## `outbreak_survive` = szansa, ze chory ptak wyzdrowieje (0-30%, losowana
## przy wybuchu); `outbreak_saved` = ilu wyzdrowialo w tym ognisku.
var outbreak_breed: String = ""
var outbreak_survive: float = 0.0
var outbreak_saved: int = 0
var disease_calm: float = 0.0
## 14.2.0 (C3): dziennik fermy - [unix, tekst], najstarsze pierwsze. 7 dni,
## najwyzej JOURNAL_MAX wpisow (zeby zapis na serwerze nie puchl).
## 14.3.0 (DZ1): trzeci element = 1 wazny (lis, zaraza, przesylki...) / 0 drobny
## (handel, liczniki). Przy limicie najpierw znikaja najstarsze drobne.
var journal: Array = []
const JOURNAL_MAX := 500
const JOURNAL_DAYS := 7
## 14.3.0 (DZ1): handel zbierany w paczki - jeden wpis na rodzaj co
## JOURNAL_BATCH_SECONDS: {rodzaj: {t, items {nazwa: szt}, count, money, amount}}.
var journal_batch: Dictionary = {}
const JOURNAL_BATCH_SECONDS := 300.0
## Zbiorcze wpisy na godzine: jaja, wylegi, dorosle piskleta.
var journal_hour: int = -1
var journal_counts: Dictionary = {}
## 14.2.0 (A13): Paruvex - kiedy (unix, zegar) Janusz przyjedzie po zwloki
## (0 = nikt nie jedzie).
var paruvex_eta: float = 0.0
## 14.2.0 (ZW1 / KL1): trwajace ognisko przebija szczepienie (zwloki, klatwa).
var outbreak_pierce: bool = false
## Rzez: lis, ktory wszedl na wybieg bez psa, zabija cale stado (12.20).
var fox_massacre: bool = false
## Ile kur lis zabierze, jesli nikt go nie przegoni.
var fox_pending: int = 0
## Poziomy rozbudowy budynkow: kurnik, magazyn i obrona przed lisem.
var coop_level: int = 0
var storage_level: int = 0
var guard_level: int = 0
## Budowy w toku (wlasciciel, 25.11: rozbudowa trwa jak wylęganie, 5 min do
## godziny). Klucz: id budynku ("coop", "storage", "incubator"), wartosc:
## [sekundy REALNE do konca, sekundy realne calej budowy]. W trakcie budowy
## budynek dziala na starym poziomie; nowy wchodzi po skonczeniu.
var construction: Dictionary = {}
## Pies podworzowy. Osobna sciezka od plotu: plot decyduje, czy lis wejdzie,
## pies — jak szybko wyleci i ile zdazy zabrac. Kupiony raz, zostaje.
var dog_level: int = 0
## 13.0 (wlasciciel 26.11): pies zyje ograniczony czas. Wiek i dlugosc zycia
## w sekundach ZEGARA; dlugosc losowana przy zakupie (Gauss w przedziale
## zyje_dni_min..max z data/rozbudowy.json).
var dog_age: float = 0.0
var dog_life: float = 0.0
## 14.2.0 (OS1): psy, ktore gracz kiedykolwiek mial (poziomy 1-5) - do
## statystyk w panelu osiagniec.
var dogs_owned: Array[int] = []
## Czy gracz widzial juz ekran powitalny. Dzieki temu pokazuje sie raz,
## takze komus, kto zalozyl farme przed jego dodaniem.
var intro_seen: bool = false
## Czy gra jest wygrana i z jakiego powodu ("money" albo "collection").
var won: bool = false
var win_reason: String = ""


## Tworzy stan nowej gry z sekcji "start" pliku data/balance.json.
static func from_start_config(start: Dictionary) -> FarmState:
	var state := FarmState.new()
	state.founded_day = day_index(GameClock.now())
	state.money = float(start.get("money", 0))
	state.feed = float(start.get("feed", 0))
	for breed_id: String in start.get("hens", []):
		state.chickens.append(Chicken.create(breed_id))
	# Bez koguta stado nie zniesie ani jednego jajka, wiec nowa farma dostaje go
	# razem z kurami. Inaczej gra wygladalaby na zepsuta od pierwszej minuty.
	for breed_id: String in start.get("roosters", []):
		state.chickens.append(Chicken.create_rooster(breed_id))
	var starting_eggs := int(start.get("eggs", 0))
	if starting_eggs > 0 and not state.chickens.is_empty():
		state.eggs[state.chickens[0].breed_id] = starting_eggs
	state.ensure_starting_unlocks()
	return state


## W sklepie stoja wszystkie rasy od pierwszej minuty. Bariera jest cena,
## a nie sztuczny prog — mozesz kupic Ayam Cemani na starcie, jesli tylko
## uzbierasz 8 tysiecy.
##
## Lista `unlocked_breeds` sluzy teraz do czego innego: pamieta, ktore rasy
## gracz juz mial. Dzieki temu okienko z historia rasy pokazuje sie raz,
## przy pierwszym zakupie, i nie wyskakuje przy kazdej kolejnej sztuce.
##
## 12.31: kazda rasa, ktora gracz ma w stadzie, w inkubatorze albo wsrod
## piskląt, liczy sie jako zdobyta. Startowe leghorny nigdy nie trafialy na
## liste (nie byly kupione), wiec karta leghorna byla ciemna, choc gracz od
## poczatku je hodowal. Wolane przy nowej grze i przy kazdym odczycie zapisu.
func ensure_starting_unlocks() -> void:
	for hen: Chicken in chickens:
		mark_owned(hen.breed_id)
	for batch: EggBatch in incubating:
		mark_owned(batch.breed_id)
	for chick: Chick in chicks:
		mark_owned(chick.breed_id)


## Czy gracz mial juz kiedys kure tej rasy.
func has_ever_owned(breed_id: String) -> bool:
	return unlocked_breeds.has(breed_id)


func mark_owned(breed_id: String) -> void:
	if not unlocked_breeds.has(breed_id):
		unlocked_breeds.append(breed_id)


## Cale stado razem z kogutami. Tyle ptakow je pasze, tyle zajmuje miejsc
## w kurniku i tyle lis ma do wyboru.
func hen_count() -> int:
	return chickens.size()


## Ile w stadzie jest kur, a ile kogutow.
func laying_hen_count() -> int:
	var count := 0
	for bird: Chicken in chickens:
		if not bird.is_rooster:
			count += 1
	return count


func rooster_count() -> int:
	return chickens.size() - laying_hen_count()


## Czy na farmie jest kogut tej rasy. Bez niego kury tej rasy nie znosza jaj.
## Chory kogut dalej sie liczy — choruje, ale zyje.
# --- 15.0.0 (KW1): numery ptakow, para rozplodowa, zaplodnione jaja -------

const FERT_PREFIX := "z:"


static func is_fert_key(key: String) -> bool:
	return key.begins_with(FERT_PREFIX)


## Rasa z klucza jajka na wybiegu ("z:leghorn" -> "leghorn").
static func breed_of_key(key: String) -> String:
	return key.substr(FERT_PREFIX.length()) if is_fert_key(key) else key


## Nadaje numery ptakom, ktore jeszcze go nie maja (nowe, ze starych zapisow).
func ensure_bird_ids() -> void:
	for bird: Chicken in chickens:
		if bird.id <= 0:
			bird.id = next_bird_id
			next_bird_id += 1
		elif bird.id >= next_bird_id:
			next_bird_id = bird.id + 1


func bird_by_id(bird_id: int) -> Chicken:
	if bird_id <= 0:
		return null
	for bird: Chicken in chickens:
		if bird.id == bird_id:
			return bird
	return null


## 15.3.0 (KR3): wyleg tylko z pary. Wylaczane WYLACZNIE w starszych testach
## logiki inkubatora (pisane przed KR3); w grze zawsze true.
static var pair_required := true


## Czy rasa moze teraz wysiadywac (para rozplodowa albo testy sprzed KR3).
func can_breed(breed_id: String) -> bool:
	return not pair_required or pair_birds(breed_id).size() == 2


## [kogut, kura] pary rozplodowej rasy albo [] (brak pary / ktos z pary
## odszedl - wtedy para sie kasuje).
func pair_birds(breed_id: String) -> Array:
	var ids: Variant = breed_pairs.get(breed_id, null)
	if not (ids is Array) or (ids as Array).size() < 2:
		return []
	var cock := bird_by_id(int(ids[0]))
	var hen := bird_by_id(int(ids[1]))
	if cock == null or hen == null or not cock.is_rooster or hen.is_rooster \
			or cock.breed_id != breed_id or hen.breed_id != breed_id:
		return []
	return [cock, hen]


## Czy ptak jest w parze rozplodowej swojej rasy.
func in_pair(bird: Chicken) -> bool:
	var ids: Variant = breed_pairs.get(bird.breed_id, null)
	return bird.id > 0 and ids is Array and (ids as Array).has(bird.id)


## Czysci z par ptaki, ktorych juz nie ma (sprzedane, padly). Para moze byc
## czesciowa ([kogut, 0] albo [0, kura]) - gracz wybiera po kolei.
func prune_pairs() -> void:
	# 15.1.0: ptak na konkursie wraca - jego miejsce w parze zostaje.
	var away := int((contest_entry.get("bird", {}) as Dictionary).get("id", 0)) if contest_entry.get("bird") is Dictionary else 0
	for breed_id: String in breed_pairs.keys():
		var ids: Array = breed_pairs[breed_id]
		var cock := bird_by_id(int(ids[0]))
		var hen := bird_by_id(int(ids[1]))
		if int(ids[0]) != away and (cock == null or not cock.is_rooster or cock.breed_id != breed_id):
			ids[0] = 0
		if int(ids[1]) != away and (hen == null or hen.is_rooster or hen.breed_id != breed_id):
			ids[1] = 0
		if int(ids[0]) == 0 and int(ids[1]) == 0:
			breed_pairs.erase(breed_id)


## Ustawia ptaka w parze jego rasy (kogut albo kura - drugi zostaje).
func set_pair_member(bird: Chicken) -> void:
	ensure_bird_ids()
	var ids: Array = breed_pairs.get_or_add(bird.breed_id, [0, 0])
	ids[0 if bird.is_rooster else 1] = bird.id


## Wyjmuje ptaka z pary.
func clear_pair_member(bird: Chicken) -> void:
	var ids: Variant = breed_pairs.get(bird.breed_id, null)
	if not (ids is Array):
		return
	for i in 2:
		if int(ids[i]) == bird.id:
			ids[i] = 0
	if int(ids[0]) == 0 and int(ids[1]) == 0:
		breed_pairs.erase(bird.breed_id)


## 15.3.8 (wydajnosc, wlasciciel 30.12): zaplodnione jaja w magazynie to
## LICZBY na rase. Jajo i tak nie niesie cech (15.2.2 - losuje je wyklucie),
## a lista z 75 000 pustych wpisow robila zapis 300 KB co 8 s (gra mulila).
func fert_count(breed_id: String) -> int:
	return int(fert_eggs.get(breed_id, 0))


func fert_total() -> int:
	var n := 0
	for v: Variant in fert_eggs.values():
		n += int(v)
	return n


## Dokłada zaplodnione jajo do magazynu. false = brak miejsca (jajo przepada).
func add_fert(breed_id: String, _traits: Array = []) -> bool:
	# 15.0.5 (JZ4): bez limitu na rase - tylko wspolna pojemnosc magazynu.
	if egg_room() <= 0:
		return false
	fert_eggs[breed_id] = fert_count(breed_id) + 1
	return true


## Zabiera jedno zaplodnione jajo rasy. Zwraca [] (cechy losuje wyklucie);
## brak jaja tez daje [] - sprawdzaj fert_count przed wywolaniem.
func take_fert(breed_id: String) -> Array:
	var n := fert_count(breed_id)
	if n <= 1:
		fert_eggs.erase(breed_id)
	else:
		fert_eggs[breed_id] = n - 1
	return []


func has_rooster(breed_id: String) -> bool:
	for bird: Chicken in chickens:
		if bird.is_rooster and bird.breed_id == breed_id:
			return true
	return false


## Rasy, ktore maja kury, ale nie maja koguta — czyli stoja bezproduktywnie.
func breeds_without_rooster() -> Array[String]:
	var missing: Array[String] = []
	for bird: Chicken in chickens:
		if bird.is_rooster or missing.has(bird.breed_id):
			continue
		if not has_rooster(bird.breed_id):
			missing.append(bird.breed_id)
	return missing


## Ile sztuk kazdej rasy jest w stadzie, bez kogutow: {"leghorn": 3, "cemani": 1}.
func hens_by_breed() -> Dictionary:
	var counts := {}
	for bird: Chicken in chickens:
		if bird.is_rooster:
			continue
		counts[bird.breed_id] = int(counts.get(bird.breed_id, 0)) + 1
	return counts


## Ile sztuk danej rasy i danej plci; `only_healthy` pomija chore.
func hens_of_breed(breed_id: String, only_healthy: bool = false,
		roosters: bool = false) -> int:
	var count := 0
	for bird: Chicken in chickens:
		if bird.breed_id != breed_id or bird.is_rooster != roosters:
			continue
		if only_healthy and bird.sick:
			continue
		count += 1
	return count


func sick_count() -> int:
	var count := 0
	for hen: Chicken in chickens:
		if hen.sick:
			count += 1
	return count


## 13.8.0 (Z3): chore pisklęta (zawsze padna).
func sick_chick_count() -> int:
	var count := 0
	for chick: Chick in chicks:
		if chick.sick:
			count += 1
	return count


## Czy jest chora DOROSLA kura danej rasy - tylko od niej zarazaja sie pisklęta.
func has_sick_adult(breed_id: String) -> bool:
	for hen: Chicken in chickens:
		if hen.sick and hen.breed_id == breed_id:
			return true
	return false


func vaccinated_count() -> int:
	var count := 0
	for hen: Chicken in chickens:
		if hen.vaccinated:
			count += 1
	return count


## Ile ZDROWYCH ptakow nie ma szczepienia. Chorych nie liczymy: szczepionka
## nie leczy (wlasciciel 25.11), wiec szczepienie chorej to wyrzucone pieniadze.
func unvaccinated_count() -> int:
	var count := 0
	for hen: Chicken in chickens:
		if not hen.vaccinated and not hen.sick:
			count += 1
	return count


## Szansa na wybuch choroby na GODZINE realna przy danym stadzie. Krzywa
## z `disease.rate_per_hour` — pary [liczba ptakow, szansa na godzine],
## miedzy punktami liniowo, ponizej pierwszego i powyzej ostatniego plasko.
static func disease_rate_per_day(flock: int) -> float:
	# 13.1.0: powyzej exp_from_hens krzywa nie rosnie liniowo, tylko
	# wykladniczo od wartosci w tym punkcie.
	var start := int(GameData.balance().get("disease", {}).get("exp_from_hens", 50))
	if flock > start:
		return _disease_curve(start) * disease_size_factor(flock)
	return _disease_curve(flock)


static func _disease_curve(flock: int) -> float:
	var points: Array = GameData.balance().get("disease", {}).get("rate_per_day", [])
	if points.is_empty():
		return 0.0
	var first: Array = points[0]
	if float(flock) <= float(first[0]):
		return float(first[1])
	for i in range(1, points.size()):
		var a: Array = points[i - 1]
		var b: Array = points[i]
		if float(flock) <= float(b[0]):
			var span := maxf(0.0001, float(b[0]) - float(a[0]))
			var t := (float(flock) - float(a[0])) / span
			return lerpf(float(a[1]), float(b[1]), t)
	var last: Array = points[points.size() - 1]
	return float(last[1])


func owns_breed(breed_id: String) -> bool:
	for hen: Chicken in chickens:
		if hen.breed_id == breed_id:
			return true
	return false


## Zostawione dla UI: w sklepie nic juz nie jest zablokowane.
func is_unlocked(_breed_id: String) -> bool:
	return true


## Ile sekund ZEGARA farma istnieje w symulacji (13.7.0).
func played_seconds() -> float:
	return played_real


## Czy gracz ma po jednej kurze kazdej rasy w grze.
func has_full_collection() -> bool:
	for breed: Dictionary in GameData.breeds():
		if not owns_breed(String(breed.get("id", ""))):
			return false
	return true


## Kwota, jaka skup placi za kure. Cena z breeds.json to 70% ceny zakupu,
## wiec odsprzedanie kupionej kury zawsze jest strata — zarabia sie na
## odchowanych mlodych, nie na obracaniu tym samym ptakiem.
## Chorej kury skup nie przyjmuje w ogole — trzeba ja wyleczyc albo ubic.
## Parametr `sick` zostaje, zeby stare wywolania nadal sie kompilowaly, ale
## zwraca teraz zero zamiast ulamka ceny.
## Ile dostaje sie za zdrowa dorosla sztuke. Kogut idzie za sell_price razy
## ten sam mnoznik co w kupnie (economy.rooster_price_multiplier) - wlasciciel,
## 24.11: "tak jak w kupnie, dla kazdej rasy adekwatnie". Dzieki temu kogut,
## tak samo jak kura, schodzi za 70% swojej ceny kupna.
static func hen_sell_price(breed_id: String, sick: bool = false, rooster: bool = false) -> float:
	if sick:
		return 0.0
	var price := float(GameData.breed(breed_id).get("sell_price", 0))
	if not rooster:
		return price
	return price * rooster_multiplier()


static func rooster_multiplier() -> float:
	return float(GameData.balance().get("economy", {}).get("rooster_price_multiplier", 2.5))


## Ile kosztuje zakup jednej sztuki. Kogut jest DROZSZY od kury tej samej
## rasy (mnoznik w balance.economy.rooster_price_multiplier): jeden kogut
## obsluguje cale stado swojej rasy, wiec przy cenie kury byl najtanszym
## obowiazkowym zakupem w calej grze.
static func hen_buy_price(breed_id: String, rooster: bool = false) -> float:
	var price := float(GameData.breed(breed_id).get("price", 0))
	if not rooster:
		return price
	return price * rooster_multiplier()


static func egg_value(breed_id: String) -> float:
	return float(GameData.breed(breed_id).get("egg_value", 0.0))


## Ile zebranych jaj lezy w magazynie, razem.
func egg_count() -> int:
	var total := 0
	for count: int in eggs.values():
		total += count
	return total


## Laczna wartosc zebranych jaj w zlotowkach.
func eggs_value() -> float:
	var total := 0.0
	for breed_id: String in eggs:
		total += int(eggs[breed_id]) * egg_value(breed_id)
	return total




## Limit jaj w magazynie. Bez niego gra przechodzila sie sama: wystarczylo
## wrocic po dobie i zastac gore jaj. Teraz trzeba zajrzec i sprzedac.
func egg_capacity() -> int:
	# 14.7.0 (PZ1): magazyn po pozarze nie przyjmuje jaj (przepadaja).
	if building_broken("storage"):
		return 0
	var storage: Dictionary = GameData.balance().get("buildings", {}).get("storage", {})
	if storage_level <= 0:
		return maxi(1, int(storage.get("egg_capacity", 200)))
	return maxi(1, int(current_building_upgrade("storage").get(
			"egg_capacity", storage.get("egg_capacity", 200))))


## 13.8.0 (A8): lepszy magazyn wolniej psuje jaja. Poziom 0 = x1, najwyzszy
## = x`spoil_slowdown_max` (3), miedzy nimi liniowo. Jaja starzeja sie
## o czas / ten mnoznik.
func egg_spoil_slowdown() -> float:
	var storage: Dictionary = GameData.balance().get("buildings", {}).get("storage", {})
	var top := (storage.get("upgrades", []) as Array).size()
	var most := maxf(1.0, float(storage.get("spoil_slowdown_max", 3.0)))
	if top <= 0:
		return 1.0
	return 1.0 + (most - 1.0) * clampf(float(storage_level) / top, 0.0, 1.0)


## Ile jaj jeszcze sie zmiesci.
## 15.0.5 (JZ4, wlasciciel 15.12): JEDEN limit - pojemnosc magazynu jaj,
## wspolna dla jaj na sprzedaz i jaj zaplodnionych.
func egg_room() -> int:
	return maxi(0, egg_capacity() - egg_count() - fert_total())


## Dodaje jaja do magazynu i zwraca, ile sie faktycznie zmiescilo.
## Nadmiar przepada — i o to chodzi.
func add_egg(breed_id: String, count: int = 1) -> int:
	count = mini(count, egg_room())
	if count <= 0:
		return 0
	eggs[breed_id] = int(eggs.get(breed_id, 0)) + count
	# Rownolegle prowadzimy metryke wieku, zeby wiedziec, ktore jaja sie
	# zestarzaly. Najmlodsze wiaderko dobieramy, dopoki nie ma godziny.
	var buckets: Array = egg_ages.get(breed_id, [])
	if buckets.is_empty() or float(buckets[buckets.size() - 1][1]) >= egg_bucket_seconds():
		buckets.append([count, 0.0])
	else:
		buckets[buckets.size() - 1][0] = int(buckets[buckets.size() - 1][0]) + count
	egg_ages[breed_id] = buckets
	return count


## 13.7.0: szerokosc wiaderka wieku jaj = 1/8 terminu przydatnosci (czas
## natury). Dawniej stala godzina zegara przy terminie 4 h.
static func egg_bucket_seconds() -> float:
	return maxf(1.0, float(GameData.balance().get("economy", {}).get("egg_spoil_seconds", 0.0)) / 8.0)


## Zabiera `count` jaj danej rasy z magazynu. Zwraca, ile udalo sie zabrac.
func take_eggs(breed_id: String, count: int) -> int:
	var have := int(eggs.get(breed_id, 0))
	var taken := mini(have, count)
	if taken <= 0:
		return 0
	if have - taken <= 0:
		eggs.erase(breed_id)
	else:
		eggs[breed_id] = have - taken
	# Sprzedajemy NAJSTARSZE jaja najpierw — i tak robi sie w prawdziwym
	# gospodarstwie, a przy okazji gracz nie traci swiezych przez to, ze
	# w magazynie lezy stara partia.
	var left := taken
	var buckets: Array = egg_ages.get(breed_id, [])
	while left > 0 and not buckets.is_empty():
		var in_bucket := int(buckets[0][0])
		if in_bucket > left:
			buckets[0][0] = in_bucket - left
			left = 0
		else:
			left -= in_bucket
			buckets.remove_at(0)
	if buckets.is_empty():
		egg_ages.erase(breed_id)
	else:
		egg_ages[breed_id] = buckets
	return taken


## Postarza jaja o `real` sekund i usuwa te, ktore przelezaly termin.
## Zwraca, ile sztuk sie zmarnowalo. Dzieki temu zostawiona na noc gra nie
## wita gracza magazynem pelnym jaj sprzed doby.
func age_eggs(real: float, spoil_seconds: float) -> int:
	var spoiled := 0
	for breed_id: String in egg_ages.keys():
		var buckets: Array = egg_ages[breed_id]
		var kept: Array = []
		for bucket: Array in buckets:
			var age := float(bucket[1]) + real
			if age >= spoil_seconds:
				spoiled += int(bucket[0])
				eggs[breed_id] = maxi(0, int(eggs.get(breed_id, 0)) - int(bucket[0]))
				if int(eggs.get(breed_id, 0)) <= 0:
					eggs.erase(breed_id)
			else:
				kept.append([int(bucket[0]), age])
		if kept.is_empty():
			egg_ages.erase(breed_id)
		else:
			egg_ages[breed_id] = kept
	return spoiled


## Ile kg paszy zjada cale stado na DOBE natury (13.7.0). Kazda kura tyle
## samo, pisklęta czesc porcji. Na zegarku: x tempo grupy "pasza" / 86400.
func feed_per_day() -> float:
	var economy: Dictionary = GameData.balance().get("economy", {})
	var per_hen := float(economy.get("feed_per_hen_day", 0.12))
	var chick_share := float(economy.get("chick_feed_multiplier", 0.5))
	return chickens.size() * per_hen + chicks.size() * per_hen * chick_share


## Ile kg paszy stado zjada na GODZINE zegara przy obecnym tempie (dzien).
func feed_per_real_hour() -> float:
	return feed_per_day() * Czas.factor("pasza") / 24.0


## 14.6.0 (PA1): najwiecej paszy w magazynie (kg) przy obecnym poziomie
## magazynu; 0 = bez limitu (stare dane).
func feed_capacity() -> float:
	var store: Dictionary = GameData.balance().get("buildings", {}).get("storage", {})
	# 15.3.4 (PZ2, wlasciciel 27.12): spalony magazyn (pozar albo ruina) nie
	# miesci paszy - nie da sie jej kupic ani przyjac do odbudowy.
	if building_broken("storage"):
		return 0.0
	var upgrade := current_building_upgrade("storage")
	if upgrade.is_empty():
		return float(store.get("feed_capacity", 0.0))
	return float(upgrade.get("feed_capacity", store.get("feed_capacity", 0.0)))


## Ile kg paszy jeszcze sie zmiesci (INF przy braku limitu).
func feed_room() -> float:
	if building_broken("storage"):
		return 0.0
	var cap := feed_capacity()
	return INF if cap <= 0.0 else maxf(0.0, cap - feed)


## Mnoznik predkosci inkubatora. Kury jedwabiste slyna z tego, ze chetnie
## siedza na jajach — w grze przyspieszaja wykluwanie.
func incubation_speed() -> float:
	var bonus := 0.0
	for hen: Chicken in chickens:
		bonus += float(GameData.breed(hen.breed_id).get("incubation_bonus", 0.0))
	return 1.0 + minf(bonus, 1.5)


## Ile miejsc ma inkubator przy obecnym poziomie rozbudowy.
func incubator_slots() -> int:
	if building_broken("incubator"):
		return 0
	var incubator: Dictionary = GameData.balance().get("incubator", {})
	var upgrades: Array = incubator.get("upgrades", [])
	if incubator_level <= 0 or upgrades.is_empty():
		return int(incubator.get("slots", 3))
	var index := mini(incubator_level, upgrades.size()) - 1
	return int(Dictionary(upgrades[index]).get("slots", incubator.get("slots", 3)))


## Opis nastepnej rozbudowy inkubatora albo pusty slownik, gdy to juz maksimum.
func next_incubator_upgrade() -> Dictionary:
	var upgrades: Array = GameData.balance().get("incubator", {}).get("upgrades", [])
	if incubator_level >= upgrades.size():
		return {}
	return upgrades[incubator_level]


# --- budynki ------------------------------------------------------------


## Nastepny poziom budynku albo inkubatora - jeden odczyt dla wszystkich.
func upgrade_entry(building_id: String) -> Dictionary:
	# 14.7.0 (PZ1): po pozarze zamiast rozbudowy - odbudowa.
	if ruins.has(building_id):
		return rebuild_entry(building_id)
	if building_id == "incubator":
		return next_incubator_upgrade()
	return next_building_upgrade(building_id)


## Ile trwa budowa nastepnego poziomu - CZAS NATURY (0 = od razu). Na
## zegarku: / tempo grupy "budowy" (Czas.to_real).
func build_seconds(building_id: String) -> float:
	return maxf(0.0, float(upgrade_entry(building_id).get("build_seconds", 0.0)))


func is_building(building_id: String) -> bool:
	return construction.has(building_id)


## Sekundy ZEGARA do konca budowy przy obecnym tempie (0 = nic sie nie
## buduje). Stan trzyma czas natury.
func construction_left(building_id: String) -> float:
	var job: Array = construction.get(building_id, [])
	return Czas.to_real("budowy", float(job[0])) if job.size() >= 2 else 0.0


## Postep budowy 0..1.
func construction_progress(building_id: String) -> float:
	var job: Array = construction.get(building_id, [])
	if job.size() < 2 or float(job[1]) <= 0.0:
		return 0.0
	return clampf(1.0 - float(job[0]) / float(job[1]), 0.0, 1.0)


## Wspolny odczyt poziomu budynku: 0 to stan poczatkowy.
func building_level(building_id: String) -> int:
	match building_id:
		"coop":
			return coop_level
		"storage":
			return storage_level
		"incubator":
			# Inkubator ma wlasne pole, bo rozbudowe trzyma w balance.incubator,
			# a nie w balance.buildings. Czyta sie go jednak tak samo jak reszte —
			# bez tego scena nie wiedziala, jaki wyglad budynku pokazac.
			return incubator_level
		"guard":
			return guard_level
		"dog":
			return dog_level
	return 0


func set_building_level(building_id: String, level: int) -> void:
	match building_id:
		"coop":
			coop_level = level
		"storage":
			storage_level = level
		"incubator":
			incubator_level = level
		"guard":
			guard_level = level
		"dog":
			var bought := level > dog_level
			dog_level = level
			if bought:
				roll_dog_life()


## Losuje dlugosc zycia obecnego psa: rozklad Gaussa ze srodkiem w polowie
## przedzialu i odchyleniem 1/4 jego szerokosci, przyciety do przedzialu.
func roll_dog_life() -> void:
	dog_age = 0.0
	dog_life = 0.0
	if dog_level <= 0:
		return
	var ups: Array = GameData.balance().get("buildings", {}).get("dog", {}).get("upgrades", [])
	if ups.is_empty():
		return
	var cfg: Dictionary = ups[mini(dog_level, ups.size()) - 1]
	# 14.2.6: czas natury (data: "X d zegara"), na zegarku / tempo grupy "pies".
	var low := float(cfg.get("life_seconds_min", 864000.0))
	var high := maxf(low, float(cfg.get("life_seconds_max", 864000.0)))
	dog_life = clampf(randfn((low + high) / 2.0, maxf(1.0, (high - low) / 4.0)), low, high)


## Opis nastepnego ulepszenia budynku albo pusty slownik, gdy to juz maksimum.
func next_building_upgrade(building_id: String) -> Dictionary:
	var upgrades: Array = GameData.balance().get("buildings", {}) \
			.get(building_id, {}).get("upgrades", [])
	var level := building_level(building_id)
	if level >= upgrades.size():
		return {}
	return upgrades[level]


## Wpis opisujacy obecny poziom budynku; pusty przy poziomie poczatkowym.
func current_building_upgrade(building_id: String) -> Dictionary:
	var upgrades: Array = GameData.balance().get("buildings", {}) \
			.get(building_id, {}).get("upgrades", [])
	var level := building_level(building_id)
	if level <= 0 or upgrades.is_empty():
		return {}
	return upgrades[mini(level, upgrades.size()) - 1]


## Ile kur miesci kurnik. Liczy sie stado razem z tym, co dopiero dorasta.
func coop_capacity() -> int:
	var coop: Dictionary = GameData.balance().get("buildings", {}).get("coop", {})
	var upgrade := current_building_upgrade("coop")
	if upgrade.is_empty():
		return int(coop.get("capacity", 15))
	return int(upgrade.get("capacity", coop.get("capacity", 15)))


## Ile miejsc w kurniku jest zajete. Licza sie wylacznie dorosle kury —
## pisklęta siedza jeszcze przy inkubatorze. Gdy zabraknie miejsca, podrosniete
## pisklę po prostu czeka, az gracz zwolni kojec.
func coop_occupied() -> int:
	return chickens.size()


func coop_has_room(extra: int = 1) -> bool:
	if building_broken("coop"):
		return false
	return coop_occupied() + extra <= coop_capacity()


## Ptaki, ktore sa juz w drodze: jaja w inkubatorze i pisklęta na odchowie.
## Kazde z nich bedzie chcialo miejsca w kurniku.
func coop_reserved() -> int:
	return chicks.size() + incubating.size()


## Ile jeszcze ptakow zmiesci sie w kurniku, liczac to, co juz w drodze.
## Moze wyjsc zero albo mniej, gdy gracz zdazyl dokupic kury.
func coop_free() -> int:
	return coop_capacity() - coop_occupied() - coop_reserved()


## Pasza do kupienia: `option` to numer przycisku z data/rozbudowy.json
## ("pasza_do_kupienia": worek 20 kg, big-bag 500 kg). Cena za kilogram zalezy
## od WIELKOSCI opakowania (znizka_proc), nie od magazynu (wlasciciel 25.11).
func feed_pack(option: int = 0) -> Dictionary:
	var economy: Dictionary = GameData.balance().get("economy", {})
	var options: Array = economy.get("feed_options", [])
	var size := maxf(1.0, float(economy.get("feed_pack_size", 20)))
	var per_kg := float(economy.get("feed_price_kg", 2.0))
	var unit := "worek"
	var discount := 0.0
	if not options.is_empty():
		var opt: Dictionary = options[clampi(option, 0, options.size() - 1)]
		size = maxf(1.0, float(opt.get("size", size)))
		unit = String(opt.get("unit", unit))
		per_kg = float(opt.get("per_kg", per_kg))
		discount = float(opt.get("discount", 0.0))
	return {
		"size": size,
		# Do pelnych groszy, zeby cena na przycisku i pobrana kwota sie zgadzaly.
		"price": round(size * per_kg * 100.0) / 100.0,
		"per_kg": per_kg,
		"discount": discount,
		"unit": unit,
	}


## Ile jest przyciskow paszy (rodzajow opakowan).
static func feed_option_count() -> int:
	return maxi(1, (GameData.balance().get("economy", {}).get("feed_options", []) as Array).size())


## Ktore jaja pojda w nastepnej partii sprzedazy: NAJSTARSZE, niezaleznie od
## rasy - wlasnie one najszybciej zgnija. Zwraca {rasa: sztuk}. Nic nie zmienia.
func oldest_eggs(count: int) -> Dictionary:
	var out := {}
	# Kursor po wiaderkach kazdej rasy: [indeks wiaderka, zabrane z niego].
	var cursor := {}
	var spare := {}
	for breed_id: String in eggs:
		cursor[breed_id] = [0, 0]
		# Jaja bez metryki wieku (stare zapisy) traktujemy jak najswiezsze.
		var in_buckets := 0
		for bucket: Array in egg_ages.get(breed_id, []):
			in_buckets += int(bucket[0])
		spare[breed_id] = maxi(0, int(eggs[breed_id]) - in_buckets)
	var left := count
	while left > 0:
		var best := ""
		var best_age := -1.0
		for breed_id: String in cursor:
			var buckets: Array = egg_ages.get(breed_id, [])
			var at: Array = cursor[breed_id]
			if int(at[0]) < buckets.size():
				var age := float(buckets[int(at[0])][1])
				if age > best_age:
					best_age = age
					best = breed_id
			elif int(spare[breed_id]) > 0 and best_age < 0.0:
				best = breed_id
				best_age = 0.0
		if best.is_empty():
			break
		var buckets: Array = egg_ages.get(best, [])
		var at: Array = cursor[best]
		var take := 0
		if int(at[0]) < buckets.size():
			var room := int(buckets[int(at[0])][0]) - int(at[1])
			take = mini(room, left)
			at[1] = int(at[1]) + take
			if int(at[1]) >= int(buckets[int(at[0])][0]):
				at[0] = int(at[0]) + 1
				at[1] = 0
		else:
			take = mini(int(spare[best]), left)
			spare[best] = int(spare[best]) - take
		out[best] = int(out.get(best, 0)) + take
		left -= take
	return out


## Wartosc zestawu jaj {rasa: sztuk}.
static func eggs_worth(lot: Dictionary) -> float:
	var total := 0.0
	for breed_id: String in lot:
		total += float(lot[breed_id]) * egg_value(breed_id)
	return total


## Ile razy rzadziej przychodzi lis dzieki plotowi albo psu.
## Szansa, ze obrona zawroci lisa od zagrody, zanim ten w ogole wejdzie.
## Losowana przy kazdym podejsciu, wiec nawet pelna obrona kiedys przepusci.
## Bezpiecznik: lis nie zostanie na wybiegu dluzej, nawet gdyby cos poszlo
## nie tak z licznikiem zabitych kur.
## Ile sekund realnych lis spedzi w krzakach i w drodze pod plot:
## losowo lurk_min..lurk_max plus approach_seconds. 0 wylacza te faze.
func fox_lurk_seconds() -> float:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var low := maxf(0.0, float(fox.get("lurk_min_seconds", 10.0)))
	var high := maxf(low, float(fox.get("lurk_max_seconds", 30.0)))
	var walk := maxf(0.0, float(fox.get("approach_seconds", 4.0)))
	if high + walk <= 0.0:
		return 0.0
	return randf_range(low, high) + walk


func fox_visit_seconds() -> float:
	return maxf(30.0, float(GameData.balance().get("fox", {}).get("visit_max_minutes", 10.0)) * 60.0)


## Co ile sekund pies rzuca kostka, probujac wygonic lisa.
func dog_interval() -> float:
	if dog_level <= 0:
		return 0.0
	return maxf(0.1, float(current_building_upgrade("dog").get("interval", 10.0)))


## Szansa pojedynczej proby psa. Probuje do skutku, wiec realna skutecznosc
## rosnie z kazdym podejsciem.
func dog_chance() -> float:
	if dog_level <= 0:
		return 0.0
	return clampf(float(current_building_upgrade("dog").get("chance", 0.0)), 0.0, 1.0)


## Szansa, ze udana proba konczy sie ZAGRYZIENIEM lisa, a nie przegonieniem.
func dog_kill_chance() -> float:
	if dog_level <= 0:
		return 0.0
	return clampf(float(current_building_upgrade("dog").get("kill_chance", 0.0)), 0.0, 1.0)


func fox_block_chance() -> float:
	var upgrade := current_building_upgrade("guard")
	# 14.0: poziom 0 to plot ze startu (10%), a nie "brak plotu".
	if upgrade.is_empty():
		var base: Dictionary = GameData.balance().get("buildings", {}).get("guard", {})
		return clampf(float(base.get("block_chance", 0.0)), 0.0, 1.0)
	# Gorny poziom daje pelne 100%, czyli wylacza lisa calkowicie — tak zyczyl
	# sobie wlasciciel. Wczesniej sufit wynosil 0,99.
	return clampf(float(upgrade.get("block_chance", 0.0)), 0.0, 1.0)


# --- pozar (14.7.0, PZ1) --------------------------------------------------


func fire_active() -> bool:
	return not fires.is_empty()


func is_burning(building_id: String) -> bool:
	return fires.has(building_id)


## "damaged", "burned" albo "" (budynek cały).
func ruin_of(building_id: String) -> String:
	return String(ruins.get(building_id, ""))


## Budynek nie dziala: plonie albo czeka na odbudowe (takze w trakcie niej).
func building_broken(building_id: String) -> bool:
	return fires.has(building_id) or ruins.has(building_id)


func firefighters_called(building_id: String) -> bool:
	var f: Array = fires.get(building_id, [])
	return f.size() >= 3 and float(f[1]) >= 0.0


## Faza pozaru: "burning" (nikt nie gasi), "truck" (straz w drodze),
## "water" (gaszenie), "" (nie plonie).
func fire_phase(building_id: String) -> String:
	var f: Array = fires.get(building_id, [])
	if f.size() < 3:
		return ""
	if float(f[1]) < 0.0:
		return "burning"
	return "truck" if float(f[1]) > 0.0 else "water"


## Sekundy ZEGARA do: [splonie, przyjazd strazy (-1), koniec gaszenia (-1)].
func fire_times(building_id: String) -> Array:
	var f: Array = fires.get(building_id, [])
	if f.size() < 3:
		return [0.0, -1.0, -1.0]
	var burn := Czas.to_real("budowy", float(f[0]))
	if float(f[1]) < 0.0:
		return [burn, -1.0, -1.0]
	var truck := Czas.to_real("budowy", float(f[1]))
	return [burn, truck, truck + Czas.to_real("budowy", float(f[2]))]


## Lista poziomow budynku (inkubator trzyma je osobno).
func _levels_of(building_id: String) -> Array:
	if building_id == "incubator":
		return GameData.balance().get("incubator", {}).get("upgrades", [])
	return GameData.balance().get("buildings", {}).get(building_id, {}).get("upgrades", [])


## Odbudowa po pozarze jako wpis "rozbudowy" (cena, czas, to co daje):
## - ugaszony: cena i czas rozbudowy do posiadanego poziomu;
## - splonal (albo ugaszony na poziomie 1): poziom 1, 3x taniej i 3x szybciej
##   niz rozbudowa do poziomu 2.
func rebuild_entry(building_id: String) -> Dictionary:
	var ups := _levels_of(building_id)
	if ups.is_empty():
		return {}
	var level := building_level(building_id)
	var entry: Dictionary
	if ruin_of(building_id) == "damaged" and level > 0:
		entry = (ups[mini(level, ups.size()) - 1] as Dictionary).duplicate()
		# 14.7.1 (OP3, wlasciciel 10.12): naprawa po ugaszeniu 12x szybciej
		# niz budowa tego poziomu; cena bez zmian.
		entry["build_seconds"] = float(entry.get("build_seconds", 0.0)) / REBUILD_SPEEDUP
	else:
		var first: Dictionary = ups[0]
		var cfg: Dictionary = GameData.balance().get("incubator", {}) if building_id == "incubator" \
				else GameData.balance().get("buildings", {}).get(building_id, {})
		entry = cfg.duplicate()
		entry.erase("upgrades")
		entry["price"] = roundf(float(first.get("price", 0)) / 3.0)
		entry["build_seconds"] = float(first.get("build_seconds", 0.0)) / 3.0
	entry["rebuild"] = ruin_of(building_id)
	return entry

