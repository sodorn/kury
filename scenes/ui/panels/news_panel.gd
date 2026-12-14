class_name NewsPanel
extends Control
## 15.0.0 (wlasciciel 14.12): okienko CO NOWEGO po wejsciu do gry - tresc
## z data/nowosci.json. Pokazuje sie raz kazdej fermie (FarmState.news_seen),
## zaslania gre i zamyka sie TYLKO przyciskiem X - dotkniecie obok nic nie
## robi, zeby gracz przeczytal o zmianach. Po zamknieciu caly tekst trafia
## do dziennika gry. Nowa ferma go nie dostaje (ma samouczek).

const PATH := "res://data/nowosci.json"

static var instance: NewsPanel
## Test dymny wylacza samoczynne pokazywanie.
static var auto_start := true

var _dim: ColorRect
var _sheet: PanelContainer
var _body: Label


static func news() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


static func news_version() -> String:
	return String(news().get("version", ""))


static func news_title() -> String:
	return String(news().get("title", ""))


## Caly tekst: akapity rozdzielone pusta linia.
static func news_text() -> String:
	var parts: PackedStringArray = []
	for line: Variant in news().get("body", []):
		parts.append(String(line))
	return "\n\n".join(parts)


## Czy ta ferma ma jeszcze zobaczyc okienko.
static func should_show() -> bool:
	var version := news_version()
	return Game.state != null and not version.is_empty() and Game.state.news_seen != version


func _ready() -> void:
	instance = self
	name = "NewsPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = Color(0.19, 0.12, 0.07, 0.7)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = 24
	_sheet.offset_right = -24
	_sheet.offset_top = 70
	_sheet.offset_bottom = -70
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_sheet.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"TitleLabel"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = news_title()
	head.add_child(title)
	var x := Button.new()
	x.name = "X"
	x.text = "X"
	x.theme_type_variation = &"PrimaryButton"
	x.custom_minimum_size = Vector2(110, 110)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(close)
	head.add_child(x)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_body = Label.new()
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.text = news_text()
	scroll.add_child(_body)
	_hide_all()


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _process(_delta: float) -> void:
	if not auto_start or is_showing() or Engine.get_process_frames() % 30 != 0:
		return
	if Game.is_new_player or not should_show():
		return
	# Czekamy, az zniknie ekran powitalny, samouczek i inne okienka.
	var root := get_parent()
	for panel_name: String in ["StartPanel", "AlertPanel", "AwayReportPanel", "GameOverPanel", "Tutorial"]:
		var panel := root.get_node_or_null(panel_name) as Control
		if panel != null and panel.visible and _covers(panel):
			return
	open()


func _covers(panel: Control) -> bool:
	for child in panel.get_children():
		if child is Control and (child as Control).visible:
			return true
	return false


func open() -> void:
	get_parent().move_child(self, -1)
	_dim.show()
	_sheet.show()
	mouse_filter = Control.MOUSE_FILTER_STOP


## Tylko X. Zapisuje, ze gracz widzial, i wpisuje calosc do dziennika.
func close() -> void:
	_hide_all()
	if Game.state == null:
		return
	var version := news_version()
	if Game.state.news_seen != version:
		Game.state.news_seen = version
		Game.journal(news_title() + " (" + version + ")\n\n" + news_text())
		Game.save()


func is_showing() -> bool:
	return _sheet != null and _sheet.visible


func _hide_all() -> void:
	_dim.hide()
	_sheet.hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
