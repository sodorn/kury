class_name OptionsPanel
extends Control
## 13.1.0 (wlasciciel 29.11): zebatka w prawym gornym rogu (pod licznikami)
## i okienko opcji: wersja, kod i nazwa fermy, suwak/klik (13.7.0), tempo
## gry dla admina (13.7.0).

var _gear: Button
## 14.1.2 (A12, wlasciciel 30.11 / 1.12): zloty heksagram obok zebatki -
## panel admina (tylko ferma 000000). Wszystkie przyciski admina tutaj,
## na fermie nic nie zaslania okienek.
var _hex: Button
var _admin_sheet: PanelContainer
var _admin_box: VBoxContainer
var _admin_pages: Dictionary = {}
var _switch_buttons := {}
var _pin_button: Button
var _dim: ColorRect
var _sheet: PanelContainer
var _version: Label
var _code: Label
var _name: Label
var _rename: PanelContainer
## 15.3.0 (NF1/NF2, wlasciciel 21.12): ferma bez nazwy dostaje okienko
## "Nazwij swoja ferme" bez Anuluj - trzeba nadac nazwe. Testy dymne
## wylaczaja automat (wlaczaja go tylko na swoj test).
static var auto_name := true
var _forced_name := false
var _name_edit: LineEdit
var _buttons_sheet: ButtonsSheet
var _tempo_sheet: TempoSheet
var _egg_button: Button
var _tempo_button: Button
var _hours_button: Button
var _publish_button: Button
var _global_buttons := {}
var _code_sheet: PanelContainer
var _tempo_now: Label
var _tempo_groups: Label
var _new_farm_sheet: PanelContainer
var _hours_sheet: PanelContainer
var _handbook_sheet: PanelContainer
var _hours_mode: Button
var _hours_start: Label
var _hours_end: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_gear()
	_build_hex()
	_build_sheet()
	_build_admin_sheet()
	close()


func _build_gear() -> void:
	_gear = Button.new()
	_gear.name = "Gear"
	_gear.text = ""
	_gear.tooltip_text = tr("OPTIONS_TITLE")
	_gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gear.offset_left = -136
	_gear.offset_right = -24
	_gear.offset_top = 118
	_gear.offset_bottom = 230
	var round_box := StyleBoxFlat.new()
	round_box.bg_color = Color(1.0, 0.98, 0.92, 0.92)
	round_box.set_corner_radius_all(56)
	round_box.set_border_width_all(5)
	round_box.border_color = Color("#8A6A55")
	round_box.shadow_color = Color(0.3, 0.2, 0.1, 0.35)
	round_box.shadow_size = 6
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		_gear.add_theme_stylebox_override(state_name, round_box)
	_gear.mouse_filter = Control.MOUSE_FILTER_STOP
	_gear.pressed.connect(open)
	var icon := GearIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 16
	icon.offset_top = 16
	icon.offset_right = -16
	icon.offset_bottom = -16
	_gear.add_child(icon)
	add_child(_gear)


func _build_hex() -> void:
	_hex = Button.new()
	_hex.name = "AdminHex"
	_hex.text = ""
	_hex.tooltip_text = tr("ADMIN_PANEL_TITLE")
	_hex.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hex.offset_left = -264
	_hex.offset_right = -152
	_hex.offset_top = 118
	_hex.offset_bottom = 230
	var round_box := StyleBoxFlat.new()
	round_box.bg_color = Color("#FFF3C4")
	round_box.set_corner_radius_all(56)
	round_box.set_border_width_all(6)
	round_box.border_color = Color("#C9971E")
	round_box.shadow_color = Color(0.3, 0.2, 0.1, 0.35)
	round_box.shadow_size = 6
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		_hex.add_theme_stylebox_override(state_name, round_box)
	_hex.mouse_filter = Control.MOUSE_FILTER_STOP
	_hex.pressed.connect(open_admin)
	var icon := HexagramIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hex.add_child(icon)
	add_child(_hex)
	_hex.visible = false


## Panel admina: LOKALNIE (zielone - ta ferma albo jedna wskazana) i GLOBALNIE
## (pomaranczowe - wszystkie fermy, cala gra).
func _build_admin_sheet() -> void:
	_admin_sheet = PanelContainer.new()
	_admin_sheet.name = "AdminSheet"
	_admin_sheet.theme_type_variation = &"SheetPanel"
	_admin_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_admin_sheet.offset_left = -470
	_admin_sheet.offset_right = 470
	_admin_sheet.offset_top = -760
	_admin_sheet.offset_bottom = 760
	add_child(_admin_sheet)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	_admin_sheet.add_child(outer)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("ADMIN_PANEL_TITLE")
	outer.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_admin_box = VBoxContainer.new()
	_admin_box.name = "AdminBox"
	_admin_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_admin_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_admin_box)

	# 14.9.0 (AD2, wlasciciel 11.12): trzy zakladki - LOKALNIE / INNA FERMA /
	# GLOBALNIE; w kazdej przyciski w kategoriach, od najwazniejszych.
	var tabs_row := HBoxContainer.new()
	tabs_row.name = "AdminTabs"
	tabs_row.add_theme_constant_override("separation", 8)
	outer.add_child(tabs_row)
	outer.move_child(tabs_row, 1)
	var pages := {}
	for tab: Array in [["local", "ADMIN_TAB_LOCAL"], ["other", "ADMIN_TAB_OTHER"], ["global", "ADMIN_TAB_GLOBAL"]]:
		var page := VBoxContainer.new()
		page.name = "AdminTab_" + String(tab[0])
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 12)
		_admin_box.add_child(page)
		pages[tab[0]] = page
		var tb := Button.new()
		tb.name = "AdminTabButton_" + String(tab[0])
		tb.text = tr(tab[1])
		tb.toggle_mode = true
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 84)
		tabs_row.add_child(tb)
		var key := String(tab[0])
		tb.pressed.connect(func() -> void: _admin_show_tab(key))
	_admin_pages = pages
	var root_box := _admin_box

	# --- LOKALNIE: tylko ferma admina ---
	_admin_box = pages["local"]
	_admin_header("ADMIN_LOCAL_HEADER", "ADMIN_LOCAL_NOTE")
	_admin_cat("ADMIN_CAT_DANGER")
	_admin_grid("Local", &"BuyButton", [
		["Fox", "ADMIN_BTN_FOX", func() -> void: _admin_then(func() -> void: Game.admin_call_fox())],
		["Plague", "ADMIN_BTN_PLAGUE", func() -> void: _admin_then(func() -> void: Game.admin_outbreak())],
		["FireHere", "ADMIN_BTN_FIRE_HERE", func() -> void: _hud_dialog("_ask_fire", [Cloud.player_id])],
		["RebuildHere", "ADMIN_BTN_REBUILD_HERE", func() -> void: _admin_then(func() -> void: Game.admin_rebuild_here())],
	])
	_admin_cat("ADMIN_CAT_EVENTS")
	_admin_grid("LocalEvents", &"BuyButton", [
		["Birthday", "ADMIN_BTN_BIRTHDAY_HERE", func() -> void: _admin_then(func() -> void: Game.admin_birthday_here())],
		["XmasHere", "ADMIN_BTN_XMAS_HERE", func() -> void: _admin_then(func() -> void: Game.admin_xmas_here())],
	])
	_admin_cat("ADMIN_CAT_PLAYER")
	_admin_grid("LocalPlayer", &"BuyButton", [
		["Money", "ADMIN_BTN_MONEY", func() -> void: Game.admin_add_money(1000.0)],
		["PinReset", "ADMIN_BTN_PIN_RESET_OWN", func() -> void:
			_hud_dialog("_confirm", [tr("ADMIN_PIN_RESET_OWN_ASK"), func() -> void: Game.admin_reset_pin(Cloud.player_id)])],
		["KillDog", "ADMIN_BTN_KILL_DOG", func() -> void: Game.admin_kill_dog()],
		["Reports", "ADMIN_BTN_REPORTS", func() -> void: _hud_dialog("_open_reports", [])],
	])
	_admin_cat("ADMIN_CAT_DAYNIGHT")
	_admin_grid("LocalDayNight", &"BuyButton", [
		["Day", "ADMIN_BTN_DAY", func() -> void: Daylight.force = 0],
		["Night", "ADMIN_BTN_NIGHT", func() -> void: Daylight.force = 1],
		["Auto", "ADMIN_BTN_AUTO", func() -> void: Daylight.force = -1],
	])

	# --- INNA FERMA: jedna wskazana (lista + Tak / Anuluj) ---
	_admin_box = pages["other"]
	_admin_header("ADMIN_OTHER_HEADER", "ADMIN_OTHER_NOTE")
	_admin_cat("ADMIN_CAT_DANGER")
	_admin_grid("Other", &"OtherFarmButton", [
		["FoxElsewhere", "ADMIN_BTN_FOX_ELSEWHERE", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_FOX_ELSEWHERE_TITLE", "ADMIN_FOX_ELSEWHERE_ASK",
					Game.admin_fox_elsewhere])],
		["PlagueElsewhere", "ADMIN_BTN_PLAGUE_ELSEWHERE", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_PLAGUE_ELSEWHERE_TITLE", "ADMIN_PLAGUE_ELSEWHERE_ASK",
					Game.admin_plague_elsewhere])],
		["Curse", "ADMIN_BTN_CURSE", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_PICK_CURSE_TITLE", "ADMIN_CURSE_ASK", Game.admin_curse])],
		["FireElsewhere", "ADMIN_BTN_FIRE", func() -> void: _hud_dialog("_pick_farm", ["ADMIN_PICK_FIRE_TITLE", "_ask_fire"])],
		["RebuildElsewhere", "ADMIN_BTN_REBUILD", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_PICK_REBUILD_TITLE", "ADMIN_REBUILD_ASK", Game.admin_rebuild_elsewhere])],
	])
	_admin_cat("ADMIN_CAT_EVENTS")
	_admin_grid("OtherEvents", &"OtherFarmButton", [
		["BirthdayElsewhere", "ADMIN_BTN_BIRTHDAY", func() -> void: _hud_dialog("_pick_farm", ["ADMIN_PICK_BIRTHDAY_TITLE", "_ask_birthday"])],
		["BirthdayEnd", "ADMIN_BTN_BIRTHDAY_END", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_PICK_BIRTHDAY_END_TITLE", "ADMIN_BIRTHDAY_END_ASK", Game.admin_birthday_end_elsewhere])],
		["XmasElsewhere", "ADMIN_BTN_XMAS", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_PICK_XMAS_TITLE", "ADMIN_XMAS_ASK", Game.admin_xmas_elsewhere])],
	])
	_admin_cat("ADMIN_CAT_PLAYER")
	_admin_grid("OtherPlayer", &"OtherFarmButton", [
		["Gift", "ADMIN_BTN_GIFT", func() -> void: _hud_dialog("_pick_farm", ["ADMIN_PICK_GIFT_TITLE", "_ask_gift_amount"])],
		["Message", "ADMIN_BTN_MESSAGE", func() -> void: _hud_dialog("_pick_farm", ["ADMIN_PICK_MESSAGE_TITLE", "_ask_message"])],
		["PinResetOther", "ADMIN_BTN_PIN_RESET", func() -> void:
			_hud_dialog("_pick_and_confirm", ["ADMIN_PIN_RESET_TITLE", "ADMIN_PIN_RESET_ASK", Game.admin_reset_pin])],
		# 15.3.0 (AD4): nadaj / zmien nazwe wybranej fermy.
		["RenameOther", "ADMIN_BTN_RENAME", func() -> void: _hud_dialog("_pick_farm", ["ADMIN_PICK_RENAME_TITLE", "_ask_rename"])],
	])

	# --- GLOBALNIE: wszystkie fermy ---
	_admin_box = pages["global"]
	_admin_header("ADMIN_GLOBAL_HEADER", "ADMIN_GLOBAL_NOTE")
	var close_button := Button.new()
	close_button.name = "AdminClose"
	close_button.text = tr("OPTIONS_CLOSE")
	close_button.pressed.connect(close)
	outer.add_child(close_button)
	# 1. Prace administracyjne - najwazniejsze, na gorze.
	_admin_cat("ADMIN_CAT_SERVICE")
	for node: Control in [_global_buttons["blokada"], _global_buttons["wejscie"],
			_global_buttons["wylaczenie"], _global_buttons["pauza"]]:
		_admin_move(node)
	# 2. Ustawienia gry.
	_admin_cat("ADMIN_CAT_GAME")
	for node: Control in [_tempo_button, _hours_button, _publish_button]:
		_admin_move(node)
	# 15.2.1 (AD3): zycie ptakow przeniesione do okna Tempo gry.
	# 3. Zdarzenia, eventy, wiadomosci, dzien i noc.
	_admin_cat("ADMIN_CAT_DANGER")
	_admin_grid("GlobalActions", &"SellButton", [
		["AllFox", "ADMIN_ALL_FOX", func() -> void: _ask_global_action("ADMIN_ALL_FOX", func() -> void: Game.admin_global_action("lis"))],
		["AllPlague", "ADMIN_ALL_PLAGUE", func() -> void: _ask_global_action("ADMIN_ALL_PLAGUE", func() -> void: Game.admin_global_action("zaraza"))],
	])
	_admin_cat("ADMIN_CAT_EVENTS")
	_admin_grid("GlobalEvents", &"SellButton", [
		["AllXmas", "ADMIN_ALL_XMAS", func() -> void: _hud_dialog("_confirm", [tr("ADMIN_ALL_XMAS_ASK"), func() -> void: Game.admin_xmas_all()])],
		["AllEventsOff", "ADMIN_ALL_EVENTS_OFF", func() -> void: _ask_global_action("ADMIN_ALL_EVENTS_OFF", func() -> void: Game.admin_all_events_off())],
	])
	_admin_cat("ADMIN_CAT_MESSAGES")
	_admin_grid("GlobalMessages", &"SellButton", [
		["AllMessage", "ADMIN_ALL_MESSAGE", func() -> void: _hud_dialog("_ask_message", [])],
	])
	# 15.2.0 (BN1): Banner: WYL / WL - WL pyta o tekst, WYL tylko Tak / Anuluj.
	var banner_btn := Button.new()
	banner_btn.name = "Admin_Banner"
	banner_btn.theme_type_variation = &"SellButton"
	banner_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var banner_update := func() -> void:
		banner_btn.text = tr("ADMIN_BANNER_BTN") % tr("ADMIN_BANNER_ON" if not Czas.banner_text.is_empty() else "ADMIN_BANNER_OFF")
	banner_update.call()
	Events.resources_changed.connect(banner_update)
	banner_btn.pressed.connect(func() -> void:
		if Czas.banner_text.is_empty():
			_hud_dialog("_ask_banner", [])
		else:
			_hud_dialog("_confirm", [tr("ADMIN_BANNER_OFF_ASK") % Czas.banner_text,
					func() -> void: Game.admin_set_banner("")]))
	_admin_box.add_child(banner_btn)
	_admin_cat("ADMIN_CAT_DAYNIGHT")
	_admin_grid("GlobalDayNight", &"SellButton", [
		["AllDay", "ADMIN_ALL_DAY", func() -> void: _ask_global_action("ADMIN_ALL_DAY", func() -> void: Game.admin_global_day_night(0))],
		["AllNight", "ADMIN_ALL_NIGHT", func() -> void: _ask_global_action("ADMIN_ALL_NIGHT", func() -> void: Game.admin_global_day_night(1))],
		["AllAuto", "ADMIN_ALL_AUTO", func() -> void: _ask_global_action("ADMIN_ALL_AUTO", func() -> void: Game.admin_global_day_night(-1))],
	])
	# 15.1.0 (KW1): konkurs pieknosci - admin ogłasza i odwoluje.
	_admin_cat("ADMIN_CAT_CONTEST")
	var contest_note := Label.new()
	contest_note.name = "ContestNote"
	contest_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contest_note.theme_type_variation = &"NoteLabel"
	_admin_box.add_child(contest_note)
	var note_update := func() -> void:
		var lines: PackedStringArray = []
		for c: Variant in Game.contests:
			if c is Dictionary and String((c as Dictionary).get("status", "")) == "ogloszony":
				lines.append("%s - %s" % [Game.contest_title(c), Game.contest_when(c)])
		contest_note.text = tr("ADMIN_CONTEST_NONE") if lines.is_empty() else "\n".join(lines)
	note_update.call()
	Events.resources_changed.connect(note_update)
	_admin_grid("GlobalContest", &"SellButton", [
		["ContestAnnounce", "ADMIN_CONTEST_ANNOUNCE", func() -> void: _open_contest_sheet()],
		["ContestCancel", "ADMIN_CONTEST_CANCEL", func() -> void: _hud_dialog("_confirm", [
				tr("ADMIN_CONTEST_CANCEL_ASK"), func() -> void:
					Game.admin_cancel_contests()
					note_update.call()])],
	])
	# 4. Przelaczniki calej gry - dzialaja OD RAZU (Tak / Anuluj).
	_admin_cat("ADMIN_CAT_SWITCHES")
	for key: String in Czas.SWITCH_DEFAULTS:
		# 14.9.0 (JZ2): zbieranie pojedynczo usuniete - przelacznik tez.
		if key == "jajka_reczne":
			continue
		var sw := Button.new()
		sw.name = "Switch_" + key
		sw.theme_type_variation = &"SellButton"
		sw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sw.custom_minimum_size = Vector2(0, 92)
		sw.pressed.connect(_ask_switch.bind(key, sw))
		_admin_box.add_child(sw)
		_switch_buttons[key] = sw
	_admin_box = root_box
	_admin_show_tab("local")
	_admin_sheet.hide()


## 14.9.0 (AD2): podtytul kategorii w zakladce panelu admina.
## 15.1.0 (KW1): okno "Ogłoś konkurs" - dzien (7 dni do przodu), godzina,
## kategoria, rasa; Tak / Anuluj.
var _contest_sheet: PanelContainer


func _open_contest_sheet() -> void:
	if _contest_sheet != null:
		_contest_sheet.queue_free()
	_contest_sheet = PanelContainer.new()
	_contest_sheet.name = "ContestSheet"
	_contest_sheet.theme_type_variation = &"SheetPanel"
	_contest_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_contest_sheet.offset_left = 24
	_contest_sheet.offset_right = -24
	_contest_sheet.offset_top = 20
	_contest_sheet.offset_bottom = -20
	add_child(_contest_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_contest_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("ADMIN_CONTEST_ANNOUNCE")
	box.add_child(title)
	var today := Daylight.polish_day(GameClock.now())
	var day := OptionButton.new()
	day.name = "Day"
	for k in 7:
		day.add_item(Game._pl_day(Daylight.polish_unix(today + k, 12)), k)
	var hour := OptionButton.new()
	hour.name = "Hour"
	for h in 24:
		hour.add_item("%02d:00" % h, h)
	hour.select(10)
	var cat := OptionButton.new()
	cat.name = "Category"
	cat.add_item(tr("FLOCK_FILTER_HENS"), 0)
	cat.add_item(tr("FLOCK_FILTER_ROOSTERS"), 1)
	var breed := OptionButton.new()
	breed.name = "Breed"
	var breed_ids: Array[String] = []
	for b: Dictionary in GameData.breeds():
		breed_ids.append(String(b.get("id", "")))
		breed.add_item(tr(String(b.get("name", ""))))
	for pair: Array in [["ADMIN_CONTEST_DAY", day], ["ADMIN_CONTEST_HOUR", hour],
			["ADMIN_CONTEST_CAT", cat], ["ADMIN_CONTEST_BREED", breed]]:
		var label := Label.new()
		label.text = tr(pair[0])
		box.add_child(label)
		(pair[1] as OptionButton).custom_minimum_size = Vector2(0, 90)
		box.add_child(pair[1])
	var go := Button.new()
	go.name = "Announce"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("ADMIN_CONTEST_ANNOUNCE")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(func() -> void:
		var start := Daylight.polish_unix(today + day.get_selected_id(), hour.get_selected_id())
		var kat := ContestRules.CAT_ROOSTERS if cat.get_selected_id() == 1 else ContestRules.CAT_HENS
		var breed_id := breed_ids[breed.selected]
		var preview := {"kat": kat, "rasa": breed_id, "start": start, "koniec": start + ContestRules.duration()}
		_hud_dialog("_confirm", [tr("ADMIN_CONTEST_ASK") % [Game.contest_title(preview), Game.contest_when(preview)],
				func() -> void:
					Game.admin_announce_contest(start, kat, breed_id)
					_contest_sheet.queue_free()
					_contest_sheet = null]))
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Close"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.custom_minimum_size = Vector2(0, 90)
	cancel.pressed.connect(func() -> void:
		_contest_sheet.queue_free()
		_contest_sheet = null)
	box.add_child(cancel)


func _admin_cat(title_key: String) -> void:
	var cat := Label.new()
	cat.name = "Cat_" + title_key
	cat.text = tr(title_key)
	cat.add_theme_font_size_override("font_size", 34)
	cat.add_theme_color_override("font_color", Color("#7A4E2D"))
	_admin_box.add_child(cat)


## Przenosi przycisk z Opcji do biezacej zakladki admina.
func _admin_move(node: Control) -> void:
	node.get_parent().remove_child(node)
	node.theme_type_variation = &"SellButton"
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size = Vector2(0, 92)
	_admin_box.add_child(node)


## Pokazuje jedna zakladke panelu admina.
func _admin_show_tab(key: String) -> void:
	for k: String in _admin_pages:
		(_admin_pages[k] as Control).visible = k == key
	var row := _admin_sheet.find_child("AdminTabs", true, false)
	if row != null:
		for b: Node in row.get_children():
			(b as Button).button_pressed = String(b.name) == "AdminTabButton_" + key
			(b as Button).theme_type_variation = &"PrimaryButton" if (b as Button).button_pressed else &""


func _admin_grid(grid_name: String, style: StringName, specs: Array) -> void:
	var grid := GridContainer.new()
	grid.name = grid_name
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_admin_box.add_child(grid)
	for spec: Array in specs:
		var button := Button.new()
		button.name = "Admin_" + String(spec[0])
		button.text = tr(spec[1])
		button.theme_type_variation = style
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 92)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(spec[2])
		grid.add_child(button)


func _ask_global_action(key: String, action: Callable) -> void:
	_hud_dialog("_confirm", [tr("GLOBAL_ACTION_ASK") % tr(key), action])


## 14.2.0 (KL1, GO1): Tak / Anuluj, potem przelacznik na wszystkie fermy.
func _ask_switch(key: String, button: Button) -> void:
	var on := Czas.switch_on(key)
	var apply := func() -> void:
		Game.admin_set_switch(key, not on)
		_refresh_values()
	# 14.7.0 (AD1): przycisk pokazuje STAN - w pytaniu teraz i po zmianie.
	var after := tr("GLOBAL_SWITCH_%s_%s" % [key.to_upper(), "OFF" if not on else "ON"])
	_hud_dialog("_confirm", [tr("GLOBAL_SWITCH_ASK") % [button.text, after], apply])


func _admin_header(title_key: String, note_key: String) -> void:
	var head := Label.new()
	head.theme_type_variation = &"TitleLabel"
	head.text = tr(title_key)
	_admin_box.add_child(head)
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = tr(note_key)
	_admin_box.add_child(note)


## Akcja na fermie admina - zamykamy panel, zeby bylo widac skutek.
func _admin_then(action: Callable) -> void:
	close()
	action.call()


## Okienka wyboru fermy siedza w HUD (Root -> Hud). Panel zamykamy, zeby
## ich nie zaslanial. Callback podany nazwa metody HUD.
func _hud_dialog(method: String, args: Array) -> void:
	close()
	var hud := get_parent().get_parent()
	if hud == null or not hud.has_method(method):
		return
	var call_args := args.duplicate()
	if call_args.size() == 2 and typeof(call_args[1]) == TYPE_STRING:
		call_args[1] = Callable(hud, call_args[1])
	hud.callv(method, call_args)


## 15.3.0 (NF2): czy pora wymusic nazwe fermy.
func _needs_forced_name() -> bool:
	if not auto_name or Game.state == null or Game.is_admin() or is_renaming():
		return false
	if not Game.state.farm_name.is_empty() or Game.is_new_player:
		return false
	var root := get_parent()
	for panel_name: String in ["StartPanel", "AlertPanel", "AwayReportPanel", "GameOverPanel", "Tutorial", "NewsPanel"]:
		var panel := root.get_node_or_null(panel_name) as Control
		if panel != null and panel.visible:
			for child in panel.get_children():
				if child is Control and (child as Control).visible:
					return false
	return true


func open_forced_name() -> void:
	close()
	open_rename()
	_forced_name = true
	_rename.get_parent().move_child(_rename, -1)
	get_parent().move_child(self, -1)
	mouse_filter = Control.MOUSE_FILTER_STOP
	(_rename.find_child("Cancel", true, false) as Button).hide()
	(_rename.find_child("Title", true, false) as Label).text = tr("NAME_FORCED_TITLE")
	(_rename.find_child("Hint", true, false) as Label).text = tr("NAME_FORCED_HINT")


## Heksagram tylko na fermie admina (zmiana fermy kodem tez sie liczy).
func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 60 == 0 and _needs_forced_name():
		open_forced_name()
	if _hex != null:
		var admin := Game.is_admin()
		if _hex.visible != admin:
			_hex.visible = admin
		if not admin and _admin_sheet.visible:
			close()
		# 15.3.0 (ZG1): "Zgloszenia (N)" - N nieprzeczytanych.
		if admin and _admin_sheet.visible:
			var rb := _admin_sheet.find_child("Admin_Reports", true, false) as Button
			if rb != null:
				var t := tr("ADMIN_BTN_REPORTS") + (" (%d)" % Game.reports_unread() if Game.reports_loaded else "")
				if rb.text != t:
					rb.text = t


func open_admin() -> void:
	if not Game.is_admin():
		return
	_refresh_values()
	Game.refresh_reports()
	_dim.show()
	_sheet.hide()
	_admin_sheet.show()
	mouse_filter = Control.MOUSE_FILTER_STOP


func _build_sheet() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.19, 0.12, 0.07, 0.78)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close())
	add_child(_dim)

	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_sheet.offset_left = -440
	_sheet.offset_right = 440
	_sheet.offset_top = -680
	_sheet.offset_bottom = 680
	add_child(_sheet)

	# 14.4.0 (OP1, wlasciciel 2.12): okno sie przewija; na gorze przyciski,
	# na samym dole informacje (wersja, tempo, kod, nazwa).
	var outer := VBoxContainer.new()
	outer.name = "Outer"
	outer.add_theme_constant_override("separation", 22)
	_sheet.add_child(outer)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("OPTIONS_TITLE")
	outer.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 22)
	scroll.add_child(box)
	# BZ1 (pilot kont): konto gracza - tylko gdy konta wlaczone.
	if Konta.enabled():
		var konto := Button.new()
		konto.name = "Konto"
		# 15.3.9: z nazwa zalogowanego gracza albo "Zaloguj sie".
		konto.text = tr("KONTO_BUTTON_AS") % Konta.login_name() if Konta.logged_in() \
				else tr("KONTO_BUTTON_LOGIN")
		konto.pressed.connect(func() -> void:
			close()
			KontoPanel.open(get_tree().root))
		box.add_child(konto)
	# 14.0 (NF1, wlasciciel 30.11): "Nowa ferma" na samej gorze.
	var new_farm := Button.new()
	new_farm.name = "NewFarm"
	new_farm.text = tr("OPTIONS_NEW_FARM")
	new_farm.pressed.connect(open_new_farm)
	box.add_child(new_farm)
	var rename_button := Button.new()
	rename_button.name = "Rename"
	rename_button.text = tr("OPTIONS_RENAME")
	rename_button.pressed.connect(open_rename)
	box.add_child(rename_button)
	# 14.2.0 (PN1): PIN fermy.
	_pin_button = Button.new()
	_pin_button.name = "Pin"
	_pin_button.pressed.connect(func() -> void: _hud_dialog("open_pin_settings", []))
	box.add_child(_pin_button)
	# 13.8.0 (B2a): wczytanie fermy z kodu - przeniesione z panelu kurnika.
	var load_button := Button.new()
	load_button.name = "LoadCode"
	load_button.text = tr("OPTIONS_LOAD_CODE")
	load_button.pressed.connect(open_code)
	box.add_child(load_button)
	# 13.8.0 (B2c): stale godziny dnia i nocy.
	# 13.8.1: godziny dnia sa globalne - ustawia je tylko admin.
	_hours_button = Button.new()
	_hours_button.name = "DayHours"
	_hours_button.text = tr("OPTIONS_DAY_HOURS")
	_hours_button.pressed.connect(open_hours)
	box.add_child(_hours_button)
	# 13.8.0 (B3): samouczek jeszcze raz.
	var tutorial_button := Button.new()
	tutorial_button.name = "Tutorial"
	tutorial_button.text = tr("OPTIONS_TUTORIAL")
	tutorial_button.pressed.connect(func() -> void:
		close()
		Tutorial.start_from_options())
	box.add_child(tutorial_button)
	# 14.9.0 (PG1, wlasciciel 13.12): podrecznik gracza na caly ekran.
	var handbook_button := Button.new()
	handbook_button.name = "Handbook"
	handbook_button.text = tr("OPTIONS_HANDBOOK")
	handbook_button.pressed.connect(open_handbook)
	box.add_child(handbook_button)
	# 15.3.0 (ZG1, wlasciciel 21.12): zgloszenie bledu albo pomyslu.
	var report_button := Button.new()
	report_button.name = "Report"
	report_button.text = tr("OPTIONS_REPORT")
	report_button.pressed.connect(func() -> void:
		close()
		_hud_dialog("_ask_report", []))
	box.add_child(report_button)
	# 13.7.0: suwak czy klik - osobno dla kazdego rodzaju akcji.
	var buttons_button := Button.new()
	buttons_button.name = "ButtonModes"
	buttons_button.text = tr("OPTIONS_BUTTONS")
	buttons_button.pressed.connect(open_buttons)
	box.add_child(buttons_button)
	# 14.4.0 (JZ1): zbieranie jajek - Domyslne / Pojedyncze / Ulatwione.
	_egg_button = Button.new()
	_egg_button.name = "EggMode"
	_egg_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_egg_button.pressed.connect(func() -> void:
		Game.cycle_egg_mode()
		_refresh_values())
	box.add_child(_egg_button)
	# 14.9.0 (JZ2, wlasciciel 13.12): tryb "pojedynczo" usuniety (0 ferm go
	# uzywalo) - zawsze jedno dotkniecie zbiera jajka w poblizu.
	_egg_button.visible = false
	# 13.7.0: tempo gry dla CALEJ gry - tylko ferma admina.
	_tempo_button = Button.new()
	_tempo_button.name = "Tempo"
	_tempo_button.text = tr("OPTIONS_TEMPO")
	_tempo_button.pressed.connect(open_tempo)
	box.add_child(_tempo_button)
	# 13.8.1 (wlasciciel 30.11): zmiany tempa i godzin czekaja w szkicu,
	# dopiero ten przycisk wysyla je na WSZYSTKIE fermy.
	_publish_button = Button.new()
	_publish_button.name = "PublishAll"
	_publish_button.theme_type_variation = &"BuyButton"
	_publish_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_publish_button.pressed.connect(func() -> void:
		Game.admin_publish()
		_refresh_values())
	box.add_child(_publish_button)
	# 14.1.1 (wlasciciel 1.12): zatrzymanie, blokada logowania i wylaczenie
	# gry - dzialaja OD RAZU na wszystkie fermy (z potwierdzeniem).
	for what: String in ["pauza", "blokada", "wylaczenie", "wejscie"]:
		var global := Button.new()
		global.name = "Global_" + what
		global.theme_type_variation = &"SellButton"
		global.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var key := what
		global.pressed.connect(func() -> void: _ask_global(key))
		box.add_child(global)
		_global_buttons[what] = global
	# Informacje - najmniej wazne, na samym dole.
	_code = _row(box, "OPTIONS_FARM_CODE")
	_name = _row(box, "OPTIONS_FARM_NAME")
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_version = _row(box, "OPTIONS_VERSION")
	# 14.0 (T2): aktualne tempo gry - dla kazdego, tylko do odczytu.
	_tempo_now = _row(box, "OPTIONS_TEMPO_NOW")
	_tempo_groups = Label.new()
	_tempo_groups.name = "TempoGroups"
	_tempo_groups.theme_type_variation = &"NoteLabel"
	_tempo_groups.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_tempo_groups)
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = tr("OPTIONS_NOTES")
	box.add_child(note)
	# 15.3.9 (wlasciciel 30.12): "Wyloguj" na samym dole Opcji.
	if Konta.enabled() and Konta.logged_in():
		var logout := Button.new()
		logout.name = "Logout"
		logout.theme_type_variation = &"CullButton"
		logout.text = tr("KONTO_LOGOUT_AS") % Konta.login_name()
		logout.pressed.connect(func() -> void:
			close()
			Game.log_out_player())
		box.add_child(logout)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.theme_type_variation = &"PrimaryButton"
	close_button.text = tr("OPTIONS_CLOSE")
	close_button.pressed.connect(close)
	outer.add_child(close_button)


func _row(box: VBoxContainer, key: String) -> Label:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = tr(key)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value := Label.new()
	value.theme_type_variation = &"CounterLabel"
	value.name = key
	row.add_child(label)
	row.add_child(value)
	box.add_child(row)
	return value


## 13.6.0 (wlasciciel 29.11): okienko "Nazwij ferme" - pole tekstowe i OK.
func _build_rename() -> void:
	_rename = PanelContainer.new()
	_rename.name = "RenameSheet"
	_rename.theme_type_variation = &"SheetPanel"
	_rename.set_anchors_preset(Control.PRESET_CENTER)
	_rename.offset_left = -420
	_rename.offset_right = 420
	_rename.offset_top = -300
	_rename.offset_bottom = 300
	add_child(_rename)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	_rename.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("RENAME_TITLE")
	title.name = "Title"
	box.add_child(title)
	var hint := Label.new()
	hint.name = "Hint"
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("RENAME_HINT")
	box.add_child(hint)
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = FarmState.FARM_NAME_MAX
	TextPrompt.attach(_name_edit, tr("OPTIONS_RENAME"))
	_name_edit.placeholder_text = tr("FARM_NO_NAME")
	_name_edit.custom_minimum_size = Vector2(0, 96)
	_name_edit.add_theme_font_size_override("font_size", 36)
	_name_edit.text_submitted.connect(func(_t: String) -> void: confirm_rename())
	box.add_child(_name_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("ADMIN_CANCEL")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func() -> void: _rename.hide())
	row.add_child(cancel)
	var ok := Button.new()
	ok.name = "Ok"
	ok.theme_type_variation = &"PrimaryButton"
	ok.text = tr("RENAME_OK")
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(confirm_rename)
	row.add_child(ok)
	_rename.hide()


## 13.8.0 (B2a): okienko "Wczytaj ferme z kodu" - wlasna klawiatura (systemowa
## na telefonie nie wpuszczala cyfr), przycisk wczytania i sprawdzenie serwera.
func _build_code_sheet() -> void:
	_code_sheet = PanelContainer.new()
	_code_sheet.name = "CodeSheet"
	_code_sheet.theme_type_variation = &"SheetPanel"
	_code_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_code_sheet.offset_left = -440
	_code_sheet.offset_right = 440
	_code_sheet.offset_top = -620
	_code_sheet.offset_bottom = 620
	add_child(_code_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_code_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("OPTIONS_LOAD_CODE")
	box.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("PANEL_CODE_HINT") if Cloud.is_enabled() else tr("PANEL_CLOUD_OFF")
	box.add_child(hint)
	var keypad := CodeKeypad.new()
	keypad.name = "Keypad"
	box.add_child(keypad)
	var button := Button.new()
	button.name = "Load"
	button.theme_type_variation = &"BuyButton"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text = tr("PANEL_CODE_LOAD")
	box.add_child(button)
	var check := Button.new()
	check.name = "ServerCheck"
	check.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	check.text = tr("PANEL_SERVER_CHECK")
	box.add_child(check)
	var status := Label.new()
	status.name = "Status"
	status.theme_type_variation = &"NoteLabel"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.visible = false
	box.add_child(status)
	var back := Button.new()
	back.name = "Back"
	back.text = tr("ADMIN_CANCEL")
	back.pressed.connect(func() -> void: _code_sheet.hide())
	box.add_child(back)
	var say := func(text: String) -> void:
		if not is_instance_valid(status):
			return
		status.text = text
		status.visible = not text.is_empty()
	Events.notice.connect(func(text: String) -> void:
		if is_instance_valid(status) and _code_sheet.visible:
			say.call(text))
	button.pressed.connect(func() -> void:
		say.call(tr("START_LOADING"))
		if Game.restore_from_code(keypad.code()):
			keypad.clear())
	check.pressed.connect(func() -> void:
		say.call(tr("START_LOADING"))
		Cloud.pull())
	Cloud.pulled.connect(func(_payload: Dictionary, _ok: bool, _who: String) -> void:
		if _code_sheet.visible:
			say.call(Cloud.describe_last()))
	keypad.submitted.connect(func(_code: String) -> void: button.emit_signal("pressed"))
	_code_sheet.hide()


## 13.8.0 (B2c): "Stale godziny dnia i nocy" - przelacznik slonce / stale
## godziny i godziny wschodu i zachodu (pelne godziny, czas polski).
func _build_hours_sheet() -> void:
	_hours_sheet = PanelContainer.new()
	_hours_sheet.name = "HoursSheet"
	_hours_sheet.theme_type_variation = &"SheetPanel"
	_hours_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_hours_sheet.offset_left = -440
	_hours_sheet.offset_right = 440
	_hours_sheet.offset_top = -420
	_hours_sheet.offset_bottom = 420
	add_child(_hours_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	_hours_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("OPTIONS_DAY_HOURS")
	box.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("HOURS_HINT")
	box.add_child(hint)
	_hours_mode = Button.new()
	_hours_mode.name = "Mode"
	_hours_mode.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hours_mode.pressed.connect(func() -> void:
		var h := Game.admin_draft_hours()
		Game.admin_set_hours(not bool(h["stale"]), int(h["od"]), int(h["do"]))
		_refresh_hours())
	box.add_child(_hours_mode)
	_hours_start = _hours_row(box, "HOURS_START", func(delta: int) -> void:
		var h := Game.admin_draft_hours()
		Game.admin_set_hours(bool(h["stale"]), int(h["od"]) + delta, int(h["do"])))
	_hours_end = _hours_row(box, "HOURS_END", func(delta: int) -> void:
		var h := Game.admin_draft_hours()
		Game.admin_set_hours(bool(h["stale"]), int(h["od"]), int(h["do"]) + delta))
	var back := Button.new()
	back.name = "Back"
	back.theme_type_variation = &"PrimaryButton"
	back.text = tr("OPTIONS_CLOSE")
	back.pressed.connect(func() -> void:
		_hours_sheet.hide()
		_refresh_values())
	box.add_child(back)
	_hours_sheet.hide()


func _hours_row(box: VBoxContainer, key: String, change: Callable) -> Label:
	var row := HBoxContainer.new()
	row.name = "Row_" + key
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var label := Label.new()
	label.text = tr(key)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var minus := Button.new()
	minus.name = "Minus"
	minus.text = "−"
	minus.custom_minimum_size = Vector2(100, 76)
	minus.pressed.connect(func() -> void:
		change.call(-1)
		_refresh_hours())
	row.add_child(minus)
	var value := Label.new()
	value.name = "Value"
	value.theme_type_variation = &"CounterLabel"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.custom_minimum_size = Vector2(110, 0)
	row.add_child(value)
	var plus := Button.new()
	plus.name = "Plus"
	plus.text = "+"
	plus.custom_minimum_size = Vector2(100, 76)
	plus.pressed.connect(func() -> void:
		change.call(1)
		_refresh_hours())
	row.add_child(plus)
	return value


func _refresh_hours() -> void:
	if _hours_sheet == null:
		return
	var h := Game.admin_draft_hours()
	_hours_mode.text = tr("HOURS_FIXED") if bool(h["stale"]) else tr("HOURS_SUN")
	_hours_start.text = "%d:00" % int(h["od"])
	_hours_end.text = "%d:00" % int(h["do"])
	# 14.2.0 (GS1): wedlug slonca godziny sa wyszarzone i zablokowane.
	var fixed := bool(h["stale"])
	for value: Label in [_hours_start, _hours_end]:
		var row := value.get_parent()
		row.modulate = Color(1, 1, 1, 1.0 if fixed else 0.4)
		for name: String in ["Minus", "Plus"]:
			(row.get_node(name) as Button).disabled = not fixed


const HANDBOOK_PATH := "res://PODRECZNIK_GRACZA.txt"
const HANDBOOK_FONT := "res://assets/fonts/DejaVuSansMono.ttf"


## 14.9.0 (PG1): tekst podrecznika (PODRECZNIK_GRACZA.txt, generowany przez
## tools/gen_podrecznik.py, eksportowany przez include_filter).
static func handbook_text() -> String:
	var f := FileAccess.open(HANDBOOK_PATH, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


## 14.9.0 (PG1): podrecznik gracza na caly ekran - przewijany, X / Zamknij.
func open_handbook() -> void:
	if _handbook_sheet == null:
		_build_handbook_sheet()
	# Okno Opcji (i jego X) chowa sie pod spodem - wraca po Zamknij.
	_sheet.hide()
	_handbook_sheet.show()


func _build_handbook_sheet() -> void:
	_handbook_sheet = PanelContainer.new()
	_handbook_sheet.name = "HandbookSheet"
	_handbook_sheet.theme_type_variation = &"SheetPanel"
	_handbook_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_handbook_sheet.offset_left = 16
	_handbook_sheet.offset_right = -16
	_handbook_sheet.offset_top = 16
	_handbook_sheet.offset_bottom = -16
	add_child(_handbook_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_handbook_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("HANDBOOK_TITLE")
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "HandbookScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(scroll)
	var text := Label.new()
	text.name = "Text"
	text.text = handbook_text()
	if text.text.is_empty():
		text.text = tr("HANDBOOK_MISSING")
	var font := load(HANDBOOK_FONT) as Font
	if font != null:
		text.add_theme_font_override("font", font)
	# 78 znakow w wierszu musi sie zmiescic na szerokosc ekranu.
	text.add_theme_font_size_override("font_size", 18)
	text.add_theme_constant_override("line_spacing", 6)
	text.add_theme_color_override("font_color", Color(0.16, 0.12, 0.08))
	scroll.add_child(text)
	var back := Button.new()
	back.name = "Close"
	back.theme_type_variation = &"PrimaryButton"
	back.text = tr("OPTIONS_CLOSE")
	back.pressed.connect(func() -> void:
		_handbook_sheet.hide()
		_sheet.show())
	box.add_child(back)
	_handbook_sheet.hide()


func open_hours() -> void:
	if _hours_sheet == null:
		_build_hours_sheet()
	_refresh_hours()
	_hours_sheet.show()


## 14.0 (NF1): okienko "Nowa ferma" - pytanie Tak / Anuluj, przypomnienie
## obecnego kodu i (opcjonalnie) wlasny kod nowej fermy.
func _build_new_farm_sheet() -> void:
	_new_farm_sheet = PanelContainer.new()
	_new_farm_sheet.name = "NewFarmSheet"
	_new_farm_sheet.theme_type_variation = &"SheetPanel"
	_new_farm_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_new_farm_sheet.offset_left = -440
	_new_farm_sheet.offset_right = 440
	# Wyzej niz srodek - na fermie admina dol ekranu zajmuja przyciski admina.
	_new_farm_sheet.offset_top = -880
	_new_farm_sheet.offset_bottom = 480
	add_child(_new_farm_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_new_farm_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("NEWFARM_TITLE")
	box.add_child(title)
	var ask := Label.new()
	ask.name = "Ask"
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(ask)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("NEWFARM_CODE_HINT")
	box.add_child(hint)
	var keypad := CodeKeypad.new()
	keypad.name = "Keypad"
	box.add_child(keypad)
	var status := Label.new()
	status.name = "Status"
	status.theme_type_variation = &"NoteLabel"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var yes := Button.new()
	yes.name = "Yes"
	yes.theme_type_variation = &"BuyButton"
	yes.text = tr("DIALOG_YES")
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(yes)
	var no := Button.new()
	no.name = "No"
	no.text = tr("DIALOG_CANCEL")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func() -> void: _new_farm_sheet.hide())
	row.add_child(no)
	yes.pressed.connect(func() -> void:
		status.text = tr("START_LOADING")
		Game.request_new_farm(keypad.code()))
	Game.new_farm_result.connect(func(ok: bool, text: String) -> void:
		if not is_instance_valid(status) or not _new_farm_sheet.visible:
			return
		status.text = text
		if ok:
			keypad.clear()
			_new_farm_sheet.hide()
			close())
	_new_farm_sheet.hide()


func open_new_farm() -> void:
	if _new_farm_sheet == null:
		_build_new_farm_sheet()
	(_new_farm_sheet.find_child("Ask", true, false) as Label).text = tr("NEWFARM_ASK") % Cloud.player_id
	(_new_farm_sheet.find_child("Status", true, false) as Label).text = ""
	_new_farm_sheet.show()


## Potwierdzenie przycisku globalnego (Tak / Anuluj).
func _ask_global(what: String) -> void:
	var on := not bool(Game.admin_global_state()[what])
	var old := get_node_or_null("GlobalAsk")
	if old != null:
		old.queue_free()
	var ask := PanelContainer.new()
	ask.name = "GlobalAsk"
	ask.theme_type_variation = &"SheetPanel"
	ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask.grow_vertical = Control.GROW_DIRECTION_BOTH
	ask.custom_minimum_size = Vector2(800, 0)
	add_child(ask)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	ask.add_child(box)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text = tr("GLOBAL_%s_ASK_%s" % [what.to_upper(), "ON" if on else "OFF"])
	box.add_child(text)
	var yes := Button.new()
	yes.name = "Yes"
	yes.theme_type_variation = &"SellButton"
	yes.text = tr("DIALOG_YES")
	yes.custom_minimum_size = Vector2(0, 96)
	yes.pressed.connect(func() -> void:
		Game.admin_set_global(what, on)
		ask.queue_free()
		_refresh_values())
	box.add_child(yes)
	var no := Button.new()
	no.name = "Cancel"
	no.text = tr("DIALOG_CANCEL")
	no.custom_minimum_size = Vector2(0, 96)
	no.pressed.connect(ask.queue_free)
	box.add_child(no)


func open_code() -> void:
	if _code_sheet == null:
		_build_code_sheet()
	_code_sheet.show()


func open_buttons() -> void:
	if _buttons_sheet == null:
		_buttons_sheet = ButtonsSheet.new()
		add_child(_buttons_sheet)
	_buttons_sheet.refresh()
	_buttons_sheet.show()


func open_tempo() -> void:
	if not Game.is_admin():
		return
	if _tempo_sheet == null:
		_tempo_sheet = TempoSheet.new()
		add_child(_tempo_sheet)
	_tempo_sheet.open()


func open_rename() -> void:
	if _rename == null:
		_build_rename()
	_name_edit.text = Game.state.farm_name if Game.state != null else ""
	_forced_name = false
	(_rename.find_child("Cancel", true, false) as Button).show()
	(_rename.find_child("Title", true, false) as Label).text = tr("RENAME_TITLE")
	(_rename.find_child("Hint", true, false) as Label).text = tr("RENAME_HINT")
	_rename.show()
	_name_edit.grab_focus()


func confirm_rename() -> void:
	if _rename == null:
		return
	# 15.3.0 (NF1/NF2): nazwa obowiazkowa - pustej nie przyjmujemy.
	if FarmState.clean_farm_name(_name_edit.text).is_empty():
		Events.notice.emit(tr("HINT_NAME_REQUIRED"))
		return
	Game.request_farm_name(_name_edit.text, func(named: bool) -> void:
		if not named:
			return
		_forced_name = false
		if not _sheet.visible and (_admin_sheet == null or not _admin_sheet.visible):
			mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rename.hide()
		_refresh_values()
		if Game.state.farm_name.is_empty():
			Events.notice.emit(tr("HINT_FARM_UNNAMED"))
		else:
			Events.notice.emit(tr("HINT_FARM_RENAMED") % Game.state.farm_name))


func is_renaming() -> bool:
	return _rename != null and _rename.visible


func _refresh_values() -> void:
	_hex.visible = Game.is_admin()
	_pin_button.text = tr("OPTIONS_PIN_CHANGE") if Game.has_pin() else tr("OPTIONS_PIN_SET")
	_tempo_button.visible = Game.is_admin()
	_hours_button.visible = Game.is_admin()
	_publish_button.visible = Game.is_admin()
	var st := Game.admin_global_state()
	for what: String in _global_buttons:
		var button: Button = _global_buttons[what]
		button.visible = Game.is_admin()
		# 14.5.0 (wlasciciel 3.12): jeden przycisk "Przerwa techniczna"
		# (blokada = logowanie zablokowane + czas stoi). Osobna pauza tylko
		# wtedy, gdy jest wlaczona - zeby dalo sie ja zdjac.
		if what == "pauza":
			button.visible = Game.is_admin() and bool(st[what])
		button.text = tr("GLOBAL_%s_%s" % [what.to_upper(), "OFF" if bool(st[what]) else "ON"])
	_publish_button.text = tr("OPTIONS_PUBLISH_PENDING") if Game.admin_has_draft() else tr("OPTIONS_PUBLISH")
	for key: String in _switch_buttons:
		(_switch_buttons[key] as Button).text = tr("GLOBAL_SWITCH_%s_%s" % [key.to_upper(), "OFF" if Czas.switch_on(key) else "ON"])
	if _egg_button != null and Game.state != null:
		var mode := Game.state.egg_mode
		var now_text := tr("EGG_MODE_SINGLE" if Game.egg_manual() else "EGG_MODE_EASY")
		var key := "EGG_MODE_BTN_DEFAULT" if mode.is_empty() else ("EGG_MODE_BTN_SINGLE" if mode == "single" else "EGG_MODE_BTN_EASY")
		_egg_button.text = tr(key) % now_text
	_version.text = GameData.VERSION
	_refresh_tempo()
	_code.text = Cloud.player_id
	_name.text = Game.farm_label(Game.state.farm_name if Game.state != null else "")


## 14.0 (T2): "Tempo gry: x48" - czas w grze plynie tyle razy szybciej niz
## w naturze. Grupy z innym tempem (admin) wypisane pod spodem.
func _refresh_tempo() -> void:
	var now := Czas.current()
	var game := float(now["tempo_gry"])
	_tempo_now.text = "×%s" % _fmt_tempo(game)
	# 14.2.0 (TG1): kazda grupa w czasie zegara (np. "leghorn znosi jajo co 5 min").
	var lines: Array[String] = []
	for group: String in Czas.GROUPS:
		var nature := TempoSheet.reference_nature(group)
		if nature <= 0.0:
			continue
		lines.append("%s %s" % [tr("TEMPO_REF_" + group.to_upper()),
				NumberFormat.duration(nature / maxf(0.000001, Czas.factor(group)))])
	_tempo_groups.text = "\n".join(lines)
	_tempo_groups.visible = not lines.is_empty()


static func _fmt_tempo(value: float) -> String:
	if is_equal_approx(value, round(value)):
		return str(int(round(value)))
	return String.num(value, 2).replace(".", ",")


func open() -> void:
	_refresh_values()
	_dim.show()
	_sheet.show()
	mouse_filter = Control.MOUSE_FILTER_STOP


func close() -> void:
	_dim.hide()
	_sheet.hide()
	if _admin_sheet != null:
		_admin_sheet.hide()
	if _rename != null and not _forced_name:
		_rename.hide()
	if _buttons_sheet != null:
		_buttons_sheet.hide()
	if _tempo_sheet != null:
		_tempo_sheet.hide()
	if _code_sheet != null:
		_code_sheet.hide()
	if _new_farm_sheet != null:
		_new_farm_sheet.hide()
	if _hours_sheet != null:
		_hours_sheet.hide()
	if _handbook_sheet != null:
		_handbook_sheet.hide()
	mouse_filter = Control.MOUSE_FILTER_STOP if _forced_name else Control.MOUSE_FILTER_IGNORE


func is_open() -> bool:
	return _sheet.visible or (_admin_sheet != null and _admin_sheet.visible)


func is_admin_open() -> bool:
	return _admin_sheet != null and _admin_sheet.visible


## 14.1.2: zloty heksagram (dwa trojkaty) - znak panelu admina.
class HexagramIcon extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.34
		var gold := Color("#E0A82E")
		var line := Color("#7A5410")
		for flip: float in [1.0, -1.0]:
			var pts := PackedVector2Array()
			for i in 3:
				var a := -PI / 2.0 + i * TAU / 3.0
				pts.append(c + Vector2(cos(a), sin(a) * flip) * r)
			draw_colored_polygon(pts, gold)
		for flip: float in [1.0, -1.0]:
			var pts := PackedVector2Array()
			for i in 4:
				var a := -PI / 2.0 + i * TAU / 3.0
				pts.append(c + Vector2(cos(a), sin(a) * flip) * r)
			draw_polyline(pts, line, maxf(2.0, r * 0.08), true)


## Zebatka rysowana wielokatem (w czcionce gry nie ma znaku zebatki).
class GearIcon extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var c := size / 2.0
		var outer := minf(size.x, size.y) / 2.0
		var inner := outer * 0.74
		var pts := PackedVector2Array()
		var teeth := 8
		for i in teeth * 4:
			var a := TAU * float(i) / float(teeth * 4) - PI / 2.0
			var r := outer if (i % 4 == 1 or i % 4 == 2) else inner
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color("#8A6A55"))
		draw_circle(c, outer * 0.32, Color(1.0, 0.98, 0.92))
