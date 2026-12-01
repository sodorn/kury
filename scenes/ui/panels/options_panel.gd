class_name OptionsPanel
extends Control
## 13.1.0 (wlasciciel 29.11): zebatka w prawym gornym rogu (pod licznikami)
## i okienko opcji: wersja, kod i nazwa fermy, suwak/klik (13.7.0), tempo
## gry dla admina (13.7.0).

var _gear: Button
var _dim: ColorRect
var _sheet: PanelContainer
var _version: Label
var _code: Label
var _name: Label
var _rename: PanelContainer
var _name_edit: LineEdit
var _buttons_sheet: ButtonsSheet
var _tempo_sheet: TempoSheet
var _tempo_button: Button
var _hours_button: Button
var _publish_button: Button
var _global_buttons := {}
var _code_sheet: PanelContainer
var _tempo_now: Label
var _tempo_groups: Label
var _new_farm_sheet: PanelContainer
var _hours_sheet: PanelContainer
var _hours_mode: Button
var _hours_start: Label
var _hours_end: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_gear()
	_build_sheet()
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

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("OPTIONS_TITLE")
	box.add_child(title)
	# 14.0 (NF1, wlasciciel 30.11): "Nowa ferma" na samej gorze.
	var new_farm := Button.new()
	new_farm.name = "NewFarm"
	new_farm.text = tr("OPTIONS_NEW_FARM")
	new_farm.pressed.connect(open_new_farm)
	box.add_child(new_farm)
	_version = _row(box, "OPTIONS_VERSION")
	# 14.0 (T2): aktualne tempo gry - dla kazdego, tylko do odczytu.
	_tempo_now = _row(box, "OPTIONS_TEMPO_NOW")
	_tempo_groups = Label.new()
	_tempo_groups.name = "TempoGroups"
	_tempo_groups.theme_type_variation = &"NoteLabel"
	_tempo_groups.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_tempo_groups)
	_code = _row(box, "OPTIONS_FARM_CODE")
	_name = _row(box, "OPTIONS_FARM_NAME")
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rename_button := Button.new()
	rename_button.name = "Rename"
	rename_button.text = tr("OPTIONS_RENAME")
	rename_button.pressed.connect(open_rename)
	box.add_child(rename_button)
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
	# 13.7.0: suwak czy klik - osobno dla kazdego rodzaju akcji.
	var buttons_button := Button.new()
	buttons_button.name = "ButtonModes"
	buttons_button.text = tr("OPTIONS_BUTTONS")
	buttons_button.pressed.connect(open_buttons)
	box.add_child(buttons_button)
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
	for what: String in ["pauza", "blokada", "wylaczenie"]:
		var global := Button.new()
		global.name = "Global_" + what
		global.theme_type_variation = &"SellButton"
		global.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var key := what
		global.pressed.connect(func() -> void: _ask_global(key))
		box.add_child(global)
		_global_buttons[what] = global
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = tr("OPTIONS_NOTES")
	box.add_child(note)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.theme_type_variation = &"PrimaryButton"
	close_button.text = tr("OPTIONS_CLOSE")
	close_button.pressed.connect(close)
	box.add_child(close_button)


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
	box.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("RENAME_HINT")
	box.add_child(hint)
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = FarmState.FARM_NAME_MAX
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
	_rename.show()
	_name_edit.grab_focus()


func confirm_rename() -> void:
	if _rename == null:
		return
	Game.set_farm_name(_name_edit.text)
	_rename.hide()
	_refresh_values()
	if Game.state.farm_name.is_empty():
		Events.notice.emit(tr("HINT_FARM_UNNAMED"))
	else:
		Events.notice.emit(tr("HINT_FARM_RENAMED") % Game.state.farm_name)


func is_renaming() -> bool:
	return _rename != null and _rename.visible


func _refresh_values() -> void:
	_tempo_button.visible = Game.is_admin()
	_hours_button.visible = Game.is_admin()
	_publish_button.visible = Game.is_admin()
	var st := Game.admin_global_state()
	for what: String in _global_buttons:
		var button: Button = _global_buttons[what]
		button.visible = Game.is_admin()
		button.text = tr("GLOBAL_%s_%s" % [what.to_upper(), "OFF" if bool(st[what]) else "ON"])
	_publish_button.text = tr("OPTIONS_PUBLISH_PENDING") if Game.admin_has_draft() else tr("OPTIONS_PUBLISH")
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
	var lines: Array[String] = []
	for group: String in Czas.GROUPS:
		var factor := float((now["tempo"] as Dictionary).get(group, 1.0))
		if not is_equal_approx(factor, 1.0):
			lines.append("%s: ×%s" % [tr("TEMPO_GROUP_" + group.to_upper()), _fmt_tempo(game * factor)])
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
	if _rename != null:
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
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_open() -> bool:
	return _sheet.visible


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
