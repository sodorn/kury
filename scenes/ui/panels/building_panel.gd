extends Control
## Dolny panel budynku: opis, stan i akcje (sprzedaz, zakupy).
##
## Zawartosc zalezy od budynku i powstaje w kodzie, bo liczba przyciskow
## zmienia sie wraz z liczba ras. Panel tylko czyta Game.state i wola metody
## Game — nie liczy niczego sam.

const SLIDE_TIME := 0.22
## Jak dlugo widac komunikat w rodzaju "Sprzedano 12 jaj".
const FLASH_SECONDS := 2.5
## Co ile sekund odswiezac pola przy otwartym panelu (pasek postepu plynie).
const REFRESH_SECONDS := 0.2

var _tween: Tween
var _closing := false
var _building_id := ""
var _flash_left := 0.0
## Otwarte pytanie "na pewno?", zeby nie dalo sie otworzyc dwoch naraz.
var _refresh_left := 0.0
## Odswiezacze pol, ktore zaleza od stanu gry; wolane po kazdej zmianie zasobow.
var _refreshers: Array[Callable] = []

@onready var _dim: ColorRect = $Dim
@onready var _sheet: PanelContainer = $Sheet
@onready var _title: Label = $Sheet/Content/Header/Title
@onready var _close: TextureButton = $Sheet/Content/Header/Close
@onready var _picture: TextureRect = $Sheet/Content/Body/Picture
@onready var _description: Label = $Sheet/Content/Body/Text/Description
@onready var _status: Label = $Sheet/Content/Body/Text/Status
@onready var _scroll: ScrollContainer = $Sheet/Content/Scroll
@onready var _scrollable: VBoxContainer = $Sheet/Content/Scroll/Gutter/Scrollable
@onready var _rows: VBoxContainer = $Sheet/Content/Scroll/Gutter/Scrollable/Rows
@onready var _actions: VBoxContainer = $Sheet/Content/Scroll/Gutter/Scrollable/Actions
## Rozbudowa stoi NA GORZE listy, nad informacjami (wlasciciel, 25.11).
@onready var _upgrades: VBoxContainer = $Sheet/Content/Scroll/Gutter/Scrollable/Upgrades
## Paski postepu stoja POD przyciskami: wlasciciel chcial miec przyciski
## pod palcem u gory, a odliczanie na dole.
@onready var _bars: VBoxContainer = $Sheet/Content/Scroll/Gutter/Scrollable/Bars
@onready var _bottom_spacer: Control = $Sheet/Content/BottomSpacer


func _ready() -> void:
	hide()
	_dim.gui_input.connect(_on_dim_input)
	_close.pressed.connect(close)
	Events.building_tapped.connect(open)
	Events.resources_changed.connect(_refresh)


func _process(delta: float) -> void:
	if visible:
		_refresh_left -= delta
		if _refresh_left <= 0.0:
			_refresh_left = REFRESH_SECONDS
			_refresh()
	if _flash_left <= 0.0:
		return
	_flash_left -= delta
	if _flash_left <= 0.0:
		_status.text = ""


func is_open() -> bool:
	return visible and not _closing


func open(building_id: String, picture: Texture2D = null) -> void:
	var def := GameData.building(building_id)
	if def.is_empty():
		return
	_building_id = building_id
	_title.text = tr(def.get("name", ""))
	_description.text = tr(def.get("desc", ""))
	_picture.texture = picture
	_status.text = ""
	_flash_left = 0.0
	# Zerujemy wysokosc listy z poprzedniego budynku, inaczej jej rozmiar
	# trzymalby panel rozciagniety przy nastepnym otwarciu.
	_scroll.custom_minimum_size.y = 0
	# Szerokosc tez wracamy do ekranu: panel raz rozepchniety zostawal szeroki.
	_sheet.offset_left = 0.0
	_sheet.offset_right = 0.0
	_build_content(building_id)
	_refresh()
	_bottom_spacer.custom_minimum_size.y = SafeArea.bottom_inset(get_viewport())

	_closing = false
	_kill_tween()
	show()
	modulate.a = 0.0
	# Animacja wysuwania ustawia panelowi margines od gory, co zapamietuje jego
	# wysokosc. Przed kolejnym otwarciem trzeba ja uwolnic, inaczej panel
	# zostalby rozciagniety do rozmiaru z poprzedniego budynku.
	_sheet.offset_top = 0.0
	_sheet.offset_bottom = 0.0
	await get_tree().process_frame
	_limit_height()
	await get_tree().process_frame
	# Wysokosc bierzemy z rozmiaru minimalnego, a nie z biezacego: reset_size()
	# sciagnalby tez szerokosc i panel przestalby siegac krawedzi ekranu.
	var shown_y := size.y - _sheet.get_combined_minimum_size().y
	_sheet.position.y = size.y
	_dim.modulate.a = 0.0
	modulate.a = 1.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(_sheet, "position:y", shown_y, SLIDE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_dim, "modulate:a", 1.0, SLIDE_TIME)


## Panel moze zajac najwyzej polowe ekranu; reszta listy sie przewija.
func _limit_height() -> void:
	_scrollable.reset_size()
	var wanted := _scrollable.get_combined_minimum_size().y
	# 14.6.0 (SZ2): sklep ma zakladki o roznej dlugosci - zawsze pelna
	# wysokosc, zeby okno nie kurczylo sie po zmianie zakladki.
	if _building_id == "shop":
		wanted = INF
	_scroll.custom_minimum_size.y = minf(wanted, size.y * 0.5)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	_kill_tween()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_sheet, "position:y", size.y, SLIDE_TIME * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_dim, "modulate:a", 0.0, SLIDE_TIME * 0.7)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_closing = false
	hide()


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _on_dim_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if touch != null and touch.pressed:
		close()
	elif click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		close()


# --- zawartosc zalezna od budynku ---------------------------------------


func _build_content(building_id: String) -> void:
	_refreshers.clear()
	for container in [_upgrades, _rows, _actions, _bars]:
		for child in container.get_children():
			child.queue_free()
			container.remove_child(child)

	if Game.is_admin() and building_id != "shop":
		_add_admin_levels(building_id)
	match building_id:
		"coop":
			_build_coop()
		"incubator":
			_build_incubator()
		"storage":
			_build_storage()
		"shop":
			_build_shop()


func _build_coop() -> void:
	_add_upgrade("coop", func(upgrade: Dictionary) -> String:
			return tr("UPG_COOP_EFFECT") % NumberFormat.count(int(upgrade.get("capacity", 0)),
					"miejsce", "miejsca", "miejsc"))
	# 14.2.0 (PS1): psy przeniesione do sklepu (na dole listy ras).
	# 14.0: plot sie BUDUJE jak kurnik (10 poziomow, pasek budowy).
	_add_upgrade("guard", func(upgrade: Dictionary) -> String:
			return tr("PANEL_GUARD_EFFECT") % int(round(float(upgrade.get("block_chance", 0.0)) * 100.0)),
			"pies_plot")

	_add_level_row(func() -> int: return Game.state.coop_level, _building_levels("coop"),
			func() -> String: return _level_name("coop"))
	# 15.0.0 (KW1): STADO - ptaki z cechami, para rozplodowa, ulubione.
	var flock := _add_action(true,
			func() -> bool: return not Game.state.chickens.is_empty(),
			func() -> String: return tr("PANEL_FLOCK_OPEN"),
			func() -> void:
				close()
				FlockPanel.open_in(get_tree()),
			func() -> bool: return true, Callable(), _upgrades)
	flock.name = "OpenFlock"
	# 15.0.3 (wlasciciel 14.12): Stado na samej gorze panelu kurnika.
	_upgrades.move_child(flock, 0)
	_add_row("PANEL_HENS", func() -> String: return str(Game.state.laying_hen_count()))
	_add_row("PANEL_ROOSTERS", func() -> String: return str(Game.state.rooster_count()))
	# Jaja w inkubatorze i pisklęta rezerwuja miejsca w kurniku, wiec musza byc
	# widoczne obok zajetych — inaczej "30/60" wyglada, jakby bylo pelno luzu.
	_add_row("PANEL_COOP_PENDING", func() -> String: return str(Game.state.coop_reserved()))
	_add_row("PANEL_COOP_SPACE",
			func() -> String: return "%d / %d" % [Game.state.coop_occupied(), Game.state.coop_capacity()])
	_add_row("PANEL_FOX_FENCE",
			func() -> String:
				return tr("PANEL_GUARD_OWNED") % [Game.state.guard_level + 1, _level_name("guard"),
						int(round(Game.state.fox_block_chance() * 100.0))])
	_add_row("PANEL_FOX_DOG",
			func() -> String:
				if Game.state.dog_level <= 0:
					return tr("PANEL_DOG_NONE")
				return _owned_name("dog", Game.state.dog_level))
	_add_row("PANEL_FARM_CODE", func() -> String: return Cloud.player_id)
	_add_dynamic_row(
			func() -> String: return tr("PANEL_SERVER") if Cloud.is_enabled() else "",
			func() -> String: return tr("PANEL_SERVER_OK") if Cloud.online else tr("PANEL_SERVER_DOWN"))
	_add_row("PANEL_SICK", func() -> String: return str(Game.state.sick_count()))
	_add_row("PANEL_DISEASE", func() -> String: return _disease_text())
	_add_row("PANEL_CHICKS", func() -> String: return str(Game.state.chicks.size()))
	_add_row("PANEL_VACCINATED",
			func() -> String: return "%d / %d" % [
				Game.state.vaccinated_count(), Game.state.hen_count()])
	_add_row("PANEL_FEED_LEFT", func() -> String: return _feed_text())
	_add_feed_time_rows()

	# Wiek farmy w czasie ZIEMSKIM. Do 12.18 byl tu "dzien gospodarstwa"
	# (pol godziny zegara) - wlasciciel nie wiedzial, czy to jego doby.
	_add_row("PANEL_FARM_AGE", func() -> String: return NumberFormat.duration(_farm_age()))
	_add_progress("PANEL_NEXT_EGG", func() -> float: return _best_progress())

	# Stado wedlug ras, zeby gracz widzial, co wlasciwie ma na wybiegu.
	for breed: Dictionary in GameData.breeds():
		var breed_id: String = breed.get("id", "")
		var breed_name: String = tr(breed.get("name", ""))
		_add_dynamic_row(
				func() -> String: return breed_name if _owned(breed_id) > 0 else "",
				func() -> String:
					# 15.0.0: bez pary rozplodowej nie ma jaj do inkubatora.
					if Game.state.pair_birds(breed_id).is_empty():
						return tr("PANEL_FLOCK_LINE_NO_ROOSTER") % _owned(breed_id)
					return tr("PANEL_FLOCK_LINE") % [
						_owned(breed_id), NumberFormat.small_money(FarmState.egg_value(breed_id))])

	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("PANEL_COOP_HINT")
	_actions.add_child(hint)

	# Kod farmy trzymamy w kurniku, bo to tutaj gracz zaglada najczesciej.
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = tr("PANEL_CLOUD_ON") if Cloud.is_enabled() else tr("PANEL_CLOUD_OFF")
	_actions.add_child(note)
	# 13.8.0 (B2a): "Wczytaj ferme z kodu" przeniesione do Opcji (zebatka).


func _build_storage() -> void:
	_add_upgrade("storage", func(upgrade: Dictionary) -> String:
			return tr("UPG_STORAGE_EFFECT") % NumberFormat.eggs(int(upgrade.get("egg_capacity", 0))))
	_add_level_row(func() -> int: return Game.state.storage_level, _building_levels("storage"),
			func() -> String: return _level_name("storage"))
	_add_row("PANEL_EGGS_STORED", func() -> String: return "%s / %s" % [
			NumberFormat.grouped(Game.state.egg_count() + Game.state.fert_total()),
			NumberFormat.grouped(Game.state.egg_capacity())])
	_add_row("PANEL_EGGS_WORTH", func() -> String: return NumberFormat.money(Game.state.eggs_value()))
	# 15.0.0 (KW1): zaplodnione jaja (tylko do inkubatora, nie na sprzedaz).
	_add_row("PANEL_FERT_STORED", func() -> String: return NumberFormat.grouped(Game.state.fert_total()))
	_add_row("PANEL_FEED_LEFT", func() -> String: return _feed_text())
	_add_feed_time_rows()

	# 14.1.0 (wlasciciel 1.12): przelew, pasza i klatwa dla innych ferm.
	for spec: Array in [["SendMoney", "PANEL_SEND_MONEY", "przelew", &"BuyButton"],
			["SendFeed", "PANEL_SEND_FEED", "pasza", &"BuyButton"],
			["Curse", "PANEL_CURSE", "klatwa", &"SellButton"]]:
		var button := Button.new()
		button.name = spec[0]
		button.theme_type_variation = spec[3]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 96)
		var what: String = spec[2]
		button.pressed.connect(func() -> void: SendSheet.open(get_parent(), what))
		_actions.add_child(button)
		if what == "klatwa":
			_refreshers.append(func() -> void:
				# 14.2.0 (KL1): klatwy wylaczone przez admina - przycisku nie ma.
				button.visible = Czas.switch_on("klatwy")
				var today := Game.state.curse_day == FarmState.day_index(GameClock.now())
				button.disabled = today or Game.state.money < Game.curse_cost()
				button.text = tr("PANEL_CURSE_DONE") if today else tr("PANEL_CURSE") % NumberFormat.money(Game.curse_cost()))
		else:
			button.text = tr(spec[1])
	# 14.2.0 (C3): dziennik fermy - kazdy gracz.
	var journal := Button.new()
	journal.name = "Journal"
	journal.text = tr("JOURNAL_OPEN")
	journal.custom_minimum_size = Vector2(0, 96)
	journal.pressed.connect(func() -> void: JournalSheet.open(get_parent()))
	_actions.add_child(journal)

	# Jaja z podzialem na rasy — od rasy zalezy cena, wiec warto to widziec.
	for breed: Dictionary in GameData.breeds():
		var breed_id: String = breed.get("id", "")
		var breed_name: String = tr(breed.get("name", ""))
		_add_dynamic_row(
				func() -> String: return breed_name if int(Game.state.eggs.get(breed_id, 0)) > 0 else "",
				func() -> String: return tr("PANEL_EGG_LINE") % [
					int(Game.state.eggs.get(breed_id, 0)),
					NumberFormat.money(int(Game.state.eggs.get(breed_id, 0)) * FarmState.egg_value(breed_id))])


## Inkubator: postep wykluwania i wzrostu, wkladanie jaj, rozbudowa.
func _build_incubator() -> void:
	var incubator: Dictionary = GameData.balance().get("incubator", {})
	var levels: int = (incubator.get("upgrades", []) as Array).size() + 1
	_add_upgrade("incubator", func(upgrade: Dictionary) -> String:
			var slots := int(upgrade.get("slots", 0))
			var eggs := int(upgrade.get("eggs", slots * Game.eggs_per_chick()))
			return tr("UPG_INCUBATOR_EFFECT") % [NumberFormat.eggs(eggs),
				NumberFormat.count(slots, "pisklę", "pisklęta", "piskląt")])
	_add_level_row(func() -> int: return Game.state.incubator_level, levels,
			func() -> String: return _level_name("incubator"))
	_add_row("PANEL_INCUBATOR_SLOTS",
			func() -> String: return "%d / %d" % [Game.state.incubating.size(), Game.incubator_slots()])
	# 14.8.0 (SW1): tajemnicze jaja swiateczne - poza miejscami na zwykle jaja.
	_add_dynamic_row(func() -> String:
			return "" if Game.state.magic_eggs.is_empty() else tr("PANEL_MAGIC_ROW"),
			func() -> String: return tr("PANEL_MAGIC_WAITING") % Game.state.magic_eggs.size())
	var magic := _add_action(true,
			func() -> bool: return not Game.state.building_broken("incubator"),
			func() -> String: return tr("PANEL_MAGIC_PUT") % Game.state.magic_eggs.size(),
			func() -> void:
				Game.magic_incubate()
				_refresh(),
			func() -> bool: return not Game.state.magic_eggs.is_empty())
	magic.name = "MagicPut"
	_add_row("PANEL_EGGS_STORED", func() -> String: return "%s / %s" % [
			NumberFormat.grouped(Game.state.egg_count() + Game.state.fert_total()),
			NumberFormat.grouped(Game.state.egg_capacity())])
	# 15.3.0 (IN1): jedna jasna linia - kto zajmuje kurnik. Pisklę nie wyjdzie
	# z inkubatora, dopoki nie ma dla niego miejsca, wiec jaja i piskleta
	# rezerwuja miejsca juz teraz.
	_add_row("PANEL_COOP_LEFT", func() -> String: return str(maxi(Game.state.coop_free(), 0)))
	var coop_line := Label.new()
	coop_line.name = "CoopLine"
	coop_line.theme_type_variation = &"NoteLabel"
	coop_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(coop_line)
	_refreshers.append(func() -> void: coop_line.text = Game.coop_line_text())
	var full_note := Label.new()
	full_note.name = "CoopFullNote"
	full_note.theme_type_variation = &"NoteLabel"
	full_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	full_note.add_theme_color_override("font_color", Color(0.7, 0.2, 0.1))
	full_note.text = tr("PANEL_INCUBATOR_COOP_FULL")
	_rows.add_child(full_note)
	_refreshers.append(func() -> void:
		full_note.visible = Game.state.coop_free() <= 0 and Game.state.fert_total() > 0)

	# Pusty inkubator mowil dotad tylko tyle, ze nic sie nie dzieje. Teraz
	# pisze, co z tym zrobic.
	var empty_note := Label.new()
	empty_note.theme_type_variation = &"NoteLabel"
	empty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_note.text = tr("PANEL_INCUBATOR_EMPTY")
	_bars.add_child(empty_note)
	_refreshers.append(func() -> void:
		empty_note.visible = Game.state.incubating.is_empty() and Game.state.chicks.is_empty() \
				and Game.state.magic_incubating.is_empty())

	# Paski postepu: tyle, ile moze miec inkubator po pelnej rozbudowie —
	# nadmiarowe same sie chowaja, wiec panel nie wymaga przebudowy po zakupie.
	_add_group("PANEL_INCUBATOR_GROUP", func() -> bool:
		return not Game.state.incubating.is_empty() or not Game.state.magic_incubating.is_empty())
	# 14.8.2 (wlasciciel 10.12): tajemnicze jaja maja pasek jak zwykle -
	# "Wykluwa sie: nieznana kura" (dla zmylki).
	for slot in 21:
		var index := slot
		_add_progress_dynamic(
				func() -> String:
					if index >= Game.state.magic_incubating.size():
						return ""
					return tr("PANEL_HATCHING") % tr("MAGIC_UNKNOWN_HEN"),
				func() -> float:
					if index >= Game.state.magic_incubating.size():
						return 0.0
					var total := maxf(1.0, float(GameData.balance().get("magic", {}).get("hatch_seconds", 1.0)))
					return clampf(1.0 - float((Game.state.magic_incubating[index] as Array)[1]) / total, 0.0, 1.0),
				func() -> String:
					if index >= Game.state.magic_incubating.size():
						return ""
					var total := maxf(1.0, float(GameData.balance().get("magic", {}).get("hatch_seconds", 1.0)))
					var left := float((Game.state.magic_incubating[index] as Array)[1])
					return "%d%% · %s" % [int(clampf(1.0 - left / total, 0.0, 1.0) * 100.0),
							_countdown(left, "inkubacja")])
	for slot in _max_incubator_slots():
		var index := slot
		_add_progress_dynamic(
				func() -> String:
					if index >= Game.state.incubating.size():
						return ""
					var batch: EggBatch = Game.state.incubating[index]
					return tr("PANEL_HATCHING") % tr(GameData.breed(batch.breed_id).get("name", "")),
				func() -> float:
					if index >= Game.state.incubating.size():
						return 0.0
					return (Game.state.incubating[index] as EggBatch).progress(),
				func() -> String:
					if index >= Game.state.incubating.size():
						return ""
					var batch: EggBatch = Game.state.incubating[index]
					# 15.3.0 (KR3): gotowe jajo bez pary rasy czeka.
					if batch.progress() >= 1.0 and not Game.state.can_breed(batch.breed_id):
						return tr("PANEL_WAITS_PAIR")
					return "%d%% · %s" % [int(batch.progress() * 100.0),
							_countdown(batch.total_seconds() - batch.elapsed, "inkubacja",
									Game.state.incubation_speed())])

	# 15.3.0 (IN1): naglowek z liczba pisklat; paskow najwyzej 6, reszta zwinieta.
	var chicks_head := Label.new()
	chicks_head.name = "ChicksHead"
	chicks_head.theme_type_variation = &"GroupLabel"
	chicks_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bars.add_child(chicks_head)
	_refreshers.append(func() -> void:
		chicks_head.visible = not Game.state.chicks.is_empty()
		chicks_head.text = tr("PANEL_CHICKS_GROUP_N") % Game.state.chicks.size())
	for slot in 6:
		var index := slot
		_add_progress_dynamic(
				func() -> String:
					if index >= Game.state.chicks.size():
						return ""
					var chick: Chick = Game.state.chicks[index]
					return tr("PANEL_GROWING") % tr(GameData.breed(chick.breed_id).get("name", "")),
				func() -> float:
					if index >= Game.state.chicks.size():
						return 0.0
					return (Game.state.chicks[index] as Chick).progress(),
				func() -> String:
					if index >= Game.state.chicks.size():
						return ""
					var chick: Chick = Game.state.chicks[index]
					if chick.sick:
						# Z3: chore pisklę zawsze padnie.
						return tr("PANEL_CHICK_SICK") % _countdown(
								float(GameData.balance().get("disease", {}).get("death_seconds", 0.0))
								- chick.sick_seconds, "choroba")
					return "%d%% · %s" % [int(chick.progress() * 100.0),
							_countdown(chick.total_seconds() - chick.grown, "dorastanie")])
	_add_dynamic_row(
			func() -> String: return tr("PANEL_CHICKS_MORE") if Game.state.chicks.size() > 6 else "",
			func() -> String: return str(Game.state.chicks.size() - 6))

	var cost := Game.eggs_per_chick()
	# 14.0 (I1): na gorze listy - po jednym pisklęciu z kazdej rasy naraz.
	var each := _add_action(true,
			func() -> bool: return Game.can_incubate_each(),
			func() -> String: return tr("PANEL_INCUBATE_EACH") % cost,
			func() -> void: Game.incubate_each_breed(),
			func() -> bool: return true)
	each.name = "IncubateEach"
	for breed: Dictionary in GameData.breeds():
		var breed_id: String = breed.get("id", "")
		var breed_name: String = tr(breed.get("name", ""))
		_add_action(false,
				func() -> bool: return Game.can_incubate(breed_id),
				func() -> String:
					# Wyszarzony przycisk ma powiedziec, czego brakuje: jaj czy
					# miejsca w kurniku. Samo "nie da sie" niczego nie tlumaczy.
					if Game.state.is_building("incubator"):
						return tr("PANEL_INCUBATE_BUILDING")
					# 15.3.6 (IN2, wlasciciel 30.12): jaja sa, ale rasa nie ma pary
					# rozplodowej (KR3) - przycisk byl szary bez wyjasnienia.
					if Game.incubation_blocked_by_pair(breed_id):
						return tr("PANEL_INCUBATE_NO_PAIR") % [breed_name, Game.state.fert_count(breed_id)]
					if Game.incubation_blocked_by_coop(breed_id):
						return tr("PANEL_INCUBATE_NO_ROOM") % [
							breed_name, Game.state.coop_occupied(), Game.state.coop_reserved()]
					return tr("PANEL_INCUBATE") % [
						cost, breed_name, Game.state.fert_count(breed_id)],
				func() -> void: _on_incubate(breed_id),
				# Wiersz widac, gdy gracz ma kury tej rasy ALBO same jaja. Po
				# sprzedaniu calego stada jaja zostaja w magazynie i nadal
				# wolno je wylec — przycisk nie moze wtedy znikac.
				func() -> bool: return Game.state.fert_count(breed_id) > 0 \
						or not Game.state.pair_birds(breed_id).is_empty())


	# Padlo pytanie, czy rozbudowa przyspiesza wykluwanie. Nie — i teraz
	# panel mowi to wprost, zanim ktos wyda 20 000 zl na zly domysl.
	var speed_note := Label.new()
	speed_note.theme_type_variation = &"NoteLabel"
	speed_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speed_note.text = tr("PANEL_INCUBATOR_SPEED")
	_actions.add_child(speed_note)

	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("PANEL_NO_OWN_BREEDS")
	_actions.add_child(hint)
	_refreshers.append(func() -> void: hint.visible = Game.state.hens_by_breed().is_empty())


## Sklep: jaja, pasza, weterynaria i karty ras ze zdjeciem.
## 14.4.0 (SZ1, uwaga kolegi 2.12): sklep w zakladkach Kury / Psy / Inne.
## Ostatnio otwarta zakladka zostaje zapamietana do konca sesji.
static var shop_tab := "hens"
var _card_parent: Container = null


func _shop_tabs() -> Dictionary:
	var bar := HBoxContainer.new()
	bar.name = "ShopTabs"
	bar.add_theme_constant_override("separation", 10)
	_actions.add_child(bar)
	var tabs := {}
	var buttons := {}
	for pair: Array in [["hens", "SHOP_TAB_HENS"], ["dogs", "SHOP_TAB_DOGS"], ["other", "SHOP_TAB_OTHER"],
			["orders", "SHOP_TAB_ORDERS"]]:
		var id: String = pair[0]
		var page := VBoxContainer.new()
		page.name = "Tab_" + id
		page.add_theme_constant_override("separation", 14)
		_actions.add_child(page)
		tabs[id] = page
		var button := Button.new()
		button.name = "TabButton_" + id
		button.text = tr(pair[1])
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 84)
		# 15.3.0 (ZM1): cztery zakladki - mniejsza czcionka, "Zamowienia" w jednej linii.
		button.add_theme_font_size_override("font_size", 26)
		bar.add_child(button)
		buttons[id] = button
	var show := func(id: String) -> void:
		shop_tab = id
		for key: String in tabs:
			(tabs[key] as Control).visible = key == id
			(buttons[key] as Button).set_pressed_no_signal(key == id)
			(buttons[key] as Button).theme_type_variation = &"BuyButton" if key == id else &""
	for key: String in buttons:
		var tab_id := key
		(buttons[key] as Button).pressed.connect(func() -> void: show.call(tab_id))
	show.call(shop_tab if tabs.has(shop_tab) else "hens")
	return tabs


func _build_shop() -> void:
	var tabs := _shop_tabs()
	var other: VBoxContainer = tabs["other"]
	var hens: VBoxContainer = tabs["hens"]
	var dogs: VBoxContainer = tabs["dogs"]
	_build_orders(tabs["orders"])
	# 13.1.0 (wlasciciel 29.11): dwie kolumny jak przy kurach - KUP po lewej
	# (zielone), SPRZEDAJ po prawej (zolte), od najmniejszej ilosci u gory.
	var cols := HBoxContainer.new()
	cols.name = "TradeColumns"
	cols.add_theme_constant_override("separation", 12)
	other.add_child(cols)
	var buy_col := VBoxContainer.new()
	buy_col.name = "BuyColumn"
	var sell_col := VBoxContainer.new()
	sell_col.name = "SellColumn"
	for col: VBoxContainer in [buy_col, sell_col]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 10)
		cols.add_child(col)
	var buy_head := Label.new()
	buy_head.theme_type_variation = &"GroupLabel"
	buy_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buy_head.text = tr("PANEL_SHOP_BUY_FEED")
	buy_col.add_child(buy_head)
	var sell_head := buy_head.duplicate() as Label
	sell_head.text = tr("PANEL_SHOP_SELL_EGGS")
	sell_col.add_child(sell_head)

	# Pasza: worek, big-bag i 10 t (ta ostatnia suwakiem - to 16 000 zl).
	for option in FarmState.feed_option_count():
		var big := option >= 2
		var feed_button: Button = _grid_kind("duza_pasza" if big else "pasza", &"BuyButton")
		feed_button.name = "Feed%d" % option
		feed_button.pressed.connect(func() -> void: _on_buy_feed(option))
		buy_col.add_child(feed_button)
		_refreshers.append(func() -> void:
			var pack := Game.state.feed_pack(option)
			# small_money: przy tanszym magazynie worek kosztuje np. 34,40 zl,
			# a money() pokazaloby 34 zl i klamalo o pobrana kwote.
			var text := tr("PANEL_BUY_FEED") % [
				NumberFormat.feed_unit(pack), NumberFormat.small_money(float(pack["price"]))]
			text = text.left(1).to_upper() + text.substr(1)
			# 14.6.0 (PA1): opakowanie, ktore sie nie zmiesci w magazynie, wylaczone.
			var fits := float(pack["size"]) <= Game.state.feed_room() + 0.001
			feed_button.disabled = Game.state.money < float(pack["price"]) or not fits
			if not fits:
				text += "\n" + tr("PANEL_FEED_NO_ROOM")
			feed_button.text = text)

	# Jaja: partia (100), 80% i wszystkie.
	var sell_lot := _grid_kind("sprzedaz_jaj", &"SellButton")
	sell_lot.name = "SellEggs"
	sell_lot.pressed.connect(_on_sell_eggs)
	sell_col.add_child(sell_lot)
	_refreshers.append(func() -> void:
		var n := mini(Game.egg_sale_lot(), Game.state.egg_count())
		sell_lot.disabled = n <= 0
		sell_lot.text = tr("PANEL_SELL_EGGS") % [NumberFormat.eggs(n if n > 0 else Game.egg_sale_lot()),
				NumberFormat.money(Game.sale_worth(Game.state.oldest_eggs(n)))])
	# 13.0 (wlasciciel 26.11): sprzedaj 80% jaj z magazynu.
	var sell_most := _grid_kind("sprzedaz_jaj", &"SellButton")
	sell_most.name = "SellEggsMost"
	sell_most.pressed.connect(_on_sell_eggs_share)
	sell_col.add_child(sell_most)
	_refreshers.append(func() -> void:
		var n := _eggs_share_count()
		sell_most.disabled = n <= 0
		sell_most.text = tr("PANEL_SELL_EGGS_SHARE") % [NumberFormat.compact(n),
				NumberFormat.money(Game.sale_worth(Game.state.oldest_eggs(n)))])
	# 13.1.0: sprzedaj wszystkie jaja.
	var sell_all := _grid_kind("sprzedaz_jaj", &"SellButton")
	sell_all.name = "SellEggsAll"
	sell_all.pressed.connect(_on_sell_eggs_all)
	sell_col.add_child(sell_all)
	_refreshers.append(func() -> void:
		var n := Game.state.egg_count()
		sell_all.disabled = n <= 0
		sell_all.text = tr("PANEL_SELL_EGGS_ALL") % [NumberFormat.compact(n),
				NumberFormat.money(Game.sale_worth(Game.state.eggs))])
	# 15.0.4 (SK1): przy wlaczonym ograniczonym skupie - ile jeszcze dzis.
	var market := _small_note()
	market.name = "MarketNote"
	sell_col.add_child(market)
	_refreshers.append(func() -> void:
		var left := Game.market_left()
		market.visible = left >= 0
		if market.visible:
			market.text = tr("PANEL_MARKET_LEFT") % [NumberFormat.grouped(left),
					int(round(Game.market_share() * 100.0))])

	# 13.1.0 (wlasciciel 29.11): sprzedaj 80% kur i kogutow kazdej rasy
	# (zostaja min. 3 kury i 1 kogut kazdej rasy). Suwakiem - to cale stado.
	# 15.3.0 (SP1, wlasciciel 21.12): osobno koguty i osobno kury.
	for part: Array in [["r", "SellFlockRoosters", "PANEL_SELL_ROOSTERS_SHARE"],
			["h", "SellFlockMost", "PANEL_SELL_HENS_SHARE"]]:
		var only: String = part[0]
		var sell_flock := _grid_kind("sprzedaz_stada", &"SellButton")
		sell_flock.name = part[1]
		sell_flock.pressed.connect(_on_sell_flock_share.bind(only))
		hens.add_child(sell_flock)
		var key: String = part[2]
		_refreshers.append(func() -> void:
			var plan: Array = Game.sell_flock_share_value(only)
			sell_flock.disabled = int(plan[0]) <= 0
			sell_flock.text = tr(key) % [int(plan[0]), NumberFormat.money(float(plan[1]))])
	# 15.3.8 (wlasciciel 30.12): "Sprzedaj..." - okienko: kury/koguty, rasa, ilosc.
	var sell_pick := _grid_button(&"SellButton")
	sell_pick.name = "SellPick"
	sell_pick.text = tr("PANEL_SELL_PICK")
	sell_pick.pressed.connect(_ask_sell_birds)
	hens.add_child(sell_pick)
	_refreshers.append(func() -> void: sell_pick.disabled = Game.state.chickens.is_empty())

	# Weterynaria: leku nie ma (12.20) — szczepienie chroni zdrowe stado.
	# Od 12.25 zwykly przycisk, bez suwaka (wlasciciel 25.11).
	var vaccine := _grid_kind("szczepienie", &"")
	vaccine.name = "Vaccine"
	vaccine.pressed.connect(_on_buy_vaccine)
	hens.add_child(vaccine)
	_refreshers.append(func() -> void:
		vaccine.visible = Game.state.unvaccinated_count() > 0
		vaccine.disabled = Game.state.money < Game.vaccine_price()
		vaccine.text = tr("PANEL_BUY_VACCINE") % [
			NumberFormat.money(Game.vaccine_price()), Game.state.unvaccinated_count()])

	var vaccine_note := Label.new()
	vaccine_note.theme_type_variation = &"NoteLabel"
	vaccine_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vaccine_note.text = tr("PANEL_VACCINE_NOTE")
	hens.add_child(vaccine_note)

	_card_parent = hens
	for breed: Dictionary in Game.listed_breeds():
		_add_breed_card(breed)
	# 14.2.0 (PS1, wlasciciel 1.12): psy w sklepie pod kurami - kazdy dostepny
	# od swojego poziomu kurnika, kupowany od razu, bez slabszych.
	var dogs_head := Label.new()
	dogs_head.name = "DogsHeader"
	dogs_head.theme_type_variation = &"TitleLabel"
	dogs_head.text = tr("PANEL_SHOP_DOGS")
	dogs.add_child(dogs_head)
	_card_parent = dogs
	for level in range(1, Game.dog_entries().size() + 1):
		_add_dog_card(level)
	_card_parent = null
	# 14.8.3 (SW2, wlasciciel 10.12): magiczne stworzenia jak pies - nie do
	# kupienia, "Odeslij" (Tak / Anuluj). Widac tylko te, ktore gracz ma.
	var magic_head := Label.new()
	magic_head.name = "CreaturesHeader"
	magic_head.theme_type_variation = &"TitleLabel"
	magic_head.text = tr("PANEL_CREATURES_GROUP")
	dogs.add_child(magic_head)
	_refreshers.append(func() -> void: magic_head.visible = not Game.state.creatures.is_empty())
	for kind: String in FarmState.MAGIC_KINDS:
		_add_creature_card(kind, dogs)


## 15.3.0 (ZM1): zakladka "Zamowienia" - dzisiejsze zamowienie specjalne.
func _build_orders(page: VBoxContainer) -> void:
	var head := Label.new()
	head.name = "OrderHead"
	head.theme_type_variation = &"TitleLabel"
	head.text = tr("ORDER_HEAD")
	page.add_child(head)
	var body := Label.new()
	body.name = "OrderBody"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(body)
	var have := Label.new()
	have.name = "OrderHave"
	have.theme_type_variation = &"NoteLabel"
	have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(have)
	var go := Button.new()
	go.name = "OrderGo"
	go.theme_type_variation = &"SellButton"
	go.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(func() -> void:
		if Game.fulfil_order():
			_refresh())
	page.add_child(go)
	var how := Label.new()
	how.theme_type_variation = &"NoteLabel"
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.text = tr("ORDER_HOW")
	page.add_child(how)
	_refreshers.append(func() -> void:
		var o: Dictionary = Game.state.order
		var status := String(o.get("status", ""))
		go.visible = status == "open"
		have.visible = status == "open"
		if status == "open":
			var n := int(o.get("n", 0))
			var price := float(o.get("price", 0.0))
			var left := Game.order_end(o) - GameClock.now()
			body.text = tr("ORDER_BODY") % [Game.order_text(o), NumberFormat.money(price),
					NumberFormat.money(price * n), NumberFormat.duration(maxf(0.0, left))]
			var got := Game.order_matching(o).size()
			have.text = tr("ORDER_HAVE") % [mini(got, n), n]
			go.disabled = got < n
			go.text = tr("ORDER_GO") % [n, NumberFormat.money(price * n)]
		elif status == "done":
			body.text = tr("ORDER_DONE_NOTE")
		elif status == "lost":
			body.text = tr("ORDER_LOST_NOTE")
		elif status == "none":
			body.text = tr("ORDER_NONE_TODAY")
		else:
			body.text = tr("ORDER_NONE"))


## Stan choroby w jednej linijce: ognisko w toku albo ryzyko wybuchu przy
## obecnym stadzie. Przerwa po ognisku (disease_calm) dziala, ale gracz jej
## nie widzi - choroba ma byc losowa, nie zapowiedziana (wlasciciel 26.11).
func _disease_text() -> String:
	var state := Game.state
	if state.outbreak_on:
		var rasa := tr(String(GameData.breed(state.outbreak_breed).get("name", "")))
		if state.outbreak_left > 0:
			return tr("PANEL_DISEASE_ON") % [rasa, state.outbreak_left, state.sick_count()]
		return tr("PANEL_DISEASE_ON_DONE") % state.sick_count()
	# Szansa na GODZINE zegara przy obecnym tempie (progi jak dotad).
	var rate := FarmState.disease_rate_per_day(state.chickens.size()) * Czas.factor("choroba") / 24.0
	var level := 0
	if rate > 0.0:
		level = 1
	if rate >= 0.15:
		level = 2
	if rate >= 0.4:
		level = 3
	if rate >= 1.0:
		level = 4
	return tr("PANEL_DISEASE_RISK") % tr("DISEASE_RISK_%d" % level)


## Najwieksza liczba miejsc, jaka inkubator moze miec po rozbudowie.
func _max_incubator_slots() -> int:
	var incubator: Dictionary = GameData.balance().get("incubator", {})
	var upgrades: Array = incubator.get("upgrades", [])
	if upgrades.is_empty():
		return int(incubator.get("slots", 3))
	return int(Dictionary(upgrades[-1]).get("slots", incubator.get("slots", 3)))


func _add_row(label_key: String, value_provider: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = tr(label_key)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value := Label.new()
	value.theme_type_variation = &"CounterLabel"
	_row_value(value)
	row.add_child(label)
	row.add_child(value)
	_rows.add_child(row)
	_refreshers.append(func() -> void: value.text = value_provider.call())


## Wartosc w wierszu panelu: zawija sie i przylega do prawej. Bez tego dluga
## nazwa poziomu ("ekologiczna ferma: kurnik 12x20 m...") rozpychala panel
## szerzej niz ekran, a ten zostawal szeroki tez w innych budynkach -
## wlasciciel widzial tekst uciety na krawedziach (zgloszenie 25.11).
func _row_value(value: Label) -> void:
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_stretch_ratio = 1.6
	value.custom_minimum_size.x = 10.0


## Wiersz, ktory chowa sie, gdy `label_provider` zwroci pusty napis.
func _add_dynamic_row(label_provider: Callable, value_provider: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.theme_type_variation = &"NoteLabel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value := Label.new()
	value.theme_type_variation = &"NoteLabel"
	_row_value(value)
	row.add_child(label)
	row.add_child(value)
	_rows.add_child(row)
	_refreshers.append(func() -> void:
		var text: String = label_provider.call()
		row.visible = text != ""
		if not row.visible:
			return
		label.text = text
		value.text = value_provider.call())


func _add_progress(label_key: String, value_provider: Callable) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = tr(label_key)
	label.theme_type_variation = &"NoteLabel"
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 34
	box.add_child(label)
	box.add_child(bar)
	_bars.add_child(box)
	_refreshers.append(func() -> void: bar.value = value_provider.call())


## `visible_provider` pozwala ukryc przycisk zupelnie (np. sprzedaz rasy,
## ktorej gracz nie ma) zamiast pokazywac go wyszarzonego.
## `slide` = przycisk-suwak: akcja rusza dopiero po przeciagnieciu palcem
## od lewej do prawej. Tak sa zrobione wszystkie transakcje, ktore kiedys
## pytaly "na pewno?", i cala rozbudowa (wlasciciel, 25.11).
func _add_action(primary: bool, enabled_provider: Callable, text_provider: Callable,
		on_pressed: Callable, visible_provider: Callable = Callable(),
		price_provider: Callable = Callable(), container: VBoxContainer = null,
		slide: bool = false) -> Button:
	var button: Button = _new_slide() if slide else Button.new()
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(on_pressed)
	(container if container != null else _actions).add_child(button)
	_refreshers.append(func() -> void:
		if visible_provider.is_valid():
			button.visible = visible_provider.call()
			if not button.visible:
				return
		# Wyszarzony przycisk bez slowa wyjasnienia wyglada jak zepsuty —
		# wlasciciel zglosil rozbudowe inkubatora jako "nie dziala", a po
		# prostu brakowalo mu pieniedzy. Dopisujemy, ile. Dopisek liczymy
		# ZAWSZE od swiezego napisu, nigdy od poprzedniej zawartosci
		# przycisku — inaczej dokleja sie przy kazdym odswiezeniu i kwota
		# rosnie w nieskonczonosc.
		var base: String = text_provider.call()
		button.disabled = not enabled_provider.call()
		if button.disabled and price_provider.is_valid() and Game.state != null:
			var brak: float = float(price_provider.call()) - Game.state.money
			if brak > 0.0:
				if button.has_meta("compact"):
					base += " · " + tr("PANEL_MISSING_SHORT") % NumberFormat.money(brak)
				else:
					base += "\n" + tr("PANEL_MISSING_MONEY") % NumberFormat.money(brak)
		button.text = base)
	return button


func _new_slide() -> SlideButton:
	var slide := SlideButton.new()
	slide.tapped_only.connect(func() -> void: _flash(tr("PANEL_SLIDE_HINT")))
	return slide


## Rozbudowa budynku na samej gorze panelu. Wlasciciel 25.11: suwak na JEDNA
## linijke ("Rozbuduj za 3 000 zl · budowa 8 min"), a nazwa i to, co daje
## nastepny poziom, malym szarym drukiem nad nim. W trakcie budowy - pasek
## postepu z czasem do konca (czas ziemski). `effect_provider(upgrade)` mowi,
## co daje nastepny poziom ("55 miejsc dla ptakow").
func _add_upgrade(building_id: String, effect_provider: Callable, kind: String = "rozbudowy") -> void:
	if building_id in FarmState.FIRE_BUILDINGS:
		_add_fire_info(building_id)
	var next := _small_note()
	_upgrades.add_child(next)
	_refreshers.append(func() -> void:
		var upgrade := Game.state.upgrade_entry(building_id)
		next.visible = not upgrade.is_empty() and not Game.state.is_building(building_id)
		if next.visible:
			# 14.7.0 (PZ1): po pozarze - co sie stalo, zamiast "nastepny poziom".
			var ruin := Game.state.ruin_of(building_id)
			if not ruin.is_empty():
				next.text = tr("PANEL_REBUILD_NOTE_BURNED" if ruin == "burned" else "PANEL_REBUILD_NOTE_DAMAGED")
				return
			next.text = tr("PANEL_UPGRADE_NEXT") % [String(upgrade.get("name", "")),
					effect_provider.call(upgrade)])
	var slide := _add_action(true,
			func() -> bool: return not Game.state.is_building(building_id) \
					and Game.upgrade_block_reason(building_id).is_empty() and Game.state.money \
					>= float(Game.state.upgrade_entry(building_id).get("price", 0)),
			func() -> String:
				if Game.state.is_building(building_id):
					# 15.3.0 (RB2): wiadomo, CO sie buduje (plot czy kurnik).
					return tr("PANEL_BUILDING_BUSY_NAMED") % [tr("BUILD_WHAT_" + building_id.to_upper()),
							NumberFormat.duration(Game.state.construction_left(building_id))]
				var blocked := Game.upgrade_block_reason(building_id)
				if not blocked.is_empty():
					return blocked
				# 14.0: plot ma wlasny napis, zeby nie mylil sie z rozbudowa kurnika.
				var key := "PANEL_GUARD_SLIDE" if building_id == "guard" else "PANEL_UPGRADE_SLIDE"
				match Game.state.ruin_of(building_id):
					"damaged":
						key = "PANEL_REBUILD_SLIDE"
					"burned":
						key = "PANEL_REBUILD_NEW_SLIDE"
				return tr(key) % [
						NumberFormat.money(float(Game.state.upgrade_entry(building_id).get("price", 0))),
						_build_time_text(building_id)],
			func() -> void: _on_upgrade(building_id),
			func() -> bool: return not Game.state.upgrade_entry(building_id).is_empty(),
			func() -> float:
				if Game.state.is_building(building_id):
					return 0.0
				return float(Game.state.upgrade_entry(building_id).get("price", 0)),
			_upgrades, Game.use_slider(kind))
	_compact(slide)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	var label := Label.new()
	label.theme_type_variation = &"NoteLabel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	var detail := Label.new()
	detail.theme_type_variation = &"CounterLabel"
	head.add_child(label)
	head.add_child(detail)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 30
	box.add_child(head)
	box.add_child(bar)
	# 15.0.4 (RB1, wlasciciel 14.12): przerwanie rozbudowy - pelny zwrot.
	var cancel := Button.new()
	cancel.name = "CancelUpgrade"
	cancel.text = tr("PANEL_CANCEL_UPGRADE")
	cancel.pressed.connect(func() -> void:
		if not Game.can_cancel_upgrade(building_id):
			return
		var lvl := Game.state.building_level(building_id)
		Events.ask_confirm.emit(tr("PANEL_CANCEL_UPGRADE_ASK") % [
				tr(String(Game.state.upgrade_entry(building_id).get("name", ""))),
				NumberFormat.money(Game.cancel_upgrade_refund(building_id)), lvl],
				func() -> void: Game.cancel_upgrade(building_id)))
	box.add_child(cancel)
	_upgrades.add_child(box)
	_refreshers.append(func() -> void:
		box.visible = Game.state.is_building(building_id)
		if not box.visible:
			return
		label.text = tr("PANEL_REBUILDING") if not Game.state.ruin_of(building_id).is_empty() \
				else tr("PANEL_BUILDING") % String(Game.state.upgrade_entry(building_id).get("name", ""))
		detail.text = NumberFormat.clock(Game.state.construction_left(building_id))
		bar.value = Game.state.construction_progress(building_id)
		cancel.visible = Game.can_cancel_upgrade(building_id))


## 14.7.0 (PZ1): w panelu plonacego budynku - stan pozaru i przycisk 998.
func _add_fire_info(building_id: String) -> void:
	var status := Label.new()
	status.name = "FireStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Color("#C0392B"))
	_upgrades.add_child(status)
	_refreshers.append(func() -> void:
		status.visible = Game.state.is_burning(building_id)
		if status.visible:
			status.text = "%s: %s" % [tr("PANEL_FIRE_ROW"), Game.fire_status_line(building_id)])
	var call := _add_action(true,
			func() -> bool: return true,
			func() -> String: return tr("FIRE_CALL"),
			func() -> void:
				Game.call_firefighters(building_id)
				_refresh(),
			func() -> bool: return Game.state.is_burning(building_id) \
					and not Game.state.firefighters_called(building_id),
			Callable(), _upgrades)
	call.name = "Call998"


## Plot i pies: kupuje sie je od reki, bez budowy. Tak samo jak rozbudowa -
## maly szary opis nad niskim suwakiem "Kup psa za 400 zl".
func _add_purchase(building_id: String, slide_key: String, effect_provider: Callable) -> void:
	var next := _small_note()
	_upgrades.add_child(next)
	_refreshers.append(func() -> void:
		var upgrade := Game.state.next_building_upgrade(building_id)
		next.visible = not upgrade.is_empty()
		if next.visible:
			next.text = effect_provider.call(upgrade))
	var slide := _add_action(false,
			func() -> bool: return Game.upgrade_block_reason(building_id).is_empty() \
					and Game.state.money >= float(
					Game.state.next_building_upgrade(building_id).get("price", 0)),
			func() -> String:
				var blocked := Game.upgrade_block_reason(building_id)
				if not blocked.is_empty():
					return blocked
				return tr(slide_key) % NumberFormat.money(float(
					Game.state.next_building_upgrade(building_id).get("price", 0))),
			func() -> void: _on_upgrade(building_id),
			func() -> bool: return not Game.state.next_building_upgrade(building_id).is_empty(),
			func() -> float: return float(Game.state.next_building_upgrade(building_id).get("price", 0)),
			_upgrades, Game.use_slider("pies_plot"))
	_compact(slide)


## Maly szary opis nad suwakiem (nazwa i dzialanie tego, co sie kupuje).
func _small_note() -> Label:
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 26)
	note.add_theme_color_override("font_color", Color("#7A6A5C"))
	return note


## Nazwa posiadanego plotu albo psa - prosto z data/rozbudowy.json.
func _owned_name(building_id: String, level: int) -> String:
	var ups: Array = GameData.balance().get("buildings", {}).get(building_id, {}).get("upgrades", [])
	if level <= 0 or ups.is_empty():
		return ""
	return String((ups[mini(level, ups.size()) - 1] as Dictionary).get("name", ""))


## Czas budowy nastepnego poziomu w zwyklym zdaniu ("budowa 12 min").
func _build_time_text(building_id: String) -> String:
	var seconds := Czas.to_real("budowy", Game.state.build_seconds(building_id))
	return tr("PANEL_UPGRADE_TIME") % NumberFormat.duration(seconds) if seconds > 0.0 else ""


## Nazwa obecnego poziomu: start ma nazwe w samym budynku ("name"),
## kolejne poziomy - w swoich wpisach upgrades[].
func _level_name(building_id: String) -> String:
	var cfg: Dictionary = GameData.balance().get("incubator", {}) if building_id == "incubator" \
			else GameData.balance().get("buildings", {}).get(building_id, {})
	var level := Game.state.building_level(building_id)
	if level <= 0:
		return tr(String(cfg.get("name", "")))
	var ups: Array = cfg.get("upgrades", [])
	return tr(String((ups[mini(level, ups.size()) - 1] as Dictionary).get("name", "")))


## Pasza: zuzycie na godzine ZEGARA i na jak dlugo starczy.
func _add_feed_time_rows() -> void:
	# 14.6.0 (PA1): ile paszy jest i ile zmiesci magazyn.
	_add_row("PANEL_FEED_STOCK",
			func() -> String:
				var cap := Game.state.feed_capacity()
				if cap <= 0.0:
					return NumberFormat.weight(Game.state.feed)
				return tr("PANEL_FEED_STOCK_VALUE") % [NumberFormat.weight(Game.state.feed), NumberFormat.weight(cap)])
	_add_row("PANEL_FEED_BURN",
			func() -> String:
				var per_hour := Game.state.feed_per_real_hour()
				return tr("PANEL_FEED_BURN_VALUE") % NumberFormat.amount_only(per_hour))
	_add_row("PANEL_FEED_LASTS",
			func() -> String:
				var per_hour := Game.state.feed_per_real_hour()
				if Game.state.feed <= 0.0:
					return tr("PANEL_FEED_GONE")
				if per_hour <= 0.0:
					return "—"
				# 13.0.6: noce sie nie licza - kury wtedy nie jedza.
				return NumberFormat.duration(Daylight.clock_for_day_seconds(
						Game.state.feed / per_hour * 3600.0)))


## Ile czasu ZIEMSKIEGO minelo na farmie (13.7.0: dni kalendarzowe).
func _farm_age() -> float:
	return float(Game.state.days) * 86400.0


func _refresh() -> void:
	if Game.state == null:
		return
	for refresher in _refreshers:
		refresher.call()


func _feed_text() -> String:
	return NumberFormat.grouped(int(floor(Game.state.feed)))


## Postep kury, ktorej najblizej do zniesienia jaja.
func _best_progress() -> float:
	var best := 0.0
	for hen: Chicken in Game.state.chickens:
		best = maxf(best, hen.progress())
	return best


func _flash(message: String) -> void:
	_status.text = message
	_flash_left = FLASH_SECONDS


func _on_sell_eggs() -> void:
	var sold := mini(Game.egg_sale_lot(), Game.state.egg_count())
	var earned := Game.sell_eggs(sold)
	if earned > 0.0:
		_flash(tr("PANEL_SOLD") % [NumberFormat.eggs(sold), NumberFormat.money(earned)])


## Ferma admina 000000: poziom w gore/dol za darmo (w kurniku tez plot i pies).
func _add_admin_levels(building_id: String) -> void:
	var ids: Array[String] = [building_id]
	if building_id == "coop":
		ids.append_array(["guard", "dog"])
	for id in ids:
		var row := HBoxContainer.new()
		row.name = "Admin_%s" % id
		row.add_theme_constant_override("separation", 12)
		for delta: int in [1, -1]:
			var b := _grid_button(&"")
			b.text = "ADMIN %s lvl %s" % [id, "up" if delta > 0 else "down"]
			b.pressed.connect(func() -> void:
				Game.admin_change_level(id, delta)
				_refresh())
			row.add_child(b)
		_upgrades.add_child(row)


## Ile jaj idzie pod przycisk "sprzedaj 80%" (najstarsze najpierw).
func _eggs_share_count() -> int:
	return int(floor(Game.state.egg_count() * 0.8))


func _on_sell_eggs_share() -> void:
	var sold := _eggs_share_count()
	if sold <= 0:
		return
	var earned := Game.sell_eggs(sold)
	if earned > 0.0:
		_flash(tr("PANEL_SOLD") % [NumberFormat.eggs(sold), NumberFormat.money(earned)])


func _on_sell_eggs_all() -> void:
	var n := Game.state.egg_count()
	var earned := Game.sell_eggs(0)
	if earned > 0.0:
		_flash(tr("PANEL_SOLD") % [NumberFormat.eggs(n), NumberFormat.money(earned)])


func _on_sell_flock_share(only: String = "") -> void:
	var done: Array = Game.sell_flock_share(only)
	if int(done[0]) > 0:
		_flash(tr("PANEL_FLOCK_SOLD") % [int(done[0]), NumberFormat.money(float(done[1]))])


## 15.3.9 (wlasciciel 30.12): "Sprzedaj..." - duze okno na prawie caly ekran:
## zakladki Kury / Koguty, lista ras z liczba sztuk i polem ilosci (domyslnie
## 0). "Sprzedaj" sprzedaje naraz wszystko, co wpisane; okno zostaje otwarte
## (zamyka je tylko X), zeby mozna bylo sprzedawac dalej.
func _ask_sell_birds() -> void:
	var hud := get_parent().get_parent()
	var host: Control = hud.get("_root") if hud != null and hud.get("_root") is Control else null
	if host == null:
		return
	var old := host.get_node_or_null("SellSheet")
	if old != null:
		old.queue_free()
	var shade := ColorRect.new()
	shade.name = "SellSheet"
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(shade)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.theme_type_variation = &"SheetPanel"
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 24
	sheet.offset_right = -24
	sheet.offset_top = 90
	sheet.offset_bottom = -240
	shade.add_child(sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	sheet.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = tr("SELL_PICK_TITLE")
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	var x := TextureButton.new()
	x.name = "Close"
	x.texture_normal = load("res://assets/ui/icon_close.svg")
	x.ignore_texture_size = true
	x.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	x.custom_minimum_size = Vector2(84, 84)
	x.pressed.connect(shade.queue_free)
	head.add_child(x)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 16)
	box.add_child(tabs)
	var help := Label.new()
	help.theme_type_variation = &"NoteLabel"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.text = tr("SELL_PICK_HELP")
	box.add_child(help)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.name = "SellRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 12)
	scroll.add_child(rows)
	var st := {"rooster": false, "fields": {}}
	var fill := func() -> void:
		for child in rows.get_children():
			child.queue_free()
		var fields := {}
		var rooster: bool = st["rooster"]
		for b: Dictionary in GameData.breeds():
			var id := String(b.get("id", ""))
			var have := Game.state.hens_of_breed(id, false, rooster)
			if have <= 0:
				continue
			var row := HBoxContainer.new()
			row.name = "Row_" + id
			row.add_theme_constant_override("separation", 16)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var name_l := Label.new()
			name_l.text = tr(String(b.get("name", "")))
			name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(name_l)
			var count_l := Label.new()
			count_l.theme_type_variation = &"NoteLabel"
			count_l.text = tr("SELL_PICK_SELLABLE") % [have, Game.sellable_count(id, rooster)]
			info.add_child(count_l)
			row.add_child(info)
			var amount := LineEdit.new()
			amount.name = "Amount"
			amount.text = "0"
			amount.custom_minimum_size = Vector2(190, 90)
			amount.alignment = HORIZONTAL_ALIGNMENT_CENTER
			amount.set_meta("input_type", "tel")
			row.add_child(amount)
			TextPrompt.attach(amount, tr("SELL_PICK_AMOUNT") + " – " + name_l.text)
			rows.add_child(row)
			fields[id] = amount
		st["fields"] = fields
		if fields.is_empty():
			var none := Label.new()
			none.text = tr("SELL_PICK_NONE")
			none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rows.add_child(none)
	var group := ButtonGroup.new()
	for pair: Array in [["SellPickHens", "SELL_PICK_HENS", false], ["SellPickRoosters", "SELL_PICK_ROOSTERS", true]]:
		var t := Button.new()
		t.name = pair[0]
		t.text = tr(pair[1])
		t.toggle_mode = true
		t.button_group = group
		t.button_pressed = not bool(pair[2])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.custom_minimum_size = Vector2(0, 90)
		var rooster: bool = pair[2]
		t.pressed.connect(func() -> void:
			st["rooster"] = rooster
			fill.call())
		tabs.add_child(t)
	var go := Button.new()
	go.name = "Yes"
	go.theme_type_variation = &"SellButton"
	go.text = tr("SELL_PICK_GO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(func() -> void:
		var fields: Dictionary = st["fields"]
		var birds := 0
		var money := 0.0
		var any := false
		for id: String in fields:
			var e: LineEdit = fields[id]
			var t := e.text.strip_edges()
			var n := int(t) if t.is_valid_int() else 0
			if n <= 0:
				continue
			any = true
			var done: Array = Game.sell_birds(id, bool(st["rooster"]), n)
			birds += int(done[0])
			money += float(done[1])
		if not any:
			Events.notice.emit(tr("SELL_PICK_BAD"))
			return
		if birds > 0:
			_flash(tr("PANEL_FLOCK_SOLD") % [birds, NumberFormat.money(money)])
			Events.notice.emit(tr("PANEL_FLOCK_SOLD") % [birds, NumberFormat.money(money)])
		fill.call()
		_refresh())
	box.add_child(go)
	fill.call()


func _on_buy_feed(option: int = 0) -> void:
	if Game.buy_feed(option):
		_flash(tr("PANEL_FEED_BOUGHT"))


## Kupno idzie suwakiem (od 12.19) - droga rasa to tysiace zlotych, a
## przycisk stoi tuz obok sprzedazy. Okienko "na pewno?" bylo za ciezkie.
func _on_buy_hen(breed_id: String, breed_name: String, rooster: bool = false) -> void:
	_do_buy_hen(breed_id, breed_name, rooster)


func _do_buy_hen(breed_id: String, breed_name: String, rooster: bool) -> void:
	if Game.buy_hen(breed_id, rooster):
		var key := "PANEL_ROOSTER_BOUGHT" if rooster else "PANEL_HEN_BOUGHT"
		_flash(tr(key) % breed_name)


## Ubija chora sztuke. Najpierw kury, a koguta dopiero wtedy, gdy to on jest
## chory — inaczej jedno nieuwazne stukniecie zostawialoby rase bez koguta.
func _on_cull_hen(breed_id: String, breed_name: String) -> void:
	var rooster := not Game.has_sick(breed_id)
	if Game.cull_hen(breed_id, rooster):
		_flash(tr("PANEL_HEN_MCDONALDS") % [breed_name, NumberFormat.money(Game.mcdonalds_price())])


## Sprzedaz ptaka: od 12.22 zwykle dotkniecie (wlasciciel 25.11 - suwaki
## tylko przy kupnie).
func _on_sell_hen(breed_id: String, breed_name: String, rooster: bool = false) -> void:
	_do_sell_hen(breed_id, breed_name, rooster)


func _do_sell_hen(breed_id: String, breed_name: String, rooster: bool) -> void:
	var earned := Game.sell_hen(breed_id, rooster)
	if earned > 0.0:
		var key := "PANEL_ROOSTER_SOLD" if rooster else "PANEL_HEN_SOLD"
		_flash(tr(key) % [breed_name, NumberFormat.money(earned)])


func _on_buy_vaccine() -> void:
	if not Game.buy_vaccine():
		_flash(tr("PANEL_NO_MONEY"))


func _on_upgrade(building_id: String) -> void:
	if not Game.upgrade_building(building_id):
		_flash(tr("PANEL_NO_MONEY"))
		return
	_refresh()


## Ile kur danej rasy ma gracz.
func _owned(breed_id: String) -> int:
	return int(Game.state.hens_by_breed().get(breed_id, 0))


## Pasek postepu, ktory sam sie chowa, gdy nie ma czego pokazywac.
##
## Nazwa stoi po lewej, a `detail_provider` (np. "47% · 2 min") po prawej —
## dokladnie tak, jak w zwyklych wierszach panelu, zeby kolumna liczb byla
## wszedzie w tym samym miejscu. Koledzy zglosili, ze gole paski wygladaly
## na puste i nie mowily, ile jeszcze zostalo.
func _add_progress_dynamic(label_provider: Callable, value_provider: Callable,
		detail_provider: Callable = Callable()) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	var label := Label.new()
	label.theme_type_variation = &"NoteLabel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	var detail := Label.new()
	detail.theme_type_variation = &"CounterLabel"
	head.add_child(label)
	head.add_child(detail)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 30
	box.add_child(head)
	box.add_child(bar)
	_bars.add_child(box)
	_refreshers.append(func() -> void:
		var text: String = label_provider.call()
		box.visible = text != ""
		if not box.visible:
			return
		label.text = text
		detail.text = detail_provider.call() if detail_provider.is_valid() else ""
		bar.value = value_provider.call())


## Naglowek grupy w panelu; chowa sie, gdy `visible_provider` zwroci false.
func _add_group(label_key: String, visible_provider: Callable) -> void:
	var label := Label.new()
	label.text = tr(label_key)
	label.theme_type_variation = &"GroupLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bars.add_child(label)
	_refreshers.append(func() -> void: label.visible = visible_provider.call())


## Wiersz "Poziom: 2 / 6". Poziom poczatkowy liczymy jako pierwszy, bo
## "0 / 5" gracz czyta jako brak budynku. `levels` to liczba poziomow razem
## z poczatkowym.
func _add_level_row(level_provider: Callable, levels: int,
		name_provider: Callable = Callable()) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = tr("PANEL_LEVEL")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value := Label.new()
	value.theme_type_variation = &"CounterLabel"
	_row_value(value)
	# 12.31 (wlasciciel 26.11): numer poziomu w kolku jak liczba kur w sklepie,
	# bez "/ 10" - kazdy budynek ma tyle samo poziomow, wiec to zbedne.
	var badge := _count_badge(Color("#B7791F"))
	badge.name = "LevelBadge"
	row.add_child(label)
	row.add_child(value)
	row.add_child(badge)
	row.add_theme_constant_override("separation", 12)
	_rows.add_child(row)
	_refreshers.append(func() -> void:
		var shown: int = int(level_provider.call()) + 1
		(badge.get_child(0) as Label).text = str(shown)
		# Przy nazwanych poziomach ("duży inkubator") sam numer nic nie mowi.
		var named: String = name_provider.call() if name_provider.is_valid() else ""
		if shown >= levels:
			named = tr("PANEL_LEVEL_TOP") if named.is_empty() \
					else "%s · %s" % [named, tr("PANEL_LEVEL_TOP")]
		value.text = named)


## Ile poziomow ma budynek razem z poczatkowym.
func _building_levels(building_id: String) -> int:
	var upgrades: Array = GameData.balance().get("buildings", {}) \
			.get(building_id, {}).get("upgrades", [])
	return upgrades.size() + 1


## 13.7.0: czas NATURY grupy `group` zamieniony na czas, ktory gracz naprawde
## odczeka przy obecnym tempie (Czas), zapisany po polsku.
func _countdown(nature_seconds: float, group: String, speed: float = 1.0) -> String:
	return NumberFormat.duration(Czas.to_real(group, nature_seconds) / maxf(0.001, speed))


## Karta rasy w sklepie: zdjecie (albo rysunek), nazwa, rzadkosc i przycisk.
## Zdjecia realnych kur wrzuca sie do assets/photos/<id>.jpg — jesli pliku
## nie ma, karta pokazuje rysunek z wybiegu, wiec sklep dziala od razu.
func _add_breed_card(breed: Dictionary) -> void:
	var breed_id: String = breed.get("id", "")
	var breed_name: String = tr(breed.get("name", ""))
	var price := float(breed.get("price", 0))

	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 10)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)

	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(170, 170)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture = _breed_image(breed)
	# Zdjecia realnych kur sa prostokatne — obcinamy je do kwadratu karty.
	picture.clip_contents = true
	top.add_child(picture)

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = breed_name
	# 12.24/12.25 (wlasciciel 25.11): ile masz - cyferka w ciemnozielonym kolku
	# obok nazwy rasy (kury), a obok kogucik i ciemnoczerwone kolko (koguty).
	var name_row := HBoxContainer.new()
	name_row.name = "NameRow"
	name_row.add_theme_constant_override("separation", 10)
	name_row.add_child(title)
	var hen_badge := _count_badge(Color("#2F5A1E"))
	hen_badge.name = "HenBadge"
	name_row.add_child(hen_badge)
	var cock_icon := TextureRect.new()
	cock_icon.custom_minimum_size = Vector2(40, 40)
	cock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cock_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cock_path := String(breed.get("rooster_sprite", ""))
	if cock_path != "" and ResourceLoader.exists(cock_path):
		cock_icon.texture = load(cock_path) as Texture2D
	name_row.add_child(cock_icon)
	var cock_badge := _count_badge(Color("#8E1B1B"))
	cock_badge.name = "RoosterBadge"
	name_row.add_child(cock_badge)
	var subtitle := Label.new()
	subtitle.theme_type_variation = &"NoteLabel"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var numbers := Label.new()
	numbers.theme_type_variation = &"NoteLabel"
	numbers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(name_row)
	texts.add_child(subtitle)
	texts.add_child(numbers)
	top.add_child(texts)
	card.add_child(top)

	# Ostrzezenie widoczne tylko wtedy, gdy kury tej rasy stoja bez koguta
	# i przez to nie znosza ani jednego jajka.
	var no_rooster := Label.new()
	no_rooster.theme_type_variation = &"NoteLabel"
	no_rooster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	no_rooster.text = tr("PANEL_NO_ROOSTER")
	card.add_child(no_rooster)

	# Rasa zamknieta za poziomem kurnika: malutki szary dopisek zamiast
	# zawijanego napisu na przyciskach (wlasciciel 25.11).
	var locked_note := Label.new()
	locked_note.name = "LockedNote"
	locked_note.add_theme_font_size_override("font_size", 22)
	locked_note.add_theme_color_override("font_color", Color("#9A8C80"))
	locked_note.add_theme_constant_override("line_spacing", 0)
	card.add_child(locked_note)

	# Dwie kolumny (wlasciciel 25.11): po lewej kupno, po prawej sprzedaz.
	#   Kup kure    | Sprzedaj kure
	#   Kup koguta  | Sprzedaj koguta
	# Polowa szerokosci to od razu krotszy suwak. Sprzedaz zostaje widoczna
	# (wyszarzona, gdy nie ma czego sprzedac), zeby kolumny sie nie rozjezdzaly.
	# 12.22 (wlasciciel 25.11): suwak tylko przy KUPNIE; sprzedaz to zwykly
	# niski przycisk - jedno dotkniecie, jedna sztuka.
	var buy := _grid_kind("kupno_ptakow", &"BuyButton")
	buy.pressed.connect(func() -> void: _on_buy_hen(breed_id, breed_name))
	var sell := _grid_kind("sprzedaz_ptakow", &"SellButton")
	sell.pressed.connect(func() -> void: _on_sell_hen(breed_id, breed_name))
	var buy_rooster := _grid_kind("kupno_ptakow", &"BuyButton")
	buy_rooster.pressed.connect(func() -> void: _on_buy_hen(breed_id, breed_name, true))
	var sell_rooster := _grid_kind("sprzedaz_ptakow", &"SellButton")
	sell_rooster.pressed.connect(func() -> void: _on_sell_hen(breed_id, breed_name, true))
	for pair: Array in [[buy, sell], [buy_rooster, sell_rooster]]:
		var row := HBoxContainer.new()
		row.name = "Trade"
		row.add_theme_constant_override("separation", 12)
		for button: Button in pair:
			row.add_child(button)
		card.add_child(row)

	# Chora sztuke mozna oddac do skupu za drobne - leku nie ma (12.20).
	# To swiadomy zart wlasciciela, nie przeoczenie. To tez sprzedaz, wiec
	# od 12.22 zwykly przycisk, bez suwaka.
	var cull := _grid_kind("sprzedaz_ptakow", &"CullButton")
	cull.pressed.connect(func() -> void: _on_cull_hen(breed_id, breed_name))
	card.add_child(cull)

	(_card_parent if _card_parent != null else _actions).add_child(card)

	_refreshers.append(func() -> void:
		var owned := _owned(breed_id)
		var cocks := Game.state.hens_of_breed(breed_id, false, true)
		var poor := Game.state.money < price
		# Licznik "(masz N szt.)" jak przy kogucie i przy sprzedazy — bez niego
		# to jedyny przycisk w sklepie, ktory nie mowi, ile masz.
		# Rasa zamknieta za poziomem kurnika mowi wprost, czego brakuje —
		# wyszarzony przycisk bez wyjasnienia wyglada jak zepsuty.
		var locked := not Game.breed_allowed(breed_id)
		# Kogut ma wlasna, wyzsza cene — i wlasny warunek "nie stac Cie".
		var cock_price := FarmState.hen_buy_price(breed_id, true)
		locked_note.visible = locked
		if locked:
			locked_note.text = tr("PANEL_BREED_LOCKED") % Game.breed_required_level(breed_id)
		# Ile masz - wprost na przyciskach kupna, krotko (wlasciciel 25.11:
		# w opisie pod nazwa rasy bylo to za malo widoczne).
		buy.text = tr("PANEL_BUY_HEN") % NumberFormat.money(price)
		buy_rooster.text = tr("PANEL_BUY_ROOSTER") % NumberFormat.money(cock_price)
		(hen_badge.get_child(0) as Label).text = str(owned)
		(cock_badge.get_child(0) as Label).text = str(cocks)
		buy.disabled = poor or locked
		# Wczesniej ta linijka byla pisana dwa razy i druga gubila `locked`,
		# wiec koguta dalo sie kupic do rasy zamknietej za poziomem kurnika.
		buy_rooster.disabled = locked or Game.state.money < cock_price
		no_rooster.visible = owned > 0 and cocks == 0
		# Skup bierze tylko zdrowe sztuki, wiec licznik na przycisku sprzedazy
		# pokazuje zdrowe, a nie cale stado tej rasy.
		var healthy := Game.state.hens_of_breed(breed_id, true)
		var healthy_cocks := Game.state.hens_of_breed(breed_id, true, true)
		sell.disabled = healthy <= 0
		sell.text = tr("PANEL_SELL_HEN") % NumberFormat.money(FarmState.hen_sell_price(breed_id))
		sell_rooster.disabled = healthy_cocks <= 0
		sell_rooster.text = tr("PANEL_SELL_ROOSTER") % NumberFormat.money(
				FarmState.hen_sell_price(breed_id, false, true))
		var sick := owned - healthy + cocks - healthy_cocks
		cull.visible = sick > 0
		cull.text = tr("PANEL_CULL_HEN") % [NumberFormat.money(Game.mcdonalds_price()), sick]
		subtitle.text = "%s · %s" % [tr(breed.get("rarity", "")), tr(breed.get("desc", ""))]
		# Pospolite jaja ida do sklepu na jedzenie, reszta jako legowe do
		# hodowcow (wlasciciel 26.11) - stad dwa podpisy.
		var egg_key := "PANEL_BREED_NUMBERS" if breed.get("rarity", "") == "RARITY_COMMON" \
				else "PANEL_BREED_NUMBERS_HATCH"
		numbers.text = tr(egg_key) % [
			NumberFormat.small_money(FarmState.egg_value(breed_id)),
			NumberFormat.duration(Czas.to_real("jaja", float(breed.get("egg_seconds", 0))))])


## 14.2.0 (PS1): karta psa w sklepie - portret, opis, Kup / Oddaj do schroniska.
func _add_dog_card(level: int) -> void:
	var dog := Game.dog_entry(level)
	var card := VBoxContainer.new()
	card.name = "Dog_%d" % level
	card.add_theme_constant_override("separation", 10)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(170, 170)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture = Game.dog_portrait(level)
	top.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = String(dog.get("name", ""))
	texts.add_child(title)
	var yours := Label.new()
	yours.name = "Yours"
	yours.add_theme_color_override("font_color", Color("#2F5A1E"))
	yours.text = tr("PANEL_DOG_YOURS")
	texts.add_child(yours)
	var stats := Label.new()
	stats.theme_type_variation = &"NoteLabel"
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(stats)
	top.add_child(texts)
	card.add_child(top)
	var locked_note := Label.new()
	locked_note.name = "LockedNote"
	locked_note.add_theme_font_size_override("font_size", 22)
	locked_note.add_theme_color_override("font_color", Color("#9A8C80"))
	card.add_child(locked_note)
	var buy := Button.new()
	buy.name = "BuyDog"
	buy.theme_type_variation = &"BuyButton"
	buy.custom_minimum_size = Vector2(0, 88)
	buy.pressed.connect(func() -> void:
		Game.buy_dog(level)
		_refresh())
	card.add_child(buy)
	var shelter := Button.new()
	shelter.name = "Shelter"
	shelter.theme_type_variation = &"CullButton"
	shelter.custom_minimum_size = Vector2(0, 88)
	shelter.text = tr("PANEL_DOG_SHELTER")
	shelter.pressed.connect(func() -> void:
		var hud := get_parent().get_parent()
		if hud != null and hud.has_method("_confirm"):
			hud.call("_confirm", tr("DOG_SHELTER_ASK") % String(dog.get("name", "")), func() -> void:
				Game.give_dog_to_shelter()
				_refresh()))
	card.add_child(shelter)
	(_card_parent if _card_parent != null else _actions).add_child(card)
	_refreshers.append(func() -> void:
		var mine := Game.state.dog_level == level
		yours.visible = mine
		# 14.9.0 (PZ2, wlasciciel 13.12): ile psu zostalo zycia.
		if mine:
			yours.text = tr("PANEL_DOG_YOURS")
			var left := Game.dog_life_left()
			if left > 0.0:
				yours.text += " · " + tr("PANEL_DOG_LIFE_LEFT") % NumberFormat.duration(left)
		stats.text = Game.dog_stats_text(level)
		var locked := not Game.dog_allowed(level)
		locked_note.visible = locked
		locked_note.text = tr("PANEL_DOG_LOCKED") % Game.dog_coop_from(level)
		buy.visible = not mine
		buy.text = tr("PANEL_BUY_DOG_LEVEL") % NumberFormat.money(float(dog.get("price", 0)))
		buy.disabled = not Game.dog_block_reason(level).is_empty()
		shelter.visible = mine)


func _add_creature_card(kind: String, parent: VBoxContainer) -> void:
	var card := VBoxContainer.new()
	card.name = "Creature_" + kind
	card.add_theme_constant_override("separation", 10)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(170, 170)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture = Game.creature_portrait(kind)
	top.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var name_text := Game.creature_name(kind)
	title.text = name_text.left(1).to_upper() + name_text.substr(1)
	texts.add_child(title)
	var yours := Label.new()
	yours.add_theme_color_override("font_color", Color("#2F5A1E"))
	texts.add_child(yours)
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = tr("PANEL_CREATURE_NOTE")
	texts.add_child(note)
	top.add_child(texts)
	card.add_child(top)
	var send := Button.new()
	send.name = "SendAway"
	send.theme_type_variation = &"CullButton"
	send.custom_minimum_size = Vector2(0, 88)
	send.text = tr("PANEL_CREATURE_SEND")
	send.pressed.connect(func() -> void:
		var hud := get_parent().get_parent()
		if hud != null and hud.has_method("_confirm"):
			hud.call("_confirm", tr("CREATURE_SEND_ASK") % Game.creature_name(kind), func() -> void:
				Game.creature_send_away(kind)
				_refresh()))
	card.add_child(send)
	parent.add_child(card)
	_refreshers.append(func() -> void:
		var n := Game.state.creatures.count(kind)
		card.visible = n > 0
		yours.text = tr("PANEL_CREATURE_YOURS") % n)


## Suwak do siatki kupna i sprzedazy na karcie rasy: pol szerokosci karty.
func _grid_slide(variation: StringName) -> SlideButton:
	var slide := _new_slide()
	slide.theme_type_variation = variation
	slide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slide.size_flags_stretch_ratio = 1.0
	_make_compact(slide)
	# Bez minimalnej szerokosci dluzszy napis rozpychalby swoja kolumne.
	slide.custom_minimum_size.x = 10.0
	return slide


## Kolko z liczba sztuk obok nazwy rasy w sklepie (bialy pogrubiony napis
## na ciemnym tle, dobrze widoczny).
func _count_badge(color: Color) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.custom_minimum_size = Vector2(44, 44)
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(22)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	badge.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color.WHITE)
	badge.add_child(label)
	return badge


## Zwykly przycisk do siatki sklepu, tej samej wysokosci co suwaki obok:
## sprzedaz bez suwaka (12.22).
func _grid_button(variation: StringName) -> Button:
	var button := Button.new()
	button.theme_type_variation = variation
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = 1.0
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", 30)
	button.custom_minimum_size = Vector2(10.0, 72.0)
	# Styl przycisku sklepu ma grube marginesy (~83 px wysokosci) i rozpychal
	# wiersz razem z suwakiem obok. Kopie stylow z cienszymi marginesami.
	button.ready.connect(func() -> void:
		for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var box := button.get_theme_stylebox(state_name)
			if box == null:
				continue
			var thin := box.duplicate() as StyleBox
			thin.content_margin_top = 4.0
			thin.content_margin_bottom = 4.0
			button.add_theme_stylebox_override(state_name, thin))
	return button


## Niski suwak na jedna linijke tekstu (wlasciciel 25.11: "male slajdery na
## jedna linijke"). Bez zawijania, mniejsza czcionka, wysokosc ~72 px.
## 13.7.0 (wlasciciel 29.11): suwak albo zwykly przycisk - wedlug wyboru
## gracza w Opcjach dla rodzaju akcji (Game.BUTTON_KINDS).
func _grid_kind(kind: String, variation: StringName) -> Button:
	return _grid_slide(variation) if Game.use_slider(kind) else _grid_button(variation)


## Jedna linijka - dla suwaka i dla zwyklego przycisku.
func _compact(button: Button) -> void:
	if button is SlideButton:
		_make_compact(button as SlideButton)
		return
	button.set_meta("compact", true)
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", 30)
	button.custom_minimum_size.y = 72.0


func _make_compact(slide: SlideButton) -> void:
	slide.set_meta("compact", true)
	slide.compact = true
	slide.autowrap_mode = TextServer.AUTOWRAP_OFF
	slide.clip_text = true
	slide.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	slide.add_theme_font_size_override("font_size", 30)
	slide.custom_minimum_size.y = 72.0


## Grafika rasy w sklepie: ta sama postac co na wybiegu (wlasciciel 25.11 -
## malowane portrety sa tylko w oknie nowej rasy i w Osiagnieciach).
func _breed_image(breed: Dictionary) -> Texture2D:
	var photo: String = breed.get("photo", "")
	if photo != "" and ResourceLoader.exists(photo):
		return load(photo) as Texture2D
	return load(breed.get("sprite", "")) as Texture2D


## Czego brakuje do odblokowania rasy, po przecinku.

func _on_incubate(breed_id: String) -> void:
	if Game.incubate(breed_id):
		_flash(tr("PANEL_EGGS_IN"))

