class_name FrozenOverlay
extends Control
## 14.1.1 (wlasciciel 1.12): zaslona, gdy admin zatrzymal gre, zablokowal
## logowanie albo wylaczyl gre. Czas stoi, gracz nic nie zrobi. Admin
## zaslony nie widzi (musi moc gre wznowic).

var _label: Label


func _ready() -> void:
	name = "FrozenOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.12, 0.09, 0.06, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"SheetPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(820, 0)
	add_child(panel)
	_label = Label.new()
	_label.name = "Text"
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(_label)
	refresh()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 20 == 0:
		refresh()


func refresh() -> void:
	var frozen := Czas.frozen_now() and not Game.is_admin()
	visible = frozen
	if not frozen:
		return
	if get_parent() != null and get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)
	if Czas.shut_down:
		_label.text = tr("FROZEN_SHUTDOWN")
	elif Czas.blocked:
		_label.text = tr("FROZEN_BLOCKED")
	else:
		_label.text = tr("FROZEN_PAUSED")
	_label.text = _label.text.replace("\\n", "\n")
