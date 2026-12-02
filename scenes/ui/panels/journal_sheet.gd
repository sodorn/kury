class_name JournalSheet
extends PanelContainer
## 14.2.0 (C3, wlasciciel 30.11 / 1.12): dziennik fermy - wpisy z ostatnich
## 7 dni (data, godzina, opis), najnowsze na gorze. Otwierany z magazynu.

var _list: VBoxContainer
var _filter: Button
## 14.3.0 (DZ1): tylko wazne wpisy (lis, zaraza, przesylki...) - bez handlu.
static var only_important := false


static func open(parent: Node) -> JournalSheet:
	var old := parent.get_node_or_null("JournalSheet")
	if old != null:
		old.queue_free()
	var sheet := JournalSheet.new()
	parent.add_child(sheet)
	return sheet


func _ready() -> void:
	name = "JournalSheet"
	theme_type_variation = &"SheetPanel"
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -470
	offset_right = 470
	offset_top = -760
	offset_bottom = 760
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("JOURNAL_TITLE")
	box.add_child(title)
	var note := Label.new()
	note.theme_type_variation = &"NoteLabel"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 14.4.0 (DZ2): dluga notka bez zawijania rozpychala okno poza ekran.
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = tr("JOURNAL_NOTE")
	box.add_child(note)
	_filter = Button.new()
	_filter.name = "Filter"
	_filter.custom_minimum_size = Vector2(0, 80)
	_filter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_filter.pressed.connect(func() -> void:
		only_important = not only_important
		_fill())
	box.add_child(_filter)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "Entries"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	var close := Button.new()
	close.name = "Close"
	close.text = tr("OPTIONS_CLOSE")
	close.custom_minimum_size = Vector2(0, 90)
	close.pressed.connect(queue_free)
	box.add_child(close)
	_fill()


func _fill() -> void:
	for child in _list.get_children():
		child.queue_free()
	_filter.text = tr("JOURNAL_SHOW_ALL" if only_important else "JOURNAL_SHOW_IMPORTANT")
	Game.journal_flush_batches(true)
	var all_entries: Array = Game.state.journal if Game.state != null else []
	var entries: Array = all_entries.filter(func(item: Array) -> bool:
		return not only_important or item.size() < 3 or int(item[2]) != 0)
	if entries.is_empty():
		var empty := Label.new()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.text = tr("JOURNAL_EMPTY")
		_list.add_child(empty)
		return
	var bias := int(Time.get_time_zone_from_system().get("bias", 60)) * 60
	for i in range(entries.size() - 1, -1, -1):
		var item: Array = entries[i]
		var dt := Time.get_datetime_dict_from_unix_time(int(float(item[0])) + bias)
		var row := VBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var when := Label.new()
		when.theme_type_variation = &"NoteLabel"
		when.text = "%02d.%02d, %02d:%02d" % [dt["day"], dt["month"], dt["hour"], dt["minute"]]
		row.add_child(when)
		var text := Label.new()
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(200, 0)
		# Drobne wpisy (handel, liczniki) przygaszone, wazne normalnie.
		if item.size() >= 3 and int(item[2]) == 0:
			text.modulate = Color(1, 1, 1, 0.65)
		text.text = str(item[1])
		row.add_child(text)
		_list.add_child(row)
