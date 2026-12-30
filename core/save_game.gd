class_name SaveGame
extends RefCounted
## Zapis i odczyt stanu gry.
##
## Stan zamieniamy na zwykly slownik (`to_dict`), ktory idzie w dwa miejsca:
## do pliku `user://save.json` i — jesli wlaczony jest serwer — na serwer.
## Dzieki temu obie drogi zapisuja dokladnie to samo.
##
## Kazdy zapis ma numer wersji. Gdy format sie zmieni, podnosimy VERSION
## i dopisujemy migracje w `_migrate`, zeby stare zapisy dalo sie wczytac.

const PATH := "user://save.json"
## Numer formatu zapisu. Podnosic przy KAZDEJ zmianie ukladu pol.
const VERSION := 15


## Zamienia stan gry na slownik gotowy do zapisu.
##
## `unpaid_seconds` to czas, ktory JUZ uplynal, ale nie zostal jeszcze
## rozliczony w symulacji — tyle uzbieralo sie, gdy okno bylo nieaktywne.
## Odejmujemy go od stempla czasu, bo `saved_at` ma oznaczac ostatnia
## POLICZONA chwile gospodarstwa, a nie moment zapisu na dysk.
##
## Bez tego ginela cala noc: karta stala w tle, gospodarstwo nie liczylo
## nic, a autozapis co osiem sekund wbijal swiezy stempel. Po przeladowaniu
## gra widziala "od ostatniego zapisu minela sekunda" i caly uzbierany czas
## przepadal razem z jajami i pieniedzmi z nocy.
## 15.3.0 (CZ1): `stamp` >= 0 - gotowy czas zapisu (Game.save przed odpowiedzia serwera).
static func to_dict(state: FarmState, unpaid_seconds: float = 0.0, stamp: float = -1.0) -> Dictionary:
	var hens := []
	for hen: Chicken in state.chickens:
		hens.append(hen.to_dict())
	var batches := []
	for batch: EggBatch in state.incubating:
		batches.append({"breed": batch.breed_id, "elapsed": batch.elapsed, "count": batch.count,
				"t": batch.traits})
	var chicks := []
	for chick: Chick in state.chicks:
		chicks.append({"breed": chick.breed_id, "grown": chick.grown, "rooster": chick.rooster,
				"sick": chick.sick, "sick_s": chick.sick_seconds, "t": chick.traits})
	var corpses := []
	for corpse: Corpse in state.corpses:
		corpses.append(corpse.to_dict())
	return {
		"version": VERSION,
		"saved_at": stamp if stamp >= 0.0 else GameClock.now() - maxf(0.0, unpaid_seconds),
		"money": state.money,
		"eggs": state.eggs,
		"eggs_on_ground": state.eggs_on_ground,
		"feed": state.feed,
		"days": state.days,
		"founded_day": state.founded_day,
		"subsidy_day": state.subsidy_day,
		"daily_subsidy_day": state.daily_subsidy_day,
		"rescue_used": state.rescue_used,
		"global_done": state.global_done,
		"fixed_hours": state.fixed_hours,
		"transfers_done": state.transfers_done,
		"curse_day": state.curse_day,
		"tutorial_seen": state.tutorial_seen,
		"news_seen": state.news_seen,
		"market_day": state.market_day,
		"contest_entry": state.contest_entry,
		"medals": state.medals,
		"contest_seen": state.contest_seen,
		"market_sold": state.market_sold,
		"day_start_hour": state.day_start_hour,
		"day_end_hour": state.day_end_hour,
		"played_real": state.played_real,
		"button_modes": state.button_modes,
		"egg_mode": state.egg_mode,
		"birthday_on": state.birthday_on,
		"birthday_opened": state.birthday_opened,
		"birthday_name": state.birthday_name,
		"birthday_since": state.birthday_since,
		"cursed_by": state.cursed_by,
		"zegar": state.clock_flags,
		"zgl": state.report_log,
		"pies_zdechl": state.dog_died_at,
		"powstala": state.created_at,
		"zam": state.order,
		"ochrona_koniec": state.protect_over,
		"pies_brak_los": state.dog_gone_rolls,
		"fires": state.fires,
		"xmas_on": state.xmas_on,
		"xmas_opened": state.xmas_opened,
		"xmas_since": state.xmas_since,
		"magic_eggs": state.magic_eggs,
		"magic_ground": state.magic_ground,
		"magic_incubating": state.magic_incubating,
		"creatures": state.creatures,
		"ruins": state.ruins,
		"fire_levels": state.fire_levels,
		"next_bird_id": state.next_bird_id,
		"breed_pairs": state.breed_pairs,
		"fert_eggs": state.fert_eggs,
		"fert_ground": state.fert_ground,
		"unlocked": state.unlocked_breeds,
		"chickens": hens,
		"incubating": batches,
		"chicks": chicks,
		"corpses": corpses,
		"incubator_level": state.incubator_level,
		"coop_level": state.coop_level,
		"storage_level": state.storage_level,
		"guard_level": state.guard_level,
		"dog_level": state.dog_level,
		"dog_age": state.dog_age,
		"dog_life": state.dog_life,
		"dogs_owned": state.dogs_owned,
		"construction": state.construction,
		"egg_ages": state.egg_ages,
		"rooster_hints": state.rooster_hints,
		"fox_roll_timer": state.fox_roll_timer,
		"fox_hand_scared": state.fox_hand_scared,
		"fox_comeback_left": state.fox_comeback_left,
		"fox_comeback_streak": state.fox_comeback_streak,
		"fox_rest_left": state.fox_rest_left,
		"fox_order_done": state.fox_order_done,
		"plague_order_done": state.plague_order_done,
		"orders_done": state.orders_done,
		"farm_name": state.farm_name,
		"disease_timer": state.disease_timer,
		"outbreak_on": state.outbreak_on,
		"outbreak_left": state.outbreak_left,
		"outbreak_timer": state.outbreak_timer,
		"outbreak_dead": state.outbreak_dead,
		"outbreak_breed": state.outbreak_breed,
		"outbreak_survive": state.outbreak_survive,
		"outbreak_stage": state.outbreak_stage,
		"fox_night_key": state.fox_night_key,
		"fox_night_at": state.fox_night_at,
		"outbreak_saved": state.outbreak_saved,
		"disease_calm": state.disease_calm,
		"outbreak_pierce": state.outbreak_pierce,
		"paruvex_eta": state.paruvex_eta,
		"journal": state.journal,
		"journal_hour": state.journal_hour,
		"journal_counts": state.journal_counts,
		"journal_batch": state.journal_batch,
		"fox_visit_left": state.fox_visit_left,
		"fox_pending": state.fox_pending,
		"event_dry": state.event_dry,
		"hunger_seconds": state.hunger_seconds,
		"intro_seen": state.intro_seen,
		"won": state.won,
		"win_reason": state.win_reason,
	}


## Odtwarza stan ze slownika. Zwraca pusty slownik, gdy danych nie da sie uzyc;
## inaczej {"state": FarmState, "elapsed": sekundy od zapisu, "saved_at": czas}.
static func from_dict(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	var version := int(data.get("version", 0))
	if version > VERSION:
		push_warning("SaveGame: zapis pochodzi z nowszej wersji gry (%d) — pomijam go" % version)
		return {}
	data = _migrate(data, version)

	var state := FarmState.new()
	state.money = float(data.get("money", 0))
	state.feed = float(data.get("feed", 0.0))
	state.days = maxi(0, int(data.get("days", 0)))
	# 13.7.0: dzien kalendarzowy. Stary zapis: licznik dni idzie dalej od
	# tego, co gracz mial, a od dzis rosnie o polnocy.
	state.founded_day = int(data.get("founded_day", -1))
	state.subsidy_day = int(data.get("subsidy_day", -1))
	state.daily_subsidy_day = int(data.get("daily_subsidy_day", -1))
	state.rescue_used = bool(data.get("rescue_used", false))
	var gd: Variant = data.get("global_done", {})
	state.global_done = (gd as Dictionary).duplicate() if gd is Dictionary else {}
	state.fixed_hours = bool(data.get("fixed_hours", false))
	var got: Variant = data.get("transfers_done", [])
	state.transfers_done = []
	if typeof(got) == TYPE_ARRAY:
		for id: Variant in got:
			state.transfers_done.append(str(id))
	state.curse_day = int(data.get("curse_day", -1))
	state.tutorial_seen = bool(data.get("tutorial_seen", true))
	state.news_seen = String(data.get("news_seen", ""))
	state.market_day = int(data.get("market_day", 0))
	state.market_sold = maxi(0, int(data.get("market_sold", 0)))
	# 15.1.0 (KW1): konkurs pieknosci.
	var contest_entry: Variant = data.get("contest_entry", {})
	if contest_entry is Dictionary and (contest_entry as Dictionary).get("bird") is Dictionary:
		state.contest_entry = (contest_entry as Dictionary).duplicate(true)
	var medals: Variant = data.get("medals", [])
	if medals is Array:
		for m: Variant in medals:
			if m is Dictionary:
				state.medals.append((m as Dictionary).duplicate())
	var seen: Variant = data.get("contest_seen", {})
	if seen is Dictionary:
		state.contest_seen = (seen as Dictionary).duplicate()
	state.day_start_hour = clampi(int(data.get("day_start_hour", 7)), 0, 12)
	state.day_end_hour = clampi(int(data.get("day_end_hour", 20)), 13, 24)
	if state.founded_day < 0:
		state.founded_day = FarmState.day_index(GameClock.now()) - state.days
	state.played_real = maxf(0.0, float(data.get("played_real", 0.0)))
	state.birthday_on = bool(data.get("birthday_on", false))
	state.birthday_opened = bool(data.get("birthday_opened", false))
	state.birthday_name = str(data.get("birthday_name", "")).left(30)
	state.birthday_since = float(data.get("birthday_since", 0.0))
	state.cursed_by = str(data.get("cursed_by", "")).left(40)
	state.clock_flags = []
	var zegar: Variant = data.get("zegar", [])
	if zegar is Array:
		for f: Variant in (zegar as Array).slice(-30):
			if f is Array and (f as Array).size() >= 2:
				state.clock_flags.append([float(f[0]), float(f[1])])
	state.dog_died_at = maxf(0.0, float(data.get("pies_zdechl", 0.0)))
	state.created_at = maxf(0.0, float(data.get("powstala", 0.0)))
	state.order = (data.get("zam", {}) as Dictionary).duplicate(true) if data.get("zam") is Dictionary else {}
	state.protect_over = bool(data.get("ochrona_koniec", false))
	state.dog_gone_rolls = maxi(0, int(data.get("pies_brak_los", 0)))
	state.report_log = []
	var zgl: Variant = data.get("zgl", [])
	if zgl is Array:
		for t: Variant in (zgl as Array).slice(-10):
			state.report_log.append(float(t))
	# 14.8.0 (SW1): swieta, tajemnicze jaja, stworzenia.
	state.xmas_on = bool(data.get("xmas_on", false))
	state.xmas_opened = bool(data.get("xmas_opened", false))
	state.xmas_since = float(data.get("xmas_since", 0.0))
	state.magic_eggs = []
	state.magic_incubating = []
	state.creatures = []
	var m_eggs: Variant = data.get("magic_eggs", [])
	if m_eggs is Array:
		for k: Variant in m_eggs:
			if not FarmState.magic_kind(k).is_empty():
				state.magic_eggs.append(FarmState.magic_kind(k))
	state.magic_ground = []
	var m_ground: Variant = data.get("magic_ground", [])
	if m_ground is Array:
		for item: Variant in m_ground:
			if item is Array and (item as Array).size() >= 2 and not FarmState.magic_kind(item[0]).is_empty():
				state.magic_ground.append([FarmState.magic_kind(item[0]), clampi(int(item[1]), 0, 63)])
	var m_inc: Variant = data.get("magic_incubating", [])
	if m_inc is Array:
		for item: Variant in m_inc:
			if item is Array and (item as Array).size() >= 2 and not FarmState.magic_kind(item[0]).is_empty():
				state.magic_incubating.append([FarmState.magic_kind(item[0]), maxf(0.0, float(item[1]))])
	var crs: Variant = data.get("creatures", [])
	if crs is Array:
		for k: Variant in crs:
			if not FarmState.magic_kind(k).is_empty():
				state.creatures.append(FarmState.magic_kind(k))
	# 14.9.0 (OD1): poziomy sprzed pozaru.
	state.fire_levels = {}
	var f_lv: Variant = data.get("fire_levels", {})
	if f_lv is Dictionary:
		for id: String in FarmState.FIRE_BUILDINGS:
			if (f_lv as Dictionary).has(id):
				state.fire_levels[id] = clampi(int((f_lv as Dictionary)[id]), 0, 20)
	# 14.7.0 (PZ1): pozary i ruiny (starsze zapisy ich nie znaja).
	state.fires = {}
	state.ruins = {}
	var fires: Variant = data.get("fires", {})
	var ruins: Variant = data.get("ruins", {})
	for id: String in FarmState.FIRE_BUILDINGS:
		if fires is Dictionary and (fires as Dictionary).get(id) is Array \
				and ((fires as Dictionary)[id] as Array).size() >= 3:
			var f: Array = (fires as Dictionary)[id]
			state.fires[id] = [maxf(0.0, float(f[0])), float(f[1]) if float(f[1]) >= 0.0 else -1.0,
					maxf(0.0, float(f[2])), maxf(0.0, float(f[3])) if f.size() >= 4 else 0.0,
					maxf(0.0, float(f[4])) if f.size() >= 5 else 0.0]
		if ruins is Dictionary and str((ruins as Dictionary).get(id, "")) in ["damaged", "burned"]:
			state.ruins[id] = str((ruins as Dictionary)[id])
	var egg_mode := str(data.get("egg_mode", ""))
	state.egg_mode = egg_mode if egg_mode in ["", "single", "easy"] else ""
	var modes: Variant = data.get("button_modes", {})
	state.button_modes = {}
	if typeof(modes) == TYPE_DICTIONARY:
		for kind: Variant in modes:
			state.button_modes[str(kind)] = bool(modes[kind])
	state.incubator_level = maxi(0, int(data.get("incubator_level", 0)))
	state.coop_level = maxi(0, int(data.get("coop_level", 0)))
	state.storage_level = maxi(0, int(data.get("storage_level", 0)))
	state.guard_level = maxi(0, int(data.get("guard_level", 0)))
	state.dog_level = maxi(0, int(data.get("dog_level", 0)))
	# 13.0: stare zapisy nie znaja wieku psa - pies dostaje nowe zycie od zera.
	state.dog_age = maxf(0.0, float(data.get("dog_age", 0.0)))
	state.dog_life = maxf(0.0, float(data.get("dog_life", 0.0)))
	if state.dog_level > 0 and state.dog_life <= 0.0:
		state.roll_dog_life()
	# 14.2.0: stare zapisy nie znaja historii psow - liczy sie obecny pies.
	state.dogs_owned.clear()
	var owned_dogs: Variant = data.get("dogs_owned", [])
	if owned_dogs is Array:
		for level: Variant in owned_dogs:
			if int(level) > 0 and not state.dogs_owned.has(int(level)):
				state.dogs_owned.append(int(level))
	if state.dog_level > 0 and not state.dogs_owned.has(state.dog_level):
		state.dogs_owned.append(state.dog_level)
	# Wizyty lisa nie przenosimy przez zapis: gracz, ktory wylaczyl gre
	# w trakcie, nie ma czego przeganiac po powrocie.
	state.fox_visit_left = 0.0
	state.fox_lurk_left = 0.0
	state.fox_pending = 0
	state.fox_kill_left = 0
	state.fox_kill_extra = 0
	state.fox_kill_timer = 0.0
	state.fox_taps_left = 0
	state.fox_hp_max = 0
	# Licznik do losowania i znacznik recznego przegonienia przenosza sie —
	# dzieki temu kara za przegonienie golymi rekami przezywa wylaczenie gry.
	state.fox_roll_timer = maxf(0.0, float(data.get("fox_roll_timer", 0.0)))
	state.fox_hand_scared = bool(data.get("fox_hand_scared", false))
	state.fox_comeback_left = maxf(0.0, float(data.get("fox_comeback_left", 0.0)))
	state.fox_comeback_streak = maxi(0, int(data.get("fox_comeback_streak", 0)))
	state.fox_rest_left = maxf(0.0, float(data.get("fox_rest_left", 0.0)))
	state.fox_order_done = maxf(0.0, float(data.get("fox_order_done", 0.0)))
	state.plague_order_done = maxf(0.0, float(data.get("plague_order_done", 0.0)))
	var done: Variant = data.get("orders_done", {})
	state.orders_done = {}
	if typeof(done) == TYPE_DICTIONARY:
		for kind: Variant in done:
			state.orders_done[str(kind)] = float(done[kind])
	state.farm_name = FarmState.clean_farm_name(str(data.get("farm_name", "")))
	state.disease_timer = maxf(0.0, float(data.get("disease_timer", 0.0)))
	# Ognisko choroby (od 12.20). Starsze zapisy go nie znaja — zaczynaja bez
	# ogniska i bez okresu spokoju; chore kury ze starego zapisu i tak dojda
	# do konca choroby.
	state.outbreak_on = bool(data.get("outbreak_on", false))
	state.outbreak_left = maxi(0, int(data.get("outbreak_left", 0)))
	state.outbreak_timer = maxf(0.0, float(data.get("outbreak_timer", 0.0)))
	state.outbreak_dead = maxi(0, int(data.get("outbreak_dead", 0)))
	# 12.22: stare zapisy nie maja rasy ogniska - wtedy zaraza obejmuje rase
	# pierwszej chorej (Simulation._outbreak_breed_of).
	state.outbreak_breed = String(data.get("outbreak_breed", ""))
	state.outbreak_survive = clampf(float(data.get("outbreak_survive", 0.0)), 0.0, 1.0)
	state.outbreak_stage = clampi(int(data.get("outbreak_stage", 0)), 0, 2)
	state.fox_night_key = int(data.get("fox_night_key", -1))
	state.fox_night_at = maxf(0.0, float(data.get("fox_night_at", 0.0)))
	state.outbreak_saved = maxi(0, int(data.get("outbreak_saved", 0)))
	state.disease_calm = maxf(0.0, float(data.get("disease_calm", 0.0)))
	state.outbreak_pierce = bool(data.get("outbreak_pierce", false)) and state.outbreak_on
	state.paruvex_eta = maxf(0.0, float(data.get("paruvex_eta", 0.0)))
	state.journal.clear()
	var raw_journal: Variant = data.get("journal", [])
	if raw_journal is Array:
		for item: Variant in raw_journal:
			if item is Array and (item as Array).size() >= 2:
				var important := 1 if (item as Array).size() < 3 else int(item[2])
				state.journal.append([float(item[0]), str(item[1]), important])
	state.journal_hour = int(data.get("journal_hour", -1))
	var raw_counts: Variant = data.get("journal_counts", {})
	state.journal_counts = (raw_counts as Dictionary).duplicate() if raw_counts is Dictionary else {}
	var raw_batch: Variant = data.get("journal_batch", {})
	state.journal_batch = (raw_batch as Dictionary).duplicate(true) if raw_batch is Dictionary else {}
	state.fox_massacre = false
	state.rooster_hints = Dictionary(data.get("rooster_hints", {}))
	# Licznik suchych minut przenosi sie przez zapis — na tym polega narastanie
	# szansy przy graniu z doskoku. Stare zapisy zaczynaja od zera.
	state.event_dry = {}
	for key: String in ["fox", "disease"]:
		state.event_dry[key] = maxf(0.0, float(
				(data.get("event_dry", {}) as Dictionary).get(key, 0.0)))
	state.hunger_seconds = maxf(0.0, float(data.get("hunger_seconds", 0.0)))
	# Budowy w toku (od 12.19). Starsze zapisy ich nie znaja.
	# 14.5.1 (hotfix 6.12, zgloszenie gracza): brakowalo "guard" - budowa
	# plotu znikala przy kazdym wczytaniu fermy (zaplacone, a plot sie nie
	# budowal / zaczynal od nowa).
	state.construction = {}
	var jobs: Variant = data.get("construction", {})
	if jobs is Dictionary:
		for id: String in ["coop", "storage", "incubator", "guard"]:
			var job: Variant = (jobs as Dictionary).get(id, [])
			if job is Array and (job as Array).size() >= 2:
				var left := maxf(0.0, float(job[0]))
				var total := maxf(left, float(job[1]))
				state.construction[id] = [left, total]
				# 15.0.4 (RB1): zaplacona kwota (zwrot przy przerwaniu).
				if (job as Array).size() >= 3:
					(state.construction[id] as Array).append(maxf(0.0, float(job[2])))
	state.intro_seen = bool(data.get("intro_seen", false))
	state.won = bool(data.get("won", false))
	state.win_reason = String(data.get("win_reason", ""))
	# Jaja liczone wedlug rasy kury, ktora je zniosla.
	for breed_id: String in Dictionary(data.get("eggs", {})):
		if GameData.breed(breed_id).is_empty():
			continue
		var count := int(Dictionary(data.get("eggs", {}))[breed_id])
		if count > 0:
			state.eggs[breed_id] = count
	# Metryka wieku jaj. Zapisy sprzed wersji 12.4 jej nie maja — wtedy
	# traktujemy caly magazyn jako swiezy, bo karanie gracza za zmiane
	# w kodzie byloby nie w porzadku. Gdy metryka jest, przycinamy ja do
	# faktycznego stanu magazynu, zeby obie liczby nigdy sie nie rozjechaly.
	for breed_id: String in state.eggs:
		var zapisane: Array = (data.get("egg_ages", {}) as Dictionary).get(breed_id, [])
		var buckets: Array = []
		var razem := 0
		for bucket: Variant in zapisane:
			if not (bucket is Array) or (bucket as Array).size() < 2:
				continue
			var count2 := maxi(0, int((bucket as Array)[0]))
			if count2 <= 0:
				continue
			razem += count2
			buckets.append([count2, maxf(0.0, float((bucket as Array)[1]))])
		var maja := int(state.eggs[breed_id])
		if razem > maja:
			# Wiecej w metryce niz w magazynie: scinamy od najstarszych.
			var nadmiar := razem - maja
			while nadmiar > 0 and not buckets.is_empty():
				var w_wiaderku := int(buckets[0][0])
				if w_wiaderku > nadmiar:
					buckets[0][0] = w_wiaderku - nadmiar
					nadmiar = 0
				else:
					nadmiar -= w_wiaderku
					buckets.remove_at(0)
		elif razem < maja:
			buckets.append([maja - razem, 0.0])
		if not buckets.is_empty():
			state.egg_ages[breed_id] = buckets
	for breed_id: String in data.get("eggs_on_ground", []):
		if not GameData.breed(FarmState.breed_of_key(breed_id)).is_empty():
			state.eggs_on_ground.append(breed_id)
	# 15.0.0 (KW1): zaplodnione jaja (magazyn i wybieg) i pary rozplodowe.
	# 15.3.8 (zapis 15): zaplodnione w magazynie to liczby; stary zapis (lista)
	# zamienia sie na liczbe.
	var fsrc: Variant = data.get("fert_eggs", {})
	if fsrc is Dictionary:
		for breed_id: Variant in fsrc:
			if GameData.breed(String(breed_id)).is_empty():
				continue
			var v: Variant = fsrc[breed_id]
			var n := (v as Array).size() if v is Array else int(v)
			if n > 0:
				state.fert_eggs[String(breed_id)] = n
	for key: String in ["fert_ground"]:
		var src: Variant = data.get(key, {})
		var dst: Dictionary = state.fert_ground
		if src is Dictionary:
			for breed_id: Variant in src:
				if GameData.breed(String(breed_id)).is_empty() or not (src[breed_id] is Array):
					continue
				var list := []
				# 15.2.2: jajo nie niesie cech (stare zapisy - cechy pomijamy).
				for _t: Variant in src[breed_id]:
					list.append([])
				if not list.is_empty():
					dst[String(breed_id)] = list
	# Jajo "z:" na wybiegu bez cech (uszkodzony zapis) - zwykle jajo.
	var fert_on_ground := {}
	for i in state.eggs_on_ground.size():
		var key := state.eggs_on_ground[i]
		if FarmState.is_fert_key(key):
			var breed := FarmState.breed_of_key(key)
			fert_on_ground[breed] = int(fert_on_ground.get(breed, 0)) + 1
			if int(fert_on_ground[breed]) > (state.fert_ground.get(breed, []) as Array).size():
				state.eggs_on_ground[i] = breed
	for breed: Variant in state.fert_ground.keys():
		var have := int(fert_on_ground.get(breed, 0))
		var list: Array = state.fert_ground[breed]
		while list.size() > have:
			list.pop_back()
		if list.is_empty():
			state.fert_ground.erase(breed)
	state.next_bird_id = maxi(1, int(data.get("next_bird_id", 1)))
	var pairs: Variant = data.get("breed_pairs", {})
	if pairs is Dictionary:
		for breed_id: Variant in pairs:
			var ids: Variant = pairs[breed_id]
			if ids is Array and (ids as Array).size() >= 2:
				state.breed_pairs[String(breed_id)] = [int(ids[0]), int(ids[1])]
	for breed_id: String in data.get("unlocked", []):
		if not GameData.breed(breed_id).is_empty() and not state.unlocked_breeds.has(breed_id):
			state.unlocked_breeds.append(breed_id)
	for entry: Dictionary in data.get("chickens", []):
		var breed_id := String(entry.get("breed", ""))
		# Rasa mogla zniknac z breeds.json — taka kura przepada, zamiast psuc zapis.
		if GameData.breed(breed_id).is_empty():
			push_warning("SaveGame: pomijam kure nieznanej rasy '%s'" % breed_id)
			continue
		state.chickens.append(Chicken.from_dict(entry))
	for entry: Dictionary in data.get("incubating", []):
		var breed_id := String(entry.get("breed", ""))
		if GameData.breed(breed_id).is_empty():
			continue
		var batch := EggBatch.create(breed_id, maxi(1, int(entry.get("count", 1))),
				float(entry.get("elapsed", 0.0)))
		# 15.0.0: partie sprzed v14 nie maja cech - pisklęta dostana losowe.
		var bt: Variant = entry.get("t", [])
		if bt is Array and (bt as Array).size() >= BirdTraits.COUNT:
			batch.traits = BirdTraits.sanitize(bt)
		state.incubating.append(batch)
	for entry: Dictionary in data.get("chicks", []):
		var breed_id := String(entry.get("breed", ""))
		if GameData.breed(breed_id).is_empty():
			continue
		# Zapisy sprzed 12.18 nie znaly plci piskląt - wtedy kazde bylo kurka.
		var chick := Chick.create(breed_id, float(entry.get("grown", 0.0)),
				bool(entry.get("rooster", false)))
		chick.sick = bool(entry.get("sick", false))
		chick.sick_seconds = float(entry.get("sick_s", 0.0))
		chick.traits = BirdTraits.sanitize(entry.get("t", null))
		state.chicks.append(chick)
	for entry: Dictionary in data.get("corpses", []):
		if GameData.breed(String(entry.get("breed", ""))).is_empty():
			continue
		state.corpses.append(Corpse.from_dict(entry))
	state.ensure_starting_unlocks()
	state.ensure_bird_ids()
	state.prune_pairs()

	var saved_at := float(data.get("saved_at", 0.0))
	var elapsed := maxf(0.0, GameClock.now() - saved_at)
	return {"state": state, "elapsed": elapsed, "saved_at": saved_at}


## Zapisuje stan do pliku. Zwraca false, jesli zapis sie nie powiodl.
static func save_state(state: FarmState, path: String = PATH, unpaid_seconds: float = 0.0,
		stamp: float = -1.0) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("SaveGame: nie moge zapisac do %s (blad %d)" % [path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(to_dict(state, unpaid_seconds, stamp)))
	file.close()
	return true


static func has_save(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)


static func clear(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Wczytuje zapis z pliku; pusty slownik, gdy pliku nie ma albo jest zepsuty.
static func load_state(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_error("SaveGame: zapis %s jest uszkodzony — zaczynam nowa gre" % path)
		return {}
	return from_dict(json.data)


## Przenosi dane ze starszych formatow do biezacego.
static func _migrate(data: Dictionary, from_version: int) -> Dictionary:
	if from_version < 1:
		data["version"] = 1
	if from_version < 2:
		# Wersja 2 dodala inkubator, pisklęta, licznik dni i odblokowane rasy.
		data["incubating"] = []
		data["chicks"] = []
		data["days"] = 0
		data["unlocked"] = []
		data["version"] = 2
	if from_version < 3:
		# Wersja 3: jaja liczone wedlug rasy, pieniadze ulamkowe (zlotowki
		# i grosze), choroby, glod, zwloki, lis i rozbudowa inkubatora.
		# Stare jaja bez przypisanej rasy trafiaja na pierwsza posiadana kure.
		var fallback := "leghorn"
		for entry: Dictionary in data.get("chickens", []):
			fallback = String(entry.get("breed", fallback))
			break
		var stored_eggs := int(data.get("eggs", 0))
		data["eggs"] = {fallback: stored_eggs} if stored_eggs > 0 else {}
		var ground := int(data.get("eggs_on_ground", 0))
		var ground_list := []
		for i in maxi(0, ground):
			ground_list.append(fallback)
		data["eggs_on_ground"] = ground_list
		data["corpses"] = []
		data["incubator_level"] = 0
		data["won"] = false
		data["version"] = 3
	if from_version < 4:
		# Wersja 4: poziomy kurnika, magazynu i obrony przed lisem. Stare
		# zapisy zaczynaja od poziomu poczatkowego kazdego budynku.
		data["coop_level"] = 0
		data["storage_level"] = 0
		data["guard_level"] = 0
		data["dog_level"] = 0
		data["version"] = 4
	if from_version < 5:
		# Wersja 5 dzieli stado na kury i koguty, a kura bez koguta swojej rasy
		# nie znosi jaj. W starym zapisie kogutow nie bylo wcale, wiec gra
		# zatrzymalaby sie w miejscu: kazda rasa dostaje jednego koguta
		# w prezencie, zeby wczytana farma dzialala tak jak przed aktualizacja.
		var birds: Array = data.get("chickens", [])
		var vaccinated_breeds := {}
		for entry: Dictionary in birds:
			var breed_id := String(entry.get("breed", ""))
			if breed_id.is_empty():
				continue
			# Kogut przychodzi zaszczepiony, jesli choc jedna kura tej rasy byla —
			# inaczej aktualizacja sama wpuscilaby choroby do zdrowego stada.
			if not vaccinated_breeds.has(breed_id) or bool(entry.get("vax", false)):
				vaccinated_breeds[breed_id] = bool(entry.get("vax", false))
		var gifted: Array = []
		for breed_id: String in vaccinated_breeds:
			var rooster := Chicken.create_rooster(breed_id)
			rooster.vaccinated = bool(vaccinated_breeds[breed_id])
			gifted.append(rooster.to_dict())
		data["chickens"] = birds + gifted
		data["version"] = 5
	if from_version < 6:
		# Wersja 6 rozbija obrone przed lisem na DWIE niezalezne rzeczy.
		# Wczesniej byla jedna drabinka 0-5, w ktorej plot i pies robily to
		# samo: podbijaly szanse, ze lis zawroci przy bramie. Teraz plot
		# decyduje, czy lis wejdzie, a pies — jak szybko wyleci.
		#
		# Przeliczamy hojnie: nikt nie moze stracic tego, za co zaplacil.
		# stary poziom -> [plot, pies]
		var mapa := {0: [0, 0], 1: [1, 0], 2: [1, 1], 3: [2, 1], 4: [2, 2], 5: [3, 2]}
		var stary := clampi(int(data.get("guard_level", 0)), 0, 5)
		var nowe: Array = mapa.get(stary, [0, 0])
		data["guard_level"] = nowe[0]
		data["dog_level"] = nowe[1]
		data["version"] = 6
	if from_version < 7:
		# Wersja 7 (13.0.2): piec psow zamiast dwoch. Stary kundel (1) to dzis
		# maly tchorzliwy kundel (2) - troche lepszy od niego, wiec nikt nie
		# traci; owczarek (2) przesuwa sie na swoje nowe miejsce (4).
		var psy := {0: 0, 1: 2, 2: 4}
		data["dog_level"] = psy.get(clampi(int(data.get("dog_level", 0)), 0, 2), 0)
		data["version"] = 7
	if from_version < 8:
		_migrate_to_nature_time(data)
		data["version"] = 8
	if from_version < 9:
		# 14.0: plot z 4 poziomow (0 = brak, 50/65/80/95%) na 10 (0 = start 10%,
		# co 10% do 90%, poziom 9 = 95%). Najblizszy nowy poziom o tej samej
		# albo wyzszej ochronie - nikt nie traci.
		var old_guard := int(data.get("guard_level", 0))
		data["guard_level"] = [0, 4, 6, 7, 9][clampi(old_guard, 0, 4)]
		data["version"] = 9
	if from_version < 10:
		# 14.1.1 (wlasciciel 1.12): spokoj po zarazie liczy sie zegarem, co
		# najmniej 3 prawdziwe dni. Trwajacy spokoj (dotad sekundy natury)
		# podnosimy do 3 dni.
		if float(data.get("disease_calm", 0.0)) > 0.0:
			data["disease_calm"] = maxf(float(data["disease_calm"]) / OLD_REAL_TO_NATURE, 3.0 * 86400.0)
		data["version"] = 10
	if from_version < 11:
		# 14.2.0 (SZ1, wlasciciel 1.12): spokoj po zarazie w czasie NATURY,
		# 1 doba zegara przy domyslnym tempie. Trwajacy spokoj (dotad sekundy
		# zegara) najwyzej 1 doba, przeliczony na czas natury.
		if float(data.get("disease_calm", 0.0)) > 0.0:
			data["disease_calm"] = minf(float(data["disease_calm"]), 86400.0) * Czas.default_factor("choroba")
		data["version"] = 11
	if from_version < 12:
		# 14.2.5: zycie psa w sekundach ZEGARA (godziny z pliku). Obecny pies
		# dostaje nowe zycie z nowego przedzialu, zachowujac przezyty ulamek.
		var life := float(data.get("dog_life", 0.0))
		var age := float(data.get("dog_age", 0.0))
		var level := int(data.get("dog_level", 0))
		if level > 0 and life > 0.0:
			var dogs: Array = GameData.balance().get("buildings", {}).get("dog", {}).get("upgrades", [])
			if not dogs.is_empty():
				var cfg: Dictionary = dogs[mini(level, dogs.size()) - 1]
				# Wersja 12 trzymala sekundy ZEGARA - plik ma juz czas natury.
				var new_life := (float(cfg.get("life_seconds_min", 86400.0)) + float(cfg.get("life_seconds_max", 86400.0))) \
						/ 2.0 / Czas.default_factor("pies")
				data["dog_age"] = clampf(age / life, 0.0, 0.99) * new_life
				data["dog_life"] = new_life
		data["version"] = 12
	if from_version < 13:
		# 14.2.6: zycie psa i wiek zwlok z glodu znow w czasie NATURY (z tempem).
		# Sekundy zegara x domyslny mnoznik grupy (dzis tempo = domyslne).
		for key: String in ["dog_age", "dog_life"]:
			if data.has(key):
				data[key] = float(data[key]) * Czas.default_factor("pies")
		var corpses: Variant = data.get("corpses", [])
		if corpses is Array:
			for item: Variant in corpses:
				if item is Dictionary and String((item as Dictionary).get("cause", "hunger")) == "hunger":
					(item as Dictionary)["elapsed"] = float((item as Dictionary).get("elapsed", 0.0)) \
							* Czas.default_factor("zwloki")
		data["version"] = 13
	if from_version < 14:
		# 15.0.0 (KW1): cechy, numery i wiek ptakow uzupelnia odczyt
		# (Chicken.from_dict, ensure_bird_ids) - tu nic do przeliczenia.
		data["version"] = 14
	return data


## 13.7.0: liczniki czasu przechodza na CZAS NATURY (Czas). Stare zapisy
## mialy dwie miary: "sekundy gry" (zegar / 3: jaja, inkubator, piskleta,
## zwloki, glod) i sekundy zegara (budowy, pies, psucie jaj, lis, choroba).
## Czasy zdarzen w czas.json to dawne sekundy zegara x 48 (domyslne tempo
## 48 = gra jak dotad), wiec sekundy zegara mnozymy przez 48. Postep jajka,
## wylegu i dorastania przenosimy PROCENTOWO - biologia ma inne czasy.
const OLD_REAL_TO_NATURE := 48.0
const OLD_GAME_TO_NATURE := 144.0
const OLD_EGG_SECONDS := {"leghorn": 4.0, "rhode": 4.5, "szabo": 14.9, "nagoszyja": 6.2, "marans": 6.2, "araukana": 5.6, "jedwabista": 11.2, "serama": 9.3, "brahma": 7.5, "czubatka": 11.2, "pavlovskaya": 14.9, "feniks": 14.9, "deathlayer": 5.0, "sultanka": 11.2, "onagadori": 16.0, "dongtao": 18.7, "cemani": 14.0}
const OLD_INCUBATE_SECONDS := {"leghorn": 60, "rhode": 72, "szabo": 87, "nagoszyja": 104, "marans": 122, "araukana": 143, "jedwabista": 167, "serama": 194, "brahma": 229, "czubatka": 268, "pavlovskaya": 315, "feniks": 366, "deathlayer": 425, "sultanka": 493, "onagadori": 574, "dongtao": 654, "cemani": 758}
const OLD_GROW_SECONDS := {"leghorn": 90, "rhode": 107, "szabo": 129, "nagoszyja": 151, "marans": 180, "araukana": 213, "jedwabista": 251, "serama": 293, "brahma": 346, "czubatka": 404, "pavlovskaya": 474, "feniks": 552, "deathlayer": 640, "sultanka": 749, "onagadori": 879, "dongtao": 1021, "cemani": 1190}


static func _migrate_to_nature_time(data: Dictionary) -> void:
	var r := OLD_REAL_TO_NATURE
	for entry: Variant in data.get("chickens", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var breed_id := String(entry.get("breed", ""))
		var share := _share(float(entry.get("egg", 0.0)), float(OLD_EGG_SECONDS.get(breed_id, 4.0)))
		entry["egg"] = share * float(GameData.breed(breed_id).get("egg_seconds", 0.0))
		entry["sick_s"] = float(entry.get("sick_s", 0.0)) * r
	for entry: Variant in data.get("incubating", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var breed_id := String(entry.get("breed", ""))
		var share := _share(float(entry.get("elapsed", 0.0)), float(OLD_INCUBATE_SECONDS.get(breed_id, 180.0)))
		entry["elapsed"] = share * float(GameData.breed(breed_id).get("incubate_seconds", 0.0))
	for entry: Variant in data.get("chicks", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var breed_id := String(entry.get("breed", ""))
		var share := _share(float(entry.get("grown", 0.0)), float(OLD_GROW_SECONDS.get(breed_id, 240.0)))
		entry["grown"] = share * float(GameData.breed(breed_id).get("grow_seconds", 0.0))
	var corpse_total := float(GameData.balance().get("hunger", {}).get("corpse_seconds", 0.0))
	for entry: Variant in data.get("corpses", []):
		if typeof(entry) == TYPE_DICTIONARY:
			entry["elapsed"] = _share(float(entry.get("elapsed", 0.0)), 90.0) * corpse_total
	var jobs: Variant = data.get("construction", {})
	if typeof(jobs) == TYPE_DICTIONARY:
		for id: Variant in jobs:
			var job: Variant = jobs[id]
			if typeof(job) == TYPE_ARRAY and (job as Array).size() >= 2:
				jobs[id] = [float(job[0]) * r, float(job[1]) * r]
	var ages: Variant = data.get("egg_ages", {})
	if typeof(ages) == TYPE_DICTIONARY:
		for breed_id: Variant in ages:
			var buckets: Variant = ages[breed_id]
			if typeof(buckets) != TYPE_ARRAY:
				continue
			for bucket: Variant in buckets:
				if typeof(bucket) == TYPE_ARRAY and (bucket as Array).size() >= 2:
					bucket[1] = float(bucket[1]) * r
	for key: String in ["dog_age", "dog_life", "fox_roll_timer", "fox_comeback_left",
			"disease_timer", "disease_calm", "outbreak_timer"]:
		if data.has(key):
			data[key] = float(data[key]) * r
	data["hunger_seconds"] = float(data.get("hunger_seconds", 0.0)) * OLD_GAME_TO_NATURE
	# Dawny dzien = 600 s gry = 30 min zegara.
	data["played_real"] = (float(data.get("days", 0)) + float(data.get("day_fraction", 0.0))) * 1800.0


static func _share(done: float, total: float) -> float:
	if total <= 0.0:
		return 0.0
	return clampf(done / total, 0.0, 1.0)
