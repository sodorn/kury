class_name XmasLayer
extends Node2D
## 14.8.0 (SW1, wlasciciel 10.12): swieta na farmie.
##
## Wszystko rysowane w kodzie (_draw), bez nowych plikow graficznych (poza
## stworzeniami z tools/gen_magic.py):
## - Mikolaj w saniach z 6 reniferami wjezdza z lewej i staje na srodku
##   wybiegu; na saniach paczka. Dotkniecie paczki -> wybuch (konfetti,
##   gwiazdki), wylatuja tajemnicze jaja, Mikolaj odlatuje w prawo do gory.
## - choinka z migajacymi lampkami, padajacy snieg, napis "Wesolych Swiat!",
## - tajemnicze jaja na wybiegu: swieca, ulatuja z nich zlote gwiazdki;
##   dotkniecie otwiera inkubator (tam "Wloz tajemnicze jaja"),
## - jaja w inkubatorze swieca nad budynkiem,
## - wyklute smoki i jednorozce chodza po wybiegu (zawsze, takze po swietach).
## Wspolrzedne swiata farmy: 1080 x 2400, wybieg x 110-970, y 975-1525.

const RUN_TOP := 975.0
const PARK := Vector2(330, 1330)
const TREE_POS := Vector2(860, 1500)
const ARRIVE_SECONDS := 3.5
const LEAVE_SECONDS := 3.2
const EGG_SPOTS: Array[Vector2] = [Vector2(540, 1290), Vector2(410, 1240), Vector2(670, 1240),
		Vector2(350, 1360), Vector2(730, 1360), Vector2(470, 1420), Vector2(610, 1420)]
const INCUBATOR_EGGS := Vector2(790, 520)
const COLORS: Array[Color] = [Color("#E63946"), Color("#2A9D8F"), Color("#F2C230"),
		Color("#5BC0EB"), Color("#FF6FB5"), Color("#FF9F43")]
const EGG_COLORS: Array[Color] = [Color("#9BE7FF"), Color("#FFD6F5"), Color("#FFF3A8"),
		Color("#C9F7C2"), Color("#E2C9FF"), Color("#FFD0B0"), Color("#B8F0E6")]
## 14.8.3 (SW2, wlasciciel 10.12): szerokosc na farmie (kura ~110 px).
## Jednorozec ~3x kura. Smok mial byc jeszcze 3x wiekszy (~1000 px), ale
## wybieg ma 860 px - smok dostaje 760 px (najwiecej, ile sie miesci).
const CREATURE_WIDTH := {"jednorozec_rozowy": 340.0, "jednorozec_bialy": 340.0, "smok": 760.0}
## Obrazki wlasciciela patrza w lewo.
## 14.8.5: chod - linia brzucha, pas przednich i tylnych nog (x od-do
## w obrazku) i najwiekszy kat wychylenia nog (stopnie). Shader creature_walk.
const GAIT := {
	"jednorozec_rozowy": [0.63, Vector2(0.2, 0.42), Vector2(0.53, 0.73), 9.0],
	"jednorozec_bialy": [0.63, Vector2(0.2, 0.42), Vector2(0.53, 0.73), 9.0],
	"smok": [0.74, Vector2(0.05, 0.35), Vector2(0.37, 0.65), 8.0],
}
const WALK_SHADER := preload("res://scenes/farm/creature_walk.gdshader")
## 14.8.1 (wlasciciel 10.12): kolor jaja zdradza stworzenie - smoki ciemno-
## zielone, ciemnoczerwone, zlote; jednorozce pastelowe.
## 14.8.3: jajo smoka czerwone oplecione zlotym wezem; jednorozcow rozowe
## i biale z tecza wokol (aura).
const EGG_BASE := {"smok": Color("#C0262D"), "jednorozec_rozowy": Color("#FFB3D1"),
		"jednorozec_bialy": Color("#FFFDF7")}
const RAINBOW: Array[Color] = [Color("#FF5D7A"), Color("#FF9F43"), Color("#FFE066"),
		Color("#7BD88F"), Color("#5BC0EB"), Color("#C77DFF")]
## Gwiazda leci w gore, potem spada jak spadajaca gwiazda i staje sie jajem.
const STAR_UP := 0.9
const STAR_DOWN := 1.0
const STAR_TOP := 120.0

var _t := 0.0
## Sanie: "" (brak), "arriving", "parked", "leaving".
var _sleigh := ""
var _sleigh_t := 0.0
var _confetti: Array = []   # {pos, vel, color, rot, spin, star, life}
var _flying: Array = []     # {from, peak, spot, kind, t} - gwiazdy z paczki
var _debris: Array = []     # {pos, vel, life} - ozdobne gwiazdy z wybuchu
var _last_tap := -10.0
var _sparks: Array = []     # {pos, vel, life}
var _walkers: Array = []    # {kind, pos, target, wait, flip, t, leaving}
var _textures: Dictionary = {}
var _banner: RichTextLabel
var _tap_hint: Label
var _snow: Array = []       # {pos, speed, r, drift}


func _ready() -> void:
	z_index = 30
	for kind: String in FarmState.MAGIC_KINDS:
		var path := "res://assets/sprites/animals/magic_%s.webp" % kind
		if ResourceLoader.exists(path):
			_textures[kind] = load(path)
	_banner = RichTextLabel.new()
	_banner.name = "XmasBanner"
	_banner.bbcode_enabled = true
	_banner.scroll_active = false
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_font_size_override("normal_font_size", 92)
	_banner.add_theme_color_override("font_outline_color", Color("#1E3A2A"))
	_banner.add_theme_constant_override("outline_size", 22)
	_banner.size = Vector2(1060, 160)
	_banner.position = Vector2(10, RUN_TOP - 300)
	add_child(_banner)
	_tap_hint = Label.new()
	_tap_hint.name = "XmasTapHint"
	_tap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_hint.add_theme_font_size_override("font_size", 40)
	_tap_hint.add_theme_color_override("font_color", Color("#FFF6D5"))
	_tap_hint.add_theme_color_override("font_outline_color", Color("#7A1E1E"))
	_tap_hint.add_theme_constant_override("outline_size", 10)
	_tap_hint.size = Vector2(500, 60)
	_tap_hint.position = PARK + Vector2(-160, -330)
	add_child(_tap_hint)
	for i in 90:
		_snow.append({"pos": Vector2(randf_range(0, 1080), randf_range(0, 2400)),
				"speed": randf_range(40, 110), "r": randf_range(3.0, 7.5), "drift": randf() * TAU})
	Events.xmas_changed.connect(_sync)
	Events.farm_loaded.connect(_sync)
	Events.xmas_gift_opened.connect(_on_gift_opened)
	Events.magic_hatched.connect(_on_hatched)
	_sync()


func _sync() -> void:
	var state := Game.state
	if state == null:
		return
	_banner.visible = state.xmas_on
	if state.xmas_on:
		_banner.text = "[center]%s[/center]" % _festive(tr("XMAS_BANNER"))
	# Sanie: przyjazd przy wlaczeniu swiat z nieotwarta paczka.
	if state.xmas_on and not state.xmas_opened:
		if _sleigh == "" or _sleigh == "leaving":
			_sleigh = "arriving"
			_sleigh_t = 0.0
	elif _sleigh != "leaving":
		_sleigh = ""
	_tap_hint.text = tr("XMAS_TAP")
	_tap_hint.visible = gift_waiting()
	# Stworzenia: tyle chodzacych kazdego rodzaju, ile w zapisie. Nadmiarowe
	# (koniec swiat, odeslane) odbiegaja w prawo poza plansze (SW2).
	for kind: String in FarmState.MAGIC_KINDS:
		var want := state.creatures.count(kind)
		var have: Array = _walkers.filter(func(w: Dictionary) -> bool:
				return String(w["kind"]) == kind and not bool(w["leaving"]))
		for i in range(want, have.size()):
			var w: Dictionary = have[i]
			w["leaving"] = true
			w["wait"] = 0.0
			w["flip"] = false
		for i in range(have.size(), want):
			_add_walker(kind, _random_run_point(kind))
	queue_redraw()


func _festive(text: String) -> String:
	var out := ""
	var k := 0
	for ch in text:
		if ch == " ":
			out += ch
			continue
		out += "[color=#%s]%s[/color]" % [[Color("#E63946"), Color("#2FA84F"), Color("#F2C230")][k % 3].to_html(false), ch]
		k += 1
	return out


## Paczka czeka na saniach (i sanie juz stoja albo dojezdzaja).
func gift_waiting() -> bool:
	return Game.state != null and Game.state.xmas_on and not Game.state.xmas_opened \
			and (_sleigh == "parked" or _sleigh == "arriving")


func sleigh_state() -> String:
	return _sleigh


func walkers_count() -> int:
	return _walkers.filter(func(w: Dictionary) -> bool: return not bool(w["leaving"])).size()


func leaving_count() -> int:
	return _walkers.filter(func(w: Dictionary) -> bool: return bool(w["leaving"])).size()


## Pozycja sani (srodek plozy pod Mikolajem).
func sleigh_pos() -> Vector2:
	match _sleigh:
		"arriving":
			var k := clampf(_sleigh_t / ARRIVE_SECONDS, 0.0, 1.0)
			k = 1.0 - pow(1.0 - k, 3.0)
			return Vector2(lerpf(-700.0, PARK.x, k), PARK.y)
		"leaving":
			var k2 := clampf(_sleigh_t / LEAVE_SECONDS, 0.0, 1.0)
			return PARK + Vector2(1500.0 * k2 * k2, -900.0 * k2 * k2)
	return PARK


## Punkt na wybiegu, na ktorym stworzenie miesci sie cale (duze stoja nizej
## i blizej srodka).
func _random_run_point(kind: String = "") -> Vector2:
	var run := Simulation.run_area()
	var half := float(CREATURE_WIDTH.get(kind, 0.0)) * 0.5
	var x_min := run.position.x + maxf(60.0, half - 60.0)
	var x_max := maxf(x_min, run.end.x - maxf(60.0, half - 60.0))
	var y_min := run.position.y + 80.0 + half * 0.45
	return Vector2(randf_range(x_min, x_max), randf_range(minf(y_min, run.end.y - 20.0), run.end.y - 20.0))


func _add_walker(kind: String, pos: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.name = "Creature_%s_%d" % [kind, _walkers.size()]
	var tex: Texture2D = _textures.get(kind)
	sprite.texture = tex
	if tex != null:
		var k := float(CREATURE_WIDTH.get(kind, 300.0)) / tex.get_size().x
		sprite.scale = Vector2(k, k)
		sprite.offset = Vector2(0, -tex.get_size().y / 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = WALK_SHADER
	var gait: Array = GAIT.get(kind, GAIT["jednorozec_rozowy"])
	mat.set_shader_parameter("leg_line", float(gait[0]))
	mat.set_shader_parameter("front", gait[1])
	mat.set_shader_parameter("hind", gait[2])
	if tex != null:
		mat.set_shader_parameter("aspect", tex.get_size().x / tex.get_size().y)
	sprite.material = mat
	sprite.position = pos
	add_child(sprite)
	_walkers.append({"kind": kind, "pos": pos, "target": _random_run_point(kind),
			"wait": randf_range(0.5, 3.0), "flip": randf() < 0.5, "t": randf() * 10.0, "leaving": false,
			"sprite": sprite, "step": 0.0, "amp": 0.0})


func _process(delta: float) -> void:
	_t += delta
	var state := Game.state
	if state == null:
		return
	if _sleigh == "arriving":
		_sleigh_t += delta
		if _sleigh_t >= ARRIVE_SECONDS:
			_sleigh = "parked"
			_tap_hint.visible = gift_waiting()
	elif _sleigh == "leaving":
		_sleigh_t += delta
		if _sleigh_t >= LEAVE_SECONDS:
			_sleigh = ""
	if state.xmas_on:
		for f: Dictionary in _snow:
			var p: Vector2 = f["pos"]
			p.y += float(f["speed"]) * delta
			p.x += sin(_t + float(f["drift"])) * 20.0 * delta
			if p.y > 2400.0:
				p = Vector2(randf_range(0, 1080), -10.0)
			f["pos"] = p
	for c: Dictionary in _confetti:
		c["vel"] = (c["vel"] as Vector2) + Vector2(0, 520) * delta
		c["vel"] = (c["vel"] as Vector2) * (1.0 - 0.9 * delta)
		c["pos"] = (c["pos"] as Vector2) + (c["vel"] as Vector2) * delta
		c["rot"] = float(c["rot"]) + float(c["spin"]) * delta
		c["life"] = float(c["life"]) - delta
	_confetti = _confetti.filter(func(c: Dictionary) -> bool: return float(c["life"]) > 0.0)
	for e: Dictionary in _flying:
		var before := float(e["t"])
		e["t"] = before + delta
		if before < STAR_UP + STAR_DOWN and float(e["t"]) >= STAR_UP + STAR_DOWN:
			# Ladowanie: rozblysk gwiazdek, w tym miejscu lezy juz jajo.
			for k in 14:
				var a := randf() * TAU
				_confetti.append({"pos": e["spot"], "vel": Vector2(cos(a), sin(a) - 0.6) * randf_range(120, 380),
						"color": Color("#FFE066"), "rot": 0.0, "spin": 0.0, "star": true,
						"life": randf_range(0.6, 1.1)})
	_flying = _flying.filter(func(e: Dictionary) -> bool: return float(e["t"]) < STAR_UP + STAR_DOWN)
	for d: Dictionary in _debris:
		d["vel"] = (d["vel"] as Vector2) + Vector2(0, 260) * delta
		d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * delta
		d["life"] = float(d["life"]) - delta
	_debris = _debris.filter(func(d: Dictionary) -> bool: return float(d["life"]) > 0.0)
	# Zlote gwiazdki ulatujace z tajemniczych jaj (na wybiegu i w inkubatorze).
	if randf() < delta * 6.0:
		for item: Array in state.magic_ground:
			if randf() < 0.35 and not _in_flight(int(item[1])):
				_spark(egg_spot(int(item[1])) + Vector2(randf_range(-14, 14), -40))
		for i in state.magic_incubating.size():
			if randf() < 0.3:
				_spark(_incubator_egg_pos(i) + Vector2(randf_range(-10, 10), -30))
	for s: Dictionary in _sparks:
		s["pos"] = (s["pos"] as Vector2) + (s["vel"] as Vector2) * delta
		s["life"] = float(s["life"]) - delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s["life"]) > 0.0)
	for w: Dictionary in _walkers:
		w["t"] = float(w["t"]) + delta
		if bool(w["leaving"]):
			# Odbiega w prawo, coraz szybciej, i znika za plansza.
			w["pos"] = (w["pos"] as Vector2) + Vector2(260.0 + 260.0 * minf(float(w["t"]), 2.0), 0) * delta
			continue
		if float(w["wait"]) > 0.0:
			w["wait"] = float(w["wait"]) - delta
			continue
		var pos: Vector2 = w["pos"]
		var target: Vector2 = w["target"]
		var step := 70.0 * delta
		if pos.distance_to(target) <= step:
			w["pos"] = target
			w["target"] = _random_run_point(String(w["kind"]))
			w["wait"] = randf_range(1.0, 4.0)
		else:
			w["flip"] = target.x < pos.x
			w["pos"] = pos.move_toward(target, step)
	for w: Dictionary in _walkers:
		_pose_walker(w, delta)
	var gone: Array = _walkers.filter(func(w: Dictionary) -> bool:
			return bool(w["leaving"]) and (w["pos"] as Vector2).x >= 1080.0 + float(CREATURE_WIDTH.get(String(w["kind"]), 300.0)))
	for w: Dictionary in gone:
		(w["sprite"] as Node).queue_free()
		_walkers.erase(w)
	queue_redraw()


func _spark(pos: Vector2) -> void:
	_sparks.append({"pos": pos, "vel": Vector2(randf_range(-15, 15), randf_range(-140, -80)),
			"life": randf_range(1.0, 1.8)})


## Jaja w inkubatorze swieca tuz nad dachem inkubatora (jego widoczny
## prostokat liczy warstwa pozaru - kazdy poziom ma inny rysunek).
func _incubator_egg_pos(i: int) -> Vector2:
	var top := INCUBATOR_EGGS
	var fire := get_parent().get_node_or_null("Fire") as FireLayer
	if fire != null:
		var rect := fire.building_rect("incubator")
		top = Vector2(rect.get_center().x, rect.position.y - 6.0)
	return top + Vector2(-90.0 + float(i % 7) * 30.0, -float(i / 7) * 34.0)


func _unhandled_input(event: InputEvent) -> void:
	var state := Game.state
	if state == null:
		return
	var released := (event is InputEventMouseButton and not (event as InputEventMouseButton).pressed
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed)
	if not released:
		return
	var screen_pos: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton \
			else (event as InputEventScreenTouch).position
	var world := get_global_transform_with_canvas().affine_inverse() * screen_pos
	if gift_waiting() and Rect2(sleigh_pos() + Vector2(-140, -300), Vector2(320, 320)).has_point(world):
		get_viewport().set_input_as_handled()
		_last_tap = _t
		open_gift()
		return
	# Jedno dotkniecie przychodzi czasem dwa razy (dotyk + mysz) - bez tego
	# zebraloby dwa jaja albo zaraz po otwarciu paczki jajo spod palca.
	if _t - _last_tap < 0.35:
		return
	for item: Array in state.magic_ground:
		var spot := int(item[1])
		if not _in_flight(spot) and egg_spot(spot).distance_to(world + Vector2(0, 34)) < 70.0:
			get_viewport().set_input_as_handled()
			_last_tap = _t
			collect_egg(spot)
			return


## Otwiera paczke (tez z testow).
func open_gift() -> void:
	if gift_waiting():
		Game.xmas_open()


## 14.8.1: dotkniecie jaja na wybiegu - zebrane (bez okienek; w inkubatorze
## pojawia sie "Wloz tajemnicze jaja").
func collect_egg(spot: int) -> void:
	var pos := egg_spot(spot)
	if Game.magic_collect(spot).is_empty():
		return
	for k in 12:
		_spark(pos + Vector2(randf_range(-24, 24), randf_range(-60, -10)))


func egg_spot(spot: int) -> Vector2:
	return EGG_SPOTS[spot % EGG_SPOTS.size()] + Vector2(float(spot / EGG_SPOTS.size()) * 26.0, float(spot / EGG_SPOTS.size()) * 18.0)


func egg_color(kind: String, spot: int) -> Color:
	return EGG_BASE.get(kind, EGG_COLORS[spot % EGG_COLORS.size()])


func _in_flight(spot: int) -> bool:
	for e: Dictionary in _flying:
		if int(e["spot_i"]) == spot:
			return true
	return false


func stars_flying() -> int:
	return _flying.size()


func _on_gift_opened(count: int) -> void:
	_tap_hint.visible = false
	var gift := sleigh_pos() + Vector2(40, -150)
	for i in 160:
		var angle := randf_range(-PI, 0.0)
		var speed := randf_range(380.0, 1100.0)
		_confetti.append({"pos": gift + Vector2(randf_range(-50, 50), 0),
				"vel": Vector2(cos(angle), sin(angle)) * speed,
				"color": COLORS[randi() % COLORS.size()], "rot": randf() * TAU,
				"spin": randf_range(-9.0, 9.0), "star": i % 4 == 0, "life": randf_range(2.2, 3.6)})
	# Ozdobne gwiazdy z wybuchu - wysoko w niebo i opadaja.
	for i in 40:
		_debris.append({"pos": gift, "vel": Vector2(randf_range(-420, 420), -randf_range(900, 1500)),
				"life": randf_range(1.6, 2.6)})
	# Gwiazdy, ktore spadna jako jaja (ostatnie `count` na ziemi).
	var ground: Array = Game.state.magic_ground
	for i in range(maxi(0, ground.size() - count), ground.size()):
		var item: Array = ground[i]
		var spot := int(item[1])
		var k := i - (ground.size() - count)
		_flying.append({"from": gift, "peak": Vector2(randf_range(160, 920), STAR_TOP + randf_range(0, 160)),
				"spot": egg_spot(spot), "spot_i": spot, "kind": String(item[0]), "t": -float(k) * 0.12})
	_sleigh = "leaving"
	_sleigh_t = 0.0


func _on_hatched(kind: String) -> void:
	var at := Vector2(790, 1060)
	for i in 40:
		var angle := randf() * TAU
		_confetti.append({"pos": at, "vel": Vector2(cos(angle), sin(angle)) * randf_range(200, 600),
				"color": COLORS[randi() % COLORS.size()], "rot": 0.0, "spin": 4.0,
				"star": true, "life": randf_range(1.2, 2.0)})
	if Game.state != null and walkers_count() < Game.state.creatures.size():
		_add_walker(kind, at)


func _draw() -> void:
	var state := Game.state
	if state == null:
		return
	if state.xmas_on:
		_draw_tree()
	for w: Dictionary in _walkers:
		_draw_walker(w)
	if _sleigh != "":
		_draw_sleigh(sleigh_pos(), _sleigh != "parked")
	# Jaja na ziemi (te, ktore juz wyladowaly).
	for item: Array in state.magic_ground:
		var spot := int(item[1])
		if not _in_flight(spot):
			_draw_magic_egg(egg_spot(spot), egg_color(String(item[0]), spot), 1.0, String(item[0]))
	for d: Dictionary in _debris:
		_draw_star(d["pos"], 12.0, Color("#FFE066", clampf(float(d["life"]), 0.0, 1.0)))
	for e: Dictionary in _flying:
		_draw_shooting_star(e)
	for i in state.magic_incubating.size():
		var kind := String((state.magic_incubating[i] as Array)[0])
		_draw_magic_egg(_incubator_egg_pos(i), egg_color(kind, i), 0.55, kind)
	for s: Dictionary in _sparks:
		_draw_star(s["pos"], 9.0, Color("#FFD34E", clampf(float(s["life"]), 0.0, 1.0)))
	for c: Dictionary in _confetti:
		_draw_confetti(c)
	if state.xmas_on:
		for f: Dictionary in _snow:
			draw_circle(f["pos"], float(f["r"]), Color(1, 1, 1, 0.85))


## Gwiazda z paczki: w gore wysoko w niebo, potem spada skosem z ogonem.
func _star_pos(e: Dictionary, t: float) -> Vector2:
	var from: Vector2 = e["from"]
	var peak: Vector2 = e["peak"]
	var to: Vector2 = e["spot"]
	if t <= STAR_UP:
		var k := clampf(t / STAR_UP, 0.0, 1.0)
		return from.lerp(peak, 1.0 - pow(1.0 - k, 2.0))
	var k2 := clampf((t - STAR_UP) / STAR_DOWN, 0.0, 1.0)
	return peak.lerp(to, k2 * k2)


func _draw_shooting_star(e: Dictionary) -> void:
	var t := float(e["t"])
	if t < 0.0:
		return
	var head := _star_pos(e, t)
	var falling := t > STAR_UP
	# Ogon: kilka punktow z przeszlosci, coraz cienszy i blady.
	for k in range(1, 9):
		var past := _star_pos(e, maxf(0.0, t - float(k) * 0.035))
		var alpha := (0.75 if falling else 0.4) * (1.0 - float(k) / 9.0)
		draw_line(head if k == 1 else _star_pos(e, maxf(0.0, t - float(k - 1) * 0.035)), past,
				Color(1.0, 0.92, 0.55, alpha), (12.0 if falling else 7.0) * (1.0 - float(k) / 10.0))
	draw_circle(head, 22.0, Color(1.0, 0.95, 0.6, 0.35))
	_draw_star(head, 20.0, Color("#FFE066"))
	draw_circle(head, 5.0, Color.WHITE)


func _draw_star(center: Vector2, r: float, color: Color) -> void:
	var star := PackedVector2Array()
	for k in 10:
		star.append(center + Vector2.UP.rotated(TAU * k / 10.0) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(star, color)


## Swiecace jajo. Smok: czerwone, oplecione zlotym wezem (wstega spirala).
## Jednorozce: rozowe / biale, wokol mieniaca sie aura w kolorach teczy.
func _draw_magic_egg(pos: Vector2, color: Color, size: float, kind: String = "") -> void:
	var glow := 0.5 + 0.5 * sin(_t * 3.0 + pos.x)
	var center := pos + Vector2(0, -34 * size)
	var dragon := kind == "smok"
	if dragon:
		draw_circle(center, 58.0 * size, Color(1.0, 0.7, 0.2, 0.18 + 0.14 * glow))
	else:
		# Tecza wokol jaja: kolorowe pierscienie, kolory wedruja po obwodzie.
		for ring in RAINBOW.size():
			var c := RAINBOW[(ring + int(_t * 4.0)) % RAINBOW.size()]
			c.a = 0.16 + 0.12 * glow
			draw_arc(center, (64.0 - float(ring) * 5.0) * size, 0.0, TAU, 48, c, 5.0 * size, true)
		draw_circle(center, 42.0 * size, Color(1, 1, 1, 0.12 + 0.1 * glow))
	draw_set_transform(center, sin(_t * 2.0 + pos.y) * 0.08, Vector2(size, size * 1.3))
	draw_circle(Vector2.ZERO, 27.0, color.lightened(0.15 * glow))
	draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, color.darkened(0.45), 3.0, true)
	if dragon:
		# Zloty waz: wstega owinieta wokol jaja, przesuwa sie powoli.
		var snake := PackedVector2Array()
		for k in 41:
			var u := float(k) / 40.0
			var y := lerpf(-24.0, 24.0, u)
			var half := sqrt(maxf(0.0, 1.0 - pow(y / 27.0, 2.0))) * 26.0
			snake.append(Vector2(sin(u * TAU * 1.6 + _t * 1.5) * half, y))
		draw_polyline(snake, Color("#7A5408"), 7.0, true)
		draw_polyline(snake, Color("#F2C230"), 4.5, true)
		draw_circle(snake[snake.size() - 1], 5.0, Color("#F2C230"))
		draw_circle(snake[snake.size() - 1], 1.6, Color("#3A1A08"))
	else:
		var shimmer := RAINBOW[int(_t * 3.0 + pos.x) % RAINBOW.size()]
		draw_circle(Vector2(8, 8), 5.0, Color(shimmer, 0.6))
		draw_circle(Vector2(-6, 14), 3.5, Color(RAINBOW[(int(_t * 3.0 + pos.x) + 2) % RAINBOW.size()], 0.6))
	draw_circle(Vector2(-9, -10), 7.0, Color(1, 1, 1, 0.7))
	draw_set_transform(Vector2.ZERO)


func _draw_tree() -> void:
	var p := TREE_POS
	draw_rect(Rect2(p + Vector2(-16, -40), Vector2(32, 40)), Color("#7A4A2A"))
	var greens := [Color("#1F7A3A"), Color("#2A9447"), Color("#36AD55")]
	for i in 3:
		var w := 150.0 - i * 38.0
		var top := p.y - 40.0 - (i + 1) * 80.0 - 30.0
		var base := p.y - 40.0 - i * 80.0
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - w / 2.0, base), Vector2(p.x + w / 2.0, base),
				Vector2(p.x, top)]), greens[i])
	for i in 14:
		var row := i % 3
		var y := p.y - 70.0 - row * 80.0 - float(i / 3) * 14.0
		var x := p.x + sin(float(i) * 2.4) * (58.0 - row * 16.0)
		var on := fmod(_t * 2.0 + i * 0.37, 1.0) < 0.6
		draw_circle(Vector2(x, y), 8.0, COLORS[i % COLORS.size()] if on else COLORS[i % COLORS.size()].darkened(0.5))
	_draw_star(Vector2(p.x, p.y - 40.0 - 3 * 80.0 - 40.0), 26.0, Color("#FFD34E"))
	# Prezenty pod choinka.
	draw_rect(Rect2(p + Vector2(-90, -34), Vector2(46, 34)), Color("#E63946"))
	draw_rect(Rect2(p + Vector2(-72, -34), Vector2(10, 34)), Color("#F2C230"))
	draw_rect(Rect2(p + Vector2(48, -28), Vector2(40, 28)), Color("#5BC0EB"))
	draw_rect(Rect2(p + Vector2(63, -28), Vector2(10, 28)), Color("#FFFFFF"))


## Sanie z Mikolajem, paczka i 6 reniferow w parach (z prawej). `moving` =
## renifery galopuja.
func _draw_sleigh(pos: Vector2, moving: bool) -> void:
	var leg := sin(_t * 16.0) * 10.0 if moving else 0.0
	# Uprzaz.
	for pair in 3:
		var rx := pos.x + 200.0 + pair * 115.0
		draw_line(pos + Vector2(110, -60), Vector2(rx - 30, pos.y - 46), Color("#7A4A2A"), 4.0)
	for pair in 3:
		var rx := pos.x + 200.0 + pair * 115.0
		_draw_reindeer(Vector2(rx + 12, pos.y - 16), leg, pair == 2, true)
		_draw_reindeer(Vector2(rx, pos.y), -leg, false, false)
	# Ploza.
	draw_line(pos + Vector2(-130, 0), pos + Vector2(120, 0), Color("#D4A017"), 8.0)
	draw_arc(pos + Vector2(128, -14), 16.0, -PI / 2.0, PI / 2.0, 12, Color("#D4A017"), 8.0)
	draw_line(pos + Vector2(-80, 0), pos + Vector2(-80, -30), Color("#D4A017"), 6.0)
	draw_line(pos + Vector2(70, 0), pos + Vector2(70, -30), Color("#D4A017"), 6.0)
	# Pudlo sani.
	var body := PackedVector2Array([pos + Vector2(-140, -150), pos + Vector2(-120, -30), pos + Vector2(110, -30),
			pos + Vector2(140, -90), pos + Vector2(100, -100), pos + Vector2(-60, -100), pos + Vector2(-90, -150)])
	draw_colored_polygon(body, Color("#C81D25"))
	draw_polyline(body + PackedVector2Array([body[0]]), Color("#5E1A14"), 5.0)
	draw_line(pos + Vector2(-125, -60), pos + Vector2(125, -60), Color("#F2C230"), 6.0)
	# Mikolaj z tylu.
	var santa := pos + Vector2(-60, -110)
	draw_circle(santa, 46.0, Color("#E63946"))
	draw_rect(Rect2(santa + Vector2(-46, 4), Vector2(92, 12)), Color("#3A2A1A"))
	draw_circle(santa + Vector2(0, -62), 28.0, Color("#FFD9B8"))
	draw_colored_polygon(PackedVector2Array([santa + Vector2(-30, -58), santa + Vector2(30, -58),
			santa + Vector2(22, -24), santa + Vector2(0, -8), santa + Vector2(-22, -24)]), Color("#FFFFFF"))
	draw_circle(santa + Vector2(-9, -68), 3.5, Color("#3A2A1A"))
	draw_circle(santa + Vector2(9, -68), 3.5, Color("#3A2A1A"))
	draw_circle(santa + Vector2(0, -58), 6.0, Color("#F28B82"))
	draw_colored_polygon(PackedVector2Array([santa + Vector2(-30, -78), santa + Vector2(30, -78),
			santa + Vector2(44, -124)]), Color("#E63946"))
	draw_rect(Rect2(santa + Vector2(-32, -86), Vector2(64, 14)), Color("#FFFFFF"))
	draw_circle(santa + Vector2(44, -124), 10.0, Color("#FFFFFF"))
	# Reka machajaca.
	var wave := sin(_t * 5.0) * 0.4
	draw_line(santa + Vector2(30, -10), santa + Vector2(30, -10) + Vector2(36, -30).rotated(wave),
			Color("#E63946"), 14.0)
	draw_circle(santa + Vector2(30, -10) + Vector2(36, -30).rotated(wave), 9.0, Color("#3A2A1A"))
	# Paczka na przodzie sani.
	if Game.state != null and not Game.state.xmas_opened:
		var wob := sin(_t * 3.0) * 0.05 + (sin(_t * 9.0) * 0.05 if fmod(_t, 3.0) < 0.6 else 0.0)
		draw_set_transform(pos + Vector2(40, -100), wob, Vector2.ONE)
		draw_rect(Rect2(-60, -110, 120, 110), Color("#2FA84F"))
		draw_rect(Rect2(-60, -110, 120, 110), Color("#1E5A30"), false, 5.0)
		draw_rect(Rect2(-70, -130, 140, 28), Color("#38C060"))
		draw_rect(Rect2(-70, -130, 140, 28), Color("#1E5A30"), false, 5.0)
		draw_rect(Rect2(-11, -130, 22, 130), Color("#E63946"))
		draw_rect(Rect2(-60, -66, 120, 20), Color("#E63946"))
		for side in [-1.0, 1.0]:
			draw_set_transform(pos + Vector2(40, -100) + Vector2(side * 26, -140).rotated(wob),
					wob + side * 0.35, Vector2(1.5, 1.0))
			draw_circle(Vector2.ZERO, 18.0, Color("#E63946"))
			draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 24, Color("#8A1E1E"), 3.0, true)
		draw_set_transform(Vector2.ZERO)


## Renifer zwrocony w prawo; `back` = dalszy w parze (ciemniejszy).
func _draw_reindeer(pos: Vector2, leg: float, red_nose: bool, back: bool) -> void:
	var fur := Color("#8B5A2B").darkened(0.25 if back else 0.0)
	var dark := Color("#5A3A1A").darkened(0.2 if back else 0.0)
	for x in [-26.0, -12.0, 18.0, 30.0]:
		var swing := leg if x < 0.0 else -leg
		draw_line(pos + Vector2(x, -40), pos + Vector2(x + swing, -4), dark, 7.0)
	draw_set_transform(pos + Vector2(0, -52), 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 42.0, fur)
	draw_set_transform(Vector2.ZERO)
	draw_circle(pos + Vector2(-40, -58), 8.0, Color("#F3E3C8"))
	draw_line(pos + Vector2(28, -60), pos + Vector2(44, -92), fur, 16.0)
	draw_circle(pos + Vector2(50, -98), 16.0, fur)
	draw_circle(pos + Vector2(64, -94), 9.0, fur)
	draw_circle(pos + Vector2(72, -94), 6.0, Color("#E63946") if red_nose else Color("#2A1A0A"))
	draw_circle(pos + Vector2(52, -102), 3.0, Color("#1A1008"))
	var antler := Color("#C9A06A").darkened(0.2 if back else 0.0)
	draw_polyline(PackedVector2Array([pos + Vector2(44, -110), pos + Vector2(36, -136), pos + Vector2(26, -146)]), antler, 4.0)
	draw_line(pos + Vector2(38, -130), pos + Vector2(48, -144), antler, 4.0)
	draw_polyline(PackedVector2Array([pos + Vector2(52, -112), pos + Vector2(56, -138), pos + Vector2(66, -148)]), antler, 4.0)
	draw_line(pos + Vector2(55, -130), pos + Vector2(46, -144), antler, 4.0)
	draw_line(pos + Vector2(22, -70), pos + Vector2(40, -86), Color("#C81D25"), 5.0)


## Poswiata pod stworzeniem (sam rysunek to Sprite2D z chodem w shaderze).
func _draw_walker(w: Dictionary) -> void:
	var width := float(CREATURE_WIDTH.get(String(w["kind"]), 300.0))
	var pos: Vector2 = w["pos"]
	draw_set_transform(pos + Vector2(0, -6), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, width * 0.42, Color(0.2, 0.3, 0.1, 0.18))
	draw_set_transform(Vector2.ZERO)


## 14.8.5: chod - sztywne nogi (shader), kolysanie tulowia i lekkie podskoki.
func _pose_walker(w: Dictionary, delta: float) -> void:
	var sprite: Sprite2D = w.get("sprite")
	if sprite == null:
		return
	var moving := bool(w["leaving"]) or float(w["wait"]) <= 0.0
	var speed := 2.6 if bool(w["leaving"]) else 1.0
	w["amp"] = move_toward(float(w["amp"]), 1.0 if moving else 0.0, delta * 3.0)
	if moving:
		w["step"] = float(w["step"]) + delta * 7.0 * speed
	var amp := float(w["amp"])
	var step := float(w["step"])
	var gait: Array = GAIT.get(String(w["kind"]), GAIT["jednorozec_rozowy"])
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter("angle", sin(step) * deg_to_rad(float(gait[3])) * amp)
	var big := String(w["kind"]) == "smok"
	# Tulow: podskok w rytmie krokow (dwa na cykl) i lekkie kolysanie.
	var bob := absf(sin(step)) * (6.0 if big else 9.0) * amp
	sprite.position = (w["pos"] as Vector2) + Vector2(0, -bob)
	sprite.rotation = sin(step) * deg_to_rad(1.6 if big else 2.2) * amp
	sprite.flip_h = not bool(w["flip"])


func _draw_confetti(c: Dictionary) -> void:
	var alpha := clampf(float(c["life"]), 0.0, 1.0)
	var color: Color = c["color"]
	if bool(c["star"]):
		_draw_star(c["pos"], 14.0, Color("#FFE066", alpha))
		return
	draw_set_transform(c["pos"], float(c["rot"]), Vector2.ONE)
	draw_rect(Rect2(-7, -4, 14, 8), Color(color, alpha))
	draw_set_transform(Vector2.ZERO)
