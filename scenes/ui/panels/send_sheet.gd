class_name SendSheet
extends PanelContainer
## 14.1.0 (wlasciciel 1.12): okienko "Wyslij przelew" / "Wyslij pasze" /
## "Rzuc klatwe" dla KAZDEGO gracza (z panelu magazynu).
## Krok 1: wybor fermy z listy (sama nazwa - kod widzi tylko admin) albo
## wpisanie kodu. Krok 2: kwota / kg i pole "Tytulem" albo potwierdzenie
## klatwy (Tak / Anuluj).

## "przelew", "pasza" albo "klatwa".
var kind := "przelew"
var _box: VBoxContainer


static func open(parent: Node, what: String) -> SendSheet:
	var old := parent.get_node_or_null("SendSheet")
	if old != null:
		old.queue_free()
	var sheet := SendSheet.new()
	sheet.name = "SendSheet"
	sheet.kind = what
	parent.add_child(sheet)
	return sheet


func _ready() -> void:
	theme_type_variation = &"SheetPanel"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(780, 1000)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 16)
	add_child(_box)
	_show_farms()


func _clear() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


func _title(text: String) -> void:
	var label := Label.new()
	label.name = "Title"
	label.theme_type_variation = &"TitleLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(label)


func _cancel_button() -> void:
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.custom_minimum_size = Vector2(0, 88)
	cancel.pressed.connect(queue_free)
	_box.add_child(cancel)


func _pick_title() -> String:
	match kind:
		"pasza":
			return tr("SEND_PICK_FEED")
		"klatwa":
			return tr("SEND_PICK_CURSE")
	return tr("SEND_PICK_MONEY")


## Krok 1: lista ferm z serwera.
func _show_farms() -> void:
	_clear()
	_title(_pick_title())
	var by_code := Button.new()
	by_code.name = "EnterCode"
	by_code.text = tr("SEND_ENTER_CODE")
	by_code.custom_minimum_size = Vector2(0, 88)
	by_code.pressed.connect(_show_code_entry)
	_box.add_child(by_code)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "Farms"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	_cancel_button()
	var note := Label.new()
	note.text = tr("ACH_FARMS_LOADING")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(note)
	Cloud.farms_listed.connect(func(rows: Array, ok: bool) -> void: show_rows(list, rows, ok),
			CONNECT_ONE_SHOT)
	Cloud.list_farms()


## Publiczne, zeby test mogl podac udawana odpowiedz serwera.
func show_rows(list: VBoxContainer, rows: Array, ok: bool) -> void:
	if not is_instance_valid(list):
		return
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var count := 0
	if ok:
		for row: Dictionary in rows:
			var code := String(row.get("player_id", ""))
			if code.is_empty() or code == Cloud.player_id:
				continue
			var name := str(row.get("name", ""))
			var button := Button.new()
			button.name = "Farm_" + code
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size = Vector2(0, 88)
			# Kod cudzej fermy to jej haslo - zwykly gracz widzi sama nazwe.
			button.text = Game.farm_title(code, name, false)
			button.pressed.connect(func() -> void: _picked(code, name, false))
			list.add_child(button)
			count += 1
	if count == 0:
		var note := Label.new()
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.text = tr("ACH_FARMS_FAILED") if not ok else tr("ACH_FARMS_NONE")
		list.add_child(note)


func _show_code_entry() -> void:
	_clear()
	_title(tr("SEND_ENTER_CODE_TITLE"))
	var keypad := CodeKeypad.new()
	keypad.name = "Keypad"
	_box.add_child(keypad)
	keypad.submitted.connect(func(code: String) -> void: _picked(code, "", true))
	_cancel_button()


## `typed` - gracz sam wpisal kod (wtedy go zna i mozna go pokazac).
var _typed := false


func _picked(code: String, name: String, typed: bool) -> void:
	_typed = typed
	if kind == "klatwa":
		_show_curse(code, name)
	else:
		_show_amount(code, name)


func _farm_text(code: String, name: String) -> String:
	if _typed:
		return code
	return Game.farm_title(code, name, false)


## Krok 2 (przelew / pasza): kwota, "Tytulem", Wyslij.
func _show_amount(code: String, name: String) -> void:
	_clear()
	if kind == "pasza":
		_title(tr("SEND_AMOUNT_FEED") % [_farm_text(code, name), NumberFormat.grouped(int(Game.state.feed))])
	else:
		_title(tr("SEND_AMOUNT_MONEY") % [_farm_text(code, name), NumberFormat.money(Game.state.money)])
	var keypad := CodeKeypad.new()
	keypad.name = "Amount"
	keypad.amount_mode = true
	keypad.amount_unit = "kg" if kind == "pasza" else "zł"
	_box.add_child(keypad)
	var label := Label.new()
	label.text = tr("SEND_TITLE_LABEL")
	_box.add_child(label)
	var title_edit := LineEdit.new()
	title_edit.name = "TitleEdit"
	title_edit.placeholder_text = tr("SEND_TITLE_HINT")
	title_edit.max_length = Game.TITLE_MAX
	title_edit.custom_minimum_size = Vector2(0, 80)
	_box.add_child(title_edit)
	TextPrompt.attach(title_edit, tr("SEND_TITLE_LABEL"))
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("SEND_GO")
	go.custom_minimum_size = Vector2(0, 100)
	var send := func() -> void:
		var amount := float(keypad.code()) if keypad.code().is_valid_int() else 0.0
		if Game.send_transfer(kind, code, amount, title_edit.text, _farm_text(code, name)):
			queue_free()
	go.pressed.connect(send)
	keypad.submitted.connect(func(_value: String) -> void: send.call())
	_box.add_child(go)
	_cancel_button()


## Krok 2 (klatwa): potwierdzenie Tak / Anuluj.
func _show_curse(code: String, name: String) -> void:
	_clear()
	_title(tr("CURSE_ASK") % [_farm_text(code, name), NumberFormat.money(Game.curse_cost())])
	var yes := Button.new()
	yes.name = "Yes"
	yes.theme_type_variation = &"SellButton"
	yes.text = tr("DIALOG_YES")
	yes.custom_minimum_size = Vector2(0, 100)
	yes.pressed.connect(func() -> void:
		Game.cast_curse(code, _farm_text(code, name))
		queue_free())
	_box.add_child(yes)
	_cancel_button()
