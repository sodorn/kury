class_name GroundEgg
extends Area2D
## Jajko lezace na wybiegu. Dotkniecie zbiera je do magazynu.
## Punkt (0,0) wezla lezy u podstawy jajka (sortowanie po Y).

## Maksymalny ruch palca (px ekranu), przy ktorym dotyk liczy sie jako tapniecie.
const TAP_MAX_MOVE := 60.0

var _pressed_touch: int = -1
var _pressed_at := Vector2.ZERO
## Jajko juz zebrane — scena ma go nie liczyc.
var collected := false
## Rasa kury, ktora zniosla to jajko. Decyduje o cenie i o odcieniu skorupki.
var breed_id: String = ""

@onready var _sprite: Sprite2D = $Sprite


## Ustawia rase i miejsce. Wolane zaraz po dodaniu do sceny.
func setup(egg_breed_id: String, spot: Vector2) -> void:
	breed_id = egg_breed_id
	position = spot
	var tint := String(GameData.breed(FarmState.breed_of_key(breed_id)).get("egg_tint", ""))
	if not tint.is_empty() and _sprite != null:
		_sprite.modulate = Color(tint)
	_add_fert_star()


func _ready() -> void:
	var tint := String(GameData.breed(FarmState.breed_of_key(breed_id)).get("egg_tint", ""))
	if not tint.is_empty():
		_sprite.modulate = Color(tint)
	_add_fert_star()
	# Pojawienie sie: jajko "wyskakuje" z ziemi.
	_sprite.scale = Vector2(0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2(1.08, 0.92), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.12)


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or collected:
		return
	if touch.pressed:
		_pressed_touch = touch.index
		_pressed_at = touch.position
	elif touch.index == _pressed_touch:
		_pressed_touch = -1
		if touch.position.distance_to(_pressed_at) <= TAP_MAX_MOVE:
			_collect_around()
			# Jajka potrafia na siebie zachodzic, a Godot rozsyla dotkniecie do
			# kazdego obszaru pod palcem. Bez tego jedno dotkniecie uruchomiloby
			# zbieranie kilka razy.
			get_viewport().set_input_as_handled()


## Jedno dotkniecie zgarnia wszystkie jajka w poblizu, nie tylko to pod palcem.
## Przy znoszeniu co cztery sekundy zbieranie pojedynczo oznaczaloby setki
## stuknieć na minute. Promien siedzi w balance.json (`run.pickup_radius`)
## i liczy sie we wspolrzednych swiata, czyli tak samo dla kazdego ekranu.
func _collect_around() -> void:
	var radius := float(GameData.balance().get("run", {}).get("pickup_radius", 0.0))
	# 14.4.0 (JZ1): tryb reczny - tylko jajko pod palcem.
	if Game.egg_manual():
		radius = 0.0
	# 14.9.0 (JZ2): partia - po calym dotknieciu jedno odswiezenie ekranu.
	var any := collect(false)
	var full := not any and Game.state != null and Game.state.egg_room() <= 0
	var parent := get_parent()
	if radius > 0.0 and parent != null:
		for sibling in parent.get_children():
			var egg := sibling as GroundEgg
			if egg == null or egg == self or egg.collected:
				continue
			if egg.position.distance_to(position) <= radius:
				if egg.collect(false):
					any = true
				elif Game.state != null and Game.state.egg_room() <= 0:
					full = true
					break
	if any:
		Events.resources_changed.emit()
	if full:
		Events.notice.emit(tr("PANEL_EGGS_FULL") % NumberFormat.grouped(Game.state.egg_capacity()))


## Zbiera jajko: zglasza to do Game i odgrywa animacje znikniecia.
func collect(notify: bool = true) -> bool:
	if collected:
		return false
	if not Game.collect_egg_of_breed(breed_id, notify):
		# Magazyn pelny - jajko zostaje na ziemi; nie ma go juz na liscie - znika.
		if Game.state == null or Game.state.eggs_on_ground.find(breed_id) < 0 \
				or (not FarmState.is_fert_key(breed_id) and Game.state.egg_room() > 0):
			queue_free()
		return false
	collected = true
	var star := get_node_or_null("FertStar") as CanvasItem
	if star != null:
		star.hide()
	set_deferred("monitorable", false)
	input_pickable = false
	var tween := create_tween().set_parallel()
	tween.tween_property(_sprite, "position:y", _sprite.position.y - 90.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sprite, "scale", Vector2(0.4, 0.4), 0.35)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.35)
	tween.chain().tween_callback(queue_free)
	return true


## 15.0.5 (JZ3, wlasciciel 14.12): jajo ZAPLODNIONE - w srodku skorupki
## maly plemnik (glowka + falujacy ogonek), ciemny z jasnym obrysem, zeby
## byl widoczny na jasnych i ciemnych jajach. Zastepuje zlota gwiazdke.
func _add_fert_star() -> void:
	if not FarmState.is_fert_key(breed_id) or get_node_or_null("FertStar") != null:
		return
	var mark := SpermMark.new()
	mark.name = "FertStar"
	mark.position = Vector2(0, -40)
	mark.z_index = 1
	add_child(mark)


class SpermMark extends Node2D:
	const DARK := Color(0.29, 0.17, 0.09)
	const LIGHT := Color(1.0, 0.98, 0.9)

	func _draw() -> void:
		var tail := PackedVector2Array()
		for i in 13:
			var t := float(i) / 12.0
			tail.append(Vector2(-2.0 + t * 20.0, 3.0 + t * 10.0 + sin(t * TAU * 1.5) * 3.0))
		var head := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			head.append(Vector2(cos(a) * 7.0, sin(a) * 5.0).rotated(0.55) + Vector2(-7.0, -2.0))
		# Jasny obrys pod spodem, ciemny ksztalt na wierzchu.
		draw_polyline(tail, LIGHT, 6.0, true)
		draw_colored_polygon(_grow(head, 2.0), LIGHT)
		draw_polyline(tail, DARK, 3.0, true)
		draw_colored_polygon(head, DARK)

	func _grow(pts: PackedVector2Array, by: float) -> PackedVector2Array:
		var c := Vector2.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		var out := PackedVector2Array()
		for p in pts:
			out.append(c + (p - c) * ((p - c).length() + by) / maxf(0.001, (p - c).length()))
		return out
