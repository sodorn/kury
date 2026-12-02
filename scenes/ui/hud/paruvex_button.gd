class_name ParuvexButton
extends Button
## 14.2.0 (A13, wlasciciel 30.11): "PARUVEX SP. Z O.O." - okragly przycisk
## z furgonetka i wielka parowka obok lopaty. Widac go, gdy na wybiegu leza
## zwloki albo gdy Janusz jest w drodze. Dotkniecie -> "Zadzwonic do
## Janusza...?" Tak / Anuluj -> przyjazd za 1-5 min zegara (14.4.0, PV2).

var _label: Label


func _ready() -> void:
	name = "Paruvex"
	text = ""
	tooltip_text = tr("HUD_PARUVEX")
	# 14.4.0 (IK1, wlasciciel 2.12): w lewym dolnym rogu wybiegu, za plotem.
	# Kotwica w srodku ekranu w pionie - swiat farmy jest wysrodkowany
	# (farm.gd _center_world), wiec ikona trzyma sie wybiegu na kazdym
	# telefonie. Wybieg: balance.json run.area, swiat 2400 px wysokosci.
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 258
	offset_right = 370
	offset_top = 190
	offset_bottom = 302
	var round_box := StyleBoxFlat.new()
	round_box.bg_color = Color("#F4E9D8")
	round_box.set_corner_radius_all(56)
	round_box.set_border_width_all(5)
	round_box.border_color = Color("#8A3B2A")
	round_box.shadow_color = Color(0.3, 0.2, 0.1, 0.35)
	round_box.shadow_size = 6
	for state_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state_name, round_box)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pressed.connect(_on_pressed)
	var icon := VanIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	_label = Label.new()
	_label.name = "OnWay"
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.offset_top = 4
	_label.offset_bottom = 40
	_label.offset_left = -80
	_label.offset_right = 80
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	_label.add_theme_color_override("font_outline_color", Color("#4A2E14"))
	_label.add_theme_constant_override("outline_size", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	Events.resources_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 30 == 0:
		_refresh()


func _refresh() -> void:
	if Game.state == null:
		visible = false
		return
	var on_way := Game.state.paruvex_eta > 0.0
	visible = on_way or not Game.state.corpses.is_empty()
	modulate.a = 0.6 if on_way else 1.0
	_label.visible = on_way
	if on_way:
		_label.text = NumberFormat.clock(Game.paruvex_left())


func _on_pressed() -> void:
	if Game.state != null and Game.state.paruvex_eta > 0.0:
		Events.notice.emit(tr("HINT_PARUVEX_ON_WAY") % NumberFormat.duration(Game.paruvex_left()))
		return
	var hud := get_parent().get_parent()
	if hud != null and hud.has_method("_confirm"):
		hud.call("_confirm", tr("PARUVEX_ASK"), func() -> void:
			Game.call_paruvex()
			_refresh())


## Biala furgonetka z wielka parowka na boku - rysowana kodem.
class VanIcon extends Control:
	func _draw() -> void:
		var k := minf(size.x, size.y) / 112.0
		var o := size / 2.0 + Vector2(0, 4) * k
		ParuvexButton.draw_van(self, o, k)


## Rysuje furgonetke (srodek `o`, skala `k`; 112 px = cala ikona). Uzywa
## tez furgonetka na fermie.
static func draw_van(canvas: CanvasItem, o: Vector2, k: float) -> void:
	var line := Color("#2E1C0C")
	var body := Color("#FFFFFF")
	var glass := Color("#9CCBE8")
	# Skrzynia i kabina.
	var box := Rect2(o + Vector2(-44, -24) * k, Vector2(62, 36) * k)
	var cab := PackedVector2Array([o + Vector2(18, -12) * k, o + Vector2(34, -12) * k,
			o + Vector2(44, 0) * k, o + Vector2(44, 12) * k, o + Vector2(18, 12) * k])
	canvas.draw_rect(box, body)
	canvas.draw_colored_polygon(cab, body)
	canvas.draw_rect(box, line, false, 3.0 * k)
	var cab_line := cab.duplicate()
	cab_line.append(cab[0])
	canvas.draw_polyline(cab_line, line, 3.0 * k, true)
	canvas.draw_colored_polygon(PackedVector2Array([o + Vector2(22, -9) * k, o + Vector2(32, -9) * k,
			o + Vector2(40, 0) * k, o + Vector2(22, 0) * k]), glass)
	# Wielka parowka na boku.
	var sausage := Color("#C9694F")
	canvas.draw_line(o + Vector2(-34, -6) * k, o + Vector2(8, -6) * k, line, 16.0 * k, true)
	canvas.draw_line(o + Vector2(-34, -6) * k, o + Vector2(8, -6) * k, sausage, 11.0 * k, true)
	canvas.draw_circle(o + Vector2(-34, -6) * k, 5.5 * k, sausage)
	canvas.draw_circle(o + Vector2(8, -6) * k, 5.5 * k, sausage)
	canvas.draw_line(o + Vector2(-26, -9) * k, o + Vector2(0, -9) * k, Color("#E79A82"), 2.5 * k, true)
	# Kola.
	for x: float in [-30.0, 30.0]:
		canvas.draw_circle(o + Vector2(x, 13) * k, 8.0 * k, line)
		canvas.draw_circle(o + Vector2(x, 13) * k, 3.5 * k, Color("#BBBBBB"))
