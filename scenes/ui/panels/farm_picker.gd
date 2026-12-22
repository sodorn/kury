class_name FarmPicker
extends PanelContainer
## 13.6.0 (wlasciciel 29.11): okno wyboru fermy z listy (nazwa + kod) dla
## przyciskow admina "Prezent" i "Rzuc urok". Lista z serwera
## (`Cloud.list_farms`), wlasna ferma pominieta.

signal picked(code: String, name: String)

var title_key := ""
var _list: VBoxContainer


func _ready() -> void:
	theme_type_variation = &"SheetPanel"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(760, 900)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var title := Label.new()
	title.text = tr(title_key)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "Farms"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(queue_free)
	box.add_child(cancel)
	_note(tr("ACH_FARMS_LOADING"))
	Cloud.farms_listed.connect(show_rows, CONNECT_ONE_SHOT)
	Cloud.list_farms()


func _note(text: String) -> void:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text
	_list.add_child(label)


## Publiczne, zeby test mogl podac udawana odpowiedz serwera.
func show_rows(rows: Array, ok: bool) -> void:
	if not is_instance_valid(_list):
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if not ok:
		_note(tr("ACH_FARMS_FAILED"))
		return
	var count := 0
	for row: Dictionary in rows:
		var code := String(row.get("player_id", ""))
		if code.is_empty() or code == Cloud.player_id:
			continue
		var name := str(row.get("name", ""))
		var button := Button.new()
		button.name = "Farm_" + code
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 88)
		button.text = "„%s” · %s" % [Game.farm_label(name), code]
		# 15.3.0 (CZ1): podejrzenie oszustwa zegarem.
		if int(row.get("clock", 0)) > 0:
			button.text += " · " + tr("ADMIN_CLOCK_FLAG") % int(row["clock"])
		button.pressed.connect(func() -> void:
			picked.emit(code, name)
			queue_free())
		_list.add_child(button)
		count += 1
	if count == 0:
		_note(tr("ACH_FARMS_NONE"))
