extends Node
## Testy logiki, danych i sceny farmy (bez okna):
##   godot --headless --path . res://tests/tests.tscn
## Kod wyjscia 0 = wszystko OK, 1 = sa bledy.
##
## Testy uruchamiamy jako scene, a nie przez `-s`, bo skrypt podany w `-s`
## kompiluje sie zanim zarejestruja sie autoloady (Events, Game) i wtedy
## skrypty scen nie daja sie zaladowac.

var _failed := 0
var _passed := 0


func _ready() -> void:
	# 13.0: testy ida w dzien, niezaleznie od godziny uruchomienia.
	Daylight.force = 0
	# Testy NIGDY na prawdziwy serwer (patrz Cloud.use_test_server).
	Cloud.use_test_server()
	_check(Cloud.is_test_server(), "testy rozmawiaja tylko z martwym adresem, nie z baza graczy")
	# 13.7.0: wiekszosc testow pisana w dawnej mierze czasu - patrz _legacy_time.
	_legacy_time()
	# 15.3.0 (KR3): starsze testy inkubatora pisane bez pary - KR3 ma osobny test.
	FarmState.pair_required = false
	# Gra przy starcie wczytuje zapis; testy maja ruszac od stanu poczatkowego.
	SaveGame.clear()
	Game.new_game()
	_test_number_format()
	_test_farm_state()
	_test_data_files()
	_test_farm_scene()
	_test_simulation()
	_test_economy()
	_test_save()
	_test_offline()
	_test_incubator()
	_test_shop_is_open()
	_test_hunger()
	_test_disease()
	_test_fox()
	_test_vet_and_selling()
	_test_incubator_upgrade()
	_test_win()
	_test_offline_eggs()
	_test_roosters()
	_test_coop_limit()
	_test_server_diagnosis()
	_test_incubate_without_flock()
	_test_retry_same_code()
	_test_body_unpacking()
	_test_dog()
	_test_dog_in_action()
	_test_dog_offline()
	_test_egg_lots()
	_test_breed_gating()
	_test_guard_migration()
	_test_fox_return_speed()
	_test_upgrade_ladders()
	_test_upgrades_file()
	_test_v13_basics()
	_test_v131_rules()
	_test_v138_rules()
	_test_night()
	_test_egg_spoilage()
	_test_egg_capacity()
	_test_vaccine_price()
	_test_require_code_after_break()
	_test_failed_restore_keeps_identity()
	_test_push_guards()
	_test_cloud_stamp_decision()
	_test_names_gifts_repair()
	_test_time_system()
	_test_event_rules()
	_test_starving_farm()
	_test_lay_fairness()
	_test_time_gap()
	_test_buildings()
	_test_farm_code()
	_test_podrecznik_aktualny()
	_test_kw1_birds()
	_test_news()
	_test_1504()
	_test_1505()
	_test_contest()
	_test_1520()
	_test_1521()
	_test_1530_clock()
	_test_1530_fox_journal()
	_test_1530_wieczor()
	_test_updater()
	_test_strings()
	_test_money_format()
	_test_hatch_sex()
	_test_fox_lurk()
	_test_fox_massacre()
	_test_game_over()
	_test_away_fox_and_report()
	_test_fox_left_and_victims()
	_test_construction()
	_test_feed_cap()
	_test_z4_vaccinated()
	_test_kl2_curse_info()
	_test_fire()
	_test_xmas()
	_test_zr1_spread()
	_test_real_time_texts()
	_test_fox_fence_odds()
	_test_corpse_plague()
	_test_pin()
	SaveGame.clear()
	print("TESTY: %d OK, %d BLEDOW" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("BLAD: " + label)


## 13.7.0: TRYB DAWNEGO CZASU DLA TESTOW. Testy logiki (lis, choroba, jaja,
## pasza...) powstaly, gdy czas gry = zegar / 3, a lis/choroba/budowy szly
## zegarem. Zamiast przepisywac setki oczekiwan, ustawiamy tempo 1/3 dla
## wszystkich grup (czas natury = dawne "sekundy gry") i wpisujemy do danych
## dawne wartosci: biologia w sekundach gry, zdarzenia zegarowe x 1/3.
## Dzieki temu testy dalej sprawdzaja te sama logike. Nowy system czasu
## (prawdziwe dane z czas.json, tempo admina) sprawdza _test_time_system.
const LEGACY_SCALE := 1.0 / 3.0


## 14.2.0: czas.json ma teraz domyslne grupy rozne od 1 (2,4; 0,6 ...).
## Testy liczone na grupach 1.0 podaja je wprost.
func _ones() -> Dictionary:
	var out := {}
	for group: String in Czas.GROUPS:
		out[group] = 1.0
	return out


func _scale() -> float:
	return LEGACY_SCALE


func _legacy_time() -> void:
	Czas.set_history([{"od": 0.0, "tempo_gry": LEGACY_SCALE, "tempo": _ones()}], false)
	# 14.8.4: rasy spoza starej tabeli (sebright) w tej samej proporcji do
	# leghorna co w prawdziwych danych (inaczej dostawalyby 4 s na jajo).
	var real_leghorn := float(GameData.breed("leghorn").get("egg_seconds", 0.0))
	var ratio := float(SaveGame.OLD_EGG_SECONDS["leghorn"]) / real_leghorn if real_leghorn > 100.0 else 0.0
	for breed: Dictionary in GameData.breeds():
		var id := String(breed.get("id", ""))
		var fallback := float(breed.get("egg_seconds", 0.0)) * ratio if ratio > 0.0 else float(breed.get("egg_seconds", 4.0))
		breed["egg_seconds"] = float(SaveGame.OLD_EGG_SECONDS.get(id, fallback))
		breed["incubate_seconds"] = float(SaveGame.OLD_INCUBATE_SECONDS.get(id, 180.0))
		breed["grow_seconds"] = float(SaveGame.OLD_GROW_SECONDS.get(id, 240.0))
	var bal := GameData.balance()
	var s := LEGACY_SCALE
	bal["economy"]["feed_per_hen_day"] = 0.65 * 1440.0
	bal["economy"]["chick_feed_multiplier"] = 0.5
	bal["economy"]["egg_spoil_seconds"] = 4.0 * 3600.0 * s
	bal["hunger"]["grace_seconds"] = 180.0
	bal["hunger"]["death_interval_seconds"] = 50.0
	# 13.8.0 (A6): zwloki leza czas ZEGARA - jak w prawdziwych danych.
	# 14.2.6: corpse_seconds w czasie natury (grupa zwloki).
	bal["hunger"]["corpse_seconds"] = 86400.0 * s
	# 14.2.6: granice lisa licza sie przy domyslnym tempie z pliku - dawne
	# testy (tempo 48) ich nie znaja.
	bal["fox"]["min_roll_real_seconds"] = 0.0
	bal["fox"]["min_comeback_real_seconds"] = 0.0
	# 14.4.0 (LS1): dawne testy lisa nie znaja przerwy po ataku.
	bal["fox"]["rest_after_kill_seconds"] = 0.0
	bal["fox"]["roll_seconds"] = 3600.0 * s
	bal["fox"]["grace_seconds"] = 1800.0 * s
	bal["fox"]["comeback_min_seconds"] = 120.0 * s
	bal["fox"]["comeback_max_seconds"] = 360.0 * s
	# 14.0: plot startowy (poziom 0) daje 10% - stare testy lisa licza na
	# "brak plotu" na starcie.
	bal["buildings"]["guard"]["block_chance"] = 0.0
	var d: Dictionary = bal["disease"]
	d["roll_seconds"] = 60.0 * s
	d["death_seconds"] = 300.0 * s
	d["spread_seconds"] = 60.0 * s
	d["spread_min_seconds"] = 1.0 * s
	# 14.9.0 (ZR1): stare testy licza na dawne roznoszenie i pewna mutacje.
	d["spread_rand_min"] = 0.0
	d["spread_rand_max"] = 0.0
	d["mutation_chance"] = 1.0
	d["mutation_speedup"] = 2.0
	# 15.0.0 (KW1): stare testy - bez odpornosci z cech i bez starosci.
	bal["traits"]["resist_per_level"] = 0.0
	bal["birds"]["life_seconds_min"] = 1.0e15
	bal["birds"]["life_seconds_max"] = 1.0e15
	d["calm_seconds_min"] = 3.0 * 3600.0 * s
	d["calm_seconds_max"] = 12.0 * 3600.0 * s
	d["grace_seconds"] = 1800.0 * s
	# Dawna krzywa "na godzine zegara" -> na dobe natury przy tempie 1/3.
	d["rate_per_day"] = [[10, 0.0], [20, 0.05 * 72.0], [50, 0.5 * 72.0], [100, 1.5 * 72.0]]
	for id: String in ["coop", "storage"]:
		for up: Dictionary in bal.get("buildings", {}).get(id, {}).get("upgrades", []):
			up["build_seconds"] = float(up.get("build_seconds", 0.0)) / Czas.default_factor("budowy") * s
	for up: Dictionary in bal.get("incubator", {}).get("upgrades", []):
		up["build_seconds"] = float(up.get("build_seconds", 0.0)) / Czas.default_factor("budowy") * s


## Dawne wywolanie Simulation.advance(stan, SEKUNDY GRY): od 13.7.0 advance
## bierze sekundy zegara, wiec przeliczamy (gra = zegar x 1/3).
func _advance(state: FarmState, game_seconds: float, offline: bool = false) -> Dictionary:
	return Simulation.advance(state, game_seconds / _scale(), offline)


## Dawne przeladowanie danych + tryb dawnego czasu.
func _reload_data() -> void:
	GameData.reload()
	_legacy_time()


## Stan oderwany od autoloadu Game, zeby testy nie zaleznialy od siebie.
## Stado samych kur, BEZ kogutow. Uwaga: takie stado nie zniesie ani jednego
## jajka — od wersji 10.0 kura potrzebuje koguta swojej rasy. Do testow
## produkcji jaj sluzy `_laying_state`.
## Ustawia zdarzenie ("fox" albo "disease") tak, zeby na pewno wypadlo
## w najblizszym kroku sekundowym: zero karencji i sredni odstep przyciety
## do jednej sekundy. Zmiana dotyczy wczytanej kopii balansu, wiec kazdy test,
## ktory z tego korzysta, konczy sie `_reload_data()`.
func _force_event(kind: String) -> void:
	var cfg: Dictionary = GameData.balance().get(kind, {})
	cfg["grace_seconds"] = 0.0
	cfg["mean_minutes"] = 0.0


## Dodatkowo nabija licznik suchych minut, zeby krzywa narastania byla juz na
## maksimum i zdarzenie wypadlo w najblizszym kroku na pewno, a nie "zwykle".
func _arm_event(state: FarmState, kind: String) -> void:
	_force_event(kind)
	state.event_dry[kind] = 100000.0


## GameData.balance() zwraca WSPOLNY slownik, wiec _force_event i _never_event
## zmieniaja ustawienia dla wszystkich dalszych testow. Te dwie funkcje
## pozwalaja oddac stan nietkniety. Bez tego _test_event_rules widzialo
## karencje lisa rowna zeru i oblewalo sie przez test, ktory skonczyl sie
## wczesniej.
func _snapshot_event(kind: String) -> Dictionary:
	return (GameData.balance().get(kind, {}) as Dictionary).duplicate(true)


func _restore_event(kind: String, snapshot: Dictionary) -> void:
	var cfg: Dictionary = GameData.balance().get(kind, {})
	cfg.clear()
	cfg.merge(snapshot)


## Odwrotnie: zdarzenie nie wypadnie przez cala rozsadna dlugosc testu.
## Wylacza zdarzenie na czas testu. Od wersji 12.1 lis i choroba chodza na
## kostce (`active_chance` / `offline_chance`), a nie na dawnych
## `mean_minutes` / `hard_minutes`. Ta funkcja zerowala stare klucze, ktorych
## juz nie ma, wiec NIC nie wylaczala — test ksiegowania jaj losowo dostawal
## lisa, ktory zjadal stado, i swiecil sie na czerwono bez bledu w kodzie.
func _never_event(kind: String) -> void:
	var cfg: Dictionary = GameData.balance().get(kind, {})
	cfg["chance"] = 0.0
	cfg["min_hens"] = 1000000
	cfg["grace_seconds"] = 1.0e12
	# Choroba od 12.20 chodzi na krzywej szansy od wielkosci stada.
	cfg["rate_per_day"] = [[0, 0.0]]
	# Lis: bez rzezi.
	cfg["massacre_chance"] = 0.0


func _fresh_state(hens: Array[String] = ["leghorn"], feed := 100.0) -> FarmState:
	var state := FarmState.new()
	state.money = 100
	state.feed = feed
	for breed_id in hens:
		state.chickens.append(Chicken.create(breed_id))
	return state


## To samo stado plus jeden kogut kazdej wystepujacej rasy, czyli stado, ktore
## faktycznie niesie. Koguty sa zaszczepione, zeby nie chorowaly w testach,
## ktore mierza co innego.
## Stan do testow ZNOSZENIA i ksiegowania jaj. Dostaje najwiekszy magazyn,
## bo te testy nie sa o limicie pojemnosci — przy domyslnych 200 jajach
## limit przycinalby wyniki i testy mowilyby o czym innym, niz deklaruja.
## Sam limit ma wlasny test: `_test_egg_capacity`.
func _laying_state(hens: Array[String] = ["leghorn"], feed := 100.0) -> FarmState:
	var state := _fresh_state(hens, feed)
	state.storage_level = (GameData.balance().get("buildings", {}).get(
			"storage", {}).get("upgrades", []) as Array).size()
	var added := {}
	for breed_id in hens:
		if added.has(breed_id):
			continue
		added[breed_id] = true
		var rooster := Chicken.create_rooster(breed_id)
		rooster.vaccinated = true
		state.chickens.append(rooster)
	return state


func _test_number_format() -> void:
	_check(NumberFormat.grouped(0) == "0", "grouped(0)")
	_check(NumberFormat.grouped(999) == "999", "grouped(999)")
	_check(NumberFormat.grouped(1000) == "1 000", "grouped(1000)")
	_check(NumberFormat.grouped(1234567) == "1 234 567", "grouped(1234567)")
	_check(NumberFormat.grouped(-12345) == "-12 345", "grouped(-12345)")


func _test_farm_state() -> void:
	var state := FarmState.from_start_config({"money": 100.0, "feed": 20, "hens": ["leghorn", "leghorn"]})
	_check(state.money == 100, "money z configu")
	_check(state.egg_count() == 0, "brakujace pole = 0")
	_check(state.hen_count() == 2, "hen_count")
	_check(is_equal_approx(state.feed, 20.0), "feed z configu")
	_check(Game.state != null and Game.state.laying_hen_count() == 3,
			"Game wystartowal z 3 kurami z balance.json")
	# Nowa farma musi dostac koguta razem z kurami, inaczej nie zniosla by
	# ani jednego jajka i gra wygladalaby na zepsuta od pierwszej minuty.
	_check(Game.state != null and Game.state.has_rooster("leghorn"),
			"nowa farma ma koguta, wiec kury maja dla kogo niesc")


func _test_data_files() -> void:
	_check(GameData.balance().has("start"), "balance.json ma sekcje start")
	_check(GameData.buildings().size() == 4, "buildings.json ma 4 budynki")
	_check(GameData.breeds().size() >= 8, "breeds.json ma co najmniej 8 ras")
	var translation := load("res://data/strings.pl.translation") as Translation
	_check(translation != null, "tlumaczenie pl wczytane")

	var ids := {}
	for def: Dictionary in GameData.buildings():
		var id: String = def.get("id", "")
		_check(id != "" and not ids.has(id), "unikalne id budynku: '%s'" % id)
		ids[id] = true
		for key in ["name", "desc"]:
			_check(_has_text(translation, def.get(key, "")), "tekst %s" % def.get(key, ""))

	for breed: Dictionary in GameData.breeds():
		var breed_id: String = breed.get("id", "")
		_check(breed_id != "", "rasa ma id")
		_check(ResourceLoader.exists(breed.get("sprite", "")), "grafika rasy '%s'" % breed_id)
		# 14.0: konwencja nazw wlasciciela <id>_<kura|kogut>_<miniaturka|portret>.
		_check(String(breed.get("sprite", "")).get_file().begins_with(breed_id + "_kura_miniaturka.")
				and String(breed.get("rooster_sprite", "")).get_file() == breed_id + "_kogut_miniaturka.svg"
				and String(breed.get("portrait", "")).get_file() == breed_id + "_kura_portret.webp",
				"14.0: nazwy plikow rasy '%s' wg konwencji" % breed_id)
		var cock_port := String(breed.get("rooster_portrait", ""))
		_check(cock_port.is_empty() or (cock_port.get_file() == breed_id + "_kogut_portret.webp"
				and ResourceLoader.exists(cock_port)), "14.0: portret koguta '%s'" % breed_id)
		_check(float(breed.get("egg_seconds", 0)) > 0.0, "czas znoszenia rasy '%s'" % breed_id)
		var buy := int(breed.get("price", 0))
		var sell := int(breed.get("sell_price", 0))
		_check(buy > 0 and sell > 0 and sell < buy, "cena kupna > ceny sprzedazy dla '%s'" % breed_id)
		_check(_has_text(translation, breed.get("rarity", "")), "nazwa rzadkosci rasy '%s'" % breed_id)
		_check(float(breed.get("incubate_seconds", 0)) > 0.0, "czas wykluwania rasy '%s'" % breed_id)
		_check(float(breed.get("grow_seconds", 0)) > 0.0, "czas wzrostu rasy '%s'" % breed_id)
		for required_id: String in Dictionary(breed.get("unlock", {})).get("breeds", []):
			_check(not GameData.breed(required_id).is_empty(),
					"rasa '%s' wymaga istniejacej rasy '%s'" % [breed_id, required_id])
		for key in ["name", "desc"]:
			_check(_has_text(translation, breed.get(key, "")), "tekst %s" % breed.get(key, ""))

	# Kazda rasa z sekcji start musi istniec w breeds.json.
	for breed_id: String in GameData.balance().get("start", {}).get("hens", []):
		_check(not GameData.breed(breed_id).is_empty(), "rasa startowa '%s' istnieje" % breed_id)

	# Teksty uzywane przez panel.
	for key in ["PANEL_HENS", "PANEL_CHICKS", "PANEL_FARM_AGE", "PANEL_INCUBATE",
			"PANEL_HATCHING", "PANEL_GROWING", "PANEL_LOCKED", "PANEL_NEED",
			"PANEL_NEED_MONEY", "PANEL_NEED_DAYS", "PANEL_NEED_HENS", "PANEL_NEED_FEED",
			"PANEL_NEED_BREED", "PANEL_FARM_CODE", "HINT_BREED_UNLOCKED", "PANEL_FEED_LEFT", "PANEL_EGGS_STORED", "PANEL_EGGS_WORTH",
			"PANEL_NEXT_EGG", "PANEL_SELL_EGGS", "PANEL_BUY_FEED", "PANEL_BUY_HEN",
			"PANEL_SOLD", "PANEL_FEED_BOUGHT", "PANEL_HEN_BOUGHT", "PANEL_SELL_HEN",
			"PANEL_HEN_SOLD", "HINT_NO_FEED", "HINT_WELCOME_BACK"]:
		_check(_has_text(translation, key), "tekst panelu %s" % key)


func _has_text(translation: Translation, key: String) -> bool:
	return translation != null and key != "" and translation.get_message(key) != &""


## Scena farmy musi zawierac budynki (zeby bylo je widac w edytorze),
## a kazdy z nich grafike i id istniejace w data/buildings.json.
func _test_farm_scene() -> void:
	var farm: Node2D = load("res://scenes/farm/farm.tscn").instantiate()
	var found := {}
	for child in farm.get_node("Objects").get_children():
		var building := child as Building
		if building == null:
			continue
		found[building.building_id] = true
		_check(not GameData.building(building.building_id).is_empty(),
				"budynek '%s' ma wpis w buildings.json" % building.building_id)
		var sprite := building.get_node("Sprite") as Sprite2D
		_check(sprite != null and sprite.texture != null, "budynek '%s' ma grafike" % building.building_id)
	for def: Dictionary in GameData.buildings():
		_check(found.has(def.get("id", "")), "budynek '%s' jest w scenie farmy" % def.get("id", ""))
	farm.free()


func _test_simulation() -> void:
	var seconds := float(GameData.breed("leghorn").get("egg_seconds", 0.0))

	# Jedna kura po czasie znoszenia daje dokladnie jedno jajko.
	var state := _laying_state()
	var result := _advance(state, seconds)
	_check(int(result["eggs_laid"]) == 1, "jedna kura, jedno jajko po %.0f s" % seconds)
	_check(state.eggs_on_ground.size() == 1, "jajko wyladowalo na wybiegu")
	_check(state.eggs_on_ground[0] == "leghorn", "jajko pamieta rase kury")
	_check(state.egg_count() == 0, "jajko nie trafia od razu do magazynu")

	# Przed czasem nie ma nic.
	var early := _fresh_state()
	_check(int(_advance(early, seconds - 5.0)["eggs_laid"]) == 0, "przed czasem brak jaja")

	# Trzy kury przez trzy cykle: dziewiec jaj.
	var flock := _laying_state(["leghorn", "leghorn", "leghorn"])
	_check(int(_advance(flock, seconds * 3.0)["eggs_laid"]) == 9, "3 kury x 3 cykle = 9 jaj")

	# Pasza sie zuzywa.
	var eating := _fresh_state(["leghorn"], 10.0)
	_advance(eating, 60.0)
	var expected := 10.0 - float(GameData.balance().get("economy", {}).get("feed_per_hen_day", 0.0)) / 1440.0
	_check(absf(eating.feed - expected) < 0.01, "zuzycie paszy przez minute")

	# Bez paszy nie ma jaj i jest sygnal o braku.
	var hungry := _fresh_state(["leghorn"], 0.0)
	var hungry_result := _advance(hungry, seconds * 2.0)
	_check(int(hungry_result["eggs_laid"]) == 0, "brak paszy = brak jaj")
	_check(bool(hungry_result["out_of_feed"]), "brak paszy jest raportowany")

	# Wynik nie zalezy od tego, czy liczymy jednym duzym krokiem czy wieloma
	# malymi. Kury szczepimy, zeby losowe choroby nie rozjechaly obu przebiegow
	# — ten test pilnuje calkowania czasu, a nie zdarzen losowych.
	var big := _fresh_state(["leghorn", "rhode"])
	var small := _fresh_state(["leghorn", "rhode"])
	for pair: FarmState in [big, small]:
		for bird: Chicken in pair.chickens:
			bird.vaccinated = true
	_advance(big, 600.0)
	for i in 600:
		_advance(small, 1.0)
	_check(big.eggs_on_ground.size() == small.eggs_on_ground.size(),
			"ten sam wynik przy roznych krokach czasu")

	# Pelny wybieg wstrzymuje znoszenie.
	var capacity := int(GameData.balance().get("run", {}).get("max_eggs_on_ground", 24))
	var full := _fresh_state(["leghorn"])
	for i in capacity:
		full.eggs_on_ground.append("leghorn")
	# 15.0.0: kury znosza bez koguta; przy pelnym wybiegu jaja ida do magazynu.
	_advance(full, seconds * 2.0)
	_check(full.egg_count() > 0, "pelny wybieg - nowe jaja ida prosto do magazynu")
	_check(full.eggs_on_ground.size() == capacity, "liczba jaj na wybiegu nie przekracza limitu")


func _test_economy() -> void:
	var economy: Dictionary = GameData.balance().get("economy", {})

	# Zbieranie: z wybiegu do magazynu.
	Game.new_game()
	Game.state.eggs_on_ground = ["leghorn", "leghorn"] as Array[String]
	_check(Game.collect_egg_of_breed("leghorn"), "zbieranie jajka udaje sie, gdy jest co zbierac")
	_check(int(Game.state.eggs.get("leghorn", 0)) == 1 and Game.state.eggs_on_ground.size() == 1,
			"jajko przeszlo na stan magazynu")
	_check(not Game.collect_egg_of_breed("cemani"), "nie ma jaj rasy, ktorej nie ma na wybiegu")
	Game.collect_egg_of_breed("leghorn")
	_check(not Game.collect_egg_of_breed("leghorn"), "pusty wybieg: nie ma czego zbierac")

	# Sprzedaz.
	Game.new_game()
	Game.state.eggs = {"leghorn": 4}
	var money_before := Game.state.money
	var earned := Game.sell_eggs()
	_check(is_equal_approx(earned, 4.0 * float(GameData.breed("leghorn").get("egg_value", 0))),
			"zarobek ze sprzedazy 4 jaj")
	_check(Game.state.money == money_before + earned, "pieniadze wzrosly o zarobek")
	_check(Game.state.egg_count() == 0, "magazyn jaj pusty po sprzedazy")
	_check(is_zero_approx(Game.sell_eggs()), "sprzedaz bez jaj nic nie daje")

	# Zakup paszy.
	Game.new_game()
	var feed_before := Game.state.feed
	Game.state.money = float(economy.get("feed_pack_price", 0))
	_check(Game.buy_feed(), "zakup paszy za dokladna kwote")
	_check(absf(Game.state.feed - (feed_before + float(economy.get("feed_pack_size", 0)))) < 0.01, "pasza doliczona")
	_check(is_zero_approx(Game.state.money), "pieniadze pobrane")
	_check(not Game.buy_feed(), "brak pieniedzy blokuje zakup paszy")

	# Zakup kury: tylko rasa odblokowana.
	Game.new_game()
	var hens_before := Game.state.hen_count()
	Game.state.money = float(GameData.breed("leghorn").get("price", 0))
	_check(Game.buy_hen("leghorn"), "zakup odblokowanej rasy za dokladna kwote")
	_check(Game.state.hen_count() == hens_before + 1, "kura dolaczyla do stada")
	_check(is_zero_approx(Game.state.money), "pieniadze za kure pobrane")
	_check(not Game.buy_hen("leghorn"), "brak pieniedzy blokuje zakup kury")
	_check(not Game.buy_hen("nieistniejaca"), "nieznana rasa nie da sie kupic")
	Game.state.money = 999999
	_open_all_breeds()
	_check(Game.buy_hen("cemani"), "najdrozsza rasa do kupienia, gdy stac gracza")

	# Kogut jest dwa razy drozszy od kury swojej rasy. Jeden kogut obsluguje
	# cale stado, wiec przy cenie kury byl najtanszym obowiazkowym zakupem
	# w grze — i dlatego nie bylo czego wazyc przy zakupie.
	var mnoznik: float = float(GameData.balance().get("economy", {})
			.get("rooster_price_multiplier", 2.5))
	_check(mnoznik >= 1.0 and mnoznik <= 20.0,
			"mnoznik ceny koguta trzyma sie rozsadku (%.2f)" % mnoznik)
	for breed: Dictionary in GameData.breeds():
		var id := String(breed.get("id", ""))
		var kura := FarmState.hen_buy_price(id, false)
		var kogut := FarmState.hen_buy_price(id, true)
		_check(is_equal_approx(kogut, kura * mnoznik),
				"kogut rasy '%s' kosztuje %.0f%% ceny kury (%.0f vs %.0f)"
						% [id, mnoznik * 100.0, kogut, kura])
		_check(is_equal_approx(kura, float(breed.get("price", 0))),
				"cena kury rasy '%s' bez zmian" % id)

	# Sprzedaz koguta: ten sam mnoznik co w kupnie, wiec tak jak kura
	# schodzi za ~70% swojej ceny kupna (wlasciciel, 24.11).
	for breed: Dictionary in GameData.breeds():
		var id2 := String(breed.get("id", ""))
		var kura_s := FarmState.hen_sell_price(id2)
		var kogut_s := FarmState.hen_sell_price(id2, false, true)
		_check(is_equal_approx(kogut_s, kura_s * mnoznik),
				"kogut rasy '%s' sprzedaje sie za %.0f%% ceny kury (%.0f vs %.0f)"
						% [id2, mnoznik * 100.0, kogut_s, kura_s])
		_check(kogut_s < FarmState.hen_buy_price(id2, true),
				"kogut rasy '%s': sprzedaz tansza niz kupno" % id2)
	_check(is_zero_approx(FarmState.hen_sell_price("leghorn", true, true)),
			"chory kogut nie idzie po cenie zdrowego")

	# I to samo przy kasie, nie tylko w tabelce.
	Game.new_game()
	_open_all_breeds()
	var cena_kury := FarmState.hen_buy_price("leghorn", false)
	Game.state.money = cena_kury * mnoznik - 1.0
	_check(not Game.buy_hen("leghorn", true),
			"na koguta nie wystarcza kwota o zlotowke za mala")
	Game.state.money = cena_kury * mnoznik
	var kogutow_przed := Game.state.rooster_count()
	_check(Game.buy_hen("leghorn", true), "kogut do kupienia za podwojna cene")
	_check(Game.state.rooster_count() == kogutow_przed + 1, "kogut dolaczyl do stada")
	_check(is_zero_approx(Game.state.money), "za koguta pobrano pelna cene koguta")
	var za_koguta := Game.sell_hen("leghorn", true)
	_check(is_equal_approx(za_koguta, FarmState.hen_sell_price("leghorn", false, true)),
			"sprzedaz koguta przy kasie daje cene koguta (%.0f zl)" % za_koguta)

	# Wartosc jaj zalezy od stada.
	Game.new_game()
	Game.state.eggs = {"leghorn": 1}
	_check(is_equal_approx(Game.state.eggs_value(), float(GameData.breed("leghorn").get("egg_value", 0))),
			"wartosc jajka przy stadzie leghornow")
	Game.new_game()


## Zapis musi przetrwac restart gry i nie moze sie wywracac na smieciach.
func _test_save() -> void:
	var path := "user://test_save.json"
	SaveGame.clear(path)
	_check(not SaveGame.has_save(path), "brak zapisu na starcie testu")
	_check(SaveGame.load_state(path).is_empty(), "odczyt bez pliku zwraca pustke")

	var state := _fresh_state(["leghorn", "cemani"], 12.5)
	state.money = 777
	state.eggs = {"leghorn": 5}
	state.eggs_on_ground = ["leghorn", "rhode", "leghorn"] as Array[String]
	state.chickens[0].since_last_egg = 13.0
	_check(SaveGame.save_state(state, path), "zapis sie udaje")

	var loaded := SaveGame.load_state(path)
	_check(not loaded.is_empty(), "odczyt zwraca dane")
	var back: FarmState = loaded["state"]
	_check(back.money == 777, "pieniadze po odczycie")
	_check(int(back.eggs.get("leghorn", 0)) == 5 and back.eggs_on_ground.size() == 3,
			"jaja po odczycie")
	_check(back.eggs_on_ground.count("rhode") == 1, "rasa jajka na wybiegu po odczycie")
	_check(absf(back.feed - 12.5) < 0.01, "pasza po odczycie")
	_check(back.hen_count() == 2, "liczba kur po odczycie")
	_check(back.chickens[0].breed_id == "leghorn" and back.chickens[1].breed_id == "cemani",
			"rasy kur po odczycie")
	_check(absf(back.chickens[0].since_last_egg - 13.0) < 0.01, "postep kury po odczycie")
	_check(float(loaded["elapsed"]) >= 0.0, "czas od zapisu nie jest ujemny")

	# Uszkodzony plik nie moze wywrocic gry.
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{to nie jest json")
	broken.close()
	_check(SaveGame.load_state(path).is_empty(), "uszkodzony zapis jest pomijany")

	# Zapis z nowszej wersji gry tez pomijamy, zamiast zgadywac uklad pol.
	var future := FileAccess.open(path, FileAccess.WRITE)
	future.store_string(JSON.stringify({"version": SaveGame.VERSION + 5, "money": 10}))
	future.close()
	_check(SaveGame.load_state(path).is_empty(), "zapis z nowszej wersji jest pomijany")

	# Kura rasy, ktorej juz nie ma w breeds.json, znika — reszta zapisu zostaje.
	var odd := FileAccess.open(path, FileAccess.WRITE)
	odd.store_string(JSON.stringify({
		"version": SaveGame.VERSION, "saved_at": Time.get_unix_time_from_system(),
		"money": 5, "eggs": {}, "eggs_on_ground": [], "feed": 1.0,
		"chickens": [{"breed": "dinozaur", "since_last_egg": 0.0}, {"breed": "leghorn", "since_last_egg": 0.0}]}))
	odd.close()
	var repaired: FarmState = SaveGame.load_state(path)["state"]
	_check(repaired.hen_count() == 1 and repaired.chickens[0].breed_id == "leghorn",
			"nieznana rasa w zapisie jest pomijana")
	SaveGame.clear(path)


## Czas spedzony poza gra ma sie liczyc tak samo jak czas na ekranie,
## ale nie wiecej niz limit z balance.json.
func _test_offline() -> void:
	var seconds := float(GameData.breed("leghorn").get("egg_seconds", 0.0))
	var max_hours := float(GameData.balance().get("offline", {}).get("max_hours", 8.0))
	_check(max_hours > 0.0, "balance.json ma limit godzin offline")

	# Dwie godziny nieobecnosci przy duzym zapasie paszy. Kura zaszczepiona,
	# bo inaczej moze w tym czasie zachorowac i przestac niesc — test
	# sprawdza limit wybiegu, a nie choroby.
	var away := _laying_state(["leghorn"], 10000.0)
	for hen: Chicken in away.chickens:
		hen.vaccinated = true
	var laid := int(_advance(away, 7200.0)["eggs_laid"])
	var capacity := int(GameData.balance().get("run", {}).get("max_eggs_on_ground", 24))
	# Limit wybiegu dotyczy juz tylko tego, ile jaj na nim lezy; nadmiar idzie
	# do magazynu, wiec przez dwie godziny kura znosi pelna pule.
	# +-1: krok 10 s zegara x 1/3 daje bledy zaokraglen ulamkow.
	_check(absi(laid - int(7200.0 / seconds)) <= 1, "dwie godziny to pelna pula jaj (%d)" % laid)
	_check(away.eggs_on_ground.size() <= capacity, "na wybiegu lezy najwyzej tyle, ile miesci")
	_check(away.egg_count() > 0, "reszta czeka w magazynie")

	# Limit: nieobecnosc dluzsza niz `max_hours` liczy sie jak `max_hours`.
	var long_state := _fresh_state(["leghorn"], 10000.0)
	for hen: Chicken in long_state.chickens:
		hen.vaccinated = true
	var over_limit := (max_hours + 48.0) * 3600.0
	var clamped := clampf(over_limit, 0.0, max_hours * 3600.0)
	_check(clamped == max_hours * 3600.0, "czas offline jest przycinany do limitu")
	_advance(long_state, clamped)
	_check(long_state.eggs_on_ground.size() <= capacity,
			"po dlugiej przerwie wybieg nie przekracza limitu")

	# Cofniety zegar nie moze dawac ujemnego postepu.
	var back_in_time := _fresh_state(["leghorn"], 100.0)
	var before := back_in_time.feed
	_advance(back_in_time, -500.0)
	_check(absf(back_in_time.feed - before) < 0.001, "cofniety zegar niczego nie zmienia")


## Inkubator: jaja -> pisklę -> dorosla kura.
func _test_incubator() -> void:
	Game.new_game()
	# 15.0.0 (KW1): do inkubatora ida tylko jaja ZAPLODNIONE, 1 jajo = 1 piskle.
	_check(Game.eggs_per_chick() == 1, "KW1: jedno jajo = jedno pisklę")
	Game.state.eggs = {"leghorn": 50}
	_check(not Game.can_incubate("leghorn"), "KW1: zwykle jaja (na sprzedaz) nie ida do inkubatora")
	Game.state.add_fert("leghorn", [4, 5, 6])

	_check(not Game.incubate("cemani"), "nie da sie wlozyc jaj rasy, ktorej sie nie ma")
	_check(Game.incubate("leghorn"), "wlozenie jaj posiadanej rasy udaje sie")
	_check(Game.state.fert_count("leghorn") == 0 and Game.state.egg_count() == 50,
			"zaplodnione jajo znika z magazynu, zwykle zostaja")
	_check(Game.state.incubating.size() == 1 and Game.state.incubating[0].traits.is_empty(),
			"15.3.8: partia trafila do inkubatora (cechy losuje wyklucie)")
	_check(not Game.incubate("leghorn"), "bez jaj nie da sie wlozyc kolejnej partii")

	# Limit miejsc.
	Game.new_game()
	Game.state.coop_level = 9
	for i in Game.incubator_slots() + 1:
		Game.state.add_fert("leghorn", [1, 1, 1])
	for i in Game.incubator_slots():
		_check(Game.incubate("leghorn"), "miejsce %d w inkubatorze" % (i + 1))
	_check(not Game.incubate("leghorn"), "pelny inkubator nie przyjmuje wiecej jaj")

	# Przebieg w czasie: wyklucie, potem dorastanie.
	var state := _fresh_state(["leghorn"], 10000.0)
	state.incubating.append(EggBatch.create("leghorn", 1))
	var incubate_seconds := float(GameData.breed("leghorn").get("incubate_seconds", 0.0))
	var grow_seconds := float(GameData.breed("leghorn").get("grow_seconds", 0.0))
	var hens_before := state.hen_count()

	var result := _advance(state, incubate_seconds)
	_check(int(result["hatched"]) == 1, "po czasie wykluwania powstaje pisklę")
	_check(state.incubating.is_empty() and state.chicks.size() == 1, "partia zamienia sie w pisklę")

	result = _advance(state, grow_seconds)
	_check(int(result["grown_up"]) == 1, "pisklę dorasta")
	_check(state.chicks.is_empty(), "pisklę znika z listy piskląt")
	_check(state.hen_count() == hens_before + 1, "dorosla kura dolacza do stada")

	# Kura jedwabista przyspiesza inkubator.
	var plain := _fresh_state(["leghorn"], 10000.0)
	var silky := _fresh_state(["leghorn", "jedwabista"], 10000.0)
	plain.incubating.append(EggBatch.create("leghorn", 1))
	silky.incubating.append(EggBatch.create("leghorn", 1))
	_advance(plain, incubate_seconds * 0.75)
	_advance(silky, incubate_seconds * 0.75)
	_check(silky.chicks.size() > plain.chicks.size(), "jedwabista przyspiesza wykluwanie")

	# Pisklęta jedza, ale mniej niz dorosle.
	var with_chick := _fresh_state(["leghorn"], 100.0)
	var adults_only := with_chick.feed_per_day()
	with_chick.chicks.append(Chick.create("leghorn"))
	_check(with_chick.feed_per_day() > adults_only, "pisklę tez zjada pasze")
	_check(with_chick.feed_per_day() < adults_only * 2.0, "pisklę zjada mniej niz dorosla kura")
	Game.new_game()


## Sklep bez barier: kazda rasa stoi w nim od pierwszej minuty, a cena jest
## jedna, niezaleznie od tego, ktora to sztuka. Dawniej rasy odblokowywaly
## sie po przekroczeniu progu pieniedzy — gracz czytal te progi jak ceny
## i slusznie uznal za sztuczne.
func _test_shop_is_open() -> void:
	var state := _fresh_state(["leghorn"], 10.0)
	for breed: Dictionary in GameData.breeds():
		var breed_id: String = breed.get("id", "")
		_check(state.is_unlocked(breed_id), "rasa '%s' dostepna od startu" % breed_id)
		_check(not breed.has("unlock"), "rasa '%s' nie ma juz progu odblokowania" % breed_id)
	_check(Simulation.check_unlocks(state).is_empty(), "nie ma czego odblokowywac")

	# Cena kupna i sprzedazy jest ta sama przy pierwszej i przy kolejnej sztuce.
	Game.new_game()
	Game.state.money = 100000.0
	Game.state.chickens.clear()
	_open_all_breeds()
	var price := float(GameData.breed("cemani").get("price", 0))
	var before := Game.state.money
	_check(Game.buy_hen("cemani"), "najdrozsza rasa do kupienia od razu")
	var first_cost := before - Game.state.money
	before = Game.state.money
	_check(Game.buy_hen("cemani"), "druga sztuka tej samej rasy")
	var second_cost := before - Game.state.money
	_check(is_equal_approx(first_cost, price) and is_equal_approx(second_cost, price),
			"obie sztuki kosztuja tyle samo")
	var sell := Game.sell_hen("cemani")
	_check(sell > price * 0.5, "sprzedaz oddaje wiecej niz polowe ceny zakupu")
	_check(is_equal_approx(sell, FarmState.hen_sell_price("cemani")), "stawka zgodna z breeds.json")

	# Historia rasy pokazuje sie raz, przy pierwszej sztuce.
	Game.new_game()
	Game.state.money = 100000.0
	Game.state.unlocked_breeds.clear()
	_open_all_breeds()
	_check(not Game.state.has_ever_owned("brahma"), "na starcie gracz nie mial tej rasy")
	Game.buy_hen("brahma")
	_check(Game.state.has_ever_owned("brahma"), "pierwsza sztuka zapisuje sie w kolekcji")
	Game.buy_hen("brahma")
	_check(Game.state.hens_of_breed("brahma") == 2, "druga sztuka tez trafia do stada")
	Game.new_game()

## Odblokowywanie ras: warunki musza byc spelnione w calosci.
func _test_unlocks() -> void:
	var state := _fresh_state(["leghorn"], 0.0)
	state.unlocked_breeds.clear()
	state.ensure_starting_unlocks()
	_check(state.is_unlocked("leghorn"), "rasa bez warunkow jest dostepna od startu")
	_check(not state.is_unlocked("rhode"), "rasa z warunkami startuje zablokowana")

	var need: Dictionary = GameData.breed("rhode").get("unlock", {})
	state.money = float(need.get("money", 0))
	_check(Simulation.check_unlocks(state).is_empty(), "same pieniadze nie wystarcza")

	while state.hen_count() < int(need.get("hens", 0)):
		state.chickens.append(Chicken.create("leghorn"))
	state.feed = float(need.get("feed", 0))
	state.days = int(need.get("days", 0))
	var fresh := Simulation.check_unlocks(state)
	_check(fresh.has("rhode"), "komplet warunkow odblokowuje rase")
	_check(state.is_unlocked("rhode"), "odblokowana rasa zostaje w stanie")
	_check(Simulation.check_unlocks(state).is_empty(), "rasa odblokowuje sie tylko raz")

	# 13.7.0: dni gospodarstwa to dni KALENDARZOWE od zalozenia fermy.
	var clock := _fresh_state(["leghorn"], 10000.0)
	clock.founded_day = FarmState.day_index(Time.get_unix_time_from_system()) - 2
	_advance(clock, 1.0)
	_check(clock.days == 2, "dwa dni kalendarzowe po zalozeniu licznik dni pokazuje 2")
	var nowa := FarmState.from_start_config(GameData.balance().get("start", {}))
	_check(nowa.founded_day == FarmState.day_index(Time.get_unix_time_from_system()) and nowa.days == 0,
			"nowa ferma: dzien zalozenia dzis, 0 dni")


## Glod: po okresie laski kury padaja i zostawiaja zwloki, ktore sie rozkladaja.
func _test_hunger() -> void:
	var hunger: Dictionary = GameData.balance().get("hunger", {})
	var grace := float(hunger.get("grace_seconds", 180.0))

	var state := _fresh_state(["leghorn", "leghorn", "leghorn"], 0.0)
	var short_result := _advance(state, grace * 0.5)
	_check(int(short_result["died_hunger"]) == 0, "w okresie laski zadna kura nie pada")
	_check(bool(short_result["out_of_feed"]), "brak paszy jest raportowany")
	_check(int(short_result["eggs_laid"]) == 0, "glodne kury nie znosza jaj")

	var starved := _fresh_state(["leghorn", "leghorn", "leghorn"], 0.0)
	var long_result := _advance(starved, grace + float(hunger.get("death_interval_seconds", 50.0)) * 2.5)
	_check(int(long_result["died_hunger"]) > 0, "po okresie laski kury zaczynaja padac")
	_check(starved.corpses.size() + int(long_result["rotted"]) == int(long_result["died_hunger"]),
			"po kazdej kurze zostaja zwloki")
	var run := Simulation.run_area()
	var inside := true
	for corpse: Corpse in starved.corpses:
		inside = inside and run.has_point(corpse.position())
	_check(inside, "zwloki leza na wybiegu, a nie poza nim")

	# Nakarmienie zeruje licznik glodu.
	starved.feed = 50.0
	_advance(starved, 1.0)
	_check(is_zero_approx(starved.hunger_seconds), "nakarmione stado przestaje glodowac")

	# Zwloki znikaja po czasie rozkladu.
	var rotting := _fresh_state(["leghorn"], 100.0)
	rotting.corpses.append(Corpse.create("leghorn", run.get_center()))
	# 14.2.6: rozklad w czasie natury (grupa zwloki) - na zegarku / tempo.
	var total := rotting.corpses[0].total_seconds() / Czas.factor("zwloki")
	# 13.8.0: rozklad liczy sie zegarem (Simulation.advance, nie _advance).
	rotting.chickens.clear()
	Simulation.advance(rotting, total * 0.5)
	_check(rotting.corpses.size() == 1, "w polowie rozkladu zwloki jeszcze leza")
	_check(rotting.corpses[0].progress() > 0.3, "postep rozkladu rosnie")
	Simulation.advance(rotting, total * 0.6)
	_check(rotting.corpses.is_empty(), "po czasie rozkladu zwloki znikaja")

	# Przy nadrabianiu czasu stado nie moze wyginac do zera.
	var away: Array[String] = []
	for i in 10:
		away.append("leghorn")
	var offline := _fresh_state(away, 0.0)
	# Lis w tle nie ma bezpiecznika (12.21) - tu mierzymy sam glod.
	var lis := _snapshot_event("fox")
	_never_event("fox")
	_advance(offline, 24.0 * 3600.0, true)
	_restore_event("fox", lis)
	_check(offline.hen_count() > 0, "po dlugiej przerwie bez paszy stado nie ginie w calosci")
	_check(offline.hen_count() >= 5, "bezpiecznik offline zostawia polowe stada")
	Game.new_game()


## Choroby (12.20): ogniska. Chora nie znosi i pada po death_minutes minutach
## REALNYCH; wybuch zaraza 30-100% stada po jednej kurze co minute; leku nie
## ma; szczepionka chroni tylko zdrowe; po ognisku 3-12 godzin spokoju.
func _test_disease() -> void:
	var backup := _snapshot_event("disease")
	var fox_backup := _snapshot_event("fox")
	_never_event("fox")
	var disease: Dictionary = GameData.balance().get("disease", {})
	var scale := _scale()
	var death_real := float(disease.get("death_seconds", 100.0)) / scale

	var sick := _fresh_state(["cemani"], 100.0)
	sick.chickens[0].sick = true
	var before := sick.eggs_on_ground.size()
	_advance(sick, 60.0)
	_check(sick.eggs_on_ground.size() == before, "chora kura nie znosi jaj")
	_check(sick.chickens[0].progress() == 0.0, "postep jajka chorej kury stoi na zerze")

	# Smierc liczona zegarkiem: tuz przed czasem zyje, po czasie pada.
	var dying := _fresh_state(["leghorn"], 100.0)
	dying.chickens[0].sick = true
	var early := _advance(dying, (death_real - 10.0) * scale)
	_check(int(early["died_disease"]) == 0, "chora zyje jeszcze chwile przed czasem")
	var result := _advance(dying, 15.0 * scale)
	_check(int(result["died_disease"]) == 1, "chora kura pada po death_minutes minutach realnych")
	_check(dying.chickens.is_empty() and dying.corpses.size() == 1, "po chorej kurze zostaja zwloki")
	_check(float(disease.get("death_seconds", 0.0)) / scale <= 360.0, "choroba zabija w kilka minut, nie w kwadrans")

	# Krzywa szansy: do 10 ptakow zero, potem rosnie ze stadem.
	_check(FarmState.disease_rate_per_day(5) == 0.0, "stado 5: zero szansy")
	_check(FarmState.disease_rate_per_day(10) == 0.0, "stado 10: zero szansy")
	# Szansa na godzine ZEGARA (dawna miara): na dobe natury x tempo / 24.
	var r20 := FarmState.disease_rate_per_day(20) * _scale() / 24.0
	var r50 := FarmState.disease_rate_per_day(50) * _scale() / 24.0
	var r100 := FarmState.disease_rate_per_day(100) * _scale() / 24.0
	_check(r20 > 0.0 and r20 <= 0.1, "stado 20: niska szansa (%.3f/h)" % r20)
	_check(r50 >= 0.3, "stado 50: czesta choroba (%.2f/h)" % r50)
	_check(r100 > r50 and r100 >= 1.0, "stado 100: bardzo czesta (%.2f/h)" % r100)
	# 13.1.0: powyzej 50 wykladniczo - 100 ptakow ok. 100x czesciej niz 20.
	_check(r100 / r20 >= 80.0 and r100 / r20 <= 130.0, "100 ptakow ok. 100x czesciej niz 20 (%.0fx)" % (r100 / r20))
	var r150 := FarmState.disease_rate_per_day(150) * _scale() / 24.0
	var r15 := FarmState.disease_rate_per_day(15) * _scale() / 24.0
	_check(r150 > r100 * 5.0, "150 ptakow jeszcze duzo czesciej")
	_check(r15 > 0.0 and r15 < r20,
			"miedzy punktami liniowo")

	# 12.22 (wlasciciel 25.11): ognisko bierze JEDNA rase, zaraza wszystkie
	# jej niezaszczepione ptaki, inne rasy sa odporne.
	var mix := _fresh_state([], 10000000.0)
	for i in 12:
		mix.chickens.append(Chicken.create("leghorn"))
	for i in 7:
		mix.chickens.append(Chicken.create("rhode"))
	var picked := {}
	for i in 200:
		var trial := _fresh_state([], 1.0)
		for hen: Chicken in mix.chickens:
			trial.chickens.append(Chicken.create(hen.breed_id))
		var out := _empty_out()
		Simulation._start_outbreak(trial, out, 1 << 30)
		var rasa := String(out.get("outbreak_breed", ""))
		picked[rasa] = true
		var ile := 12 if rasa == "leghorn" else 7
		if int(out.get("outbreak", 0)) != ile or trial.outbreak_breed != rasa:
			_check(false, "ognisko %s planuje %d zarazen (jest %d)" % [rasa, ile, int(out.get("outbreak", 0))])
			break
	_check(picked.has("leghorn") and picked.has("rhode") and picked.size() == 2,
			"ognisko losuje jedna z ras na fermie (%s)" % str(picked.keys()))

	# Przezywalnosc: losowana przy wybuchu, 0%, 10%, 20% albo 30%.
	var szanse := {}
	var zle := 0
	for i in 300:
		var herd := _herd(15)
		Simulation._start_outbreak(herd, _empty_out(), 1 << 30)
		var p := int(round(herd.outbreak_survive * 100.0))
		szanse[p] = true
		if not p in [0, 10, 20, 30]:
			zle += 1
	_check(zle == 0 and szanse.has(0) and szanse.has(30), "przezywa 0-30%% chorych, co 10%% (%s)" % str(szanse.keys()))

	# Przebieg ogniska: pierwsza od razu, potem jedna na minute. 40 leghornow
	# choruje, 60 zaszczepionych rhode jest bezpiecznych; nikt nie przezywa.
	disease["rate_per_day"] = [[0, 100000.0 * 72.0]]
	disease["survive_share_min"] = 0.0
	disease["survive_share_max"] = 0.0
	var farm := _herd(40)
	# 10, nie 60: powyzej 50 ptakow zaraza roznosi sie szybciej (13.1.0).
	for i in 10:
		var odporna := Chicken.create("rhode")
		odporna.vaccinated = true
		farm.chickens.append(odporna)
	_past_grace(farm)
	# 90 s zamiast 60: kostka rzuca co pelne 60 s zegara, a krok 1 s gry to
	# 3 s zegara z bledem zaokraglen — rowne 60 bywa 59,9999.
	var start := _advance(farm, 90.0 * scale)
	_check(int(start.get("outbreak", 0)) == 40, "wybuch zaplanowal 40 zarazen (cala rasa)")
	_check(farm.outbreak_on and farm.outbreak_breed == "leghorn", "ognisko trwa, rasa leghorn")
	var sick_now := farm.sick_count()
	_check(sick_now >= 1 and sick_now <= 2, "na starcie choruje jedna, najwyzej dwie (%d)" % sick_now)
	_advance(farm, 180.0 * scale)
	_check(farm.sick_count() == sick_now + 3, "trzy minuty pozniej o trzy chore wiecej (%d)" % farm.sick_count())
	# Pare godzin: ognisko wygasa po dokladnie 40 stratach.
	var dead := 0
	var over := 0
	var over_dead := -1
	var new_outbreaks := 0
	for i in 120:
		var step := _advance(farm, 60.0 * scale)
		dead += int(step["died_disease"])
		new_outbreaks += 1 if int(step.get("outbreak", 0)) > 0 else 0
		if int(step.get("outbreak_over", 0)) > 0:
			over += 1
			over_dead = int(step.get("outbreak_dead", -1))
	_check(dead == 40, "ognisko zabilo dokladnie 40 kur (%d)" % dead)
	_check(farm.hen_count() == 10 and farm.hens_of_breed("rhode") == 10, "inna rasa (zaszczepiona) nietknieta (%d)" % farm.hen_count())
	_check(over == 1 and over_dead == 40, "koniec ogniska zgloszony raz, z bilansem 40")
	_check(not farm.outbreak_on and farm.sick_count() == 0, "po ognisku nikt nie choruje")
	_check(new_outbreaks == 0, "w czasie spokoju nie wybucha nowe ognisko")
	var calm_h := farm.disease_calm / 3600.0
	_check(calm_h > 0.0 and calm_h <= float(disease.get("calm_seconds_max", 14400.0)) / 3600.0,
			"po ognisku spokoj (zostalo %.1f h)" % calm_h)
	# Koniec spokoju: przy szansie 100000/h kolejne ognisko wybucha od razu.
	for i in 10:
		farm.chickens.append(Chicken.create("marans"))
	_advance(farm, farm.disease_calm / Czas.factor("choroba") + 120.0 * scale)
	_check(farm.outbreak_on or farm.sick_count() > 0 or farm.hen_count() < 70,
			"po spokoju choroba wraca")

	# Ozdrowiency: przy 30% czesc chorych wstaje, reszta pada, wszyscy z tej
	# rasy przechodza chorobe, a ozdrowiali sa juz odporni.
	disease["survive_share_min"] = 0.3
	disease["survive_share_max"] = 0.3
	var ozdrowiency := _herd(200)
	_past_grace(ozdrowiency)
	var padly := 0
	var wstaly := 0
	var bilans := -1
	for i in 260:
		var step := _advance(ozdrowiency, 60.0 * scale)
		padly += int(step["died_disease"])
		wstaly += int(step.get("recovered", 0))
		if int(step.get("outbreak_over", 0)) > 0:
			bilans = int(step.get("outbreak_saved", -1))
			break
	_check(padly + wstaly == 200, "cala rasa przeszla chorobe (padlo %d, wyzdrowialo %d)" % [padly, wstaly])
	_check(wstaly >= 35 and wstaly <= 85, "przezylo okolo 30%% (%d z 200)" % wstaly)
	_check(bilans == wstaly, "koniec ogniska podaje liczbe ozdrowialych")
	var odporne := 0
	for hen: Chicken in ozdrowiency.chickens:
		if hen.vaccinated and not hen.sick:
			odporne += 1
	_check(odporne == wstaly, "ozdrowiale sa odporne (%d)" % odporne)
	disease["survive_share_min"] = 0.0
	disease["survive_share_max"] = 0.0

	# Spokoj trwa od calm_hours_min do calm_hours_max.
	var low := float(disease.get("calm_seconds_min", 3600.0))
	var high := float(disease.get("calm_seconds_max", 14400.0))
	var calm_bad := 0
	for i in 50:
		var x := _herd(20)
		x.outbreak_on = true
		Simulation._end_outbreak(x, _empty_out())
		if x.disease_calm < low or x.disease_calm > high:
			calm_bad += 1
	_check(calm_bad == 0 and low / _scale() >= 3.0 * 3600.0 - 1.0 and high / _scale() <= 12.0 * 3600.0 + 1.0, "spokoj 3-12 godzin")

	# Szczepienie: zaszczepione nie lapia, ognisko gasnie, gdy brak kogo zarazic.
	var vax := _herd(100)
	_past_grace(vax)
	for i in 60:
		vax.chickens[i].vaccinated = true
	var vax_dead := 0
	for i in 90:
		vax_dead += int(_advance(vax, 60.0 * scale)["died_disease"])
	var vax_sick := 0
	for hen: Chicken in vax.chickens:
		if hen.vaccinated and hen.sick:
			vax_sick += 1
	_check(vax_sick == 0, "zaszczepiona kura nie choruje")
	_check(vax_dead == 40, "przy 100%% padaja tylko niezaszczepione (%d z 40)" % vax_dead)
	_check(vax.hen_count() == 60, "zaszczepione przezyly (%d)" % vax.hen_count())

	# Cale stado zaszczepione: kostka nie ma kogo zarazic.
	var all_vax := _herd(50)
	_past_grace(all_vax)
	for hen: Chicken in all_vax.chickens:
		hen.vaccinated = true
	var none := _advance(all_vax, 3600.0 * scale)
	_check(int(none.get("outbreak", 0)) == 0 and not all_vax.outbreak_on, "w pelni zaszczepione stado nie choruje")

	# Karencja: mloda farma nie choruje mimo pewnej kostki.
	var young := _herd(100)
	var quiet := _advance(young, 600.0 * scale)
	_check(int(quiet["got_sick"]) == 0, "w okresie ochronnym nikt nie choruje")

	# Gra w tle: bezpiecznik strat (polowa stada) dziala tez na ognisko.
	var away := _herd(100)
	_past_grace(away)
	var away_out := _advance(away, 3.0 * 3600.0 * scale, true)
	var away_loss := int(away_out["died_disease"])
	_check(away_loss > 0 and away_loss <= 50, "w tle ognisko zabija najwyzej polowe (%d)" % away_loss)
	_restore_event("disease", backup)

	# Domyslna krzywa: stado 10 nie choruje przez dobe.
	var small := _herd(10)
	_past_grace(small)
	var small_out := _advance(small, 24.0 * 3600.0 * scale, true)
	_check(int(small_out["got_sick"]) == 0, "stado do 10 ptakow nie choruje wcale")

	# Domyslna krzywa: stado 100 bez szczepien choruje w ciagu doby.
	var big := _herd(100)
	_past_grace(big)
	var big_sick := 0
	for i in 24:
		big_sick += int(_advance(big, 3600.0 * scale)["got_sick"])
	_check(big_sick > 0, "stado 100 bez szczepien choruje w ciagu doby")

	# Zapis przenosi ognisko i spokoj.
	var saved := _herd(30)
	saved.outbreak_on = true
	saved.outbreak_left = 7
	saved.outbreak_timer = 12.5
	saved.outbreak_dead = 3
	saved.disease_calm = 999.0
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(saved))["state"]
	_check(back.outbreak_on and back.outbreak_left == 7 and back.outbreak_dead == 3
			and is_equal_approx(back.outbreak_timer, 12.5) and is_equal_approx(back.disease_calm, 999.0),
			"ognisko i spokoj przezywaja zapis")
	var old_save := SaveGame.to_dict(_herd(3))
	for key: String in ["outbreak_on", "outbreak_left", "outbreak_timer", "outbreak_dead", "disease_calm"]:
		old_save.erase(key)
	var old_back: FarmState = SaveGame.from_dict(old_save)["state"]
	_check(not old_back.outbreak_on and old_back.disease_calm == 0.0, "stary zapis bez ogniska wczytuje sie")

	_restore_event("disease", backup)
	_restore_event("fox", fox_backup)
	Game.new_game()


## Stado `count` leghornow z zapasem paszy na dlugo.
func _herd(count: int) -> FarmState:
	var hens: Array[String] = []
	for i in count:
		hens.append("leghorn")
	return _fresh_state(hens, 10000000.0)


## Przesuwa wiek farmy za karencje zdarzen (pol godziny zegarka z zapasem).
func _past_grace(state: FarmState) -> void:
	state.played_real = 7200.0


func _empty_out() -> Dictionary:
	return {"died_hunger": 0, "died_disease": 0, "fox_took": 0, "got_sick": 0}


## Lis: przychodzi, daje graczowi chwile na reakcje i dopiero potem zabiera
## czesc stada — nigdy calosci.
func _test_fox() -> void:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var hens: Array[String] = []
	for i in 20:
		hens.append("leghorn")

	# Karencja: przez pierwsze pol godziny gry lis nie przychodzi wcale.
	var young := _fresh_state(hens, 100000.0)
	_check(young.played_seconds() < float(fox.get("grace_seconds", 600.0)) / _scale(),
			"nowa farma jest jeszcze w okresie ochronnym")
	var quiet := _advance(young, 600.0)
	_check(int(quiet["fox_arrived"]) == 0 and int(quiet["fox_blocked"]) == 0,
			"w okresie ochronnym lis nie podchodzi ani razu")

	# Male stado lis zostawia w spokoju nawet po karencji.
	var tiny := _fresh_state(["leghorn", "leghorn"], 100.0)
	_arm_fox(tiny)
	var tiny_result := _advance(tiny, 5.0)
	_check(int(tiny_result["fox_arrived"]) == 0, "przy malym stadzie lis nie przychodzi")
	_check(tiny.hen_count() == 2, "male stado zostaje nietkniete")

	# Wejscie: lis od razu porywa pierwsza kure i zostaje na wybiegu.
	var state := _fresh_state(hens, 100000.0)
	_arm_fox(state)
	# Zwloki zostaja z szansa carcass_share (0,5) na kazda zabita kure. Przy
	# trzech ofiarach raz na osiem przebiegow nie zostawalo nic i test
	# "migal". Tu chcemy pewnosci, wiec szansa 100%; wraca na koncu testu.
	var fox_cfg: Dictionary = GameData.balance()["fox"]
	var stary_udzial: float = float(fox_cfg.get("carcass_share", 0.5))
	fox_cfg["carcass_share"] = 1.0
	var arrival := _advance(state, 1.0)
	_check(int(arrival["fox_arrived"]) == 1, "lis przychodzi, gdy kostka padnie")
	_check(int(arrival["fox_took"]) >= 1, "pierwsza kura ginie zaraz po wejsciu")
	_check(state.fox_visit_left > 0.0, "wizyta trwa dalej")
	_check(state.fox_kill_left >= 1, "lis ma jeszcze lup do wziecia")
	# 13.0.2: zycie lisa losowane 5..50 (Gauss), pasek zaczyna pelny.
	_check(state.fox_hp_max >= int(fox.get("hp_min", 5)) and state.fox_hp_max <= int(fox.get("hp_max", 50))
			and state.fox_taps_left == state.fox_hp_max,
			"lis dostaje pelne zycie z przedzialu (%d)" % state.fox_hp_max)

	# 13.0.4 (wlasciciel 27.11): lup to PROCENT stada, 30..100%.
	var limit := int(arrival["fox_took"]) + state.fox_kill_left
	_check(limit >= int(round(0.3 * 20)) or state.fox_massacre,
			"lup nie mniejszy niz 30%% stada (%d z 20)" % limit)
	_check(limit <= 20, "lup nie wiekszy niz stado (%d)" % limit)

	# Lis zabija STOPNIOWO, co kilka sekund jedna kure — a nie wszystkie naraz.
	# Krok dobieramy tak, zeby zmiescil sie miedzy dwoma zabojstwami.
	var krok := float(fox.get("kill_interval_max", 10.0)) * _scale()
	var w_trakcie := _advance(state, krok)
	_check(int(w_trakcie["fox_took"]) > 0, "w trakcie wizyty gina kolejne kury")
	# Od 13.0.4 odstepy skracaja sie przy wiekszym lupie (caly lup w ok.
	# minute), wiec w 10 s moga zginac najwyzej 3-4.
	_check(int(w_trakcie["fox_took"]) <= 4,
			"ale po jednej, nie hurtem (%d w %ds)" % [int(w_trakcie["fox_took"]), int(krok)])
	_check(state.hen_count() > 20 - limit - 1, "nie wszystkie od razu — zabija po kolei")

	# Koniec czasu konczy wizyte i czysci caly stan lisa.
	_advance(state, state.fox_visit_left * _scale() + 1.0)
	_check(state.fox_visit_left <= 0.0, "po swoim czasie lis odchodzi")
	_check(state.fox_kill_left == 0 and state.fox_taps_left == 0,
			"stan lisa wyczyszczony do zera")

	# Po napasci zostaja slady na wybiegu.
	_check(state.corpses.size() > 0, "po napasci zostaja zwloki na wybiegu")
	fox_cfg["carcass_share"] = stary_udzial

	# Trzy lisy naraz nie moga sie zdarzyc: dopoki jeden jest na wybiegu,
	# zaden drugi nie wejdzie. To jest blad, z ktorym zyl wlasciciel.
	var busy := _fresh_state(hens, 100000.0)
	_arm_fox(busy)
	_advance(busy, 1.0)
	var przyjscia := 0
	for i in 200:
		przyjscia += int(_advance(busy, 5.0)["fox_arrived"])
		if busy.fox_visit_left <= 0.0:
			break
	_check(przyjscia == 0, "drugi lis nie wchodzi, gdy pierwszy jeszcze jest")

	# Przeganianie palcem: dopiero ostatnie trafienie wyprasza lisa.
	Game.new_game()
	for i in 20:
		Game.state.chickens.append(Chicken.create("leghorn"))
	_arm_fox(Game.state)
	_advance(Game.state, 1.0)
	_check(Game.state.fox_visit_left > 0.0, "lis na wybiegu przed przeganianiem")
	var trafienia := Game.state.fox_taps_left
	for i in trafienia - 1:
		_check(not Game.poke_fox(), "trafienie %d jeszcze nie wyprasza" % (i + 1))
	_check(Game.poke_fox(), "ostatnie trafienie przegania lisa")
	_check(Game.state.fox_visit_left <= 0.0, "po przegonieniu lisa nie ma")
	_check(Game.state.fox_hand_scared, "gra pamieta, ze przegonil go golymi rekami")
	_check(not Game.poke_fox(), "bez lisa nie ma kogo przeganiac")
	_disarm_fox()


## Ustawia stan tak, zeby lis wszedl przy najblizszym kroku: po karencji,
## z pelnym licznikiem do losowania, bez plotu i z kostka ustawiona na pewniak.
## Kostka siedzi we WSPOLNYM slowniku balansu, wiec po tescie trzeba oddac
## stan przez `_disarm_fox()`.
var _fox_backup: Dictionary = {}

func _arm_fox(state: FarmState) -> void:
	# 15.3.0 (OC1): ochrona nowej fermy ma wlasny test.
	state.created_at = 0.0
	if _fox_backup.is_empty():
		_fox_backup = _snapshot_event("fox")
	var fox: Dictionary = GameData.balance().get("fox", {})
	fox["chance"] = 1.0
	# Rzez ma wlasny test (_test_fox_massacre); tu lis bierze zwykly lup.
	fox["massacre_chance"] = 0.0
	# Bez fazy w krzakach: stare testy sprawdzaja wejscie w tym samym kroku.
	# Czajenie sie i podchodzenie pod plot ma wlasny test (_test_fox_lurk).
	fox["lurk_min_seconds"] = 0.0
	fox["lurk_max_seconds"] = 0.0
	fox["approach_seconds"] = 0.0
	# 13.7.0: karencja liczy sie z wieku farmy w sekundach zegara.
	state.played_real = 7200.0
	state.guard_level = 0
	state.fox_roll_timer = 1000000.0


func _empty_storage(farm: FarmState) -> void:
	farm.feed = 0.0
	farm.eggs.clear()
	farm.egg_ages.clear()


func _disarm_fox() -> void:
	if _fox_backup.is_empty():
		return
	_restore_event("fox", _fox_backup)
	_fox_backup = {}


## Lis przegoniony golymi rekami wraca szybciej — chyba ze gospodarstwo ma
## psa albo plot. Sprawdzamy sam odstep miedzy losowaniami, bo to on decyduje.
func _test_fox_return_speed() -> void:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var odstep := float(fox.get("roll_seconds", 1200.0))
	var kara := float(fox.get("hand_return_factor", 0.1))
	_check(kara < 1.0, "kara za reczne przegonienie skraca odstep")

	var hens: Array[String] = []
	for i in 20:
		hens.append("leghorn")

	# Bez psa i plotu: po recznym przegonieniu lis ma szanse wrocic juz po
	# dziesiatej czesci zwyklego odstepu.
	var goly := _fresh_state(hens, 0.0)
	_arm_fox(goly)
	goly.fox_hand_scared = true
	goly.fox_roll_timer = odstep * kara + 1.0
	var wrocil := 0
	for i in 60:
		var kopia := _fresh_state(hens, 0.0)
		_arm_fox(kopia)
		kopia.fox_hand_scared = true
		kopia.fox_roll_timer = odstep * kara * 0.99
		wrocil += int(_advance(kopia, 60.0 * _scale())["fox_arrived"])
	_check(wrocil > 0, "po recznym przegonieniu lis wraca duzo szybciej")

	# Z psem kara nie dziala: po skroconym odstepie lis jeszcze nie wraca.
	var z_psem := 0
	for i in 60:
		var kopia := _fresh_state(hens, 0.0)
		_arm_fox(kopia)
		kopia.dog_level = 1
		kopia.fox_hand_scared = true
		kopia.fox_roll_timer = odstep * kara * 0.99
		z_psem += int(_advance(kopia, 60.0 * _scale())["fox_arrived"])
	_check(z_psem == 0, "pies zdejmuje kare za reczne przegonienie")
	_disarm_fox()



func _test_vet_and_selling() -> void:
	Game.new_game()
	Game.state.chickens.clear()
	Game.state.chickens.append(Chicken.create("leghorn"))
	Game.state.chickens.append(Chicken.create("cemani"))
	Game.state.chickens[0].sick = true
	Game.state.chickens[1].sick = true
	Game.state.money = 100000.0

	_check(Game.state.sick_count() == 2, "licznik chorych kur")
	# Leku nie ma (wlasciciel 25.11): ani w grze, ani w balansie.
	_check(not Game.has_method("buy_medicine") and not Game.has_method("medicine_price"),
			"w grze nie ma leku")
	_check(not (GameData.balance().get("disease", {}) as Dictionary).has("medicine_price"),
			"balans nie zna ceny leku")
	# Szczepionka nie leczy i nie liczy chorych do ceny.
	Game.state.chickens.append(Chicken.create("rhode"))
	_check(Game.state.unvaccinated_count() == 1, "do szczepienia liczy sie tylko zdrowa")
	var per_hen := float(GameData.balance()["disease"].get("vaccine_price_per_hen", 0))
	var base := float(GameData.balance()["disease"].get("vaccine_price", 0))
	_check(is_equal_approx(Game.vaccine_price(), base + per_hen), "cena szczepienia tylko za zdrowe")
	_check(Game.buy_vaccine(), "szczepienie da sie kupic")
	_check(Game.state.sick_count() == 2, "szczepionka nie leczy chorych")
	var sick_vaccinated := 0
	for hen: Chicken in Game.state.chickens:
		if hen.sick and hen.vaccinated:
			sick_vaccinated += 1
	_check(sick_vaccinated == 0, "chore nie dostaja szczepienia")
	_check(Game.state.vaccinated_count() == 1, "zaszczepiona jest tylko zdrowa")

	_check(FarmState.hen_sell_price("leghorn") < float(GameData.breed("leghorn").get("price", 0)),
			"sprzedaz jest tansza od zakupu")
	_check(is_zero_approx(FarmState.hen_sell_price("leghorn", true)),
			"chora kura nie ma ceny skupu")

	# Chorej sztuki skup nie przyjmuje: zostaje tylko McDonald.
	Game.state.chickens.clear()
	var ill := Chicken.create("rhode")
	ill.sick = true
	Game.state.chickens.append(ill)
	_check(Game.has_sick("rhode"), "w stadzie jest chora sztuka")
	_check(is_zero_approx(Game.sell_hen("rhode")), "chorej kury nie da sie sprzedac")
	_check(Game.state.chickens.size() == 1, "nieudana sprzedaz nie usuwa kury ze stada")

	var purse := Game.state.money
	Game.state.outbreak_on = true
	Game.state.outbreak_dead = 0
	_check(Game.cull_hen("rhode"), "chora kure da sie oddac do McDonalda")
	_check(Game.state.chickens.is_empty(), "oddana kura znika ze stada")
	_check(Game.state.outbreak_dead == 1, "ubita w ognisku liczy sie do strat ogniska")
	Game.state.outbreak_on = false
	_check(is_equal_approx(Game.state.money, purse + Game.mcdonalds_price()),
			"za chora kure jest kilka zlotych, a nie zero")
	var choroba_cfg: Dictionary = GameData.balance().get("disease", {})
	_check(is_equal_approx(Game.mcdonalds_price(), float(choroba_cfg.get("mcdonalds_price", -1))),
			"skup placi tyle, ile stoi w balance.json")
	_check(Game.mcdonalds_price() > 0.0, "skup placi wiecej niz zero")
	_check(not Game.cull_hen("rhode"), "nie ma juz czego ubijac")

	# Zdrowa idzie normalnie, za pelna stawke.
	Game.state.chickens.append(Chicken.create("rhode"))
	var full_price := Game.sell_hen("rhode")
	_check(is_equal_approx(full_price, FarmState.hen_sell_price("rhode")), "zdrowa idzie za pelna stawke")

	# Kogut tez: chorego nie sprzedasz, ale do McDonalda mozna.
	Game.state.chickens.clear()
	var sick_cock := Chicken.create_rooster("marans")
	sick_cock.sick = true
	Game.state.chickens.append(sick_cock)
	_check(is_zero_approx(Game.sell_hen("marans", true)), "chorego koguta tez nie kupia")
	_check(Game.cull_hen("marans", true), "chorego koguta da sie ubic")
	_check(Game.state.chickens.is_empty(), "ubity kogut znika ze stada")
	_check(is_zero_approx(Game.sell_hen("rhode")), "nie ma czego sprzedac")

	# Szczepienie obejmuje tylko kury zyjace w chwili szczepienia.
	Game.new_game()
	Game.state.money = 100000.0
	var unvaccinated_before := Game.state.unvaccinated_count()
	_check(unvaccinated_before == Game.state.hen_count(), "na starcie nikt nie jest zaszczepiony")
	_check(Game.buy_vaccine(), "szczepienie da sie kupic")
	_check(Game.state.unvaccinated_count() == 0, "po szczepieniu cale stado jest chronione")
	Game.state.chickens.append(Chicken.create("leghorn"))
	_check(Game.state.unvaccinated_count() == 1, "nowa kura nie dziedziczy szczepienia")
	Game.new_game()


## Rozbudowa inkubatora zwieksza liczbe miejsc i przezywa zapis.
func _test_incubator_upgrade() -> void:
	Game.new_game()
	var base := Game.incubator_slots()
	var upgrade := Game.state.next_incubator_upgrade()
	_check(not upgrade.is_empty(), "inkubator ma co rozbudowywac")

	Game.state.money = 0.0
	_check(not Game.upgrade_incubator(), "bez pieniedzy nie ma rozbudowy")
	Game.state.money = float(upgrade.get("price", 0))
	_check(Game.upgrade_incubator(), "rozbudowa udaje sie przy pelnej kwocie")
	_check(Game.incubator_slots() == base, "w trakcie budowy inkubator ma stare miejsca")
	_finish_build(Game.state, "incubator")
	_check(Game.incubator_slots() > base, "po rozbudowie miejsc jest wiecej")
	_check(Game.incubator_slots() == int(upgrade.get("slots", 0)), "liczba miejsc zgodna z balance.json")

	SaveGame.save_state(Game.state)
	var loaded := SaveGame.load_state()
	_check(not loaded.is_empty() and (loaded["state"] as FarmState).incubator_slots() == Game.incubator_slots(),
			"poziom inkubatora przezywa zapis")
	SaveGame.clear()
	Game.new_game()


## Wygrana: milion zlotych albo pelna kolekcja ras.
func _test_win() -> void:
	var goal := float(GameData.balance().get("win", {}).get("money", 0))
	_check(goal > 0.0, "warunek wygranej jest ustawiony")

	var rich := _fresh_state(["leghorn"], 100.0)
	rich.money = goal - 1.0
	_check(Simulation.check_win(rich) == "", "ponizej progu gra trwa")
	rich.money = goal
	_check(Simulation.check_win(rich) == "money", "milion konczy gre")
	_check(rich.won, "stan pamieta wygrana")
	_check(Simulation.check_win(rich) == "", "wygrana zglasza sie tylko raz")

	# Kolekcja ras nie konczy juz gry: bez progow odblokowania da sie kupic
	# po jednej sztuce kazdej rasy w niecale szesc godzin.
	var collector := _fresh_state(["leghorn"], 100.0)
	collector.chickens.clear()
	for breed: Dictionary in GameData.breeds():
		collector.chickens.append(Chicken.create(String(breed.get("id", ""))))
	_check(collector.has_full_collection(), "komplet ras rozpoznany")
	_check(Simulation.check_win(collector) == "", "sama kolekcja nie konczy gry")

	var partial := _fresh_state(["leghorn"], 100.0)
	_check(not partial.has_full_collection(), "jedna rasa to nie kolekcja")
	_check(Simulation.check_win(partial) == "", "bez pieniedzy gra trwa")

	# Wygrana przezywa zapis, zeby okno nie wyskakiwalo po kazdym wczytaniu.
	SaveGame.save_state(rich)
	var loaded := SaveGame.load_state()
	_check(not loaded.is_empty() and (loaded["state"] as FarmState).won, "wygrana przezywa zapis")
	SaveGame.clear()
	Game.new_game()


## Kwoty: pelne zlotowki bez przecinka, separator tysiecy, grosze tylko
## przy drobnych kwotach w rodzaju wartosci jajka.
func _test_money_format() -> void:
	_check(NumberFormat.money(0.0) == "0 zł", "0 zl")
	_check(NumberFormat.money(1.0) == "1 zł", "pelna zlotowka")
	_check(NumberFormat.money(1000000.0) == "1\u00a0000\u00a0000 zł", "milion z separatorami")
	_check(NumberFormat.amount_only(3.0) == "3", "kwota bez waluty")

	# Zadnych przecinkow w kwotach: licznik na pasku ma pokazywac pelne
	# zlotowki, a nie "298,27". Zaokraglenie w dol, zeby nigdy nie obiecac
	# wiecej, niz gracz ma na koncie.
	for amount in [0.4, 12.5, 298.27, 0.999, 2.004]:
		_check(not NumberFormat.money(amount).contains(","),
				"kwota %.3f bez przecinka (%s)" % [amount, NumberFormat.money(amount)])
	_check(NumberFormat.money(12.9) == "12 zł", "zaokraglenie w dol, nie w gore")
	_check(NumberFormat.money(298.27) == "298 zł", "kwota z paska bez groszy")

	# Drobne kwoty mimo to musza byc czytelne: jajko za 40 groszy nie moze
	# pokazywac sie jako "0 zl", bo rasa wygladalaby na bezwartosciowa.
	_check(NumberFormat.small_money(0.4) == "40 gr", "wartosc jajka w groszach")
	_check(NumberFormat.small_money(1.0) == "1 zł", "rowna zlotowka to zlotowka")
	_check(NumberFormat.small_money(0.01) == "1 gr", "jeden grosz")
	for breed: Dictionary in GameData.breeds():
		var shown := NumberFormat.small_money(float(breed.get("egg_value", 0.0)))
		_check(shown != "0 gr" and shown != "0 zł",
				"jajko rasy %s ma widoczna wartosc (%s)" % [breed.get("id", ""), shown])

	# Ceny jaj musza siedziec w widelkach, ktore ustalilismy dla balansu.
	# Od 12.15 wlasciciel sam stroi ceny w balance.json/breeds.json, a GitHub
	# buduje gre po kazdym commicie. Test nie trzyma juz konkretnych cen,
	# tylko granice rozsadku: jajko kosztuje cokolwiek i nie wiecej niz kura.
	# (Zasada dla Claude'a "nie ruszac cen bez polecenia" stoi w
	# PROJECT_STATE.md, nie tutaj.)
	for breed: Dictionary in GameData.breeds():
		var value := float(breed.get("egg_value", 0))
		_check(value > 0.0 and value < float(breed.get("price", 0)),
				"jajko rasy '%s' kosztuje wiecej niz 0 i mniej niz kura" % breed.get("id", ""))

	# Zwyczajowo sell_price to 70% price, ale to pole stroi sie recznie.
	# Pilnujemy tylko, zeby kupno-sprzedaz nie dawalo darmowych pieniedzy.
	for breed: Dictionary in GameData.breeds():
		var sell := float(breed.get("sell_price", 0))
		_check(sell > 0.0 and sell < float(breed.get("price", 0)),
				"sprzedaz kury rasy '%s' wiecej niz 0 i mniej niz kupno" % breed.get("id", ""))


## Pod nieobecnosc gracza jaja omijaja wybieg i ida prosto do magazynu.
## Gospodarstwo bez paszy. Dziura znaleziona przez znajomego wlasciciela:
## "jak zrobisz kury, to nie musisz ich karmic nigdy" — inkubator i odchow
## chodzily przy pustym magazynie, wiec stado odnawialo sie szybciej, niz
## gloddzilo, a przy stalym odstepie zgonow duze stado padalo godzinami.
func _test_starving_farm() -> void:
	var hens: Array[String] = []
	for i in 40:
		hens.append("leghorn")

	# Bez paszy nic sie nie wykluwa i nic nie rosnie.
	var starving := _laying_state(hens, 0.0)
	starving.days = 10
	starving.coop_level = 3
	for bird: Chicken in starving.chickens:
		bird.vaccinated = true
	for i in 6:
		starving.chicks.append(Chick.create("leghorn"))
	for i in 4:
		starving.incubating.append(EggBatch.create("leghorn", 1))
	var chicks_before := starving.chicks.size()
	var batches_before := starving.incubating.size()
	# Cztery minuty: trzy minuty karencji i minuta padania. Dluzej i cale stado
	# by wymarlo, a potrzebne jest zywe do sprawdzenia, czy po dosypaniu paszy
	# gospodarstwo rusza z miejsca.
	var hungry := _advance(starving, 240.0)
	_check(int(hungry["eggs_laid"]) == 0, "glodne stado nie znosi jaj")
	_check(int(hungry["hatched"]) == 0 and starving.incubating.size() == batches_before,
			"bez paszy inkubator stoi")
	_check(int(hungry["grown_up"]) == 0, "bez paszy pisklęta nie dorastaja")
	_check(starving.chicks.size() == chicks_before, "pisklęta czekaja, zadne nie dorosło")
	_check(int(hungry["died_hunger"]) > 0, "glodne stado zaczyna padac")

	# Tempo padania rosnie razem ze stadem.
	var small := _fresh_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn"], 0.0)
	small.coop_level = 3
	var big_hens: Array[String] = []
	for i in 100:
		big_hens.append("leghorn")
	var big := _fresh_state(big_hens, 0.0)
	big.coop_level = 3
	var small_dead := int(_advance(small, 600.0)["died_hunger"])
	var big_dead := int(_advance(big, 600.0)["died_hunger"])
	_check(big_dead > small_dead * 3,
			"duze stado pada szybciej: %d zgonow na 100 kur wobec %d na 5" % [big_dead, small_dead])

	# Po dosypaniu paszy wszystko rusza z miejsca. Kogut tez gloduje i mogl
	# paść razem z kurami, a bez niego stado i tak by nie zniosło — wiec
	# upewniamy sie, ze jakis jest.
	starving.feed = 100000.0
	if not starving.has_rooster("leghorn"):
		starving.chickens.append(Chicken.create_rooster("leghorn"))
	_check(starving.laying_hen_count() > 0, "cos ze stada przezylo glodowke")
	var fed := _advance(starving, 600.0)
	_check(int(fed["eggs_laid"]) > 0, "po dosypaniu paszy stado znowu niesie")
	_check(int(fed["grown_up"]) > 0 or int(fed["hatched"]) > 0,
			"po dosypaniu paszy odchow i inkubator ruszaja")
	Game.new_game()


## Zasady wspolne dla lisa i choroby, podane przez wlasciciela wprost:
## przez pierwsze pol godziny gry nic sie nie dzieje, przy stadzie mniejszym
## niz piec sztuk tez nie, a potem losowanie co minute z zadana srednia.

## Blad zglaszony przez Bartka: po sprzedaniu wszystkich kur danej rasy
## przyciski tej rasy wyszarzaly sie, choc jaja zostaly w magazynie. Jaja
## sa wlasnoscia gracza i wolno je wylec takze wtedy, gdy stado tej rasy
## zostalo wyprzedane do zera.
func _test_incubate_without_flock() -> void:
	Game.new_game()
	Game.state.money = 100000.0
	Game.state.chickens.clear()
	Game.state.add_fert("leghorn", [2, 2, 2])
	_check(not Game.state.owns_breed("leghorn"), "zadnej kury tej rasy na farmie")
	_check(Game.can_incubate("leghorn"), "same jaja wystarczaja do wylegu")
	_check(Game.incubate("leghorn"), "wyleg rusza bez stada tej rasy")
	_check(Game.state.incubating.size() == 1, "partia wlozona do inkubatora")
	_check(Game.state.fert_count("leghorn") == 0, "jaja zuzyte na pisklę")

	# Bez jaj nadal nie ma z czego wylegac — to nie jest ten sam przypadek.
	_check(not Game.can_incubate("cemani"), "brak jaj rasy wciaz blokuje wyleg")


## Po nieudanej probie wczytania gra zostaje z wpisanym kodem. Druga proba
## tym samym kodem musi wiec ruszyc, a nie odbic sie od "to juz twoj kod" —
## inaczej jedna chwila bez sieci zamyka graczowi droge do wlasnej farmy.
func _test_retry_same_code() -> void:
	Game.new_game()
	# Kod spoza puli prawdziwych farm. Wczesniej stalo tu 327733 - kod
	# istniejacej farmy, ktora testy na GitHubie wczytywaly i nadpisywaly.
	var kod := "100001"
	Cloud.set_player_id(kod)
	_check(Cloud.player_id == kod, "urzadzenie ma juz ten kod")
	_check(Game.restore_from_code(kod), "ponowna proba tym samym kodem rusza")
	# Kod inny niz szesc cyfr nadal odpada od razu.
	_check(not Game.restore_from_code("12ab"), "zly kod odpada przed zapytaniem")


## Kod 8 z HTTPRequest to RESULT_BODY_DECOMPRESS_FAILED: serwer odpowiedzial,
## a Godot nie potrafil rozpakowac ciala. Rozpakowywanie jest teraz wylaczone
## po stronie Godota, ale gdyby gzip mimo wszystko do nas trafil, musimy sobie
## z nim poradzic sami, a nie udawac, ze serwera nie ma.
func _test_body_unpacking() -> void:
	var tekst := '[{"player_id":"100001","updated_at":1795000000}]'
	var czysty := tekst.to_utf8_buffer()
	_check(Cloud._body_text(czysty) == tekst, "zwykly JSON przechodzi bez zmian")

	var spakowany := czysty.compress(FileAccess.COMPRESSION_GZIP)
	_check(spakowany.size() >= 2 and spakowany[0] == 0x1f and spakowany[1] == 0x8b,
			"gzip zaczyna sie od 0x1f 0x8b")
	_check(Cloud._body_text(spakowany) == tekst, "gzip rozpakowany samodzielnie")

	_check(Cloud._body_text(PackedByteArray()) == "", "puste cialo nie wywraca gry")

	# Nazwa powodu dla kodu 8 ma byc po ludzku, a nie "nieznany powod".
	Cloud.last_action = "odczyt"
	Cloud.last_result = HTTPRequest.RESULT_BODY_DECOMPRESS_FAILED
	Cloud.last_http_code = 0
	var said := Cloud.describe_last()
	_check(said.contains("rozpakowa"), "kod 8 opisany po ludzku: %s" % said)
	_check(not said.contains(tr("DIAG_R_OTHER")), "kod 8 to juz nie 'nieznany powod'")


## Pies podworzowy — wprost z opisu wlasciciela: kupowany od razu, tanszy
## niz plot, goni lisa, ktory JUZ wszedl. Kundel po dluzszej chwili, owczarek
## od razu. Lis zawsze cos porwie; zero strat tylko wtedy, gdy gracz przegoni
## go palcem.
func _test_dog() -> void:
	var dogs: Array = GameData.balance().get("buildings", {}).get("dog", {}).get("upgrades", [])
	var fences: Array = GameData.balance().get("buildings", {}).get("guard", {}).get("upgrades", [])
	# 13.0.2: piec psow (wlasciciel 27.11).
	_check(dogs.size() == 5, "jest piec psow do kupienia")
	var nazwy_psow := ["stary głuchy kundel", "mały tchórzliwy kundel", "duży agresywny kundel",
			"owczarek niemiecki z rodowodem", "kangal — turecki pogromca wilków"]
	for i in mini(dogs.size(), nazwy_psow.size()):
		_check(String(dogs[i].get("name", "")) == nazwy_psow[i], "pies %d to %s" % [i + 1, nazwy_psow[i]])
	_check(float(dogs[0].get("price", 0)) <= float(fences[0].get("price", 0)),
			"kundel nie drozszy niz najtanszy plot (%s wobec %s)"
			% [dogs[0].get("price"), fences[0].get("price")])
	# Liczby psow mozna stroic w balance.json. Test pilnuje tylko rozsadku:
	# szanse to prawdopodobienstwa, odstepy sa dodatnie, a owczarek - drozszy
	# pies - nie moze byc gorszy od kundla w zadnym parametrze.
	for d: Dictionary in dogs:
		var nazwa := String(d.get("name", "?"))
		_check(float(d.get("interval", 0.0)) > 0.0, "pies %s probuje co dodatnia liczbe sekund" % nazwa)
		_check(float(d.get("chance", -1.0)) > 0.0 and float(d.get("chance", 2.0)) <= 1.0,
				"szansa psa %s miedzy 0 a 1" % nazwa)
		_check(float(d.get("kill_chance", -1.0)) >= 0.0 and float(d.get("kill_chance", 2.0)) <= 1.0,
				"szansa zagryzienia psa %s miedzy 0 a 1" % nazwa)
		_check(float(d.get("price", 0)) > 0.0, "pies %s cos kosztuje" % nazwa)
	# Kazdy kolejny pies nie gorszy od poprzedniego i drozszy.
	for i in range(1, dogs.size()):
		var a: Dictionary = dogs[i - 1]
		var b: Dictionary = dogs[i]
		_check(float(b.get("interval", 99.0)) <= float(a.get("interval", 0.0))
				and float(b.get("chance", 0.0)) >= float(a.get("chance", 1.0))
				and float(b.get("kill_chance", 0.0)) >= float(a.get("kill_chance", 1.0))
				and float(b.get("price", 0)) > float(a.get("price", 0)),
				"pies %d nie gorszy i drozszy od psa %d" % [i + 1, i])

	# Pies kupowalny od poczatku, bez plotu jako warunku.
	Game.new_game()
	Game.state.money = float(dogs[0].get("price", 0))
	_check(Game.state.guard_level == 0, "zaczynamy bez plotu")
	_check(Game.buy_dog(1), "psa kupuje sie bez kupowania plotu")
	_check(Game.state.dog_level == 1, "kundel na podworku")
	_check(Game.state.guard_level == 0, "zakup psa nie stawia plotu")
	# 14.2.0 (PS1): pies co drugi poziom kurnika, kupowany od razu, schronisko.
	var dog_froms: Array[int] = []
	for level in range(1, dogs.size() + 1):
		dog_froms.append(Game.dog_coop_from(level))
	_check(dog_froms == [1, 3, 5, 7, 9], "PS1: psy od kurnika 1, 3, 5, 7, 9 (%s)" % str(dog_froms))
	Game.state.money = 100000.0
	_check(not Game.buy_dog(2), "PS1: drugiego psa nie kupisz, gdy masz psa")
	_check(Game.give_dog_to_shelter() and Game.state.dog_level == 0, "PS1: schronisko zabiera psa")
	var before := Game.state.money
	Game.state.coop_level = 5
	_check(not Game.buy_dog(4), "PS1: owczarek dopiero od 7. poziomu kurnika")
	Game.state.coop_level = 6
	_check(Game.buy_dog(4) and Game.state.dog_level == 4, "PS1: owczarek od razu, bez kundli")
	_check(is_equal_approx(before - Game.state.money, float(dogs[3].get("price", 0))), "PS1: zaplacono za owczarka")
	_check(Game.state.dogs_owned.has(1) and Game.state.dogs_owned.has(4), "OS1: historia psow")
	var dog_text := Game.dog_stats_text(4)
	_check(not dog_text.is_empty() and not dog_text.contains("%s") and not dog_text.contains("%d"), "OS1: opis psa podstawiony")
	var saved := SaveGame.from_dict(SaveGame.to_dict(Game.state))
	_check((saved["state"] as FarmState).dogs_owned.has(4), "OS1: historia psow w zapisie")
	Game.give_dog_to_shelter()
	Game.state.coop_level = 0

	# Czas wizyty i lup maleja z kazdym psem. Stado liczne, zeby lis mial
	# co zabierac i zeby roznica w lupie byla widoczna.
	var hens: Array[String] = []
	for i in 20:
		hens.append("leghorn")
	var bez := _fresh_state(hens, 0.0)
	var kundel := _fresh_state(hens, 0.0)
	kundel.dog_level = 3
	var owczarek := _fresh_state(hens, 0.0)
	owczarek.dog_level = 4
	_check(is_zero_approx(bez.dog_chance()), "bez psa nikt lisa nie goni")
	_check(owczarek.dog_chance() > kundel.dog_chance(), "owczarek skuteczniejszy od kundla")
	_check(owczarek.dog_interval() < kundel.dog_interval(), "owczarek probuje czesciej")
	_check(owczarek.dog_kill_chance() > 0.0 and is_zero_approx(kundel.dog_kill_chance()),
			"tylko owczarek zagryza lisa")

	# W symulacji: pies zmniejsza straty, ale ich nie zeruje.
	var straty_bez := 0
	var straty_z := 0
	var porwal_zawsze := true
	for i in 30:
		var a := _fresh_state(hens, 0.0)
		_arm_fox(a)
		straty_bez += _przezyj_wizyte(a)
		var b := _fresh_state(hens, 0.0)
		b.dog_level = 4
		_arm_fox(b)
		var zabral := _przezyj_wizyte(b)
		straty_z += zabral
		if zabral < 1:
			porwal_zawsze = false
	_check(straty_z < straty_bez, "z psem lis zabiera mniej (%d wobec %d)" % [straty_z, straty_bez])
	_check(straty_z > 0, "pies nie zeruje strat — lis zawsze cos porwie")
	_check(porwal_zawsze, "nawet przy owczarku lis bierze co najmniej jedna kure")
	_disarm_fox()


## Puszcza cala wizyte lisa i zwraca, ile kur zginelo.
func _przezyj_wizyte(state: FarmState) -> int:
	var zabral := int(_advance(state, 1.0)["fox_took"])
	var bezpiecznik := 0
	while state.fox_visit_left > 0.0 and bezpiecznik < 2000:
		zabral += int(_advance(state, 1.0)["fox_took"])
		bezpiecznik += 1
	return zabral


## Migracja zapisow 5 -> 6: stara jedna drabinka obrony rozbita na plot
## i psa. Nikt nie moze stracic tego, za co zaplacil.
func _test_guard_migration() -> void:
	# Od wersji zapisu 7 psy przesuwaja sie na nowa drabinke 5 psow.
	var oczekiwane := {0: [0, 0], 1: [1, 0], 2: [1, 2], 3: [2, 2], 4: [2, 4], 5: [3, 4]}
	for stary: int in oczekiwane.keys():
		var stan := FarmState.new()
		stan.guard_level = stary
		var zapis := SaveGame.to_dict(stan)
		zapis["version"] = 5
		zapis.erase("dog_level")
		var wczytany: Dictionary = SaveGame.from_dict(zapis)
		_check(not wczytany.is_empty(), "stary zapis z obrona %d daje sie wczytac" % stary)
		if wczytany.is_empty():
			continue
		var odczyt: FarmState = wczytany["state"]
		var chciane: Array = oczekiwane[stary]
		var plot := odczyt.guard_level
		var pies := odczyt.dog_level
		# 14.0 (zapis 9): plot przechodzi na 10 poziomow (0,1,2,3,4 -> 0,4,6,7,9).
		var plot_nowy: int = [0, 4, 6, 7, 9][int(chciane[0])]
		_check(plot == plot_nowy, "obrona %d -> plot %d (jest %d)" % [stary, plot_nowy, plot])
		_check(pies == chciane[1], "obrona %d -> pies %d (jest %d)" % [stary, chciane[1], pies])


## 13.8.0: zaraza (Z1-Z3), doplata ARiMR (A2), zwloki i lopata (A6),
## magazyn a psucie (A8), lis bez ochrony (A9).
func _test_v138_rules() -> void:
	var fox_snap := _snapshot_event("fox")
	_never_event("fox")
	# --- Z1: szczepione nigdy nie choruja - start ogniska ---
	var zly := 0
	for i in 200:
		var f := _fresh_state([], 1000.0)
		for k in 10:
			var hen := Chicken.create("leghorn")
			hen.vaccinated = true
			f.chickens.append(hen)
		for k in 3:
			f.chickens.append(Chicken.create("brahma"))
		Simulation._start_outbreak(f, _empty_out(), 1 << 30)
		for hen: Chicken in f.chickens:
			if hen.vaccinated and hen.sick:
				zly += 1
		if f.outbreak_breed != "brahma":
			zly += 1
	_check(zly == 0, "Z1: ognisko nigdy nie zaczyna sie od szczepionej (%d)" % zly)
	# Z1: cale stado szczepione - ogniska nie ma wcale (takze admin).
	var all_vax := _fresh_state(["leghorn", "leghorn", "leghorn"], 1000.0)
	for hen: Chicken in all_vax.chickens:
		hen.vaccinated = true
	var stary := Game.state
	Game.state = all_vax
	Game._summon_outbreak()
	Game.state = stary
	_check(not all_vax.outbreak_on and all_vax.sick_count() == 0, "Z1: urok/admin nie zaraza szczepionego stada")
	# Z1: rozprzestrzenianie i mutacja w tle - szczepione dalej zdrowe.
	var mix := _fresh_state([], 100000.0)
	for k in 8:
		mix.chickens.append(Chicken.create("leghorn"))
	for breed_id: String in ["brahma", "marans"]:
		for k in 6:
			var hen := Chicken.create(breed_id)
			hen.vaccinated = true
			mix.chickens.append(hen)
	Simulation._start_outbreak(mix, _empty_out(), 1 << 30)
	mix.outbreak_survive = 0.0
	var max_sick_vax := 0
	for step in 200:
		_advance(mix, 10.0, true)
		for hen: Chicken in mix.chickens:
			if hen.vaccinated and hen.sick:
				max_sick_vax += 1
	_check(max_sick_vax == 0 and not mix.owns_breed("leghorn") and mix.chickens.size() == 12,
			"Z1: zaraza i mutacja w tle omijaja szczepione (%d chorych szczepionych, zostalo %d)"
			% [max_sick_vax, mix.chickens.size()])
	# --- Z2: ognisko nie zaczyna sie od pisklat ---
	var tylko_male := _fresh_state([], 1000.0)
	var vax_hen := Chicken.create("leghorn")
	vax_hen.vaccinated = true
	tylko_male.chickens.append(vax_hen)
	for k in 5:
		tylko_male.chicks.append(Chick.create("leghorn"))
	Simulation._start_outbreak(tylko_male, _empty_out(), 1 << 30)
	_check(not tylko_male.outbreak_on and tylko_male.sick_chick_count() == 0,
			"Z2: bez niezaszczepionych doroslych nie ma ogniska (same pisklęta)")
	var start_ok := true
	for i in 100:
		var f := _fresh_state(["leghorn", "leghorn"], 1000.0)
		for k in 6:
			f.chicks.append(Chick.create("leghorn"))
		Simulation._start_outbreak(f, _empty_out(), 1 << 30)
		if f.sick_count() != 1 or f.sick_chick_count() != 0:
			start_ok = false
	_check(start_ok, "Z2: ognisko zaczyna sie od doroslej kury, nie od pisklęcia")
	# --- Z3: pisklęta lapia od chorych kur swojej rasy i zawsze padaja ---
	var z3 := _fresh_state(["leghorn", "leghorn"], 100000.0)
	for k in 3:
		z3.chicks.append(Chick.create("leghorn"))
	for k in 4:
		z3.chicks.append(Chick.create("brahma"))
	Simulation._start_outbreak(z3, _empty_out(), 1 << 30)
	z3.outbreak_survive = 1.0  # dorosle zawsze zdrowieja, pisklęta i tak padna
	var chick_sick_seen := 0
	var brahma_sick := 0
	for step in 300:
		_advance(z3, 2.0)
		chick_sick_seen = maxi(chick_sick_seen, z3.sick_chick_count())
		for chick: Chick in z3.chicks:
			if chick.breed_id == "brahma" and chick.sick:
				brahma_sick += 1
	var leghorn_chicks := 0
	for chick: Chick in z3.chicks:
		if chick.breed_id == "leghorn":
			leghorn_chicks += 1
	var chick_corpses := 0
	for corpse: Corpse in z3.corpses:
		if corpse.cause == "disease":
			chick_corpses += 1
	_check(chick_sick_seen > 0 and brahma_sick == 0, "Z3: chorują pisklęta tylko rasy ogniska")
	_check(leghorn_chicks + chick_corpses == 3 and chick_corpses >= 1,
			"Z3: zarazone pisklęta padaja mimo 100%% wyzdrowien u doroslych (%d padlo)" % chick_corpses)
	_check(z3.sick_count() == 0, "Z3: dorosle przy outbreak_survive 1.0 wyzdrowialy")
	# Bez chorej doroslej kury pisklę sie nie zaraza.
	var bez := _fresh_state([], 1000.0)
	for k in 3:
		bez.chicks.append(Chick.create("leghorn"))
	bez.outbreak_on = true
	bez.outbreak_breed = "leghorn"
	bez.outbreak_left = 3
	Simulation._spread_outbreak(bez, _empty_out(), 1 << 30, 0.0)
	_check(bez.sick_chick_count() == 0 and bez.outbreak_left == 0, "Z3: bez chorej kury pisklęta sa bezpieczne")
	# Zapis chorego pisklęcia.
	var zap := _fresh_state(["leghorn"], 10.0)
	var sc := Chick.create("leghorn", 5.0)
	sc.sick = true
	sc.sick_seconds = 7.5
	zap.chicks.append(sc)
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(zap))["state"]
	_check(back.chicks.size() == 1 and back.chicks[0].sick and is_equal_approx(back.chicks[0].sick_seconds, 7.5),
			"Z3: chore pisklę przetrwa zapis")
	# --- A6: zwloki leza doba zegara, lopata chowa wszystkie ---
	var cz: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/czas.json"))
	_check(is_equal_approx(Czas.parse_for("zwloki", cz["psucie"]["zwloki_leza_na_zegarku"]),
			43200.0 * Czas.default_factor("zwloki")), "A6/CZ1: zwloki leza 12 h (zegar przy domyslnym tempie)")
	var trup := _fresh_state([], 10.0)
	# 14.2.0 (ZW1): same znikaja tylko zwloki z glodu.
	trup.corpses.append(Corpse.create("leghorn", Vector2(300, 1200), "hunger"))
	var limit := float(GameData.balance()["hunger"]["corpse_seconds"]) / Czas.factor("zwloki")
	Simulation.advance(trup, limit - 2.0)
	var still := trup.corpses.size() == 1
	Simulation.advance(trup, 4.0)
	_check(still and trup.corpses.is_empty(), "A6: zwloki z glodu znikaja po swoim czasie")
	trup.corpses.append(Corpse.create("leghorn", Vector2(300, 1200), "fox"))
	trup.corpses.append(Corpse.create("brahma", Vector2(400, 1200), "disease"))
	Game.state = trup
	var pochowane := Game.bury_corpses()
	Game.state = stary
	_check(pochowane == 2 and trup.corpses.is_empty(), "A6: lopata chowa wszystkie zwloki")
	# --- A8: wyzszy magazyn wolniej psuje jaja ---
	var mag := _fresh_state([], 10.0)
	var top := (GameData.balance()["buildings"]["storage"]["upgrades"] as Array).size()
	_check(is_equal_approx(mag.egg_spoil_slowdown(), 1.0), "A8: magazyn 0 - psucie x1")
	mag.storage_level = top
	_check(is_equal_approx(mag.egg_spoil_slowdown(), 3.0), "A8: najwyzszy magazyn - psucie 3 x wolniej")
	var spoil := float(GameData.balance()["economy"]["egg_spoil_seconds"])
	mag.add_egg("leghorn", 10)
	var aout := {}
	Simulation._advance_egg_spoilage(mag, spoil * 2.5, aout)
	var kept := mag.egg_count()
	Simulation._advance_egg_spoilage(mag, spoil * 0.6, aout)
	_check(kept == 10 and mag.egg_count() == 0, "A8: na najwyzszym magazynie jaja leza 3 x dluzej")
	# --- A9: bez psa i plotu lis zostaje 2 x dluzej ---
	Daylight.force = 0
	var fox: Dictionary = GameData.balance()["fox"]
	var visit := _herd(30)
	var vout := _empty_out()
	vout["fox_arrived"] = 0
	vout["log"] = []
	Simulation._fox_arrives(visit, vout, 1 << 30, false)
	var bare := visit.fox_visit_left
	Simulation.fox_leaves(visit)
	visit.chickens = _herd(30).chickens
	visit.guard_level = 1
	Simulation._fox_arrives(visit, vout, 1 << 30, false)
	var fenced := visit.fox_visit_left
	Simulation.fox_leaves(visit)
	_check(is_equal_approx(bare, visit.fox_visit_seconds() * float(fox.get("unguarded_visit_factor", 2.0)))
			and is_equal_approx(fenced, visit.fox_visit_seconds()),
			"A9: lis bez psa i plotu x2 (%.0f s), z plotem x1 (%.0f s)" % [bare, fenced])
	Daylight.force = -1
	# --- 14.2.0 (GO1): doplaty ARiMR - 10 zl/kure dziennie, pomoc interwencyjna ---
	var bieda := _fresh_state([], 0.0)
	bieda.money = 0.0
	bieda.coop_level = 2
	var was_started: bool = Game._started
	Game._started = true
	Game.state = bieda
	var now := 1795900000.0
	var sw_b := Czas.switches.duplicate()
	Czas.set_switches({}, false)
	_check(Game.check_subsidy(now) and is_equal_approx(bieda.money, 300.0),
			"GO1: 0 kur - pomoc interwencyjna 100 zl x poziom kurnika (3) = 300 zl")
	_check(not Game.check_subsidy(now + 60.0) and is_equal_approx(bieda.money, 300.0), "GO1: raz na dobe")
	_check(not Game.check_subsidy(now + 5 * 86400.0) and is_equal_approx(bieda.money, 300.0),
			"14.2.4: pomoc jednorazowa - czekanie bez kur nic nie daje")
	bieda.chickens.append(Chicken.create("leghorn"))
	bieda.chickens.append(Chicken.create("leghorn"))
	bieda.chickens.append(Chicken.create_rooster("leghorn"))
	_check(Game.check_subsidy(now + 6 * 86400.0) and is_equal_approx(bieda.money, 320.0),
			"GO1: dzienna doplata 10 zl za kure (2 kury, kogut sie nie liczy)")
	_check(not Game.check_subsidy(now + 6 * 86400.0 + 60.0), "GO1: dzienna doplata raz na dobe")
	_check(not bieda.rescue_used, "14.2.4: ferma z kurami moze znow kiedys dostac pomoc")
	Czas.set_switches({"doplaty": false}, false)
	_check(not Game.check_subsidy(now + 3 * 86400.0), "GO1: doplaty wylaczone - nic")
	bieda.chickens.clear()
	_check(Simulation.check_bankrupt(bieda) or bieda.money >= 0.0, "GO1: przy wylaczonych doplatach dziala game over")
	Czas.set_switches(sw_b, false)
	Game.state = stary
	Game._started = was_started
	# --- B2c: stale godziny dnia (czas polski, CET/CEST) ---
	Daylight.force = -1
	Daylight.configure(true, 7, 20)
	# 30.11.2026 (CET): 6:30 = 5:30 UTC noc, 7:30 = 6:30 UTC dzien, 20:30 noc.
	var d0 := 1796018400.0 - 7.0 * 3600.0  # 30.11.2026 00:00 CET
	_check(Daylight.is_night(d0 + 6.5 * 3600.0) and not Daylight.is_night(d0 + 7.5 * 3600.0)
			and Daylight.is_night(d0 + 20.5 * 3600.0) and not Daylight.is_night(d0 + 19.5 * 3600.0),
			"B2c: stale godziny 7-20 (zima)")
	# Lato (CEST): 1.07.2026 7:30 czasu polskiego = 5:30 UTC -> dzien.
	var lato := float(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 7, "day": 1,
			"hour": 5, "minute": 30, "second": 0}))
	_check(not Daylight.is_night(lato) and Daylight.is_night(lato - 3600.0), "B2c: czas letni (CEST)")
	Daylight.configure(false, 7, 20)
	var godz := _fresh_state(["leghorn"], 1.0)
	godz.fixed_hours = true
	godz.day_start_hour = 6
	godz.day_end_hour = 22
	godz.tutorial_seen = false
	var gback: FarmState = SaveGame.from_dict(SaveGame.to_dict(godz))["state"]
	_check(gback.fixed_hours and gback.day_start_hour == 6 and gback.day_end_hour == 22 and not gback.tutorial_seen,
			"B2c/B3: godziny dnia i samouczek w zapisie")
	var stary_zapis := SaveGame.to_dict(godz)
	stary_zapis.erase("tutorial_seen")
	_check((SaveGame.from_dict(stary_zapis)["state"] as FarmState).tutorial_seen,
			"B3: stare fermy nie dostaja samouczka")
	# --- 13.8.2 (L2): lis przy tempie 384 ---
	# 14.2.6: granice lisa (20 min / 2 min) przy DOMYSLNYM tempie; tempo je przesuwa.
	var hist_save := Czas.history()
	var fox_cfg: Dictionary = GameData.balance()["fox"]
	var fox_floor_backup := [fox_cfg.get("min_roll_real_seconds"), fox_cfg.get("min_comeback_real_seconds")]
	fox_cfg["min_roll_real_seconds"] = 1200.0
	fox_cfg["min_comeback_real_seconds"] = 120.0
	Czas.set_history([Czas.file_settings()], false)
	var lis_fast := _fresh_state(["leghorn"], 10.0)
	_check(FarmState.fox_roll_floor(172800.0) / Czas.factor("lis") >= 1199.0,
			"L2: przy domyslnym tempie kostka lisa nie czesciej niz co 20 min zegara")
	var cb_min := INF
	for i in 200:
		cb_min = minf(cb_min, lis_fast.roll_fox_comeback() / Czas.factor("lis"))
	_check(cb_min >= 119.0, "L2: wygoniony lis wraca najwczesniej po 2 min zegara (%.0f s)" % cb_min)
	var szybsza := Czas.file_settings()
	szybsza["tempo_gry"] = float(szybsza["tempo_gry"]) * 2.0
	Czas.set_history([szybsza], false)
	_check(absf(FarmState.fox_roll_floor(1.0) / Czas.factor("lis") - 600.0) < 1.0,
			"14.2.6: 2 x szybsza gra - granica lisa 10 min zegara")
	fox_cfg["min_roll_real_seconds"] = fox_floor_backup[0]
	fox_cfg["min_comeback_real_seconds"] = fox_floor_backup[1]
	Czas.set_history(hist_save, false)
	# Wygoniony z krzakow wraca na pewno tylko raz; przegnany psem - wcale.
	var poke := _fresh_state(["leghorn"], 10.0)
	Game.state = poke
	poke.fox_lurk_left = 20.0
	poke.fox_taps_left = 1
	poke.fox_lurk_taps = 1
	Game.poke_lurking_fox()
	var first_cb := poke.fox_comeback_left > 0.0
	poke.fox_comeback_left = 0.0
	poke.fox_comeback_streak = 1
	poke.fox_lurk_left = 20.0
	poke.fox_taps_left = 1
	Game.poke_lurking_fox()
	_check(first_cb and poke.fox_comeback_left == 0.0, "L2: lis wraca na pewno tylko raz z rzedu")
	poke.fox_comeback_streak = 0
	poke.dog_level = 4
	poke.fox_lurk_left = 20.0
	var day_force := Daylight.force
	Daylight.force = 0
	Game.poke_lurking_fox()
	Daylight.force = day_force
	_check(poke.fox_comeback_left == 0.0 and poke.fox_lurk_left <= 0.0,
			"L2: lis przegnany przez owczarka nie wraca na pewno")
	Game.state = stary
	# --- 14.0 (I1): po 3 jaja kazdej rasy ---
	var inku := _fresh_state(["leghorn", "brahma"], 100.0)
	for i in 3:
		inku.add_fert("leghorn", [1, 1, 1])
	inku.add_fert("brahma", [1, 1, 1])
	inku.add_egg("marans", 5)
	inku.incubator_level = 3
	Game.state = inku
	var wlozone := Game.incubate_each_breed()
	_check(wlozone == 2 and inku.incubating.size() == 2 and inku.fert_count("leghorn") == 2
			and inku.fert_count("brahma") == 0 and int(inku.eggs.get("marans", 0)) == 5,
			"I1: po jednym pisklęciu z kazdej rasy z jajem zaplodnionym (%d)" % wlozone)
	inku.incubator_level = 0
	inku.incubating.clear()
	for i in 30:
		inku.add_fert("brahma", [1, 1, 1])
		inku.add_fert("marans", [1, 1, 1])
	var sloty := Game.incubator_slots()
	Game.incubate_each_breed()
	_check(inku.incubating.size() == mini(sloty, 3), "I1: nie wiecej niz miejsc w inkubatorze")
	Game.state = stary
	# --- 14.0 (NF1): nowa ferma z wlasnym kodem (bez serwera) ---
	if not Cloud.is_enabled():
		var kod_przed := Cloud.player_id
		var stan_przed := Game.state
		var wynik := []
		var cb := func(ok: bool, text: String) -> void: wynik.append([ok, text])
		Game.new_farm_result.connect(cb)
		Game.request_new_farm("12")
		Game.request_new_farm("000000")
		Game.request_new_farm("123123")
		Game.new_farm_result.disconnect(cb)
		_check(wynik.size() == 3 and not wynik[0][0] and not wynik[1][0] and wynik[2][0]
				and Cloud.player_id == "123123" and Game.state != stan_przed and not Game.state.tutorial_seen,
				"NF1: zly kod i kod admina odrzucone, wolny kod daje nowa ferme")
		Cloud.use_new_player_id(kod_przed)
		Game.state = stan_przed
	# --- 14.0: plot 10 poziomow - migracja zapisu 8 -> 9 ---
	for pair: Array in [[0, 0], [1, 4], [2, 6], [3, 7], [4, 9]]:
		var z8 := SaveGame.to_dict(_fresh_state(["leghorn"], 1.0))
		z8["version"] = 8
		z8["guard_level"] = pair[0]
		var po: FarmState = SaveGame.from_dict(z8)["state"]
		_check(po.guard_level == pair[1], "14.0: stary plot %d -> nowy poziom %d (jest %d)" % [pair[0], pair[1], po.guard_level])
	# --- 14.2.0 (SZ1): spokoj po zarazie = 1 doba zegara przy domyslnym tempie ---
	var hist_c := Czas.history()
	Czas.set_history([Czas.file_settings()], false)
	var spok := _fresh_state(["leghorn"], 100.0)
	spok.outbreak_on = false
	var cz_file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/czas.json"))
	var calm_file := Czas.parse_for("choroba", cz_file["choroba"]["spokoj_po_ognisku_min"])
	_check(absf(calm_file / Czas.default_factor("choroba") - 86400.0) < 1.0,
			"14.2.0 (SZ1): spokoj = 1 doba zegara przy domyslnym tempie")
	spok.disease_calm = calm_file
	# 23 h zegara przy domyslnym tempie - jeszcze spokoj, po 25 h - koniec.
	Simulation._advance_disease(spok, 23.0 * 3600.0 * Czas.factor("choroba"), _empty_out(), 1 << 30, false)
	_check(spok.disease_calm > 0.0, "SZ1: po 23 h zegara dalej spokoj")
	Simulation._advance_disease(spok, 2.0 * 3600.0 * Czas.factor("choroba"), _empty_out(), 1 << 30, false)
	_check(spok.disease_calm <= 0.0, "SZ1: po 25 h zegara spokoj sie skonczyl")
	# Dwa razy szybsze tempo calej gry = spokoj o polowe krotszy.
	var szybciej := Czas.file_settings()
	szybciej["tempo_gry"] = float(szybciej["tempo_gry"]) * 2.0
	Czas.set_history([szybciej], false)
	spok.disease_calm = calm_file
	Simulation._advance_disease(spok, 12.5 * 3600.0 * Czas.factor("choroba"), _empty_out(), 1 << 30, false)
	_check(spok.disease_calm <= 0.0, "SZ1: przy 2x szybszej grze spokoj trwa pol doby")
	Czas.set_history(hist_c, false)
	var z10 := SaveGame.to_dict(_fresh_state(["leghorn"], 1.0))
	z10["version"] = 10
	z10["disease_calm"] = 3.0 * 86400.0
	_check(absf((SaveGame.from_dict(z10)["state"] as FarmState).disease_calm
			- 86400.0 * Czas.default_factor("choroba")) < 1.0,
			"migracja 11: trwajacy spokoj (3 dni zegara) przyciety do 1 doby")
	# --- 14.1.1: globalna pauza ---
	var t0 := Time.get_unix_time_from_system()
	Czas.set_pause_state([[t0 - 3600.0, t0 - 1800.0], [t0 - 600.0, 0.0]], true, false, false, false)
	_check(Czas.frozen_now() and Czas.paused_at(t0 - 2000.0) and not Czas.paused_at(t0 - 1000.0), "pauza: odcinki")
	_check(absf(Czas.pause_overlap(t0 - 7200.0, t0) - 2400.0) < 2.0, "pauza: nadrabianie pomija 40 min pauz")
	var lodz := _fresh_state(["leghorn"], 100.0)
	Game.state = lodz
	var feed_before := lodz.feed
	Game._unpaused(0.0)
	Game._process(0.5)
	_check(is_equal_approx(lodz.feed, feed_before), "pauza: gra na zywo stoi")
	Czas.set_pause_state([], false, false, false, false)
	Game.state = stary
	# --- 13.8.1: rozkaz dziala dokladnie raz mimo zaokraglenia w zapisie ---
	var sent := 1796034023.987654
	var zapis: float = JSON.parse_string(JSON.stringify({"t": sent}))["t"]
	_check(zapis < sent and not Game.order_is_new(sent, zapis) and Game.order_is_new(sent + 60.0, zapis),
			"13.8.1: naprawa/prezent po wczytaniu zapisu nie wraca")
	# --- 13.8.1: godziny dnia globalne (Czas.hours) ---
	Czas.set_hours({"stale": true, "od": 15, "do": 5}, false)
	_check(int(Czas.hours["od"]) == 12 and int(Czas.hours["do"]) == 13, "13.8.1: godziny obejmuja poludnie")
	Game.apply_day_hours()
	_check(Daylight.fixed_hours, "13.8.1: godziny z ustawien globalnych trafiaja do Daylight")
	Czas.set_hours({}, false)
	Game.apply_day_hours()
	_check(not Daylight.fixed_hours, "13.8.1: domyslnie wedlug slonca")
	_restore_event("fox", fox_snap)


## 13.0: blokada inkubatora w trakcie rozbudowy, zycie psa, ferma admina.
## 13.1.0 (wlasciciel 29.11): zasady z notatki "v13.1.0".
func _test_v131_rules() -> void:
	# --- lis w nocy (13.8.0): najwyzej raz, kostka k6 bez wzgledu na stado ---
	var f := _herd(30)
	_past_grace(f)
	_check(absf(f.night_fox_chance() - 1.0 / 3.0) < 0.001, "LS1 C: noc - szansa lisa 1/3")
	var duza := _herd(150)
	_check(is_equal_approx(duza.night_fox_chance(), f.night_fox_chance()), "noc: szansa nie zalezy od stada")
	_arm_fox(f)
	GameData.balance()["fox"]["night_chance"] = 1.0
	# Stala noc: 28.11.2026 21:00 UTC (22:00 w Polsce), 10 godzin krokami
	# po minucie - prosto przez _advance_fox, z kontrolowanym zegarem.
	Daylight.force = -1
	Simulation._clock_start = 1795899600.0
	_check(Daylight.is_night(Simulation._clock_start), "22:00 w listopadzie to noc")
	var przyszedl := 0
	var nout := _empty_out()
	nout["fox_blocked"] = 0
	nout["fox_arrived"] = 0
	nout["log"] = []
	for minuta in 600:
		nout["_t"] = minuta * 60.0
		Simulation._advance_fox(f, 60.0, _scale(), nout, 1 << 30, true)
	# W tle wizyta rozgrywa sie od razu i trafia do dziennika (kind "fox").
	przyszedl = int(nout["fox_arrived"]) + int(nout["fox_blocked"])
	for wpis: Dictionary in nout["log"]:
		if String(wpis.get("kind", "")) == "fox":
			przyszedl += 1
	_check(przyszedl == 1, "w jedna noc lis przychodzi najwyzej raz (%d)" % przyszedl)
	Daylight.force = 1
	# --- kurnik w nocy: 10% na poziom, poziom 10 = 98% ---
	f.coop_level = 9
	_check(is_equal_approx(f.night_coop_block(), 0.95), "LS1 A: kurnik poziom 10 chroni w nocy w 95%%")
	f.coop_level = 8
	_check(is_equal_approx(f.night_coop_block(), 0.85), "LS1 A: kurnik poziom 9 chroni w nocy w 85%%")
	f.coop_level = 0
	_check(is_equal_approx(f.night_coop_block(), 0.05), "LS1 A: kurnik poziom 1 chroni w nocy w 5%%")
	# 15.4 (MG1): poziomy 11 i 12 - po 2% wiecej (97%, 99%).
	f.coop_level = 10
	_check(is_equal_approx(f.night_coop_block(), 0.97), "MG1: kurnik poziom 11 chroni w nocy w 97%%")
	f.coop_level = 11
	_check(is_equal_approx(f.night_coop_block(), 0.99), "MG1: kurnik poziom 12 chroni w nocy w 99%%")
	# Plot w nocy nie dziala: najlepszy plot, kurnik 1 -> lis wchodzi czesto.
	var p := _herd(30)
	p.coop_level = 0
	p.guard_level = 9
	var pout := _empty_out()
	pout["fox_blocked"] = 0
	pout["fox_arrived"] = 0
	pout["log"] = []
	var pblok := 0
	for i in 200:
		pout["fox_blocked"] = 0
		Simulation._fox_at_fence(p, pout, 1 << 30, true)
		pblok += int(pout["fox_blocked"])
		Simulation.fox_leaves(p)
		p.chickens = _herd(30).chickens
	_check(pblok < 50, "noc: plot nie chroni, tylko kurnik 10%% (%d/200 zatrzymanych)" % pblok)
	# 15.3.0 (LS1 D): lup w nocy - Gauss ok. 30%, 10-100%, 1% pelnej rzezi.
	var ile100 := 0
	var mniej10 := 0
	var srodek := 0
	var suma := 0.0
	for i in 4000:
		var share := f.roll_night_share()
		suma += share
		if share < 0.1 - 0.0001:
			mniej10 += 1
		if is_equal_approx(share, 1.0):
			ile100 += 1
		elif share > 0.15 and share < 0.45:
			srodek += 1
	_check(mniej10 == 0 and ile100 > 15 and ile100 < 90,
			"LS1 D: noc - lup 10-100%%, ok. 1%% pelnej rzezi (%d z 4000)" % ile100)
	_check(srodek > 2600 and absf(suma / 4000.0 - 0.31) < 0.03,
			"LS1 D: noc - zwykle ok. 30%% (srednio %.2f, %d posrodku)" % [suma / 4000.0, srodek])
	# Pies w nocy spi: owczarek nie rusza, lis zabiera swoje.
	var psia := _herd(40)
	psia.dog_level = 4
	psia.coop_level = 0
	_past_grace(psia)
	var dout := _empty_out()
	dout["fox_blocked"] = 0
	dout["fox_arrived"] = 0
	dout["log"] = []
	GameData.balance()["fox"]["night_coop_block_max"] = 0.0
	Simulation._fox_arrives(psia, dout, 1 << 30, true)
	GameData.balance()["fox"]["night_coop_block_max"] = 0.95
	_check(int(dout.get("fox_night_raid", 0)) == 1 and int(dout.get("fox_killed", 0)) == 0
			and int(dout.get("fox_chased", 0)) == 0 and int(dout["fox_took"]) >= 4,
			"noc: pies spi, lis zabiera co najmniej 10%% (%d z 40)" % int(dout["fox_took"]))
	var g := _herd(30)
	g.coop_level = 9
	g.guard_level = 0
	var out := _empty_out()
	out["fox_blocked"] = 0
	out["fox_arrived"] = 0
	out["log"] = []
	var blok := 0
	for i in 50:
		out["fox_blocked"] = 0
		Simulation._fox_at_fence(g, out, 1 << 30, true)
		blok += int(out["fox_blocked"])
		Simulation.fox_leaves(g)
	_check(blok >= 44, "w nocy najlepszy kurnik prawie zawsze zatrzymuje lisa (%d/50)" % blok)
	Daylight.force = 0
	_disarm_fox()
	# --- budowy tylko za dnia, magazyn tylko pusty ---
	var stary := Game.state
	Game.state = _fresh_state(["leghorn"], 500.0)
	Game.state.money = 1000000.0
	Daylight.force = 1
	_check(not Game.upgrade_block_reason("coop").is_empty() and not Game.upgrade_building("coop"),
			"w nocy kurnika nie da sie rozbudowac")
	_check(Game.upgrade_block_reason("dog").is_empty(), "psa mozna kupic w nocy")
	Daylight.force = 0
	# 13.8.0 (M1): magazyn z jajami i pasza tez sie rozbudowuje.
	Game.state.add_egg("leghorn", 3)
	_check(Game.state.feed >= 1.0 and Game.upgrade_block_reason("storage").is_empty(),
			"M1: magazyn z pasza i jajami mozna rozbudowac")
	# --- sprzedaj 80% kur: zostaje min. 3 kury i 1 kogut kazdej rasy ---
	Game.state.chickens.clear()
	for i in 20:
		Game.state.chickens.append(Chicken.create("leghorn"))
	for i in 5:
		var k := Chicken.create("leghorn")
		k.is_rooster = true
		Game.state.chickens.append(k)
	for i in 4:
		Game.state.chickens.append(Chicken.create("rhode"))
	var rk := Chicken.create("rhode")
	rk.is_rooster = true
	Game.state.chickens.append(rk)
	# 15.3.0 (SP1): najpierw same koguty - kury zostaja nietkniete.
	var plan_r: Array = Game.sell_flock_share_value("r")
	var done_r: Array = Game.sell_flock_share("r")
	_check(int(done_r[0]) == int(plan_r[0]) and int(done_r[0]) == 2 and Game.state.hens_of_breed("leghorn") == 20,
			"15.3.8: polowa kogutow kazdej rasy - sprzedane 2 (5->3, 1->1), kury bez zmian")
	var plan: Array = Game.sell_flock_share_value("h")
	var done: Array = Game.sell_flock_share("h")
	_check(int(done[0]) == int(plan[0]) and float(done[1]) > 0.0, "15.3.8: polowa kur zgodna z zapowiedzia (%d)" % int(done[0]))
	_check(Game.state.hens_of_breed("leghorn") == 10 and Game.state.hens_of_breed("leghorn", false, true) == 3,
			"leghorn: z 20 kur zostaje 10, z 5 kogutow 3")
	_check(Game.state.hens_of_breed("rhode") == 2 and Game.state.hens_of_breed("rhode", false, true) == 1,
			"rhode: z 4 kur zostaja 2, jedyny kogut zostaje")
	# 15.3.8: "Sprzedaj..." - wybrana liczba z jednej rasy, nie wiecej niz jest.
	var sb: Array = Game.sell_birds("leghorn", false, 3)
	_check(int(sb[0]) == 3 and float(sb[1]) > 0.0 and Game.state.hens_of_breed("leghorn") == 7,
			"15.3.8: Sprzedaj... 3 kury leghorn (10->7)")
	sb = Game.sell_birds("leghorn", true, 30)
	_check(int(sb[0]) == 3 and Game.state.hens_of_breed("leghorn", false, true) == 0
			and Game.state.hens_of_breed("rhode", false, true) == 1,
			"15.3.8: Sprzedaj... 30 kogutow, a sa 3 - sprzedane 3, inne rasy bez zmian")
	Game.state = stary
	# --- zaraza: mutacja po wymarciu rasy ---
	var disease: Dictionary = GameData.balance()["disease"]
	var kopia := disease.duplicate(true)
	disease["rate_per_day"] = [[0, 100000.0 * 72.0]]
	disease["survive_share_min"] = 0.0
	disease["survive_share_max"] = 0.0
	var z := _herd(5)
	for i in 5:
		z.chickens.append(Chicken.create("rhode"))
	for i in 5:
		z.chickens.append(Chicken.create("marans"))
	_past_grace(z)
	var skoki := 0
	var etap := 0
	for i in 400:
		var r := _advance(z, 60.0 * _scale())
		if r.has("outbreak_jump"):
			skoki += 1
			etap = int(r["outbreak_jump_stage"])
		if not z.outbreak_on and skoki > 0:
			break
	_check(skoki == 2 and etap == 2, "zaraza przeskakuje dwa razy (%d, etap %d)" % [skoki, etap])
	_check(z.chickens.is_empty(), "po drugiej mutacji nikt nie przezywa (%d zostalo)" % z.chickens.size())
	for key: String in kopia:
		disease[key] = kopia[key]


func _test_v13_basics() -> void:
	# 13.0.2: zapis wersji 6 - kundel staje sie malym kundlem, owczarek 4.
	for para: Array in [[0, 0], [1, 2], [2, 4]]:
		var z := SaveGame.to_dict(_fresh_state(["leghorn"], 10.0))
		z["version"] = 6
		z["dog_level"] = para[0]
		var w: Dictionary = SaveGame.from_dict(z)
		_check(w.has("state") and (w["state"] as FarmState).dog_level == para[1],
				"stary pies %d -> nowy pies %d" % [para[0], para[1]])
	# Stary gluchy kundel w polowie wizyt nie slyszy lisa, maly tchorzliwy
	# w 1/3 wizyt ucieka po 3 s, reszta psow zawsze goni.
	var gluchy := 0
	var tchorz := 0
	var p := _fresh_state(["leghorn"], 10.0)
	for i in 1000:
		p.set_building_level("dog", 1)
		p.roll_dog_visit()
		if p.dog_off_visit:
			gluchy += 1
		p.set_building_level("dog", 2)
		p.roll_dog_visit()
		if p.dog_quit_left >= 0.0:
			tchorz += 1
			_check(is_equal_approx(p.dog_quit_left, 3.0), "tchorz ucieka po 3 s")
	# 14.2.6: gluchy nie slyszy w polowie wizyt, tchorz ucieka w 35%.
	_check(gluchy > 430 and gluchy < 570, "gluchy kundel nie slyszy w ~50%% wizyt (%d/1000)" % gluchy)
	_check(tchorz > 290 and tchorz < 410, "tchorzliwy kundel ucieka w ~35%% wizyt (%d/1000)" % tchorz)
	for lv in [3, 4, 5]:
		p.set_building_level("dog", lv)
		var zawsze := true
		for i in 200:
			p.roll_dog_visit()
			if p.dog_off_visit or p.dog_quit_left >= 0.0:
				zawsze = false
		_check(zawsze, "pies %d zawsze goni lisa" % lv)
	# Kangal: lis zdazy zabic najwyzej jedna kure i ginie.
	var terier_max := 0
	var terier_zabil := 0
	for i in 100:
		var t := _fresh_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn",
				"leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"], 100000.0)
		t.set_building_level("dog", 5)
		var out := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
		Simulation._fox_arrives(t, out, 1 << 30, true)
		terier_max = maxi(terier_max, int(out["fox_took"]))
		terier_zabil += int(out.get("fox_killed", 0))
	# Takze w duzym stadzie, gdzie lis zabija co ulamek sekundy.
	var duze_t: Array[String] = []
	for i in 400:
		duze_t.append("leghorn")
	for i in 30:
		var t := _fresh_state(duze_t, 1000000.0)
		t.set_building_level("dog", 5)
		var out := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
		Simulation._fox_arrives(t, out, 1 << 30, true)
		terier_max = maxi(terier_max, int(out["fox_took"]))
		terier_zabil += int(out.get("fox_killed", 0))
	# 14.2.6: kangal rzuca sie co 1 s (bylo 0,2 s) - lis zdazy wziac pare kur.
	_check(terier_max <= 6 and terier_zabil == 130,
			"przy kangalu lis bierze najwyzej kilka kur i zawsze ginie (%d, %d/130)" % [terier_max, terier_zabil])
	# 14.2.7: pies, ktory ruszyl na lisa, w koncu go przegania - limit strat.
	var sto: Array[String] = []
	for i in 100:
		sto.append("leghorn")
	var limit_max := 0
	var bez_psa_max := 0
	for i in 40:
		var z := _fresh_state(sto, 1000000.0)
		z.set_building_level("dog", 3)
		var zo := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
		Simulation._fox_arrives(z, zo, 1 << 30, true)
		limit_max = maxi(limit_max, int(zo["fox_took"]))
		var b := _fresh_state(sto, 1000000.0)
		var bo := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
		Simulation._fox_arrives(b, bo, 1 << 30, true)
		bez_psa_max = maxi(bez_psa_max, int(bo["fox_took"]))
	var cap3 := _fresh_state(sto, 0.0)
	cap3.set_building_level("dog", 3)
	_check(limit_max <= cap3.dog_fox_cap(100) and bez_psa_max > limit_max * 3,
			"PL1: duzy kundel - lis bierze najwyzej limit (%d <= %d), bez psa duzo wiecej (%d)"
			% [limit_max, cap3.dog_fox_cap(100), bez_psa_max])
	var caps: Array[int] = []
	for lv in range(1, 6):
		var c := _fresh_state(sto, 0.0)
		c.set_building_level("dog", lv)
		caps.append(c.dog_fox_cap(100))
	var malejace := true
	for i in range(1, caps.size()):
		malejace = malejace and caps[i] < caps[i - 1]
	_check(malejace and caps[0] <= 20, "PL1: lepszy pies = nizszy limit strat (%s)" % str(caps))
	# 14.3.0 (PS2): nowy tryb - pies dobiegl, lis nie zabija. Stary tryb przelacznikiem.
	var stare_sw := Czas.switches.duplicate()
	var straty_ps2 := {}
	for tryb: bool in [true, false]:
		var sw := stare_sw.duplicate()
		sw["pies_dobieg"] = tryb
		Czas.set_switches(sw, false)
		var suma := 0
		for i in 60:
			var z := _fresh_state(sto, 1000000.0)
			z.set_building_level("dog", 3)
			var zo := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
			Simulation._fox_arrives(z, zo, 1 << 30, true)
			suma += int(zo["fox_took"])
		straty_ps2[tryb] = suma
	Czas.set_switches(stare_sw, false)
	_check(int(straty_ps2[true]) < int(straty_ps2[false]),
			"PS2: nowy tryb psa - mniej strat niz stary (%d < %d)" % [straty_ps2[true], straty_ps2[false]])
	var wylaczony := _fresh_state(sto, 0.0)
	wylaczony.set_building_level("dog", 5)
	_check(is_equal_approx(wylaczony.dog_reach_seconds(), 1.0), "PS2: kangal dobiega w 1 s")
	# 14.4.0 (LS1): po udanym ataku przerwa; lis admina przychodzi mimo przerwy.
	var rest_stary := float(GameData.balance()["fox"].get("rest_after_kill_seconds", 0.0))
	var rest_nat := 5000.0
	GameData.balance()["fox"]["rest_after_kill_seconds"] = rest_nat
	var ls := _fresh_state(sto, 1000000.0)
	var lso := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
	Simulation._fox_arrives(ls, lso, 1 << 30, true)
	_check(int(lso["fox_took"]) > 0 and absf(ls.fox_rest_left - rest_nat) < 1.0,
			"LS1: lis porwal %d - przerwa %.0f s natury" % [int(lso["fox_took"]), ls.fox_rest_left])
	var ls2: FarmState = SaveGame.from_dict(SaveGame.to_dict(ls))["state"]
	_check(absf(ls2.fox_rest_left - ls.fox_rest_left) < 1.0, "LS1: przerwa w zapisie")
	GameData.balance()["fox"]["rest_after_kill_seconds"] = rest_stary
	# JZ1: tryb zbierania jajek - gracz nadpisuje admina.
	var jz_stary := Game.state
	Game.state = _fresh_state(sto, 0.0)
	var jz_sw := Czas.switches.duplicate()
	var jz := jz_sw.duplicate()
	jz["jajka_reczne"] = true
	Czas.set_switches(jz, false)
	var reczne_admin := Game.egg_manual()
	Game.state.egg_mode = "easy"
	var gracz_latwe := not Game.egg_manual()
	jz["jajka_reczne"] = false
	Czas.set_switches(jz, false)
	Game.state.egg_mode = "single"
	var gracz_reczne := Game.egg_manual()
	Game.state.egg_mode = ""
	var domyslne := not Game.egg_manual()
	Czas.set_switches(jz_sw, false)
	# 14.9.0 (JZ2): tryb pojedynczy usuniety - zawsze ulatwione.
	_check(not reczne_admin and gracz_latwe and not gracz_reczne and domyslne,
			"JZ2: zbieranie zawsze ulatwione (bez trybu pojedynczego)")
	Game.state = jz_stary
	# 13.0.5 (wlasciciel 27.11): psy redukuja straty srednio o ok. 50, 65,
	# 80, 90% i prawie calkiem. Stado 30, 600 wizyt na psa, bez rzezi.
	var straty := []
	var stado: Array[String] = []
	for i in 30:
		stado.append("leghorn")
	var cfg_lisa: Dictionary = GameData.balance()["fox"]
	var rzez := float(cfg_lisa.get("massacre_chance", 0.05))
	cfg_lisa["massacre_chance"] = 0.0
	for lv in 6:
		var suma_strat := 0
		for i in 600:
			var t := _fresh_state(stado, 1000000.0)
			if lv > 0:
				t.set_building_level("dog", lv)
			var out := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
			Simulation._fox_arrives(t, out, 1 << 30, true)
			suma_strat += int(out["fox_took"])
		straty.append(suma_strat / 600.0)
	cfg_lisa["massacre_chance"] = rzez
	# 14.2.6 (wlasciciel 2.12): kundle slabe, kazdy kolejny pies wyraznie lepszy.
	var cele := [0.0, 0.0, 0.1, 0.3, 0.6, 0.8]
	for lv in range(1, 6):
		var redukcja := 1.0 - float(straty[lv]) / float(straty[0])
		_check(redukcja >= cele[lv] and redukcja > 1.0 - float(straty[lv - 1]) / float(straty[0]) - 0.001,
				"pies %d redukuje straty o %.0f%% (cel ok. %s)" % [lv, redukcja * 100.0,
				["", "50%", "65%", "80%", "90%", "prawie 100%"][lv]])
	var scale := _scale()
	# Inkubator: przy jajach w srodku nie da sie rozbudowac; w trakcie
	# rozbudowy nic sie nie wykluwa i nie da sie wlozyc jaj.
	var st := _fresh_state(["leghorn", "leghorn"], 1000.0)
	st.add_egg("leghorn", 30)
	st.incubating.append(EggBatch.create("leghorn", 1))
	var old_state := Game.state
	Game.state = st
	st.money = 100000.0
	_check(not Game.upgrade_building("incubator") and not Game.upgrade_block_reason("incubator").is_empty(),
			"inkubatora z jajami nie da sie rozbudowac")
	st.incubating.clear()
	_check(Game.upgrade_building("incubator") and st.is_building("incubator"), "pusty inkubator sie rozbudowuje")
	_check(not Game.can_incubate("leghorn"), "w trakcie rozbudowy nie wklada sie jaj")
	var batch := EggBatch.create("leghorn", 1)
	st.incubating.append(batch)
	_advance(st, 60.0 * scale)
	_check(is_zero_approx(batch.elapsed), "w trakcie rozbudowy nic sie nie wykluwa")
	Game.state = old_state

	# Pies: zycie losowane z przedzialu, po nim pies umiera.
	var dogs: Array = GameData.balance()["buildings"]["dog"]["upgrades"]
	# 14.2.6: zycie psa w dniach zegara przy DOMYSLNYM tempie, z tempem gry.
	var dni_zegara := func(dog: Dictionary, key: String) -> float:
		return float(dog[key]) / Czas.default_factor("pies") / 86400.0
	_check(is_equal_approx(dni_zegara.call(dogs[0], "life_seconds_min"), 1.0) and is_equal_approx(dni_zegara.call(dogs[0], "life_seconds_max"), 3.0)
			and is_equal_approx(dni_zegara.call(dogs[2], "life_seconds_min"), 7.0) and is_equal_approx(dni_zegara.call(dogs[2], "life_seconds_max"), 16.0)
			and is_equal_approx(dni_zegara.call(dogs[3], "life_seconds_min"), 5.0) and is_equal_approx(dni_zegara.call(dogs[3], "life_seconds_max"), 9.0)
			and is_equal_approx(dni_zegara.call(dogs[4], "life_seconds_min"), 6.0) and is_equal_approx(dni_zegara.call(dogs[4], "life_seconds_max"), 12.0),
			"14.2.6: stary kundel 1-3 dni, kundle 7-16, owczarek 5-9, kangal 6-12 (dni zegara, domyslne tempo)")
	var poza := 0
	for i in 400:
		var d := FarmState.new()
		d.set_building_level("dog", 3)
		if d.dog_life < float(dogs[2]["life_seconds_min"]) - 1.0 or d.dog_life > float(dogs[2]["life_seconds_max"]) + 1.0:
			poza += 1
	_check(poza == 0, "kundel: zycie w przedziale")
	var pies := _fresh_state(["leghorn"], 100000.0)
	pies.set_building_level("dog", 4)
	pies.dog_age = pies.dog_life - 5.0
	var wynik := _advance(pies, 30.0)
	_check(pies.dog_level == 0 and int(wynik.get("dog_died", 0)) == 4, "po swoim czasie pies umiera")
	var z11 := SaveGame.to_dict(_with_dog())
	z11["version"] = 11
	z11["dog_life"] = 1000.0
	z11["dog_age"] = 500.0
	var po12: FarmState = SaveGame.from_dict(z11)["state"]
	_check(absf(po12.dog_age / po12.dog_life - 0.5) < 0.01 and po12.dog_life > 86400.0,
			"migracja 11 -> 13: pies zachowuje polowe przezytego zycia")
	var z12 := SaveGame.to_dict(_with_dog())
	z12["version"] = 12
	z12["dog_life"] = 3600.0
	z12["dog_age"] = 1800.0
	var po13: FarmState = SaveGame.from_dict(z12)["state"]
	_check(is_equal_approx(po13.dog_life, 3600.0 * Czas.default_factor("pies")),
			"migracja 12 -> 13: zycie psa z zegara na czas natury")
	var zapis := SaveGame.from_dict(SaveGame.to_dict(_with_dog()))
	_check(zapis.has("state") and (zapis["state"] as FarmState).dog_life > 0.0, "zycie psa w zapisie")

	# Admin: tylko pod kodem 000000.
	_check(Game.ADMIN_CODE == "000000", "kod fermy admina 000000")
	var stary_kod := Cloud.player_id
	Cloud.player_id = "123456"
	_check(not Game.is_admin(), "zwykla ferma nie jest adminem")
	Cloud.player_id = "000000"
	_check(Game.is_admin(), "ferma 000000 jest adminem")
	var stary_stan := Game.state
	Game.state = _fresh_state(["leghorn"], 10.0)
	_check(Game.admin_change_level("incubator", 1) and Game.state.incubator_level == 1
			and Game.admin_change_level("incubator", -1) and Game.state.incubator_level == 0,
			"admin: inkubator w gore i w dol")
	# 13.1.1: lis w krzakach - 20 trafien bez psa, jedno z owczarkiem.
	var lis := Game.state
	lis.fox_lurk_left = 20.0
	var odszedl := Game.poke_lurking_fox()
	var zycie := lis.fox_hp_max
	_check(zycie >= 5 and zycie <= 50 and lis.fox_taps_left == zycie - 1,
			"pierwsze trafienie w krzakach losuje zycie i zabiera 1 (%d)" % zycie)
	for i in zycie - 1:
		odszedl = Game.poke_lurking_fox()
	_check(odszedl and lis.fox_lurk_left <= 0.0, "lis w krzakach ucieka, gdy zycie spadnie do zera")
	lis.fox_lurk_left = 20.0
	lis.set_building_level("dog", 4)
	_check(Game.poke_lurking_fox() and lis.fox_lurk_left <= 0.0, "z owczarkiem wystarczy jedno klikniecie")
	lis.fox_lurk_left = 20.0
	lis.set_building_level("dog", 2)
	_check(not Game.poke_lurking_fox() and lis.fox_lurk_left > 0.0, "maly tchorzliwy kundel nie wyrywa sie do krzakow")
	Simulation.fox_leaves(lis)
	Game.state = stary_stan
	Cloud.player_id = stary_kod
	# 13.0.2: zycie lisa - Gauss 5..50, zwykle przecietne; pies zabiera wiecej.
	var hp_stan := _fresh_state(["leghorn"], 10.0)
	var hp_suma := 0
	var hp_poza := 0
	var hp_srodek := 0
	for i in 2000:
		hp_stan.roll_fox_hp()
		hp_suma += hp_stan.fox_hp_max
		if hp_stan.fox_hp_max < 5 or hp_stan.fox_hp_max > 50:
			hp_poza += 1
		if hp_stan.fox_hp_max >= 10 and hp_stan.fox_hp_max <= 30:
			hp_srodek += 1
	_check(hp_poza == 0, "zycie lisa zawsze 5..50")
	_check(absf(hp_suma / 2000.0 - 20.0) < 1.5, "zycie lisa srednio okolo 20 (%.1f)" % (hp_suma / 2000.0))
	_check(hp_srodek > 1500, "wiekszosc lisow przecietna 10..30 (%d/2000)" % hp_srodek)
	hp_stan.set_building_level("dog", 1)
	var hp_kmin := 99
	var hp_kmax := 0
	for i in 500:
		var hp_d := hp_stan.dog_damage()
		hp_kmin = mini(hp_kmin, hp_d)
		hp_kmax = maxi(hp_kmax, hp_d)
	_check(hp_kmin == 3 and hp_kmax == 6, "14.2.6: stary kundel gryzie za 3..6 (%d..%d)" % [hp_kmin, hp_kmax])
	_check(hp_stan.dog_kill_chance() == 0.0, "kundel nie zagryza - lis ucieka")
	hp_stan.set_building_level("dog", 4)
	hp_kmin = 99
	hp_kmax = 0
	for i in 500:
		var hp_d := hp_stan.dog_damage()
		hp_kmin = mini(hp_kmin, hp_d)
		hp_kmax = maxi(hp_kmax, hp_d)
	_check(hp_kmin == 12 and hp_kmax == 22, "owczarek gryzie za 12..22 (%d..%d)" % [hp_kmin, hp_kmax])
	_check(is_equal_approx(hp_stan.dog_kill_chance(), 0.75), "PS1 (14.8.7): owczarek przy zerze zagryza lisa w 75%%")
	# 13.0.6: rozkaz lisa od admina z innej fermy.
	var przed_rozkazem := Game.state
	Game.state = _fresh_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"], 1000.0)
	var teraz := Time.get_unix_time_from_system()
	Game._on_fox_order(teraz - 30.0)
	_check(Game.state.fox_lurk_left > 0.0 and is_equal_approx(Game.state.fox_order_done, teraz - 30.0),
			"rozkaz admina sadza lisa w krzakach")
	Simulation.fox_leaves(Game.state)
	Game._on_fox_order(teraz - 30.0)
	_check(Game.state.fox_lurk_left <= 0.0, "ten sam rozkaz nie dziala drugi raz")
	Game._on_fox_order(teraz - 7.0 * 3600.0)
	_check(Game.state.fox_lurk_left <= 0.0, "rozkaz sprzed 7 h przepada")
	var zapis_rozkazu := SaveGame.to_dict(Game.state)
	_check(is_equal_approx(float(zapis_rozkazu.get("fox_order_done", 0.0)), teraz - 30.0), "rozkaz zapisany w grze")
	# 13.0.7: rozkaz zarazy.
	Game._on_order("zaraza", teraz - 20.0)
	_check(Game.state.outbreak_on and is_equal_approx(Game.state.plague_order_done, teraz - 20.0),
			"rozkaz admina wywoluje zaraze")
	Game.state.outbreak_on = false
	Game._on_order("zaraza", teraz - 20.0)
	_check(not Game.state.outbreak_on, "ten sam rozkaz zarazy nie dziala drugi raz")
	_check(SaveGame.to_dict(Game.state).has("plague_order_done"), "rozkaz zarazy zapisany")
	Game.state = przed_rozkazem
	# 13.0.6: pasza "wystarczy na" pomija noce.
	Daylight.force = 0
	_check(is_equal_approx(Daylight.clock_for_day_seconds(5000.0), 5000.0), "w dzien zegar = czas jedzenia")
	Daylight.force = 1
	_check(Daylight.clock_for_day_seconds(5000.0) >= 59.0 * 86400.0, "w wiecznej nocy pasza starcza bez konca")
	Daylight.force = -1
	var doba := Daylight.clock_for_day_seconds(24.0 * 3600.0)
	_check(doba > 36.0 * 3600.0, "doba jedzenia trwa dluzej niz doba zegara (noce) (%.1f h)" % (doba / 3600.0))
	Daylight.force = 0
	# 13.0.4: lup lisa 30..100% stada, zwykle okolo polowy.
	var sh_low := 1.0
	var sh_high := 0.0
	var sh_sum := 0.0
	var sh_mid := 0
	for i in 3000:
		var sh := hp_stan.roll_fox_share()
		sh_low = minf(sh_low, sh)
		sh_high = maxf(sh_high, sh)
		sh_sum += sh
		if sh >= 0.35 and sh <= 0.75:
			sh_mid += 1
	_check(sh_low >= 0.3 and sh_high <= 1.0, "lup lisa zawsze 30-100%% (%.2f-%.2f)" % [sh_low, sh_high])
	_check(absf(sh_sum / 3000.0 - 0.55) < 0.03, "lup srednio ok. 55%% (%.2f)" % (sh_sum / 3000.0))
	_check(sh_mid > 2400, "wiekszosc lupow 35-75%% (%d/3000)" % sh_mid)
	# Duze stado: caly lup w okolo minute, a nie godzine.
	var duze: Array[String] = []
	for i in 400:
		duze.append("leghorn")
	var wielka := _fresh_state(duze, 1000000.0)
	var wout := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
	wielka.dog_level = 0
	Simulation._fox_arrives(wielka, wout, 1 << 30, false)
	var lup := int(wout["fox_took"]) + wielka.fox_kill_left
	_check(lup >= 120, "lis w stadzie 400 bierze co najmniej 30%% (%d)" % lup)
	var minelo := 0.0
	while wielka.fox_visit_left > 0.0 and minelo < 600.0:
		_advance(wielka, 1.0 * _scale())
		minelo += 1.0
	_check(minelo <= 130.0, "duzy lup zabrany w okolo 1-2 minuty, nie w godzine (%.0f s)" % minelo)
	# Wygoniony z krzakow (palcem) wraca na pewno po 2-6 minutach.
	# 13.8.2: przegnany przez owczarka juz NIE wraca na pewno (test L2).
	var wraca := Game.state
	Game.state = _fresh_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"], 100000.0)
	_arm_fox(Game.state)
	Game.state.fox_roll_timer = 0.0
	Game.state.fox_lurk_left = 20.0
	Game.state.fox_lurk_taps = 1
	Game.state.fox_taps_left = 1
	Game.poke_lurking_fox()
	var cb := Game.state.fox_comeback_left
	_check(cb / _scale() >= 120.0 and cb / _scale() <= 360.0, "lis z krzakow wraca za 2-6 min (%.0f s)" % (cb / _scale()))
	var r1 := _advance(Game.state, cb - 5.0 * _scale())
	_check(int(r1.get("fox_arrived", 0)) == 0 and Game.state.fox_lurk_left <= 0.0, "przed czasem lisa nie ma")
	Game.state.fox_roll_timer = 0.0
	GameData.balance()["fox"]["chance"] = 0.0
	var r2 := _advance(Game.state, 10.0 * _scale())
	_check(int(r2.get("fox_arrived", 0)) + int(r2.get("fox_lurking", 0)) > 0,
			"po czasie lis wraca bez kostki")
	_disarm_fox()
	Game.state = wraca


## 13.0: noc wedlug slonca nad Polska - w nocy kury nie jedza, ale znosza.
## Kazda kolejna lepsza rasa zarabia na jajach wiecej niz poprzednie poziomy.
func _test_night() -> void:
	Daylight.force = -1
	_check(not Daylight.is_night(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 6, "day": 21, "hour": 10, "minute": 0, "second": 0}))
			and Daylight.is_night(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 6, "day": 21, "hour": 22, "minute": 0, "second": 0})),
			"czerwiec: 12:00 dzien, 00:00 noc (czas polski)")
	Daylight.force = -1
	var grudzien_17: float = Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 21, "hour": 16, "minute": 0, "second": 0})
	var grudzien_12: float = Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 21, "hour": 11, "minute": 0, "second": 0})
	_check(Daylight.is_night(grudzien_17) and not Daylight.is_night(grudzien_12),
			"grudzien: 17:00 juz noc, 12:00 dzien")
	Daylight.force = 1
	var st := _laying_state(["leghorn", "leghorn"], 100.0)
	var eggs_before := st.egg_count()
	_advance(st, 600.0 * _scale())
	_check(is_equal_approx(st.feed, 100.0), "w nocy kury nie jedza (pasza %.1f)" % st.feed)
	_check(st.egg_count() > eggs_before, "w nocy kury dalej znosza (jaja %d, na ziemi %d, kur %d)" % [st.egg_count(), st.eggs_on_ground.size(), st.hen_count()])
	var glodne := _fresh_state(["leghorn", "leghorn"], 0.0)
	_advance(glodne, 7200.0 * _scale())
	_check(glodne.hen_count() == 2, "w nocy glod stoi")
	Daylight.force = 0
	# 14.8.4: sebright (z urodzin) stoi na koncu listy, ale wymaga kurnika 2 -
	# porownanie z rasami o NIZSZYM poziomie kurnika, nie z kolejnoscia listy.
	for b: Dictionary in GameData.breeds():
		# 15.0.2 (wlasciciel 14.12): jajo sebright ma cene rynkowa (8 zl), a ta
		# kurka znosi malo - zarabia mniej z jaj niz tansze rasy. Swiadomy wyjatek.
		if String(b["id"]) == "sebright":
			continue
		var zarobek := float(b["egg_value"]) / float(b["egg_seconds"])
		var poprzedni := 0.0
		for o: Dictionary in GameData.breeds():
			if int(o["coop_level"]) < int(b["coop_level"]):
				poprzedni = maxf(poprzedni, float(o["egg_value"]) / float(o["egg_seconds"]))
		_check(zarobek > poprzedni, "%s zarabia wiecej niz rasy z nizszych kurnikow (%.2f > %.2f)"
				% [b["id"], zarobek, poprzedni])


func _with_dog() -> FarmState:
	var s := _fresh_state(["leghorn"], 10.0)
	s.set_building_level("dog", 1)
	return s


## 12.22: plik data/rozbudowy.json (do recznej edycji przez wlasciciela) jest
## poprawny i gra naprawde z niego czyta - nazwy, ceny, pojemnosci, pasza,
## plot i pies.
func _test_upgrades_file() -> void:
	var bal: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var plik: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/rozbudowy.json"))
	_check(bal is Dictionary and plik is Dictionary, "balance.json i rozbudowy.json to poprawny JSON")
	if not (bal is Dictionary and plik is Dictionary):
		return
	var problemy := GameData.apply_upgrades(bal, plik)
	_check(problemy.is_empty(), "rozbudowy.json bez bledow: %s" % ", ".join(problemy))
	var ile := {"kurnik": 12, "magazyn": 12, "inkubator": 12, "plot": 10, "pies": 5}
	for lista: String in ile:
		_check((plik.get(lista, []) as Array).size() == int(ile[lista]),
				"rozbudowy.json: %s ma %d poziomow" % [lista, ile[lista]])
	_check(plik.has("_jak_edytowac"), "rozbudowy.json ma instrukcje edycji")
	var zakupy: Array = plik.get("pasza_do_kupienia", [])
	_check(zakupy.size() == 3 and int(zakupy[0]["kg"]) == 20 and int(zakupy[1]["kg"]) == 500
			and int(zakupy[2]["kg"]) == 10000 and int(zakupy[2]["znizka_proc"]) == 20
			and int(zakupy[0]["znizka_proc"]) == 0 and int(zakupy[1]["znizka_proc"]) == 20,
			"pasza: worek 20 kg bez znizki, big-bag 500 kg -20% (wlasciciel 25.11)")
	# Ten sam plik po popsuciu numeru poziomu i nazwy - bledy maja byc nazwane.
	var zepsuty: Dictionary = (plik as Dictionary).duplicate(true)
	(zepsuty["kurnik"][2] as Dictionary)["poziom"] = 7
	(zepsuty["plot"][0] as Dictionary)["nazwa"] = ""
	var bledy := GameData.apply_upgrades({}, zepsuty)
	_check(bledy.size() == 2, "zepsuty plik rozbudow zglasza 2 bledy (zglasza %d)" % bledy.size())

	# Gra czyta z pliku: wartosci w balance() zgadzaja sie z plikiem.
	var kurnik: Array = plik["kurnik"]
	var coop: Dictionary = GameData.balance()["buildings"]["coop"]
	_check(String(coop.get("name", "")) == String(kurnik[0]["nazwa"]), "kurnik startowy ma nazwe z pliku")
	_check(int(coop.get("capacity", 0)) == int(kurnik[0]["miejsc"]), "kurnik startowy ma miejsca z pliku")
	for i in range(1, kurnik.size()):
		var u: Dictionary = coop["upgrades"][i - 1]
		_check(String(u["name"]) == String(kurnik[i]["nazwa"]) and is_equal_approx(float(u["price"]),
				float(kurnik[i]["cena"])) and int(u["capacity"]) == int(kurnik[i]["miejsc"]),
				"kurnik poziom %d: nazwa, cena i miejsca z pliku" % i)
	var magazyn: Array = plik["magazyn"]
	var stan := FarmState.new()
	for i in magazyn.size():
		stan.storage_level = i
		_check(stan.egg_capacity() == int(magazyn[i]["jaj"]), "magazyn %d: %d jaj z pliku" % [i, magazyn[i]["jaj"]])
		var opcje: Array = plik["pasza_do_kupienia"]
		for o in opcje.size():
			var pasza := stan.feed_pack(o)
			var kg := float(opcje[o]["kg"])
			var za_kg := float(plik["pasza_zl_kg"]) * (1.0 - float(opcje[o]["znizka_proc"]) / 100.0)
			_check(is_equal_approx(float(pasza["per_kg"]), za_kg) and is_equal_approx(float(pasza["size"]), kg)
					and String(pasza["unit"]) == String(opcje[o]["nazwa"])
					and is_equal_approx(float(pasza["price"]), round(kg * za_kg * 100.0) / 100.0),
					"magazyn %d: %s za %.2f zl z pliku" % [i, NumberFormat.feed_unit(pasza), float(pasza["price"])])
	var inkubator: Array = plik["inkubator"]
	for i in inkubator.size():
		stan.incubator_level = i
		_check(stan.incubator_slots() == int(inkubator[i]["jaj"]),
				"inkubator %d: %d jaj = %d pisklat naraz (KW1: 1 jajo = 1 piskle)" % [i, inkubator[i]["jaj"], int(inkubator[i]["jaj"])])
	var ploty: Array = plik["plot"]
	_check(ploty.size() == 10 and String(GameData.balance()["buildings"]["guard"]["name"]) == String(ploty[0]["nazwa"]),
			"14.0: plot ma 10 poziomow, startowy z pliku")
	for i in range(1, ploty.size()):
		stan.guard_level = i
		var gu: Dictionary = GameData.balance()["buildings"]["guard"]["upgrades"][i - 1]
		_check(is_equal_approx(stan.fox_block_chance(), float(ploty[i]["lis_zawraca_proc"]) / 100.0)
				and is_equal_approx(float(gu["build_seconds"]), Czas.parse_for("budowy", ploty[i]["budowa"])),
				"plot %d: lis zawraca w %s%%, budowa %s" % [i + 1, ploty[i]["lis_zawraca_proc"], ploty[i]["budowa"]])
	# 14.0: budowa plotu = polowa budowy kurnika na tym samym poziomie.
	for i in range(1, ploty.size()):
		_check(Czas.parse_for("budowy", ploty[i]["budowa"]) > 0.0
				and is_equal_approx(Czas.parse_for("budowy", ploty[i]["budowa"]) * 2.0,
				Czas.parse_for("budowy", plik["kurnik"][i]["budowa"])),
				"14.0: plot %d buduje sie polowe czasu kurnika" % (i + 1))
	var psy: Array = plik["pies"]
	for i in psy.size():
		stan.dog_level = i + 1
		_check(is_equal_approx(stan.dog_interval(), float(psy[i]["probuje_co_s"]))
				and is_equal_approx(stan.dog_chance(), float(psy[i]["przegania_proc"]) / 100.0)
				and is_equal_approx(stan.dog_kill_chance(), float(psy[i]["zagryza_proc"]) / 100.0),
				"pies %d (%s) dziala wedlug pliku" % [i + 1, psy[i]["nazwa"]])
	# Format wagi i polskie koncowki w opisach poziomow.
	_check(NumberFormat.weight(25) == "25 kg" and NumberFormat.weight(2000) == "2 T"
			and NumberFormat.weight(1500) == "1,5 T", "waga paszy: 25 kg, 2 T, 1,5 T")
	# 13.1.0: skroty na gornym pasku.
	_check(NumberFormat.compact(9870) == "9\u00a0870" and NumberFormat.compact(12345) == "12,3k"
			and NumberFormat.compact(500000) == "500k" and NumberFormat.compact(1250000) == "1,25M",
			"skroty liczb: 9 870, 12,3k, 500k, 1,25M (%s %s %s %s)" % [NumberFormat.compact(9870),
			NumberFormat.compact(12345), NumberFormat.compact(500000), NumberFormat.compact(1250000)])
	_check(NumberFormat.compact_feed(540) == "540" and NumberFormat.compact_feed(50000) == "50 T"
			and NumberFormat.compact_feed(12500) == "12,5 T", "pasza w tonach: 540, 50 T, 12,5 T")
	_check(NumberFormat.count(22, "miejsce", "miejsca", "miejsc") == "22 miejsca"
			and NumberFormat.count(55, "miejsce", "miejsca", "miejsc") == "55 miejsc"
			and NumberFormat.count(1, "pisklę", "pisklęta", "piskląt") == "1 pisklę"
			and NumberFormat.count(13, "pisklę", "pisklęta", "piskląt") == "13 piskląt",
			"polskie koncowki liczebnikow")


## Drabinki rozbudowy (od 12.22 z data/rozbudowy.json): kazdy poziom ma
## nazwe zwyklym tekstem, jest drozszy od poprzedniego i cos realnie dodaje.
## Kurnik dodatkowo nigdy nie jest tanszy za miejsce niz poprzedni poziom.
## Inkubatory i magazyny tego nie maja - w realu wiekszy sprzet jest tanszy
## na sztuke, a ceny maja byc z rynku (wlasciciel 25.11).
func _test_upgrade_ladders() -> void:
	var drabinki := {
		"coop": ["capacity", GameData.balance().get("buildings", {}).get("coop", {})],
		"storage": ["egg_capacity", GameData.balance().get("buildings", {}).get("storage", {})],
		"incubator": ["slots", GameData.balance().get("incubator", {})],
	}
	for id: String in drabinki.keys():
		var pole: String = drabinki[id][0]
		var dane: Dictionary = drabinki[id][1]
		var upgrades: Array = dane.get("upgrades", [])
		_check(upgrades.size() >= 7, "%s ma co najmniej siedem poziomow (ma %d)"
				% [id, upgrades.size()])
		var poprzednia_cena := 0.0
		var poprzednia_wartosc := float(dane.get(pole, 0))
		var poprzedni_koszt_jednostki := 0.0
		for i in upgrades.size():
			var poziom: Dictionary = upgrades[i]
			var nazwa := String(poziom.get("name", ""))
			_check(not nazwa.is_empty(), "%s poziom %d ma nazwe" % [id, i + 1])
			_check(not nazwa.contains("_T"), "%s: nazwa %s to zwykly tekst, nie klucz" % [id, nazwa])
			var cena := float(poziom.get("price", 0))
			var wartosc := float(poziom.get(pole, 0))
			_check(cena > poprzednia_cena, "%s poziom %d jest drozszy od poprzedniego" % [id, i + 1])
			_check(wartosc > poprzednia_wartosc, "%s poziom %d cos dodaje" % [id, i + 1])
			if id == "coop":
				var koszt_jednostki := cena / maxf(1.0, wartosc - poprzednia_wartosc)
				_check(koszt_jednostki > poprzedni_koszt_jednostki,
						"%s poziom %d nie jest tanszy za miejsce niz poprzedni" % [id, i + 1])
				poprzedni_koszt_jednostki = koszt_jednostki
			poprzednia_cena = cena
			poprzednia_wartosc = wartosc

	# Pasza (wlasciciel 25.11): worek 20 kg bez znizki, big-bag 500 kg o 20%
	# taniej; magazyn ceny paszy NIE zmienia. Zadnego "rabatu"/"hurtu" w tekstach.
	var stan := FarmState.new()
	var worek0 := stan.feed_pack(0)
	var big0 := stan.feed_pack(1)
	_check(is_equal_approx(float(worek0["size"]), 20.0) and is_equal_approx(float(worek0["price"]), 40.0),
			"worek 20 kg za 40 zl (2 zl/kg, bez znizki)")
	_check(is_equal_approx(float(big0["size"]), 500.0) and is_equal_approx(float(big0["price"]), 800.0),
			"big-bag 500 kg za 800 zl (20%% taniej)")
	var poziomy: Array = GameData.balance().get("buildings", {}).get("storage", {}).get("upgrades", [])
	for i in poziomy.size():
		stan.storage_level = i + 1
		_check(is_equal_approx(float(stan.feed_pack(0)["price"]), 40.0)
				and is_equal_approx(float(stan.feed_pack(1)["price"]), 800.0),
				"magazyn %d nie zmienia ceny paszy" % (i + 1))
	for key: String in ["PANEL_BUY_FEED", "HINT_BUILDING_UPGRADED_STORAGE",
			"UPG_STORAGE_EFFECT", "PANEL_UPGRADE_NEXT", "PANEL_UPGRADE_SLIDE"]:
		var tekst := tr(key).to_lower()
		_check(not tekst.contains("rabat") and not tekst.contains("hurt"),
				"%s bez slow rabat/hurt: %s" % [key, tr(key)])

	# Inkubator nie moze wyprzedzic kurnika: nie ma gdzie wstawic piskląt.
	var coop_max := 0
	for poziom: Dictionary in (GameData.balance().get("buildings", {}).get("coop", {}).get("upgrades", []) as Array):
		coop_max = maxi(coop_max, int(poziom.get("capacity", 0)))
	var incu_max := 0
	for poziom: Dictionary in (GameData.balance().get("incubator", {}).get("upgrades", []) as Array):
		incu_max = maxi(incu_max, int(poziom.get("slots", 0)))
	_check(incu_max < coop_max, "pelny inkubator (%d) miesci sie w pelnym kurniku (%d)"
			% [incu_max, coop_max])


## Jaja psuja sie po szesciu godzinach ZEGARKA. Wlasciciel zglosil, ze po
## nocy magazyn pekal w szwach i cala ekonomia stawala na glowie.
func _test_egg_spoilage() -> void:
	var hours := float(GameData.balance().get("economy", {}).get("egg_spoil_seconds", 0.0)) / _scale() / 3600.0
	_check(hours > 0.0, "jaja maja termin przydatnosci (%.1f h realnych)" % hours)
	var spoil_game := hours * 3600.0 * _scale()

	var state := FarmState.new()
	state.add_egg("leghorn", 10)
	_check(state.egg_count() == 10, "dziesiec jaj w magazynie")

	# Pol terminu: nic sie jeszcze nie psuje.
	var polowa := _advance(state, spoil_game * 0.5)
	_check(int(polowa.get("eggs_spoiled", 0)) == 0, "po trzech godzinach jaja sa dobre")
	_check(state.egg_count() == 10, "magazyn nietkniety")

	# Dokladamy swieza partie — ona ma przetrwac dluzej niz pierwsza.
	state.add_egg("leghorn", 4)
	var reszta := _advance(state, spoil_game * 0.6)
	_check(int(reszta.get("eggs_spoiled", 0)) == 10, "stara dziesiatka sie zepsula")
	_check(state.egg_count() == 4, "swieza czworka zostaje (jest %d)" % state.egg_count())

	# I ona tez w koncu schodzi.
	var koniec := _advance(state, spoil_game)
	_check(int(koniec.get("eggs_spoiled", 0)) == 4, "swieza partia tez ma swoj termin")
	_check(state.egg_count() == 0, "magazyn pusty")
	_check(state.egg_ages.is_empty(), "metryka wieku posprzatana")

	# Sprzedajemy NAJSTARSZE najpierw: po dolozeniu swiezych i sprzedaniu
	# czesci w magazynie maja zostac te mlodsze.
	var sklep := FarmState.new()
	sklep.add_egg("leghorn", 6)
	_advance(sklep, spoil_game * 0.8)
	sklep.add_egg("leghorn", 6)
	_check(sklep.take_eggs("leghorn", 6) == 6, "sprzedane szesc jaj")
	var dalej := _advance(sklep, spoil_game * 0.3)
	_check(int(dalej.get("eggs_spoiled", 0)) == 0,
			"zostaly te swieze, wiec nic sie nie psuje tuz po sprzedazy")
	_check(sklep.egg_count() == 6, "w magazynie zostalo szesc mlodszych jaj")


## Szczepionka kosztuje wedlug wielkosci stada: 5 zl od kury.
func _test_vaccine_price() -> void:
	Game.new_game()
	Game.state.chickens.clear()
	_check(is_zero_approx(Game.vaccine_price()), "bez kur nie ma za co placic")
	for i in 7:
		Game.state.chickens.append(Chicken.create("leghorn"))
	var za_sztuke := float(GameData.balance().get("disease", {}).get("vaccine_price_per_hen", 0.0))
	_check(za_sztuke > 0.0, "szczepionka kosztuje cos za sztuke")
	_check(is_equal_approx(Game.vaccine_price(), 7.0 * za_sztuke),
			"siedem kur to siedem stawek (jest %.0f)" % Game.vaccine_price())
	Game.state.chickens[0].vaccinated = true
	_check(is_equal_approx(Game.vaccine_price(), 6.0 * za_sztuke),
			"za juz zaszczepiona kure nie placimy drugi raz")


## Po dluzszej przerwie ekran powitalny ma wymagac kodu zamiast "Graj dalej".
func _test_require_code_after_break() -> void:
	var session: Dictionary = GameData.balance().get("session", {})
	# 14.9.0 (LG1): w grze wymog kodu WYLACZONY - test wlacza go sam.
	_check(not bool(session.get("require_code", true)), "LG1: wymog kodu wylaczony w grze")
	session["require_code"] = true
	_check(is_zero_approx(float(session.get("require_code_after_minutes", -1.0))),
			"zero znaczy: pytaj ZAWSZE")

	Game.new_game()
	Game.is_new_player = true
	_check(not Game.must_enter_code(),
			"gracz bez farmy nie jest pytany — nie ma czego wczytywac")
	Game.is_new_player = false
	_check(Game.must_enter_code(), "gracz z farma jest pytany o kod przy kazdym wejsciu")

	# Zapis sprzed pieciu minut: gracz wchodzi bez kodu.
	var state := FarmState.new()
	state.intro_seen = true
	var zapis := SaveGame.to_dict(state)
	zapis["saved_at"] = Time.get_unix_time_from_system() - 5.0 * 60.0
	Game.apply_loaded_for_test(SaveGame.from_dict(zapis))
	_check(Game.must_enter_code(), "przy ustawieniu 'zawsze' kod jest potrzebny takze po pieciu minutach")

	# Zapis sprzed godziny: kod wymagany.
	zapis["saved_at"] = Time.get_unix_time_from_system() - 3600.0
	Game.apply_loaded_for_test(SaveGame.from_dict(zapis))
	_check(Game.must_enter_code(), "po godzinie przerwy trzeba wpisac kod")
	session["require_code"] = false
	Game.is_new_player = false
	_check(not Game.must_enter_code() and (Updater.just_updated or not Game.should_show_intro()),
			"LG1: gracz z farma - zwykle przeladowanie bez ekranu z kodem")
	Game.is_new_player = true
	_check(Updater.just_updated or Game.should_show_intro(), "LG1: nowe urzadzenie - ekran z kodem")
	Game.is_new_player = false


## Nieudane wczytanie kodu NIE MOZE przestawic tozsamosci urzadzenia.
## Wlasciciel stracil tak dwie farmy: wpisal kod, pobranie sie nie udalo,
## urzadzenie zostalo z cudzym kodem i najblizszy autozapis wrzucil pod
## niego lokalna, pusta farme — kasujac prawdziwa.
func _test_failed_restore_keeps_identity() -> void:
	Game.new_game()
	var moj := Cloud.player_id
	_check(not moj.is_empty(), "urzadzenie ma swoj kod")

	_check(Game.restore_from_code("659722"), "proba wczytania rusza")
	_check(Cloud.player_id == moj,
			"w trakcie pobierania kod urzadzenia sie NIE zmienia (jest %s)" % Cloud.player_id)

	# Serwer odpowiada, ze takiej farmy nie ma.
	Game._on_cloud_pulled({}, true, "659722")
	_check(Cloud.player_id == moj,
			"po nieudanym wczytaniu kod zostaje nasz (jest %s)" % Cloud.player_id)

	# A gdy farma jednak przyjdzie, kod przechodzi na nia.
	var cudza := FarmState.new()
	cudza.money = 777.0
	cudza.chickens.append(Chicken.create("rhode"))
	var payload := SaveGame.to_dict(cudza)
	_check(Game.restore_from_code("659722"), "druga proba rusza")
	Game._on_cloud_pulled(payload, true, "659722")
	_check(Cloud.player_id == "659722",
			"po udanym wczytaniu urzadzenie przyjmuje kod farmy (jest %s)" % Cloud.player_id)
	_check(is_equal_approx(Game.state.money, 777.0), "stan przyszedl z serwera")
	_check(Game.state.chickens.size() == 1, "kury przyszly z serwera")
	Cloud.set_player_id(moj)


## Trzy bezpieczniki, ktore maja raz na zawsze zamknac droge do kasowania
## cudzych farm pustym zapisem.
func _test_push_guards() -> void:
	Game.new_game()
	Game._cloud_synced = true
	var moj := Cloud.player_id
	_check(not Game.may_push_to_cloud(),
			"farma zalozona przed ekranem powitalnym czeka, nie leci na serwer")
	# Tak robi "Nowa farma" na ekranie powitalnym: dopiero to jest decyzja
	# gracza, zeby prowadzic wlasnie ta farme.
	Game.state.intro_seen = true
	_check(Game.may_push_to_cloud(),
			"wlasna, potwierdzona farma moze isc na serwer")

	# 1. Pusty stan nie idzie na serwer NIGDY.
	Game.state.chickens.clear()
	Game.state.corpses.clear()
	Game.state.incubating.clear()
	Game.state.chicks.clear()
	Game.state.eggs.clear()
	Game.state.egg_ages.clear()
	_check(Game.is_farm_empty(), "stan jest pusty")
	_check(not Game.may_push_to_cloud(),
			"pusta farma nie nadpisze niczego na serwerze")

	# 2. Kod, ktorego ta sesja nie zdobyla, jest zamkniety do zapisu.
	Game.new_game()
	# `new_game()` daje farme jeszcze NIEPOTWIERDZONA przez gracza, a takiej
	# nie wysylamy (osobny bezpiecznik, sprawdzany w tescie przerwy).
	# Tutaj udajemy farme, ktora gracz juz prowadzi.
	Game.state.intro_seen = true
	Game.state.chickens.append(Chicken.create("leghorn"))
	_check(Game.may_push_to_cloud(), "pelna wlasna farma znow moze isc")
	Cloud.set_player_id("999999")
	_check(not Game.may_push_to_cloud(),
			"pod cudzy kod nie piszemy, dopoki serwer nie odda nam tej farmy")

	# 3. W trakcie pobierania nic nie wysylamy.
	Cloud.set_player_id(moj)
	_check(Game.may_push_to_cloud(), "po powrocie na swoj kod zapis znow wolno")
	_check(Game.restore_from_code("888888"), "ruszamy po cudza farme")
	_check(not Game.may_push_to_cloud(), "w trakcie pobierania nic nie wysylamy")
	Game._on_cloud_pulled({}, true, "888888")
	_check(Cloud.player_id == moj, "nieudane pobranie nie zmienia kodu")
	_check(Game.may_push_to_cloud(), "i nie odbiera prawa do wlasnego zapisu")

	# Po UDANYM pobraniu cudzej farmy wolno pod nia pisac.
	var cudza := FarmState.new()
	cudza.intro_seen = true
	cudza.chickens.append(Chicken.create("rhode"))
	_check(Game.restore_from_code("888888"), "druga proba")
	Game._on_cloud_pulled(SaveGame.to_dict(cudza), true, "888888")
	_check(Cloud.player_id == "888888", "kod przeszedl na nas")
	_check(Game.may_push_to_cloud(), "teraz wolno zapisywac te farme")
	Cloud.set_player_id(moj)


## 13.6.0 (ferma 784697 cofnela sie po aktualizacji): kto wygrywa przy
## pobraniu - stan lokalny czy serwer - rozstrzyga stempel wiersza na
## serwerze, nie zegar urzadzenia. I nic nie leci na serwer przed pobraniem.
func _test_cloud_stamp_decision() -> void:
	Game.new_game()
	var moj := Cloud.player_id
	Game.state.intro_seen = true
	Game.state.money = 100.0
	Game._cloud_synced = false
	_check(not Game.may_push_to_cloud(), "przed pierwszym pobraniem nic nie wysylamy")
	var zdalna := FarmState.new()
	zdalna.intro_seen = true
	zdalna.money = 50.0
	zdalna.chickens.append(Chicken.create("rhode"))
	var payload := SaveGame.to_dict(zdalna)
	# Serwer ma ten sam stempel, od ktorego wyszlismy: lokalny stan zostaje.
	Cloud.base_updated_at = 500
	Cloud.pulled_updated_at = 500
	Game._on_cloud_pulled(payload, true, moj)
	_check(is_equal_approx(Game.state.money, 100.0), "ten sam stempel -> zostaje stan lokalny")
	_check(Game.may_push_to_cloud(), "po pobraniu wolno zapisywac")
	# Ktos inny zapisal (inny stempel): wygrywa serwer, nawet gdy lokalny
	# zapis ma swiezszy zegar.
	Cloud.pulled_updated_at = 600
	Game._on_cloud_pulled(payload, true, moj)
	_check(is_equal_approx(Game.state.money, 50.0), "inny stempel -> wygrywa serwer")
	_check(Cloud.base_updated_at == 600, "baza przesunieta na stempel serwera")
	# Nie znamy bazy (pierwsze uruchomienie 13.6.0): wygrywa serwer.
	Game.state.money = 100.0
	Cloud.base_updated_at = -1
	Cloud.pulled_updated_at = 600
	Game._on_cloud_pulled(payload, true, moj)
	_check(is_equal_approx(Game.state.money, 50.0), "nieznana baza -> wygrywa serwer")
	# Konflikt zapisu: blokada wysylki i stan z serwera bezwarunkowo.
	Game.state.money = 100.0
	Game._on_push_conflict(false)
	_check(not Game.may_push_to_cloud(), "po konflikcie wstrzymujemy wysylke")
	Cloud.base_updated_at = 700
	Cloud.pulled_updated_at = 700
	Game._on_cloud_pulled(payload, true, moj)
	_check(is_equal_approx(Game.state.money, 50.0), "po konflikcie wygrywa serwer")
	_check(Game.may_push_to_cloud(), "po pobraniu znow wolno zapisywac")
	# Serwer nie ma tej fermy: mozna ja zalozyc.
	Game._cloud_synced = false
	Game._on_cloud_pulled({}, true, moj)
	_check(Game._cloud_synced and Cloud.base_updated_at == -1, "brak wiersza -> wolno zalozyc")


## 13.6.0: nazwa fermy, prezent, naprawa (ferma 784697), rozkazy raz.
func _test_names_gifts_repair() -> void:
	_check(FarmState.clean_farm_name("  Kurza \n  Wolka ") == "Kurza Wolka", "nazwa oczyszczona")
	_check(FarmState.clean_farm_name("x".repeat(40)).length() == FarmState.FARM_NAME_MAX, "nazwa przycieta")
	Game.new_game()
	Game.state.farm_name = "Zielona"
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(back.farm_name == "Zielona", "nazwa przezywa zapis")
	_check(Game.farm_label("") == "Ferma Bez Nazwy", "brak nazwy -> Ferma Bez Nazwy")
	var moj := Cloud.player_id
	_check(Game.farm_title("555123", "Zielona", false) == "„Zielona”",
			"gracz widzi tylko nazwe cudzej fermy")
	Cloud.player_id = Game.ADMIN_CODE
	_check(Game.farm_title("555123", "", false).contains("555123"),
			"admin widzi nazwe i kod")
	Cloud.player_id = moj
	# Prezent: pieniadze raz, nie drugi raz z tego samego rozkazu.
	var now := Time.get_unix_time_from_system()
	Game.state.money = 100.0
	Game._on_order("prezent", now - 60.0, {"amount": 500, "from_name": "Admin"})
	_check(is_equal_approx(Game.state.money, 600.0), "prezent dodaje pieniadze")
	Game._on_order("prezent", now - 60.0, {"amount": 500, "from_name": "Admin"})
	_check(is_equal_approx(Game.state.money, 600.0), "ten sam prezent nie dziala dwa razy")
	Game._on_order("prezent", now - 8.0 * 86400.0, {"amount": 500})
	_check(is_equal_approx(Game.state.money, 600.0), "prezent starszy niz 7 dni przepada")
	var back2: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(float(back2.orders_done.get("prezent", 0.0)) > 0.0, "wykonane rozkazy w zapisie")
	# --- 14.1.0: przelew / pasza od graczy ---
	Game.state.money = 1000.0
	Game.state.feed = 50.0
	_check(Game.transfer_block_reason("przelew", "12", 10.0) == tr("HINT_SEND_BAD_CODE"), "przelew: zly kod")
	_check(Game.transfer_block_reason("przelew", Cloud.player_id, 10.0) == tr("HINT_SEND_SELF"), "przelew: nie na siebie")
	_check(Game.transfer_block_reason("przelew", "555123", 0.0) == tr("HINT_GIFT_BAD_AMOUNT"), "przelew: kwota > 0")
	_check(Game.transfer_block_reason("przelew", "555123", 5000.0) == tr("HINT_SEND_NO_MONEY"), "przelew: nie wiecej niz masz")
	_check(Game.transfer_block_reason("pasza", "555123", 60.0) == tr("HINT_SEND_NO_FEED"), "pasza: nie wiecej niz masz")
	if not Cloud.is_enabled():
		_check(not Game.send_transfer("przelew", "555123", 100.0, "x") and is_equal_approx(Game.state.money, 1000.0),
				"przelew bez serwera nic nie zabiera")
	# Nieudana wysylka - zwrot.
	Game.state.money = 900.0
	Game._pending_sends.append({"kind": "przelew", "code": "555123", "amount": 100.0})
	Game._on_transfer_sent("przelew", "555123", false)
	_check(is_equal_approx(Game.state.money, 1000.0) and Game._pending_sends.is_empty(), "nieudany przelew wraca")
	Game.state.feed = 40.0
	Game._pending_sends.append({"kind": "pasza", "code": "555123", "amount": 10.0})
	Game._on_transfer_sent("pasza", "555123", true)
	_check(is_equal_approx(Game.state.feed, 40.0), "udana pasza nie wraca")
	# Odbior: kazda przesylka raz, dwie od roznych nadawcow obie.
	Game.state.transfers_done.clear()
	var rows := [
		{"id": "przelew_%s_111111_1" % Cloud.player_id, "kind": "przelew",
				"payload": {"amount": 250, "title": "zapomoga", "from_name": "Sasiad"}},
		{"id": "przelew_%s_222222_2" % Cloud.player_id, "kind": "przelew",
				"payload": {"amount": 50, "from_name": "Kolega"}},
		{"id": "pasza_%s_111111_3" % Cloud.player_id, "kind": "pasza",
				"payload": {"amount": 30, "title": "pomoc socjalna", "from_name": "Sasiad"}},
	]
	Game._on_transfers(rows)
	_check(is_equal_approx(Game.state.money, 1300.0) and is_equal_approx(Game.state.feed, 70.0),
			"odebrane: 2 przelewy i pasza")
	Game._on_transfers(rows)
	_check(is_equal_approx(Game.state.money, 1300.0) and is_equal_approx(Game.state.feed, 70.0),
			"te same przesylki nie dzialaja drugi raz")
	var back3: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(back3.transfers_done.size() == 3, "przyjete przesylki w zapisie")
	# --- 14.1.0: klatwa 200 zl, raz na dobe ---
	Game.state.money = 150.0
	Game.state.curse_day = -1
	_check(Game.curse_block_reason("555123") == tr("HINT_CURSE_NO_MONEY") % NumberFormat.money(200.0),
			"klatwa: kosztuje 200 zl")
	Game.state.money = 1000.0
	Game.state.curse_day = FarmState.day_index(Time.get_unix_time_from_system())
	_check(Game.curse_block_reason("555123") == tr("HINT_CURSE_TODAY"), "klatwa: raz na dobe")
	# Nieudana wysylka klatwy - zwrot i limit dnia wraca.
	Game.state.money = 800.0
	Game._pending_curse = "555123"
	Game._on_order_sent("zaraza", "555123", false)
	_check(is_equal_approx(Game.state.money, 1000.0) and Game.state.curse_day == -1, "nieudana klatwa wraca")
	var back4 := SaveGame.to_dict(Game.state)
	back4["curse_day"] = 5
	_check((SaveGame.from_dict(back4)["state"] as FarmState).curse_day == 5, "dzien klatwy w zapisie")
	# Klatwa trafia - zaraza; szczepione stado ja odbija.
	Game.state.chickens.clear()
	for k in 6:
		Game.state.chickens.append(Chicken.create("leghorn"))
	Game.state.outbreak_on = false
	Game.state.plague_order_done = 0.0
	Game._on_order("zaraza", now - 30.0, {"curse": true, "from_name": "Wredna"})
	_check(Game.state.outbreak_on, "klatwa wywoluje zaraze")
	Game.state.outbreak_on = false
	for hen: Chicken in Game.state.chickens:
		hen.sick = false
		hen.vaccinated = true
	# 14.2.0 (KL1): domyslnie klatwa PRZEBIJA szczepienie; po przelaczeniu
	# admina - zaszczepione stado ja odbija; klatwy wylaczone - nic.
	var sw_backup := Czas.switches.duplicate()
	Czas.set_switches({"klatwa_przebija": false}, false)
	Game._on_order("zaraza", now - 20.0, {"curse": true, "from_name": "Wredna"})
	_check(not Game.state.outbreak_on, "KL1: przy 'nie przebija' szczepione stado odbija klatwe")
	Czas.set_switches({}, false)
	Game._on_order("zaraza", now - 15.0, {"curse": true, "from_name": "Wredna"})
	_check(Game.state.outbreak_on and Game.state.outbreak_pierce and Game.state.sick_count() > 0,
			"KL1: domyslnie klatwa przebija szczepienie")
	Game.state.outbreak_on = false
	Game.state.outbreak_pierce = false
	for hen: Chicken in Game.state.chickens:
		hen.sick = false
	Czas.set_switches({"klatwy": false}, false)
	Game._on_order("zaraza", now - 10.0, {"curse": true, "from_name": "Wredna"})
	_check(not Game.state.outbreak_on and not Game.curse_block_reason().is_empty(),
			"KL1: klatwy wylaczone - klatwa nie dziala i nie da sie jej rzucic")
	Game._on_order("zaraza", now - 5.0, {"curse": true, "admin": true, "from_name": "admin"})
	_check(Game.state.outbreak_on, "KL1: urok admina dziala zawsze")
	Game.state.outbreak_on = false
	Game.state.outbreak_pierce = false
	Czas.set_switches(sw_backup, false)
	# Naprawa: poziomy tylko w gore, kury dokladane.
	Game.state.coop_level = 1
	Game.state.incubator_level = 1
	Game.state.storage_level = 3
	var before := Game.state.chickens.size()
	Game._on_order("naprawa", now - 30.0, {"coop_level": 2, "incubator_level": 2, "storage_level": 1,
			"hens": {"leghorn": 7, "rhode": 7, "szabo": 7, "nieznana": 3}})
	_check(Game.state.coop_level == 2 and Game.state.incubator_level == 2, "naprawa podnosi kurnik i inkubator")
	_check(Game.state.storage_level == 3, "naprawa nigdy nie cofa poziomu")
	_check(Game.state.chickens.size() == before + 21, "naprawa doklada 3x7 kur (jest %d)" % (Game.state.chickens.size() - before))
	Game._on_order("naprawa", now - 30.0, {"coop_level": 2, "hens": {"leghorn": 7}})
	_check(Game.state.chickens.size() == before + 21, "naprawa dziala raz")


## 13.7.0 (wlasciciel 29.11): JEDEN system czasu - czas natury z
## data/czas.json, tempo_gry x tempo grupy, historia tempa od admina.
## Na PRAWDZIWYCH danych (bez trybu dawnego czasu).
func _test_time_system() -> void:
	GameData.reload()
	Czas.set_history([], false)
	_check(is_equal_approx(Czas.parse("30 s"), 30.0) and is_equal_approx(Czas.parse("15 min"), 900.0)
			and is_equal_approx(Czas.parse("6 h 24 min"), 23040.0) and is_equal_approx(Czas.parse("21 d"), 1814400.0)
			and is_equal_approx(Czas.parse("18 tyg"), 18.0 * 7.0 * 86400.0) and is_equal_approx(Czas.parse("1,5 h"), 5400.0),
			"czas po ludzku: s, min, h, d, tyg, przecinek")
	_check(Czas.parse("abc") == 0.0 and Czas.parse("5 lat swietlnych") == 0.0, "bledny czas = 0")
	# 14.2.0: domyslne tempo z pliku = ustawienia admina z 1.12 (x384, grupy
	# 2,4 / 1,2 / 0,6). "X zegara" = czas zegara przy tym tempie.
	_check(is_equal_approx(Czas.parse_for("budowy", "10 min zegara"), 600.0 * Czas.default_factor("budowy")),
			"14.2.0: '10 min zegara' = 10 min przy domyslnym tempie")
	var first_up: Dictionary = GameData.balance()["buildings"]["coop"]["upgrades"][0]
	_check(absf(Czas.to_real("budowy", float(first_up.get("build_seconds", 0.0))) - 300.0) < 1.0,
			"14.2.6: kurnik poz. 2 buduje sie 5 min przy domyslnym tempie")
	_check(absf(Czas.to_real("lis", float(GameData.balance()["fox"]["rest_after_kill_seconds"])) - 86400.0) < 1.0,
			"LS1: przerwa po ataku = 24 h zegara przy domyslnym tempie")
	# 14.4.0 (LS2): lis losuje wizyte co 24 h zegara przy domyslnym tempie.
	_check(absf(Czas.to_real("lis", float(GameData.balance()["fox"]["roll_seconds"])) - 86400.0) < 1.0,
			"LS2: lis losuje wizyte co 24 h zegara")
	# Dalej mechanika na dawnym tempie 48 i grupach 1 (podmiana pliku w pamieci).
	GameData._czas["tempo_gry"] = 48.0
	GameData._czas["tempo"] = _ones()
	var tempo := float(GameData.czas().get("tempo_gry", 0.0))
	_check(is_equal_approx(tempo, 48.0), "domyslne tempo gry 48 (jest %.1f)" % tempo)
	for group: String in Czas.GROUPS:
		_check(is_equal_approx(Czas.factor(group), 48.0), "grupa %s biegnie 48x szybciej od natury" % group)
	# Biologia: leghorn 280 jaj rocznie, wyleg 21 dni.
	var egg := float(GameData.breed("leghorn").get("egg_seconds", 0.0))
	_check(absf(egg - 365.25 * 86400.0 / 280.0) < 1.0, "leghorn: jajo co 1/280 roku natury")
	_check(absf(Czas.to_real("jaja", egg) / 60.0 - 39.1) < 0.5,
			"przy tempie 48 leghorn znosi co ok. 39 min (%.1f)" % (Czas.to_real("jaja", egg) / 60.0))
	_check(is_equal_approx(Czas.to_real("inkubacja", float(GameData.breed("cemani").get("incubate_seconds", 0.0))), 37800.0),
			"wyleg 21 dni = 10,5 h przy tempie 48")
	# Admin zmienia tempo: historia, mnozniki, grupy osobno.
	var t0 := Time.get_unix_time_from_system()
	Czas.set_history([{"od": t0 - 100.0, "tempo_gry": 96.0, "tempo": {"lis": 0.5}}], false)
	_check(is_equal_approx(Czas.factor("jaja"), 96.0), "tempo 96: jaja 2x szybciej")
	_check(is_equal_approx(Czas.factor("lis"), 48.0), "tempo grupy lis 0,5 x 96 = 48")
	_check(is_equal_approx(Czas.factor("jaja", t0 - 200.0), 48.0), "przed zmiana obowiazywal plik (48)")
	_check(is_equal_approx(Czas.to_real("jaja", egg) * 2.0, Czas.to_real("jaja", egg) * 2.0)
			and is_equal_approx(Czas.to_real("jaja", egg), 365.25 * 86400.0 / 280.0 / 96.0), "czas na zegarku dzieli sie przez tempo")
	var hist := Czas.history_with({"tempo_gry": 24.0, "tempo": _ones()}, t0 + 10.0)
	_check(hist.size() == 2 and is_equal_approx(float(hist[1]["tempo_gry"]), 24.0), "nowy wpis historii na koncu")
	# Symulacja: to samo zegarowe okno przy 2x wiekszym tempie = 2x wiecej jaj.
	Daylight.force = 0
	var fox_snap := _snapshot_event("fox")
	var dis_snap := _snapshot_event("disease")
	_never_event("fox")
	_never_event("disease")
	var wolno := _laying_state(["leghorn", "leghorn"], 100000.0)
	var szybko := _laying_state(["leghorn", "leghorn"], 100000.0)
	for hen: Chicken in wolno.chickens + szybko.chickens:
		hen.vaccinated = true
	Czas.set_history([], false)
	var okno := Czas.to_real("jaja", egg) * 3.0 + 5.0
	var jaja_wolno := int(Simulation.advance(wolno, okno, true)["eggs_laid"])
	Czas.set_history([{"od": 0.0, "tempo_gry": 96.0, "tempo": _ones()}], false)
	var jaja_szybko := int(Simulation.advance(szybko, okno, true)["eggs_laid"])
	_check(jaja_wolno == 6 and jaja_szybko == 12,
			"2x tempo = 2x jaj w tym samym czasie (%d / %d)" % [jaja_wolno, jaja_szybko])
	# Zmiana tempa nie przeskakuje postepu (licznik w czasie natury).
	var hen0: Chicken = wolno.chickens[0]
	var postep := hen0.progress()
	Czas.set_history([{"od": 0.0, "tempo_gry": 5.0, "tempo": _ones()}], false)
	_check(is_equal_approx(hen0.progress(), postep), "zmiana tempa nie rusza postepu jajka")
	# Pasza: 120 g na kure dziennie (natura).
	Czas.set_history([], false)
	var jedzace := _fresh_state(["leghorn"], 100.0)
	# 14.6.0 (PA1): 0,12 kg x mnoznik_zuzycia z czas.json.
	var cz_p: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/czas.json")) as Dictionary)["pasza"]
	var kg_dzien := float(cz_p["kura_dziennie_kg"]) * float(cz_p.get("mnoznik_zuzycia", 1.0))
	_check(is_equal_approx(jedzace.feed_per_day(), kg_dzien), "kura zjada 0,12 kg x mnoznik paszy na dobe natury")
	_check(is_equal_approx(jedzace.feed_per_real_hour(), kg_dzien * 48.0 / 24.0), "przy tempie 48: dobowa porcja x 2 na godzine zegara")
	_restore_event("fox", fox_snap)
	_restore_event("disease", dis_snap)
	# Migracja zapisu 7 -> 8: postep procentowo, sekundy zegara x 48.
	var stary := SaveGame.to_dict(_laying_state(["leghorn"], 50.0))
	stary["version"] = 7
	stary["days"] = 5
	stary.erase("founded_day")
	stary.erase("played_real")
	(stary["chickens"] as Array)[0]["egg"] = 2.0
	stary["incubating"] = [{"breed": "leghorn", "count": 3, "elapsed": 30.0}]
	stary["construction"] = {"coop": [60.0, 300.0]}
	stary["fox_roll_timer"] = 100.0
	var nowy: Dictionary = SaveGame.from_dict(stary)
	_check(not nowy.is_empty(), "zapis v7 wczytuje sie w 13.7.0")
	if not nowy.is_empty():
		var st: FarmState = nowy["state"]
		_check(absf(st.chickens[0].progress() - 0.5) < 0.001, "jajko w polowie zostaje w polowie (%.3f)" % st.chickens[0].progress())
		_check(absf(st.incubating[0].progress() - 0.5) < 0.001, "wyleg w polowie zostaje w polowie")
		_check(is_equal_approx(float(st.construction["coop"][0]), 60.0 * 48.0), "budowa: sekundy zegara x 48")
		_check(is_equal_approx(st.fox_roll_timer, 4800.0), "licznik lisa x 48")
		_check(st.days == 5 and st.founded_day == FarmState.day_index(Time.get_unix_time_from_system()) - 5,
				"licznik dni idzie dalej od 5")
		_check(is_equal_approx(st.played_real, 5.0 * 1800.0), "wiek farmy z dawnych dni (30 min na dzien)")
	# Suwak czy klik - per ferma, zapis.
	Game.new_game()
	_check(Game.use_slider("kupno_ptakow") and not Game.use_slider("sprzedaz_jaj"), "domyslnie: kupno suwak, sprzedaz klik")
	Game.set_slider("kupno_ptakow", false)
	Game.set_slider("sprzedaz_jaj", true)
	var zapis: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(zapis.button_modes.get("kupno_ptakow") == false and zapis.button_modes.get("sprzedaz_jaj") == true,
			"wybor suwak/klik przezywa zapis")
	Game.set_slider("kupno_ptakow", true)
	_check(not Game.state.button_modes.has("kupno_ptakow"), "powrot do domyslnego nie zasmieca zapisu")
	# Tempo admina: zwykly gracz nic nie zmienia, admin dopisuje historie.
	Czas.set_history([], false)
	Game.admin_set_tempo({"tempo_gry": 10.0, "tempo": _ones()})
	_check(Czas.history().is_empty(), "zwykla ferma nie zmienia tempa gry")
	var moj := Cloud.player_id
	Cloud.player_id = Game.ADMIN_CODE
	Game.admin_draft.clear()
	Game.admin_set_tempo({"tempo_gry": 10.0, "tempo": {"lis": 2.0}})
	_check(Czas.history().is_empty() and Game.admin_has_draft(),
			"13.8.1: Zapisz w okienku tempa tylko chowa szkic (nic jeszcze nie dziala)")
	Game.admin_publish()
	_check(is_equal_approx(Czas.factor("jaja"), 10.0) and is_equal_approx(Czas.factor("lis"), 20.0),
			"admin ustawia tempo dla calej gry (10, lis x2) po Wyslij na wszystkie fermy")
	# Odpowiedz serwera wyslana PRZED zapisem nie cofa zmiany admina.
	Game._on_settings_fetched({"historia": []}, true)
	_check(is_equal_approx(Czas.factor("jaja"), 10.0), "13.8.1: stara odpowiedz serwera nie cofa wysylki")
	Game._settings_sent_at = 0.0
	Game.admin_draft.clear()
	Game._save_admin_draft()
	Game._on_settings_fetched({"historia": [{"od": 0.0, "tempo_gry": 3.0, "tempo": _ones()}]}, true)
	_check(is_equal_approx(Czas.factor("jaja"), 3.0), "ferma bierze tempo z serwera")
	Game._on_settings_fetched({}, false)
	_check(is_equal_approx(Czas.factor("jaja"), 3.0), "blad serwera nie zmienia tempa")
	Game._on_settings_fetched({}, true)
	_check(is_equal_approx(Czas.factor("jaja"), 48.0), "brak wiersza ustawien -> tempo z pliku")
	Cloud.player_id = moj
	Daylight.force = 0
	GameData.reload()
	_legacy_time()


## Limit jaj w magazynie. Istnieje po to, zeby gra nie przechodzila sie sama:
## bez niego mozna bylo wrocic po dobie i zastac gore jaj.
func _test_egg_capacity() -> void:
	var storage: Dictionary = GameData.balance().get("buildings", {}).get("storage", {})
	var state := FarmState.new()
	var cap := int(storage.get("egg_capacity", 0))
	_check(cap > 50, "mala szopa ma sensowny limit (%d)" % cap)
	_check(state.egg_capacity() == cap, "limit z balance.json (jest %d)" % state.egg_capacity())

	_check(state.add_egg("leghorn", cap - 50) == cap - 50, "jaja do limitu bez 50 sie mieszcza")
	_check(state.egg_room() == 50, "zostalo miejsca na 50")
	_check(state.add_egg("leghorn", 90) == 50, "z 90 jaj miesci sie tylko 50")
	_check(state.egg_count() == cap, "magazyn pelny, ani jednego wiecej")
	_check(state.add_egg("rhode", 10) == 0, "do pelnego nic juz nie wejdzie")

	# Kazdy poziom magazynu podnosi limit.
	var poprzedni := 200
	var ups: Array = storage.get("upgrades", [])
	for i in ups.size():
		var lim := int(ups[i].get("egg_capacity", 0))
		_check(lim > poprzedni, "magazyn %d miesci wiecej jaj niz poprzedni (%d > %d)"
				% [i + 1, lim, poprzedni])
		poprzedni = lim
	# 13.2 (wlasciciel 27.11): pojemnosc rosnie skokami - 200, 1000, 3000,
	# 10 000 ... 2 000 000 (ok. godzina znoszenia stada z danego etapu).
	var skoki := [200, 1000, 3000, 10000, 25000, 60000, 150000, 350000, 800000, 2000000, 4500000, 10000000]
	var jest: Array = [int(storage.get("egg_capacity", 0))]
	for u: Dictionary in ups:
		jest.append(int(u.get("egg_capacity", 0)))
	_check(jest == skoki, "magazyny: %s" % str(jest))

	# Kura przy pelnym magazynie nie dokłada do niego jaj — i o to chodzi.
	var farm := _fresh_state(["leghorn", "leghorn"], 1000.0)
	farm.chickens.append(Chicken.create_rooster("leghorn"))
	for chicken: Chicken in farm.chickens:
		chicken.vaccinated = true
	farm.add_egg("leghorn", farm.egg_capacity())
	_check(farm.egg_room() == 0, "magazyn zapchany przed testem")
	var wynik := _advance(farm, 3600.0)
	_check(farm.egg_count() == farm.egg_capacity(), "magazyn nie przekracza limitu")
	_check(int(wynik.get("eggs_lost", 0)) > 0,
			"gra liczy jaja, ktore przepadly z braku miejsca (%d)" % int(wynik.get("eggs_lost", 0)))


## Pies w akcji: probuje do skutku, a owczarek czasem zagryza lisa.
## Pies ma pilnowac TAKZE wtedy, gdy gracza nie ma przy grze. Do 12.15
## przy grze w tle lis zabieral caly lup naraz, a pies nie dostawal nawet
## jednego rzutu kostka — czyli w nocy, gdy jest najbardziej potrzebny,
## nie robil nic. Sredni lup z wielu wizyt: bez psa, z kundlem, z owczarkiem.
## Sklep sprzedaje jaja partiami po economy.egg_sale_lot, najstarsze najpierw
## - bez wzgledu na rase, bo to najstarsze gnija najszybciej.
func _test_egg_lots() -> void:
	Game.new_game()
	var s := Game.state
	s.eggs.clear()
	s.egg_ages.clear()
	s.add_egg("cemani", 30)
	s.age_eggs(3600.0, 999999.0)  # cemani: godzina
	s.add_egg("leghorn", 150)
	s.age_eggs(600.0, 999999.0)   # cemani 70 min, leghorn 10 min
	s.add_egg("marans", 20)     # swieze
	var partia := s.oldest_eggs(100)
	_check(int(partia.get("cemani", 0)) == 30, "partia zaczyna od najstarszych (cemani 30)")
	_check(int(partia.get("leghorn", 0)) == 70, "potem kolejne wedlug wieku (leghorn 70)")
	_check(not partia.has("marans"), "swieze jaja zostaja")
	_check(s.egg_count() == 200, "podglad partii niczego nie zabiera")
	var oczekiwane := FarmState.eggs_worth(partia)
	var pieniadze := s.money
	var zarobek := Game.sell_eggs(100)
	_check(is_equal_approx(zarobek, oczekiwane), "sprzedaz daje tyle, ile pokazal przycisk")
	_check(is_equal_approx(s.money, pieniadze + zarobek), "pieniadze doszly")
	_check(s.egg_count() == 100, "zostalo 100 jaj")
	_check(int(s.eggs.get("cemani", 0)) == 0 and int(s.eggs.get("leghorn", 0)) == 80
			and int(s.eggs.get("marans", 0)) == 20, "zeszly dokladnie te z partii")
	Game.sell_eggs(100)
	Game.sell_eggs(100)
	_check(s.egg_count() == 0, "resztka ponizej partii tez sie sprzedaje")
	_check(Game.egg_sale_lot() == int(GameData.balance()["economy"].get("egg_sale_lot", -1)),
			"wielkosc partii z balance.json")

	for para: Array in [[1, "1 jajo"], [2, "2 jaja"], [4, "4 jaja"], [5, "5 jaj"], [12, "12 jaj"],
			[14, "14 jaj"], [22, "22 jaja"], [100, "100 jaj"], [1003, NumberFormat.grouped(1003) + " jaja"]]:
		_check(NumberFormat.eggs(int(para[0])) == String(para[1]),
				"odmiana: %s (jest '%s')" % [para[1], NumberFormat.eggs(int(para[0]))])
	# Cena za kilogram ponizej zlotowki nie moze wyjsc jako "0 zl".
	_check(NumberFormat.small_money(0.9) == "90 gr", "90 groszy to '90 gr'")


func _test_dog_offline() -> void:
	var proby := 300
	var sredni := func(dog: int) -> Array:
		var zabite := 0
		var zagryzione := 0
		for i in proby:
			var hens: Array[String] = []
			for j in 30:
				hens.append("leghorn")
			var state := _fresh_state(hens, 100000.0)
			state.dog_level = dog
			var out := {"fox_took": 0, "died_hunger": 0, "died_disease": 0, "fox_arrived": 0}
			Simulation._fox_arrives(state, out, 1 << 30, true)
			zabite += int(out["fox_took"])
			zagryzione += int(out.get("fox_killed", 0))
			if i == 0:
				_check(state.fox_visit_left <= 0.0 and state.fox_kill_left == 0,
						"po wizycie w tle stan lisa jest wyczyszczony (pies %d)" % dog)
		return [float(zabite) / proby, zagryzione]
	var bez: Array = sredni.call(0)
	var kundel: Array = sredni.call(3)
	var owczarek: Array = sredni.call(4)
	var fox_cfg: Dictionary = GameData.balance()["fox"]
	var oczekiwany := float(fox_cfg.get("kill_share_mean", 55)) / 100.0 * 30.0
	_check(bez[0] > oczekiwany * 0.85,
			"bez psa lis w tle bierze pelny lup (srednio %.1f, oczekiwane %.1f)" % [bez[0], oczekiwany])
	_check(kundel[0] < bez[0] * 0.85,
			"kundel ratuje kury takze w tle (%.1f vs %.1f)" % [kundel[0], bez[0]])
	_check(owczarek[0] < kundel[0],
			"owczarek ratuje wiecej niz kundel (%.1f vs %.1f)" % [owczarek[0], kundel[0]])
	_check(owczarek[0] >= 1.0, "pierwsza kura i tak ginie przy wejsciu lisa")
	_check(int(owczarek[1]) > 0, "owczarek zagryza lisa takze w tle (%d razy)" % int(owczarek[1]))
	_check(int(kundel[1]) == 0, "kundel nigdy nie zabija lisa")


func _test_dog_in_action() -> void:
	var hens: Array[String] = []
	for i in 40:
		hens.append("leghorn")

	# Bez psa lis wybiera cala swoja pule.
	var bez_psa := 0
	for i in 25:
		var a := _fresh_state(hens, 0.0)
		_arm_fox(a)
		bez_psa += _przezyj_wizyte(a)

	# Z kundlem gina tylko te kury, ktore lis zdazy porwac, zanim pies
	# trafi swoja kostka.
	var z_kundlem := 0
	var przegonien := 0
	for i in 25:
		var b := _fresh_state(hens, 0.0)
		b.dog_level = 3
		_arm_fox(b)
		var przed := b.hen_count()
		_przezyj_wizyte(b)
		z_kundlem += przed - b.hen_count()
	_check(z_kundlem < bez_psa, "z kundlem gina mniej kur (%d wobec %d)" % [z_kundlem, bez_psa])

	# Owczarek dziala czesciej i mocniej.
	var z_owczarkiem := 0
	var zagryzien := 0
	for i in 25:
		var c := _fresh_state(hens, 0.0)
		c.dog_level = 4
		_arm_fox(c)
		var przed := c.hen_count()
		var wynik := _advance(c, 1.0)
		zagryzien += int(wynik.get("fox_killed", 0))
		var licznik := 0
		while c.fox_visit_left > 0.0 and licznik < 2000:
			var krok := _advance(c, 1.0)
			zagryzien += int(krok.get("fox_killed", 0))
			licznik += 1
		z_owczarkiem += przed - c.hen_count()
	_check(z_owczarkiem < z_kundlem,
			"z owczarkiem gina jeszcze mniejsze straty (%d wobec %d)" % [z_owczarkiem, z_kundlem])
	_check(zagryzien > 0, "owczarek czasem zagryza lisa (%d na 25 wizyt)" % zagryzien)

	# Zagryziony lis odracza nastepnego piec razy.
	var d := _fresh_state(hens, 0.0)
	d.dog_level = 4
	_arm_fox(d)
	_advance(d, 1.0)
	var bezpiecznik := 0
	while d.fox_visit_left > 0.0 and bezpiecznik < 2000:
		_advance(d, 1.0)
		bezpiecznik += 1
	if d.fox_next_multiplier > 1.0:
		_check(is_equal_approx(d.fox_next_multiplier,
				float(GameData.balance()["fox"].get("killed_return_multiplier", 0.0))),
				"po zagryzieniu odstep rosnie o killed_return_multiplier")
	_disarm_fox()


## Kurnik na maksa. Testy zakupow i cen nie sa o tym, ktora rasa jest
## zamknieta za poziomem kurnika — bez tego kupno cemani w nowej grze
## odpadaloby na bramce i testy mowilyby o czym innym, niz deklaruja.
## Samo bramkowanie ma wlasny test: `_test_breed_gating`.
func _open_all_breeds() -> void:
	Game.state.coop_level = (GameData.balance().get("buildings", {}).get(
			"coop", {}).get("upgrades", []) as Array).size()


## Drozsza rasa wymaga wiekszego kurnika.
func _test_breed_gating() -> void:
	Game.new_game()
	Game.state.money = 1000000.0
	Game.state.coop_level = 0
	_check(Game.breed_allowed("leghorn"), "leghorna kupisz od pierwszego dnia")
	_check(not Game.breed_allowed("cemani"), "cemani nie wstawisz do szopy na 20 sztuk")
	_check(not Game.buy_hen("cemani"), "zakup cemani odpada na bramce")
	_check(Game.buy_hen("leghorn"), "leghorn wchodzi bez przeszkod")

	# Progi rosna razem z cena rasy.
	var poprzedni := 0
	var rasy: Array = GameData.breeds()
	var posortowane: Array = rasy.duplicate()
	posortowane.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("price", 0)) < float(b.get("price", 0)))
	for rasa: Dictionary in posortowane:
		var prog := int(rasa.get("coop_level", 0))
		_check(prog >= poprzedni, "%s nie wymaga mniej niz tansza rasa (%d >= %d)"
				% [rasa.get("id"), prog, poprzedni])
		poprzedni = prog
	_check(poprzedni > 0, "najdrozsza rasa naprawde czegos wymaga (poziom %d)" % poprzedni)

	# Po rozbudowie kurnika rasa sie otwiera.
	_open_all_breeds()
	_check(Game.breed_allowed("cemani"), "pelny kurnik otwiera wszystkie rasy")
	_check(Game.buy_hen("cemani"), "i cemani da sie kupic")

func _test_event_rules() -> void:
	var fox: Dictionary = GameData.balance().get("fox", {})
	var disease: Dictionary = GameData.balance().get("disease", {})
	_check(is_equal_approx(float(fox.get("grace_seconds", 0)) / _scale(), 1800.0), "lis: pol godziny spokoju na start")
	_check(is_equal_approx(float(disease.get("grace_seconds", 0)) / _scale(), 1800.0), "choroba: pol godziny spokoju na start")
	_check(int(fox.get("min_hens", 0)) == 5, "lis: nie rusza stada mniejszego niz piec")
	# Choroba od 12.20: zero szansy do 10 ptakow wynika z krzywej.
	_check(FarmState.disease_rate_per_day(10) == 0.0, "choroba: stado do 10 ptakow bez szans")

	# Licznik czasu gry idzie od zalozenia farmy i to on otwiera furtke.
	var state := _fresh_state(["leghorn"], 100000.0)
	_check(is_zero_approx(state.played_seconds()), "nowa farma ma zerowy licznik czasu")
	_advance(state, 1800.0)
	_check(absf(state.played_seconds() - 1800.0 / _scale()) < 1.0,
			"po pol godziny gry licznik pokazuje pol godziny gry (%.0f s zegara)" % state.played_seconds())

	# Lis: jedna kostka co roll_minutes, w grze i w tle (12.21).
	_check(float(fox.get("roll_seconds", 0.0)) > 0.0, "lis: odstep kostki > 0")
	_check(not fox.has("offline_roll_hours") and not fox.has("offline_chance"),
			"lis: nie ma osobnej kostki dla gry w tle")
	for klucz: String in ["chance", "massacre_chance"]:
		var p := float(fox.get(klucz, -1.0))
		_check(p >= 0.0 and p <= 1.0, "lis: %s miedzy 0 a 1 (%.3f)" % [klucz, p])
	_check(float(fox.get("kill_share_min", 0)) > 0.0
			and float(fox.get("kill_share_max", 0)) >= float(fox.get("kill_share_min", 0))
			and float(fox.get("kill_share_max", 0)) <= 100.0,
			"lis: lup w procentach, 0 < min <= max <= 100")
	_check(float(fox.get("kill_interval_min", 0.0)) > 0.0
			and float(fox.get("kill_interval_max", 0.0)) >= float(fox.get("kill_interval_min", 0.0)),
			"lis: odstep miedzy zabojstwami dodatni, max >= min")
	_check(float(fox.get("killed_return_multiplier", 0.0)) >= 1.0,
			"zagryziony lis nie wraca szybciej niz zwykly")

	# Choroba: liczby od wlasciciela (25.11).
	_check(is_equal_approx(float(disease.get("spread_seconds", 0.0)) / _scale(), 60.0), "choroba: zaraza co minute")
	_check(is_equal_approx(float(disease.get("survive_share_min", -1.0)), 0.0)
			and is_equal_approx(float(disease.get("survive_share_max", 0.0)), 0.3)
			and is_equal_approx(float(disease.get("survive_share_step", 0.0)), 0.1),
			"choroba: przezywa 0-30% chorych, co 10%")
	_check(is_equal_approx(float(disease.get("calm_seconds_min", 0.0)) / _scale(), 3.0 * 3600.0)
			and is_equal_approx(float(disease.get("calm_seconds_max", 0.0)) / _scale(), 12.0 * 3600.0),
			"choroba: 3-12 godzin spokoju")

	# Pomiar na zywo: stado 50 bez szczepien w ciagu doby choruje,
	# a stado 12 rzadko. Bez lisa: jego rzez potrafi wybic stado, zanim
	# choroba zdazy wybuchnac.
	var fox_snapshot := _snapshot_event("fox")
	_never_event("fox")
	var duze := 0
	var male := 0
	for i in 10:
		var stado50 := _herd(50)
		_past_grace(stado50)
		var stado12 := _herd(12)
		_past_grace(stado12)
		for h in 24:
			duze += 1 if int(_advance(stado50, 3600.0 * _scale()).get("outbreak", 0)) > 0 else 0
			male += 1 if int(_advance(stado12, 3600.0 * _scale()).get("outbreak", 0)) > 0 else 0
	_check(duze >= 10, "stado 50: kilka ognisk na dobe (%d w 10 dob)" % duze)
	_check(male < duze, "stado 12 choruje rzadziej niz 50 (%d wobec %d)" % [male, duze])
	_restore_event("fox", fox_snapshot)


func _test_server_diagnosis() -> void:
	var cases := [
		[HTTPRequest.RESULT_SUCCESS, 401, -1, "RLS"],
		[HTTPRequest.RESULT_SUCCESS, 403, -1, "RLS"],
		[HTTPRequest.RESULT_SUCCESS, 404, -1, "saves"],
		[HTTPRequest.RESULT_SUCCESS, 409, -1, "UNIQUE"],
		[HTTPRequest.RESULT_SUCCESS, 500, -1, "500"],
		[HTTPRequest.RESULT_TIMEOUT, 0, -1, "czas oczekiwania"],
		[HTTPRequest.RESULT_SUCCESS, 200, 0, "żadnego wiersza"],
		[HTTPRequest.RESULT_SUCCESS, 200, 1, "1"],
	]
	for case: Array in cases:
		Cloud.last_action = "odczyt"
		Cloud.last_result = int(case[0])
		Cloud.last_http_code = int(case[1])
		Cloud.last_rows = int(case[2])
		var said := Cloud.describe_last()
		_check(said.contains(String(case[3])),
				"kod %d daje podpowiedz o '%s' (jest: %s)" % [int(case[1]), case[3], said])

	Cloud.last_action = "zapis"
	Cloud.last_result = HTTPRequest.RESULT_SUCCESS
	Cloud.last_http_code = 201
	_check(Cloud.describe_last().contains("przeszedł"), "udany zapis melduje sie wprost")

	Cloud.last_action = ""
	_check(not Cloud.describe_last().is_empty(), "przed pierwsza rozmowa tez cos mowimy")


## Pelny kurnik: inkubator ma odmowic, a nie przyjac jaja i zatrzymac pisklę
## w kolejce bez slowa wyjasnienia.
func _test_coop_limit() -> void:
	Game.new_game()
	Game.state.money = 1000000.0
	var capacity := Game.state.coop_capacity()
	while Game.state.coop_occupied() < capacity:
		Game.state.chickens.append(Chicken.create("leghorn"))
	for i in 50:
		Game.state.add_fert("leghorn", [1, 1, 1])
	_check(Game.state.coop_free() == 0, "kurnik zapelniony do ostatniego miejsca")
	_check(not Game.can_incubate("leghorn"), "pelny kurnik blokuje wkladanie jaj")
	_check(Game.incubation_blocked_by_coop("leghorn"), "powodem jest wlasnie brak miejsca")
	_check(not Game.incubate("leghorn"), "proba wylegu konczy sie odmowa")
	_check(Game.state.fert_count("leghorn") == 50, "odmowa nie zjada jaj")

	# Jedno wolne miejsce wystarczy na jedna partie, ale nie na dwie.
	Game.state.chickens.remove_at(0)
	_check(Game.state.coop_free() == 1, "zwolnilo sie jedno miejsce")
	_check(Game.incubate("leghorn"), "na wolne miejsce wyleg rusza")
	_check(Game.state.coop_free() == 0, "partia w inkubatorze rezerwuje to miejsce")
	_check(not Game.can_incubate("leghorn"), "druga partia nie ma juz gdzie wyjsc")

	# Pisklę i tak nie przepada: czeka, az miejsce sie znajdzie.
	var waiting := _fresh_state(["leghorn"], 1000.0)
	waiting.coop_level = 0
	while waiting.coop_occupied() < waiting.coop_capacity():
		waiting.chickens.append(Chicken.create("leghorn"))
	var chick := Chick.create("leghorn")
	chick.grown = chick.total_seconds()
	waiting.chicks.append(chick)
	_advance(waiting, 60.0)
	_check(waiting.chicks.size() == 1, "pisklę czeka na miejsce, nie znika")
	waiting.chickens.remove_at(0)
	_advance(waiting, 2.0)
	_check(waiting.chicks.is_empty(), "po zwolnieniu miejsca pisklę wchodzi do kurnika")
	Game.new_game()


## Kogut: warunek znoszenia, osobny towar w sklepie i migracja starych zapisow.
func _test_roosters() -> void:
	var seconds := float(GameData.breed("leghorn").get("egg_seconds", 0.0))

	# Same kury, bez koguta: przez dziesiec pelnych cykli ani jednego jajka.
	var lonely := _fresh_state(["leghorn", "leghorn"], 10000.0)
	for hen: Chicken in lonely.chickens:
		hen.vaccinated = true
	# 15.0.0 (KW1, wlasciciel 13.12): bez koguta kury znosza jaja NA SPRZEDAZ.
	var lonely_out := _advance(lonely, seconds * 10.0)
	_check(int(lonely_out["eggs_laid"]) > 0 and int(lonely_out.get("fert_laid", 0)) == 0,
			"KW1: bez koguta stado znosi jaja na sprzedaz, bez zaplodnionych")
	var missing := lonely.breeds_without_rooster()
	_check(missing.size() == 1 and missing[0] == "leghorn", "stan wskazuje rase bez koguta")

	# Dokladamy koguta i te same kury zaczynaja niesc.
	lonely.chickens.append(Chicken.create_rooster("leghorn"))
	_check(lonely.has_rooster("leghorn"), "kogut jest w stadzie")
	_check(int(_advance(lonely, seconds)["eggs_laid"]) > 0,
			"z kogutem te same kury dalej niosa")
	_check(lonely.breeds_without_rooster().is_empty(), "nie brakuje juz zadnego koguta")

	# Kogut nie znosi, nawet gdy zostanie sam.
	var only_cocks := FarmState.new()
	only_cocks.feed = 1000.0
	only_cocks.chickens.append(Chicken.create_rooster("leghorn"))
	only_cocks.chickens[0].vaccinated = true
	_check(int(_advance(only_cocks, seconds * 5.0)["eggs_laid"]) == 0,
			"sam kogut nie zniesie jajka")

	# Kogut jednej rasy nie obsluguje kur innej rasy.
	var mixed := _fresh_state(["rhode"], 10000.0)
	mixed.chickens[0].vaccinated = true
	mixed.chickens.append(Chicken.create_rooster("leghorn"))
	var rhode_seconds := float(GameData.breed("rhode").get("egg_seconds", 0.0))
	_check(int(_advance(mixed, rhode_seconds * 4.0).get("fert_laid", 0)) == 0,
			"kogut leghorna nie daje zaplodnionych jaj kurom rhode")

	# Liczenie: kogut jest ptakiem w kurniku, ale nie kura w statystyce.
	var counted := _laying_state(["leghorn", "leghorn"])
	_check(counted.hen_count() == 3, "kurnik liczy koguta razem z kurami")
	_check(counted.laying_hen_count() == 2 and counted.rooster_count() == 1,
			"kury i koguty licza sie osobno")
	_check(counted.hens_of_breed("leghorn", false, true) == 1, "kogut danej rasy policzony")
	_check(int(counted.hens_by_breed().get("leghorn", 0)) == 2,
			"spis stada wedlug ras pomija koguty")

	# Sklep: kupno i sprzedaz koguta, cena taka sama jak za kure.
	Game.new_game()
	Game.state.money = 100000.0
	var cocks_before := Game.state.rooster_count()
	_check(Game.buy_hen("rhode", true), "kogut do kupienia w sklepie")
	_check(Game.state.rooster_count() == cocks_before + 1, "kupiony kogut trafil do stada")
	_check(Game.state.has_rooster("rhode"), "to kogut wlasciwej rasy")
	_check(Game.sell_hen("rhode", true) > 0.0, "koguta da sie sprzedac")
	_check(not Game.state.has_rooster("rhode"), "sprzedany kogut zniknal ze stada")
	Game.new_game()

	# Migracja: zapis sprzed wersji 5 nie znal kogutow, wiec wczytana farma
	# dostaje po jednym na kazda posiadana rase — inaczej stanelaby w miejscu.
	var old_save := {
		"version": 4,
		"money": 10.0,
		"feed": 5.0,
		"chickens": [
			{"breed": "leghorn", "vax": true},
			{"breed": "leghorn", "vax": true},
			{"breed": "cemani", "vax": false},
		],
	}
	var loaded: Dictionary = SaveGame.from_dict(old_save)
	var migrated: FarmState = loaded.get("state")
	_check(migrated != null and migrated.has_rooster("leghorn") and migrated.has_rooster("cemani"),
			"stary zapis dostaje koguta kazdej posiadanej rasy")
	_check(migrated != null and migrated.laying_hen_count() == 3,
			"migracja nie zmienia liczby kur")
	_check(migrated != null and migrated.rooster_count() == 2,
			"migracja dodaje dokladnie jednego koguta na rase")


## Przy pelnym wybiegu wolne miejsca musza krazyc po stadzie. Wczesniej brala
## je zawsze kura z poczatku tablicy i rasy kupione pozniej nie znosily nic:
## pomiar dal 292 jaja leghorna i 0 cemani.
func _test_lay_fairness() -> void:
	var hens: Array[String] = []
	for i in 20:
		hens.append("leghorn")
	hens.append("cemani")
	var state := _laying_state(hens, 100000.0)
	for bird: Chicken in state.chickens:
		bird.vaccinated = true
	# Wybieg zostaje pelny: zbieramy po jednym jajku na szesc sekund.
	for i in 1800:
		_advance(state, 1.0)
		if i % 6 == 0 and not state.eggs_on_ground.is_empty():
			var breed_id: String = state.eggs_on_ground[0]
			state.eggs_on_ground.remove_at(0)
			state.add_egg(breed_id)
	var cemani := int(state.eggs.get("cemani", 0)) + state.eggs_on_ground.count("cemani")
	_check(cemani > 0, "przy pelnym wybiegu cemani tez znosi (zniosla %d)" % cemani)


func _test_offline_eggs() -> void:
	var capacity := int(GameData.balance().get("run", {}).get("max_eggs_on_ground", 30))
	var hens: Array[String] = []
	for i in 10:
		hens.append("leghorn")

	# Na zywo: na wybiegu lezy najwyzej `capacity` jaj, reszta idzie od razu
	# do magazynu. Zadne jajko nie przepada i zadna kura nie czeka.
	# Lisa i choroby wylaczamy: test mierzy ksiegowanie jaj, a nie to, ile kur
	# zjadl lis. Przy lupie 30-90% stada roznica miedzy przebiegami siegala
	# 30% i test potrafil zaswiecic sie na czerwono bez zadnego bledu w kodzie.
	_never_event("fox")
	_never_event("disease")
	var live := _laying_state(hens, 100000.0)
	for bird: Chicken in live.chickens:
		bird.vaccinated = true
	var live_result := _advance(live, 3.0 * 3600.0)
	_check(live.eggs_on_ground.size() <= capacity, "na zywo wybieg nie przekracza limitu")
	_check(live.egg_count() > 0, "na zywo nadmiar trafia do magazynu")
	# Ksiegowanie musi sie zgadzac z uwzglednieniem jaj, ktore przelezaly
	# swoje szesc godzin i sie zepsuly.
	_check(live.egg_count() + live.eggs_on_ground.size() + int(live_result.get("eggs_spoiled", 0))
			== int(live_result["eggs_laid"]),
			"na zywo nic nie ginie bez sladu: wybieg + magazyn + zepsute = cala produkcja")

	# Offline: te same kury przez ten sam czas odkladaja tyle samo, tylko
	# wszystko od razu w magazynie.
	var away := _laying_state(hens, 100000.0)
	for bird: Chicken in away.chickens:
		bird.vaccinated = true
	var away_result := _advance(away, 3.0 * 3600.0, true)
	_check(away.eggs_on_ground.is_empty(), "offline nic nie laduje na wybiegu")
	_check(away.egg_count() > capacity, "offline magazyn zbiera wiecej, niz miesci wybieg")
	_check(int(away_result["eggs_laid"]) == away.egg_count() + int(away_result.get("eggs_spoiled", 0)),
			"licznik zgadza sie z magazynem po odjeciu zepsutych")
	# Offline wychodzi nawet odrobine lepiej, bo `offline_max_share` ogranicza
	# straty od lisa do polowy stada. Chodzi o to, zeby nieobecnosc niczego
	# nie marnowala — nie o to, zeby wyszlo co do jajka tyle samo.
	_check(float(away_result["eggs_laid"]) >= float(live_result["eggs_laid"]) * 0.99,
			"nieobecnosc nie marnuje nocnej produkcji (%d wobec %d)" % [
				int(away_result["eggs_laid"]), int(live_result["eggs_laid"])])
	_check(int(away.eggs.get("leghorn", 0)) == away.egg_count(), "jaja zapisane pod wlasciwa rasa")
	_reload_data()
	Game.new_game()


## Rozliczanie czasu miedzy klatkami. Zminimalizowana przegladarka na telefonie
## zamraza strone calkiem, wiec po powrocie przychodzi jedna klatka z wielka
## dziura — i ta dziura musi sie policzyc jak czas offline, a nie wyladowac
## w koszu.
func _test_time_gap() -> void:
	var capacity := int(GameData.balance().get("run", {}).get("max_eggs_on_ground", 30))

	# Zwykla klatka: jaja ladu ja na wybiegu, bo gracz patrzy.
	Game.new_game()
	Game.state.feed = 100000.0
	var egg_seconds := float(GameData.breed("leghorn").get("egg_seconds", 4.0))
	for i in 10:
		# Kury tuz przed zniesieniem, zeby jedna krotka klatka wystarczyla.
		Game.state.chickens.append(Chicken.create("leghorn", egg_seconds - 1.0))
	_check(not Game.apply_gap(5.0, true), "krotka przerwa idzie zwykla sciezka")
	_check(Game.state.eggs_on_ground.size() > 0, "przy graczu jaja ladu ja na wybiegu")
	_check(Game.state.eggs_on_ground.size() <= capacity,
			"przy graczu wybieg nie przekracza limitu")

	# Dziura dluzsza niz krok na zywo: liczymy ja jak czas offline.
	Game.new_game()
	Game.state.feed = 100000.0
	for i in 10:
		Game.state.chickens.append(Chicken.create("leghorn"))
	_check(Game.apply_gap(3.0 * 3600.0, true), "dluga dziura idzie sciezka offline")
	_check(Game.state.egg_count() > capacity, "po dlugiej dziurze magazyn ma wiecej, niz miesci wybieg")
	_check(Game.state.eggs_on_ground.is_empty(), "po dlugiej dziurze nic nie lezy na wybiegu")

	# Okno nieaktywne: czas zbiera sie i rozlicza dopiero po powrocie.
	Game.new_game()
	Game.state.feed = 100000.0
	for i in 10:
		Game.state.chickens.append(Chicken.create("leghorn"))
	var feed_before := Game.state.feed
	_check(not Game.apply_gap(3.0 * 3600.0, false), "przy nieaktywnym oknie nic sie nie rozlicza od razu")
	_check(is_equal_approx(Game.state.feed, feed_before), "czas czeka, pasza stoi")
	_check(Game.apply_gap(1.0, true), "po powrocie uzbierany czas rozlicza sie naraz")
	_check(Game.state.feed < feed_before, "pasza zeszla za caly czas nieobecnosci")
	_check(Game.state.egg_count() > 0, "jaja z nieobecnosci czekaja w magazynie")

	# NOC W TLE. Wpadka z 24 listopada: karta stala otwarta przez noc, okno
	# nieaktywne. Gospodarstwo nic nie liczylo, ale autozapis co osiem sekund
	# wbijal swiezy stempel czasu. Po wyczyszczeniu ciasteczek i wczytaniu
	# farmy gra widziala "od zapisu minela chwila" i cala noc przepadala.
	# Serwer potwierdzil: miedzy 19:56 a 7:04 nie przyszedl zaden zapis.
	# Zapis musi niesc NIEROZLICZONY czas, a nie moment zapisania pliku.
	Game.new_game()
	Game.state.feed = 100000.0
	for i in 10:
		Game.state.chickens.append(Chicken.create("leghorn"))
	# Bez lisa: od 12.21 w tle przychodzi co godzine i potrafi wybic stado,
	# a ten test mierzy samo rozliczenie czasu.
	var lis_noc := _snapshot_event("fox")
	_never_event("fox")
	# 13.6.0: zaraza tez wylaczona - losowo wybijala cale stado w tej
	# nocy i test raz na kilka biegow padal (sprawdzone 6 biegami).
	var zaraza_noc := _snapshot_event("disease")
	_never_event("disease")
	var noc := 8.0 * 3600.0
	Game.apply_gap(noc, false)
	var jaja_przed := Game.state.egg_count()
	var sciezka := "user://test_noc.json"
	_check(SaveGame.save_state(Game.state, sciezka, Game._away_seconds),
			"zapis w czasie nieaktywnego okna sie udaje")
	var nocny := SaveGame.load_state(sciezka)
	_check(not nocny.is_empty(), "nocny zapis sie wczytuje")
	# Tolerancja, bo miedzy zapisem a odczytem uplywa ulamek sekundy.
	_check(absf(float(nocny["elapsed"]) - noc) < 30.0,
			"zapis niesie cala noc do rozliczenia (%.0f s zamiast %.0f)"
					% [float(nocny["elapsed"]), noc])
	Game.apply_loaded_for_test(nocny)
	_check(Game.state.egg_count() > jaja_przed,
			"po wczytaniu noc zostaje rozliczona, a nie wyrzucona")
	_restore_event("fox", lis_noc)
	_restore_event("disease", zaraza_noc)
	_check(is_zero_approx(Game._away_seconds), "dlug czasu zostal spłacony przy wczytaniu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sciezka))

	# A zwykly zapis, bez zaleglosci, ma miec stempel z teraz.
	Game.new_game()
	var zwykly := SaveGame.from_dict(SaveGame.to_dict(Game.state))
	_check(float(zwykly["elapsed"]) < 2.0, "zapis bez zaleglosci nie wymysla czasu")

	# Farma zalozona ZANIM gracz cokolwiek wybral nie moze isc na serwer.
	# Po wyczyszczeniu ciasteczek gra zaklada taka farme od razu, a gracz
	# dopiero potem przepisuje kod swojej. Wysylka w tym oknie zasmieca baze.
	Game.new_game()
	Game._cloud_synced = true
	Game.state.intro_seen = false
	_check(not Game.may_push_to_cloud(),
			"niepotwierdzona farma startowa nie leci na serwer")
	Game.state.intro_seen = true
	_check(Game.may_push_to_cloud(),
			"po potwierdzeniu ta sama farma juz sie wysyla")

	# Czas plynie tak samo, gdy gracz patrzy i gdy go nie ma. Dawny dzielnik 60
	# dla nieobecnosci zostal usuniety na zyczenie wlasciciela.
	_check(not GameData.balance().get("offline", {}).has("speed_divider"),
			"dzielnika czasu poza gra juz nie ma")
	var scale := _scale()
	_check(scale > 0.0 and scale < 1.0, "czas gry plynie wolniej od zegara sciennego")
	_never_event("fox")
	_never_event("disease")
	var away_state := _laying_state(["leghorn"], 1000000.0)
	var live_state := _laying_state(["leghorn"], 1000000.0)
	for bird: Chicken in away_state.chickens + live_state.chickens:
		bird.vaccinated = true
	var window := 2.0 * 3600.0 * scale
	var away_result := _advance(away_state, window, true)
	var live_result := _advance(live_state, window)
	_check(int(away_result["eggs_laid"]) == int(live_result["eggs_laid"]),
			"ten sam czas daje tyle samo jaj poza gra co przy graczu (%d i %d)" % [
				int(away_result["eggs_laid"]), int(live_result["eggs_laid"])])
	_reload_data()
	Game.new_game()


## Rozbudowa kurnika, magazynu i obrony przed lisem.
func _test_buildings() -> void:
	Game.new_game()
	Game.state.money = 1000000.0

	# Kurnik ma pojemnosc, ktorej nie da sie przekroczyc.
	var capacity := Game.state.coop_capacity()
	_check(capacity > 0, "kurnik ma pojemnosc")
	_check(Game.state.coop_occupied() == Game.state.hen_count(), "zajete miejsca to stado")
	Game.state.chickens.clear()
	for i in capacity:
		Game.state.chickens.append(Chicken.create("leghorn"))
	_check(not Game.state.coop_has_room(), "pelny kurnik nie ma miejsca")
	_check(not Game.buy_hen("leghorn"), "do pelnego kurnika nie kupisz kury")

	# Przy pelnym kurniku inkubator odmawia — od wersji 10.1, zeby gracz nie
	# wkladal jaj, ktore i tak nie maja dokad sie wykluc.
	Game.state.eggs = {"leghorn": Game.eggs_per_chick()}
	_check(not Game.can_incubate("leghorn"), "pelny kurnik blokuje wkladanie jaj")
	var waiting := Chick.create("leghorn")
	waiting.grown = waiting.total_seconds()
	Game.state.chicks.append(waiting)
	_advance(Game.state, 5.0)
	_check(Game.state.chicks.size() == 1, "pisklę czeka, gdy kurnik jest pelny")
	_check(Game.state.hen_count() == capacity, "stado nie przekracza pojemnosci")
	Game.state.chickens.resize(capacity - 1)
	_advance(Game.state, 2.0)
	_check(Game.state.chicks.is_empty(), "po zwolnieniu miejsca pisklę dolacza do stada")
	_check(Game.state.hen_count() == capacity, "zwolnione miejsce zajmuje odchowana kura")

	var before := Game.state.coop_capacity()
	_check(Game.upgrade_building("coop"), "rozbudowa kurnika udaje sie przy pelnej kasie")
	_finish_build(Game.state, "coop")
	_check(Game.state.coop_capacity() > before, "po rozbudowie miejsc jest wiecej")

	# Magazyn: cena paszy zostaje ta sama (znizka zalezy od opakowania).
	var pack := Game.state.feed_pack()
	var per_kg := float(pack["price"]) / float(pack["size"])
	Game.state.feed = 0.0
	Game.state.eggs.clear()
	Game.state.egg_ages.clear()
	_check(Game.upgrade_building("storage"), "rozbudowa magazynu udaje sie (pusty)")
	_finish_build(Game.state, "storage")
	var better := Game.state.feed_pack()
	_check(float(better["size"]) == float(pack["size"]), "ten sam worek")
	_check(is_equal_approx(float(better["price"]) / float(better["size"]), per_kg), "kilogram paszy bez zmian")
	var feed_before := Game.state.feed
	_check(Game.buy_feed(), "zakup paszy dziala po rozbudowie")
	_check(is_equal_approx(Game.state.feed, feed_before + float(better["size"])),
			"do magazynu trafia worek w nowym rozmiarze")

	# Obrona przed lisem.
	_check(is_equal_approx(Game.state.fox_block_chance(), 0.0), "na starcie brak obrony")
	_check(Game.upgrade_building("guard") and Game.state.is_building("guard"),
			"14.0: rozbudowa plotu rusza (plot sie buduje)")
	Game.state.construction.erase("guard")
	Game.state.set_building_level("guard", 1)
	var plot_upgrades: Array = GameData.balance().get("buildings", {}).get("guard", {}).get("upgrades", [])
	_check(is_equal_approx(Game.state.fox_block_chance(),
			float(plot_upgrades[0].get("block_chance", -1.0))),
			"pierwszy plot zawraca lisa z szansa z balance.json")
	# Ceny i szanse mozna stroic w balance.json. Pilnujemy tylko, zeby
	# kazdy kolejny plot byl drozszy i lepszy od poprzedniego.
	_check(plot_upgrades.size() == 9 and ((load("res://scenes/farm/farm.gd") as GDScript).get_script_constant_map()["FENCES"] as Array).size() == 10,
			"14.0: 10 poziomow plotu (start + 9 rozbudow) i 10 grafik")
	for i in plot_upgrades.size():
		var cena := float(plot_upgrades[i].get("price", 0))
		var szansa := float(plot_upgrades[i].get("block_chance", -1.0))
		_check(cena > 0.0, "plot %d cos kosztuje" % (i + 1))
		_check(szansa > 0.0 and szansa <= 1.0, "plot %d: szansa miedzy 0 a 1" % (i + 1))
		if i > 0:
			_check(cena > float(plot_upgrades[i - 1].get("price", 0)),
					"plot %d drozszy od poprzedniego" % (i + 1))
			_check(szansa >= float(plot_upgrades[i - 1].get("block_chance", 0.0)),
					"plot %d nie gorszy od poprzedniego" % (i + 1))

	# Bez pieniedzy nie ma rozbudowy.
	Game.state.money = 0.0
	_check(not Game.upgrade_building("coop"), "bez pieniedzy kurnika nie rozbudujesz")

	# Poziomy przezywaja zapis.
	Game.state.money = 500.0
	SaveGame.save_state(Game.state)
	var loaded := SaveGame.load_state()
	_check(not loaded.is_empty(), "zapis z budynkami sie wczytuje")
	var back: FarmState = loaded["state"]
	_check(back.coop_level == Game.state.coop_level
			and back.storage_level == Game.state.storage_level
			and back.guard_level == Game.state.guard_level, "poziomy budynkow przezywaja zapis")
	_check(back.coop_capacity() == Game.state.coop_capacity(), "pojemnosc po odczycie sie zgadza")
	SaveGame.clear()
	Game.new_game()


## Dowozenie nowych wersji do otwartych kart. Logika decyzji jest czysta,
## wiec da sie ja sprawdzic bez przegladarki. Samo przeladowanie strony
## sprawdza test w prawdziwym Chrome (opisany w PROJECT_STATE.md).
func _test_updater() -> void:
	_check(Updater.parse_version('{"version": "12.14"}') == "12.14", "odczyt version.json")
	_check(Updater.parse_version('{"version": " 12.14 "}') == "12.14", "spacje wokol numeru nie szkodza")
	_check(Updater.parse_version("<html>404</html>") == "", "strona bledu to nie wersja")
	_check(Updater.parse_version('{"inne": 1}') == "", "plik bez pola version to nie wersja")

	_check(Updater.decide("12.14", "12.14", {}) == "none", "ta sama wersja - nic nie robimy")
	_check(Updater.decide("", "12.14", {}) == "none", "brak odpowiedzi - nic nie robimy")
	_check(Updater.decide("12.15", "12.14", {}) == "reload", "nowa wersja - przeladowanie")
	_check(Updater.decide("12.15", "12.14", {"to": "12.15", "attempts": 1}) == "reload",
			"pierwsza nieudana proba - jeszcze raz")
	_check(Updater.decide("12.15", "12.14", {"to": "12.15", "attempts": 2}) == "stuck",
			"druga nieudana proba - koniec przeladowan, prosba o reczne odswiezenie")
	_check(Updater.decide("12.16", "12.14", {"to": "12.15", "attempts": 5}) == "reload",
			"jeszcze nowsza wersja zaczyna liczenie prob od nowa")

	# Po automatycznym przeladowaniu gra nie pyta o kod.
	var bylo := Updater.just_updated
	Updater.just_updated = true
	_check(not Game.should_show_intro(), "po aktualizacji ekran powitalny nie wyskakuje")
	Updater.just_updated = false
	var byl_nowy := Game.is_new_player
	Game.is_new_player = true
	_check(Game.should_show_intro(), "przy wejsciu na nowym urzadzeniu ekran powitalny jest")
	Game.is_new_player = byl_nowy
	Updater.just_updated = bylo

	# Znacznik: udana aktualizacja go kasuje, nieudana zostawia do liczenia prob.
	var teraz := Time.get_unix_time_from_system()
	Updater._write_flag({"to": GameData.VERSION, "attempts": 1, "at": teraz})
	_check(Updater._consume_flag(), "swiezy znacznik z nasza wersja = wlasnie zaktualizowano")
	_check(Updater._read_flag().is_empty(), "udana aktualizacja kasuje znacznik")
	Updater._write_flag({"to": GameData.VERSION, "attempts": 1, "at": teraz - 3600.0})
	_check(not Updater._consume_flag(), "stary znacznik nie udaje swiezej aktualizacji")
	Updater._write_flag({"to": "99.0", "attempts": 1, "at": teraz})
	_check(not Updater._consume_flag(), "nie doszlismy do wersji 99.0 - to nie aktualizacja")
	_check(int(Updater._read_flag().get("attempts", 0)) == 1,
			"nieudana proba zostaje zapamietana")
	Updater._clear_flag()


## PODRECZNIK_GRACZA.txt (do 13.7.0 INSTRUKCJA.txt) sklada sie z prawdziwych
## danych gry (tools/gen_podrecznik.py).
## Ten test pilnuje, zeby ktos nie zmienil balansu i nie zapomnial przegenerowac
## instrukcji — inaczej gracz dostaje ceny i pojemnosci sprzed kilku wersji.
##
## Nie sprawdzamy calego tekstu, tylko liczby, ktore gracz naprawde czyta:
## ceny i nazwy wszystkich ras, cel gry, pojemnosci kurnika i limity jaj.
func _test_podrecznik_aktualny() -> void:
	var sciezka := "res://PODRECZNIK_GRACZA.txt"
	if not FileAccess.file_exists(sciezka):
		_check(false, "PODRECZNIK_GRACZA.txt lezy w projekcie")
		return
	var tekst := FileAccess.get_file_as_string(sciezka)
	_check(tekst.length() > 4000, "instrukcja nie jest pusta (%d znakow)" % tekst.length())

	_check(tekst.contains("gra w wersji " + GameData.VERSION),
			"instrukcja podaje biezaca wersje gry (%s)" % GameData.VERSION)

	for breed: Dictionary in GameData.breeds():
		var nazwa := tr(String(breed.get("name", "")))
		_check(tekst.contains(nazwa), "instrukcja wymienia rase '%s'" % nazwa)
		_check(tekst.contains(_zl(float(breed.get("price", 0)))),
				"instrukcja zna cene rasy '%s' (%s)"
						% [nazwa, _zl(float(breed.get("price", 0)))])

	var bal := GameData.balance()
	_check(tekst.contains(_zl(float(bal["win"]["money"]))),
			"instrukcja podaje aktualny cel gry")
	_check(tekst.contains(_gr(float(bal["fox"]["scare_taps"]))),
			"instrukcja podaje aktualna liczbe trafien w lisa")
	for upgrade: Dictionary in bal["buildings"]["coop"]["upgrades"]:
		_check(tekst.contains(_gr(float(upgrade["capacity"]))),
				"instrukcja zna pojemnosc kurnika %d" % int(upgrade["capacity"]))
	for upgrade: Dictionary in bal["buildings"]["storage"]["upgrades"]:
		_check(tekst.contains(_gr(float(upgrade["egg_capacity"]))),
				"instrukcja zna limit jaj %d" % int(upgrade["egg_capacity"]))


## Tysiace oddzielone spacja — dokladnie tak, jak sklada je generator.
func _gr(value: float) -> String:
	var text := str(int(round(value)))
	var out := ""
	var count := 0
	for i in range(text.length() - 1, -1, -1):
		out = text[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = " " + out
	return out


func _zl(value: float) -> String:
	return _gr(value) + " zl"


## Teksty: kazdy klucz uzywany przez UI musi miec tlumaczenie, a zadne pole
## nie moze wciagnac sasiednich wierszy.
##
## Ten test powstal po konkretnej wpadce: w opisie rasy uzylem polskiego
## cudzyslowu otwierajacego, ale zamykajacego juz ASCII ("). W pliku CSV
## taki znak konczy pole, wiec cztery kolejne klucze wsiakly w tekst
## o Ayam Cemani i wyswietlily sie graczowi jako gole nazwy.
func _test_strings() -> void:
	var keys: Array[String] = [
		"UNLOCK_TITLE", "UNLOCK_PRICE", "UNLOCK_EGG", "UNLOCK_EGG_HATCH", "UNLOCK_CLOSE",
		"WIN_TITLE", "WIN_MONEY", "WIN_COLLECTION", "WIN_CONTINUE",
		"PANEL_SELL_HEN", "PANEL_CULL_HEN", "PANEL_BUY_HEN",
		"PANEL_UPGRADE_NEXT", "PANEL_UPGRADE_SLIDE", "PANEL_GUARD_NEXT", "PANEL_DOG_NEXT",
		"UPG_COOP_EFFECT", "UPG_STORAGE_EFFECT", "UPG_INCUBATOR_EFFECT",
		"PANEL_COOP_SPACE", "PANEL_FOX_GUARD", "PANEL_LOCKED_PRICE",
		"HINT_FOX_HERE", "HINT_FOX_SCARED", "HINT_COOP_FULL",
	]
	for breed: Dictionary in GameData.breeds():
		keys.append(String(breed.get("name", "")))
		keys.append(String(breed.get("desc", "")))
		keys.append(String(breed.get("lore", "")))
		keys.append(String(breed.get("rarity", "")))
		# 12.20: trzy ciekawostki i malowany portret do okienka nowej rasy.
		var facts: Array = breed.get("facts", [])
		_check(facts.size() == 3, "rasa %s ma trzy ciekawostki" % breed.get("id", ""))
		for fact: Variant in facts:
			keys.append(String(fact))
		var portrait := String(breed.get("portrait", ""))
		_check(portrait.begins_with("res://assets/portraits/") and ResourceLoader.exists(portrait),
				"rasa %s ma malowany portret (%s)" % [breed.get("id", ""), portrait])
	for key: String in ["UNLOCK_CONGRATS", "UNLOCK_FACTS", "GAMEOVER_TITLE", "GAMEOVER_BODY",
			"GAMEOVER_DETAIL", "GAMEOVER_RESTART", "HINT_OUTBREAK_OVER", "HINT_FOX_MASSACRE",
			"PANEL_DISEASE", "PANEL_DISEASE_ON", "PANEL_DISEASE_RISK",
			"REPORT_TITLE", "REPORT_AWAY", "REPORT_EGGS", "REPORT_EGGS_LOST", "REPORT_FOX_VISITS",
			"REPORT_FOX_TOOK", "REPORT_OUTBREAKS", "REPORT_FLOCK", "REPORT_QUIET", "LOG_FOX",
			"LOG_FOX_BLOCKED", "LOG_OUTBREAK", "LOG_OUTBREAK_OVER", "LOG_STORAGE_FULL",
			"LOG_NO_FEED", "LOG_BUILT", "ACH_TITLE", "ACH_COUNT", "ACH_CLOSE", "UNLOCK_CARD_CLOSE",
			"PANEL_MISSING_SHORT"]:
		keys.append(key)
	# FERMA, nie FARMA (wlasciciel 25.11): zaden tekst w grze nie mowi "farma".
	var farma := 0
	var csv := FileAccess.get_file_as_string("res://data/strings.csv")
	for line: String in csv.split("\n"):
		var value := line.substr(line.find(",") + 1).to_lower() if line.contains(",") else ""
		for form: String in ["farma", "farmy", "farmę", "farmie", "farmą", "farmach"]:
			if value.contains(form):
				farma += 1
	_check(farma == 0, "w tekstach gry nie ma slowa 'farma' (%d)" % farma)
	# 14.0: zdublowany klucz po cichu nadpisuje wczesniejszy tekst.
	var seen := {}
	var dupes: Array[String] = []
	for line: String in csv.split("\n"):
		var k := line.get_slice(",", 0).strip_edges()
		if k.is_empty() or not k == k.to_upper() or k.contains(" ") or k.contains("\""):
			continue
		if seen.has(k):
			dupes.append(k)
		seen[k] = true
	_check(dupes.is_empty(), "klucze w strings.csv sa unikalne %s" % [dupes])

	for key: String in keys:
		var text := tr(key)
		_check(text != key, "klucz '%s' ma tlumaczenie" % key)
		_check(not text.contains("\n"), "tekst '%s' nie wciagnal sasiednich wierszy" % key)
		# Wciagniety wiersz zostawia w tekscie wzorzec KLUCZ, — tego nie moze byc.
		_check(not text.contains("_LORE,") and not text.contains("_NAME,")
				and not text.contains("UNLOCK_") and not text.contains("PANEL_"),
				"tekst '%s' nie zawiera golego klucza" % key)

	# Historie ras maja byc czyms wiecej niz jednym zdaniem.
	for breed: Dictionary in GameData.breeds():
		var lore := tr(String(breed.get("lore", "")))
		_check(lore.length() > 120, "historia rasy '%s' jest napisana" % breed.get("id", ""))


## Kod farmy: szesc cyfr, plus stare kody literowo-cyfrowe dla tych, ktorzy
## zalozyli farme przed wersja 8.1.
func _test_farm_code() -> void:
	_check(Cloud.normalize_code("482913") == "482913", "szesc cyfr przechodzi bez zmian")
	_check(Cloud.normalize_code(" 482 913 ") == "482913", "spacje nie przeszkadzaja")
	_check(Cloud.normalize_code("482-913") == "482913", "myslnik nie przeszkadza")
	_check(Cloud.normalize_code("48291") == "", "piec cyfr to za malo")
	_check(Cloud.normalize_code("4829134") == "", "siedem cyfr to za duzo")
	_check(Cloud.normalize_code("") == "", "pusty kod odrzucony")
	_check(Cloud.normalize_code("abcdef") == "", "same litery to nie kod")

	# Wlasny kod gracza musi byc w nowym formacie i przechodzic walidacje.
	_check(Cloud.is_short_code(Cloud.player_id),
			"wlasny kod farmy ma szesc cyfr (jest '%s')" % Cloud.player_id)
	_check(Cloud.normalize_code(Cloud.player_id) == Cloud.player_id, "wlasny kod przechodzi walidacje")
	_check(int(Cloud.player_id) >= Cloud.CODE_MIN, "kod nie zaczyna sie od zera")
	_check(int(Cloud.player_id) <= Cloud.CODE_MAX, "kod miesci sie w zakresie")

	# Stare kody nadal przyjmujemy, zeby nikt nie stracil farmy.
	_check(Cloud.normalize_code("7K73-ABGC-63CK") == "7K73-ABGC-63CK", "stary kod wciaz dziala")
	_check(Cloud.normalize_code("7k73abgc63ck") == "7K73-ABGC-63CK", "stary kod bez myslnikow")
	_check(Cloud.normalize_code("7K73-ABGC") == "", "ucięty stary kod odrzucony")
	_check(not Cloud.is_short_code("7K73-ABGC-63CK"), "stary kod nie udaje nowego")


## 12.18: z jaj wykluwaja sie kurki i kogutki mniej wiecej po polowie
## (incubator.rooster_share), plec przezywa zapis, a podrosniety kogutek
## jest kogutem. Do 12.17 wykluwaly sie same kury.
func _test_hatch_sex() -> void:
	var inc: Dictionary = GameData.balance()["incubator"]
	var stary := float(inc.get("rooster_share", 0.5))
	var koguty := 0
	for i in 600:
		if Chick.roll_rooster():
			koguty += 1
	_check(koguty > 230 and koguty < 370,
			"z 600 piskląt mniej wiecej polowa to kogutki (%d)" % koguty)
	inc["rooster_share"] = 0.0
	var zero := 0
	for i in 200:
		zero += 1 if Chick.roll_rooster() else 0
	_check(zero == 0, "rooster_share 0 = same kurki")
	inc["rooster_share"] = 1.0
	var state := _fresh_state(["leghorn"])
	state.incubating.append(EggBatch.create("leghorn", 1))
	_advance(state, float(GameData.breed("leghorn")["incubate_seconds"]) + 1.0)
	_check(state.chicks.size() == 1 and state.chicks[0].rooster, "przy 1.0 wykluwa sie kogutek")
	var zapis := SaveGame.to_dict(state)
	var wczytany: FarmState = SaveGame.from_dict(zapis)["state"]
	_check(wczytany.chicks.size() == 1 and wczytany.chicks[0].rooster,
			"plec pisklecia przezywa zapis")
	var koguty_przed := state.rooster_count()
	_advance(state, float(GameData.breed("leghorn")["grow_seconds"]) + 1.0)
	_check(state.rooster_count() == koguty_przed + 1, "z kogutka wyrasta kogut")
	# Stare zapisy (bez pola "rooster") - pisklę jest kurka.
	var stary_zapis := zapis.duplicate(true)
	for entry: Dictionary in stary_zapis["chicks"]:
		entry.erase("rooster")
	var ze_starego: FarmState = SaveGame.from_dict(stary_zapis)["state"]
	_check(ze_starego.chicks.size() == 1 and not ze_starego.chicks[0].rooster,
			"pisklę ze starego zapisu jest kurka")
	inc["rooster_share"] = stary


## 12.18: lis najpierw czai sie w krzakach i idzie pod plot. Dopiero tam
## plot losuje. Przy grze w tle tej fazy nie ma.
## 12.21 (wlasciciel 25.11): lis ma te sama kostke co godzine w grze i w tle;
## w tle wizyta dzieje sie od razu i lis znika (nie czeka na gracza);
## po przerwie dluzszej niz 3 h gra sklada KRONIKE FERMY z dziennikiem.
func _test_away_fox_and_report() -> void:
	var fox: Dictionary = GameData.balance()["fox"]
	var dis_backup := _snapshot_event("disease")
	_never_event("disease")
	_check(is_equal_approx(float(fox.get("roll_seconds", 0.0)) / _scale(), 3600.0), "lis: kostka co godzine")
	var scale := _scale()

	# Noc 8 h w tle przy pewnej kostce: lis przychodzi co godzine, nie raz.
	var night := _herd(60)
	_arm_fox(night)
	night.fox_roll_timer = 0.0
	night.dog_level = 1
	fox["kill_share_min"] = 1.0
	fox["kill_share_max"] = 1.0
	var res := _advance(night, 8.0 * 3600.0 * scale, true)
	var wizyty := 0
	for entry: Dictionary in res["log"]:
		if entry["kind"] == "fox" or entry["kind"] == "fox_blocked":
			wizyty += 1
	_check(wizyty >= 7 and wizyty <= 9, "w tle lis co godzine: %d wizyt w 8 h" % wizyty)
	_check(night.fox_visit_left <= 0.0 and night.fox_lurk_left <= 0.0,
			"po nadrobieniu lis nie czeka na wybiegu")
	# Kolejnosc i czasy w dzienniku rosna.
	var rosnie := true
	var last := -1.0
	for entry: Dictionary in res["log"]:
		rosnie = rosnie and float(entry["t"]) >= last
		last = float(entry["t"])
	_check(rosnie and last <= 8.0 * 3600.0 + 1.0, "dziennik po kolei, w granicach przerwy")

	# Powrot do gry: licznik kostki NIE jest przeterminowany - lis nie wita
	# gracza w pierwszej sekundzie.
	_check(night.fox_roll_timer < 3600.0, "po nocy kostka lisa nie jest zalegla (%.0f s)" % night.fox_roll_timer)
	var witaj := _advance(night, 5.0 * scale)
	_check(int(witaj["fox_lurking"]) + int(witaj["fox_arrived"]) == 0 or night.fox_roll_timer < 10.0,
			"pierwsze sekundy po powrocie bez zaleglego lisa")
	_disarm_fox()

	# Kronika: tekst z godzinami zegarka i podsumowaniem.
	Game.new_game()
	var fake := {"eggs_laid": 1234, "eggs_lost": 50, "eggs_spoiled": 0, "hatched": 2, "grown_up": 1,
		"fox_blocked": 1, "fox_took": 6, "died_disease": 3, "died_hunger": 0, "got_sick": 4,
		"out_of_feed": false, "built": ["storage"], "outbreaks": 1,
		"log": [{"t": 60.0, "kind": "fox_blocked"},
			{"t": 3700.0, "kind": "fox", "taken": 6, "massacre": false, "dog": "chased"},
			{"t": 7200.0, "kind": "outbreak", "target": 4},
			{"t": 9000.0, "kind": "outbreak_over", "dead": 3},
			{"t": 9100.0, "kind": "storage_full"},
			{"t": 9200.0, "kind": "built", "id": "storage", "level": 1}]}
	var report := Game.build_away_report(fake, 4.0 * 3600.0, 10)
	_check(int(report["fox_in"]) == 1 and int(report["fox_blocked"]) == 1 and int(report["fox_took"]) == 6,
			"kronika liczy wizyty lisa")
	var lines: Array = report["log"]
	_check(lines.size() == 6, "kronika ma 6 wpisow")
	var godzina := String(lines[1][1])
	_check(godzina.length() == 5 and godzina[2] == ":", "wpis ma godzine zegarka (%s)" % godzina)
	_check(String(lines[1][2]).contains("6") and String(lines[1][2]).contains("Pies"),
			"wpis o lisie mowi ile i co zrobil pies: %s" % lines[1][2])
	_check(String(lines[5][2]).contains("Magazyn"), "wpis o budowie nazywa budynek: %s" % lines[5][2])

	# Game: krotka przerwa bez kroniki, dluga z kronika.
	var hits := [0]
	var on_report := func(_r: Dictionary) -> void: hits[0] += 1
	Events.away_report.connect(on_report)
	# 13.0.1 (wlasciciel 27.11): kronika po kazdym powrocie (od 6 minut).
	Game._apply_elapsed(60.0)
	_check(hits[0] == 0, "minuta przerwy - bez kroniki")
	Game._apply_elapsed(4.0 * 3600.0)
	_check(hits[0] == 1 and not Game.last_away_report.is_empty(), "4 h przerwy - kronika fermy")
	Game._apply_elapsed(600.0)
	_check(hits[0] == 2, "10 minut przerwy - tez kronika")
	Events.away_report.disconnect(on_report)
	Game.last_away_report = {}
	_restore_event("disease", dis_backup)
	Game.new_game()


## GAME OVER: bankructwo tylko wtedy, gdy naprawde nie da sie grac dalej.
func _test_game_over() -> void:
	# 14.2.0 (GO1): game over tylko przy WYLACZONYCH doplatach ARiMR.
	var sw_go := Czas.switches.duplicate()
	Czas.set_switches({"doplaty": false}, false)
	var per_chick := int(GameData.balance()["incubator"].get("eggs_per_chick", 6))
	var pair := FarmState.hen_buy_price("leghorn") + FarmState.hen_buy_price("leghorn", true)
	Game.new_game()
	_check(not Simulation.check_bankrupt(Game.state), "nowa ferma nie jest bankrutem")

	var empty := FarmState.new()
	empty.money = 0.0
	_check(Simulation.check_bankrupt(empty), "zero ptakow i zero zlotych = bankructwo")
	empty.money = pair
	_check(not Simulation.check_bankrupt(empty), "starczy na pare leghornow = gramy dalej")
	empty.money = pair - 1.0
	_check(Simulation.check_bankrupt(empty), "brakuje zlotowki do pary = bankructwo")
	empty.eggs = {"leghorn": 3}
	empty.money = pair - 1.0
	_check(not Simulation.check_bankrupt(empty), "jaja w magazynie licza sie do gotowki")
	empty.eggs = {"marans": per_chick}
	empty.money = 0.0
	_check(Simulation.check_bankrupt(empty), "KW1: zwykle jaja (bez gotowki na pare) nie ratuja fermy")
	empty.eggs = {}
	empty.add_fert("marans", [1, 1, 1])
	_check(not Simulation.check_bankrupt(empty), "jaja zaplodnione na wyleg ratuja ferme")
	empty.fert_eggs.clear()

	var lonely := FarmState.new()
	lonely.chickens.append(Chicken.create("leghorn"))
	lonely.money = FarmState.hen_buy_price("leghorn", true)
	_check(not Simulation.check_bankrupt(lonely), "kura bez koguta, ale stac na koguta")
	lonely.money = 0.0
	_check(Simulation.check_bankrupt(lonely), "kura bez koguta i bez grosza = bankructwo")
	lonely.chicks.append(Chick.create("leghorn", 0.0, true))
	_check(not Simulation.check_bankrupt(lonely), "piskle rosnie - jeszcze nie koniec")
	lonely.chicks.clear()

	var couple := FarmState.new()
	couple.chickens.append(Chicken.create("rhode"))
	couple.chickens.append(Chicken.create_rooster("rhode"))
	_check(not Simulation.check_bankrupt(couple), "para kura + kogut bez grosza to nie bankructwo")
	couple.chickens[0].sick = true
	couple.chickens[1].sick = true
	_check(Simulation.check_bankrupt(couple), "chora para bez grosza = bankructwo (chore i tak padna)")

	# Cudze ptaki do sprzedania tez sie licza.
	var rich_birds := FarmState.new()
	for i in 4:
		rich_birds.chickens.append(Chicken.create("cemani"))
	_check(not Simulation.check_bankrupt(rich_birds), "kury na sprzedaz pozwalaja kupic koguta")

	# Game: zgloszenie raz i restart pod tym samym kodem.
	var hits := [0]
	var on_over := func() -> void: hits[0] += 1
	Events.game_over.connect(on_over)
	var code := Cloud.player_id
	Game.state.chickens.clear()
	Game.state.chicks.clear()
	Game.state.incubating.clear()
	Game.state.eggs = {}
	Game.state.money = 0.0
	Game._check_game_over()
	Game._check_game_over()
	_check(hits[0] == 1, "GAME OVER zgloszone dokladnie raz (%d)" % hits[0])
	Game.restart_after_game_over()
	_check(not Simulation.check_bankrupt(Game.state) and Game.state.hen_count() > 0,
			"restart daje swieza ferme")
	_check(Cloud.player_id == code, "restart zostawia ten sam kod fermy")
	Game._check_game_over()
	_check(hits[0] == 1, "po restarcie nie ma GAME OVER")
	Events.game_over.disconnect(on_over)
	Game.new_game()


## Rzez (wlasciciel 25.11): okolo 5% wejsc lisa wybija CALE stado, ale
## tylko bez psa. Gracz moze go przegonic; w tle dziala bezpiecznik strat.
	Czas.set_switches(sw_go, false)


func _test_fox_massacre() -> void:
	var fox: Dictionary = GameData.balance()["fox"]
	var dis_backup := _snapshot_event("disease")
	_never_event("disease")
	var default_chance := float(_snapshot_event("fox").get("massacre_chance", -1.0))
	_check(is_equal_approx(default_chance, 0.05), "rzez: okolo 5%% wejsc (%.2f)" % default_chance)
	var scale := _scale()

	var state := _herd(20)
	_arm_fox(state)
	fox["massacre_chance"] = 1.0
	var wejscie := _advance(state, 1.0 * scale)
	_check(int(wejscie["fox_arrived"]) == 1, "rzez: lis wszedl")
	_check(int(wejscie.get("fox_massacre", 0)) == 1 and state.fox_massacre, "rzez: zgloszona")
	_check(state.fox_kill_left == 19, "rzez: lup to cale stado (%d)" % state.fox_kill_left)
	for i in 60:
		_advance(state, 2.0 * scale)
		if state.fox_visit_left <= 0.0:
			break
	_check(state.hen_count() == 0, "rzez: bez psa i bez klikania stado wybite (%d)" % state.hen_count())
	_check(state.fox_visit_left <= 0.0 and not state.fox_massacre, "rzez: lis poszedl, flaga zdjeta")

	# Z psem rzezi nie ma, nawet przy pewnej kostce.
	var pies := _herd(20)
	_arm_fox(pies)
	fox["massacre_chance"] = 1.0
	pies.dog_level = 1
	var z_psem := _advance(pies, 1.0)
	_check(int(z_psem["fox_arrived"]) == 1 and int(z_psem.get("fox_massacre", 0)) == 0
			and not pies.fox_massacre, "z psem lis nie robi rzezi")
	_check(pies.fox_kill_left < 20, "z psem zwykly lup, nie cale stado")

	# Przegoniony palcem konczy rzez.
	var palec := _herd(20)
	_arm_fox(palec)
	fox["massacre_chance"] = 1.0
	_advance(palec, 1.0 * scale)
	Simulation.fox_leaves(palec)
	_check(not palec.fox_massacre and palec.hen_count() == 19, "przegoniony lis konczy rzez")

	# W tle: lis znika od razu, bez bezpiecznika.
	var tlo := _herd(20)
	_arm_fox(tlo)
	fox["massacre_chance"] = 1.0
	var w_tle := _advance(tlo, 1.0, true)
	# 12.21: w tle lis nie ma bezpiecznika strat - rzez wybija wszystko.
	_check(int(w_tle["fox_took"]) == 20 and tlo.hen_count() == 0,
			"w tle rzez wybija cale stado (%d)" % int(w_tle["fox_took"]))
	var wpis: Array = w_tle.get("log", [])
	_check(wpis.size() == 1 and wpis[0]["kind"] == "fox" and int(wpis[0]["taken"]) == 20
			and bool(wpis[0]["massacre"]), "rzez w tle trafia do dziennika")
	_disarm_fox()
	_restore_event("disease", dis_backup)


func _test_fox_lurk() -> void:
	var state := _laying_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"])
	_arm_fox(state)
	var fox: Dictionary = GameData.balance()["fox"]
	fox["lurk_min_seconds"] = 6.0
	fox["lurk_max_seconds"] = 6.0
	fox["approach_seconds"] = 2.0
	var scale := _scale()
	var wynik := _advance(state, 1.0)
	_check(int(wynik.get("fox_lurking", 0)) == 1, "po kostce lis najpierw czai sie w krzakach")
	_check(int(wynik["fox_arrived"]) == 0 and int(wynik["fox_took"]) == 0,
			"czajacy sie lis jeszcze nic nie zabral")
	# Krok 1 s gry = 3 s zegara: kostka w pierwszej sekundzie, potem 2 s czajenia.
	_check(state.fox_lurk_left > 5.0 and state.fox_lurk_left <= 8.0, "czai sie 6 s + 2 s drogi (%.1f)" % state.fox_lurk_left)
	var stado := state.hen_count()
	var w_krzakach := _advance(state, 5.0 * scale)
	_check(int(w_krzakach["fox_arrived"]) == 0 and state.hen_count() == stado,
			"w trakcie czajenia nic sie nie dzieje")
	_check(int(w_krzakach.get("fox_lurking", 0)) == 0, "drugi lis nie przychodzi w tym czasie")
	var pod_plotem := _advance(state, 4.0 * scale)
	_check(int(pod_plotem["fox_arrived"]) == 1, "pod plotem (bez plotu) lis wchodzi")
	_check(state.fox_lurk_left <= 0.0, "po wejsciu faza w krzakach skonczona")

	# Plot, ktory zawsze wygrywa: lis zawraca i nic nie zabiera.
	var plot := _laying_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"])
	_arm_fox(plot)
	fox["lurk_min_seconds"] = 3.0
	fox["lurk_max_seconds"] = 3.0
	fox["approach_seconds"] = 1.0
	var guard: Array = GameData.balance()["buildings"]["guard"]["upgrades"]
	var stara_szansa := float(guard[0]["block_chance"])
	guard[0]["block_chance"] = 1.0
	plot.guard_level = 1
	var stado_plot := plot.hen_count()
	_advance(plot, 1.0)
	_check(plot.fox_lurk_left > 0.0, "z plotem lis tez najpierw sie czai")
	var odbity := _advance(plot, 6.0 * scale)
	_check(int(odbity["fox_blocked"]) == 1 and int(odbity["fox_arrived"]) == 0,
			"plot rozstrzyga dopiero pod plotem: lis zawrocony")
	_check(plot.hen_count() == stado_plot, "zawrocony lis nic nie zabral")
	guard[0]["block_chance"] = stara_szansa

	# Gra w tle: bez fazy w krzakach, wizyta rozstrzyga sie od razu.
	var tlo := _laying_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"])
	_arm_fox(tlo)
	fox["lurk_min_seconds"] = 6.0
	fox["lurk_max_seconds"] = 6.0
	var w_tle := _advance(tlo, 5.0, true)
	_check(int(w_tle.get("fox_lurking", 0)) == 0 and tlo.fox_lurk_left <= 0.0,
			"w tle lis sie nie czai")
	_check(int(w_tle["fox_took"]) >= 1, "w tle wizyta rozstrzyga sie od razu")
	# Czajenie nie przechodzi przez zapis (tak jak trwajaca wizyta).
	var czai := _laying_state(["leghorn", "leghorn", "leghorn", "leghorn", "leghorn", "leghorn"])
	czai.fox_lurk_left = 5.0
	_check((SaveGame.from_dict(SaveGame.to_dict(czai))["state"] as FarmState).fox_lurk_left == 0.0,
			"lis w krzakach znika po wczytaniu gry")
	_disarm_fox()


## Blad z 272180 (24.11): lis, ktory sam skonczyl polowanie, zostawal na
## wybiegu, bo do sceny nie lecial zaden sygnal. Teraz symulacja liczy
## "fox_left", a Game wysyla Events.fox_left. Ofiary maja rasy (piora).
func _test_fox_left_and_victims() -> void:
	var state := _laying_state(["marans", "marans", "marans", "marans", "marans", "marans"])
	_arm_fox(state)
	var wejscie := _advance(state, 1.0)
	_check(int(wejscie["fox_arrived"]) == 1, "lis wszedl (test ofiar)")
	var ofiary: Array = wejscie.get("fox_victims", [])
	_check(ofiary.size() == int(wejscie["fox_took"]) and ofiary.size() >= 1,
			"kazda zabita kura ma rase na liscie ofiar (%d/%d)" % [ofiary.size(), int(wejscie["fox_took"])])
	_check(ofiary.is_empty() or String(ofiary[0]) == "marans", "rasa ofiary sie zgadza")
	state.fox_kill_left = 1
	state.fox_kill_timer = 0.0
	var koniec := _advance(state, 1.0)
	_check(int(koniec.get("fox_left", 0)) == 1, "lis, ktory zebral lup, odchodzi (fox_left)")
	_check(state.fox_visit_left <= 0.0, "po odejsciu wizyta zamknieta")
	var dostalem := [false]
	var odbior := func() -> void: dostalem[0] = true
	Events.fox_left.connect(odbior)
	Game._report_fox_end({"fox_left": 1})
	Events.fox_left.disconnect(odbior)
	_check(dostalem[0], "Game wysyla do sceny Events.fox_left")
	_check(not GameData.breed("cemani").get("feather_colors", []).is_empty(),
			"cemani ma kolory piór w breeds.json")
	for b: Dictionary in GameData.breeds():
		for hex in b.get("feather_colors", []):
			_check(Color.html_is_valid(String(hex)), "%s: kolor piora %s poprawny" % [b["id"], hex])
	_disarm_fox()


## Konczy budowe prawdziwa sciezka symulacji (bez czekania pol godziny).
func _finish_build(state: FarmState, building_id: String) -> void:
	if not state.is_building(building_id):
		return
	(state.construction[building_id] as Array)[0] = 0.001
	_advance(state, 1.0)


## 12.19: kurnik, magazyn i inkubator maja po 10 poziomow, a rozbudowa
## trwa od 5 minut do godziny ZEGARA (wlasciciel, 25.11).
## 14.7.0 (Z4): przy pelnym szczepieniu doroslych naturalna zaraza nie ma
## prawa wybuchnac ani przeskoczyc na inna rase; szczepienie przetrwa zapis.
## Wyjatki (celowe, decyzje wlasciciela): admin, klatwa (przelacznik), zwloki.
## Tekst ostatniego wpisu dziennika (albo "").
func _last_journal() -> String:
	if Game.state.journal.is_empty():
		return ""
	return String((Game.state.journal[-1] as Array)[1])


func _journal_has(fragment: String) -> bool:
	for item: Array in Game.state.journal:
		if String(item[1]).contains(fragment):
			return true
	return false


## 14.7.0 (KL2): przeklety gracz dostaje okienko (takze na wejsciu - kolejka
## alertow), wpis w dzienniku z nazwa rzucajacego i znaczek do konca zarazy.
func _test_kl2_curse_info() -> void:
	var stary := Game.state
	var alerts: Array = []
	var grab := func(title: String, body: String) -> void: alerts.append([title, body])
	Events.alert.connect(grab)
	Game.state = _fresh_state(["leghorn", "leghorn", "leghorn", "leghorn"], 100.0)
	var now := Time.get_unix_time_from_system()
	Game._on_order("zaraza", now - 30.0, {"curse": true, "from_name": "Wredna"})
	_check(Game.state.outbreak_on and Game.state.cursed_by == "Wredna",
			"KL2: klatwa zapamietuje, kto ja rzucil (%s)" % Game.state.cursed_by)
	_check(alerts.any(func(a: Array) -> bool: return String(a[1]).contains("Wredna")),
			"KL2: okienko z nazwa fermy, ktora rzucila klatwe")
	_check(_journal_has("Wredna"), "KL2: wpis w dzienniku z nazwa rzucajacego")
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(back.cursed_by == "Wredna", "KL2: klatwa (znaczek) przetrwa zapis")
	Game._check_curse_end()
	_check(Game.state.cursed_by == "Wredna", "KL2: znaczek trwa, dopoki trwa zaraza")
	Game.state.outbreak_on = false
	Game._check_curse_end()
	_check(Game.state.cursed_by == "" and _journal_has("minęła"),
			"KL2: koniec zarazy - znaczek znika, wpis w dzienniku")
	# Klatwa admina: nazwa "Admin gry"; odbita klatwa - tez wpis i okienko.
	Game.state.plague_order_done = 0.0
	Game._on_order("zaraza", now - 20.0, {"curse": true, "admin": true, "from_name": tr("CURSE_ADMIN_NAME")})
	_check(Game.state.cursed_by == tr("CURSE_ADMIN_NAME"), "KL2: klatwa admina podpisana 'Admin gry'")
	Game.state.outbreak_on = false
	Game._check_curse_end()
	var sw_backup := Czas.switches.duplicate()
	Czas.set_switches({"klatwa_przebija": false}, false)
	for hen: Chicken in Game.state.chickens:
		hen.sick = false
		hen.vaccinated = true
	alerts.clear()
	Game._on_order("zaraza", now - 10.0, {"curse": true, "from_name": "Zlosliwa"})
	_check(not Game.state.outbreak_on and Game.state.cursed_by == "" and _journal_has("Zlosliwa")
			and alerts.size() == 1, "KL2: odbita klatwa - okienko i wpis, bez znaczka")
	Czas.set_switches(sw_backup, false)
	Events.alert.disconnect(grab)
	Game.state = stary


## 14.7.0 (PZ1): pozar budynku - straty, 998, ugaszony / spalony, odbudowa,
## zapis, rozkaz. Komunikaty nie mowia, ze to admin.
func _test_fire() -> void:
	var stary := Game.state
	var day_force := Daylight.force
	var alerts: Array = []
	var grab := func(title: String, body: String) -> void: alerts.append([title, body])
	Events.alert.connect(grab)
	var cfg: Dictionary = GameData.balance()["fire"]
	_check(float(cfg["burn_seconds"]) > 0.0 and float(cfg["truck_max"]) >= float(cfg["truck_min"])
			and float(cfg["extinguish_max"]) >= float(cfg["extinguish_min"]),
			"PZ1: czasy pozaru wczytane z czas.json")
	_check(is_equal_approx(Czas.to_real("budowy", float(cfg["burn_seconds"])), 3600.0)
			or not is_equal_approx(Czas.factor("budowy"), Czas.default_factor("budowy")),
			"PZ1: pozar trwa 1 h zegara przy domyslnym tempie")
	var burn := float(cfg["burn_seconds"])
	for night in [false, true]:
		for id: String in FarmState.FIRE_BUILDINGS:
			for save_it in [false, true]:
				for in_time in [true, false]:
					Daylight.force = 1 if night else 0
					var st := _fresh_state(["leghorn", "leghorn", "rhode"], 300.0)
					st.coop_level = 3
					st.storage_level = 3
					st.incubator_level = 3
					st.money = 1000000.0
					st.add_egg("leghorn", 40)
					st.incubating.append(EggBatch.create("leghorn", 1))
					st.chicks.append(Chick.create("leghorn"))
					Game.state = st
					var opis := "%s/%s/%s/%s" % [id, "noc" if night else "dzien",
							"ugaszony" if in_time else "splonal", "zapis" if save_it else "bez zapisu"]
					alerts.clear()
					_check(Game.start_fire(id) and st.is_burning(id) and st.fire_active(),
							"PZ1 %s: pozar sie zaczyna" % opis)
					_check(alerts.size() == 1 and not String(alerts[0][1]).to_lower().contains("admin"),
							"PZ1 %s: okienko o pozarze bez slowa o adminie" % opis)
					_check(_last_journal().begins_with("Pożar") and not _last_journal().to_lower().contains("admin"),
							"PZ1 %s: wpis w dzienniku" % opis)
					match id:
						"coop":
							_check(st.chickens.size() == (0 if night else 3),
									"PZ1 %s: kury w kurniku (%d)" % [opis, st.chickens.size()])
							_check(st.night_coop_block() == 0.0 and not st.coop_has_room(),
									"PZ1 %s: kurnik nie chroni i nie przyjmuje ptakow" % opis)
						"storage":
							_check(st.egg_count() == 0 and st.feed == 0.0 and st.egg_capacity() == 0,
									"PZ1 %s: pasza i jaja spalone, jaja sie nie mieszcza" % opis)
							_check(st.chickens.size() == 3, "PZ1 %s: kury zyja" % opis)
							# 15.3.4 (PZ2): paszy nie kupisz, przesylka paszy wraca.
							st.money = 100000.0
							_check(not Game.buy_feed(0, 1) and st.feed == 0.0 and st.feed_room() == 0.0,
									"PZ2 %s: spalony magazyn - paszy nie kupisz" % opis)
							var tid := "pasza_test_%s_%d" % [opis.replace(" ", "_"), randi()]
							Game._on_transfers([{"id": tid, "kind": "pasza",
									"payload": {"amount": 50, "by": "123456", "from_name": "Test"}}])
							_check(st.feed == 0.0 and st.transfers_done.has(tid) and _journal_has("wróciła do nadawcy"),
									"PZ2 %s: przesylka paszy wraca do nadawcy" % opis)
						"incubator":
							_check(st.incubating.is_empty() and st.chicks.is_empty() and st.incubator_slots() == 0,
									"PZ1 %s: inkubator pusty, 0 miejsc" % opis)
					_check(not Game.upgrade_building(id), "PZ1 %s: plonacego nie rozbudujesz" % opis)
					if in_time:
						_check(Game.call_firefighters(id) and st.firefighters_called(id)
								and not Game.call_firefighters(id), "PZ1 %s: 998 raz" % opis)
						var f: Array = st.fires[id]
						# Najgorszy przypadek: tuz przed koncem.
						f[0] = float(f[1]) + float(f[2]) + 1.0
					if save_it:
						st = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
						Game.state = st
						_check(st.is_burning(id) and st.firefighters_called(id) == in_time,
								"PZ1 %s: pozar i straz przetrwaja zapis" % opis)
					var out := Simulation.advance(st, burn * 2.0 / maxf(0.001, Czas.factor("budowy")) + 10.0, true)
					Game._journal_result(out, Time.get_unix_time_from_system())
					Game._fire_results(out)
					_check(not st.fire_active(), "PZ1 %s: pozar sie konczy" % opis)
					_check(st.ruin_of(id) == ("damaged" if in_time else "burned"),
							"PZ1 %s: stan po pozarze %s" % [opis, st.ruin_of(id)])
					_check(st.building_level(id) == (3 if in_time else 0),
							"PZ1 %s: poziom %d" % [opis, st.building_level(id)])
					_check(_journal_has("ugasiła" if in_time else "spłonął"),
							"PZ1 %s: dziennik po pozarze" % opis)
					var entry := st.upgrade_entry(id)
					var ups: Array = GameData.balance()["incubator"]["upgrades"] if id == "incubator" 							else GameData.balance()["buildings"][id]["upgrades"]
					var want := float((ups[2] as Dictionary)["price"]) if in_time 							else roundf(float((ups[0] as Dictionary)["price"]) / 3.0)
					_check(is_equal_approx(float(entry.get("price", -1)), want),
							"PZ1 %s: cena odbudowy %.0f (ma byc %.0f)" % [opis, float(entry.get("price", -1)), want])
					# 14.7.1 (OP3): naprawa ugaszonego 12x szybciej niz budowa poziomu.
					if in_time:
						_check(is_equal_approx(float(entry["build_seconds"]),
								float((ups[2] as Dictionary)["build_seconds"]) / 12.0),
								"OP3 %s: odbudowa 12x szybciej" % opis)
					# 14.7.1 (OP2): w nocy wolno tylko odbudowe ugaszonego.
					Daylight.force = 1
					_check(Game.upgrade_block_reason(id).is_empty() == in_time,
							"OP2 %s: odbudowa w nocy %s" % [opis, "wolno" if in_time else "nie wolno"])
					Daylight.force = 0
					var money := st.money
					_check(Game.upgrade_building(id) and st.is_building(id)
							and is_equal_approx(money - st.money, want),
							"PZ1 %s: odbudowa ruszyla i kosztowala" % opis)
					_check(st.building_broken(id), "PZ1 %s: w trakcie odbudowy dalej nie dziala" % opis)
					var out2 := Simulation.advance(st, Czas.to_real("budowy", float(entry["build_seconds"])) + 30.0, true)
					Game._fire_results(out2)
					_check(not st.building_broken(id) and st.building_level(id) == (3 if in_time else 0),
							"PZ1 %s: po odbudowie dziala, poziom %d" % [opis, st.building_level(id)])
					_check(not st.upgrade_entry(id).has("rebuild"), "PZ1 %s: dalej zwykla rozbudowa" % opis)
	# 14.8.7: rozkaz "naprawa" z odbudowa - gasi, odbudowuje, wolontariusze.
	Daylight.force = 0
	Game.state = _fresh_state(["leghorn"], 50.0)
	Game.state.storage_level = 6
	Game.start_fire("storage")
	Game.state.ruins["incubator"] = "burned"
	Game.state.incubator_level = 0
	Game.apply_repair({"odbudowa": true, "storage_level": 6, "incubator_level": 8})
	_check(not Game.state.fire_active() and Game.state.ruins.is_empty()
			and Game.state.storage_level == 6 and Game.state.incubator_level == 8
			and _journal_has("Wolontariusze"), "14.8.7: naprawa z odbudowa - po pozarze, poziomy wrocily")
	# 14.9.0 (OD1): spalony do zera wraca do poziomu sprzed pozaru.
	Game.state = _fresh_state(["leghorn"], 50.0)
	Game.state.incubator_level = 8
	Game.start_fire("incubator")
	(Game.state.fires["incubator"] as Array)[0] = 1.0
	var od_out := Simulation.advance(Game.state, 30.0, true)
	Game._fire_results(od_out)
	_check(Game.state.ruin_of("incubator") == "burned" and Game.state.incubator_level == 0
			and int(Game.state.fire_levels.get("incubator", 0)) == 8, "OD1: pamiec poziomu sprzed pozaru (8)")
	var od_back: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(int(od_back.fire_levels.get("incubator", 0)) == 8, "OD1: pamiec poziomu w zapisie")
	Game.apply_repair({"odbudowa": true})
	_check(Game.state.incubator_level == 8 and Game.state.ruins.is_empty() and Game.state.fire_levels.is_empty(),
			"OD1: odbudowa wolontariuszy - poziom 8 z powrotem")
	# Rozkaz admina z innej fermy + przycisk lokalny.
	Daylight.force = 0
	Game.state = _fresh_state(["leghorn"], 50.0)
	var now := Time.get_unix_time_from_system()
	Game._on_order("pozar", now - 30.0, {"admin": true, "budynek": "storage"})
	_check(Game.state.is_burning("storage"), "PZ1: rozkaz 'pozar' podpala wskazany budynek")
	Game._on_order("pozar", now - 30.0, {"admin": true, "budynek": "storage"})
	_check(Game.state.fires.size() == 1, "PZ1: ten sam rozkaz dziala raz")
	_check(not Game.start_fire("shop") and not Game.start_fire("guard"), "PZ1: tylko kurnik, magazyn, inkubator")
	_check("pozar" in Cloud.ORDER_KINDS, "PZ1: rozkaz pozaru na liscie rozkazow")
	Events.alert.disconnect(grab)
	Daylight.force = day_force
	Game.state = stary


## 14.8.0 (SW1): swieta - paczka z 7 tajemniczymi jajami (3 smoki: zielony,
## czerwony, zloty; 4 jednorozce), inkubacja 7 min zegara, stworzenia
## (ozdoba), zapis, rozkaz, akcja na wszystkie fermy, koniec eventow.
func _test_xmas() -> void:
	var stary := Game.state
	var acts := Czas.global_actions.duplicate(true)
	var alerts: Array = []
	var grab := func(title: String, body: String) -> void: alerts.append([title, body])
	Events.alert.connect(grab)
	Game.state = _fresh_state(["leghorn", "leghorn"], 100.0)
	var st := Game.state
	_check(Game.xmas_open() == 0, "SW1: bez swiat nie ma paczki")
	Game.xmas_set(true)
	_check(st.xmas_on and _journal_has("Mikołaj"), "SW1: swieta wlaczone, wpis w dzienniku")
	_check(Game.xmas_open() == 3 and st.magic_ground.size() == 3 and st.magic_eggs.is_empty(),
			"SW2: 3 tajemnicze jaja leza na wybiegu (nie zebrane)")
	var spots := {}
	for item: Array in st.magic_ground:
		spots[int(item[1])] = true
	_check(spots.size() == 3, "SW1: kazde jajo w innym miejscu")
	_check(Game.magic_collect(99) == "", "SW1: tam nic nie lezy")
	for item: Array in st.magic_ground.duplicate():
		Game.magic_collect(int(item[1]))
	_check(st.magic_ground.is_empty() and st.magic_eggs.size() == 3, "SW1: wszystkie zebrane dotknieciem")
	var counts := {}
	for k: Variant in st.magic_eggs:
		counts[k] = int(counts.get(k, 0)) + 1
	_check(int(counts.get("smok", 0)) == 1 and int(counts.get("jednorozec_rozowy", 0)) == 1
			and int(counts.get("jednorozec_bialy", 0)) == 1,
			"SW2: smok, jednorozec rozowy i bialy (%s)" % str(counts))
	_check(Game.xmas_open() == 0, "SW1: paczka tylko raz")
	Game.xmas_set(false)
	Game.xmas_set(true)
	_check(Game.xmas_open() == 0, "SW1: ponowne swieta nie daja drugiej paczki")
	# SW2: wylaczenie swiat zabralo zebrane jaja - wracamy do stanu z paczki.
	st.magic_eggs = Game.XMAS_GIFT.duplicate()
	var hens := st.chickens.size()
	_check(is_equal_approx(Czas.to_real("inkubacja", float(GameData.balance()["magic"]["hatch_seconds"])), 10800.0)
			or not is_equal_approx(Czas.factor("inkubacja"), Czas.default_factor("inkubacja")),
			"SW1: wyklucie 3 h zegara przy domyslnym tempie (15.3.3)")
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
	_check(back.xmas_on and back.xmas_opened and back.magic_eggs.size() == 3, "SW1: jaja przetrwaja zapis")
	_check(Game.magic_incubate() == 3 and st.magic_eggs.is_empty() and st.magic_incubating.size() == 3,
			"SW1: jaja w inkubatorze")
	_check(st.incubating.is_empty(), "SW1: nie zajmuja miejsc zwyklych jaj")
	back = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
	_check(back.magic_incubating.size() == 3, "SW1: inkubacja przetrwa zapis")
	var out := Simulation.advance(st, Czas.to_real("inkubacja", float(GameData.balance()["magic"]["hatch_seconds"])) * 0.5, true)
	_check(st.creatures.is_empty(), "SW1: w polowie czasu nic sie nie wyklulo")
	alerts.clear()
	out = Simulation.advance(st, Czas.to_real("inkubacja", float(GameData.balance()["magic"]["hatch_seconds"])) * 0.6, true)
	Game._journal_result(out, Time.get_unix_time_from_system())
	Game._magic_results(out)
	_check(st.creatures.size() == 3 and st.magic_incubating.is_empty(), "SW1: wyklulo sie 3 stworzenia")
	_check(alerts.size() == 3 and _journal_has("Smok") and _journal_has("jednorożec"),
			"SW1: okienka i dziennik o wykluciu")
	_check(st.chickens.size() <= hens and not st.chickens.any(func(c: Chicken) -> bool:
			return c.breed_id in FarmState.MAGIC_KINDS), "SW1: stworzenia to nie kury (kurnik bez zmian)")
	back = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
	_check(back.creatures.size() == 3, "SW1: stworzenia przetrwaja zapis")
	# SW2: odeslanie (jak pies do schroniska).
	_check(Game.creature_send_away("jednorozec_bialy") and st.creatures.size() == 2
			and not Game.creature_send_away("jednorozec_bialy"), "SW2: odeslij - jedno stworzenie mniej")
	# SW2: stare rodzaje z zapisow 14.8.0-14.8.2 -> nowe.
	var old := SaveGame.to_dict(st)
	old["creatures"] = ["smok_zielony", "jednorozec", "cos"]
	old["magic_incubating"] = [["smok_zloty", 10.0]]
	back = SaveGame.from_dict(old)["state"]
	_check(back.creatures == ["smok", "jednorozec_rozowy"] and back.magic_incubating[0][0] == "smok",
			"SW2: stare stworzenia przechodza na nowe (%s)" % str(back.creatures))
	# Inkubator po pozarze: jaja nie wchodza; pozar inkubatora zabiera te w srodku.
	st.magic_eggs = ["jednorozec"]
	st.ruins["incubator"] = "damaged"
	_check(Game.magic_incubate() == 0, "SW1: zepsuty inkubator nie przyjmuje jaj")
	st.ruins.clear()
	Game.magic_incubate()
	Game.start_fire("incubator")
	_check(st.magic_incubating.is_empty(), "SW1: pozar inkubatora zabiera jaja w srodku")
	st.fires.clear()
	st.ruins.clear()
	# Rozkaz na inna ferme.
	Game.state = _fresh_state(["leghorn"], 50.0)
	var now := Time.get_unix_time_from_system()
	Game._on_order("swieta", now - 30.0, {"admin": true})
	_check(Game.state.xmas_on and "swieta" in Cloud.ORDER_KINDS, "SW1: rozkaz 'swieta' wlacza swieta")
	# Akcja na wszystkie fermy: raz, do 7 dni; koniec eventow wylacza.
	Game.state = _fresh_state(["leghorn"], 50.0)
	Czas.global_actions["swieta"] = now - 60.0
	Game._run_global_actions()
	_check(Game.state.xmas_on, "SW1: swieta wszedzie - ferma je dostaje")
	Game.xmas_set(false)
	Game._run_global_actions()
	_check(not Game.state.xmas_on, "SW1: ta sama akcja tylko raz")
	Game.state = _fresh_state(["leghorn"], 50.0)
	Czas.global_actions["swieta"] = now - 8.0 * 24.0 * 3600.0
	Game._run_global_actions()
	_check(not Game.state.xmas_on, "SW1: po 7 dniach akcja juz nie dziala")
	Czas.global_actions["swieta"] = now - 120.0
	Czas.global_actions["koniec_eventow"] = now - 10.0
	Game.state = _fresh_state(["leghorn"], 50.0)
	Game._run_global_actions()
	_check(not Game.state.xmas_on, "SW1: koniec eventow po swietach - swiat nie ma")
	# SW2: koniec swiat - stworzenia i jaja znikaja.
	Game.state = _fresh_state(["leghorn"], 50.0)
	Game.xmas_set(true)
	Game.xmas_open()
	Game.magic_collect(int((Game.state.magic_ground[0] as Array)[1]))
	Game.state.creatures = ["smok", "jednorozec_rozowy"]
	Game.state.magic_incubating = [["jednorozec_bialy", 5.0]]
	Czas.global_actions["koniec_eventow"] = now + 5.0
	Game._run_global_actions()
	_check(not Game.state.xmas_on and Game.state.creatures.is_empty() and Game.state.magic_ground.is_empty()
			and Game.state.magic_eggs.is_empty() and Game.state.magic_incubating.is_empty(),
			"SW2: koniec eventow - stworzenia odbiegaja, jaja znikaja")
	Czas.global_actions = acts
	Events.alert.disconnect(grab)
	Game.state = stary


## 14.9.0 (ZR1, wlasciciel 13.12): w ognisku kolejna kura zaraza sie po
## losowym czasie (nie cala rasa naraz), mutacja tylko z szansa.
func _test_zr1_spread() -> void:
	var d: Dictionary = GameData.balance()["disease"]
	var keep := d.duplicate(true)
	d["spread_rand_min"] = 100.0
	d["spread_rand_max"] = 200.0
	d["death_seconds"] = 1.0e9
	var st := _fresh_state([], 1000.0)
	for i in 30:
		st.chickens.append(Chicken.create("leghorn"))
	Simulation._start_outbreak(st, _empty_out(), 1 << 30)
	var sick_now := st.sick_count()
	_check(sick_now <= 1, "ZR1: na starcie ogniska jedna chora kura (%d)" % sick_now)
	for i in 10:
		Simulation._advance_disease(st, 10.0, _empty_out(), 1 << 30, false)
	_check(st.sick_count() <= 2, "ZR1: po 100 s najwyzej 2 chore (%d)" % st.sick_count())
	for i in 100:
		Simulation._advance_disease(st, 10.0, _empty_out(), 1 << 30, false)
	_check(st.sick_count() >= 5 and st.sick_count() <= 12,
			"ZR1: po 1100 s 6-11 chorych - co 100-200 s jedna (%d)" % st.sick_count())
	# Mutacja: przy szansie 0 ognisko sie konczy, przy 1 przeskakuje.
	for chance in [0.0, 1.0]:
		d["mutation_chance"] = chance
		var m := _fresh_state([], 1000.0)
		m.chickens.append(Chicken.create("leghorn"))
		for i in 5:
			m.chickens.append(Chicken.create("rhode"))
		Simulation._start_outbreak(m, _empty_out(), 1 << 30)
		m.chickens = m.chickens.filter(func(c: Chicken) -> bool: return c.breed_id != m.outbreak_breed)
		var first := m.outbreak_breed
		Simulation._advance_disease(m, 1.0, _empty_out(), 1 << 30, false)
		Simulation._advance_disease(m, 1.0, _empty_out(), 1 << 30, false)
		_check((m.outbreak_breed != first and m.outbreak_on) == (chance > 0.5),
				"ZR1: mutacja przy szansie %.0f - %s" % [chance, "przeskok" if chance > 0.5 else "koniec ogniska"])
	for k: String in keep:
		d[k] = keep[k]
	# 14.9.0 (AD2): blokada wejscia - czas NIE staje (bez pauzy).
	var real_id := Cloud.player_id
	Cloud.player_id = Game.ADMIN_CODE
	var pauses_before := Czas.pauses.size()
	Game.admin_set_global("wejscie", true)
	_check(Czas.entry_blocked and not Czas.frozen_now() and Czas.pauses.size() == pauses_before,
			"AD2: blokada wejscia wlaczona, czas leci (bez pauzy)")
	Game.admin_set_global("wejscie", false)
	_check(not Czas.entry_blocked, "AD2: blokada wejscia zdjeta")
	Cloud.player_id = real_id
	# 14.9.0 (KG1) / 15.0.0: podpowiedz o parze rozplodowej najwyzej 5 razy
	# na ferme w ogole (dymek, nie okienko).
	var stary := Game.state
	Game.state = _fresh_state(["leghorn", "rhode", "marans", "araukana"], 0.0)
	for breed_id: String in ["leghorn", "rhode", "marans", "araukana"]:
		Game.state.chickens.append(Chicken.create_rooster(breed_id))
	var shown := [0]
	var grab := func(text: String) -> void:
		if text.begins_with(tr("HINT_NO_PAIR").left(13)):
			shown[0] += 1
	Events.notice.connect(grab)
	for breed_id: String in ["leghorn", "rhode", "marans", "araukana"]:
		for i in 3:
			Game._warn_no_pair(breed_id)
	Events.notice.disconnect(grab)
	_check(shown[0] == 5, "KG1: podpowiedz o parze najwyzej 5 razy (%d)" % shown[0])
	Game.state = stary


func _test_z4_vaccinated() -> void:
	var rasy: Array[String] = []
	for i in 120:
		rasy.append("leghorn" if i % 2 == 0 else "rhode")
	var st := _fresh_state(rasy, 10000000.0)
	for hen: Chicken in st.chickens:
		hen.vaccinated = true
	st.chicks.append(Chick.create("leghorn"))
	var wybuchy := 0
	for i in 400:
		var out := _empty_out()
		Simulation._advance_disease(st, 3600.0, out, 1 << 30, true)
		wybuchy += int(out.get("outbreaks", 0))
	_check(wybuchy == 0 and not st.outbreak_on and st.sick_count() == 0,
			"Z4: 120 zaszczepionych, 400 h losowania - zero ognisk (%d)" % wybuchy)
	var out2 := _empty_out()
	Simulation._start_outbreak(st, out2, 1 << 30, false)
	_check(not st.outbreak_on, "Z4: proba wybuchu bez przebicia przy pelnym szczepieniu nic nie robi")
	st.outbreak_on = true
	st.outbreak_breed = "cemani"
	st.outbreak_stage = 0
	Simulation._mutate_outbreak(st, out2, 1 << 30)
	_check(st.sick_count() == 0 and String(out2.get("outbreak_jump", "")) == "",
			"Z4: mutacja nie przeskakuje na zaszczepione rasy")
	st.outbreak_on = false
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
	var wszystkie := true
	for hen: Chicken in back.chickens:
		wszystkie = wszystkie and hen.vaccinated
	_check(wszystkie, "Z4: szczepienie przetrwa zapis i wczytanie")


func _test_feed_cap() -> void:
	# 14.6.0 (PA1): pelny kurnik poziomu L zjada pelny magazyn poziomu L w 3-4
	# dni zegara (domyslne tempo, kury jedza ok. 14 h na dobe).
	var cz_raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/czas.json"))
	var per_hen := float(cz_raw["pasza"]["kura_dziennie_kg"]) * float(cz_raw["pasza"]["mnoznik_zuzycia"])
	var def_factor := float(cz_raw["tempo_gry"]) * float(cz_raw["tempo"]["pasza"])
	var coop: Dictionary = GameData.balance()["buildings"]["coop"]
	var store: Dictionary = GameData.balance()["buildings"]["storage"]
	var caps: Array = [float(store["feed_capacity"])]
	var places: Array = [int(coop["capacity"])]
	for u: Dictionary in store["upgrades"]:
		caps.append(float(u["feed_capacity"]))
	for u: Dictionary in coop["upgrades"]:
		places.append(int(u["capacity"]))
	var per_clock_day_hen := per_hen * def_factor * 14.0 / 24.0
	var ok := true
	var opis := []
	for i in caps.size():
		var days: float = float(caps[i]) / (int(places[i]) * per_clock_day_hen)
		opis.append("%.1f" % days)
		ok = ok and days >= 3.0 and days <= 4.0
	_check(ok, "PA1: pelny kurnik zjada pelny magazyn w 3-4 dni (%s)" % ", ".join(opis))
	var st := FarmState.new()
	st.money = 1000000.0
	var stary := Game.state
	Game.state = st
	var cap := st.feed_capacity()
	_check(cap > 0.0 and Game.buy_feed(0, int(cap / 20.0)) and not Game.buy_feed(0, 1),
			"PA1: kupno do limitu (%.0f kg), ponad limit zablokowane" % cap)
	var kasa := st.money
	_check(not Game.buy_feed(1, 1) and is_equal_approx(kasa, st.money), "PA1: big-bag sie nie miesci - bez pobrania pieniedzy")
	st.feed = cap * 3.0
	_check(not Game.buy_feed(0, 1) and is_equal_approx(st.feed, cap * 3.0), "PA1: stary zapas ponad limit zostaje, ale nie mozna dokupic")
	Game.state = stary


func _test_construction() -> void:
	# 14.5.1 (hotfix): budowa KAZDEGO budynku (tez plotu) przetrwa zapis i
	# wczytanie; kazdy budynek ma przetlumaczona nazwe.
	for id: String in ["coop", "storage", "incubator", "guard"]:
		var bz := FarmState.new()
		bz.construction[id] = [1234.0, 5000.0]
		var bz2: FarmState = SaveGame.from_dict(SaveGame.to_dict(bz))["state"]
		_check(bz2.construction.has(id) and is_equal_approx(float(bz2.construction[id][0]), 1234.0),
				"14.5.1: budowa '%s' przetrwa wczytanie fermy" % id)
		var key := "BUILDING_%s_NAME" % id.to_upper()
		_check(tr(key) != key, "14.5.1: nazwa budynku %s przetlumaczona" % key)
	for id: String in ["coop", "storage", "incubator"]:
		var cfg: Dictionary = GameData.balance()["incubator"] if id == "incubator" \
				else GameData.balance()["buildings"][id]
		var ups: Array = cfg.get("upgrades", [])
		_check(ups.size() + 1 == 12, "15.4 (MG1): %s ma 12 poziomow (ma %d)" % [id, ups.size() + 1])
		var names := {}
		var base := String(cfg.get("name", ""))
		_check(not base.strip_edges().is_empty(), "%s: poziom startowy ma nazwe" % id)
		names[base] = true
		var last := 0.0
		for i in ups.size():
			var u: Dictionary = ups[i]
			var nazwa := String(u.get("name", ""))
			_check(not nazwa.strip_edges().is_empty(), "%s poziom %d ma nazwe" % [id, i + 2])
			_check(not names.has(nazwa), "%s: nazwa '%s' sie nie powtarza" % [id, nazwa])
			names[nazwa] = true
			var m := float(u.get("build_seconds", 0)) / _scale() / 60.0
			# 14.2.6: kazdy poziom co najmniej 1,8 x dluzej i drozej niz poprzedni.
			_check(m >= last * 1.79, "14.2.6: %s poziom %d buduje sie wyraznie dluzej (%.1f min)" % [id, i + 2, m])
			if i > 0:
				_check(float(u.get("price", 0)) >= float((ups[i - 1] as Dictionary).get("price", 0)) * 2.0,
						"14.2.6: %s poziom %d co najmniej 2 x drozszy" % [id, i + 2])
			last = m
		var first_m := float(ups[0].get("build_seconds", 0)) / _scale() / 60.0
		_check(first_m <= 5.01 and float(ups[0].get("price", 0)) <= 300.0, "14.2.6: %s - pierwsza rozbudowa tania i szybka" % id)

	Game.new_game()
	var state := Game.state
	var scale := _scale()
	state.money = 1000000.0
	state.feed = 100000.0
	var cap := state.coop_capacity()
	var minuty := float(state.upgrade_entry("coop").get("build_seconds", 0)) / scale / 60.0
	var cena := float(state.upgrade_entry("coop").get("price", 0))
	_check(Game.upgrade_building("coop"), "budowa kurnika rusza")
	_check(is_equal_approx(state.money, 1000000.0 - cena), "placi sie od razu")
	_check(state.coop_level == 0 and state.coop_capacity() == cap,
			"w trakcie budowy kurnik ma stary poziom")
	_check(state.is_building("coop"), "kurnik jest w budowie")
	_check(absf(state.construction_left("coop") - minuty * 60.0) < 0.01,
			"budowa trwa %.1f min zegara" % minuty)
	_check(not Game.upgrade_building("coop"), "drugiej budowy tego samego budynku nie da sie zamowic")
	_check(is_equal_approx(state.money, 1000000.0 - cena), "odmowa niczego nie pobiera")
	_empty_storage(Game.state)
	_check(Game.upgrade_building("storage"), "inny budynek mozna budowac rownolegle")
	_check(Game.upgrade_building("guard"), "14.0: plot tez mozna budowac rownolegle")
	_check(state.guard_level == 0 and state.is_building("guard"), "14.0: plot sie buduje, nie stoi od razu")
	var przed := _advance(state, (minuty * 60.0 - 30.0) * scale)
	_check((przed.get("built", []) as Array).is_empty() and state.coop_level == 0,
			"pol minuty przed koncem kurnik sie jeszcze buduje")
	_check(state.construction_progress("coop") > 0.85, "postep budowy rosnie")
	var po := _advance(state, 40.0 * scale)
	_check((po.get("built", []) as Array).has("coop"), "symulacja zglasza skonczona budowe")
	_check(state.coop_level == 1 and not state.is_building("coop"), "po budowie kurnik ma poziom 2")
	# Zapis w trakcie budowy i dokonczenie jej w tle. Magazyn rownolegly
	# skonczyl sie razem z kurnikiem (tyle samo minut), wiec zamawiamy nastepny.
	_check(state.storage_level == 1, "rownolegly magazyn tez skonczony")
	_empty_storage(Game.state)
	_check(Game.upgrade_building("storage"), "kolejna budowa magazynu rusza")
	_check(state.is_building("storage"), "magazyn sie buduje")
	var zostalo := state.construction_left("storage")
	var wczytany: FarmState = SaveGame.from_dict(SaveGame.to_dict(state))["state"]
	_check(wczytany.is_building("storage") and absf(wczytany.construction_left("storage") - zostalo) < 0.01,
			"budowa przezywa zapis")
	var tlo := _advance(wczytany, (zostalo + 5.0) * scale, true)
	_check((tlo.get("built", []) as Array).has("storage") and wczytany.storage_level == 2,
			"budowa konczy sie takze w tle")
	var stary := SaveGame.to_dict(state)
	stary.erase("construction")
	var ze_starego: FarmState = SaveGame.from_dict(stary)["state"]
	_check(ze_starego.construction.is_empty(), "stary zapis bez budow wczytuje sie czysto")
	Game.new_game()


## 12.19: wszystkie czasy w czasie ziemskim.
func _test_real_time_texts() -> void:
	_check(NumberFormat.duration(30.0) == "30 s", "30 s")
	_check(NumberFormat.duration(600.0) == "10 min", "10 min")
	_check(NumberFormat.duration(3600.0 * 3 + 300.0) == "3 godz. 5 min", "3 godz. 5 min")
	_check(NumberFormat.duration(86400.0 + 3600.0 * 4) == "1 dzień 4 godz.", "1 dzien")
	_check(NumberFormat.duration(86400.0 * 2) == "2 dni", "2 dni")
	_check(NumberFormat.clock(247.0) == "4:07", "zegar 4:07")
	_check(NumberFormat.clock(3750.0) == "1:02:30", "zegar 1:02:30")
	var csv := FileAccess.get_file_as_string("res://data/strings.csv")
	_check(not csv.contains("na dzień\""), "zadnego 'na dzien' gospodarstwa w napisach")
	_check(not csv.contains("PANEL_DAYS"), "licznik dni gospodarstwa usuniety")


## 14.2.0 (LS1, wlasciciel 1.12): lis przywolany kilka razy z rzedu nie
## przeszedl przez plot 50%. Sprawdzamy na 2000 podejsciach: w dzien
## zatrzymuje plot (~50%), w nocy kurnik (szansa wg poziomu kurnika) -
## i wtedy komunikat musi mowic o kurniku, nie o plocie.
func _test_fox_fence_odds() -> void:
	var state := FarmState.from_start_config(GameData.balance().get("start", {}))
	state.guard_level = 4
	_check(absf(state.fox_block_chance() - 0.4) < 0.001, "LS1 A (15.3.0): plot poziom 5 = 40%")
	var trials := 2000
	for night: int in [0, 1]:
		Daylight.force = night
		var blocked := 0
		var at_night := 0
		for i in trials:
			var out := Simulation.advance(FarmState.new(), 0.0)
			for key: String in out.keys():
				if typeof(out[key]) == TYPE_INT:
					out[key] = 0
			Simulation._fox_at_fence(state, out, 100, true)
			blocked += int(out["fox_blocked"])
			at_night += int(out.get("fox_blocked_night", 0))
			state.fox_visit_left = 0.0
			state.fox_kill_left = 0
		var want := state.night_coop_block() if night == 1 else state.fox_block_chance()
		var ratio := float(blocked) / trials
		_check(absf(ratio - want) < 0.05, "LS1: %s zatrzymuje %.0f%% (oczekiwane %.0f%%)" % [
				"kurnik w nocy" if night == 1 else "plot w dzien", ratio * 100.0, want * 100.0])
		_check((at_night == blocked) if night == 1 else (at_night == 0), "LS1: komunikat noc / dzien")
	Daylight.force = 0


## 14.2.0 (ZW1, wlasciciel 1.12): zwloki od lisa / zarazy lezace doba zegara
## (domyslne tempo) wywoluja zaraze - TAKZE przy zaszczepionym stadzie.
## Zwloki z glodu nie. Pochowane - nic.
func _test_corpse_plague() -> void:
	var hist := Czas.history()
	Czas.set_history([Czas.file_settings()], false)
	var hens: Array[String] = []
	for i in 12:
		hens.append("leghorn")
	var farm := _fresh_state(hens, 100.0)
	for hen: Chicken in farm.chickens:
		hen.vaccinated = true
	farm.corpses.append(Corpse.create("leghorn", Vector2(100, 100), "fox"))
	var hour := 3600.0 * Czas.factor("zwloki")
	var out := _empty_out()
	# 14.6.0 (CZ1): zaraza po 12 h, ostrzezenie 1,5 h wczesniej.
	Simulation._corpses_spread(farm, 10.0 * hour, out, 1 << 30)
	_check(int(out.get("corpse_warning", 0)) == 0 and not farm.outbreak_on, "ZW1: po 10 h nic")
	Simulation._corpses_spread(farm, 1.0 * hour, out, 1 << 30)
	_check(int(out.get("corpse_warning", 0)) == 1 and not farm.outbreak_on, "ZW1: po 11 h ostrzezenie, jeszcze bez zarazy")
	Simulation._corpses_spread(farm, 2.5 * hour, out, 1 << 30)
	_check(farm.outbreak_on and int(out.get("corpse_plague", 0)) == 1 and farm.sick_count() > 0,
			"ZW1: po dobie zaraza mimo szczepienia (chore: %d)" % farm.sick_count())
	_check(farm.outbreak_pierce, "ZW1: ognisko przebija szczepienie")
	var saved: FarmState = SaveGame.from_dict(SaveGame.to_dict(farm))["state"]
	_check(saved.outbreak_pierce and saved.corpses[0].plague_done and saved.corpses[0].cause == "fox",
			"ZW1: stan zwlok i ogniska w zapisie")
	# Zwloki z glodu - nie roznosza; pochowane od lisa - nic.
	var glod := _fresh_state(hens, 100.0)
	glod.corpses.append(Corpse.create("leghorn", Vector2(100, 100), "hunger"))
	var out2 := _empty_out()
	Simulation._corpses_spread(glod, 30.0 * hour, out2, 1 << 30)
	_check(not glod.outbreak_on, "ZW1: zwloki z glodu nie roznosza zarazy")
	var lis := Corpse.create("leghorn", Vector2.ZERO, "fox")
	_check(is_inf(lis.total_seconds()) and lis.progress() == 0.0, "ZW1: zwloki od lisa nie znikaja same")
	Czas.set_history(hist, false)
	# --- A13: Paruvex - telefon, przyjazd 10-30 min, 1 zl za kure ---
	var stary := Game.state
	Game.new_game()
	Game.state.corpses.append(Corpse.create("leghorn", Vector2.ZERO, "fox"))
	Game.state.corpses.append(Corpse.create("leghorn", Vector2.ZERO, "disease"))
	Game.state.corpses.append(Corpse.create("leghorn", Vector2.ZERO, "hunger"))
	var t0 := Time.get_unix_time_from_system()
	var hist_p := Czas.history()
	Czas.set_history([Czas.file_settings()], false)
	_check(Game.call_paruvex(), "A13: telefon do Janusza")
	Czas.set_history(hist_p, false)
	var eta := Game.state.paruvex_eta - t0
	_check(eta >= 19.0 and eta <= 61.0, "A13/PV3: przyjazd w 20-60 s (%.0f s)" % eta)
	_check(not Game.call_paruvex(), "A13: drugi telefon nic nie zamawia")
	var zapis: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(is_equal_approx(zapis.paruvex_eta, Game.state.paruvex_eta), "A13: zamowienie w zapisie")
	var kasa := Game.state.money
	Game.state.paruvex_eta = t0 - 1.0
	Game._check_paruvex(false)
	_check(Game.state.corpses.is_empty() and is_equal_approx(Game.state.money - kasa, 3.0)
			and Game.state.paruvex_eta == 0.0, "A13: Janusz zabral 3 kury, +3 zl")
	# 14.9.0 (PV4): na zywo auto stoi 5 min i laduje po jednej.
	for i in 4:
		Game.state.corpses.append(Corpse.create("leghorn", Vector2(500, 1200), "disease"))
	Game.state.paruvex_eta = Time.get_unix_time_from_system() - 1.0
	var pv_money := Game.state.money
	Game._check_paruvex(true)
	_check(Game.paruvex_loading() and Game.state.corpses.size() == 4, "PV4: auto przyjechalo, jeszcze nic nie zabralo")
	Game._paruvex_loading_tick(Game.PARUVEX_DRIVE_SECONDS + 0.1)
	_check(Game.state.corpses.size() == 3, "PV4: pierwsza kura zaladowana (%d)" % Game.state.corpses.size())
	_check(is_equal_approx(Game.paruvex_stand_seconds(), 300.0), "PV4: postoj 5 min")
	Game._paruvex_loading_tick(400.0)
	_check(not Game.paruvex_loading() and Game.state.corpses.is_empty()
			and is_equal_approx(Game.state.money - pv_money, 4.0), "PV4: po postoju wszystko zabrane, +4 zl")
	# 14.9.0 (PZ2): pies - ile zostalo zycia.
	Game.state.dog_level = 5
	Game.state.dog_life = 1000.0
	Game.state.dog_age = 400.0
	_check(is_equal_approx(Game.dog_life_left(), Czas.to_real("pies", 600.0)), "PZ2: psu zostalo 600 s natury")
	Game.state.dog_level = 0
	_check(not Game.state.journal.is_empty() and str(Game.state.journal[-1][1]).contains("Paruvex"),
			"C3: odbior Paruvex w dzienniku")
	# --- C3: dziennik - 7 dni, limit, zapis ---
	var teraz := Time.get_unix_time_from_system()
	Game.state.journal.clear()
	Game.journal("stary wpis", teraz - 8.0 * 86400.0)
	Game.journal("nowy wpis")
	_check(Game.state.journal.size() == 1 and str(Game.state.journal[0][1]) == "nowy wpis",
			"C3: wpisy starsze niz 7 dni znikaja")
	for i in FarmState.JOURNAL_MAX + 20:
		Game.journal("wpis %d" % i)
	_check(Game.state.journal.size() == FarmState.JOURNAL_MAX, "C3: limit wpisow")
	var dz: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(dz.journal.size() == FarmState.JOURNAL_MAX and str(dz.journal[-1][1]) == Game.state.journal[-1][1],
			"C3: dziennik w zapisie")
	Game.state.journal.clear()
	Game.state.money = 1000.0
	Game.state.journal_batch.clear()
	Game.buy_feed(0, 1)
	Game.buy_feed(0, 1)
	_check(Game.state.journal.is_empty(), "DZ1: handel czeka w paczce (bez spamu)")
	Game.journal_flush_batches(true)
	_check(Game.state.journal.size() == 1 and str(Game.state.journal[-1][1]).contains("paszę"),
			"C3/DZ1: dwa kupna paszy = jeden wpis")
	# DZ1: 50 sprzedanych kur = jeden wpis, drobny; wazne przezywaja limit.
	Game.state.journal.clear()
	for i in 50:
		Game.journal_batch("sold_hen", "Leghorn", 1, 10.0)
	Game.journal("lis zabral kury")
	_check(Game.state.journal.size() == 1, "DZ1: paczka jeszcze otwarta")
	Game.journal_flush_batches(true)
	var sprzedaz: Array = Game.state.journal.filter(func(e: Array) -> bool: return str(e[1]).contains("Sprzedano kury"))
	_check(sprzedaz.size() == 1 and str(sprzedaz[0][1]).contains("50") and int(sprzedaz[0][2]) == 0,
			"DZ1: 50 kur w jednym drobnym wpisie (%s)" % str(sprzedaz))
	Game.state.journal.clear()
	Game.journal("wazne: zaraza", teraz - 3600.0)
	for i in FarmState.JOURNAL_MAX + 30:
		Game.journal("drobny %d" % i, -1.0, false)
	_check(str(Game.state.journal[0][1]) == "wazne: zaraza" and Game.state.journal.size() == FarmState.JOURNAL_MAX,
			"DZ1: przy limicie znikaja drobne, wazne zostaja")
	var dz2: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(int(dz2.journal[0][2]) == 1 and int(dz2.journal[-1][2]) == 0, "DZ1: waznosc wpisu w zapisie")
	Game.state.journal.clear()
	# --- A12b: lis / zaraza na wszystkie fermy - kazda ferma raz ---
	Game.state.fox_visit_left = 0.0
	Game.state.fox_lurk_left = 0.0
	Czas.global_actions = {"lis": Time.get_unix_time_from_system() - 10.0}
	Game._run_global_actions()
	_check(Game.state.fox_lurk_left > 0.0, "A12b: lis na wszystkie fermy przychodzi")
	Game.state.fox_lurk_left = 0.0
	Game._run_global_actions()
	_check(Game.state.fox_lurk_left <= 0.0, "A12b: ta sama akcja tylko raz")
	Czas.global_actions = {"zaraza": Time.get_unix_time_from_system() - 7.0 * 3600.0}
	Game._run_global_actions()
	_check(not Game.state.outbreak_on, "A12b: akcja starsza niz 6 h przepada")
	# --- WD1: wiadomosc admina - globalna raz, na ferme raz (id wiersza) ---
	Game.state.journal.clear()
	Czas.global_actions = {"wiadomosc": {"at": Time.get_unix_time_from_system() - 60.0, "text": "Witajcie"}}
	Game._run_global_actions()
	Game._run_global_actions()
	var wiad: Array = Game.state.journal.filter(func(e: Array) -> bool: return str(e[1]).contains("Witajcie"))
	_check(wiad.size() == 1 and int(wiad[0][2]) == 1, "WD1: wiadomosc globalna raz, jako wazna")
	var wiersz := {"id": "wiadomosc_%s_000000_1" % Cloud.player_id, "kind": "wiadomosc",
			"payload": {"text": "Tylko do ciebie", "amount": 0}}
	var kasa_wd := Game.state.money
	Game._on_transfers([wiersz])
	Game._on_transfers([wiersz])
	wiad = Game.state.journal.filter(func(e: Array) -> bool: return str(e[1]).contains("Tylko do ciebie"))
	_check(wiad.size() == 1 and is_equal_approx(kasa_wd, Game.state.money), "WD1: wiadomosc na ferme raz, bez pieniedzy")
	# --- UR2 / EV1: urodziny - druga paczka tylko z resetem, koniec eventow ---
	Game.birthday_set(true, "")
	var ur_hens := Game.state.chickens.size()
	var ur_first := Game.birthday_open()
	Game.birthday_set(false)
	Game.birthday_set(true, "")
	_check(ur_first == 36 and Game.birthday_open() == 0 and Game.state.chickens.size() == ur_hens + 36,
			"UR2: ponowne urodziny bez drugiej paczki")
	Game._on_order("koniec_urodzin", Time.get_unix_time_from_system() - 5.0, {"admin": true})
	_check(not Game.state.birthday_on and Game.state.chickens.size() == ur_hens + 36,
			"UR2: koniec urodzin z panelu admina, kury zostaja")
	Game.birthday_set(true, "")
	Game.state.birthday_since = Time.get_unix_time_from_system() - 100.0
	Czas.global_actions = {"koniec_eventow": Time.get_unix_time_from_system() - 50.0}
	Game._run_global_actions()
	_check(not Game.state.birthday_on, "EV1: Wylacz wszystkie eventy wylacza urodziny")
	Game.birthday_set(true, "")
	Game._run_global_actions()
	_check(Game.state.birthday_on, "EV1: urodziny wlaczone PO kliknieciu zostaja")
	Game.birthday_set(false)
	Czas.global_actions = {}
	Daylight.global_force = 1
	var lokalny := Daylight.force
	Daylight.force = -1
	_check(Daylight.is_night(Time.get_unix_time_from_system()), "A12b: noc na wszystkich fermach")
	Daylight.global_force = -1
	Daylight.force = lokalny
	Game.state = stary


## 14.2.0 (PN1): PIN fermy - ferma z PIN-em czeka na PIN, zly PIN nie
## wczytuje, 5 zlych = blokada, dobry wczytuje i urzadzenie go pamieta.
func _test_pin() -> void:
	var stary := Game.state
	var kod_przed := Cloud.player_id
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.PIN_PATH))
	var zdalna := _fresh_state(["leghorn", "leghorn", "leghorn"], 100.0)
	zdalna.money = 1234.0
	var payload := SaveGame.to_dict(zdalna)
	Game.pin_check_in_tests = true
	Game._force_pull = true
	Game._restore_code = "424242"
	var wymagany := []
	var cb := func(code: String) -> void: wymagany.append(code)
	Events.pin_required.connect(cb)
	Game._on_cloud_pulled(payload, true, "424242")
	_check(Cloud.player_id == kod_przed and not Game._pin_wait.is_empty(), "PN1: ferma czeka na sprawdzenie PIN-u")
	var sol := "abcd1234"
	Game._on_pin_fetched("424242", {"hash": Game.pin_hash(sol, "1357"), "salt": sol}, true)
	_check(wymagany == ["424242"], "PN1: gra pyta o PIN")
	_check(not Game.submit_pin("424242", "0000") and Cloud.player_id == kod_przed, "PN1: zly PIN nie wczytuje")
	for i in 3:
		Game.submit_pin("424242", "0000")
	Game.submit_pin("424242", "0000")
	_check(Game.pin_lock_left("424242") > 800.0, "PN1: 5 zlych prob = blokada")
	_check(not Game.submit_pin("424242", "1357"), "PN1: w czasie blokady nawet dobry PIN nie wchodzi")
	var store := Game._pin_store()
	store["fails"] = {}
	Game._pin_save(store)
	_check(Game.submit_pin("424242", "1357") and Cloud.player_id == "424242"
			and is_equal_approx(Game.state.money, 1234.0), "PN1: dobry PIN wczytuje ferme")
	_check(String((Game._pin_store()["known"] as Dictionary).get("424242", "")) != "", "PN1: urzadzenie pamieta PIN")
	# Drugi raz na tym urzadzeniu - bez pytania.
	wymagany.clear()
	Game._force_pull = true
	Game._restore_code = "424242"
	Game._on_cloud_pulled(payload, true, "424242")
	Game._on_pin_fetched("424242", {"hash": Game.pin_hash(sol, "1357"), "salt": sol}, true)
	_check(wymagany.is_empty() and Game._pin_wait.is_empty(), "PN1: znany PIN - bez pytania")
	# Ferma bez PIN-u - bez pytania.
	Game._force_pull = true
	Game._restore_code = "434343"
	Game._on_cloud_pulled(payload, true, "434343")
	Game._on_pin_fetched("434343", {}, true)
	_check(Cloud.player_id == "434343" and wymagany.is_empty(), "PN1: ferma bez PIN-u wczytuje sie od razu")
	# 14.2.3: ferma admina tez wymaga PIN-u.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.PIN_PATH))
	wymagany.clear()
	Game._force_pull = true
	Game._restore_code = Game.ADMIN_CODE
	Game._on_cloud_pulled(payload, true, Game.ADMIN_CODE)
	Game._on_pin_fetched(Game.ADMIN_CODE, {"hash": Game.pin_hash(sol, "1357"), "salt": sol}, true)
	_check(wymagany == [Game.ADMIN_CODE] and Cloud.player_id != Game.ADMIN_CODE,
			"14.2.3: ferma admina z PIN-em pyta o PIN")
	Game.cancel_pin()
	# 14.2.2: klawiatura PIN-u - 4 pola, OK po 4 cyfrach.
	var kp := CodeKeypad.new()
	kp.code_length = Game.PIN_LENGTH
	add_child(kp)
	for d: String in ["1", "1", "2", "0", "5"]:
		kp._type(d)
	var shown := kp._display.text.replace(" ", "")
	_check(kp.code() == "1120" and shown == "1120" and not kp._accept.disabled,
			"14.2.2: PIN - 4 pola, piata cyfra nie wchodzi, OK aktywne (%s)" % kp._display.text)
	kp.queue_free()
	Events.pin_required.disconnect(cb)
	Game.pin_check_in_tests = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.PIN_PATH))
	Cloud.use_new_player_id(kod_przed)
	Game.state = stary


## 15.0.0 (KW1, wlasciciel 13-14.12): cechy ptakow, para rozplodowa, jaja
## zaplodnione, dziedziczenie, starosc, odpornosc, Stado, zapis v14.
func _test_kw1_birds() -> void:
	var tr_cfg: Dictionary = GameData.balance()["traits"]
	# Cechy startowe 1-3.
	var start_ok := true
	for i in 200:
		for v: Variant in BirdTraits.roll_start():
			if int(v) < 1 or int(v) > 3:
				start_ok = false
	_check(start_ok, "KW1: kupione ptaki maja cechy 1-3")
	# 15.3.1 (KR4): szansa na wyzszy poziom maleje rowno od 1/3 (1+1) do 2% (19+19).
	_check(absf(BirdTraits.up_chance(1) - 1.0 / 3.0) < 0.001 and absf(BirdTraits.up_chance(19) - 0.02) < 0.001
			and absf(BirdTraits.up_chance(10) - 0.1768) < 0.001, "KR4: wyzej - 1+1 33%%, 10+10 17,7%%, 19+19 2%%")
	var w33 := BirdTraits.weights(3, 3)
	_check(w33.size() == 3 and absf(float(w33[2]) - 1.0 / 3.0) < 0.001 and absf(float(w33[4]) - BirdTraits.up_chance(3)) < 0.001,
			"KR4: 3+3 - nizej 1/3, wyzej %.1f%%, reszta 3 (%s)" % [BirdTraits.up_chance(3) * 100.0, str(w33)])
	var w11 := BirdTraits.weights(1, 1)
	_check(w11.size() == 2 and absf(float(w11[2]) - 1.0 / 3.0) < 0.001 and absf(float(w11[1]) - 2.0 / 3.0) < 0.001,
			"KR4: 1+1 - 1/3 na 2, 2/3 na 1")
	var w1919 := BirdTraits.weights(19, 19)
	_check(absf(float(w1919[20]) - 0.02) < 0.001 and absf(float(w1919[18]) - 1.0 / 3.0) < 0.001,
			"KR4: 19+19 - 2%% na 20, 1/3 na 18 (%s)" % str(w1919))
	var w2020 := BirdTraits.weights(20, 20)
	_check(not w2020.has(21) and BirdTraits.level_max() == 20, "KR4: poziom 20 to maksimum")
	var w64 := BirdTraits.weights(6, 4)
	_check(w64.size() == 2 and absf(float(w64[5]) - BirdTraits.up_chance(4)) < 0.001, "KR4: 6+4 - 5 z szansa jak 4+4 (%s)" % str(w64))
	var h1919 := {}
	for i in 20000:
		var v19 := BirdTraits.roll_child(19, 19)
		h1919[v19] = int(h1919.get(v19, 0)) + 1
	_check(h1919.keys().all(func(k: int) -> bool: return k >= 18 and k <= 20)
			and int(h1919.get(20, 0)) > 250 and int(h1919.get(20, 0)) < 560,
			"KR4: 19+19 w praktyce ok. 2%% na 20 (%s)" % str(h1919))
	_check(BirdTraits.outcomes(10, 2) == [3] or not BirdTraits.outcomes(10, 2).is_empty(), "KR4: rodzice 10 i 2 - zawsze jest wynik")
	# 15.3.0 (wlasciciel 21.12): skok tylko o 1 - nigdy powyzej slabszego rodzica + 1.
	var jump_ok := true
	for a in range(1, 21):
		for b in range(1, 21):
			for v: Variant in BirdTraits.weights(a, b):
				if int(v) > mini(a, b) + 1 or int(v) < 1 or int(v) > 20:
					jump_ok = false
	_check(jump_ok, "15.3.0: zadna para nie daje wiecej niz slabszy rodzic + 1")
	var top := true
	for i in 500:
		var c := BirdTraits.inherit([20, 20, 1], [20, 20, 1])
		if int(c[0]) > 20 or int(c[2]) < 1 or int(c[0]) < 19:
			top = false
	_check(top, "KR4: cechy zostaja w 1-20")
	var tcfg: Dictionary = GameData.balance()["traits"]
	var keep_rpl: Variant = tcfg.get("resist_per_level")
	tcfg["resist_per_level"] = 0.05
	_check(is_equal_approx(BirdTraits.resist_chance([1, 1, 10]), 0.45) and is_equal_approx(BirdTraits.resist_chance([1, 1, 20]), 0.9)
			and is_equal_approx(BirdTraits.resist_chance([1, 1, 15]), 0.675), "KR4: odpornosc 10 = 45%%, 15 = 67,5%%, 20 = 90%% (%.4f %.4f %.4f)" % [
			BirdTraits.resist_chance([1, 1, 10]), BirdTraits.resist_chance([1, 1, 15]), BirdTraits.resist_chance([1, 1, 20])])
	tcfg["resist_per_level"] = keep_rpl
	_check(is_equal_approx(BirdTraits.resist_chance([1, 1, 1]), 0.0), "KW1: odpornosc 1 = brak ochrony")

	# Para rozplodowa: tylko kura z pary znosi zaplodnione, z cechami po parze.
	var seconds := float(GameData.breed("leghorn").get("egg_seconds", 0.0))
	var farm := _laying_state(["leghorn", "leghorn"], 10000.0)
	farm.ensure_bird_ids()
	var cock: Chicken = null
	var hens: Array[Chicken] = []
	for b: Chicken in farm.chickens:
		b.vaccinated = true
		if b.is_rooster:
			cock = b
		else:
			hens.append(b)
	cock.traits = [5, 5, 5]
	hens[0].traits = [5, 5, 5]
	var no_pair := _advance(farm, seconds * 3.0)
	_check(int(no_pair.get("fert_laid", 0)) == 0 and farm.fert_ground.is_empty(),
			"KW1: bez pary nie ma jaj zaplodnionych")
	farm.set_pair_member(cock)
	farm.set_pair_member(hens[0])
	_check(farm.pair_birds("leghorn").size() == 2 and farm.in_pair(hens[0]) and not farm.in_pair(hens[1]),
			"KW1: para ustawiona (kogut + kura)")
	farm.eggs_on_ground.clear()
	var with_pair := _advance(farm, seconds * 3.0)
	var fert_keys := farm.eggs_on_ground.count(FarmState.FERT_PREFIX + "leghorn")
	var list: Array = farm.fert_ground.get("leghorn", [])
	_check(int(with_pair.get("fert_laid", 0)) >= 2 and fert_keys == list.size() and fert_keys >= 2,
			"KW1: kura z pary znosi jaja zaplodnione na wybieg (%d)" % fert_keys)
	_check(int(with_pair["eggs_laid"]) >= 2, "KW1: druga kura dalej znosi jaja na sprzedaz")
	_check(list.all(func(t: Array) -> bool: return t.is_empty()),
			"15.2.2: jajo zaplodnione nie niesie cech (losuje je wyklucie)")
	# Zbieranie zaplodnionego jajka -> magazyn zaplodnionych.
	var stary := Game.state
	Game.state = farm
	var before_eggs := farm.egg_count()
	var first: Array = (list[0] as Array).duplicate()
	_check(Game.collect_egg_of_breed(FarmState.FERT_PREFIX + "leghorn", false), "KW1: jajo zaplodnione zebrane")
	_check(farm.fert_count("leghorn") == 1 and farm.egg_count() == before_eggs
			and int(farm.fert_eggs["leghorn"]) == 1,
			"KW1: zebrane trafia do zaplodnionych z cechami, nie do sprzedazy")
	# Inkubator -> piskle -> dorosly z tymi samymi cechami i numerem.
	_check(Game.incubate("leghorn") and (farm.incubating[0] as EggBatch).traits == first, "KW1: do inkubatora z cechami")
	var batch: EggBatch = farm.incubating[0]
	batch.elapsed = batch.total_seconds()
	# 15.2.2: liczy sie para z chwili WYKLUCIA (nie ta, ktora zniosla jajo).
	cock.traits = [8, 8, 8]
	hens[0].traits = [8, 8, 8]
	Simulation._advance_incubator(farm, 0.001)
	_check(farm.chicks.size() == 1 and (farm.chicks[0] as Chick).traits.all(
			func(v: int) -> bool: return v >= 7 and v <= 9),
			"15.2.2: piskle po parze z chwili wyklucia (8+8 -> 7-9): %s" % [(farm.chicks[0] as Chick).traits])
	first = (farm.chicks[0] as Chick).traits.duplicate()
	var ch: Chick = farm.chicks[0]
	ch.grown = ch.total_seconds()
	var ids_before := farm.next_bird_id
	Simulation._advance_chicks(farm, 0.001)
	var adult: Chicken = farm.chickens[farm.chickens.size() - 1]
	_check(adult.traits == first and adult.id == ids_before and adult.age == 0.0 and adult.life > 0.0,
			"KW1: dorosly ptak z cechami, numerem i zyciem")
	# Offline: zaplodnione prosto do magazynu.
	farm.fert_eggs.clear()
	_advance(farm, seconds * 3.0, true)
	_check(farm.fert_count("leghorn") >= 2, "KW1: offline zaplodnione ida do magazynu")
	# 15.0.5 (JZ4): jeden limit - pojemnosc magazynu, wspolna dla wszystkich jaj.
	farm.eggs.clear()
	farm.egg_ages.clear()
	farm.fert_eggs.clear()
	var cap := farm.egg_capacity()
	for i in 100:
		farm.add_fert("leghorn", [1, 1, 1])
	_check(farm.fert_count("leghorn") == 100 and farm.egg_room() == cap - 100,
			"JZ4: bez limitu na rase, zaplodnione zajmuja miejsce w magazynie")
	farm.add_egg("leghorn", cap)
	_check(farm.egg_count() == cap - 100 and farm.egg_room() == 0, "JZ4: zwykle jaja do wspolnej pojemnosci")
	_check(not farm.add_fert("leghorn", [1, 1, 1]), "JZ4: pelny magazyn - zaplodnione tez sie nie mieszcza")
	farm.eggs.clear()
	farm.egg_ages.clear()
	farm.fert_eggs.clear()
	# 15.3.8: stary zapis (lista pustych wpisow) -> liczba; nowy zapis to liczba.
	var old_fert := SaveGame.to_dict(farm)
	old_fert["fert_eggs"] = {"leghorn": [[], [], []]}
	var conv: FarmState = SaveGame.from_dict(old_fert)["state"]
	_check(conv.fert_count("leghorn") == 3, "15.3.8: stara lista zaplodnionych -> liczba 3")
	conv.add_fert("leghorn")
	_check(int(SaveGame.to_dict(conv)["fert_eggs"]["leghorn"]) == 4, "15.3.8: zapis trzyma liczbe")
	conv.take_fert("leghorn"); conv.take_fert("leghorn"); conv.take_fert("leghorn"); conv.take_fert("leghorn")
	_check(conv.fert_count("leghorn") == 0 and not conv.fert_eggs.has("leghorn"), "15.3.8: ostatnie jajo zabrane")

	# Sprzedaz najslabszego, ochrona ulubionych i pary.
	var shop := _fresh_state(["rhode", "rhode", "rhode"], 1000.0)
	shop.chickens.append(Chicken.create_rooster("rhode"))
	shop.ensure_bird_ids()
	shop.chickens[0].traits = [1, 1, 1]
	shop.chickens[1].traits = [5, 5, 5]
	shop.chickens[2].traits = [9, 9, 9]
	shop.chickens[0].fav = true
	Game.state = shop
	var weak_id := shop.chickens[1].id
	Game.sell_hen("rhode")
	_check(shop.bird_by_id(weak_id) == null and shop.chickens[0].fav,
			"KW1: sprzedaz idzie od najslabszego, ulubiony zostaje")
	Game.toggle_pair(shop.chickens[1].id)
	_check(shop.in_pair(shop.chickens[1]), "KW1: przycisk Para wklada do pary")
	# 15.0.3: druga kura nie wypiera pierwszej - najpierw trzeba ja wyjac.
	var refused := [0]
	var on_ref := func(_b: int, _h: int) -> void: refused[0] += 1
	Events.pair_refused.connect(on_ref)
	_check(not Game.toggle_pair(shop.chickens[0].id) and refused[0] == 1
			and shop.in_pair(shop.chickens[1]) and not shop.in_pair(shop.chickens[0]),
			"15.0.3: zajete miejsce w parze - odmowa, para bez zmian")
	Events.pair_refused.disconnect(on_ref)
	# 15.3.1 (PR2): zamiana w parze jednym dotknieciem (po "Tak").
	var swap_target: Chicken = null
	var swap_holder: Chicken = null
	for sb: Chicken in Game.state.chickens:
		var hd := Game.pair_holder(sb)
		if hd != null and not Game.state.in_pair(sb) and sb.breed_id == hd.breed_id:
			swap_target = sb
			swap_holder = hd
			break
	if swap_target != null:
		Game.swap_pair(swap_target.id)
		_check(Game.state.in_pair(swap_target) and not Game.state.in_pair(swap_holder),
				"PR2: zamiana w parze - nowy w parze, stary wychodzi")
		Game.swap_pair(swap_holder.id)
	_check(Game.sell_hen("rhode") == 0.0 and shop.hens_of_breed("rhode") == 2,
			"KW1: ulubiony i para nie ida przy zwyklej sprzedazy")
	# 15.0.4 (OS1): ulubiony i para - sprzedaz zablokowana, okienko z wyjasnieniem.
	var alerts := [0]
	var on_alert := func(_t: String, m: String) -> void:
		if m.contains("#"):
			alerts[0] += 1
	Events.alert.connect(on_alert)
	var fav_id := shop.chickens[0].id
	_check(Game.sell_bird(fav_id) == 0.0 and shop.bird_by_id(fav_id) != null and alerts[0] == 1,
			"OS1: ulubionego nie da sie sprzedac ze Stada - okienko")
	Game.toggle_fav(fav_id)
	_check(Game.sell_bird(fav_id) > 0.0 and shop.bird_by_id(fav_id) == null, "OS1: po zdjeciu gwiazdki sprzedany")
	var pair_hen := shop.chickens[0]
	_check(Game.sell_bird(pair_hen.id) == 0.0 and alerts[0] == 2, "OS1: ptak z pary zablokowany")
	_check(Game.protected_line(pair_hen).contains("wyjmij ją z pary"), "OS1: tekst mowi, jak odblokowac")
	# Chory ptak z pary - tez chroniony (moze wyzdrowiec).
	pair_hen.sick = true
	_check(not Game.cull_hen("rhode") and shop.bird_by_id(pair_hen.id) != null and alerts[0] == 3,
			"OS1: chorego z pary nie oddasz do McDonalda bez odblokowania")
	Game.toggle_pair(pair_hen.id)
	_check(Game.cull_hen("rhode") and shop.bird_by_id(pair_hen.id) == null, "OS1: po wyjeciu z pary - McDonald")
	Events.alert.disconnect(on_alert)
	Game.state = stary

	# Starosc: po zyciu ptak pada - zwloki na wybiegu.
	var old := _fresh_state(["leghorn", "leghorn"], 1000.0)
	old.chickens[0].life = 100.0
	old.chickens[0].age = 99.999
	old.chickens[1].life = 1.0e15
	var old_out := _advance(old, 30.0)
	_check(int(old_out.get("died_old", 0)) == 1 and old.chickens.size() == 1
			and old.corpses.size() == 1 and old.corpses[0].cause == "old",
			"KW1: ptak umiera ze starosci i zostawia zwloki")
	_check(not old.corpses[0].spreads_plague(), "KW1: zwloki ze starosci nie roznosza zarazy")

	# Odpornosc: przy wysokiej czesc kur nie lapie zarazy.
	var keep_resist := float(tr_cfg["resist_per_level"])
	tr_cfg["resist_per_level"] = 0.1
	var res := _herd(60)
	for b: Chicken in res.chickens:
		b.traits = [1, 1, 10]
	_past_grace(res)
	Simulation._start_outbreak(res, _empty_out(), 1 << 30)
	var res_out := _empty_out()
	res_out["got_sick"] = 0
	for i in 200:
		Simulation._spread_outbreak(res, res_out, 1 << 30, 100000.0)
	_check(int(res_out.get("resisted", 0)) > 10, "KW1: odporne kury nie lapia zarazy (%d)" % int(res_out.get("resisted", 0)))
	tr_cfg["resist_per_level"] = keep_resist

	# Zapis v14 i stary zapis v13.
	var st := _laying_state(["marans", "marans"], 500.0)
	st.ensure_bird_ids()
	st.chickens[0].traits = [7, 8, 9]
	st.chickens[0].fav = true
	st.chickens[0].age = 123.0
	st.set_pair_member(st.chickens[0])
	st.set_pair_member(st.chickens[2])
	st.add_fert("marans", [2, 3, 4])
	st.eggs_on_ground.append(FarmState.FERT_PREFIX + "marans")
	st.fert_ground["marans"] = [[6, 6, 6]]
	var data := SaveGame.to_dict(st)
	_check(int(data["version"]) == 15, "15.3.8: zapis w wersji 15")
	var back: FarmState = SaveGame.from_dict(JSON.parse_string(JSON.stringify(data)))["state"]
	var b0 := back.bird_by_id(st.chickens[0].id)
	_check(b0 != null and b0.traits == [7, 8, 9] and b0.fav and is_equal_approx(b0.age, 123.0)
			and is_equal_approx(b0.life, st.chickens[0].life), "KW1: cechy, ulubiony, wiek i zycie po odczycie")
	_check(back.pair_birds("marans").size() == 2 and back.fert_count("marans") == 1
			and (back.fert_ground["marans"] as Array).size() == 1
			and back.eggs_on_ground.has(FarmState.FERT_PREFIX + "marans"),
			"KW1: para i jaja zaplodnione po odczycie")
	var legacy := data.duplicate(true)
	legacy["version"] = 13
	for e: Dictionary in legacy["chickens"]:
		for k: String in ["id", "t", "age", "life", "fav"]:
			e.erase(k)
	legacy.erase("breed_pairs")
	legacy.erase("fert_eggs")
	legacy.erase("fert_ground")
	legacy.erase("next_bird_id")
	var old_back: FarmState = SaveGame.from_dict(legacy)["state"]
	var legacy_ok := not old_back.chickens.is_empty()
	var ids := {}
	for b: Chicken in old_back.chickens:
		if b.id <= 0 or ids.has(b.id) or b.age > b.life * 0.5 + 0.001 or b.life <= 0.0:
			legacy_ok = false
		ids[b.id] = true
		for v: Variant in b.traits:
			if int(v) < 1 or int(v) > 3:
				legacy_ok = false
	_check(legacy_ok, "KW1: stary zapis - cechy 1-3, numery, wiek najwyzej polowa zycia")
	_check(old_back.eggs_on_ground.count(FarmState.FERT_PREFIX + "marans") == 0
			and old_back.eggs_on_ground.has("marans"),
			"KW1: jajo 'z:' bez cech po odczycie staje sie zwyklym jajkiem")


## 15.0.0: CO NOWEGO - tresc, nowa ferma bez okienka, zapis.
func _test_news() -> void:
	# Wersja okienka zmienia sie tylko przy nowym tekscie (inaczej gracze
	# zobaczyliby to samo drugi raz) - nie musi byc rowna wersji gry.
	_check(not NewsPanel.news_version().is_empty(), "CO NOWEGO: tekst ma wersje")
	_check(NewsPanel.news_text().contains("KONTA GRACZY") and NewsPanel.news_text().contains("POZIOMY 11 I 12"),
			"CO NOWEGO: opisuje konta i poziomy 11-12 (15.3.6)")
	var stary := Game.state
	Game.new_game()
	_check(not NewsPanel.should_show(), "CO NOWEGO: nowa ferma nie dostaje okienka")
	Game.state.news_seen = ""
	_check(NewsPanel.should_show(), "CO NOWEGO: stara ferma dostaje okienko")
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(back.news_seen == "", "CO NOWEGO: news_seen w zapisie")
	_check(FileAccess.get_file_as_string("res://PODRECZNIK_GRACZA.txt").contains("CO NOWEGO W WERSJI " + NewsPanel.news_version()),
			"CO NOWEGO: rozdzial w podreczniku gracza")
	Game.state = stary


## 15.0.4: RB1 przerwij rozbudowe, SK1 ograniczony skup, KL1 kalkulator.
func _test_1504() -> void:
	var stary := Game.state
	Game.new_game()
	var st := Game.state
	# RB1.
	st.money = 1.0e7
	var lvl := st.incubator_level
	var price := float(st.upgrade_entry("incubator").get("price", 0))
	var before := st.money
	_check(Game.upgrade_building("incubator") and st.is_building("incubator"), "RB1: rozbudowa ruszyla")
	_check(Game.can_cancel_upgrade("incubator") and is_equal_approx(Game.cancel_upgrade_refund("incubator"), price),
			"RB1: mozna przerwac, zwrot = zaplacona kwota")
	var back := Game.cancel_upgrade("incubator")
	_check(is_equal_approx(back, price) and is_equal_approx(st.money, before) and not st.is_building("incubator")
			and st.incubator_level == lvl, "RB1: pelny zwrot, poziom bez zmian, budynek dziala")
	_check(Game.cancel_upgrade("incubator") == 0.0, "RB1: nie ma czego przerwac - nic")
	Game.upgrade_building("coop")
	var saved: FarmState = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(st))))["state"]
	_check((saved.construction["coop"] as Array).size() == 3, "RB1: zaplacona kwota w zapisie")
	st.construction.erase("coop")
	st.ruins["storage"] = "damaged"
	st.construction["storage"] = [100.0, 100.0, 50.0]
	_check(not Game.can_cancel_upgrade("storage"), "RB1: odbudowy po pozarze nie przerywa sie")
	st.ruins.clear()
	st.construction.clear()

	# SK1.
	var keep_sw: Dictionary = Czas.switches.duplicate()
	st.eggs.clear()
	st.egg_ages.clear()
	st.add_egg("leghorn", 100)
	var full := FarmState.eggs_worth({"leghorn": 100})
	_check(Game.market_left() == -1 and is_equal_approx(Game.sale_worth({"leghorn": 100}), full),
			"SK1: wylaczony - bez limitu")
	var sw := Czas.switches.duplicate()
	sw["skup_limit"] = true
	Czas.set_switches(sw, false)
	var limit := Game.market_limit()
	st.market_day = Daylight.polish_day(Time.get_unix_time_from_system())
	st.market_sold = limit - 40
	_check(Game.market_left() == 40, "SK1: zostalo 40 po pelnej cenie")
	var expect := FarmState.egg_value("leghorn") * (40 + 60 * Game.market_share())
	var got := Game.sell_eggs(0)
	_check(is_equal_approx(got, expect) and Game.market_left() == 0,
			"SK1: 40 po pelnej, 60 po %d%% (%.2f vs %.2f)" % [int(Game.market_share() * 100), got, expect])
	st.market_day -= 1
	_check(Game.market_left() == limit, "SK1: nowa doba - limit od nowa")
	Czas.set_switches(keep_sw, false)

	# KL1.
	var base := Czas.settings_at()
	var a := EarningsCalc.all(base)
	_check(a.size() == 3 and float(a[0]["eggs"]) > 0.0 and float(a[2]["net"]) > float(a[0]["net"]),
			"KL1: trzy fermy, duza zarabia najwiecej")
	var faster := base.duplicate(true)
	(faster["tempo"] as Dictionary)["jaja"] = float((base["tempo"] as Dictionary).get("jaja", 1.0)) * 2.0
	var b := EarningsCalc.all(faster)
	_check(is_equal_approx(float(b[0]["eggs"]), float(a[0]["eggs"]) * 2.0), "KL1: 2x szybsze znoszenie = 2x jaja")
	_check(TempoSheet.calc_text(base, faster).contains("+100%"), "KL1: tabelka pokazuje +100%")
	Game.state = stary


## 15.0.5: JZ4 zbieranie jaj zaplodnionych, SO1 sortowanie Stada, ZY1 zycie.
func _test_1505() -> void:
	var stary := Game.state
	Game.new_game()
	var st := Game.state
	# JZ4: 70 zaplodnionych jednej rasy na wybiegu - wszystkie sie zbieraja.
	st.eggs.clear()
	st.egg_ages.clear()
	for i in 70:
		st.eggs_on_ground.append(FarmState.FERT_PREFIX + "leghorn")
		(st.fert_ground.get_or_add("leghorn", []) as Array).append([2, 2, 2])
	var got := 0
	for i in 70:
		if Game.collect_egg_of_breed(FarmState.FERT_PREFIX + "leghorn", false):
			got += 1
	_check(got == 70 and st.fert_count("leghorn") == 70, "JZ4: 70 jaj zaplodnionych jednej rasy zebranych (%d)" % got)
	st.fert_eggs.clear()
	# SO1: sortowanie po wszystkich cechach.
	var mk := func(t: Array, fav: bool, age: float, id: int) -> Chicken:
		var c := Chicken.create("leghorn")
		c.traits = t
		c.fav = fav
		c.age = age
		c.id = id
		return c
	var a: Chicken = mk.call([1, 5, 1], false, 10.0, 1)
	var b: Chicken = mk.call([3, 5, 1], false, 20.0, 2)
	var c2: Chicken = mk.call([3, 5, 4], true, 30.0, 3)
	var d: Chicken = mk.call([9, 2, 9], false, 5.0, 4)
	var list := [a, b, c2, d]
	var order := func(sort: String) -> Array:
		var l := list.duplicate()
		var keys := FlockPanel.sort_keys(sort)
		l.sort_custom(func(x: Chicken, y: Chicken) -> bool:
			return FlockPanel.bird_before(x, y, keys, sort.is_empty()))
		return l.map(func(x: Chicken) -> int: return x.id)
	_check(order.call("beauty") == [3, 2, 1, 4], "SO1: uroda, potem sila, potem odpornosc (%s)" % str(order.call("beauty")))
	_check(order.call("strength") == [4, 3, 2, 1], "SO1: sila, potem uroda, potem odpornosc (%s)" % str(order.call("strength")))
	_check(order.call("resistance") == [4, 3, 2, 1], "SO1: odpornosc, potem uroda, potem sila (%s)" % str(order.call("resistance")))
	_check(order.call("age") == [4, 1, 2, 3], "SO1: wiek - najmlodsze na gorze (%s)" % str(order.call("age")))
	_check(order.call("") == [3, 2, 1, 4], "SO1: bez sortowania - ulubione na gorze (%s)" % str(order.call("")))
	d.fav = true
	_check(order.call("") == [3, 4, 2, 1] and order.call("beauty")[0] == 3,
			"SO1: bez sortowania ulubione, przy sortowaniu tylko cechy (%s)" % str(order.call("")))
	# 15.3.0 (SO3): odpornosc -> potem SILA, potem uroda.
	var sx: Chicken = mk.call([5, 1, 3], false, 1.0, 11)
	var sy: Chicken = mk.call([1, 5, 3], false, 1.0, 12)
	var ks := FlockPanel.sort_keys("resistance")
	_check(ks == ["resistance", "strength", "beauty"] and FlockPanel.bird_before(sx, sy, ks, false),
			"SO3: odpornosc, potem sila, potem uroda (%s)" % str(ks))
	_check(FlockPanel.sort_keys("strength") == ["strength", "beauty", "resistance"]
			and FlockPanel.sort_keys("beauty") == ["beauty", "strength", "resistance"], "SO3: sila i uroda")
	# ZY1: zycie nowych ptakow w dniach.
	var keep := Czas.bird_life_days
	var per_day := float(GameData.balance()["birds"]["life_seconds_max"]) / float(GameData.balance()["birds"]["life_days_max"])
	Czas.bird_life_days = 40
	_check(Game.bird_life_max_days() == 40 and Game.bird_life_min_days() == 28, "ZY1: 40 dni -> najkrocej 28")
	var ok := true
	for i in 200:
		var life := BirdTraits.roll_life()
		if life < per_day * 28.0 - 0.01 or life > per_day * 40.0 + 0.01:
			ok = false
	_check(ok, "ZY1: nowe ptaki zyja 28-40 dni")
	Czas.bird_life_days = 20
	_check(Game.bird_life_min_days() == 14, "ZY1: 20 dni -> 14")
	Czas.bird_life_days = keep
	_check(Game.bird_life_max_days() == int(GameData.balance()["birds"]["life_days_max"]) or keep > 0,
			"ZY1: domyslnie z czas.json")
	Game.state = stary


## 15.1.0 (KW1): konkurs pieknosci - wpisowe, nagrody, zgloszenie, odwolanie,
## wyniki, medale, zapis.
func _test_contest() -> void:
	_check(ContestRules.round_up_first_digit(2351.0) == 3000.0 and ContestRules.round_up_first_digit(35.0) == 40.0
			and ContestRules.round_up_first_digit(87.5) == 90.0 and ContestRules.round_up_first_digit(10000.0) == 10000.0
			and ContestRules.round_up_first_digit(150.0) == 200.0,
			"KW1: wpisowe zaokraglone w gore do pierwszej cyfry")
	var hen_c := {"kat": "kury", "rasa": "cemani"}
	var cock_c := {"kat": "koguty", "rasa": "cemani"}
	_check(is_equal_approx(ContestRules.prize(hen_c, 1), 1000000.0) and is_equal_approx(ContestRules.prize(cock_c, 1), 1000000.0)
			and is_equal_approx(ContestRules.prize(hen_c, 3), ContestRules.prize(cock_c, 3)) and ContestRules.prize(hen_c, 4) == 0.0,
			"KW1: Ayam Cemani zloto 1 000 000 zl, kury i koguty rowno")
	_check(is_equal_approx(ContestRules.fee(cock_c), 10000.0), "KW1: wpisowe koguta Ayam Cemani 10 000 zl")
	var stary := Game.state
	var stare := Game.contests.duplicate(true)
	Game.new_game()
	var st := Game.state
	st.money = 100000.0
	st.chickens.clear()
	for i in 3:
		st.chickens.append(Chicken.create("leghorn"))
	st.chickens.append(Chicken.create_rooster("leghorn"))
	st.ensure_bird_ids()
	st.chickens[1].traits = [2, 8, 3]
	st.set_pair_member(st.chickens[1])
	st.set_pair_member(st.chickens[3])
	var now := Time.get_unix_time_from_system()
	var c := {"id": "ktest", "kat": "kury", "rasa": "leghorn", "start": now - 60.0, "koniec": now + 3600.0,
			"status": "ogloszony", "wyniki": []}
	Game.contests = [c]
	var alerts := [0]
	var on_alert := func(_t: String, _m: String) -> void: alerts[0] += 1
	Events.alert.connect(on_alert)
	Game.is_new_player = false
	Game.process_contests()
	Game.process_contests()
	_check(alerts[0] == 1 and String(st.contest_seen.get("ktest", "")) == "ogloszony", "KW1: ogloszenie raz (okienko)")
	_check(String(st.journal[st.journal.size() - 1][1]).contains("Leghorn") and int(st.journal[st.journal.size() - 1][2]) == 1,
			"KW1: ogloszenie w dzienniku jako wazne")
	var cands := Game.contest_candidates(c)
	_check(cands.size() == 3 and cands[0].id == st.chickens[1].id, "KW1: kandydatki - tylko kury tej rasy, najladniejsza na gorze")
	var star_id := st.chickens[1].id
	var money := st.money
	_check(Game.contest_enter("ktest", star_id) and st.bird_by_id(star_id) == null
			and is_equal_approx(st.money, money - 40.0), "KW1: zgloszenie - wpisowe 40 zl, ptak wyjezdza")
	_check(not Game.contest_enter("ktest", st.chickens[0].id), "KW1: jeden ptak na konkurs")
	# Zapis i odczyt w trakcie konkursu - para zostaje.
	var back: FarmState = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(st))))["state"]
	_check(String(back.contest_entry.get("c", "")) == "ktest" and int((back.breed_pairs["leghorn"] as Array)[1]) == star_id,
			"KW1: zgloszenie w zapisie, miejsce w parze czeka na powrot")
	# Odwolanie: ptak i wpisowe wracaja.
	c["status"] = "odwolany"
	Game.process_contests()
	_check(st.bird_by_id(star_id) != null and is_equal_approx(st.money, money) and st.contest_entry.is_empty()
			and st.pair_birds("leghorn").size() == 2, "KW1: odwolanie - ptak i wpisowe wracaja, para dziala")
	# Wyniki: 1. miejsce - nagroda i medal.
	var c2 := {"id": "ktest2", "kat": "kury", "rasa": "leghorn", "start": now - 60.0, "koniec": now + 3600.0,
			"status": "ogloszony", "wyniki": []}
	Game.contests = [c, c2]
	Game.process_contests()
	Game.contest_enter("ktest2", star_id)
	c2["status"] = "rozstrzygniety"
	c2["wyniki"] = [{"p": Cloud.player_id, "f": "Moja", "id": star_id, "u": 8, "m": 1},
			{"p": "999999", "f": "Inna", "id": 3, "u": 5, "m": 2}]
	var before := st.money
	Game.process_contests()
	var prize := ContestRules.prize(c2, 1)
	_check(st.bird_by_id(star_id) != null and is_equal_approx(st.money, before + prize) and st.medals.size() == 1
			and int(st.medals[0]["m"]) == 1 and st.contest_entry.is_empty(),
			"KW1: zloto - ptak wraca, nagroda %s, medal w osiagnieciach" % NumberFormat.money(prize))
	var medals_back: FarmState = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
	_check(medals_back.medals.size() == 1, "KW1: medal w zapisie na zawsze")
	Game.process_contests()
	_check(st.medals.size() == 1, "KW1: wyniki rozliczone tylko raz")
	Events.alert.disconnect(on_alert)
	# Daty po polsku.
	var unix := Daylight.polish_unix(Daylight.polish_day(now), 10)
	_check(Game._pl_time(unix) == "10:00", "KW1: godzina konkursu w czasie polskim")
	Game.contests = stare
	Game.state = stary


## 15.2.0: G4 (kolejka rozkazow) i BN1 (banner admina).
func _test_1520() -> void:
	var rows := [
		{"player_id": "zaraza_123456_654321_1800000200123", "payload": {"fox_at": 1800000200.0, "curse": true}},
		{"player_id": "zaraza_123456_111111_1800000100456", "payload": {"fox_at": 1800000100.0, "curse": true}},
		{"player_id": "lis_123456", "payload": {"fox_at": 1700000000.0}},
		{"player_id": "koniec_urodzin_123456_000000_1800000300001", "payload": {"fox_at": 1800000300.0}},
		{"player_id": "zaraza_1234567_x_1", "payload": {"fox_at": 1.0}},
		{"player_id": "przelew_123456_654321_1", "payload": {"fox_at": 1.0}},
	]
	var orders := Cloud.orders_from_rows(rows, "123456")
	_check(orders.size() == 4, "G4: rozkazy tej fermy - nowe wiersze i stary wiersz, bez cudzych i przelewow")
	_check(orders.size() == 4 and String(orders[0]["kind"]) == "lis" and String(orders[1]["kind"]) == "zaraza"
			and float(orders[1]["sent_at"]) == 1800000100.0 and float(orders[2]["sent_at"]) == 1800000200.0
			and String(orders[3]["kind"]) == "koniec_urodzin",
			"G4: od najstarszego, dwa uroki osobno, rodzaj z podkreslnikiem rozpoznany")
	# Drugi urok w trakcie zarazy czeka, nie przepada.
	var stary := Game.state
	Game.new_game()
	var st := Game.state
	var now := Time.get_unix_time_from_system()
	st.outbreak_on = true
	st.plague_order_done = 0.0
	Game._on_plague_order(now - 60.0, {"curse": true, "from_name": "x"})
	_check(st.plague_order_done == 0.0, "G4: urok w czasie zarazy czeka (nie jest oznaczony jako zrobiony)")
	Game.state = stary
	# BN1: banner z ustawien globalnych.
	var old_banner := Czas.banner_text
	# Test nie moze zostawic swoich ustawien w pamieci urzadzenia (psulo
	# to tempo w tescie dymnym) - zapamietujemy plik i oddajemy go na koniec.
	var cache_had := FileAccess.file_exists(Czas.CACHE_PATH)
	var cache_text := FileAccess.get_file_as_string(Czas.CACHE_PATH) if cache_had else ""
	var base := Game._settings_payload(now + 5.0)
	var p1 := base.duplicate(true)
	p1["banner"] = "  Dzis o 20:00 prace techniczne  "
	Game._on_settings_fetched(p1, true)
	_check(Czas.banner_text == "Dzis o 20:00 prace techniczne", "BN1: banner przychodzi z ustawien gry")
	var p2 := base.duplicate(true)
	p2["banner"] = "x".repeat(300)
	Game._on_settings_fetched(p2, true)
	_check(Czas.banner_text.length() == Czas.BANNER_MAX, "BN1: banner przyciety do 225 znakow (15.3.8)")
	var p3 := base.duplicate(true)
	p3.erase("banner")
	Game._on_settings_fetched(p3, true)
	_check(Czas.banner_text.is_empty(), "BN1: brak bannera w ustawieniach = wylaczony")
	_check(Game._settings_payload(now).has("banner"), "BN1: banner w wierszu ustawien")
	Czas.banner_text = old_banner
	if cache_had:
		var f := FileAccess.open(Czas.CACHE_PATH, FileAccess.WRITE)
		f.store_string(cache_text)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Czas.CACHE_PATH))


## 15.2.1 (KW2): gra liczy wyniki tak samo jak baza i skrypt (te same dane
## sprawdzone na Postgresie 16 i w tools/konkurs_wyniki.py).
func _test_1521() -> void:
	var rows := [
		{"player_id": "111111", "name": "Ala", "entry": {"c": "k1t", "fee": 40, "bird": {"id": 5, "t": [3, 7, 2]}}},
		{"player_id": "222222", "name": "Bob", "entry": {"c": "k1t", "fee": 40, "bird": {"id": 9, "t": [3, 9, 2]}}},
		{"player_id": "333333", "name": "", "entry": {"c": "k1t", "fee": 40, "bird": {"id": 2, "t": [3, 7, 2]}}},
		{"player_id": "444444", "name": null, "entry": {"c": "k1t", "fee": 40, "bird": {"id": 12, "t": [1, 7, 1]}}},
		{"player_id": "555555", "name": "Ewa", "entry": {"c": "k2t", "fee": 40, "bird": {"id": 1, "t": [9, 9, 9]}}},
		{"player_id": "666666", "name": "Bez", "entry": null},
	]
	var entries := Cloud.entries_from_rows("k1t", rows)
	_check(entries.size() == 4, "KW2: zgloszenia tylko do tego konkursu")
	var res := ContestRules.rank("k1t", entries)
	var got := []
	for r: Dictionary in res:
		got.append("%s:%s:%d" % [r["p"], r["f"], int(r["m"])])
	_check(got == ["222222:Bob:1", "444444::2", "333333::3", "111111:Ala:4"],
			"KW2: ranking gry = ranking bazy i skryptu (remisy tez) %s" % [got])
	# 15.3.0 (KW3): w wynikach tylko nazwy; bez nazwy (takze stary wpis z kodem) - "ferma bez nazwy".
	_check(Game.contest_farm_name({"p": "444444", "f": ""}) == tr("CONTEST_FARM_NO_NAME")
			and Game.contest_farm_name({"p": "444444", "f": "444444"}) == tr("CONTEST_FARM_NO_NAME")
			and Game.contest_farm_name({"p": "222222", "f": "Bob"}) == "Bob", "KW3: wyniki bez kodow ferm")
	# Wyniki wpisuje tylko raz i tylko po terminie.
	var old := Game.contests
	var now := Time.get_unix_time_from_system()
	Game.contests = [{"id": "kx", "status": "ogloszony", "koniec": now - 10.0, "wyniki": []},
			{"id": "ky", "status": "ogloszony", "koniec": now + 600.0, "wyniki": []}]
	_check(Game.contest_set_results("kx", res) and String(Game.contest_by_id("kx")["status"]) == "rozstrzygniety",
			"KW2: wyniki wpisane po terminie")
	_check(not Game.contest_set_results("kx", []) and (Game.contest_by_id("kx")["wyniki"] as Array).size() == 4,
			"KW2: drugi raz nie nadpisuje")
	_check(not Game.contest_set_results("ky", res), "KW2: przed terminem bez wynikow")
	_check(ContestRules.due(Game.contest_by_id("ky"), now + 600.0 + 121.0)
			and not ContestRules.due(Game.contest_by_id("ky"), now + 600.0 + 60.0),
			"KW2: gra liczy wyniki 2 min po koncu")
	# Ogloszenie bez serwera dziala jak dawniej (lista z gry).
	Game.contests = []
	Game._modify_contests(func() -> bool:
		Game.contests.append({"id": "kz", "status": "ogloszony", "koniec": now + 600.0})
		return true)
	_check(Game.contest_by_id("kz").is_empty(), "KW2: zmiana czeka na swieza liste z serwera")
	Game._on_contests_fetched({}, false)
	_check(not Game.contest_by_id("kz").is_empty() and Game._contest_ops.is_empty(),
			"KW2: zmiana konkursow bez serwera trafia na liste z gry")
	Game.contests = old


## 15.3.0 (CZ1): przestawiony zegar w telefonie nie daje czasu gry.
func _test_1530_clock() -> void:
	_check(GameClock.parse_http_date("Sun, 20 Dec 2026 13:53:04 GMT") == 1797774784.0,
			"CZ1: odczyt godziny serwera z naglowka Date")
	_check(GameClock.parse_http_date("smieci") == 0.0, "CZ1: zly naglowek = 0")
	var dev := Time.get_unix_time_from_system()
	GameClock.reset_for_test()
	GameClock.sync(dev - 100.0)
	_check(GameClock.synced and GameClock.epoch == 1 and absf(GameClock.now() - (dev - 100.0)) < 1.0
			and absf(GameClock.skew - 100.0) < 1.0, "CZ1: zegar gry = serwer, roznica zapamietana")
	GameClock.sync(GameClock.now() + 0.8)
	_check(GameClock.epoch == 1, "CZ1: drobna roznica (Date ma 1 s) nie przestawia zegara")
	var old_state := Game.state
	var old_req := GameClock.require_server
	var old_fetched: bool = Game._settings_fetched_once
	GameClock.require_server = true
	Game._settings_fetched_once = true
	# A) uczciwy gracz: 6 h nieobecnosci, zegar telefonu dobry.
	for case: Array in [["uczciwy", -6.0 * 3600.0], ["oszust +9 h", 9.0 * 3600.0]]:
		GameClock.reset_for_test()
		var st := FarmState.new()
		st.money = 100
		st.feed = 50.0
		var saved_at := Time.get_unix_time_from_system() + float(case[1])
		Game.apply_loaded_for_test({"state": st, "elapsed": maxf(0.0, -float(case[1])), "saved_at": saved_at})
		_check(Game._awaiting_clock, "CZ1 %s: przed odpowiedzia serwera nic nie nadrabia" % case[0])
		var stamp: float = Game._load_saved_at + Game._accounted - Game._away_seconds
		_check(absf(stamp - saved_at) < 1.0, "CZ1 %s: zapis przed serwerem ma czas wczytanego zapisu" % case[0])
		# Serwer mowi: teraz = prawdziwy czas (telefon oszusta byl 9 h do przodu).
		GameClock.sync(Time.get_unix_time_from_system() - (float(case[1]) if float(case[1]) > 0.0 else 0.0))
		Game._last_gap = 0.0
		Game._on_clock_sync(true, GameClock.now(), 0.0)
		if float(case[1]) < 0.0:
			_check(not Game._awaiting_clock and absf(Game._last_gap - 6.0 * 3600.0) < 5.0,
					"CZ1 uczciwy: po odpowiedzi serwera nadrabia 6 h (%.0f s)" % Game._last_gap)
		else:
			_check(not Game._awaiting_clock and Game._last_gap == 0.0,
					"CZ1 oszust: zapis 'z przyszlosci' nic nie nadrabia")
	# Wykrycie: telefon 9 h przed serwerem -> wpis o zegarze w fermie.
	GameClock.reset_for_test()
	Game.state = FarmState.new()
	GameClock.sync(Time.get_unix_time_from_system() - 9.0 * 3600.0)
	Game._on_clock_sync(true, GameClock.now(), 0.0)
	_check(Game.state.clock_flags.size() == 1 and absf(float(Game.state.clock_flags[0][1]) - 32400.0) < 2.0,
			"CZ1: przestawiony zegar zapisany w fermie (dla admina)")
	var d := SaveGame.to_dict(Game.state)
	var back: FarmState = SaveGame.from_dict(JSON.parse_string(JSON.stringify(d)))["state"]
	_check(back.clock_flags.size() == 1, "CZ1: znacznik zegara przezywa zapis i odczyt")
	Game._on_clock_sync(false, GameClock.now(), 0.0)
	_check(Game.state.clock_flags.size() == 1, "CZ1: najwyzej jeden wpis na godzine")
	GameClock.reset_for_test()
	GameClock.require_server = old_req
	Game._settings_fetched_once = old_fetched
	Game.state = old_state


## 15.3.0 (LJ1): wizyta lisa w grze aktywnej zostawia wpis w dzienniku.
func _test_1530_fox_journal() -> void:
	var old := Game.state
	var st := FarmState.new()
	st.feed = 100000.0
	for k in 40:
		st.chickens.append(Chicken.create("leghorn"))
	st.dog_level = 4
	st.dog_life = 1e12
	st.fox_forced = true
	st.fox_rest_left = 0.0
	st.fox_lurk_left = 1.0
	Game.state = st
	Game._live_fox = false
	var before := st.journal.size()
	var took := 0
	for i in 600:
		var r := Simulation.advance(st, 0.5)
		took += int(r.get("fox_took", 0))
		Game._report(r)
		if i > 4 and st.fox_visit_left <= 0.0 and st.fox_lurk_left <= 0.0 and not Game._live_fox:
			break
	var entries := st.journal.slice(before).filter(func(e: Array) -> bool: return String(e[1]).begins_with("Lis wszed"))
	_check(entries.size() == 1 and String(entries[0][1]).contains(": %d." % took),
			"LJ1: wizyta lisa w grze - jeden wpis z liczba ofiar (%d) %s" % [took, str(entries)])
	Game.state = old


## 15.3.0 wieczor: IN1, ZG1 (i dalsze punkty planu).
func _test_1530_wieczor() -> void:
	var old := Game.state
	var st := FarmState.new()
	st.feed = 100000.0
	Game.state = st
	FarmState.pair_required = true
	# KR3: bez pary inkubator nie przyjmuje jaj; gotowe jajo czeka na pare.
	var cock := Chicken.create("leghorn")
	cock.is_rooster = true
	cock.traits = [5, 3, 4]
	var hen := Chicken.create("leghorn")
	hen.traits = [3, 3, 4]
	st.chickens.append(cock)
	st.chickens.append(hen)
	st.ensure_bird_ids()
	st.add_fert("leghorn", [])
	var batch := EggBatch.create("leghorn", 1)
	batch.elapsed = batch.total_seconds() - 1.0
	st.incubating.append(batch)
	Simulation.advance(st, 50.0)
	_check(st.incubating.size() == 1 and st.chicks.is_empty(), "KR3: bez pary gotowe jajo czeka w inkubatorze")
	st.breed_pairs["leghorn"] = [cock.id, hen.id]
	Simulation.advance(st, 5.0)
	_check(st.incubating.is_empty() and st.chicks.size() == 1, "KR3: po wybraniu pary pisklę sie wykluwa (%d %d %s %s %s)" % [
			st.incubating.size(), st.chicks.size(), str(st.pair_birds("leghorn").size()), str(cock.is_rooster), str(hen.is_rooster)])
	if st.chicks.size() == 1:
		var t: Array = (st.chicks[0] as Chick).traits
		_check(int(t[0]) >= 3 and int(t[0]) <= 4 and int(t[1]) >= 2 and int(t[1]) <= 4 and int(t[2]) >= 3 and int(t[2]) <= 5,
				"KR3/KR2: cechy od pary, najwyzej slabszy rodzic + 1 (%s)" % str(t))
	st.breed_pairs.erase("leghorn")
	_check(Game.incubation_blocked_by_pair("leghorn") == (st.fert_count("leghorn") >= 1),
			"KR3: brak pary blokuje wklad jaj")
	# LS1 B: limit ofiar przy dobrych psach = wieksze z (sztuki, % stada).
	var dogs := FarmState.new()
	dogs.dog_level = 3
	var c3 := dogs.dog_fox_cap(270)
	dogs.dog_level = 4
	var c4 := dogs.dog_fox_cap(270)
	dogs.dog_level = 5
	var c5 := dogs.dog_fox_cap(270)
	_check(c3 == 11 and c4 == 7 and c5 == 3 and dogs.dog_fox_cap(20) == 1,
			"LS1 B: 270 kur - duzy kundel 11, owczarek 7, kangal 3; 20 kur - kangal 1 (%d %d %d)" % [c3, c4, c5])
	# LR1: pies zdechl ze starosci, 6 h bez psa -> co godzine 1/3 na rzez.
	var lr := FarmState.new()
	lr.feed = 100000.0
	for k in 30:
		lr.chickens.append(Chicken.create("leghorn"))
	_past_grace(lr)
	var fx: Dictionary = GameData.balance()["fox"]
	var keep_ch := float(fx["dog_gone_chance"])
	fx["dog_gone_chance"] = 1.0
	lr.dog_died_at = GameClock.now() - 5.0 * 3600.0
	var r1 := Simulation.advance(lr, 1.0)
	_check(lr.dog_gone_rolls == 0 and int(r1.get("fox_massacre", 0)) == 0, "LR1: przez 6 h po smierci psa spokoj")
	lr.dog_died_at = GameClock.now() - 8.5 * 3600.0
	var r2 := Simulation.advance(lr, 1.0)
	var raided := false
	for e: Dictionary in r2.get("log", []):
		if String(e["kind"]) == "dog_gone_raid":
			raided = true
	_check(raided and lr.dog_gone_rolls == 3 and lr.fox_massacre and lr.fox_kill_left == lr.chickens.size(),
			"LR1: po 6 h bez psa lis wchodzi na rzez (losowania %d, do zabicia %d z %d)" % [lr.dog_gone_rolls, lr.fox_kill_left, lr.chickens.size()])
	var lr2 := FarmState.new()
	for k in 30:
		lr2.chickens.append(Chicken.create("leghorn"))
	_past_grace(lr2)
	lr2.dog_died_at = GameClock.now() - 9.0 * 3600.0
	lr2.dog_level = 1
	lr2.dog_life = 1e12
	Simulation.advance(lr2, 1.0)
	_check(lr2.dog_died_at == 0.0 and not lr2.fox_massacre, "LR1: kupno psa konczy odliczanie")
	fx["dog_gone_chance"] = keep_ch
	var back2: FarmState = SaveGame.from_dict(SaveGame.to_dict(lr))["state"]
	_check(back2.dog_gone_rolls == 3 and back2.dog_died_at > 0.0, "LR1: zapis pamieta smierc psa")
	# OC1: nowa ferma 3 dni bez zwyklego lisa i zarazy.
	var oc := FarmState.new()
	for k in 40:
		oc.chickens.append(Chicken.create("leghorn"))
	oc.feed = 100000.0
	_past_grace(oc)
	oc.created_at = GameClock.now() - 3600.0
	_check(oc.protected_at(GameClock.now()), "OC1: nowa ferma chroniona")
	var fx2: Dictionary = GameData.balance()["fox"]
	var keep_chance := float(fx2["chance"])
	fx2["chance"] = 1.0
	oc.fox_roll_timer = 1e12
	var ro := Simulation.advance(oc, 2.0)
	_check(int(ro.get("fox_lurking", 0)) == 0 and int(ro["fox_took"]) == 0 and oc.fox_lurk_left <= 0.0,
			"OC1: w czasie ochrony lis nie przychodzi")
	oc.fox_forced = true
	oc.fox_lurk_left = 0.5
	var ro2 := Simulation.advance(oc, 1.0)
	_check(int(ro2["fox_took"]) > 0 or oc.fox_kill_left > 0, "OC1: lis admina dziala mimo ochrony")
	fx2["chance"] = keep_chance
	oc.created_at = GameClock.now() - 4.0 * 86400.0
	var ro3 := Simulation.advance(oc, 1.0)
	var ended := false
	for e: Dictionary in ro3.get("log", []):
		if String(e["kind"]) == "protect_end":
			ended = true
	_check(ended and oc.protect_over and not oc.protected_at(GameClock.now()), "OC1: po 3 dniach ochrona sie konczy (wpis)")
	var oc2 := FarmState.new()
	oc2.created_at = GameClock.now()
	oc2.dog_level = 1
	oc2.coop_level = 2
	oc2.guard_level = 2
	_check(not oc2.protected_at(GameClock.now()), "OC1: pies + kurnik 3 + plot 3 konczy ochrone wczesniej")
	_check(not FarmState.new().protected_at(GameClock.now()), "OC1: stara ferma bez ochrony")
	# ZM1: zamowienie specjalne.
	var zs := FarmState.new()
	Game.state = zs
	_check(Game.order_size() == 4, "ZM1: start (srednio 1) - najwyzej 4 ptaki (%s)" % str(Game.order_size()))
	zs.coop_level = 5
	zs.storage_level = 5
	zs.incubator_level = 5
	zs.guard_level = 5
	_check(Game.order_size() == 11, "ZM1: srednio 6 - najwyzej 11 ptakow")
	zs.coop_level = 0
	zs.storage_level = 0
	zs.incubator_level = 0
	zs.guard_level = 0
	# ZM2: bez ptakow - brak zamowienia; z ptakami - tylko to, co da sie oddac.
	_check(Game.order_options().is_empty(), "ZM2: pusta ferma - brak zamowienia")
	for t: Array in [[3, 2, 1], [4, 2, 1], [2, 5, 1], [1, 1, 1]]:
		var hb := Chicken.create("leghorn")
		hb.traits = t
		zs.chickens.append(hb)
	zs.ensure_bird_ids()
	var opts := Game.order_options()
	var all_ok := not opts.is_empty()
	for op: Dictionary in opts:
		var have := 0
		for b2: Chicken in zs.chickens:
			if b2.breed_id == String(op["breed"]) and b2.is_rooster == bool(op["rooster"]) \
					and int(b2.traits[int(op["trait"])]) >= int(op["min"]):
				have += 1
		if have < int(op["n"]) or int(op["min"]) < 2 or String(op["breed"]) != "leghorn" or bool(op["rooster"]):
			all_ok = false
	_check(all_ok, "ZM2: kazda propozycja do zrealizowania z obecnych kur (%s)" % str(opts))
	var best_strength := 0
	for op: Dictionary in opts:
		if int(op["trait"]) == 0 and int(op["n"]) == 2:
			best_strength = int(op["min"])
	_check(best_strength == 3, "ZM2: 2 kury z sila 3+ (z 4 i 3) - %d" % best_strength)
	zs.chickens.clear()
	# ZM2: ferma jak u wlasciciela (394/500) - 17 kogutow sila 6 bez pasujacych ptakow niemozliwe.
	for k in 40:
		var big := Chicken.create("sebright")
		big.is_rooster = k % 2 == 0
		big.traits = [randi_range(1, 5), randi_range(1, 8), randi_range(1, 4)]
		zs.chickens.append(big)
	zs.coop_level = 8
	zs.storage_level = 8
	zs.incubator_level = 8
	zs.guard_level = 8
	zs.ensure_bird_ids()
	var big_ok := true
	for k in 20:
		for op: Dictionary in Game.order_options():
			var have2 := 0
			for b3: Chicken in zs.chickens:
				if b3.breed_id == String(op["breed"]) and b3.is_rooster == bool(op["rooster"]) \
						and int(b3.traits[int(op["trait"])]) >= int(op["min"]):
					have2 += 1
			if have2 < int(op["n"]):
				big_ok = false
	_check(big_ok, "ZM2: duza ferma - kazde zamowienie do zrealizowania")
	zs.chickens.clear()
	zs.coop_level = 0
	zs.storage_level = 0
	zs.incubator_level = 0
	zs.guard_level = 0
	zs.order = {}
	var lb := Chicken.create("leghorn")
	lb.traits = [3, 3, 3]
	var lb2 := Chicken.create("leghorn")
	lb2.traits = [3, 3, 3]
	zs.chickens.append(lb)
	zs.chickens.append(lb2)
	zs.ensure_bird_ids()
	var day0 := Daylight.polish_unix(Daylight.polish_day(GameClock.now()), 0)
	Game.check_special_order(day0 + 2.0 * 3600.0 + 25.0 * 60.0)
	var o: Dictionary = zs.order
	_check(String(o.get("status", "x")) == "open" and String(o.get("breed", "")) == "leghorn" and int(o.get("v", 0)) == 2
			and is_equal_approx(float(o["at"]), day0 + 2.0 * 3600.0 + 25.0 * 60.0),
			"ZM3: o 02:25 zamowienie jest od razu (%s)" % str(o))
	_check(is_equal_approx(Game.order_end(o), Daylight.polish_unix(Daylight.polish_day(day0) + 1, 0)),
			"ZM3: zamowienie wazne do polnocy")
	Game.check_special_order(Game.order_end(o) - 1.0)
	_check(Game.order_open(), "ZM3: o 23:59:59 zamowienie dalej wazne")
	o["n"] = 2
	o["breed"] = "leghorn"
	o["rooster"] = false
	o["trait"] = 1
	o["min"] = 3
	o["price"] = 30.0
	zs.chickens.clear()
	var good: Array = []
	for t: Array in [[1, 3, 1], [5, 5, 5], [2, 4, 2], [1, 2, 1]]:
		var b := Chicken.create("leghorn")
		b.traits = t
		zs.chickens.append(b)
		good.append(b)
	zs.ensure_bird_ids()
	(good[1] as Chicken).fav = true
	var m := Game.order_matching()
	_check(m.size() == 2 and m[0] == good[0] and m[1] == good[2], "ZM1: pasuja zdrowe, nie ulubione, od najslabszych")
	var money0 := zs.money
	_check(Game.fulfil_order() and zs.chickens.size() == 2 and is_equal_approx(zs.money - money0, 60.0)
			and String(zs.order["status"]) == "done", "ZM1: Zrealizuj oddaje ptaki i placi 3x cene")
	Game.check_special_order(float(o["at"]) + 2.0 * 3600.0)
	_check(String(zs.order["status"]) == "done", "ZM1: jedno zamowienie na dobe")
	var yday := Daylight.polish_day(GameClock.now()) - 1
	zs.order = {"day": yday, "at": Daylight.polish_unix(yday, 10), "status": "open",
			"breed": "leghorn", "rooster": false, "n": 1, "trait": 0, "min": 3, "price": 1.0, "v": 2}
	Game.check_special_order(GameClock.now())
	_check(int(zs.order.get("day", -1)) == yday + 1 and (String(zs.order.get("status", "")) == "open"
			or String(zs.order.get("status", "")) == "none"),
			"ZM3: po polnocy wczorajsze przepada, a nowe jest od razu (%s)" % str(zs.order))
	var jl := false
	for e: Variant in zs.journal:
		if str((e as Array)[1]).begins_with(tr("JOURNAL_ORDER_LOST").split("%")[0]):
			jl = true
	_check(jl, "ZM3: wpis o przepadnieciu wczorajszego zamowienia")
	# ZM2: stare (nierealne) otwarte zamowienie zostaje przeliczone.
	zs.order = {"day": Daylight.polish_day(GameClock.now()), "at": GameClock.now() - 3600.0, "status": "open",
			"breed": "sebright", "rooster": true, "n": 17, "trait": 0, "min": 6, "price": 450.0}
	Game.check_special_order(GameClock.now())
	_check(int(zs.order.get("v", 0)) == 2 and (String(zs.order.get("status", "")) == "none"
			or int(zs.order.get("n", 99)) <= 2), "ZM2: stare zamowienie przeliczone (%s)" % str(zs.order))
	# 15.3.4 (PZ2): zwrot paszy od fermy ze spalonym magazynem trafia do nadawcy.
	zs.feed = 0.0
	Game._on_transfers([{"id": "pasza_zwrot_test_%d" % randi(), "kind": "pasza",
			"payload": {"amount": 40, "by": "654321", "from_name": "Spalona", "zwrot": true}}])
	_check(is_equal_approx(zs.feed, 40.0) and _journal_has("Zwrot:"), "PZ2: zwrot paszy wraca do nadawcy")
	var zb: FarmState = SaveGame.from_dict(SaveGame.to_dict(zs))["state"]
	_check(zb.order.get("day", -1) == zs.order.get("day", -2), "ZM1: zamowienie w zapisie")
	Game.state = st
	# KP1: kupione i startowe ptaki 1/1/1.
	var ok1 := true
	for k in 30:
		if Chicken.create("leghorn").traits != [1, 1, 1]:
			ok1 = false
	_check(ok1, "KP1: nowy ptak ma cechy 1/1/1")
	st.chicks.clear()
	st.chickens.clear()
	st.incubating.clear()
	FarmState.pair_required = false
	# IN1: linia kurnika - ptaki + piskleta + jaja, bez podwojnego liczenia.
	for k in 4:
		st.chickens.append(Chicken.create("leghorn"))
	for k in 3:
		st.chicks.append(Chick.create("leghorn"))
	st.incubating.append(EggBatch.create("leghorn", 1))
	var cap := st.coop_capacity()
	var line := Game.coop_line_text()
	_check(line.contains("4 ptaki") and line.contains("3 pisklęta") and line.contains("1 jajo")
			and line.contains("= 8 z %d" % cap), "IN1: linia kurnika (%s)" % line)
	_check(st.coop_free() == cap - 8, "IN1: wolne miejsca = pojemnosc - ptaki - piskleta - jaja")
	# ZG1: limit 5 zgloszen na polski dzien, pusty tekst odrzucony.
	_check(Game.reports_left_today() == 5, "ZG1: 5 zgloszen dziennie")
	_check(Game.send_report("   ") == tr("REPORT_EMPTY"), "ZG1: pusty tekst odrzucony")
	var now := GameClock.now()
	for k in 5:
		st.report_log.append(now - k)
	_check(Game.reports_left_today() == 0 and Game.send_report("blad") == tr("REPORT_LIMIT") % 5,
			"ZG1: po 5 zgloszeniach - limit na dzis")
	st.report_log = [now - 2.0 * 86400.0]
	_check(Game.reports_left_today() == 5, "ZG1: wczorajsze zgloszenia sie nie licza")
	var back: FarmState = SaveGame.from_dict(SaveGame.to_dict(st))["state"]
	_check(back.report_log.size() == 1, "ZG1: zgloszenia zapisane w stanie")
	Game.state = old
