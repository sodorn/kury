class_name ShovelButton
extends Button
## 13.8.0 (A6, wlasciciel 29.11): brazowa lopata w lewym dolnym rogu.
## Widac ja tylko, gdy na wybiegu leza zwloki; jedno dotkniecie chowa
## wszystkie (Game.bury_corpses).


func _ready() -> void:
	name = "Shovel"
	text = ""
	tooltip_text = tr("HUD_SHOVEL")
	# 14.4.0 (IK1, wlasciciel 2.12): w lewym dolnym rogu wybiegu, za plotem.
	# Kotwica w srodku ekranu w pionie - swiat farmy jest wysrodkowany
	# (farm.gd _center_world), wiec ikona trzyma sie wybiegu na kazdym
	# telefonie. Wybieg: balance.json run.area, swiat 2400 px wysokosci.
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 130
	offset_right = 242
	offset_top = 190
	offset_bottom = 302
	var round_box := StyleBoxFlat.new()
	round_box.bg_color = Color("#8B5A2B")
	round_box.set_corner_radius_all(56)
	round_box.set_border_width_all(5)
	round_box.border_color = Color("#4A2E14")
	round_box.shadow_color = Color(0.3, 0.2, 0.1, 0.35)
	round_box.shadow_size = 6
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state_name, round_box)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pressed.connect(_on_pressed)
	var icon := ShovelIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	Events.resources_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	# Zwloki pojawiaja sie tez bez sygnalu (lis, glod) - sprawdzamy co pol sekundy.
	if Engine.get_process_frames() % 30 == 0:
		_refresh()


func _refresh() -> void:
	visible = Game.state != null and not Game.state.corpses.is_empty()


func _on_pressed() -> void:
	Game.bury_corpses()
	_refresh()


## Lopata rysowana kodem: trzonek, uchwyt i szufla.
class ShovelIcon extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var k := minf(size.x, size.y) / 112.0
		var wood := Color("#E8C27A")
		var metal := Color("#D9DDE2")
		var line := Color("#2E1C0C")
		var a := c + Vector2(-26, -26) * k
		var b := c + Vector2(12, 12) * k
		draw_line(a, b, line, 13.0 * k, true)
		draw_line(a, b, wood, 7.0 * k, true)
		# Uchwyt w ksztalcie litery T.
		var h1 := a + Vector2(-9, 9) * k
		var h2 := a + Vector2(9, -9) * k
		draw_line(h1, h2, line, 13.0 * k, true)
		draw_line(h1, h2, wood, 7.0 * k, true)
		# Szufla.
		var blade := PackedVector2Array([
			c + Vector2(6, 18) * k, c + Vector2(18, 6) * k, c + Vector2(34, 22) * k,
			c + Vector2(36, 36) * k, c + Vector2(22, 34) * k])
		draw_colored_polygon(blade, metal)
		var outline := blade.duplicate()
		outline.append(blade[0])
		draw_polyline(outline, line, 4.0 * k, true)
