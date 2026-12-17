class_name Czas
extends RefCounted
## 13.7.0 (wlasciciel 29.11): JEDEN system czasu.
##
## Wszystkie czasy w danych (data/czas.json, rozbudowy.json) to czas W NATURZE.
## Gra liczy na prawdziwym zegarze, a kazda grupa zdarzen biegnie
## `tempo_gry x tempo[grupa]` razy szybciej niz natura. Stan gry trzyma
## liczniki w czasie natury, wiec zmiana tempa w trakcie gry niczego nie
## przeskakuje - kura w polowie jajka zostaje w polowie.
##
## Tempo moze nadpisac admin (ferma 000000) dla CALEJ gry: wiersz
## "ustawienia_gry" w bazie trzyma historie zmian [{od, tempo_gry, tempo}].
## Historia pozwala rozliczyc dluga nieobecnosc odcinkami, kazdy jego tempem.
##
## Akcja na zywo (lis biegnacy po wybiegu, pies, czajenie w krzakach) NIE
## jest czasem biologicznym i idzie zawsze w zwyklym tempie.

const GROUPS: Array[String] = ["jaja", "pasza", "inkubacja", "dorastanie", "psucie", "lis",
		"choroba", "budowy", "pies", "zwloki", "starzenie"]
const CACHE_PATH := "user://ustawienia_gry.json"
## Najwiecej wpisow historii trzymanych w bazie i w pamieci.
const HISTORY_MAX := 50
const TEMPO_MIN := 0.0001
const TEMPO_MAX := 100000.0

## Historia ustawien admina, od najstarszego. Pusta = tempo z pliku.
static var _history: Array = []
## 13.8.1 (wlasciciel 30.11): godziny dnia i nocy sa GLOBALNE - ustawia je
## admin i wysyla na wszystkie fermy razem z tempem (wiersz "ustawienia_gry",
## klucz "godziny"). stale = false: dzien wedlug slonca.
static var hours := {"stale": false, "od": 7, "do": 20}
## 14.1.1 (wlasciciel 1.12): globalne zatrzymanie gry przez admina.
## `pauses` - odcinki [od, do] (unix), do = 0 -> trwa. W tych odcinkach czas
## NIE plynie na zadnej fermie (gra na zywo stoi, nadrabianie je pomija).
## `blocked` - logowanie zablokowane, `shut_down` - gra wylaczona; oba tez
## zatrzymuja czas (admin otwiera wtedy odcinek pauzy).
static var pauses: Array = []
static var paused_flag := false
static var blocked := false
static var shut_down := false
## 14.9.0 (AD2, wlasciciel 11.12): blokada wejscia BEZ zatrzymania czasu -
## gracze widza ekran przerwy, ale czas gry leci dalej (krotkie prace).
static var entry_blocked := false
## 15.0.5 (ZY1, wlasciciel 14.12): najdluzsze zycie NOWYCH ptakow w dniach
## zegara ustawione przez admina; 0 = jak w czas.json (ptaki.zycie_max).
static var bird_life_days := 0
## 15.2.0 (BN1, wlasciciel 17.12): banner admina u gory ekranu u WSZYSTKICH
## graczy; pusty = wylaczony.
static var banner_text := ""
const BANNER_MAX := 80


static func normalize_pauses(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item: Variant in raw:
		if typeof(item) == TYPE_ARRAY and (item as Array).size() == 2:
			var a := float(item[0])
			var b := float(item[1])
			if a > 0.0 and (b == 0.0 or b > a):
				out.append([a, b])
	# Najwyzej 50 ostatnich odcinkow - starsze i tak sa daleko w przeszlosci.
	while out.size() > 50:
		out.pop_front()
	return out


## 14.2.0 (KL1, GO1): przelaczniki calej gry od admina (wiersz
## "ustawienia_gry", klucz "przelaczniki"): klatwy wlaczone, klatwa przebija
## szczepienie, doplaty ARiMR. Brak klucza = wartosc domyslna.
const SWITCH_DEFAULTS := {"klatwy": true, "klatwa_przebija": true, "doplaty": true,
		"pies_dobieg": true, "jajka_reczne": false,
		"rasa_urodziny": false, "skup_limit": false, "kalkulator": false}
static var switches: Dictionary = SWITCH_DEFAULTS.duplicate()
## 14.2.0 (A12b): akcje admina na WSZYSTKICH fermach - {"lis": unix, "zaraza": unix}
## (kazda ferma wykonuje raz, jesli swieze) i dzien / noc dla wszystkich.
static var global_actions: Dictionary = {}
static var global_day_night := -1


static func normalize_switches(raw: Variant) -> Dictionary:
	var out := SWITCH_DEFAULTS.duplicate()
	if typeof(raw) == TYPE_DICTIONARY:
		for key: String in SWITCH_DEFAULTS:
			if (raw as Dictionary).has(key):
				out[key] = bool((raw as Dictionary)[key])
	return out


static func set_switches(raw: Variant, persist: bool = true) -> void:
	switches = normalize_switches(raw)
	if persist:
		_save_cache()


static func switch_on(key: String) -> bool:
	return bool(switches.get(key, SWITCH_DEFAULTS.get(key, true)))


static func set_pause_state(raw_pauses: Variant, is_paused: bool, is_blocked: bool, is_off: bool,
		persist: bool = true) -> void:
	pauses = normalize_pauses(raw_pauses)
	paused_flag = is_paused
	blocked = is_blocked
	shut_down = is_off
	if persist:
		_save_cache()


## Czy w chwili `unix` czas stoi.
static func paused_at(unix: float) -> bool:
	for item: Array in pauses:
		if unix >= float(item[0]) and (float(item[1]) == 0.0 or unix < float(item[1])):
			return true
	return false


static func frozen_now() -> bool:
	return paused_at(Time.get_unix_time_from_system())


## Ile sekund z odcinka [a, b] przypada na pauzy (nadrabianie je pomija).
static func pause_overlap(a: float, b: float) -> float:
	if b <= a:
		return 0.0
	var now := Time.get_unix_time_from_system()
	var total := 0.0
	for item: Array in pauses:
		var start := maxf(a, float(item[0]))
		var end := minf(b, now if float(item[1]) == 0.0 else float(item[1]))
		if end > start:
			total += end - start
	return minf(total, b - a)


## Poprawne godziny: dzien obejmuje poludnie (od <= 12, do >= 13), bo noc
## liczy sie od poludnia do poludnia (Daylight.night_key).
static func normalize_hours(raw: Variant) -> Dictionary:
	var src: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	return {"stale": bool(src.get("stale", false)),
			"od": clampi(int(src.get("od", 7)), 0, 12),
			"do": clampi(int(src.get("do", 20)), 13, 24)}


static func set_hours(raw: Variant, persist: bool = true) -> void:
	hours = normalize_hours(raw)
	Daylight.configure(bool(hours["stale"]), int(hours["od"]), int(hours["do"]))
	if persist:
		_save_cache()


## Zamienia czas pisany po ludzku na sekundy: "30 s", "15 min", "6 h",
## "21 d", "18 tyg", "2 mies", "1 rok", tez laczone ("6 h 24 min").
## Sama liczba = sekundy. Bledny napis = 0.
static func parse(value: Variant) -> float:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return maxf(0.0, float(value))
	var text := str(value).strip_edges().to_lower().replace(",", ".")
	if text.is_empty():
		return 0.0
	var total := 0.0
	var number := ""
	var unit := ""
	var parts: Array[Array] = []
	for ch in text + " ":
		var is_num := (ch >= "0" and ch <= "9") or ch == "."
		if is_num:
			if not unit.is_empty():
				parts.append([number, unit])
				number = ""
				unit = ""
			number += ch
		elif ch == " ":
			continue
		else:
			unit += ch
	if not number.is_empty():
		parts.append([number, unit])
	for part: Array in parts:
		if not String(part[0]).is_valid_float():
			return 0.0
		var amount := float(part[0])
		var seconds := _unit_seconds(String(part[1]))
		if seconds < 0.0:
			return 0.0
		total += amount * seconds
	return total


## 14.2.0: "X zegara" w plikach danych = czas ZEGARA przy DOMYSLNYM tempie
## (tempo_gry i grupa z data/czas.json) -> czas natury. Zwykly zapis bez
## slowa "zegara" to czas natury jak dotad.
static func parse_for(group: String, value: Variant) -> float:
	var text := str(value).to_lower()
	if not text.contains("zegar"):
		return parse(value)
	for word: String in ["zegara", "zegar"]:
		text = text.replace(word, "")
	return parse(text) * default_factor(group)


## Mnoznik grupy przy tempie z pliku (bez ustawien admina).
static func default_factor(group: String) -> float:
	var base := file_settings()
	return float(base["tempo_gry"]) * float((base["tempo"] as Dictionary).get(group, 1.0))


static func _unit_seconds(unit: String) -> float:
	match unit:
		"", "s", "sek", "sekund", "sekundy":
			return 1.0
		"min", "m", "minut", "minuty":
			return 60.0
		"h", "godz", "godzin", "godziny", "godzina":
			return 3600.0
		"d", "dni", "dzien", "dzień", "doba", "doby":
			return 86400.0
		"tyg", "tydzien", "tydzień", "tygodni", "tygodnie":
			return 7.0 * 86400.0
		"mies", "miesiac", "miesiąc", "miesiecy", "miesięcy":
			return 30.0 * 86400.0
		"rok", "lat", "lata":
			return 365.0 * 86400.0
	return -1.0


## Tempo zapisane w data/czas.json (gdy admin niczego nie ustawil).
static func file_settings() -> Dictionary:
	var cfg: Dictionary = GameData.czas()
	var tempo := {}
	var raw: Dictionary = cfg.get("tempo", {})
	for group: String in GROUPS:
		tempo[group] = clampf(float(raw.get(group, 1.0)), TEMPO_MIN, TEMPO_MAX)
	return {"od": 0.0, "tempo_gry": clampf(float(cfg.get("tempo_gry", 1.0)), TEMPO_MIN, TEMPO_MAX),
			"tempo": tempo}


## Ustawienia obowiazujace w chwili `unix` (domyslnie teraz).
static func settings_at(unix: float = -1.0) -> Dictionary:
	if unix < 0.0:
		unix = Time.get_unix_time_from_system()
	var found: Dictionary = {}
	for entry: Dictionary in _history:
		if float(entry.get("od", 0.0)) <= unix:
			found = entry
		else:
			break
	if found.is_empty():
		if _history.is_empty():
			return file_settings()
		# Chwila sprzed pierwszej zmiany admina: wtedy obowiazywal plik.
		return file_settings()
	return found


static func current() -> Dictionary:
	return settings_at()


## Ile razy szybciej od natury biegnie `group` w chwili `unix`.
static func factor(group: String, unix: float = -1.0) -> float:
	var s := settings_at(unix)
	return float(s.get("tempo_gry", 1.0)) * float((s.get("tempo", {}) as Dictionary).get(group, 1.0))


## Mnozniki wszystkich grup naraz (jeden przeglad historii na krok symulacji).
static func factors_at(unix: float = -1.0) -> Dictionary:
	var s := settings_at(unix)
	var global := float(s.get("tempo_gry", 1.0))
	var tempo: Dictionary = s.get("tempo", {})
	var out := {}
	for group: String in GROUPS:
		out[group] = global * float(tempo.get(group, 1.0))
	return out


## Czas natury -> sekundy na zegarku przy obecnym tempie (do napisow w UI).
static func to_real(group: String, nature_seconds: float) -> float:
	return nature_seconds / maxf(0.000001, factor(group))


## Sekundy zegarka -> czas natury przy obecnym tempie.
static func to_nature(group: String, real_seconds: float) -> float:
	return real_seconds * factor(group)


static func history() -> Array:
	return _history.duplicate(true)


## Wczytuje historie (z bazy albo z pamieci urzadzenia). Wpisy sa
## sprawdzane i sortowane; zle wpisy przepadaja.
static func set_history(entries: Array, persist: bool = true) -> void:
	var clean: Array = []
	for raw: Variant in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry := normalize(raw)
		clean.append(entry)
	clean.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["od"]) < float(b["od"]))
	while clean.size() > HISTORY_MAX:
		clean.remove_at(0)
	_history = clean
	if persist:
		_save_cache()


## Jeden wpis w poprawnej postaci: od, tempo_gry, tempo{grupa: liczba}.
static func normalize(raw: Dictionary) -> Dictionary:
	var base := file_settings()
	var tempo := {}
	var raw_tempo: Variant = raw.get("tempo", {})
	for group: String in GROUPS:
		var value := float((base["tempo"] as Dictionary)[group])
		if typeof(raw_tempo) == TYPE_DICTIONARY and (raw_tempo as Dictionary).has(group):
			value = float((raw_tempo as Dictionary)[group])
		tempo[group] = clampf(value, TEMPO_MIN, TEMPO_MAX)
	return {
		"od": maxf(0.0, float(raw.get("od", 0.0))),
		"tempo_gry": clampf(float(raw.get("tempo_gry", base["tempo_gry"])), TEMPO_MIN, TEMPO_MAX),
		"tempo": tempo,
	}


## Historia z nowym wpisem od teraz (admin zmienia tempo).
static func history_with(settings: Dictionary, now: float = -1.0) -> Array:
	if now < 0.0:
		now = Time.get_unix_time_from_system()
	var entry := normalize(settings)
	entry["od"] = now
	var out := history()
	out.append(entry)
	while out.size() > HISTORY_MAX:
		out.remove_at(0)
	return out


static func load_cache() -> void:
	if not FileAccess.file_exists(CACHE_PATH):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(CACHE_PATH)) != OK:
		return
	if typeof(json.data) == TYPE_DICTIONARY:
		var hist: Variant = (json.data as Dictionary).get("historia", [])
		if typeof(hist) == TYPE_ARRAY:
			set_history(hist, false)
		set_hours((json.data as Dictionary).get("godziny", {}), false)
		set_pause_state((json.data as Dictionary).get("pauzy", []),
				bool((json.data as Dictionary).get("pauza", false)),
				bool((json.data as Dictionary).get("blokada", false)),
				bool((json.data as Dictionary).get("wylaczona", false)), false)
		set_switches((json.data as Dictionary).get("przelaczniki", {}), false)
		entry_blocked = bool((json.data as Dictionary).get("blokada_wejscia", false))
		bird_life_days = maxi(0, int((json.data as Dictionary).get("zycie_dni", 0)))
		banner_text = String((json.data as Dictionary).get("banner", "")).strip_edges().left(BANNER_MAX)
		var acts: Variant = (json.data as Dictionary).get("akcje", {})
		global_actions = (acts as Dictionary).duplicate() if acts is Dictionary else {}
		global_day_night = clampi(int((json.data as Dictionary).get("dzien_noc", -1)), -1, 1)
		Daylight.global_force = global_day_night


static func _save_cache() -> void:
	var file := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"historia": _history, "godziny": hours, "pauzy": pauses, "pauza": paused_flag,
			"blokada": blocked, "wylaczona": shut_down, "przelaczniki": switches,
			"akcje": global_actions, "dzien_noc": global_day_night, "blokada_wejscia": entry_blocked,
			"zycie_dni": bird_life_days, "banner": banner_text}))
	file.close()


## Czas natury w krotkim zapisie do napisow ("21 d", "18 tyg").
static func describe_nature(seconds: float) -> String:
	if seconds >= 14.0 * 86400.0 and fmod(seconds, 7.0 * 86400.0) < 1.0:
		return "%d tyg" % int(round(seconds / (7.0 * 86400.0)))
	if seconds >= 86400.0:
		return "%s d" % _short(seconds / 86400.0)
	if seconds >= 3600.0:
		return "%s h" % _short(seconds / 3600.0)
	if seconds >= 60.0:
		return "%s min" % _short(seconds / 60.0)
	return "%s s" % _short(seconds)


static func _short(value: float) -> String:
	if absf(value - round(value)) < 0.05:
		return str(int(round(value)))
	return ("%.1f" % value).replace(".", ",")
