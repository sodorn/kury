class_name TempoSheet
extends PanelContainer
## 13.7.0 (wlasciciel 29.11): ferma admina (000000), Opcje -> "Tempo gry".
## Tempo glowne i tempo kazdej grupy (Czas.GROUPS). "Zapisz dla wszystkich"
## zmienia czas na WSZYSTKICH fermach (wiersz "ustawienia_gry" w bazie).
## Do zapisu zmiany sa tylko w tym okienku.

var _pending := {}
var _values := {}
var _example: Label


func _ready() -> void:
	name = "TempoSheet"
	theme_type_variation = &"SheetPanel"
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -480
	offset_right = 480
	offset_top = -760
	offset_bottom = 760
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("TEMPO_TITLE")
	box.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("TEMPO_HINT")
	box.add_child(hint)
	_add_row(box, "tempo_gry", tr("TEMPO_GLOBAL"))
	for group: String in Czas.GROUPS:
		_add_row(box, group, tr("TEMPO_GROUP_" + group.to_upper()))
	_example = Label.new()
	_example.name = "Example"
	_example.theme_type_variation = &"NoteLabel"
	_example.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_example)
	var save := Button.new()
	save.name = "Save"
	save.theme_type_variation = &"PrimaryButton"
	save.text = tr("TEMPO_SAVE")
	save.pressed.connect(func() -> void:
		Game.admin_set_tempo(pending_settings())
		hide())
	box.add_child(save)
	var reset := Button.new()
	reset.name = "Reset"
	reset.text = tr("TEMPO_RESET") % _fmt(float(Czas.file_settings()["tempo_gry"]))
	reset.pressed.connect(func() -> void:
		Game.admin_reset_tempo()
		hide())
	box.add_child(reset)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("ADMIN_CANCEL")
	cancel.pressed.connect(hide)
	box.add_child(cancel)


## Otwiera z obecnymi ustawieniami gry.
func open() -> void:
	var now := Czas.current()
	_pending = {"tempo_gry": float(now["tempo_gry"])}
	for group: String in Czas.GROUPS:
		_pending[group] = float((now["tempo"] as Dictionary)[group])
	_refresh()
	show()


func pending_settings() -> Dictionary:
	var tempo := {}
	for group: String in Czas.GROUPS:
		tempo[group] = float(_pending.get(group, 1.0))
	return {"tempo_gry": float(_pending.get("tempo_gry", 1.0)), "tempo": tempo}


## Mnozy tempo `key` (test i przyciski).
func scale_value(key: String, factor: float) -> void:
	var value := float(_pending.get(key, 1.0)) * factor
	if absf(value - 1.0) < 0.02:
		value = 1.0
	_pending[key] = clampf(value, Czas.TEMPO_MIN, Czas.TEMPO_MAX)
	_refresh()


func _add_row(box: VBoxContainer, key: String, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var row := HBoxContainer.new()
	row.name = "Row_" + key
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for pair: Array in [["÷2", 0.5], ["−", 0.8], ["+", 1.25], ["×2", 2.0]]:
		var button := Button.new()
		button.text = pair[0]
		button.custom_minimum_size = Vector2(120, 76)
		var factor: float = pair[1]
		button.pressed.connect(func() -> void: scale_value(key, factor))
		row.add_child(button)
		if pair[0] == "−":
			var value := Label.new()
			value.name = "Value"
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.custom_minimum_size = Vector2(180, 0)
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(value)
			_values[key] = value


func _refresh() -> void:
	for key: String in _values:
		var value: Label = _values[key]
		value.text = ("×%s" if key == "tempo_gry" else "×%s") % _fmt(float(_pending.get(key, 1.0)))
	var s := pending_settings()
	var g := float(s["tempo_gry"])
	var t: Dictionary = s["tempo"]
	var real := func(group: String, nature: float) -> String:
		return NumberFormat.duration(nature / maxf(0.000001, g * float(t[group])))
	_example.text = tr("TEMPO_EXAMPLE") % [
		real.call("jaja", float(GameData.breed("leghorn").get("egg_seconds", 0.0))),
		real.call("inkubacja", float(GameData.breed("leghorn").get("incubate_seconds", 0.0))),
		real.call("dorastanie", float(GameData.breed("leghorn").get("grow_seconds", 0.0))),
		real.call("lis", float(GameData.balance().get("fox", {}).get("roll_seconds", 0.0))),
		real.call("budowy", float(GameData.balance()["buildings"]["coop"]["upgrades"][0].get("build_seconds", 0.0))),
	]


static func _fmt(value: float) -> String:
	if value >= 10.0 or absf(value - round(value)) < 0.01:
		return str(int(round(value)))
	return ("%.2f" % value).rstrip("0").rstrip(".").replace(".", ",")
