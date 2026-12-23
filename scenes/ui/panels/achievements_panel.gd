extends Control
## OSIAGNIECIA (12.21, wlasciciel 25.11): album kart ras jak karty w Wiedzminie.
## Gwiazdka w lewym gornym rogu otwiera siatke kart. Zdobyta rasa (kupiona
## albo wykluta choc raz - FarmState.unlocked_breeds) pokazuje malowany
## portret; dotkniecie otwiera wielka karte z historia i ciekawostkami
## (UnlockPanel.show_card). Niezdobyta to ciemna sylwetka i znaki zapytania.
##
## INNE FERMY (12.30, wlasciciel 26.11): przycisk na gorze pokazuje liste ferm
## z serwera z kodami - najpierw fermy z tego urzadzenia, potem pozostalych
## graczy. Dotkniecie kodu pokazuje karty tamtej fermy. To tylko podglad:
## nic nie wczytuje i nie zmienia kodu urzadzenia.

const COLUMNS := 3

var _grid: GridContainer
## 14.2.0 (OS1): psy gracza pod kartami ras.
var _dogs: VBoxContainer
var _count: Label
var _farm_label: Label
var _farms_button: Button
var _grid_scroll: ScrollContainer
var _list_scroll: ScrollContainer
var _list: VBoxContainer
## Kod podgladanej cudzej fermy; pusty = biezaca ferma z Game.state.
var _viewing := ""
var _viewing_unlocked: Array = []
var _listing := false
## Zdobyte karty z ostatnio pobranej listy ferm: kod -> Array id ras.
var _cached_unlocked := {}
## 13.6.0: nazwy ferm z listy (kod -> nazwa).
var _cached_names := {}
## Statystyki podgladanej fermy (12.31): pieniadze, pasza, budynki, pies, plot.
var _stats: GridContainer
var _stats_note: Label
var _star: Button
## Miejsce w drzewie HUD-u, do ktorego wracamy po zamknieciu (pod panelami
## budynkow - inaczej gwiazdka wisialaby nad otwartym sklepem).
var _home_index := -1
## 15.1.0 (KW1): zakladki "Rasy" / "Medale" i lista medali.
var _tab_breeds: Button
var _tab_medals: Button
var _medals: VBoxContainer
var _medals_tab := false
var _viewing_medals: Array = []
## 15.3.0: kod fermy -> [zlote, srebrne, brazowe] z listy ferm.
var _medal_counts := {}


## 15.3.0 (CZ1): kod fermy -> ile razy wykryto przestawiony zegar (dla admina).
var _clock_counts: Dictionary = {}

func _ready() -> void:
	name = "AchievementsPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_star()
	_build_sheet()
	$Sheet.hide()
	$Dim.hide()
	(func() -> void: _home_index = get_index()).call_deferred()


## Gwiazdka nad drzewami, pod paskiem licznikow.
func _build_star() -> void:
	_star = Button.new()
	_star.name = "Star"
	# Bez tekstu: gwiazdke rysuje StarIcon (w czcionce nie ma znaku "★").
	_star.text = ""
	_star.tooltip_text = tr("ACH_TITLE")
	_star.position = Vector2(24, 118)
	_star.size = Vector2(112, 112)
	_star.custom_minimum_size = Vector2(112, 112)
	_star.add_theme_font_size_override("font_size", 68)
	for state_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_star.add_theme_color_override(state_name, Color("#F2B233"))
	_star.add_theme_color_override("font_outline_color", Color("#7A4A12"))
	_star.add_theme_constant_override("outline_size", 8)
	var round_box := StyleBoxFlat.new()
	round_box.bg_color = Color(1.0, 0.98, 0.92, 0.92)
	round_box.set_corner_radius_all(56)
	round_box.set_border_width_all(5)
	round_box.border_color = Color("#C98A2E")
	round_box.shadow_color = Color(0.3, 0.2, 0.1, 0.35)
	round_box.shadow_size = 6
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		_star.add_theme_stylebox_override(state_name, round_box)
	_star.mouse_filter = Control.MOUSE_FILTER_STOP
	_star.pressed.connect(open)
	var icon := StarIcon.new()
	icon.name = "StarIcon"
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 14
	icon.offset_top = 12
	icon.offset_right = -14
	icon.offset_bottom = -16
	_star.add_child(icon)
	add_child(_star)


func _build_sheet() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.19, 0.12, 0.07, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.offset_left = -520
	sheet.offset_right = 520
	sheet.offset_top = -900
	sheet.offset_bottom = 900
	add_child(sheet)

	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override("separation", 14)
	sheet.add_child(box)

	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("ACH_TITLE")
	box.add_child(title)

	_farm_label = Label.new()
	_farm_label.name = "FarmLabel"
	_farm_label.theme_type_variation = &"GroupLabel"
	_farm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_farm_label)

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	_tab_breeds = Button.new()
	_tab_breeds.name = "TabBreeds"
	_tab_breeds.text = tr("ACH_TAB_BREEDS")
	_tab_medals = Button.new()
	_tab_medals.name = "TabMedals"
	_tab_medals.text = tr("ACH_TAB_MEDALS")
	for b: Button in [_tab_breeds, _tab_medals]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 84)
		tabs.add_child(b)
	_tab_breeds.pressed.connect(func() -> void: show_medals_tab(false))
	_tab_medals.pressed.connect(func() -> void: show_medals_tab(true))

	_farms_button = Button.new()
	_farms_button.name = "FarmsButton"
	_farms_button.custom_minimum_size = Vector2(0, 90)
	_farms_button.pressed.connect(_on_farms_button)
	box.add_child(_farms_button)

	_count = Label.new()
	_count.name = "Count"
	_count.theme_type_variation = &"NoteLabel"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_count)

	var scroll := ScrollContainer.new()
	scroll.name = "GridScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_grid_scroll = scroll
	_list_scroll = ScrollContainer.new()
	_list_scroll.name = "FarmsScroll"
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.hide()
	box.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.name = "Farms"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	_list_scroll.add_child(_list)
	var inner := VBoxContainer.new()
	inner.name = "GridBox"
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 16)
	scroll.add_child(inner)
	_stats_note = Label.new()
	_stats_note.name = "StatsNote"
	_stats_note.theme_type_variation = &"NoteLabel"
	_stats_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_note.hide()
	inner.add_child(_stats_note)
	_stats = GridContainer.new()
	_stats.name = "Stats"
	_stats.columns = 2
	_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats.add_theme_constant_override("h_separation", 20)
	_stats.add_theme_constant_override("v_separation", 8)
	_stats.hide()
	# Odstep od paska przewijania, zeby prawa kolumna nie wchodzila pod niego.
	var stats_margin := MarginContainer.new()
	stats_margin.add_theme_constant_override("margin_right", 28)
	stats_margin.add_theme_constant_override("margin_left", 8)
	stats_margin.add_child(_stats)
	inner.add_child(stats_margin)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	inner.add_child(_grid)
	_dogs = VBoxContainer.new()
	_dogs.name = "Dogs"
	_dogs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dogs.add_theme_constant_override("separation", 12)
	inner.add_child(_dogs)
	_medals = VBoxContainer.new()
	_medals.name = "Medals"
	_medals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_medals.add_theme_constant_override("separation", 12)
	_medals.hide()
	inner.add_child(_medals)

	var close := Button.new()
	close.name = "Close"
	close.theme_type_variation = &"PrimaryButton"
	close.text = tr("ACH_CLOSE")
	close.custom_minimum_size = Vector2(0, 100)
	close.pressed.connect(close_panel)
	box.add_child(close)


func open() -> void:
	_viewing = ""
	_viewing_unlocked = []
	_viewing_medals = []
	_show_grid()
	show_medals_tab(false)
	get_parent().move_child(self, -1)
	# GAME OVER zostaje na samym wierzchu.
	var over := get_parent().get_node_or_null("GameOverPanel") as Control
	if over != null:
		get_parent().move_child(over, -1)
	mouse_filter = Control.MOUSE_FILTER_STOP
	$Dim.show()
	$Sheet.show()


func close_panel() -> void:
	if _home_index >= 0:
		get_parent().move_child(self, _home_index)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Dim.hide()
	$Sheet.hide()


func is_open() -> bool:
	return $Sheet.visible


func is_listing() -> bool:
	return _listing


func viewing_code() -> String:
	return _viewing


func _fill() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var have := 0
	var all := Game.listed_breeds()
	for breed: Dictionary in all:
		var breed_id: String = breed.get("id", "")
		var owned := Game.state.has_ever_owned(breed_id) if _viewing.is_empty() \
				else _viewing_unlocked.has(breed_id)
		if owned:
			have += 1
		_grid.add_child(_card(breed, owned))
	_fill_dogs()
	_fill_medals()
	if _viewing.is_empty():
		_count.text = tr("ACH_COUNT") % [have, all.size()]
		_farm_label.text = tr("ACH_MY_FARM_LABEL") % Game.farm_title(Cloud.player_id, Game.state.farm_name, true)
	else:
		_count.text = tr("ACH_COUNT_OTHER") % [have, all.size()]
		_farm_label.text = tr("ACH_OTHER_FARM_LABEL") % Game.farm_title(_viewing,
				str(_cached_names.get(_viewing, "")), Cloud.my_farms().has(_viewing))


func _show_grid() -> void:
	_listing = false
	_stats.hide()
	_stats_note.hide()
	_fill()
	_list_scroll.hide()
	_grid_scroll.show()
	_count.show()
	(find_child("Tabs", true, false) as Control).show()
	_grid_scroll.scroll_vertical = 0
	_farms_button.text = tr("ACH_SHOW_FARMS")


func _on_farms_button() -> void:
	if _listing:
		_show_grid()
		return
	_listing = true
	_grid_scroll.hide()
	_count.hide()
	# 15.3.1 (OS3, wlasciciel 22.12): nad lista ferm bez zakladek Rasy / Medale -
	# dotycza jednej fermy (sa w jej podgladzie).
	(find_child("Tabs", true, false) as Control).hide()
	_list_scroll.show()
	_farms_button.text = tr("ACH_BACK_TO_CARDS")
	_farm_label.text = tr("ACH_FARMS_TITLE")
	_clear_list()
	_list.add_child(_note(tr("ACH_FARMS_LOADING")))
	if not Cloud.farms_listed.is_connected(_on_farms_listed):
		Cloud.farms_listed.connect(_on_farms_listed, CONNECT_ONE_SHOT)
	Cloud.list_farms()


func _clear_list() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()


func _note(text: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"NoteLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text
	return label


func _on_farms_listed(rows: Array, ok: bool) -> void:
	if not _listing:
		return
	_clear_list()
	if not ok:
		_list.add_child(_note(tr("ACH_FARMS_FAILED")))
		return
	var by_code := {}
	_cached_unlocked.clear()
	_cached_names.clear()
	for row: Dictionary in rows:
		by_code[String(row.get("player_id", ""))] = row
		_cached_unlocked[String(row.get("player_id", ""))] = row.get("unlocked", [])
		_cached_names[String(row.get("player_id", ""))] = str(row.get("name", ""))
		_clock_counts[String(row.get("player_id", ""))] = int(row.get("clock", 0))
		_medal_counts[String(row.get("player_id", ""))] = row.get("medals", [0, 0, 0])
	# Moje medale - zawsze aktualne z gry, nie z serwera.
	_medal_counts[Cloud.player_id] = Cloud.medal_counts(Game.state.medals)
	var mine := Cloud.my_farms()
	var total := Game.listed_breeds().size()
	# 15.3.0 (wlasciciel 22.12): RANKING MEDALI - kto ma jakie wyniki w konkursach.
	var ranked: Array = []
	for code: Variant in _medal_counts:
		var mc: Array = _medal_counts[code]
		if int(mc[0]) + int(mc[1]) + int(mc[2]) > 0:
			ranked.append(String(code))
	ranked.sort_custom(func(a: String, b: String) -> bool:
		var ma: Array = _medal_counts[a]
		var mb: Array = _medal_counts[b]
		for k in 3:
			if int(ma[k]) != int(mb[k]):
				return int(ma[k]) > int(mb[k])
		return a < b)
	var title_rank := Label.new()
	title_rank.name = "MedalRankTitle"
	title_rank.theme_type_variation = &"GroupLabel"
	title_rank.text = tr("ACH_MEDAL_RANK")
	_list.add_child(title_rank)
	if ranked.is_empty():
		_list.add_child(_note(tr("ACH_MEDAL_RANK_NONE")))
	for i in ranked.size():
		var code: String = ranked[i]
		var name := Game.state.farm_name if code == Cloud.player_id else str(_cached_names.get(code, ""))
		var mc: Array = _medal_counts[code]
		var b := Button.new()
		b.name = "Rank_" + code
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 90)
		b.text = tr("ACH_MEDAL_RANK_ROW") % [i + 1, Game.farm_title(code, name, mine.has(code)),
				int(mc[0]), int(mc[1]), int(mc[2])]
		var current := code == Cloud.player_id
		b.pressed.connect(func() -> void:
			_view_farm(code, current)
			show_medals_tab(true))
		_list.add_child(b)
	var title_mine := Label.new()
	title_mine.theme_type_variation = &"GroupLabel"
	title_mine.text = tr("ACH_FARMS_MINE")
	_list.add_child(title_mine)
	for code: String in mine:
		if code == Cloud.player_id:
			_list.add_child(_farm_row(code, Game.state.farm_name, Game.state.unlocked_breeds.size(),
					total, 0, true, true))
		elif by_code.has(code):
			var row: Dictionary = by_code[code]
			_list.add_child(_farm_row(code, str(row.get("name", "")), (row["unlocked"] as Array).size(),
					total, int(row["updated_at"]), false, true))
	var title_others := Label.new()
	title_others.theme_type_variation = &"GroupLabel"
	title_others.text = tr("ACH_FARMS_OTHERS")
	_list.add_child(title_others)
	var others := 0
	# 15.3.1 (OS3): inne fermy - ostatnio aktywne na gorze.
	var sorted_rows := rows.duplicate()
	sorted_rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x.get("updated_at", 0)) > int(y.get("updated_at", 0)))
	for row: Dictionary in sorted_rows:
		var code := String(row.get("player_id", ""))
		if code.is_empty() or mine.has(code):
			continue
		others += 1
		_list.add_child(_farm_row(code, str(row.get("name", "")), (row["unlocked"] as Array).size(),
				total, int(row["updated_at"]), false, false))
	if others == 0:
		_list.add_child(_note(tr("ACH_FARMS_NONE")))


func _farm_row(code: String, name: String, have: int, total: int, updated_at: int,
		current: bool, own: bool) -> Button:
	var button := Button.new()
	button.name = "Farm_" + code
	button.custom_minimum_size = Vector2(0, 96)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# 14.6.0 (OS1): dlugi wiersz zawija sie - wczesniej rozpychal okno poza
	# ekran (ucinal z prawej) i lista nie dawala sie przewinac do konca.
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Game.farm_title(code, name, own)
	if current:
		button.text = tr("ACH_FARM_ROW_CURRENT") % [title, have, total]
	else:
		button.text = tr("ACH_FARM_ROW") % [title, have, total, _when(updated_at)]
	# 15.3.0 (wlasciciel 22.12): medale przy fermie.
	var mc: Array = _medal_counts.get(code, [0, 0, 0])
	if int(mc[0]) + int(mc[1]) + int(mc[2]) > 0:
		button.text += " · " + tr("ACH_FARM_MEDALS") % [int(mc[0]), int(mc[1]), int(mc[2])]
	# 15.3.0 (CZ1): admin widzi fermy z przestawianym zegarem.
	if Game.is_admin() and _clock_counts.get(code, 0) > 0:
		button.text += " · " + tr("ADMIN_CLOCK_FLAG") % int(_clock_counts[code])
	button.pressed.connect(func() -> void: _view_farm(code, current))
	return button


## Data ostatniego zapisu w czasie lokalnym, np. "26.11, 13:05".
func _when(unix: int) -> String:
	if unix <= 0:
		return "?"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var d := Time.get_datetime_dict_from_unix_time(unix + bias * 60)
	return "%02d.%02d, %02d:%02d" % [d["day"], d["month"], d["hour"], d["minute"]]


func _view_farm(code: String, current: bool) -> void:
	_viewing = "" if current else code
	_viewing_unlocked = []
	_viewing_medals = []
	if not current:
		# Karty od razu z listy; pelne statystyki dociagamy osobnym zapytaniem.
		_viewing_unlocked = (_cached_unlocked.get(code, []) as Array).duplicate()
	_show_grid()
	if current:
		return
	_stats_note.text = tr("ACH_STATS_LOADING")
	_stats_note.show()
	if not Cloud.farm_fetched.is_connected(_on_farm_fetched):
		Cloud.farm_fetched.connect(_on_farm_fetched)
	Cloud.fetch_farm(code)


func _on_farm_fetched(code: String, payload: Dictionary, updated_at: int, ok: bool) -> void:
	if code != _viewing or _listing:
		return
	if not ok or payload.is_empty():
		_stats_note.text = tr("ACH_STATS_FAILED")
		return
	var loaded := SaveGame.from_dict(payload.duplicate(true))
	var state := loaded.get("state") as FarmState
	if state == null:
		_stats_note.text = tr("ACH_STATS_FAILED")
		return
	for breed_id: String in state.unlocked_breeds:
		if not _viewing_unlocked.has(breed_id):
			_viewing_unlocked.append(breed_id)
	_viewing_medals = state.medals.duplicate(true)
	_fill()
	show_stats(state, updated_at)


## Tabelka statystyk fermy. Publiczne, zeby test mogl ja wypelnic bez serwera.
func show_stats(state: FarmState, updated_at: int) -> void:
	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	_stats_note.text = tr("ACH_STATS_NOTE")
	_stats_note.show()
	var rows := [
		["ACH_STAT_SAVED", _when(updated_at)],
		["ACH_STAT_MONEY", NumberFormat.money(state.money)],
		["ACH_STAT_FEED", NumberFormat.weight(state.feed)],
		["ACH_STAT_FLOCK", "%d / %d" % [state.laying_hen_count(), state.rooster_count()]],
		["ACH_STAT_EGGS", NumberFormat.grouped(state.egg_count())],
		["ACH_STAT_COOP", _level_text(state, "coop")],
		["ACH_STAT_STORAGE", _level_text(state, "storage")],
		["ACH_STAT_INCUBATOR", _level_text(state, "incubator")],
		["ACH_STAT_FENCE", _owned_text(state, "guard")],
		["ACH_STAT_DOG", _owned_text(state, "dog")],
		["ACH_STAT_DAYS", str(state.days)],
	]
	for pair: Array in rows:
		var key_label := Label.new()
		key_label.text = tr(pair[0])
		key_label.add_theme_font_size_override("font_size", 26)
		_stats.add_child(key_label)
		var value := Label.new()
		value.text = pair[1]
		value.add_theme_font_size_override("font_size", 26)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.custom_minimum_size.x = 10.0
		_stats.add_child(value)
	_stats.show()


## "drewniany kurnik 3×4 m · poziom 3"
func _level_text(state: FarmState, building_id: String) -> String:
	var cfg: Dictionary = GameData.balance().get("incubator", {}) if building_id == "incubator" \
			else GameData.balance().get("buildings", {}).get(building_id, {})
	var level := state.building_level(building_id)
	var ups: Array = cfg.get("upgrades", [])
	var name_key := String(cfg.get("name", "")) if level <= 0 or ups.is_empty() \
			else String((ups[mini(level, ups.size()) - 1] as Dictionary).get("name", ""))
	return tr("ACH_STAT_LEVEL") % [tr(name_key), level + 1]


## Plot i pies: nazwa albo "brak".
func _owned_text(state: FarmState, building_id: String) -> String:
	var level := state.building_level(building_id)
	var ups: Array = GameData.balance().get("buildings", {}).get(building_id, {}).get("upgrades", [])
	if level <= 0 or ups.is_empty():
		return tr("ACH_STAT_NONE")
	return tr(String((ups[mini(level, ups.size()) - 1] as Dictionary).get("name", "")))


## Jedna karta w siatce. Zdobyta: portret w zlotej ramce i nazwa. Niezdobyta:
## sylwetka, "???" i rzadkosc rasy.
func _card(breed: Dictionary, owned: bool) -> Control:
	var breed_id: String = breed.get("id", "")
	var card := Button.new()
	card.name = "Card_" + breed_id
	card.custom_minimum_size = Vector2(250, 360)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#FFF8EA") if owned else Color("#E9E2D6")
	frame.set_corner_radius_all(16)
	frame.set_border_width_all(6)
	frame.border_color = Color("#E0A93E") if owned else Color("#B7AA98")
	for state_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(state_name, frame)
	card.disabled = not owned

	var inner := VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 12
	inner.offset_right = -12
	inner.offset_top = 12
	inner.offset_bottom = -10
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 6)
	card.add_child(inner)

	# 14.0 (wlasciciel 30.11): kura i kogut obok siebie (kogut, gdy jest portret).
	var pics := HBoxContainer.new()
	pics.name = "Portraits"
	pics.custom_minimum_size = Vector2(0, 240)
	pics.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pics.add_theme_constant_override("separation", 4)
	pics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(pics)
	for key: String in ["portrait", "rooster_portrait"]:
		var path: String = breed.get(key, "")
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		var pic := TextureRect.new()
		pic.name = "Portrait" if key == "portrait" else "RoosterPortrait"
		pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = load(path)
		if not owned:
			# Sylwetka: ciemny, prawie czarny obraz - widac ksztalt, nie widac rasy.
			pic.modulate = Color(0.16, 0.13, 0.18, 0.85)
		pics.add_child(pic)

	var label := Label.new()
	label.name = "Name"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = tr(breed.get("name", "")) if owned else "???"
	inner.add_child(label)

	var rarity := Label.new()
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity.add_theme_font_size_override("font_size", 20)
	rarity.add_theme_color_override("font_color", Color("#9A8C80"))
	rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity.text = tr(breed.get("rarity", "")).to_upper()
	inner.add_child(rarity)
	# 14.2.0 (OS1): jajo / wylęg / dorastanie w czasie zegara przy obecnym tempie.
	if owned and _viewing.is_empty():
		var stats := Label.new()
		stats.name = "Stats"
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats.add_theme_font_size_override("font_size", 18)
		stats.add_theme_color_override("font_color", Color("#6E5A4A"))
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats.text = "\n".join(Game.breed_stats_lines(breed_id, true))
		inner.add_child(stats)
		# 15.3.0 (OS2, wlasciciel 17.12): karta rosnie o linie statystyk -
		# wczesniej napis wychodzil na dolna ramke i dalej poza karte.
		var lines := stats.text.count("\n") + 2   # +1 na zawiniecie dlugiej linii
		card.custom_minimum_size.y += 8.0 + 26.0 * lines

	card.pressed.connect(func() -> void: _open_card(breed_id))
	return card


## 14.2.0 (OS1): psy, ktore gracz mial / ma - portret, opis, "Twoj pies".
## Tylko wlasna ferma.
## 15.1.0 (KW1): zakladka Medale - zloto / srebro / braz z konkursow
## pieknosci, na zawsze (FarmState.medals).
func show_medals_tab(on: bool) -> void:
	_medals_tab = on
	_tab_medals.theme_type_variation = &"PrimaryButton" if on else &""
	_tab_breeds.theme_type_variation = &"" if on else &"PrimaryButton"
	_grid.visible = not on
	_dogs.visible = not on and _viewing.is_empty()
	_medals.visible = on
	_count.visible = not on
	_fill_medals()


func _fill_medals() -> void:
	if _medals == null:
		return
	for child in _medals.get_children():
		_medals.remove_child(child)
		child.queue_free()
	var list: Array = Game.state.medals if _viewing.is_empty() else _viewing_medals
	var head := Label.new()
	head.theme_type_variation = &"TitleLabel"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.text = tr("ACH_MEDALS_TITLE") % list.size()
	_medals.add_child(head)
	if list.is_empty():
		var none := Label.new()
		none.name = "NoMedals"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.text = tr("ACH_MEDALS_NONE")
		_medals.add_child(none)
		return
	var colors := {1: Color("#E3B11E"), 2: Color("#B8BEC6"), 3: Color("#C27A3A")}
	for i in range(list.size() - 1, -1, -1):
		var m: Dictionary = list[i]
		var place := clampi(int(m.get("m", 3)), 1, 3)
		var card := PanelContainer.new()
		card.name = "Medal_%d" % i
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.97, 0.88)
		style.border_color = colors[place]
		style.set_border_width_all(7)
		style.set_corner_radius_all(24)
		style.set_content_margin_all(16)
		card.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)
		var medal := Label.new()
		medal.text = str(place)
		medal.custom_minimum_size = Vector2(90, 90)
		medal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		medal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		medal.add_theme_font_size_override("font_size", 48)
		var circle := StyleBoxFlat.new()
		circle.bg_color = colors[place]
		circle.set_corner_radius_all(45)
		medal.add_theme_stylebox_override("normal", circle)
		row.add_child(medal)
		var text := Label.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var c := {"kat": m.get("kat", ""), "rasa": m.get("rasa", "")}
		var when := Time.get_date_dict_from_unix_time(int(float(m.get("t", 0))))
		text.text = "%s\n%s · %s #%d · %02d.%02d.%d\n%s" % [tr("CONTEST_MEDAL_%d" % place), Game.contest_title(c),
				tr("FLOCK_ROOSTER") if ContestRules.is_rooster_cat(c) else tr("FLOCK_HEN"), int(m.get("id", 0)),
				int(when["day"]), int(when["month"]), int(when["year"]),
				tr("ACH_MEDAL_PRIZE") % NumberFormat.money(float(m.get("zl", 0)))]
		row.add_child(text)
		_medals.add_child(card)


func _fill_dogs() -> void:
	for child in _dogs.get_children():
		_dogs.remove_child(child)
		child.queue_free()
	_dogs.visible = _viewing.is_empty()
	if not _dogs.visible:
		return
	var head := Label.new()
	head.theme_type_variation = &"TitleLabel"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.text = tr("ACH_DOGS_TITLE")
	_dogs.add_child(head)
	var levels := Game.state.dogs_owned.duplicate()
	levels.sort()
	if levels.is_empty():
		_dogs.add_child(_note(tr("ACH_DOGS_NONE")))
		return
	for level: int in levels:
		var row := HBoxContainer.new()
		row.name = "Dog_%d" % level
		row.add_theme_constant_override("separation", 16)
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(180, 180)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = Game.dog_portrait(level)
		row.add_child(pic)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.text = String(Game.dog_entry(level).get("name", ""))
		if Game.state.dog_level == level:
			title.text += " – " + tr("PANEL_DOG_YOURS")
		texts.add_child(title)
		var stats := Label.new()
		stats.theme_type_variation = &"NoteLabel"
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats.text = Game.dog_stats_text(level)
		texts.add_child(stats)
		row.add_child(texts)
		_dogs.add_child(row)


func _open_card(breed_id: String) -> void:
	var unlock := get_parent().get_node_or_null("UnlockPanel")
	if unlock != null:
		unlock.show_card(breed_id)
