class_name GameData
extends RefCounted
## Dane gry wczytane z res://data/*.json.
##
## Dostep statyczny, bez autoloadu: dziala tak samo w grze, w testach
## uruchamianych przez `-s` i w edytorze. Balans zmienia sie w plikach JSON,
## nie w kodzie.

const DATA_DIR := "res://data/"

## Numer wersji gry. Jedno miejsce do podbicia przy wydaniu — pokazuje sie
## na ekranie powitalnym, zeby bylo widac, czy przegladarka wczytala nowa
## wersje, czy podsunela stara z pamieci.
const VERSION := "15.3.11"

static var _balance: Dictionary = {}
static var _buildings: Array = []
static var _breeds: Array = []
static var _czas: Dictionary = {}
static var _loaded := false


## Sekcje balansu gry ("start", "economy", "run").
static func balance() -> Dictionary:
	_ensure_loaded()
	return _balance


## Lista definicji budynkow z data/buildings.json.
static func buildings() -> Array:
	_ensure_loaded()
	return _buildings


## Definicja budynku o podanym id; pusty slownik, jesli nie ma takiego wpisu.
static func building(id: String) -> Dictionary:
	for def: Dictionary in buildings():
		if def.get("id", "") == id:
			return def
	return {}


## Lista ras kur z data/breeds.json.
static func breeds() -> Array:
	_ensure_loaded()
	return _breeds


## Definicja rasy o podanym id; pusty slownik, jesli nie ma takiego wpisu.
static func breed(id: String) -> Dictionary:
	for def: Dictionary in breeds():
		if def.get("id", "") == id:
			return def
	return {}


## 13.7.0: data/czas.json - wszystkie czasy gry (czas w naturze) i tempo.
static func czas() -> Dictionary:
	_ensure_loaded()
	return _czas


## Wymusza ponowne wczytanie plikow (uzywane w testach).
static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	# 14.2.0: czas.json najpierw - "X zegara" w rozbudowy.json przelicza sie
	# przez domyslne tempo z czas.json (Czas.parse_for).
	_czas = _load_json("czas.json", {})
	_balance = _load_json("balance.json", {})
	for problem in apply_upgrades(_balance, _load_json("rozbudowy.json", {})):
		push_error("GameData: rozbudowy.json: %s" % problem)
	_buildings = _load_json("buildings.json", [])
	_breeds = _load_json("breeds.json", [])
	for problem in apply_czas(_balance, _breeds, _czas):
		push_error("GameData: czas.json: %s" % problem)


## 13.7.0: przepisuje czasy z czas.json (czas w naturze, sekundy) do kluczy,
## ktore czyta symulacja. Symulacja mnozy krok zegara przez tempo grupy
## (Czas.factor) i porownuje z tymi wartosciami.
static func apply_czas(bal: Dictionary, breeds_list: Array, cfg: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var rasy: Dictionary = cfg.get("rasy", {})
	for breed: Dictionary in breeds_list:
		var id := String(breed.get("id", ""))
		var entry: Dictionary = rasy.get(id, {})
		if entry.is_empty():
			problems.append("brak rasy '%s' w sekcji rasy" % id)
			continue
		var per_year := float(entry.get("jaj_rocznie", 0))
		breed["eggs_per_year"] = per_year
		breed["egg_seconds"] = 365.25 * 86400.0 / per_year if per_year > 0.0 else 0.0
		breed["incubate_seconds"] = _need(entry, "wysiadywanie", "rasy.%s" % id, problems)
		breed["grow_seconds"] = _need(entry, "dojrzewanie", "rasy.%s" % id, problems)
	var pasza: Dictionary = cfg.get("pasza", {})
	var economy: Dictionary = bal.get_or_add("economy", {})
	# 14.6.0 (PA1): mnoznik_zuzycia - kura je wiecej niz w naturze, zeby pelny
	# kurnik zjadal pelny magazyn tego samego poziomu w 3-4 dni zegara.
	economy["feed_per_hen_day"] = maxf(0.0, float(pasza.get("kura_dziennie_kg", 0.12))
			* maxf(0.0, float(pasza.get("mnoznik_zuzycia", 1.0))))
	economy["chick_feed_multiplier"] = maxf(0.0, float(pasza.get("piskle_czesc_porcji", 0.5)))
	var hunger: Dictionary = bal.get_or_add("hunger", {})
	hunger["grace_seconds"] = _need(pasza, "glod_karencja", "pasza", problems)
	hunger["death_interval_seconds"] = _need(pasza, "glod_padniecie_co", "pasza", problems)
	var psucie: Dictionary = cfg.get("psucie", {})
	economy["egg_spoil_seconds"] = _need(psucie, "jaja_psuja_sie_po", "psucie", problems)
	# 13.8.0 (A6): zwloki leza czas ZEGARA (doba), bez tempa - do pochowania lopata.
	# 14.2.6: zwloki z glodu znikaja po czasie NATURY (grupa zwloki).
	hunger["corpse_seconds"] = _need(psucie, "zwloki_leza_na_zegarku", "psucie", problems, "zwloki")
	var lis: Dictionary = cfg.get("lis", {})
	var fox: Dictionary = bal.get_or_add("fox", {})
	fox["roll_seconds"] = _need(lis, "losowanie_co", "lis", problems, "lis")
	# 14.4.0 (LS1): po udanym ataku (choc 1 ptak) lis nie wraca przed ta przerwa.
	fox["rest_after_kill_seconds"] = _need(lis, "przerwa_po_ataku", "lis", problems, "lis")
	fox["grace_seconds"] = _need(lis, "karencja_na_starcie", "lis", problems)
	fox["comeback_min_seconds"] = _need(lis, "powrot_z_krzakow_min", "lis", problems)
	fox["comeback_max_seconds"] = maxf(float(fox["comeback_min_seconds"]),
			_need(lis, "powrot_z_krzakow_max", "lis", problems))
	var choroba: Dictionary = cfg.get("choroba", {})
	var disease: Dictionary = bal.get_or_add("disease", {})
	disease["roll_seconds"] = _need(choroba, "losowanie_co", "choroba", problems)
	disease["rate_per_day"] = choroba.get("szansa_na_dobe", [])
	disease["grace_seconds"] = _need(choroba, "karencja_na_starcie", "choroba", problems)
	disease["death_seconds"] = _need(choroba, "smierc_chorej_po", "choroba", problems)
	disease["spread_seconds"] = _need(choroba, "zarazanie_co", "choroba", problems)
	disease["spread_min_seconds"] = _need(choroba, "zarazanie_najszybciej_co", "choroba", problems)
	# 14.9.0 (ZR1, wlasciciel 13.12): kolejna kura zaraza sie po losowym
	# czasie zarazanie_min..max (zegar przy domyslnym tempie, grupa choroba).
	disease["spread_rand_min"] = _need(choroba, "zarazanie_min", "choroba", problems, "choroba")
	disease["spread_rand_max"] = maxf(float(disease["spread_rand_min"]),
			_need(choroba, "zarazanie_max", "choroba", problems, "choroba"))
	# 14.2.0 (SZ1): spokoj po ognisku w CZASIE NATURY (grupa choroba);
	# w pliku "1 d zegara" = doba zegara przy domyslnym tempie.
	disease["calm_seconds_min"] = _need(choroba, "spokoj_po_ognisku_min", "choroba", problems, "choroba")
	disease["calm_seconds_max"] = maxf(float(disease["calm_seconds_min"]),
			_need(choroba, "spokoj_po_ognisku_max", "choroba", problems, "choroba"))
	# 14.2.0 (ZW1): niepochowane zwloki (lis, zaraza) -> zaraza (grupa zwloki).
	var zwloki: Dictionary = cfg.get("zwloki", {})
	disease["corpse_plague_seconds"] = _need(zwloki, "zaraza_po", "zwloki", problems, "zwloki")
	disease["corpse_warn_seconds"] = _need(zwloki, "ostrzezenie_przed", "zwloki", problems, "zwloki")
	# 14.8.0 (SW1): tajemnicze jaja swiateczne - grupa "inkubacja".
	var swieta: Dictionary = cfg.get("swieta", {})
	var magic: Dictionary = bal.get_or_add("magic", {})
	magic["hatch_seconds"] = _need(swieta, "wyklucie", "swieta", problems, "inkubacja")
	# 14.7.0 (PZ1): pozar budynku - czasy w grupie "budowy".
	var pozar: Dictionary = cfg.get("pozar", {})
	var fire: Dictionary = bal.get_or_add("fire", {})
	fire["burn_seconds"] = _need(pozar, "plonie", "pozar", problems, "budowy")
	fire["truck_min"] = _need(pozar, "straz_dojazd_min", "pozar", problems, "budowy")
	fire["truck_max"] = maxf(float(fire["truck_min"]), _need(pozar, "straz_dojazd_max", "pozar", problems, "budowy"))
	fire["extinguish_min"] = _need(pozar, "gaszenie_min", "pozar", problems, "budowy")
	fire["extinguish_max"] = maxf(float(fire["extinguish_min"]), _need(pozar, "gaszenie_max", "pozar", problems, "budowy"))
	# 15.0.0 (KW1): zycie doroslej kury i koguta - grupa "starzenie".
	var ptaki: Dictionary = cfg.get("ptaki", {})
	var birds: Dictionary = bal.get_or_add("birds", {})
	birds["life_seconds_min"] = _need(ptaki, "zycie_min", "ptaki", problems, "starzenie")
	birds["life_seconds_max"] = maxf(float(birds["life_seconds_min"]),
			_need(ptaki, "zycie_max", "ptaki", problems, "starzenie"))
	# 15.0.5 (ZY1): to samo w dniach zegara (do ustawien admina).
	birds["life_days_max"] = maxi(1, String(ptaki.get("zycie_max", "30 d")).to_int())
	return problems


static func _need(section: Dictionary, key: String, where: String, problems: Array[String],
		group: String = "") -> float:
	if not section.has(key):
		problems.append("brak %s.%s" % [where, key])
		return 0.0
	var seconds := Czas.parse_for(group, section[key]) if not group.is_empty() else Czas.parse(section[key])
	if seconds <= 0.0 and str(section[key]).strip_edges() not in ["0", "0 s"]:
		problems.append("%s.%s: nie rozumiem czasu '%s'" % [where, key, str(section[key])])
	return seconds


## ROZBUDOWY (12.22, wlasciciel 25.11): wszystkie poziomy budynkow - nazwy,
## ceny, czasy budowy i to, co daja - siedza w jednym pliku do recznej edycji,
## data/rozbudowy.json, z polskimi kluczami. Tu przepisujemy go na uklad, ktory
## zna reszta kodu (balance.buildings.*, balance.incubator, economy.feed_pack_*),
## wiec logika gry sie nie zmienia. Nazwy poziomow sa zwyklym tekstem, nie
## kluczami tlumaczen - tr() zwraca je bez zmian. Zwraca liste problemow
## (pusta = plik w porzadku); testy pilnuja, zeby byla pusta.
static func apply_upgrades(bal: Dictionary, file: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var buildings: Dictionary = bal.get_or_add("buildings", {})
	var economy: Dictionary = bal.get_or_add("economy", {})
	var incubator: Dictionary = bal.get_or_add("incubator", {})
	var per_chick := maxi(1, int(incubator.get("eggs_per_chick", 3)))

	var coop: Array = _levels(file, "kurnik", 0, problems)
	if not coop.is_empty():
		var cfg: Dictionary = buildings.get_or_add("coop", {})
		cfg["name"] = String(coop[0].get("nazwa", ""))
		cfg["capacity"] = int(coop[0].get("miejsc", 20))
		cfg["upgrades"] = coop.slice(1).map(func(lv: Dictionary) -> Dictionary:
			return _common(lv).merged({"capacity": int(lv.get("miejsc", 0))}))

	var store: Array = _levels(file, "magazyn", 0, problems)
	if not store.is_empty():
		var cfg: Dictionary = buildings.get_or_add("storage", {})
		cfg["name"] = String(store[0].get("nazwa", ""))
		cfg["egg_capacity"] = int(store[0].get("jaj", 200))
		# 14.6.0 (PA1): limit paszy w magazynie (kg); 0 = bez limitu.
		cfg["feed_capacity"] = float(store[0].get("pasza_kg", 0))
		# Pasza (wlasciciel 25.11): cena za kg zalezy od WIELKOSCI opakowania
		# (znizka_proc), a nie od magazynu.
		var base_kg := float(file.get("pasza_zl_kg", 2.0))
		economy["feed_price_kg"] = base_kg
		var options: Array = []
		for opt: Variant in file.get("pasza_do_kupienia", []):
			if opt is Dictionary and float((opt as Dictionary).get("kg", 0)) > 0.0:
				var off := clampf(float(opt.get("znizka_proc", 0)), 0.0, 100.0)
				options.append({"unit": String(opt.get("nazwa", "worek")), "size": float(opt.get("kg", 0)),
						"discount": off / 100.0, "per_kg": base_kg * (1.0 - off / 100.0)})
		if options.is_empty():
			problems.append("brak listy 'pasza_do_kupienia' (nazwa, kg, znizka_proc)")
			options = [{"unit": "worek", "size": 20.0, "discount": 0.0, "per_kg": base_kg}]
		economy["feed_options"] = options
		# Stare pola dla zgodnosci: pierwszy przycisk.
		economy["feed_pack_size"] = float(options[0]["size"])
		economy["feed_pack_price"] = float(options[0]["size"]) * float(options[0]["per_kg"])
		cfg["upgrades"] = store.slice(1).map(func(lv: Dictionary) -> Dictionary:
			return _common(lv).merged({"egg_capacity": int(lv.get("jaj", 0)),
					"feed_capacity": float(lv.get("pasza_kg", 0))}))

	var incu: Array = _levels(file, "inkubator", 0, problems)
	if not incu.is_empty():
		incubator["name"] = String(incu[0].get("nazwa", ""))
		incubator["slots"] = maxi(1, floori(float(incu[0].get("jaj", 9)) / per_chick))
		incubator["eggs"] = int(incu[0].get("jaj", 9))
		incubator["upgrades"] = incu.slice(1).map(func(lv: Dictionary) -> Dictionary:
			return _common(lv).merged({
				"slots": maxi(1, floori(float(lv.get("jaj", 0)) / per_chick)),
				"eggs": int(lv.get("jaj", 0)),
			}))

	# 14.0 (wlasciciel 30.11): plot ma 10 poziomow jak kurnik - poziom 0 stoi
	# od startu (10%), kolejne sie BUDUJA (budowa w naturze, polowa kurnika).
	var fence: Array = _levels(file, "plot", 0, problems)
	if not fence.is_empty():
		var cfg: Dictionary = buildings.get_or_add("guard", {})
		cfg["name"] = String(fence[0].get("nazwa", ""))
		cfg["block_chance"] = clampf(float(fence[0].get("lis_zawraca_proc", 0)) / 100.0, 0.0, 1.0)
		cfg["upgrades"] = fence.slice(1).map(func(lv: Dictionary) -> Dictionary:
			return _common(lv).merged({
				"block_chance": clampf(float(lv.get("lis_zawraca_proc", 0)) / 100.0, 0.0, 1.0),
			}))

	var dogs: Array = _levels(file, "pies", 1, problems)
	if not dogs.is_empty():
		var cfg: Dictionary = buildings.get_or_add("dog", {})
		cfg["upgrades"] = dogs.map(func(lv: Dictionary) -> Dictionary:
			return {
				"name": String(lv.get("nazwa", "")),
				"price": float(lv.get("cena", 0)),
				"interval": maxf(0.1, float(lv.get("probuje_co_s", 10))),
				"chance": clampf(float(lv.get("przegania_proc", 0)) / 100.0, 0.0, 1.0),
				"kill_chance": clampf(float(lv.get("zagryza_proc", 0)) / 100.0, 0.0, 1.0),
				"deaf_chance": clampf(float(lv.get("nie_slyszy_proc", 0)) / 100.0, 0.0, 1.0),
				"quit_chance": clampf(float(lv.get("tchorzy_proc", 0)) / 100.0, 0.0, 1.0),
				"quit_after": maxf(0.0, float(lv.get("tchorzy_po_s", 0))),
				# 14.2.7: pies w koncu przegania lisa - ten zabiera najwyzej tyle kur.
				# 14.3.0 (PS2): po tylu sekundach pogoni lis przestaje zabijac.
				"reach_seconds": float(lv.get("dobiega_s", -1)),
				"cap_hens": int(lv.get("lis_bierze_max_kur", -1)),
				"cap_share": float(lv.get("lis_bierze_max_proc", -100)) / 100.0,
				# 15.3.0 (LS1 B): na duzej fermie lis bierze co najmniej tyle % stada.
				"cap_min_share": float(lv.get("lis_bierze_min_proc", 0)) / 100.0,
				"damage_min": maxi(1, int(lv.get("obrazenia_min", 5))),
				"damage_max": maxi(1, int(lv.get("obrazenia_max", 5))),
				# 14.2.6: zycie psa w CZASIE NATURY ("X d zegara" = dni zegara przy
				# domyslnym tempie); tempo gry i grupa "pies" je skracaja / wydluzaja.
				"life_seconds_min": maxf(1.0, Czas.parse_for("pies", lv.get("zyje_min", "1 d zegara"))),
				"life_seconds_max": maxf(1.0, Czas.parse_for("pies", lv.get("zyje_max", "1 d zegara"))),
				# 14.2.0 (PS1): od ktorego poziomu kurnika (1-10) pies jest w sklepie.
				"coop_from": maxi(1, int(lv.get("kurnik_od", 1))),
			})
	return problems


## Lista poziomow z pliku rozbudow, sprawdzona: kolejne numery od `first`,
## kazdy z nazwa i nieujemna cena. Bledne wpisy trafiaja do `problems`.
static func _levels(file: Dictionary, key: String, first: int, problems: Array[String]) -> Array:
	var raw: Variant = file.get(key, [])
	if not raw is Array or (raw as Array).is_empty():
		problems.append("brak listy '%s'" % key)
		return []
	var out: Array = []
	for i in (raw as Array).size():
		var lv: Variant = (raw as Array)[i]
		if not lv is Dictionary:
			problems.append("%s: wpis %d nie jest w klamrach {}" % [key, i])
			return []
		var entry: Dictionary = lv
		if int(entry.get("poziom", -1)) != first + i:
			problems.append("%s: wpis %d ma poziom %s, a powinien %d" % [
				key, i, str(entry.get("poziom", "?")), first + i])
		if String(entry.get("nazwa", "")).strip_edges().is_empty():
			problems.append("%s poziom %d: brak nazwy" % [key, first + i])
		if float(entry.get("cena", 0)) < 0.0:
			problems.append("%s poziom %d: ujemna cena" % [key, first + i])
		out.append(entry)
	return out


## Wspolne pola poziomu budynku: nazwa, cena, czas budowy.
static func _common(lv: Dictionary) -> Dictionary:
	return {
		"name": String(lv.get("nazwa", "")),
		"price": float(lv.get("cena", 0)),
		"build_seconds": Czas.parse_for("budowy", lv.get("budowa", 0)),
	}


static func _load_json(file_name: String, fallback: Variant) -> Variant:
	var path := DATA_DIR + file_name
	if not FileAccess.file_exists(path):
		push_error("GameData: brak pliku %s" % path)
		return fallback
	var json := JSON.new()
	var err := json.parse(FileAccess.get_file_as_string(path))
	if err != OK:
		push_error("GameData: blad w %s (linia %d): %s" % [path, json.get_error_line(), json.get_error_message()])
		return fallback
	if typeof(json.data) != typeof(fallback):
		push_error("GameData: nieoczekiwany typ danych w %s" % path)
		return fallback
	return json.data
