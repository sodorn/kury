extends CanvasLayer
## HUD: gorny pasek z licznikami zasobow. Tylko czyta Game.state.

const BAR_MARGIN := 20

@onready var _root: Control = $Root
@onready var _top_bar: MarginContainer = $Root/TopBar
@onready var _money: ResourceCounter = $Root/TopBar/Counters/Money
@onready var _eggs: ResourceCounter = $Root/TopBar/Counters/Eggs
@onready var _feed: ResourceCounter = $Root/TopBar/Counters/Feed
@onready var _animals: ResourceCounter = $Root/TopBar/Counters/Animals


func _ready() -> void:
	_root.theme = UiTheme.build()
	Events.resources_changed.connect(_refresh)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_feed.is_feed = true
	_make_admin_bar()
	_make_night_label()
	_make_options()
	# 13.8.0 (A6): lopata do zakopania zwlok, pod panelami.
	var shovel := ShovelButton.new()
	_root.add_child(shovel)
	_root.move_child(shovel, _root.get_node("AchievementsPanel").get_index())
	# 13.8.0 (B3): samouczek nad wszystkim.
	_root.add_child(Tutorial.new())
	# 14.1.1: zaslona globalnej pauzy / blokady / wylaczenia - nad wszystkim.
	_root.add_child(FrozenOverlay.new())
	_refresh()


## 13.0.6 (wlasciciel 29.11): w nocy pod licznikami widac, ze kury spia
## i pasza nie schodzi - zeby nie trzeba bylo sie martwic w nocy.
var _night_label: Label


func _make_night_label() -> void:
	_night_label = Label.new()
	_night_label.name = "NightSleep"
	_night_label.text = ""
	_night_label.add_theme_font_size_override("font_size", 26)
	_night_label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	_night_label.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.25))
	_night_label.add_theme_constant_override("outline_size", 8)
	_night_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_night_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_night_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_night_label.offset_top = 150
	_root.add_child(_night_label)
	_night_label.visible = false


func _process(_delta: float) -> void:
	if _night_label != null:
		var show := Game.state != null and Daylight.is_night_now() \
				and not Game.state.chickens.is_empty()
		_night_label.visible = show
		# A5: godzina wschodu - liczona raz na pol minuty, nie co klatke.
		if show and Engine.get_process_frames() % 1800 == 1 or show and _night_label.text == "":
			_night_label.text = tr("HUD_NIGHT_SLEEP") % Game.sunrise_text()


func _refresh() -> void:
	var state := Game.state
	if state == null:
		return
	if _admin_bar != null:
		_admin_bar.visible = Game.is_admin()
	_money.set_value(state.money)
	_eggs.set_value(state.egg_count())
	_feed.set_value(floor(state.feed))
	_animals.set_value_of(state.coop_occupied(), state.coop_capacity())


## 13.0.6: admin wpisuje numer fermy, na ktora wyslac lisa.
func _ask_farm(title_key: String, action: Callable) -> void:
	var old := _root.get_node_or_null("FoxFarmAsk")
	if old != null:
		old.queue_free()
	var panel := PanelContainer.new()
	panel.name = "FoxFarmAsk"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(620, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var title := Label.new()
	title.text = tr(title_key)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var keypad := CodeKeypad.new()
	box.add_child(keypad)
	keypad.submitted.connect(func(code: String) -> void:
		panel.queue_free()
		action.call(code))
	var cancel := Button.new()
	cancel.text = tr("ADMIN_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)
	_root.add_child(panel)


## 13.6.0: lista ferm (nazwa + kod) do wyboru.
func _pick_farm(title_key: String, action: Callable) -> void:
	for old_name: String in ["FarmPicker", "FoxFarmAsk"]:
		var old := _root.get_node_or_null(old_name)
		if old != null:
			old.queue_free()
	var picker := FarmPicker.new()
	picker.name = "FarmPicker"
	picker.title_key = title_key
	picker.picked.connect(action)
	_root.add_child(picker)


## Okno z pytaniem i wlasna zawartoscia (klawiatura, przyciski).
func _dialog(text: String) -> Array:
	var old := _root.get_node_or_null("FoxFarmAsk")
	if old != null:
		old.queue_free()
	var panel := PanelContainer.new()
	panel.name = "FoxFarmAsk"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(620, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	_root.add_child(panel)
	return [panel, box]


func _ask_gift_amount(code: String, name: String) -> void:
	var parts := _dialog(tr("ADMIN_GIFT_AMOUNT") % ("„%s” · %s" % [Game.farm_label(name), code]))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var keypad := CodeKeypad.new()
	keypad.amount_mode = true
	box.add_child(keypad)
	keypad.submitted.connect(func(amount: String) -> void:
		panel.queue_free()
		Game.admin_gift(code, int(amount)))
	var cancel := Button.new()
	cancel.text = tr("ADMIN_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


func _ask_curse(code: String, name: String) -> void:
	var parts := _dialog(tr("ADMIN_CURSE_ASK") % ("„%s” · %s" % [Game.farm_label(name), code]))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var go := Button.new()
	go.name = "CurseGo"
	go.text = tr("ADMIN_CURSE_DO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(func() -> void:
		panel.queue_free()
		Game.admin_curse(code))
	box.add_child(go)
	var cancel := Button.new()
	cancel.text = tr("ADMIN_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## 13.1.0 (wlasciciel 29.11): zebatka z opcjami - wersja gry i kod fermy.
func _make_options() -> void:
	var options := OptionsPanel.new()
	options.name = "OptionsPanel"
	_root.add_child(options)
	# Pod panelami, zeby nie przykrywala okienek.
	_root.move_child(options, _root.get_node("AchievementsPanel").get_index() + 1)


## Odsuwa pasek od wyciecia na aparat / paska statusu telefonu.
func _apply_safe_area() -> void:
	_top_bar.add_theme_constant_override("margin_top", BAR_MARGIN + SafeArea.top_inset(get_viewport()))


## 13.0: pasek przyciskow fermy admina (kod 000000) pod licznikami.
var _admin_bar: GridContainer


func _make_admin_bar() -> void:
	_admin_bar = GridContainer.new()
	_admin_bar.name = "AdminBar"
	_admin_bar.columns = 4
	_admin_bar.add_theme_constant_override("h_separation", 8)
	_admin_bar.add_theme_constant_override("v_separation", 8)
	# 13.1.1: na dole ekranu - u gory zaslanial komunikaty.
	_admin_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_admin_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_admin_bar.offset_top = -330
	_admin_bar.offset_bottom = -40
	var actions := {
		"+1000 zł": func() -> void: Game.admin_add_money(1000.0),
		"Przywołaj lisa": func() -> void: Game.admin_call_fox(),
		"Lis na innej fermie": func() -> void: _ask_farm("ADMIN_FOX_ELSEWHERE_TITLE", Game.admin_fox_elsewhere),
		"Zaraza na innej fermie": func() -> void: _ask_farm("ADMIN_PLAGUE_ELSEWHERE_TITLE", Game.admin_plague_elsewhere),
		"Wyślij przelew": func() -> void: _pick_farm("ADMIN_PICK_GIFT_TITLE", _ask_gift_amount),
		"Rzuć urok": func() -> void: _pick_farm("ADMIN_PICK_CURSE_TITLE", _ask_curse),
		"Zabij psa": func() -> void: Game.admin_kill_dog(),
		"Wywołaj zarazę": func() -> void: Game.admin_outbreak(),
		"Dzień": func() -> void: Daylight.force = 0,
		"Noc": func() -> void: Daylight.force = 1,
		"Auto": func() -> void: Daylight.force = -1,
	}
	for label: String in actions:
		var b := Button.new()
		b.text = label
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(actions[label])
		_admin_bar.add_child(b)
	_root.add_child(_admin_bar)
	_admin_bar.visible = false
