class_name OptionsPanel
extends Control
## 13.1.0 (wlasciciel 29.11): zebatka w prawym gornym rogu (pod licznikami)
## i okienko opcji. Na razie: wersja gry i kod fermy. Dalsze opcje (suwak /
## klik, motyw nocny, stale godziny) - ZADANIA etap B.

var _gear: Button
var _dim: ColorRect
var _sheet: PanelContainer
var _version: Label
var _code: Label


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
	_sheet.offset_top = -330
	_sheet.offset_bottom = 330
	add_child(_sheet)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("OPTIONS_TITLE")
	box.add_child(title)
	_version = _row(box, "OPTIONS_VERSION")
	_code = _row(box, "OPTIONS_FARM_CODE")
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


func open() -> void:
	_version.text = GameData.VERSION
	_code.text = Cloud.player_id
	_dim.show()
	_sheet.show()
	mouse_filter = Control.MOUSE_FILTER_STOP


func close() -> void:
	_dim.hide()
	_sheet.hide()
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
