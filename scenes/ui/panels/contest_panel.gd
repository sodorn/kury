class_name ContestPanel
extends Control
## 15.1.0 (KW1, wlasciciel 13-16.12): konkurs pieknosci - baner na gorze
## ekranu (najblizszy konkurs albo moje zgloszenie) i okno konkursu:
## rasa, kategoria, termin, wpisowe, nagrody, ptaki gracza, ktore moga
## startowac (najladniejsze na gorze) i przycisk "Zglos" (Tak / Anuluj).

const BANNER_COLOR := Color("#E8A317")

var banner: Button
var _dim: ColorRect
var _sheet: PanelContainer
var _info: Label
var _list: VBoxContainer
var _contest_id := ""


func _ready() -> void:
	name = "ContestPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_banner()
	_make_sheet()
	_hide_sheet()
	Events.resources_changed.connect(_refresh)
	Events.farm_loaded.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	# Raz na sekunde: baner pokazuje "trwa" / "od" na biezaco.
	if Engine.get_process_frames() % 60 == 0:
		_refresh_banner()


func _make_banner() -> void:
	banner = Button.new()
	banner.name = "ContestBanner"
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.offset_left = -330
	banner.offset_right = 330
	banner.offset_top = 262
	banner.offset_bottom = 362
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_font_size_override("font_size", 26)
	var style := StyleBoxFlat.new()
	style.bg_color = BANNER_COLOR
	style.set_corner_radius_all(28)
	style.border_color = Color("#FFF3D6")
	style.set_border_width_all(5)
	for state_name in ["normal", "hover", "pressed", "focus"]:
		banner.add_theme_stylebox_override(state_name, style)
	banner.add_theme_color_override("font_color", Color("#3B2410"))
	banner.pressed.connect(open)
	banner.visible = false
	add_child(banner)


func _make_sheet() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.45)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = 16
	_sheet.offset_right = -16
	_sheet.offset_top = 60
	_sheet.offset_bottom = -40
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_sheet.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("CONTEST_PANEL_TITLE")
	box.add_child(title)
	_info = Label.new()
	_info.name = "Info"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	var close := Button.new()
	close.name = "Close"
	close.theme_type_variation = &"PrimaryButton"
	close.text = tr("OPTIONS_CLOSE")
	close.pressed.connect(_hide_sheet)
	box.add_child(close)


func is_open() -> bool:
	return _sheet.visible


func open() -> void:
	var c := Game.banner_contest()
	if c.is_empty():
		return
	_contest_id = String(c.get("id", ""))
	get_parent().move_child(self, -1)
	_dim.show()
	_sheet.show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh()


func _hide_sheet() -> void:
	_dim.hide()
	_sheet.hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Baner wraca POD inne okienka.
	var parent := get_parent()
	var ach := parent.get_node_or_null("AchievementsPanel") if parent != null else null
	if ach != null:
		parent.move_child(self, ach.get_index())


func _refresh() -> void:
	_refresh_banner()
	if _sheet == null or not _sheet.visible:
		return
	var c := Game.contest_by_id(_contest_id)
	if c.is_empty():
		_hide_sheet()
		return
	var now := Time.get_unix_time_from_system()
	var lines: PackedStringArray = [Game.contest_title(c), Game.contest_when(c), ""]
	lines.append(tr("CONTEST_FEE") % NumberFormat.money(ContestRules.fee(c)))
	lines.append(tr("CONTEST_PRIZES") % [NumberFormat.money(ContestRules.prize(c, 1)),
			NumberFormat.money(ContestRules.prize(c, 2)), NumberFormat.money(ContestRules.prize(c, 3))])
	lines.append(tr("CONTEST_RULE"))
	var entry: Dictionary = Game.state.contest_entry
	var mine := String(entry.get("c", "")) == _contest_id
	lines.append("")
	if mine:
		var bird: Dictionary = entry.get("bird", {})
		var traits: Array = bird.get("t", [1, 1, 1])
		lines.append(tr("CONTEST_MY_ENTRY") % [int(bird.get("id", 0)), int(traits[1]) if traits.size() > 1 else 0])
	elif not entry.is_empty():
		lines.append(tr("CONTEST_OTHER_ENTRY"))
	elif now < float(c.get("start", 0)):
		lines.append(tr("CONTEST_NOT_YET"))
	elif not ContestRules.is_open(c, now):
		lines.append(tr("CONTEST_CLOSED"))
	else:
		lines.append(tr("CONTEST_PICK"))
	_info.text = "\n".join(lines)
	for child in _list.get_children():
		child.queue_free()
	if not entry.is_empty() or not ContestRules.is_open(c, now):
		return
	var birds := Game.contest_candidates(c)
	if birds.is_empty():
		var none := Label.new()
		none.name = "NoBirds"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.text = tr("CONTEST_NO_BIRDS")
		_list.add_child(none)
		return
	for i in mini(30, birds.size()):
		_list.add_child(_row(c, birds[i]))


func _row(c: Dictionary, bird: Chicken) -> Control:
	var row := HBoxContainer.new()
	row.name = "Bird_%d" % bird.id
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = "%s #%d\n%s" % [tr("FLOCK_ROOSTER") if bird.is_rooster else tr("FLOCK_HEN"), bird.id,
			FlockPanel.traits_text(bird.traits)]
	row.add_child(label)
	var go := Button.new()
	go.name = "Enter"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("CONTEST_ENTER")
	go.custom_minimum_size = Vector2(220, 100)
	var cid := String(c.get("id", ""))
	var bid := bird.id
	go.pressed.connect(func() -> void:
		Events.ask_confirm.emit(tr("CONTEST_ENTER_ASK") % [bid, NumberFormat.money(ContestRules.fee(c))],
				func() -> void: Game.contest_enter(cid, bid)))
	row.add_child(go)
	return row


func _refresh_banner() -> void:
	if banner == null or Game.state == null:
		return
	var c := Game.banner_contest()
	banner.visible = not c.is_empty()
	# 15.2.0 (BN1): pod bannerem admina, gdy wisi.
	var admin := get_parent().get_node_or_null("AdminBanner") as AdminBanner
	var shift := admin.used_height() if admin != null else 0.0
	banner.offset_top = 262 + shift
	banner.offset_bottom = 362 + shift
	if c.is_empty():
		return
	var now := Time.get_unix_time_from_system()
	var status: String
	if String(Game.state.contest_entry.get("c", "")) == String(c.get("id", "")):
		status = tr("CONTEST_BANNER_WAIT")
	elif ContestRules.is_open(c, now):
		status = tr("CONTEST_BANNER_OPEN")
	else:
		status = Game.contest_when(c)
	banner.text = "%s\n%s" % [Game.contest_title(c), status]
