class_name ButtonsSheet
extends PanelContainer
## 13.7.0 (wlasciciel 29.11): Opcje -> "Przyciski: suwak czy klik". Dla
## kazdego rodzaju akcji (Game.BUTTON_KINDS) gracz wybiera suwak (trzeba
## przesunac - trudniej o pomylke) albo zwykly przycisk (jedno klikniecie).
## Wybor zapisuje sie w fermie, osobno dla kazdej fermy.

var _toggles := {}


func _ready() -> void:
	name = "ButtonsSheet"
	theme_type_variation = &"SheetPanel"
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -460
	offset_right = 460
	offset_top = -620
	offset_bottom = 620
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("BUTTONS_TITLE")
	box.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("BUTTONS_HINT")
	box.add_child(hint)
	for kind: String in Game.BUTTON_KINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var label := Label.new()
		label.text = tr("BUTTON_KIND_" + kind.to_upper())
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var toggle := Button.new()
		toggle.name = "Kind_" + kind
		toggle.custom_minimum_size = Vector2(230, 80)
		toggle.pressed.connect(func() -> void:
			Game.set_slider(kind, not Game.use_slider(kind))
			refresh())
		row.add_child(toggle)
		_toggles[kind] = toggle
	var close := Button.new()
	close.name = "Close"
	close.theme_type_variation = &"PrimaryButton"
	close.text = tr("BUTTONS_CLOSE")
	close.pressed.connect(hide)
	box.add_child(close)
	refresh()


func refresh() -> void:
	for kind: String in _toggles:
		var toggle: Button = _toggles[kind]
		toggle.text = tr("BUTTONS_SLIDER") if Game.use_slider(kind) else tr("BUTTONS_CLICK")
