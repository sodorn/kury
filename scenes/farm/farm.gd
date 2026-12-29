extends Node2D
## Mapa gospodarstwa. Swiat ma 1080 x 2400 jednostek; na ekranie widac
## jego srodkowy wycinek (wysokosc zalezy od proporcji telefonu).
##
## Budynki, drzewa i krzaki stoja w farm.tscn, wiec widac je w edytorze.
## Zywy inwentarz (kury, pisklęta, jaja, zwloki) doklada sie w trakcie gry.
## Zamiast nasluchiwac pojedynczych zdarzen, scena co chwile porownuje sie
## ze stanem gry i doklada albo zabiera to, co trzeba. Dzieki temu wyglada
## poprawnie takze po wczytaniu zapisu i po nadrobieniu czasu offline.

const WORLD_HEIGHT := 2400.0
## Co ile sekund porownywac scene ze stanem gry.
const SYNC_SECONDS := 0.4

const CHICKEN_SCENE: PackedScene = preload("res://scenes/farm/farm_chicken.tscn")
const EGG_SCENE: PackedScene = preload("res://scenes/farm/ground_egg.tscn")
const CORPSE_SCENE: PackedScene = preload("res://scenes/farm/farm_corpse.tscn")
const FOX_SCENE: PackedScene = preload("res://scenes/farm/fox.tscn")
const DOG_SCENE: PackedScene = preload("res://scenes/farm/dog.tscn")
## Gdzie siedzi pies, gdy nic sie nie dzieje: pod kurnikiem, przy wybiegu.
const DOG_HOME := Vector2(196.0, 905.0)

## Plot na kolejnych poziomach obrony. Indeks = guard_level, wiec 0 to plot,
## ktory stoi od pierwszego dnia. Kazdy kolejny jest wyzszy; dol zostaje na
## tej samej linii trawy, bo offset liczymy z wysokosci tekstury.
const FENCES: Array[Texture2D] = [
	preload("res://assets/sprites/world/fence_front.svg"),
	preload("res://assets/sprites/world/fence_front_1.svg"),
	preload("res://assets/sprites/world/fence_front_2.svg"),
	preload("res://assets/sprites/world/fence_front_3.svg"),
	preload("res://assets/sprites/world/fence_front_4.svg"),
	preload("res://assets/sprites/world/fence_front_5.svg"),
	preload("res://assets/sprites/world/fence_front_6.svg"),
	preload("res://assets/sprites/world/fence_front_7.svg"),
	preload("res://assets/sprites/world/fence_front_8.svg"),
	preload("res://assets/sprites/world/fence_front_9.svg"),
]
## Ile pikseli tekstury plotu wystaje PONIZEJ linii, na ktorej stoi sprajt.
const FENCE_FOOT := 6.0
## 13.0.2: boki wybiegu w stylu poziomu plotu (tools/gen_fence.py).
const FENCE_SIDES := [
	preload("res://assets/sprites/world/fence_side_0.svg"),
	preload("res://assets/sprites/world/fence_side_1.svg"),
	preload("res://assets/sprites/world/fence_side_2.svg"),
	preload("res://assets/sprites/world/fence_side_3.svg"),
	preload("res://assets/sprites/world/fence_side_4.svg"),
	preload("res://assets/sprites/world/fence_side_5.svg"),
	preload("res://assets/sprites/world/fence_side_6.svg"),
	preload("res://assets/sprites/world/fence_side_7.svg"),
	preload("res://assets/sprites/world/fence_side_8.svg"),
	preload("res://assets/sprites/world/fence_side_9.svg"),
]
## Tylny plot (podstawa na y=888) i boki (x=50 i x=1030, od y=850).
const FENCE_BACK_BASE := 888.0
const FENCE_SIDE_TOP := 850.0
const FENCE_SIDE_XS := [50.0, 1030.0]
## 13.0.2 (wlasciciel 27.11): wiecej krzakow na wolnej trawie - ozdoba,
## lis z nich nie wychodzi (tylko BUSHES).
const EXTRA_BUSHES := [Vector2(425, 2330), Vector2(655, 2330), Vector2(300, 2390),
		Vector2(780, 2390), Vector2(30, 1990), Vector2(1050, 1990)]

## 13.5.0 (wlasciciel 29.11, ZADANIA E1): kazdy z 10 poziomow kurnika,
## magazynu i inkubatora ma wlasny rysunek pasujacy do nazwy (tools/gen_levels.py).
const BUILDING_LOOKS := {
	"Coop": "coop",
	"Incubator": "incubator",
	"Storage": "storage",
}
var _look_cache := {}
const LOOK_LEVELS := 12


func _building_look(prefix: String, level: int) -> Texture2D:
	# 15.4 (MG1): 12 poziomow kurnika, magazynu i inkubatora (rysunki l0..l11).
	var key := "%s_l%d" % [prefix, clampi(level, 0, LOOK_LEVELS - 1)]
	if not _look_cache.has(key):
		_look_cache[key] = load("res://assets/sprites/buildings/%s.svg" % key)
	return _look_cache[key]

var _sync_left := 0.0
## Obszar, po ktorym chodza kury. Czytany z balance.json, zeby symulacja
## (kladzie zwloki) i scena uzywaly tych samych wspolrzednych.
var _run := Rect2()

var _dog: FarmDog = null

@onready var _objects: Node2D = $Objects
@onready var _decals: Node2D = $Decals


func _ready() -> void:
	_run = Simulation.run_area()
	get_viewport().size_changed.connect(_center_world)
	Events.fox_lurking.connect(_on_fox_lurking)
	Events.fox_arrived.connect(_on_fox_arrived)
	Events.fox_repelled.connect(_on_fox_repelled)
	Events.fox_dog_rush.connect(_on_fox_dog_rush)
	Events.paruvex_arrived.connect(_on_paruvex_arrived)
	# 14.5.0 (UR1): dekoracje urodzinowe i paczka (widoczne tylko w czasie eventu).
	var birthday := BirthdayLayer.new()
	birthday.name = "Birthday"
	add_child(birthday)
	# 14.8.0 (SW1): swieta - Mikolaj, paczka, tajemnicze jaja, smoki i jednorozce.
	var xmas := XmasLayer.new()
	xmas.name = "Xmas"
	add_child(xmas)
	# 14.7.0 (PZ1): pozar budynku - ogien, dym, 998, woz strazacki.
	var fire := FireLayer.new()
	fire.name = "Fire"
	add_child(fire)
	_center_world()
	_sync_night()
	_sync_livestock()
	_sync_dog()
	_sync_buildings()


func _process(delta: float) -> void:
	_parade_tick(delta)
	_sync_left -= delta
	if _sync_left <= 0.0:
		_sync_left = SYNC_SECONDS
		_sync_night()
		_sync_livestock()
		_sync_dog()
		_sync_buildings()


func _center_world() -> void:
	position.y = (get_viewport_rect().size.y - WORLD_HEIGHT) * 0.5


## 13.0: noc wedlug slonca nad Polska - kury i piskleta spia w kurniku
## (znikaja z wybiegu), a cala farma ciemnieje na granatowo.
var night := false


func _sync_night() -> void:
	var now := Daylight.is_night_now()
	if now == night:
		return
	night = now
	modulate = Color(0.55, 0.6, 0.85) if night else Color.WHITE
	_sync_livestock()
	_sync_dog_night()


## 13.8.0 (wlasciciel 29.11): w nocy pies spi - znika z podworka.
func _sync_dog_night() -> void:
	if _dog != null and is_instance_valid(_dog):
		_dog.visible = not night


# --- 13.4.0: pochod kur (wlasciciel 29.11) ------------------------------

## Najwiecej kur naraz na trasie (razem z chorymi na wybiegu).
const PARADE_MAX := 40
## Drzwi kurnika w ukladzie wezla Coop (rysunki kurnika maja je w tym samym
## miejscu na kazdym poziomie): wewnetrzny luk x -44..0, y -108..-52.
const DOOR_LEFT := -44.0
const DOOR_RIGHT := 0.0
const DOOR_TOP := -108.0
const DOOR_BOTTOM := -52.0
## Gdzie kura pojawia sie i znika (u stop rampy, przed kurnikiem).
const DOOR_FOOT := Vector2(268.0, 808.0)
## Furtka w polnocnym plocie wybiegu.
const GATE := Vector2(540.0, 905.0)

var _parade_route := PackedVector2Array()
var _parade_cum := PackedFloat32Array()
var _parade_cursor := 0
var _parade_wait := 0.0
var _parade_started := false
var _parade_budget := PARADE_MAX
var _parade_state: FarmState = null
## Najmniejszy odstep miedzy kurami wychodzacymi z kurnika (s).
const PARADE_GAP := 1.1
var _door_open := false
var _door_hinge: Node2D = null


## Trasa pochodu: od drzwi kurnika przez furtke, waz po calym wybiegu
## (trzy nawroty) i z powrotem do kurnika.
func _build_parade_route() -> void:
	var r := _run
	var left := r.position.x + 45.0
	var right := r.end.x - 45.0
	var top := r.position.y + 30.0
	var bottom := r.end.y - 30.0
	var h := (bottom - top) / 3.0
	var pts := PackedVector2Array([
		DOOR_FOOT, Vector2(DOOR_FOOT.x + 120.0, 850.0), GATE,
		Vector2(GATE.x, top), Vector2(right, top), Vector2(right, top + h),
		Vector2(left, top + h), Vector2(left, top + 2.0 * h), Vector2(right, top + 2.0 * h),
		Vector2(right, bottom), Vector2(left, bottom), Vector2(left, top + 20.0),
		Vector2(GATE.x - 40.0, top + 20.0), GATE, Vector2(DOOR_FOOT.x + 120.0, 850.0), DOOR_FOOT])
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i - 1].distance_to(pts[i]))
	_parade_route = pts
	_parade_cum = cum


## Droga z wybiegu do kurnika na noc.
func _home_points() -> PackedVector2Array:
	return PackedVector2Array([Vector2(GATE.x, _run.position.y + 30.0), GATE,
			Vector2(DOOR_FOOT.x + 120.0, 850.0), DOOR_FOOT])


func _parade_nodes() -> Array[FarmChicken]:
	var out: Array[FarmChicken] = []
	for child in _objects.get_children():
		var hen := child as FarmChicken
		if hen != null and hen.in_parade and not hen.leaving:
			out.append(hen)
	return out


func _parade_tick(delta: float) -> void:
	if Game.state == null:
		return
	if _parade_route.is_empty():
		_build_parade_route()
	_ensure_coop_door()
	var nodes := _parade_nodes()
	# Kura sprzedana, zjedzona albo chora schodzi z trasy (chora krazy po
	# wybiegu osobno, patrz _sync_livestock).
	var alive := {}
	for hen: Chicken in Game.state.chickens:
		if not hen.sick:
			alive[hen.get_instance_id()] = true
	for node in nodes:
		if node.data == null or not alive.has(node.data.get_instance_id()):
			node.leave()
	if night:
		for node in _parade_nodes():
			node.go_home(_home_points())
		_set_door(not _parade_nodes().is_empty())
		_parade_started = false
		return
	_set_door(true)
	var healthy: Array[Chicken] = []
	for hen: Chicken in Game.state.chickens:
		if not hen.sick:
			healthy.append(hen)
	if healthy.is_empty():
		return
	var lap := _parade_cum[_parade_cum.size() - 1]
	var slots := mini(healthy.size(), _parade_budget)
	var on_route := {}
	for node in _parade_nodes():
		on_route[node.data.get_instance_id()] = true
	# Nowy stan gry (wczytanie, nowa ferma) - trasa od nowa.
	if _parade_state != Game.state:
		_parade_state = Game.state
		_parade_started = false
	# Po wczytaniu gry w dzien (albo gdy trasa opustoszala) trasa od razu
	# jest pelna, a nie pusta przez dwie minuty.
	if not _parade_started or on_route.is_empty():
		_parade_started = true
		for k in slots:
			var hen: Chicken = healthy[(_parade_cursor + k) % healthy.size()]
			if on_route.has(hen.get_instance_id()):
				continue
			_spawn_parade(hen, lap * (1.0 - float(k + 1) / float(slots + 1)))
		_parade_cursor = (_parade_cursor + slots) % healthy.size()
		_parade_wait = PARADE_GAP
		return
	# Kura, ktora weszla do kurnika (albo nowa, kupiona), wychodzi znow
	# drzwiami - kolejna z kolejki, co najmniej PARADE_GAP s po poprzedniej.
	_parade_wait -= delta
	if _parade_wait > 0.0 or on_route.size() >= slots:
		return
	for tries in healthy.size():
		var hen: Chicken = healthy[_parade_cursor % healthy.size()]
		_parade_cursor = (_parade_cursor + 1) % healthy.size()
		if not on_route.has(hen.get_instance_id()):
			_spawn_parade(hen, 0.0)
			_parade_wait = PARADE_GAP
			return


func _spawn_parade(hen: Chicken, start: float) -> void:
	var node: FarmChicken = CHICKEN_SCENE.instantiate()
	_objects.add_child(node)
	node.setup_parade(hen, _parade_route, _parade_cum, start)


## Drzwi kurnika: ciemny otwor i skrzydlo na zawiasie z lewej. Rano
## otwieraja sie, kury wychodza; wieczorem zamykaja sie po ostatniej.
func _ensure_coop_door() -> void:
	if _door_hinge != null and is_instance_valid(_door_hinge):
		return
	var coop := _objects.get_node_or_null("Coop") as Node2D
	if coop == null:
		return
	var arch := PackedVector2Array()
	var cx := (DOOR_LEFT + DOOR_RIGHT) * 0.5
	var radius := (DOOR_RIGHT - DOOR_LEFT) * 0.5
	var spring := DOOR_TOP + radius
	arch.append(Vector2(DOOR_LEFT, DOOR_BOTTOM))
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		arch.append(Vector2(cx + cos(a) * radius, spring + sin(a) * radius))
	arch.append(Vector2(DOOR_RIGHT, DOOR_BOTTOM))
	var hole := Polygon2D.new()
	hole.name = "DoorHole"
	hole.polygon = arch
	hole.color = Color("#2A170B")
	coop.add_child(hole)
	_door_hinge = Node2D.new()
	_door_hinge.name = "DoorHinge"
	_door_hinge.position = Vector2(DOOR_LEFT, 0.0)
	coop.add_child(_door_hinge)
	var leaf := Polygon2D.new()
	leaf.name = "DoorLeaf"
	var moved := PackedVector2Array()
	for p in arch:
		moved.append(p - Vector2(DOOR_LEFT, 0.0))
	leaf.polygon = moved
	leaf.color = Color("#B07A45")
	_door_hinge.add_child(leaf)
	for x: float in [11.0, 22.0, 33.0]:
		var plank := Line2D.new()
		plank.width = 2.0
		plank.default_color = Color("#7E5128")
		plank.points = PackedVector2Array([Vector2(x, DOOR_TOP + 6.0), Vector2(x, DOOR_BOTTOM)])
		_door_hinge.add_child(plank)
	var knob := Polygon2D.new()
	knob.color = Color("#5A3A1A")
	knob.polygon = PackedVector2Array([Vector2(36, -82), Vector2(40, -82), Vector2(40, -78), Vector2(36, -78)])
	_door_hinge.add_child(knob)
	_door_open = false


func _set_door(open: bool) -> void:
	if _door_hinge == null or not is_instance_valid(_door_hinge) or open == _door_open:
		return
	_door_open = open
	create_tween().tween_property(_door_hinge, "scale:x", 0.12 if open else 1.0, 0.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Czy drzwi kurnika sa otwarte (do testow).
func coop_door_open() -> bool:
	return _door_open


## Doprowadza scene do zgodnosci ze stanem gry.
func _sync_livestock() -> void:
	if Game.state == null:
		return
	var healthy := {}
	var sick := {}
	var healthy_roosters := {}
	var sick_roosters := {}
	for hen: Chicken in Game.state.chickens:
		var bucket := {}
		if hen.is_rooster:
			bucket = sick_roosters if hen.sick else healthy_roosters
		else:
			bucket = sick if hen.sick else healthy
		bucket[hen.breed_id] = int(bucket.get(hen.breed_id, 0)) + 1
	var cap := int(GameData.balance().get("run", {}).get("max_visible_hens", 26))
	if night:
		healthy = {}
		sick = {}
		healthy_roosters = {}
		sick_roosters = {}
	# Chore kury pokazujemy zawsze — to one wymagaja reakcji gracza. Koguty tez
	# zawsze: jest ich po jednym na rase, a od nich zalezy, czy stado niesie.
	var shown_sick := sick
	_sync_animals(false, true, shown_sick, false)
	_sync_animals(false, true, sick_roosters, true)
	# 13.4.0: zdrowe kury i koguty ida w pochodzie (_parade_tick) - stare,
	# wedrujace wezly zdrowych znikaja.
	_sync_animals(false, false, {}, true)
	_sync_animals(false, false, {}, false)
	_parade_budget = maxi(1, PARADE_MAX - _total(shown_sick) - _total(sick_roosters))
	_sync_animals(true, false, {} if night else _clamp_visible(_chicks_by_breed(false), maxi(4, cap / 3)), false)
	# 13.8.0 (Z3): chore pisklęta - osobne wezly z oznaczeniem choroby.
	_sync_animals(true, true, {} if night else _chicks_by_breed(true), false)
	_sync_eggs(Game.ground_eggs_by_breed())
	_sync_corpses()


func _total(counts: Dictionary) -> int:
	var sum := 0
	for value: int in counts.values():
		sum += value
	return sum


## Przy duzym stadzie nie stawiamy wszystkiego — wybieg ma 1080 px szerokosci,
## a 150 kur to kasza. Liczby skalujemy proporcjonalnie, zostawiajac po jednej
## sztuce kazdej rasy, zeby zadna nie zniknela z widoku.
func _clamp_visible(counts: Dictionary, budget: int) -> Dictionary:
	var total := _total(counts)
	if total <= budget or total == 0:
		return counts
	var scaled := {}
	var used := 0
	for breed_id: String in counts:
		var share := int(floor(float(counts[breed_id]) * budget / total))
		scaled[breed_id] = maxi(1, share)
		used += int(scaled[breed_id])
	# Po zaokragleniu w gore moze wyjsc wiecej, niz wolno — scinamy nadwyzke.
	for breed_id: String in scaled:
		while used > budget and int(scaled[breed_id]) > 1:
			scaled[breed_id] = int(scaled[breed_id]) - 1
			used -= 1
	return scaled


func _chicks_by_breed(sick: bool) -> Dictionary:
	var counts := {}
	for chick: Chick in Game.state.chicks:
		if chick.sick != sick:
			continue
		counts[chick.breed_id] = int(counts.get(chick.breed_id, 0)) + 1
	return counts


## Ustawia liczbe kur (piskląt, chorych kur) kazdej rasy zgodnie ze stanem gry.
func _sync_animals(chicks: bool, sick: bool, wanted: Dictionary, roosters: bool) -> void:
	var present := {}
	for child in _objects.get_children():
		var animal := child as FarmChicken
		if animal == null or animal.is_chick != chicks or animal.is_sick != sick \
				or animal.is_rooster != roosters or animal.leaving or animal.in_parade:
			continue
		present[animal.breed_id] = int(present.get(animal.breed_id, 0)) + 1

	for breed_id: String in wanted:
		var missing := int(wanted[breed_id]) - int(present.get(breed_id, 0))
		for i in maxi(missing, 0):
			# Kura, ktora wlasnie zachorowala, ma zostac na swoim miejscu —
			# przestawiamy jej znacznik, zamiast podmieniac caly wezel.
			if not _flip_existing(breed_id, chicks, not sick, sick, roosters):
				_add_animal(breed_id, chicks, sick, roosters)

	for breed_id: String in present:
		var extra := int(present[breed_id]) - int(wanted.get(breed_id, 0))
		for i in maxi(extra, 0):
			_remove_animal(breed_id, chicks, sick, roosters)


## Przerabia zdrowa kure na chora bez podmiany wezla, zeby zostala na swoim
## miejscu na wybiegu.
##
## Tylko w te strone. Wczesniej dzialalo w obie i chore kury nigdy sie nie
## pokazywaly: najpierw uzgadnialismy chore (zdrowy wezel stawal sie chory),
## a zaraz potem uzgadnialismy zdrowe, ktorych nagle brakowalo — i ten sam
## wezel wracal do zdrowia. Wyzdrowienie obsluguje zwykle dodanie i usuniecie.
func _flip_existing(breed_id: String, chicks: bool, from_sick: bool, to_sick: bool,
		roosters: bool) -> bool:
	if chicks or from_sick == to_sick or not to_sick:
		return false
	for child in _objects.get_children():
		var animal := child as FarmChicken
		if animal == null or animal.leaving or animal.is_chick or animal.is_rooster != roosters \
				or animal.in_parade:
			continue
		if animal.breed_id == breed_id and animal.is_sick == from_sick:
			animal.set_sick(to_sick)
			return true
	return false


func _add_animal(breed_id: String, chick: bool, sick: bool = false, rooster: bool = false) -> void:
	var node: FarmChicken = CHICKEN_SCENE.instantiate()
	_objects.add_child(node)
	node.setup(breed_id, _run, chick, sick, rooster)


func _remove_animal(breed_id: String, chick: bool, sick: bool, rooster: bool = false) -> void:
	for child in _objects.get_children():
		var animal := child as FarmChicken
		if animal == null or animal.leaving or animal.in_parade:
			continue
		if animal.breed_id == breed_id and animal.is_chick == chick and animal.is_sick == sick \
				and animal.is_rooster == rooster:
			animal.leave()
			return


## Jaja na wybiegu, osobno dla kazdej rasy — od rasy zalezy cena jajka.
func _sync_eggs(wanted: Dictionary) -> void:
	var present := {}
	for child in _objects.get_children():
		var egg := child as GroundEgg
		if egg == null or egg.collected:
			continue
		if not present.has(egg.breed_id):
			present[egg.breed_id] = [] as Array[Node]
		present[egg.breed_id].append(egg)

	for breed_id: String in wanted:
		var have: Array = present.get(breed_id, [])
		for i in maxi(int(wanted[breed_id]) - have.size(), 0):
			var node: GroundEgg = EGG_SCENE.instantiate()
			_objects.add_child(node)
			node.setup(breed_id, _egg_position())

	for breed_id: String in present:
		var extra: int = present[breed_id].size() - int(wanted.get(breed_id, 0))
		for i in maxi(extra, 0):
			present[breed_id][i].queue_free()


## Zwloki lezace na wybiegu. Pozycje trzyma stan gry, zeby po wznowieniu gry
## lezaly tam, gdzie gracz je zostawil.
func _sync_corpses() -> void:
	var nodes := {}
	for child in _objects.get_children():
		var corpse := child as FarmCorpse
		if corpse != null:
			nodes[corpse.get_instance_id()] = corpse
	var seen := {}
	for data: Corpse in Game.state.corpses:
		var found: FarmCorpse = null
		for corpse: FarmCorpse in nodes.values():
			if corpse.data == data:
				found = corpse
				break
		if found == null:
			found = CORPSE_SCENE.instantiate()
			_objects.add_child(found)
			found.setup(data)
		found.refresh()
		seen[found.get_instance_id()] = true
	for id: int in nodes:
		if not seen.has(id):
			nodes[id].queue_free()


## Krzaki, z ktorych wychodzi lis, i punkty pod plotem. Dwa krzaki na
## polnoc od wybiegu (miedzy budynkami) i dwa na poludnie (przy magazynie
## i sklepie). Polnocny plot jest narysowany na trawie, poludniowy to sprajt
## FenceFront - stad rozne wysokosci.
## 14.2.0 (K1, wlasciciel 30.11): nowe krzaki u gory miedzy budynkami
## i na dole przy sciezce - lis chowa sie tez w nich (tworzone w kodzie).
const BUSHES := ["BushLeftTop", "BushRightTop", "BushLeftBottom", "BushRightBottom",
		"BushTopMidLeft", "BushTopMidRight", "BushPathLeft", "BushPathRight"]
const NEW_FOX_BUSHES := {
	"BushTopMidLeft": Vector2(440, 590), "BushTopMidRight": Vector2(565, 565),
	"BushPathLeft": Vector2(400, 1700), "BushPathRight": Vector2(690, 1665),
}


## Dla kazdego krzaka: gdzie lis sie chowa, pod ktorym miejscem plotu staje
## i gdzie laduje po przeskoczeniu. Wspolrzedne swiata farmy.
func _fox_routes() -> Array[Dictionary]:
	var routes: Array[Dictionary] = []
	var fence_front := $Objects.get_node_or_null("FenceFront") as Node2D
	var south_y := (fence_front.position.y if fence_front != null else _run.end.y + 58.0) + 34.0
	var north_y := _run.position.y - 125.0
	for bush_name: String in BUSHES:
		var bush := $Objects.get_node_or_null(bush_name) as Node2D
		if bush == null:
			continue
		var left := bush.position.x < _run.get_center().x
		var north := bush.position.y < _run.get_center().y
		var side := 1.0 if left else -1.0
		# Lis stoi tuz ZA krzakiem (mniejsze y = rysowany pod nim), z pyskiem
		# wystajacym w strone wybiegu. Znad krzaka widac uszy.
		var hide := Vector2(bush.position.x + side * 26.0, bush.position.y - 8.0)
		var fence_x := bush.position.x + side * randf_range(200.0, 330.0)
		var fence := Vector2(fence_x, north_y if north else south_y)
		var inside := Vector2(fence_x + side * randf_range(30.0, 90.0),
				_run.position.y + 40.0 if north else _run.end.y - 45.0)
		routes.append({"bush": hide, "fence": fence, "inside": inside})
	return routes


## 13.2.0 (wlasciciel 29.11): krzaki sa klikalne. Klik trzesie krzakiem;
## jesli siedzi w nim lis - wyskakuje na widok. Dziala tez na ozdobnych
## krzakach (tam lisa nigdy nie ma).
const BUSH_TAP_RADIUS := 105.0
var _bush_touch := -1
var _bush_touch_at := Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed:
		_bush_touch = touch.index
		_bush_touch_at = touch.position
		return
	if touch.index != _bush_touch or touch.position.distance_to(_bush_touch_at) > 30.0:
		return
	_bush_touch = -1
	var world: Vector2 = _objects.get_global_transform_with_canvas().affine_inverse() * touch.position
	# Lis na widoku ma pierwszenstwo - jego klika sie palcem, nie krzak.
	var fox := _current_fox()
	if fox != null and fox.is_flushed() and fox.position.distance_to(world) < 90.0:
		return
	var bush := _bush_at(world)
	if bush == null:
		return
	get_viewport().set_input_as_handled()
	tap_bush(bush)


## Krzak (lisowy albo ozdobny) pod punktem swiata farmy.
func _bush_at(world: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := BUSH_TAP_RADIUS
	for child in _objects.get_children():
		var n := child as Node2D
		if n == null or not (BUSHES.has(String(n.name)) or String(n.name).begins_with("Shrub")):
			continue
		var center := n.position + Vector2(0.0, -55.0) * n.scale.y
		var d := center.distance_to(world)
		if d < best_d * maxf(0.8, n.scale.y):
			best_d = d
			best = n
	return best


## Trzesie krzakiem i wyplasza lisa, jesli tam siedzi. Zwraca true, gdy lis
## wyskoczyl.
func tap_bush(bush: Node2D) -> bool:
	if not bush.has_meta("shaking") or not bool(bush.get_meta("shaking")):
		bush.set_meta("shaking", true)
		var shake := create_tween()
		for angle: float in [0.09, -0.08, 0.06, -0.04, 0.0]:
			shake.tween_property(bush, "rotation", angle, 0.06)
		shake.tween_callback(func() -> void: bush.set_meta("shaking", false))
	var fox := _current_fox()
	if fox == null:
		return false
	# Lis chowa sie tuz za krzakiem (patrz _fox_routes: +-26 px w bok).
	if fox.hides_at(bush.position, 60.0):
		return fox.flush()
	return false


## Pies rzuca sie na lisa w krzakach - naprawde biegnie za nim.
func _on_fox_dog_rush() -> void:
	var fox := _current_fox()
	if _dog == null or not is_instance_valid(_dog):
		return
	if fox == null:
		for node in _objects.get_children():
			if node is FarmFox and (node as FarmFox).phase == FarmFox.Phase.LEAVE:
				fox = node
	if fox != null:
		_dog.chase(fox, _run)


func _current_fox() -> FarmFox:
	for node in _objects.get_children():
		var fox := node as FarmFox
		if fox != null and fox.phase != FarmFox.Phase.DEAD \
				and fox.phase != FarmFox.Phase.LEAVE and fox.phase != FarmFox.Phase.TURN_BACK:
			return fox
	return null


func _new_fox() -> FarmFox:
	var fox: FarmFox = FOX_SCENE.instantiate()
	_objects.add_child(fox)
	fox.set_decals(_decals)
	return fox


## Lis wyszedl z krzakow. Pokazujemy go za losowym krzakiem; za `seconds`
## sekund stanie pod plotem i symulacja zdecyduje, czy wejdzie.
func _on_fox_lurking(seconds: float) -> void:
	if _current_fox() != null:
		return
	var routes := _fox_routes()
	if routes.is_empty():
		return
	var route: Dictionary = routes[randi() % routes.size()]
	var approach := float(GameData.balance().get("fox", {}).get("approach_seconds", 4.0))
	_new_fox().lurk(_run, route["bush"], route["fence"], route["inside"], routes,
			seconds, approach)


## Lis wszedl na wybieg. Jesli czail sie w krzakach - przeskakuje plot.
## Jesli nie (np. sygnal po wczytaniu gry) - pojawia sie pod plotem i skacze.
## Na wybiegu moze byc najwyzej JEDEN lis (wlasciciel mial kiedys trzy).
func _on_fox_arrived(_count: int, seconds: float) -> void:
	var fox := _current_fox()
	if fox != null and fox.phase == FarmFox.Phase.HUNT:
		return
	if fox == null:
		var routes := _fox_routes()
		if routes.is_empty():
			return
		var route: Dictionary = routes[randi() % routes.size()]
		fox = _new_fox()
		fox.stand_at_fence(_run, route["fence"], route["inside"], routes)
	# 13.0.4 (ZADANIA A4/E1c): w nocy kury spia w kurniku - lis wchodzi
	# tam, a nie biega po pustym wybiegu.
	_sync_night()
	fox.night_raid = night
	fox.coop_door = coop_door()
	fox.enter_run(seconds)
	# Gluchy kundel w ogole nie rusza - spi pod kurnikiem.
	# 13.8.0: w nocy pies spi (niewidoczny) - nie rusza na lisa.
	if _dog != null and not Game.state.dog_off_visit and not night:
		_dog.chase(fox, _run)


## Drzwi kurnika (swiat farmy) - tu lis i pies wchodza w nocy.
func coop_door() -> Vector2:
	var coop := $Objects.get_node_or_null("Coop") as Node2D
	if coop == null:
		return Vector2.ZERO
	return coop.position + Vector2(-20.0, 0.0)


## Pies pojawia sie na podworku, gdy tylko gracz go kupi, i znika razem
## z farma, na ktorej go nie ma. Wlasciciel kupil psa i go nie zobaczyl —
## bo wczesniej pies istnial wylacznie jako liczba w panelu.
func _sync_dog() -> void:
	if Game.state == null:
		return
	var powinien := Game.state.dog_level > 0
	if powinien == (_dog != null and is_instance_valid(_dog)):
		if _dog != null and is_instance_valid(_dog):
			_dog.show_breed(Game.state.dog_level)
		return
	if powinien:
		_dog = DOG_SCENE.instantiate()
		_dog.position = DOG_HOME
		_objects.add_child(_dog)
		_dog.show_breed(Game.state.dog_level)
		_dog.visible = not night
	elif _dog != null:
		_dog.queue_free()
		_dog = null


## Sprzatanie po wczytaniu gry: zaden lis nie przezywa przeladowania.
func clear_foxes() -> void:
	for node in _objects.get_children():
		if node is FarmFox:
			node.queue_free()


## Plot zawrocil lisa. Jesli lis stoi pod plotem - drapie i wraca w krzaki.
## Jesli nie bylo go widac (np. po powrocie do gry), pokazujemy krotka
## scenke: lis podchodzi pod plot i odchodzi. Bez tego zakup plotu wyglada,
## jakby nic nie zmienil.
func _on_fox_repelled() -> void:
	var fox := _current_fox()
	if fox != null:
		fox.repel()
		return
	var routes := _fox_routes()
	if routes.is_empty():
		return
	var route: Dictionary = routes[randi() % routes.size()]
	fox = _new_fox()
	fox.lurk(_run, route["bush"], route["fence"], route["inside"], routes, 2.2, 1.6)
	fox.repel()


## Jajko pojawia sie obok losowej kury, a bez stada — gdziekolwiek na wybiegu.
func _egg_position() -> Vector2:
	var hens: Array[Node] = []
	for child in _objects.get_children():
		var animal := child as FarmChicken
		if animal != null and not animal.is_chick:
			hens.append(animal)
	if hens.is_empty():
		return Vector2(
			randf_range(_run.position.x, _run.end.x),
			randf_range(_run.position.y, _run.end.y))
	var hen: Node2D = hens[randi() % hens.size()]
	var spot := hen.position + Vector2(randf_range(-80.0, 80.0), randf_range(-24.0, 40.0))
	return Vector2(
		clampf(spot.x, _run.position.x, _run.end.x),
		clampf(spot.y, _run.position.y, _run.end.y))


## Tylny plot, boki i dodatkowe krzaki - tworzone raz, w kodzie.
func _ensure_fence_parts() -> void:
	if $Objects.has_node("FenceBack"):
		return
	var back := Sprite2D.new()
	back.name = "FenceBack"
	back.centered = false
	back.position = Vector2(0, FENCE_BACK_BASE)
	$Objects.add_child(back)
	# 14.0: plot tez sie buduje - tabliczka "Budowa" przy bramie.
	var front := $Objects.get_node_or_null("FenceFront") as Node2D
	if front != null:
		_sync_construction(front, "guard")
		var fence_sign := front.get_node_or_null("BuildSign") as Node2D
		if fence_sign != null:
			# Plot nie jest wysrodkowany (x = 0) - tabliczka nad brama.
			fence_sign.position = Vector2(540.0 - 200.0, -260.0)
	for i in FENCE_SIDE_XS.size():
		var side := Sprite2D.new()
		side.name = "FenceSide%d" % i
		side.centered = false
		side.position = Vector2(float(FENCE_SIDE_XS[i]) - 24.0, FENCE_SIDE_TOP)
		$Objects.add_child(side)
	var bush_tex: Texture2D = ($Objects/BushLeftTop as Sprite2D).texture
	for bush_name: String in NEW_FOX_BUSHES:
		if $Objects.has_node(bush_name):
			continue
		var fox_bush := Sprite2D.new()
		fox_bush.name = bush_name
		fox_bush.texture = bush_tex
		fox_bush.centered = false
		fox_bush.offset = Vector2(-85, -104)
		fox_bush.position = NEW_FOX_BUSHES[bush_name]
		fox_bush.scale = Vector2.ONE * 0.85
		$Objects.add_child(fox_bush)
	for i in EXTRA_BUSHES.size():
		var bush := Sprite2D.new()
		bush.name = "Shrub%d" % i
		bush.texture = bush_tex
		bush.centered = false
		bush.offset = Vector2(-85, -104)
		bush.position = EXTRA_BUSHES[i]
		bush.scale = Vector2.ONE * (0.8 if i % 2 == 0 else 0.95)
		$Objects.add_child(bush)


## Ustawia wyglad plotu i budynkow pod aktualne poziomy rozbudowy. Tanie:
## przypisanie tej samej tekstury drugi raz nic nie kosztuje, wiec mozna to
## wolac z tym samym rytmem co reszte synchronizacji sceny.
func _sync_buildings() -> void:
	if Game.state == null:
		return
	_ensure_fence_parts()
	var fence_level := clampi(Game.state.guard_level, 0, FENCES.size() - 1)
	for fence_name: String in ["FenceFront", "FenceBack"]:
		var fence := $Objects.get_node_or_null(fence_name) as Sprite2D
		if fence == null:
			continue
		var want: Texture2D = FENCES[fence_level]
		if fence.texture != want:
			fence.texture = want
			# Sprajt nie jest wysrodkowany, wiec wyzsza tekstura sama by
			# urosla w dol i zaklaby trawe. Przesuwamy ja o jej wysokosc.
			fence.offset.y = -(want.get_height() - FENCE_FOOT)
	for i in FENCE_SIDE_XS.size():
		var side := $Objects.get_node_or_null("FenceSide%d" % i) as Sprite2D
		if side != null and side.texture != FENCE_SIDES[fence_level]:
			side.texture = FENCE_SIDES[fence_level]
	for node_name: String in BUILDING_LOOKS:
		var building := $Objects.get_node_or_null(node_name)
		if building == null:
			continue
		var sprite := building.get_node_or_null("Sprite") as Sprite2D
		if sprite == null:
			continue
		var level := Game.state.building_level(String(building.building_id))
		var texture := _building_look(String(BUILDING_LOOKS[node_name]), level)
		if sprite.texture != texture:
			sprite.texture = texture
		# 14.7.0 (PZ1): budynek po pozarze - osmalony (spalony: prawie czarny).
		var tint := Color.WHITE
		match Game.state.ruin_of(String(building.building_id)):
			"damaged":
				tint = Color(0.55, 0.5, 0.45)
			"burned":
				tint = Color(0.28, 0.25, 0.23)
		if Game.state.is_burning(String(building.building_id)):
			tint = Color(1.0, 0.8, 0.7)
		sprite.modulate = tint
		_sync_construction(building, String(building.building_id))


## Tabliczka "Budowa 12:34" z paskiem postepu na budynku, ktory sie
## rozbudowuje (od 12.19 rozbudowa trwa od 5 minut do godziny zegara).
func _sync_construction(building: Node2D, building_id: String) -> void:
	var board := building.get_node_or_null("BuildSign") as Node2D
	if not Game.state.is_building(building_id):
		if board != null:
			board.queue_free()
		return
	if board == null:
		board = _make_build_sign()
		building.add_child(board)
	# 15.3.0 (RB2): na tabliczce tez CO sie buduje ("Płot: budowa 70:21:14") -
	# plot rozbudowuje sie z okna kurnika, a pasek stoi przy bramie.
	(board.get_node("Box/Rows/Label") as Label).text = tr("FARM_BUILD_SIGN_NAMED") \
			% [tr("BUILD_WHAT_" + building_id.to_upper()), NumberFormat.clock(Game.state.construction_left(building_id))]
	(board.get_node("Box/Rows/Bar") as ProgressBar).value = \
			Game.state.construction_progress(building_id)


func _make_build_sign() -> Node2D:
	var board := Node2D.new()
	board.name = "BuildSign"
	board.z_index = 60
	board.position = Vector2(-200, -250)
	var box := PanelContainer.new()
	box.name = "Box"
	var style := StyleBoxFlat.new()
	style.bg_color = Color("FFF6E2")
	style.border_color = Color("8A6A55")
	style.set_border_width_all(5)
	style.set_corner_radius_all(22)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.2)
	style.shadow_size = 6
	box.add_theme_stylebox_override("panel", style)
	box.custom_minimum_size = Vector2(400, 0)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	var label := Label.new()
	label.name = "Label"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_color_override("font_color", Color("5C4030"))
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("EFE3CC")
	back.set_corner_radius_all(11)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("E8A94A")
	fill.set_corner_radius_all(11)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	rows.add_child(label)
	rows.add_child(bar)
	box.add_child(rows)
	board.add_child(box)
	# Lekkie bujanie - tabliczka "zyje", widac, ze cos sie dzieje.
	var bob := board.create_tween().set_loops()
	bob.tween_property(board, "rotation", 0.03, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(board, "rotation", -0.03, 0.9).set_trans(Tween.TRANS_SINE)
	return board


## 14.2.0 (A13): furgonetka Paruvex wjezdza na wybieg, staje, "wciaga"
## zwloki (Game.paruvex_collect po Game.PARUVEX_DRIVE_SECONDS) i odjezdza.
func _on_paruvex_arrived() -> void:
	var van := ParuvexVan.new()
	van.name = "ParuvexVan"
	van.z_index = 70
	var y := _run.position.y + _run.size.y * 0.55
	van.position = Vector2(_run.position.x - 360.0, y)
	add_child(van)
	var stop := Vector2(_run.position.x + _run.size.x * 0.5, y)
	var tween := create_tween()
	tween.tween_property(van, "position", stop, Game.PARUVEX_DRIVE_SECONDS * 0.8) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 14.9.0 (PV4): stoi i laduje (Game.paruvex_stand_seconds, 5 min).
	tween.tween_interval(maxf(Game.PARUVEX_DRIVE_SECONDS * 0.2 + 0.8,
			Game.paruvex_stand_seconds() - Game.PARUVEX_DRIVE_SECONDS * 0.8))
	tween.tween_property(van, "position", Vector2(_run.end.x + 400.0, y), 1.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(van.queue_free)


class ParuvexVan extends Node2D:
	func _draw() -> void:
		# 15.2.0 (JB1): Zuk z napisem na boku (napis juz NA aucie).
		ParuvexButton.draw_van(self, Vector2(0, -20), 330.0)
