class_name Tutorial
extends Control
## 13.8.0 (B3, wlasciciel 29.11): samouczek przy nowej fermie - kilka okienek
## po kolei (jaja -> sklep -> pasza -> kogut -> inkubator -> lis -> zaraza ->
## noc). Pokazuje sie sam, dopoki FarmState.tutorial_seen jest false; z Opcji
## (przycisk "? Samouczek") mozna go obejrzec jeszcze raz.

const STEPS := ["EGGS", "SHOP", "FEED", "ROOSTER", "INCUBATOR", "FOX", "DISEASE", "NIGHT"]

static var instance: Tutorial
## Test dymny wylacza samoczynne pokazywanie (klika po calym ekranie).
static var auto_start := true

var step := 0
var _dim: ColorRect
var _sheet: PanelContainer
var _title: Label
var _body: Label
var _next: Button


static func start_from_options() -> void:
	if instance != null:
		instance.begin()


func _ready() -> void:
	instance = self
	name = "Tutorial"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = Color(0.19, 0.12, 0.07, 0.55)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sheet.offset_left = -470
	_sheet.offset_right = 470
	_sheet.offset_top = -760
	_sheet.offset_bottom = -260
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	_sheet.add_child(box)
	_title = Label.new()
	_title.name = "Title"
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_body = Label.new()
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = tr("TUTORIAL_SKIP")
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.pressed.connect(finish)
	row.add_child(skip)
	_next = Button.new()
	_next.name = "Next"
	_next.theme_type_variation = &"PrimaryButton"
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(next)
	row.add_child(_next)
	_hide_all()


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _process(_delta: float) -> void:
	if not auto_start or is_showing() or Engine.get_process_frames() % 30 != 0:
		return
	if Game.state == null or Game.state.tutorial_seen or Game.is_new_player:
		return
	# Czekamy, az zniknie ekran powitalny i inne okienka.
	var root := get_parent()
	for panel_name: String in ["StartPanel", "AlertPanel", "AwayReportPanel", "GameOverPanel"]:
		var panel := root.get_node_or_null(panel_name) as Control
		if panel != null and panel.visible and _covers(panel):
			return
	begin()


## Panel moze byc "widoczny" jako pusty kontener - liczy sie, czy cos pokazuje.
func _covers(panel: Control) -> bool:
	for child in panel.get_children():
		if child is Control and (child as Control).visible:
			return true
	return false


func begin() -> void:
	step = 0
	get_parent().move_child(self, -1)
	_dim.show()
	_sheet.show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_show_step()


func next() -> void:
	step += 1
	if step >= STEPS.size():
		finish()
		return
	_show_step()


func finish() -> void:
	_hide_all()
	if Game.state != null and not Game.state.tutorial_seen:
		Game.state.tutorial_seen = true
		Game.save()


func is_showing() -> bool:
	return _sheet != null and _sheet.visible


func _show_step() -> void:
	var key: String = STEPS[step]
	_title.text = tr("TUTORIAL_TITLE") % [step + 1, STEPS.size()] + " · " + tr("TUTORIAL_%s_TITLE" % key)
	_body.text = tr("TUTORIAL_%s_BODY" % key)
	_next.text = tr("TUTORIAL_DONE") if step == STEPS.size() - 1 else tr("TUTORIAL_NEXT")


func _hide_all() -> void:
	_dim.hide()
	_sheet.hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
