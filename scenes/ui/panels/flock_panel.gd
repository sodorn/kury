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
		b.pressed.connect(func() -> void:
			_sort = key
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
		out.append(b)
	var key := _sort
	out.sort_custom(func(a: Chicken, b: Chicken) -> bool:
		match key:
			"strength":
				return int(a.traits[0]) > int(b.traits[0])
			"resistance":
				return int(a.traits[2]) > int(b.traits[2])
			"age":
				return a.age < b.age
		return int(a.traits[1]) > int(b.traits[1]))
	return out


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
	for key: String in _filter_buttons:
		(_filter_buttons[key] as Button).theme_type_variation = &"PrimaryButton" if key == _filter else &""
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
	var card := PanelContainer.new()
	card.name = "Bird_%d" % bird.id
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := Label.new()
	head.name = "Head"
	var marks := ""
	if Game.state.in_pair(bird):
		marks += " · " + tr("FLOCK_IN_PAIR")
	if bird.fav:
		marks += " · ♥"
	if bird.sick:
		marks += " · " + tr("FLOCK_SICK")
	elif bird.vaccinated:
		marks += " · " + tr("FLOCK_SAFE")
	head.text = "%s #%d%s" % [tr("FLOCK_ROOSTER") if bird.is_rooster else tr("FLOCK_HEN"), bird.id, marks]
	head.theme_type_variation = &"GroupLabel"
	box.add_child(head)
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
	pair.text = tr("FLOCK_BTN_UNPAIR") if Game.state.in_pair(bird) else tr("FLOCK_BTN_PAIR")
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pair.disabled = bird.sick and not Game.state.in_pair(bird)
	var bid := bird.id
	pair.pressed.connect(func() -> void: Game.toggle_pair(bid))
	row.add_child(pair)
	var fav := Button.new()
	fav.name = "Fav"
	fav.text = tr("FLOCK_BTN_UNFAV") if bird.fav else tr("FLOCK_BTN_FAV")
	fav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fav.pressed.connect(func() -> void: Game.toggle_fav(bid))
	row.add_child(fav)
	var sell := Button.new()
	sell.name = "Sell"
	sell.theme_type_variation = &"SellButton"
	var price := Game.mcdonalds_price() if bird.sick \
			else FarmState.hen_sell_price(bird.breed_id, false, bird.is_rooster)
	sell.text = tr("FLOCK_BTN_SELL") % NumberFormat.money(price)
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sell.pressed.connect(func() -> void: _ask_sell(bid, price))
	row.add_child(sell)
	return card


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
	if Game.state.in_pair(bird):
		text.text += "\n" + tr("FLOCK_SELL_PAIR_WARN")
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
