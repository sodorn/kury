class_name FarmChicken
extends Node2D
## Kura (albo pisklę) chodzaca po wybiegu. Sama grafika i ruch — stan stada
## trzyma Game. Punkt (0,0) wezla lezy pod nogami, dzieki czemu sortowanie
## po Y ustawia zwierze poprawnie wzgledem plotu i reszty stada.

const CHICK_SPRITE := "res://assets/sprites/animals/chick.svg"
const SPEED := 44.0
## Pisklęta sa drobniejsze i bardziej rozbiegane.
const CHICK_SPEED := 58.0
## Rozmiary: w wersji 5.0 podniesione o 40%, zeby dalo sie trafic palcem
## w pojedyncza kure. Palec przestal byc problemem, odkad zbieranie dziala
## w promieniu `run.pickup_radius`, a przy 60+ sztukach wybieg wygladal jak
## tlok — wiec w 11.4 schodzimy o 20%. Jedno miejsce do krecenia, jesli
## stado znow ma byc wieksze albo mniejsze.
## Rozmiary postaci. Wszystkie zjechaly o 20% w 12.10 — stado na wiekszym
## kurniku wygladalo jak tlum olbrzymow na malym podworku.
## ROOSTER_SCALE jest WZGLEDNY wobec kury, wiec zostaje bez zmian.
const CHICK_SCALE := Vector2(0.65, 0.74)
const HEN_SCALE := Vector2(0.74, 0.85)
## Kogut jest o oczko wiekszy od swoich kur.
const ROOSTER_SCALE := 1.12
## Chora kura ledwo sie wlecze, jest zzielniala i parauje od niej mgla.
const SICK_SPEED := 11.0
const SICK_TINT := Color(0.62, 0.78, 0.52)
const SICK_REST_SECONDS := Vector2(4.0, 8.0)
## O tyle chora kura przechyla sie i opada — wyglada na oklapnieta.
const SICK_DROOP := 0.17
const SICK_SINK := 10.0
## Ile sekund zwierze stoi i dziobie miedzy spacerami.
const REST_SECONDS := Vector2(1.2, 3.4)
const CHICK_REST_SECONDS := Vector2(0.4, 1.4)
const BOB_SPEED := 9.0
const BOB_HEIGHT := 3.5
const ARRIVED_DISTANCE := 8.0

var breed_id: String = ""
var is_chick := false
## Kogut: inna grafika, odrobine wiekszy i nie znosi jaj.
var is_rooster := false
## Kura chora: nie znosi jaj, ma nad soba banke z krzyzem i wkrotce padnie.
var is_sick := false
## Zwierze jest w trakcie animacji znikania — scena ma go juz nie liczyc.
var leaving := false

var _bounds := Rect2()
var _target := Vector2.ZERO
var _rest_left := 0.0
var _rest_time := 0.0
var _bob := 0.0
var _facing := 1.0
var _speed := SPEED
var _rest_range := REST_SECONDS

## 13.4.0 (wlasciciel 29.11): POCHOD. Zdrowe kury nie kreca sie po wybiegu,
## tylko ida trasa: z kurnika, zygzakiem po calym wybiegu i z powrotem.
## Kazdy wezel to konkretna kura ze stanu gry (`data`).
var in_parade := false
var data: Chicken = null
var _route := PackedVector2Array()
var _cum := PackedFloat32Array()
var _s := 0.0
var _amp := 0.0
var _wave := 100.0
var _phase := 0.0
var _home := PackedVector2Array()
var _returning := false
var _home_index := 0
var _pause_in := 0.0
## Kura doszla do drzwi kurnika (koniec trasy albo powrot na noc).
signal entered_coop(node: FarmChicken)

@onready var _sprite: Sprite2D = $Sprite
## 14.0: szerokosc, w jakiej rysowane sa SVG kur; skala grafiki wzgledem niej.
const SVG_WIDTH := 140.0
var _art := 1.0
@onready var _base_offset: Vector2 = $Sprite.offset
@onready var _mist: CPUParticles2D = $Mist


## `bounds` to obszar w ukladzie farmy, po ktorym zwierze moze chodzic.
func setup(animal_breed_id: String, bounds: Rect2, chick: bool = false, sick: bool = false,
		rooster: bool = false) -> void:
	breed_id = animal_breed_id
	is_chick = chick
	is_rooster = rooster and not chick
	_bounds = bounds

	var def := GameData.breed(breed_id)
	var path := CHICK_SPRITE
	if not chick:
		path = String(def.get("rooster_sprite", "")) if is_rooster else String(def.get("sprite", ""))
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("FarmChicken: brak grafiki dla rasy '%s'" % breed_id)
	else:
		_sprite.texture = texture
		# 14.0: miniaturki PNG sa rysowane w 2x (280x260) - zmniejszamy je do
		# rozmiaru SVG (140x130), offset liczony w pikselach tekstury.
		_art = SVG_WIDTH / maxf(1.0, float(texture.get_width()))
		_sprite.scale = Vector2(_art, _art)
		_sprite.offset = _base_offset / _art

	position = _random_point()
	_target = _random_point()
	# Lekko rozne rozmiary, zeby stado nie wygladalo jak kopie jednej kury.
	var range_used := CHICK_SCALE if chick else HEN_SCALE
	var size := randf_range(range_used.x, range_used.y)
	if is_rooster:
		size *= ROOSTER_SCALE
	scale = Vector2(size, size)
	set_sick(sick)
	_rest_left = randf_range(0.0, _rest_range.y)
	_rest_time = maxf(_rest_left, 0.01)


## Przestawia zwierze miedzy stanem zdrowym i chorym.
func set_sick(sick: bool) -> void:
	is_sick = sick
	_speed = SICK_SPEED if sick else (CHICK_SPEED if is_chick else SPEED)
	_rest_range = SICK_REST_SECONDS if sick else (CHICK_REST_SECONDS if is_chick else REST_SECONDS)
	if _sprite != null:
		_sprite.modulate = SICK_TINT if sick else Color.WHITE
		# Oklapniecie: kura przechyla sie na bok i osiada nizej.
		_sprite.rotation = SICK_DROOP if sick else 0.0
		_sprite.position.y = SICK_SINK if sick else 0.0
	if _mist != null:
		_mist.emitting = sick


## Kura w pochodzie: `route` to lamana trasy, `cum` - narastajace dlugosci
## odcinkow, `start` - skad zaczyna (do wypelnienia trasy po wczytaniu).
func setup_parade(chicken: Chicken, route: PackedVector2Array, cum: PackedFloat32Array,
		start: float = 0.0) -> void:
	data = chicken
	in_parade = true
	setup(chicken.breed_id, Rect2(), false, false, chicken.is_rooster)
	_route = route
	_cum = cum
	_s = clampf(start, 0.0, cum[cum.size() - 1])
	_amp = randf_range(4.0, 38.0)
	_wave = randf_range(70.0, 160.0)
	_phase = randf_range(0.0, TAU)
	_speed = SPEED * randf_range(0.88, 1.12)
	_pause_in = randf_range(3.0, 9.0)
	_rest_left = 0.0
	position = _parade_point(_s)
	if start <= 0.0:
		# Wychodzi z drzwi kurnika.
		_sprite.modulate.a = 0.0
		create_tween().tween_property(_sprite, "modulate:a", 1.0, 0.35)


## Na noc: konczy pochod i wraca prosto do kurnika przez furtke.
func go_home(points: PackedVector2Array) -> void:
	if _returning or leaving:
		return
	_returning = true
	_home = points
	_home_index = 0
	_rest_left = 0.0
	_speed = SPEED * 1.7


func _parade_point(s: float) -> Vector2:
	var i := 1
	while i < _cum.size() - 1 and _cum[i] < s:
		i += 1
	var a := _route[i - 1]
	var b := _route[i]
	var seg := maxf(0.001, _cum[i] - _cum[i - 1])
	var t := clampf((s - _cum[i - 1]) / seg, 0.0, 1.0)
	var base := a.lerp(b, t)
	var normal := (b - a).normalized().orthogonal()
	# Zygzak: kazda kura ma wlasna fale (amplituda, dlugosc, faza); na koncach
	# trasy (przy drzwiach) fala wygasa.
	var fade := clampf(minf(s, _cum[_cum.size() - 1] - s) / 120.0, 0.0, 1.0)
	return base + normal * sin(s / _wave + _phase) * _amp * fade


func _parade(delta: float) -> void:
	if _returning:
		if _home_index >= _home.size():
			_enter_coop()
			return
		var to := _home[_home_index] - position
		if to.length() < 10.0:
			_home_index += 1
			return
		_step_towards(to, delta)
		return
	if _rest_left > 0.0:
		_rest_left -= delta
		_peck()
		return
	_pause_in -= delta
	if _pause_in <= 0.0:
		_pause_in = randf_range(4.0, 10.0)
		_rest_time = randf_range(0.6, 1.8)
		_rest_left = _rest_time
		return
	_s += _speed * delta
	if _s >= _cum[_cum.size() - 1]:
		_enter_coop()
		return
	var to_next := _parade_point(_s) - position
	position += to_next
	_animate_step(to_next, delta)


func _step_towards(to: Vector2, delta: float) -> void:
	var step := to.normalized() * minf(_speed * delta, to.length())
	position += step
	_animate_step(step, delta)


func _animate_step(step: Vector2, delta: float) -> void:
	if absf(step.x) > 0.01:
		_facing = signf(step.x)
		_sprite.flip_h = _facing < 0.0
	_bob += delta * BOB_SPEED
	_sprite.position.y = -absf(sin(_bob)) * BOB_HEIGHT
	_sprite.rotation = 0.0


## Wchodzi do kurnika: znika w drzwiach, a scena moze ja wypuscic znowu.
func _enter_coop() -> void:
	if leaving:
		return
	leaving = true
	set_process(false)
	entered_coop.emit(self)
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	if in_parade:
		_parade(delta)
		return
	if _rest_left > 0.0:
		_rest_left -= delta
		_peck()
		return
	_walk(delta)


func _walk(delta: float) -> void:
	var to_target := _target - position
	if to_target.length() <= ARRIVED_DISTANCE:
		_rest_time = randf_range(_rest_range.x, _rest_range.y)
		_rest_left = _rest_time
		_target = _random_point()
		return
	var step := to_target.normalized() * _speed * delta
	position += step
	if absf(step.x) > 0.01:
		_facing = signf(step.x)
		_sprite.flip_h = _facing < 0.0
	_bob += delta * BOB_SPEED
	_sprite.position.y = -absf(sin(_bob)) * BOB_HEIGHT
	_sprite.rotation = 0.0


## Podczas postoju zwierze co chwile pochyla sie do ziemi.
func _peck() -> void:
	_sprite.position.y = 0.0
	var phase := (_rest_time - _rest_left) * 4.2
	var dip := maxf(0.0, sin(phase))
	_sprite.rotation = 0.22 * dip * _facing


## Zwierze znika z wybiegu (sprzedane albo wyroslo) — podskakuje i gasnie.
func leave() -> void:
	if leaving:
		return
	leaving = true
	set_process(false)
	var tween := create_tween().set_parallel()
	tween.tween_property(_sprite, "position:y", _sprite.position.y - 120.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sprite, "scale", Vector2(0.4, 0.4) * _art, 0.4)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.4)
	tween.chain().tween_callback(queue_free)


func _random_point() -> Vector2:
	return Vector2(
		randf_range(_bounds.position.x, _bounds.end.x),
		randf_range(_bounds.position.y, _bounds.end.y))
