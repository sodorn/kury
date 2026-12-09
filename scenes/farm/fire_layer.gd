class_name FireLayer
extends Node2D
## 14.7.0 (PZ1, wlasciciel 9.12): pozar budynku na farmie.
##
## Wszystko rysowane w kodzie (_draw), bez nowych plikow graficznych:
## - plomienie i dym na plonacym budynku,
## - czerwony przycisk "998" nad budynkiem (dotkniecie = Game.call_firefighters),
## - woz strazacki: wjezdza z boku planszy, staje przy budynku,
## - gaszenie: strumien wody z dzialka na dachu wozu, plomienie maleja,
## - po pozarze dym z pogorzeliska (przyciemnienie budynku robi farm.gd).
## Wspolrzedne swiata farmy: 1080 x 2400 (pozycje budynkow z farm.tscn).

## Podstawa budynku (pozycja wezla w farm.tscn), wysokosc sylwetki, strona
## podjazdu wozu (+1 = z prawej strony budynku).
const SPOTS := {
	"coop": [Vector2(290, 800), 400.0, 1],
	"incubator": [Vector2(790, 800), 380.0, -1],
	"storage": [Vector2(270, 2040), 400.0, 1],
}
const FLAME_COLORS: Array[Color] = [Color("#FF3B1F"), Color("#FF7A1A"), Color("#FFB627"), Color("#FFE66D")]

const NODES := {"coop": "Coop", "incubator": "Incubator", "storage": "Storage"}

var _t := 0.0
var _buttons: Dictionary = {}
var _used: Dictionary = {}   # tekstura -> uzyty prostokat obrazka (bez przezroczystych brzegow)


func _ready() -> void:
	z_index = 30
	for id: String in SPOTS:
		var button := Button.new()
		button.name = "Call998_" + id
		button.text = tr("FIRE_998")
		button.add_theme_font_size_override("font_size", 44)
		button.add_theme_color_override("font_color", Color.WHITE)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#D62828")
		style.set_corner_radius_all(48)
		style.border_color = Color("#FFF3D6")
		style.set_border_width_all(6)
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 8
		for state_name in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state_name, style)
		button.size = Vector2(170, 96)
		button.visible = false
		var building_id := id
		button.pressed.connect(func() -> void: call_998(building_id))
		add_child(button)
		_buttons[id] = button


## Telefon 998 (tez z testow).
func call_998(building_id: String) -> void:
	Game.call_firefighters(building_id)


func _process(delta: float) -> void:
	_t += delta
	var state := Game.state
	var active := state != null and (state.fire_active() or not state.ruins.is_empty())
	for id: String in _buttons:
		var button: Button = _buttons[id]
		button.visible = state != null and state.is_burning(id) and not state.firefighters_called(id)
		if button.visible:
			# Obok budynku, na wysokosci dachu (nad budynkiem zaslanial go pasek u gory).
			var rect := building_rect(id)
			var side := int((SPOTS[id] as Array)[2])
			var x := rect.end.x + 10.0 if side > 0 else rect.position.x - button.size.x - 10.0
			button.position = Vector2(x, rect.position.y + rect.size.y * 0.3)
			# Pulsuje, zeby nie dalo sie go przeoczyc.
			button.scale = Vector2.ONE * (1.0 + 0.06 * sin(_t * 6.0))
			button.pivot_offset = button.size / 2.0
	visible = active
	if active:
		queue_redraw()


## Prostokat widocznej czesci budynku (wspolrzedne tej warstwy). Sprajty
## budynkow maja przezroczyste brzegi, a kazdy poziom inny rozmiar - ogien
## ma objac to, co widac.
func building_rect(id: String) -> Rect2:
	var spot: Array = SPOTS[id]
	var fallback := Rect2((spot[0] as Vector2) - Vector2(170, float(spot[1])), Vector2(340, float(spot[1])))
	var parent := get_parent()
	if parent == null:
		return fallback
	var sprite := parent.get_node_or_null("Objects/%s/Sprite" % NODES[id]) as Sprite2D
	if sprite == null or sprite.texture == null:
		return fallback
	var tex := sprite.texture
	if not _used.has(tex):
		var used := Rect2(Vector2.ZERO, tex.get_size())
		var img := tex.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			var r := img.get_used_rect()
			if r.size.x > 0 and r.size.y > 0:
				used = Rect2(Vector2(r.position) * tex.get_size() / Vector2(img.get_size()),
						Vector2(r.size) * tex.get_size() / Vector2(img.get_size()))
		_used[tex] = used
	var local: Rect2 = _used[tex]
	var full := sprite.get_rect()
	var r2 := Rect2(full.position + local.position, local.size)
	return get_global_transform().affine_inverse() * sprite.get_global_transform() * r2


func _draw() -> void:
	var state := Game.state
	if state == null:
		return
	for id: String in SPOTS:
		var spot: Array = SPOTS[id]
		var rect := building_rect(id)
		var base := Vector2(rect.get_center().x, rect.end.y)
		var height: float = rect.size.y
		var phase := state.fire_phase(id)
		if phase.is_empty():
			if state.ruins.has(id):
				_draw_smoke(base, height, 0.35 if state.ruin_of(id) == "burned" else 0.18, 4)
			continue
		var strength := 1.0
		if phase == "water":
			# Im blizej konca gaszenia, tym mniejszy ogien.
			var f: Array = state.fires[id]
			var total := maxf(1.0, float(f[4]) if f.size() >= 5 else float(f[2]) + 1.0)
			strength = clampf(float(f[2]) / total, 0.15, 1.0)
		_draw_smoke(base, height, 0.55 * strength + 0.2, 7)
		_draw_flames(base, rect.size.x, height, strength)
		if phase == "truck" or phase == "water":
			_draw_truck_for(id, base, rect.size.x, height, int(spot[2]), phase)


## Plomienie: kilka migoczacych jezykow ognia na calej sylwetce budynku.
func _draw_flames(base: Vector2, width: float, height: float, strength: float) -> void:
	var count := 7
	var reach := width * 0.38
	for i in count:
		var x := lerpf(-reach, reach, float(i) / float(count - 1))
		var ph := float(i) * 1.7
		var h := height * (0.22 + 0.18 * absf(sin(_t * 5.0 + ph))) * strength
		var y := base.y - height * (0.3 + 0.4 * absf(sin(ph * 2.3)))
		for layer in FLAME_COLORS.size():
			var shrink := 1.0 - float(layer) * 0.22
			var w := width * 0.1 * shrink * (0.7 + 0.3 * strength)
			var tip := Vector2(base.x + x + sin(_t * 7.0 + ph) * 12.0, y - h * shrink)
			var pts := PackedVector2Array([
				Vector2(base.x + x - w, y),
				Vector2(base.x + x - w * 0.5, y - h * shrink * 0.45),
				tip,
				Vector2(base.x + x + w * 0.5, y - h * shrink * 0.45),
				Vector2(base.x + x + w, y),
			])
			var c := FLAME_COLORS[layer]
			c.a = 0.85
			draw_colored_polygon(pts, c)
	# Poswiata u podstawy.
	draw_circle(base + Vector2(0, -height * 0.45), width * 0.55 * strength, Color(1.0, 0.45, 0.1, 0.12))


## Dym: szare kleby unoszace sie nad budynkiem.
func _draw_smoke(base: Vector2, height: float, alpha: float, puffs: int) -> void:
	for i in puffs:
		var cycle := fmod(_t * 0.35 + float(i) / float(puffs), 1.0)
		var x := base.x + sin(float(i) * 2.1 + _t * 0.6) * 60.0 + cycle * 90.0
		var y := base.y - height * 0.85 - cycle * 300.0
		var r := 30.0 + cycle * 60.0
		var shade := 0.25 + 0.2 * float(i % 3) / 2.0
		draw_circle(Vector2(x, y), r, Color(shade, shade, shade, alpha * (1.0 - cycle)))


## Woz strazacki: wjezdza z boku planszy (od strony budynku) i staje na
## SRODKU WYBIEGU (14.7.1, WS1 - przy krawedzi bywal zasloniety), stamtad
## leje wode na plonacy budynek.
func _draw_truck_for(id: String, base: Vector2, _width: float, height: float, _side: int, phase: String) -> void:
	var park := truck_park()
	var from_left := base.x < park.x
	var pos := park
	if phase == "truck":
		var f: Array = Game.state.fires[id]
		var total := maxf(1.0, float(f[3]) if f.size() >= 4 else 1.0)
		var p := clampf(1.0 - float(f[1]) / total, 0.0, 1.0)
		var start := Vector2(-220.0 if from_left else 1300.0, park.y)
		pos = start.lerp(park, p)
	# Kabina w strone jazdy.
	_draw_truck(pos, 1 if from_left else -1)
	if phase == "water":
		# Strumien wody z dzialka na dachu do ognia.
		var toward := signf(base.x - pos.x) if absf(base.x - pos.x) > 1.0 else 0.0
		var nozzle := pos + Vector2(toward * 60.0, -120.0)
		var target := base + Vector2(0, -height * 0.55)
		var arc := 120.0 + absf(target.y - nozzle.y) * 0.15
		for i in 18:
			var k := fmod(_t * 1.4 + float(i) / 18.0, 1.0)
			var point := nozzle.lerp(target, k) + Vector2(0, -sin(k * PI) * arc)
			draw_circle(point, 9.0 + 5.0 * k, Color(0.45, 0.75, 1.0, 0.85))
		draw_circle(target, 36.0, Color(0.85, 0.95, 1.0, 0.35))


## Miejsce postoju wozu: srodek wybiegu dla kur (na kolach).
func truck_park() -> Vector2:
	var run := Simulation.run_area()
	return run.get_center() + Vector2(0, 60)


## Czerwony woz z drabina i migajacym kogutem. `facing` +1 = kabina z prawej.
func _draw_truck(pos: Vector2, facing: int) -> void:
	var dir := float(facing)
	var body := Rect2(pos + Vector2(-120, -100), Vector2(240, 80))
	draw_rect(body, Color("#C81D25"))
	var cab := Rect2(pos + Vector2(60.0 * dir - 30.0 + (30.0 if facing > 0 else -30.0), -130),
			Vector2(60, 110))
	draw_rect(cab, Color("#E63946"))
	# Okno kabiny.
	draw_rect(Rect2(cab.position + Vector2(10, 12), Vector2(40, 34)), Color("#BDE0FE"))
	# Drabina.
	draw_line(pos + Vector2(-110, -112), pos + Vector2(60, -112), Color("#D9D9D9"), 6.0)
	draw_line(pos + Vector2(-110, -124), pos + Vector2(60, -124), Color("#D9D9D9"), 6.0)
	for i in 7:
		var x := -105.0 + float(i) * 27.0
		draw_line(pos + Vector2(x, -124), pos + Vector2(x, -112), Color("#D9D9D9"), 4.0)
	# Biały pas.
	draw_rect(Rect2(body.position + Vector2(0, 46), Vector2(240, 10)), Color("#F1FAEE"))
	# Kola.
	for x in [-80.0, 80.0]:
		draw_circle(pos + Vector2(x, -18), 24.0, Color("#222222"))
		draw_circle(pos + Vector2(x, -18), 10.0, Color("#9A9A9A"))
	# Kogut: niebieskie swiatlo miga.
	var on := fmod(_t, 0.5) < 0.25
	draw_circle(cab.position + Vector2(30, -8), 12.0, Color("#3A86FF") if on else Color("#1B3B6F"))
