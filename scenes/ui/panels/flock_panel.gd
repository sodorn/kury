class_name FlockPanel
extends Control
## 15.0.0 (KW1, wlasciciel 13.12): STADO - konkretne ptaki jednej rasy z ich
## cechami (sila, uroda, odpornosc), wiekiem i stanem. Na karcie ptaka:
## PARA (para rozplodowa: 1 kogut + 1 kura rasy), ULUBIONY (nie sprzeda sie
## przy sprzedazy "najslabszych") i SPRZEDAJ (Tak / Anuluj).
## Otwierany z panelu kurnika. Lista po PAGE ptakow (stada do ~300).

const PAGE := 30
const SORTS := ["beauty", "strength", "resistance", "age"]
const FILTERS := ["all", "hens", "roosters"]
## 15.0.3 (wlasciciel 14.12): ptak w parze - mocny zielony; ulubiony - zloto.
const PAIR_BG := Color(0.74, 0.89, 0.58)
const PAIR_BORDER := Color(0.27, 0.56, 0.16)
const FAV_BORDER := Color(0.86, 0.62, 0.05)
const STAR_GOLD := Color(1.0, 0.78, 0.1)
const STAR_EDGE := Color(0.6, 0.4, 0.0)
const STAR_OFF := Color(0.75, 0.7, 0.62)


## Gwiazdka rysowana wektorowo (czcionka gry nie ma znakow serca / gwiazdy).
class FavStarIcon extends Control:
	var filled := true

	func _init(size_px: float, is_filled: bool) -> void:
		custom_minimum_size = Vector2(size_px, size_px)
		filled = is_filled
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		var pts := PackedVector2Array()
		for i in 10:
			var rr := r if i % 2 == 0 else r * 0.45
			var a := -PI / 2.0 + i * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, FlockPanel.STAR_GOLD if filled else FlockPanel.STAR_OFF)
		var edge := pts.duplicate()
		edge.append(pts[0])
		draw_polyline(edge, FlockPanel.STAR_EDGE if filled else Color(0.5, 0.45, 0.38), maxf(2.0, r * 0.08), true)

var _sheet: PanelContainer
var _breed_label: Label
var _pair_label: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _more: Button
var _sort_buttons := {}
var _filter_buttons := {}

var _breeds: Array[String] = []
var _breed_index := 0
var _sort := "beauty"
var _filter := "all"
## 15.3.0 (SO2): tylko ulubione w ramach wybranego filtra (gwiazdka obok filtrow).
var _only_fav := false
var _fav_filter_button: Button
## 15.3.0 (PR1): przewijanie listy przeciaganiem w dowolnym miejscu.
const DRAG_START_PX := 14.0
var _drag_down := false
var _drag_from := Vector2.ZERO
var _drag_scroll0 := 0
var _dragged := false
var _shown := PAGE


static func open_in(tree: SceneTree, breed_id: String = "") -> void:
	var panel := tree.get_first_node_in_group("flock_panel") as FlockPanel
	if panel != null:
		panel.open(breed_id)


func _ready() -> void:
	name = "FlockPanel"
	add_to_group("flock_panel")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	Events.resources_changed.connect(func() -> void:
		if visible:
			_refresh())
	Events.pair_refused.connect(_on_pair_refused)


func is_open() -> bool:
	return visible


func open(breed_id: String = "") -> void:
	_breeds = _owned_breeds()
	if _breeds.is_empty():
		Events.notice.emit(tr("FLOCK_EMPTY"))
		return
	_breed_index = maxi(0, _breeds.find(breed_id)) if not breed_id.is_empty() else 0
	_shown = PAGE
	show()
	_refresh()


func close() -> void:
	hide()


func _owned_breeds() -> Array[String]:
	var out: Array[String] = []
	if Game.state == null:
		return out
	for breed: Dictionary in GameData.breeds():
		var id := String(breed.get("id", ""))
		for b: Chicken in Game.state.chickens:
			if b.breed_id == id:
				out.append(id)
				break
	return out


func current_breed() -> String:
	return _breeds[_breed_index] if _breed_index < _breeds.size() else ""


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = 16
	_sheet.offset_right = -16
	_sheet.offset_top = 60
	_sheet.offset_bottom = -40
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("FLOCK_TITLE")
	box.add_child(title)

	var breed_row := HBoxContainer.new()
	breed_row.add_theme_constant_override("separation", 12)
	box.add_child(breed_row)
	var prev := Button.new()
	prev.name = "PrevBreed"
	prev.text = "<"
	prev.custom_minimum_size = Vector2(110, 0)
	prev.pressed.connect(func() -> void: _step_breed(-1))
	breed_row.add_child(prev)
	_breed_label = Label.new()
	_breed_label.name = "Breed"
	_breed_label.theme_type_variation = &"GroupLabel"
	_breed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_breed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	breed_row.add_child(_breed_label)
	var next := Button.new()
	next.name = "NextBreed"
	next.text = ">"
	next.custom_minimum_size = Vector2(110, 0)
	next.pressed.connect(func() -> void: _step_breed(1))
	breed_row.add_child(next)

	_pair_label = Label.new()
	_pair_label.name = "Pair"
	_pair_label.theme_type_variation = &"NoteLabel"
	_pair_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_pair_label)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	box.add_child(filters)
	for key: String in FILTERS:
		var b := Button.new()
		b.name = "Filter_" + key
		b.text = tr("FLOCK_FILTER_" + key.to_upper())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			_filter = key
			_shown = PAGE
			_refresh())
		filters.add_child(b)
		_filter_buttons[key] = b
	_fav_filter_button = Button.new()
	_fav_filter_button.name = "Filter_fav"
	_fav_filter_button.custom_minimum_size = Vector2(96, 0)
	_fav_filter_button.tooltip_text = tr("FLOCK_FILTER_FAV")
	var fstar := FavStarIcon.new(48.0, true)
	fstar.name = "Star"
	fstar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	fstar.offset_left = -24
	fstar.offset_right = 24
	fstar.offset_top = -24
	fstar.offset_bottom = 24
	_fav_filter_button.add_child(fstar)
	_fav_filter_button.pressed.connect(func() -> void:
		_only_fav = not _only_fav
		_shown = PAGE
		_refresh())
	filters.add_child(_fav_filter_button)
	var sorts := HBoxContainer.new()
	sorts.add_theme_constant_override("separation", 8)
	box.add_child(sorts)
	for key: String in SORTS:
		var b := Button.new()
		b.name = "Sort_" + key
		b.text = tr("FLOCK_SORT_" + key.to_upper())
		b.add_theme_font_size_override("font_size", 28)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# 15.0.5 (SO1): drugie dotkniecie zaznaczonego odznacza (bez sortowania).
		b.pressed.connect(func() -> void:
			_sort = "" if _sort == key else key
			_refresh())
		sorts.add_child(b)
		_sort_buttons[key] = b

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_more = Button.new()
	_more.name = "More"
	_more.pressed.connect(func() -> void:
		_shown += PAGE
		_refresh())

	var close_button := Button.new()
	close_button.name = "Close"
	close_button.theme_type_variation = &"PrimaryButton"
	close_button.text = tr("OPTIONS_CLOSE")
	close_button.pressed.connect(close)
	box.add_child(close_button)


## 15.3.0 (PR1): przyciski na kartach zjadaja dotyk, wiec ScrollContainer
## nie przewijal sie palcem. Sledzimy przeciagniecie (mysz; dotyk jest
## emulowany jako mysz) nad lista i sami przewijamy. Po przeciagnieciu
## puszczenie palca nie klika przycisku (_dragged).
func _input(event: InputEvent) -> void:
	if not visible or _scroll == null:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			_dragged = false
			_drag_down = _scroll.get_global_rect().has_point(mb.position)
			_drag_from = mb.position
			_drag_scroll0 = _scroll.scroll_vertical
		else:
			_drag_down = false
	elif event is InputEventMouseMotion and _drag_down:
		var dy := (event as InputEventMouseMotion).position.y - _drag_from.y
		if not _dragged and absf(dy) >= DRAG_START_PX:
			_dragged = true
		if _dragged:
			drag_to(dy)


func drag_to(dy: float) -> void:
	_scroll.scroll_vertical = maxi(0, _drag_scroll0 - int(dy))


func _step_breed(delta: int) -> void:
	if _breeds.is_empty():
		return
	_breed_index = posmod(_breed_index + delta, _breeds.size())
	_shown = PAGE
	_scroll.scroll_vertical = 0
	_refresh()


## Ptaki biezacej rasy po filtrze i sortowaniu (najlepsze na gorze; wiek:
## najmlodsze na gorze).
func sorted_birds() -> Array[Chicken]:
	var birds := Game.birds_of(current_breed())
	var out: Array[Chicken] = []
	for b: Chicken in birds:
		if _filter == "hens" and b.is_rooster:
			continue
		if _filter == "roosters" and not b.is_rooster:
			continue
		if _only_fav and not b.fav:
			continue
		out.append(b)
	var keys := sort_keys(_sort)
	var favs_first := _sort.is_empty()
	out.sort_custom(func(a: Chicken, b: Chicken) -> bool:
		return bird_before(a, b, keys, favs_first))
	return out


## 15.3.0 (SO3, wlasciciel 21.12): kolejnosc porownywanych cech:
## uroda -> uroda, sila, odpornosc; sila -> sila, uroda, odpornosc;
## odpornosc -> odpornosc, sila, uroda. Bez sortowania - uroda, sila, odpornosc.
const SORT_ORDER := {
	"beauty": ["beauty", "strength", "resistance"],
	"strength": ["strength", "beauty", "resistance"],
	"resistance": ["resistance", "strength", "beauty"],
	"age": ["age", "beauty", "strength", "resistance"],
}


static func sort_keys(sort: String) -> Array:
	return (SORT_ORDER.get(sort, SORT_ORDER["beauty"]) as Array).duplicate()


## Czy `a` ma stac przed `b`. Cechy malejaco, wiek - najmlodsze wyzej,
## pelny remis - numer ptaka. Bez sortowania najpierw ulubione.
static func bird_before(a: Chicken, b: Chicken, keys: Array, favs_first: bool) -> bool:
	if favs_first and a.fav != b.fav:
		return a.fav
	for k: String in keys:
		match k:
			"age":
				if not is_equal_approx(a.age, b.age):
					return a.age < b.age
			_:
				var i := {"strength": 0, "beauty": 1, "resistance": 2}[k] as int
				if int(a.traits[i]) != int(b.traits[i]):
					return int(a.traits[i]) > int(b.traits[i])
	return a.id < b.id


func _refresh() -> void:
	if Game.state == null:
		return
	_breeds = _owned_breeds()
	if _breeds.is_empty():
		close()
		return
	_breed_index = clampi(_breed_index, 0, _breeds.size() - 1)
	var breed_id := current_breed()
	_breed_label.text = "%s (%d)" % [tr(String(GameData.breed(breed_id).get("name", ""))),
			Game.birds_of(breed_id).size()]
	_pair_label.text = _pair_text(breed_id)
	_pair_label.add_theme_color_override("font_color",
			PAIR_BORDER if not Game.state.pair_birds(breed_id).is_empty() else Color(0.55, 0.3, 0.1))
	for key: String in _filter_buttons:
		(_filter_buttons[key] as Button).theme_type_variation = &"PrimaryButton" if key == _filter else &""
	_fav_filter_button.theme_type_variation = &"PrimaryButton" if _only_fav else &""
	for key: String in _sort_buttons:
		(_sort_buttons[key] as Button).theme_type_variation = &"PrimaryButton" if key == _sort else &""
	for child in _list.get_children():
		_list.remove_child(child)
		if child != _more:
			child.queue_free()
	var birds := sorted_birds()
	for i in mini(_shown, birds.size()):
		_list.add_child(_card(birds[i]))
	if birds.size() > _shown:
		_more.text = tr("FLOCK_MORE") % (birds.size() - _shown)
		_list.add_child(_more)


func _pair_text(breed_id: String) -> String:
	var slots := Game.pair_slots(breed_id)
	var cock: Chicken = slots[0]
	var hen: Chicken = slots[1]
	if cock != null and hen != null:
		return tr("FLOCK_PAIR_READY") % [cock.id, hen.id, Game.state.fert_count(breed_id)]
	if cock == null and hen == null:
		return tr("FLOCK_PAIR_NONE")
	return tr("FLOCK_PAIR_HALF") % (tr("FLOCK_HEN") if cock != null else tr("FLOCK_ROOSTER"))


static func traits_text(traits: Array) -> String:
	return TranslationServer.translate("FLOCK_TRAITS") % [int(traits[0]), int(traits[1]), int(traits[2])]


func _card(bird: Chicken) -> Control:
	var in_pair := Game.state.in_pair(bird)
	var card := PanelContainer.new()
	card.name = "Bird_%d" % bird.id
	# 15.0.3: para - zielona karta z gruba ramka; ulubiony - zlota ramka.
	if in_pair or bird.fav:
		var style := StyleBoxFlat.new()
		style.bg_color = PAIR_BG if in_pair else Color(1.0, 0.97, 0.86)
		style.border_color = PAIR_BORDER if in_pair else FAV_BORDER
		style.set_border_width_all(7)
		style.set_corner_radius_all(26)
		style.set_content_margin_all(18)
		card.add_theme_stylebox_override("panel", style)
		card.set_meta("style", "pair" if in_pair else "fav")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head_row := HBoxContainer.new()
	box.add_child(head_row)
	var head := Label.new()
	head.name = "Head"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var marks := ""
	if in_pair:
		marks += " · " + tr("FLOCK_IN_PAIR")
	if bird.sick:
		marks += " · " + tr("FLOCK_SICK")
	elif bird.vaccinated:
		# 15.2.1 (OD2): skad odpornosc (stare ptaki - ogolnie).
		marks += " · " + tr({"szczep": "FLOCK_SAFE_VAX", "ozdrow": "FLOCK_SAFE_SURVIVED",
				"natura": "FLOCK_SAFE_NATURAL"}.get(bird.immune_by, "FLOCK_SAFE"))
	head.text = "%s #%d%s" % [tr("FLOCK_ROOSTER") if bird.is_rooster else tr("FLOCK_HEN"), bird.id, marks]
	head.theme_type_variation = &"GroupLabel"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_row.add_child(head)
	if bird.fav:
		var big := FavStarIcon.new(64.0, true)
		big.name = "FavStar"
		head_row.add_child(big)
	var stats := Label.new()
	stats.name = "Traits"
	stats.text = traits_text(bird.traits)
	box.add_child(stats)
	var life := Label.new()
	life.name = "Life"
	life.theme_type_variation = &"NoteLabel"
	life.text = tr("FLOCK_LIFE_LEFT") % NumberFormat.duration(bird.life_left())
	box.add_child(life)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var pair := Button.new()
	pair.name = "Pair"
	pair.text = tr("FLOCK_BTN_UNPAIR") if in_pair else tr("FLOCK_BTN_PAIR")
	if in_pair:
		pair.theme_type_variation = &"PrimaryButton"
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pair.disabled = bird.sick and not in_pair
	var bid := bird.id
	pair.pressed.connect(func() -> void:
		if not _dragged:
			Game.toggle_pair(bid))
	row.add_child(pair)
	var fav := Button.new()
	fav.name = "Fav"
	fav.text = "      " + (tr("FLOCK_BTN_UNFAV") if bird.fav else tr("FLOCK_BTN_FAV"))
	if bird.fav:
		fav.theme_type_variation = &"PrimaryButton"
	fav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fav.pressed.connect(func() -> void:
		if not _dragged:
			Game.toggle_fav(bid))
	var fav_star := FavStarIcon.new(44.0, bird.fav)
	fav_star.name = "Star"
	fav_star.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	fav_star.offset_left = 16
	fav_star.offset_right = 60
	fav_star.offset_top = -22
	fav_star.offset_bottom = 22
	fav.add_child(fav_star)
	row.add_child(fav)
	var sell := Button.new()
	sell.name = "Sell"
	sell.theme_type_variation = &"SellButton"
	var price := Game.mcdonalds_price() if bird.sick \
			else FarmState.hen_sell_price(bird.breed_id, false, bird.is_rooster)
	sell.text = tr("FLOCK_BTN_SELL") % NumberFormat.money(price)
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 15.0.4 (OS1): para i ulubione - sprzedaz zablokowana; dotkniecie
	# mowi dlaczego i jak odblokowac.
	var locked := not Game.protect_reason(bird).is_empty()
	if locked:
		sell.theme_type_variation = &""
		sell.text = tr("FLOCK_BTN_SELL_LOCKED")
		sell.modulate = Color(1, 1, 1, 0.55)
		sell.set_meta("locked", true)
	sell.pressed.connect(_on_sell_pressed.bind(bid, price, locked))
	row.add_child(sell)
	return card


func _on_sell_pressed(bid: int, price: float, locked: bool) -> void:
	if _dragged:
		return
	if not locked:
		_ask_sell(bid, price)
		return
	var b := Game.state.bird_by_id(bid)
	if b != null:
		_message(Game.protected_line(b) + "\n" + tr("PROTECT_WHERE_HERE"))


## 15.3.1 (PR2, wlasciciel 22.12): miejsce w parze zajete - pytanie, czy
## zamienic (Tak / Anuluj), zamiast szukania i odznaczania starego ptaka.
func _on_pair_refused(bird_id: int, holder_id: int) -> void:
	if not visible or Game.state == null:
		return
	var bird := Game.state.bird_by_id(bird_id)
	var holder := Game.state.bird_by_id(holder_id)
	if bird == null or holder == null:
		return
	var old := get_node_or_null("PairSwapAsk")
	if old != null:
		old.queue_free()
	var ask := PanelContainer.new()
	ask.name = "PairSwapAsk"
	ask.theme_type_variation = &"SheetPanel"
	ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask.grow_vertical = Control.GROW_DIRECTION_BOTH
	ask.custom_minimum_size = Vector2(800, 0)
	add_child(ask)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	ask.add_child(box)
	# Miejsce na czerwony X w rogu, zeby nie zaslanial tekstu.
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 50)
	box.add_child(top)
	var text := Label.new()
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var kind := tr("FLOCK_ROOSTER") if holder.is_rooster else tr("FLOCK_HEN")
	text.text = tr("FLOCK_PAIR_SWAP_ASK") % [kind.to_lower(), holder.id, traits_text(holder.traits),
			bird.id, traits_text(bird.traits)]
	box.add_child(text)
	var yes := Button.new()
	yes.name = "Yes"
	yes.theme_type_variation = &"PrimaryButton"
	yes.text = tr("DIALOG_YES")
	yes.custom_minimum_size = Vector2(0, 100)
	yes.pressed.connect(func() -> void:
		ask.queue_free()
		Game.swap_pair(bird_id))
	box.add_child(yes)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.custom_minimum_size = Vector2(0, 90)
	cancel.pressed.connect(ask.queue_free)
	box.add_child(cancel)


func _message(text_value: String) -> void:
	var old := get_node_or_null("Message")
	if old != null:
		old.queue_free()
	var msg := PanelContainer.new()
	msg.name = "Message"
	msg.theme_type_variation = &"SheetPanel"
	msg.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	msg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	msg.grow_vertical = Control.GROW_DIRECTION_BOTH
	msg.custom_minimum_size = Vector2(860, 0)
	add_child(msg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	msg.add_child(box)
	# Miejsce na czerwony X w rogu, zeby nie zaslanial tekstu.
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 50)
	box.add_child(top)
	var text := Label.new()
	text.name = "Text"
	text.custom_minimum_size = Vector2(760, 0)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text = text_value
	box.add_child(text)
	var ok := Button.new()
	ok.name = "Close"
	ok.theme_type_variation = &"PrimaryButton"
	ok.text = tr("FLOCK_OK")
	ok.custom_minimum_size = Vector2(0, 100)
	ok.pressed.connect(msg.queue_free)
	box.add_child(ok)
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, 16)
	box.add_child(bottom)


func _ask_sell(bird_id: int, price: float) -> void:
	var old := get_node_or_null("SellAsk")
	if old != null:
		old.queue_free()
	var bird := Game.state.bird_by_id(bird_id)
	if bird == null:
		return
	var ask := PanelContainer.new()
	ask.name = "SellAsk"
	ask.theme_type_variation = &"SheetPanel"
	ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask.grow_vertical = Control.GROW_DIRECTION_BOTH
	ask.custom_minimum_size = Vector2(760, 0)
	add_child(ask)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	ask.add_child(box)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var who := "%s #%d" % [tr("FLOCK_ROOSTER") if bird.is_rooster else tr("FLOCK_HEN"), bird.id]
	text.text = tr("FLOCK_SELL_ASK") % [who, traits_text(bird.traits), NumberFormat.money(price)]
	box.add_child(text)
	var yes := Button.new()
	yes.name = "Yes"
	yes.theme_type_variation = &"SellButton"
	yes.text = tr("DIALOG_YES")
	yes.custom_minimum_size = Vector2(0, 100)
	yes.pressed.connect(func() -> void:
		ask.queue_free()
		Game.sell_bird(bird_id))
	box.add_child(yes)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.custom_minimum_size = Vector2(0, 90)
	cancel.pressed.connect(ask.queue_free)
	box.add_child(cancel)
