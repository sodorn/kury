class_name FrozenOverlay
extends Control
## 14.1.1 (wlasciciel 1.12): zaslona, gdy admin zatrzymal gre, zablokowal
## logowanie albo wylaczyl gre. Czas stoi, gracz nic nie zrobi. Admin
## zaslony nie widzi (musi moc gre wznowic).

var _label: Label
## 14.2.1 (wlasciciel 1.12): w czasie przerwy da sie wejsc TYLKO na ferme
## admina (kod 000000) - inaczej admin nie odblokowalby gry.
var _admin_box: VBoxContainer
var _admin_note: Label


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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_label = Label.new()
	_label.name = "Text"
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	var admin_button := Button.new()
	admin_button.name = "AdminLogin"
	admin_button.text = tr("FROZEN_ADMIN_LOGIN")
	admin_button.custom_minimum_size = Vector2(0, 80)
	box.add_child(admin_button)
	_admin_box = VBoxContainer.new()
	_admin_box.name = "AdminBox"
	_admin_box.add_theme_constant_override("separation", 10)
	_admin_box.hide()
	box.add_child(_admin_box)
	_admin_note = Label.new()
	_admin_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_admin_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_admin_note.text = tr("FROZEN_ADMIN_HINT")
	_admin_box.add_child(_admin_note)
	var keypad := CodeKeypad.new()
	keypad.name = "AdminKeypad"
	_admin_box.add_child(keypad)
	keypad.submitted.connect(func(code: String) -> void:
		if code != Game.ADMIN_CODE:
			_admin_note.text = tr("FROZEN_ADMIN_ONLY")
			keypad.clear()
			return
		_admin_note.text = tr("FROZEN_ADMIN_LOADING")
		Game.restore_from_code(code))
	admin_button.pressed.connect(func() -> void:
		_admin_box.visible = not _admin_box.visible)
	refresh()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 20 == 0:
		refresh()


func refresh() -> void:
	# 14.9.0 (AD2): blokada wejscia - ekran przerwy, choc czas leci.
	var frozen := (Czas.frozen_now() or Czas.entry_blocked) and not Game.is_admin()
	visible = frozen
	if not frozen:
		return
	if get_parent() != null and get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)
	if Czas.shut_down:
		_label.text = tr("FROZEN_SHUTDOWN")
	elif Czas.blocked:
		_label.text = tr("FROZEN_BLOCKED")
	elif Czas.entry_blocked and not Czas.frozen_now():
		_label.text = tr("FROZEN_ENTRY")
	else:
		_label.text = tr("FROZEN_PAUSED")
	_label.text = _label.text.replace("\\n", "\n")
