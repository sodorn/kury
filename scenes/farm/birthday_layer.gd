class_name BirthdayLayer
extends Node2D
## 14.5.0 (UR1, wlasciciel 3.12 - urodziny jego dziewczyny): dekoracje
## urodzinowe na farmie i paczka z prezentem.
##
## Wszystko rysowane w kodzie (_draw), bez nowych plikow graficznych:
## - balony przywiazane w rogach wybiegu i przy magazynie / sklepie (kolysza sie),
## - girlanda z choragiewkami nad wybiegiem i baner z zyczeniami,
## - tort ze swieczkami (plomyki migaja),
## - fajerwerki nad kurnikiem co 1,5-3 s,
## - wielka paczka z kokarda na srodku wybiegu. Dotkniecie -> wybuch konfetti
##   i gwiazdek, wyskakuje 35 kur i kogut (Game.birthday_open), paczka znika.
## Wspolrzedne swiata farmy: 1080 x 2400, wybieg x 110-970, y 975-1525.

const RUN_TOP := 975.0
const BOX_POS := Vector2(540, 1250)
const BOX_SIZE := Vector2(230, 190)
const CAKE_POS := Vector2(800, 1420)
const COLORS: Array[Color] = [Color("#FF5D7A"), Color("#FFC93C"), Color("#5BC0EB"),
		Color("#9BE564"), Color("#C77DFF"), Color("#FF9F43"), Color("#FF6FB5")]
## Kiscie balonow: punkt zaczepienia i przesuniecia balonow wzgledem niego.
const CLUSTERS := [
	[Vector2(125, 985), [Vector2(-10, -150), Vector2(30, -175), Vector2(-45, -185), Vector2(15, -220)]],
	[Vector2(955, 985), [Vector2(10, -150), Vector2(-30, -175), Vector2(45, -185), Vector2(-15, -220)]],
	[Vector2(150, 1720), [Vector2(-15, -140), Vector2(25, -165), Vector2(-40, -180)]],
	[Vector2(930, 1720), [Vector2(15, -140), Vector2(-25, -165), Vector2(40, -180)]],
]

var _t := 0.0
var _next_firework := 0.5
var _fireworks: Array = []   # {pos, t, color, n, speed}
var _confetti: Array = []    # {pos, vel, color, rot, spin, star, life}
var _jumpers: Array = []     # {pos, vel, t, rooster, flip}
var _banner: RichTextLabel
var _tap_hint: Label
var _hen_tex: Texture2D
var _rooster_tex: Texture2D


func _ready() -> void:
	z_index = 30
	# Wlasciciel 3.12: "wielkie kolorowe Happy Birthday" - kazda litera w
	# innym kolorze, gruby kontur.
	_banner = RichTextLabel.new()
	_banner.name = "BirthdayBanner"
	_banner.bbcode_enabled = true
	_banner.scroll_active = false
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_font_size_override("normal_font_size", 92)
	_banner.add_theme_color_override("font_outline_color", Color("#5A2A3A"))
	_banner.add_theme_constant_override("outline_size", 22)
	_banner.size = Vector2(1060, 240)
	_banner.position = Vector2(10, RUN_TOP - 330)
	add_child(_banner)
	_tap_hint = Label.new()
	_tap_hint.name = "BirthdayTapHint"
	_tap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_hint.add_theme_font_size_override("font_size", 40)
	_tap_hint.add_theme_color_override("font_color", Color("#FFF6D5"))
	_tap_hint.add_theme_color_override("font_outline_color", Color("#7A3B00"))
	_tap_hint.add_theme_constant_override("outline_size", 10)
	_tap_hint.size = Vector2(500, 60)
	_tap_hint.position = BOX_POS + Vector2(-250, -BOX_SIZE.y / 2.0 - 150)
	add_child(_tap_hint)
	var breed := GameData.breed(Game.BIRTHDAY_BREED)
	var hen_path := str(breed.get("sprite", ""))
	var rooster_path := str(breed.get("rooster_sprite", ""))
	if ResourceLoader.exists(hen_path):
		_hen_tex = load(hen_path)
	if ResourceLoader.exists(rooster_path):
		_rooster_tex = load(rooster_path)
	Events.birthday_changed.connect(_sync)
	Events.farm_loaded.connect(_sync)
	Events.birthday_gift_opened.connect(_on_gift_opened)
	_sync()


func _sync() -> void:
	var state := Game.state
	visible = state != null and state.birthday_on
	if not visible:
		return
	var who := state.birthday_name.strip_edges()
	_banner.text = "[center]%s%s[/center]" % [_rainbow(tr("BIRTHDAY_BANNER")),
			"" if who.is_empty() else "\n[font_size=60]%s[/font_size]" % _rainbow(who)]
	_tap_hint.text = tr("BIRTHDAY_TAP")
	_tap_hint.visible = not state.birthday_opened
	queue_redraw()


## Kazda litera w kolejnym kolorze (spacje bez koloru).
func _rainbow(text: String) -> String:
	var out := ""
	var k := 0
	for ch in text:
		if ch == " ":
			out += ch
			continue
		out += "[color=#%s]%s[/color]" % [COLORS[k % COLORS.size()].to_html(false), ch]
		k += 1
	return out


func gift_waiting() -> bool:
	return visible and Game.state != null and not Game.state.birthday_opened


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_next_firework -= delta
	if _next_firework <= 0.0:
		_next_firework = randf_range(1.4, 3.0)
		_spawn_firework(Vector2(randf_range(170, 910), randf_range(440, 720)))
	for fw: Dictionary in _fireworks:
		fw["t"] = float(fw["t"]) + delta
	_fireworks = _fireworks.filter(func(fw: Dictionary) -> bool: return float(fw["t"]) < 1.6)
	for c: Dictionary in _confetti:
		c["vel"] = (c["vel"] as Vector2) + Vector2(0, 520) * delta
		c["vel"] = (c["vel"] as Vector2) * (1.0 - 0.9 * delta)
		c["pos"] = (c["pos"] as Vector2) + (c["vel"] as Vector2) * delta
		c["rot"] = float(c["rot"]) + float(c["spin"]) * delta
		c["life"] = float(c["life"]) - delta
	_confetti = _confetti.filter(func(c: Dictionary) -> bool: return float(c["life"]) > 0.0)
	for j: Dictionary in _jumpers:
		j["t"] = float(j["t"]) + delta
		var ground := float(j["ground"])
		var pos: Vector2 = j["pos"]
		var vel: Vector2 = j["vel"]
		if pos.y < ground or vel.y < 0.0:
			vel += Vector2(0, 1500) * delta
			pos += vel * delta
			if pos.y >= ground and vel.y > 0.0:
				pos.y = ground
				vel = Vector2(vel.x * 0.35, -absf(vel.y) * 0.3 if absf(vel.y) > 200.0 else 0.0)
		else:
			pos.x += vel.x * delta
		j["pos"] = pos
		j["vel"] = vel
	_jumpers = _jumpers.filter(func(j: Dictionary) -> bool: return float(j["t"]) < 4.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not gift_waiting():
		return
	var released := (event is InputEventMouseButton and not (event as InputEventMouseButton).pressed
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed)
	if not released:
		return
	var screen_pos: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton \
			else (event as InputEventScreenTouch).position
	var world := get_global_transform_with_canvas().affine_inverse() * screen_pos
	if Rect2(BOX_POS - BOX_SIZE / 2.0 - Vector2(30, 80), BOX_SIZE + Vector2(60, 110)).has_point(world):
		get_viewport().set_input_as_handled()
		open_gift()


## Otwiera paczke (tez z testow).
func open_gift() -> void:
	if gift_waiting():
		Game.birthday_open()


func _on_gift_opened(count: int) -> void:
	_tap_hint.visible = false
	for i in 160:
		var angle := randf_range(-PI, 0.0)
		var speed := randf_range(380.0, 1100.0)
		_confetti.append({"pos": BOX_POS + Vector2(randf_range(-60, 60), -40),
				"vel": Vector2(cos(angle), sin(angle)) * speed,
				"color": COLORS[randi() % COLORS.size()], "rot": randf() * TAU,
				"spin": randf_range(-9.0, 9.0), "star": i % 5 == 0, "life": randf_range(2.2, 3.6)})
	for i in 4:
		_spawn_firework(BOX_POS + Vector2(randf_range(-300, 300), randf_range(-520, -320)))
	for i in count:
		var rooster := i == count - 1
		var dir := randf_range(-1.0, 1.0)
		_jumpers.append({"pos": BOX_POS + Vector2(randf_range(-40, 40), -30),
				"vel": Vector2(dir * randf_range(120, 520), -randf_range(700, 1150)),
				"t": -float(i) * 0.05, "rooster": rooster, "flip": dir < 0.0,
				"ground": randf_range(RUN_TOP + 120.0, 1500.0)})


func _spawn_firework(pos: Vector2) -> void:
	_fireworks.append({"pos": pos, "t": 0.0, "color": COLORS[randi() % COLORS.size()],
			"n": randi_range(18, 28), "speed": randf_range(150.0, 240.0)})


func _draw() -> void:
	if not visible:
		return
	_draw_bunting()
	for cluster: Array in CLUSTERS:
		_draw_cluster(cluster[0], cluster[1])
	_draw_cake()
	if gift_waiting():
		_draw_box()
	for fw: Dictionary in _fireworks:
		_draw_firework(fw)
	for j: Dictionary in _jumpers:
		_draw_jumper(j)
	for c: Dictionary in _confetti:
		_draw_confetti(c)


func _draw_bunting() -> void:
	var a := Vector2(110, RUN_TOP - 30)
	var b := Vector2(970, RUN_TOP - 30)
	var points := PackedVector2Array()
	for i in 41:
		var k := float(i) / 40.0
		points.append(a.lerp(b, k) + Vector2(0, sin(k * PI) * 55.0))
	draw_polyline(points, Color("#6A4A2A"), 4.0, true)
	for i in 20:
		var k := (float(i) + 0.5) / 20.0
		var top := a.lerp(b, k) + Vector2(0, sin(k * PI) * 55.0)
		var sway := sin(_t * 2.0 + i) * 4.0
		var flag := PackedVector2Array([top + Vector2(-17, 0), top + Vector2(17, 0), top + Vector2(sway, 42)])
		draw_colored_polygon(flag, COLORS[i % COLORS.size()])
		draw_polyline(PackedVector2Array([flag[0], flag[1], flag[2], flag[0]]), Color(0.35, 0.22, 0.1, 0.6), 2.0)


func _draw_cluster(anchor: Vector2, offsets: Array) -> void:
	for i in offsets.size():
		var off: Vector2 = offsets[i]
		var bob := Vector2(sin(_t * 1.3 + i * 1.7 + anchor.x) * 8.0, sin(_t * 1.1 + i) * 6.0)
		var center := anchor + off + bob
		var color := COLORS[(i + int(anchor.x / 100.0)) % COLORS.size()]
		var bottom := center + Vector2(0, 46)
		var mid := anchor.lerp(bottom, 0.5) + Vector2(sin(_t + i) * 10.0, 0)
		draw_polyline(PackedVector2Array([bottom, mid, anchor]), Color("#7A6A5A"), 2.0, true)
		draw_set_transform(center, sin(_t + i) * 0.08, Vector2(1.0, 1.2))
		draw_circle(Vector2.ZERO, 38.0, color)
		draw_circle(Vector2(-12, -14), 10.0, Color(1, 1, 1, 0.45))
		draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 40, color.darkened(0.3), 3.0, true)
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(PackedVector2Array([bottom + Vector2(-7, 2), bottom + Vector2(7, 2),
				bottom + Vector2(0, -8)]), color.darkened(0.2))


func _draw_cake() -> void:
	var p := CAKE_POS
	draw_rect(Rect2(p + Vector2(-95, -8), Vector2(190, 18)), Color("#E6E0D6"))
	draw_rect(Rect2(p + Vector2(-80, -70), Vector2(160, 64)), Color("#F7B6C8"))
	draw_rect(Rect2(p + Vector2(-80, -70), Vector2(160, 64)), Color("#8A5A44"), false, 4.0)
	draw_rect(Rect2(p + Vector2(-60, -118), Vector2(120, 48)), Color("#FFF1E0"))
	draw_rect(Rect2(p + Vector2(-60, -118), Vector2(120, 48)), Color("#8A5A44"), false, 4.0)
	for i in 8:
		draw_circle(p + Vector2(-70 + i * 20, -70), 8.0, Color("#FFFFFF"))
	for i in 5:
		var x := -44.0 + i * 22.0
		var base := p + Vector2(x, -118)
		draw_rect(Rect2(base + Vector2(-4, -36), Vector2(8, 36)), COLORS[i % COLORS.size()])
		var flick := 1.0 + sin(_t * 18.0 + i * 2.3) * 0.18
		draw_set_transform(base + Vector2(0, -46), 0.0, Vector2(1.0, 1.6 * flick))
		draw_circle(Vector2.ZERO, 7.0, Color("#FFB020"))
		draw_circle(Vector2(0, 1.5), 3.5, Color("#FFF5C0"))
		draw_set_transform(Vector2.ZERO)


func _draw_box() -> void:
	var wobble := sin(_t * 3.0) * 0.05 + (sin(_t * 9.0) * 0.04 if fmod(_t, 3.0) < 0.6 else 0.0)
	var scale := 1.0 + sin(_t * 2.2) * 0.03
	draw_set_transform(BOX_POS + Vector2(0, BOX_SIZE.y / 2.0), wobble, Vector2(scale, scale))
	var w := BOX_SIZE.x
	var h := BOX_SIZE.y
	var outline := Color("#7A2E3A")
	draw_rect(Rect2(-w / 2.0, -h, w, h), Color("#E8475F"))
	draw_rect(Rect2(-w / 2.0, -h, w, h), outline, false, 5.0)
	draw_rect(Rect2(-w / 2.0 - 14, -h - 44, w + 28, 50), Color("#FF6B81"))
	draw_rect(Rect2(-w / 2.0 - 14, -h - 44, w + 28, 50), outline, false, 5.0)
	draw_rect(Rect2(-18, -h - 44, 36, h + 44), Color("#FFD34E"))
	draw_rect(Rect2(-18, -h - 44, 36, h + 44), Color("#B8860B"), false, 3.0)
	draw_rect(Rect2(-w / 2.0, -h / 2.0 - 16, w, 32), Color("#FFD34E"))
	for dots in [Vector2(-70, -40), Vector2(60, -60), Vector2(-60, -130), Vector2(70, -140)]:
		draw_circle(dots, 9.0, Color(1, 1, 1, 0.55))
	var knot := Vector2(0, -h - 50)
	for side in [-1.0, 1.0]:
		draw_set_transform(BOX_POS + Vector2(0, BOX_SIZE.y / 2.0) + (knot + Vector2(side * 40, -8)).rotated(wobble) * scale,
				wobble + side * 0.35, Vector2(scale * 1.5, scale))
		draw_circle(Vector2.ZERO, 30.0, Color("#FFD34E"))
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color("#B8860B"), 3.0, true)
		draw_circle(Vector2.ZERO, 12.0, Color("#E8B930"))
	draw_set_transform(BOX_POS + Vector2(0, BOX_SIZE.y / 2.0), wobble, Vector2(scale, scale))
	draw_circle(knot, 16.0, Color("#F2C230"))
	draw_arc(knot, 16.0, 0.0, TAU, 24, Color("#B8860B"), 3.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_firework(fw: Dictionary) -> void:
	var t := float(fw["t"])
	var color: Color = fw["color"]
	var n := int(fw["n"])
	var alpha := clampf(1.6 - t, 0.0, 1.0)
	var center: Vector2 = fw["pos"]
	for i in n:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / n)
		var p := center + dir * float(fw["speed"]) * t + Vector2(0, 60.0 * t * t)
		var tail := center + dir * float(fw["speed"]) * maxf(0.0, t - 0.18) + Vector2(0, 60.0 * t * t)
		draw_line(tail, p, Color(color, alpha * 0.7), 4.0, true)
		draw_circle(p, 5.0, Color(color.lightened(0.3), alpha))
	if t < 0.25:
		draw_circle(center, 22.0 * (1.0 - t * 4.0), Color(1, 1, 0.85, 0.8))


func _draw_jumper(j: Dictionary) -> void:
	if float(j["t"]) < 0.0:
		return
	var tex := _rooster_tex if bool(j["rooster"]) else _hen_tex
	if tex == null:
		return
	var alpha := clampf(4.0 - float(j["t"]), 0.0, 1.0)
	var size := tex.get_size() * (0.62 if bool(j["rooster"]) else 0.55)
	var pos: Vector2 = j["pos"]
	var flip := -1.0 if bool(j["flip"]) else 1.0
	draw_set_transform(pos, 0.0, Vector2(flip, 1.0))
	draw_texture_rect(tex, Rect2(-size.x / 2.0, -size.y, size.x, size.y), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


func _draw_confetti(c: Dictionary) -> void:
	var alpha := clampf(float(c["life"]), 0.0, 1.0)
	var color: Color = c["color"]
	draw_set_transform(c["pos"], float(c["rot"]), Vector2.ONE)
	if bool(c["star"]):
		var star := PackedVector2Array()
		for k in 10:
			var r := 16.0 if k % 2 == 0 else 7.0
			star.append(Vector2.UP.rotated(TAU * k / 10.0) * r)
		draw_colored_polygon(star, Color("#FFE066", alpha))
	else:
		draw_rect(Rect2(-7, -4, 14, 8), Color(color, alpha))
	draw_set_transform(Vector2.ZERO)
