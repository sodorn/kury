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
	Events.ask_confirm.connect(_confirm)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_feed.is_feed = true
	# 14.2.0 (XZ1): czerwony X w kazdym wyskakujacym okienku.
	CloseX.watch(get_tree())
	Events.farm_loaded.connect(_close_all_popups)
	Events.pin_required.connect(_ask_pin_for_load)
	# 14.1.2 (A12): pasek przyciskow admina na dole usuniety - wszystko
	# w panelu admina (zloty heksagram obok zebatki).
	_make_night_label()
	_make_status_badges()
	_make_options()
	# 13.8.0 (A6): lopata do zakopania zwlok, pod panelami.
	var shovel := ShovelButton.new()
	_root.add_child(shovel)
	# 14.2.0 (A13): Paruvex obok lopaty.
	var paruvex := ParuvexButton.new()
	_root.add_child(paruvex)
	# 14.4.0 (PV1/IK2): obie ikony POD wszystkimi okienkami.
	_root.move_child(shovel, _root.get_node("AchievementsPanel").get_index())
	_root.move_child(paruvex, _root.get_node("AchievementsPanel").get_index())
	# 15.1.0 (KW1): konkurs pieknosci - baner pod okienkami.
	var contest := ContestPanel.new()
	_root.add_child(contest)
	_root.move_child(contest, _root.get_node("AchievementsPanel").get_index())
	# 15.2.0 (BN1): banner admina - pod okienkami, nad wybiegiem.
	var admin_banner := AdminBanner.new()
	_root.add_child(admin_banner)
	_root.move_child(admin_banner, _root.get_node("AchievementsPanel").get_index())
	# 15.0.0 (KW1): panel Stado (z kurnika).
	_root.add_child(FlockPanel.new())
	# 13.8.0 (B3): samouczek nad wszystkim.
	_root.add_child(Tutorial.new())
	# 15.0.0: okienko CO NOWEGO (zamyka sie tylko X-em).
	_root.add_child(NewsPanel.new())
	# 14.1.1: zaslona globalnej pauzy / blokady / wylaczenia - nad wszystkim.
	_root.add_child(FrozenOverlay.new())
	# BZ1 (pilot kont): bez zalogowania okno konta zaslania gre.
	if KontoPanel.must_show():
		_root.add_child(KontoPanel.new())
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


## 14.7.0 (KL2, PZ1): znaczki stanu pod gwiazdka - klatwa (do konca zarazy)
## i pozar (do ugaszenia / spalenia). Dotkniecie pokazuje szczegoly.
var _badges: VBoxContainer


func _make_status_badges() -> void:
	_badges = VBoxContainer.new()
	_badges.name = "StatusBadges"
	_badges.add_theme_constant_override("separation", 8)
	_badges.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_badges.offset_left = 24
	_badges.offset_top = 300
	_root.add_child(_badges)
	_root.move_child(_badges, _root.get_node("AchievementsPanel").get_index())
	for pair: Array in [["CurseBadge", Color("#7B3FA0")], ["FireBadge", Color("#D9481F")]]:
		var badge := Button.new()
		badge.name = pair[0]
		badge.custom_minimum_size = Vector2(150, 64)
		badge.add_theme_font_size_override("font_size", 26)
		var style := StyleBoxFlat.new()
		style.bg_color = pair[1]
		style.set_corner_radius_all(32)
		style.border_color = Color("#FFF3D6")
		style.set_border_width_all(4)
		for state_name in ["normal", "hover", "pressed", "focus"]:
			badge.add_theme_stylebox_override(state_name, style)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.visible = false
		_badges.add_child(badge)
	(_badges.get_node("CurseBadge") as Button).pressed.connect(func() -> void:
		Events.alert.emit(tr("ALERT_CURSED_TITLE"), tr("CURSE_BADGE_INFO") % Game.state.cursed_by))
	(_badges.get_node("FireBadge") as Button).pressed.connect(func() -> void:
		Events.alert.emit(tr("ALERT_FIRE_TITLE"), Game.fire_status_text()))
	Events.resources_changed.connect(_refresh_badges)
	Events.farm_loaded.connect(_refresh_badges)
	_refresh_badges()


func _refresh_badges() -> void:
	if _badges == null or Game.state == null:
		return
	var curse := _badges.get_node("CurseBadge") as Button
	curse.visible = not Game.state.cursed_by.is_empty()
	curse.text = tr("CURSE_BADGE")
	var fire := _badges.get_node("FireBadge") as Button
	fire.visible = Game.state.fire_active()
	fire.text = tr("FIRE_BADGE")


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
	_money.set_value(state.money)
	_eggs.set_value(state.egg_count())
	_feed.set_value(floor(state.feed))
	_animals.set_value_of(state.coop_occupied(), state.coop_capacity(), state.coop_reserved())


## 14.2.0 (PA1, wlasciciel 1.12): kazda akcja admina na INNEJ fermie -
## wybor fermy z listy (bez wpisywania kodu), potem potwierdzenie Tak / Anuluj.
## `ask_key` - pytanie z %s na nazwe i kod fermy.
func _pick_and_confirm(title_key: String, ask_key: String, action: Callable) -> void:
	_pick_farm(title_key, func(code: String, name: String) -> void:
		_confirm(tr(ask_key) % _farm_line(code, name), func() -> void: action.call(code)))


func _farm_line(code: String, name: String) -> String:
	return "„%s” · %s" % [Game.farm_label(name), code]


## Lista ferm (nazwa + kod) do wyboru.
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
		old.name = "FoxFarmAskOld"
		old.queue_free()
	var panel := PanelContainer.new()
	panel.name = "FoxFarmAsk"
	panel.theme_type_variation = &"SheetPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(720, 0)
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


## Pytanie Tak / Anuluj.
func _confirm(text: String, action: Callable) -> void:
	var parts := _dialog(text)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var yes := Button.new()
	yes.name = "Yes"
	yes.theme_type_variation = &"SellButton"
	yes.text = tr("DIALOG_YES")
	yes.custom_minimum_size = Vector2(0, 100)
	yes.pressed.connect(func() -> void:
		panel.queue_free()
		action.call())
	box.add_child(yes)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.custom_minimum_size = Vector2(0, 90)
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## Przelew admina: kwota + Tytulem (PT1).
func _ask_gift_amount(code: String, name: String) -> void:
	var parts := _dialog(tr("ADMIN_GIFT_AMOUNT") % _farm_line(code, name))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var keypad := CodeKeypad.new()
	keypad.name = "Amount"
	keypad.amount_mode = true
	box.add_child(keypad)
	var label := Label.new()
	label.text = tr("SEND_TITLE_LABEL")
	box.add_child(label)
	var title_edit := LineEdit.new()
	title_edit.name = "TitleEdit"
	title_edit.placeholder_text = tr("TRANSFER_ADMIN_TITLE")
	title_edit.max_length = Game.TITLE_MAX
	title_edit.custom_minimum_size = Vector2(0, 80)
	box.add_child(title_edit)
	TextPrompt.attach(title_edit, tr("SEND_TITLE_LABEL"))
	var send := func() -> void:
		if not keypad.code().is_valid_int() or int(keypad.code()) <= 0:
			Events.notice.emit(tr("HINT_GIFT_BAD_AMOUNT"))
			return
		panel.queue_free()
		Game.admin_gift(code, int(keypad.code()), title_edit.text)
	keypad.submitted.connect(func(_amount: String) -> void: send.call())
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("SEND_GO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(send)
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## 14.5.0 (UR1): event urodzinowy na wybranej fermie - imie na baner
## (moze byc puste), potem Wyslij / Anuluj.
func _ask_birthday(code: String, name: String = "") -> void:
	var parts := _dialog(tr("ADMIN_BIRTHDAY_ASK") % _farm_line(code, name))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var edit := LineEdit.new()
	edit.name = "BirthdayName"
	edit.placeholder_text = tr("ADMIN_BIRTHDAY_NAME")
	edit.max_length = 30
	edit.custom_minimum_size = Vector2(0, 80)
	box.add_child(edit)
	TextPrompt.attach(edit, tr("ADMIN_BIRTHDAY_NAME"))
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("SEND_GO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(func() -> void:
		panel.queue_free()
		Game.admin_birthday_elsewhere(code, edit.text))
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## 14.7.0 (PZ1): pozar - wybor budynku, potem Tak / Anuluj. Wlasny kod =
## pozar od razu na tej fermie (LOKALNIE, do testu).
func _ask_fire(code: String, name: String = "") -> void:
	var own := code == Cloud.player_id
	var farm := tr("ADMIN_FIRE_HERE_FARM") if own else _farm_line(code, name)
	var parts := _dialog(tr("ADMIN_FIRE_PICK_BUILDING") % farm)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	for id: String in FarmState.FIRE_BUILDINGS:
		var pick := Button.new()
		pick.name = "Fire_" + id
		pick.theme_type_variation = &"SellButton"
		pick.text = Game.fire_building_name(id)
		pick.custom_minimum_size = Vector2(0, 96)
		pick.pressed.connect(func() -> void:
			panel.queue_free()
			_confirm(tr("ADMIN_FIRE_ASK") % [Game.fire_building_name(id), farm],
					func() -> void: Game.admin_fire(code, id)))
		box.add_child(pick)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.custom_minimum_size = Vector2(0, 90)
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## 14.3.0 (WD1): wiadomosc od admina - na jedna ferme (code) albo na
## wszystkie (code pusty, wtedy jeszcze Tak / Anuluj).
func _ask_message(code: String = "", name: String = "") -> void:
	var all := code.is_empty()
	var parts := _dialog(tr("ADMIN_MESSAGE_ALL_ASK") if all else tr("ADMIN_MESSAGE_ASK") % _farm_line(code, name))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var edit := TextEdit.new()
	edit.name = "MessageEdit"
	edit.placeholder_text = tr("ADMIN_MESSAGE_PLACEHOLDER")
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 280)
	box.add_child(edit)
	TextPrompt.attach(edit, tr("ADMIN_MESSAGE_PLACEHOLDER"))
	var send := func() -> void:
		var text := edit.text.strip_edges().left(Game.MESSAGE_MAX)
		if text.is_empty():
			Events.notice.emit(tr("HINT_MESSAGE_EMPTY"))
			return
		panel.queue_free()
		if all:
			_confirm(tr("ADMIN_MESSAGE_ALL_CONFIRM") % text, func() -> void: Game.admin_message_all(text))
		else:
			Game.admin_message(code, text)
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("SEND_GO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(send)
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## 15.3.0 (AD4): admin wpisuje nowa nazwe wybranej fermy, potem Tak / Anuluj.
func _ask_rename(code: String, name: String) -> void:
	var parts := _dialog(tr("ADMIN_RENAME_ASK") % _farm_line(code, name))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var edit := LineEdit.new()
	edit.name = "RenameEdit"
	edit.max_length = FarmState.FARM_NAME_MAX
	edit.text = name
	edit.custom_minimum_size = Vector2(0, 90)
	box.add_child(edit)
	TextPrompt.attach(edit, tr("ADMIN_RENAME_PLACEHOLDER"))
	var send := func() -> void:
		var clean := FarmState.clean_farm_name(edit.text)
		if clean.is_empty():
			Events.notice.emit(tr("HINT_MESSAGE_EMPTY"))
			return
		panel.queue_free()
		_confirm(tr("ADMIN_RENAME_CONFIRM") % [code, clean], func() -> void: Game.admin_rename_farm(code, clean))
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("SEND_GO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(send)
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## 15.3.0 (ZG1): gracz zglasza blad albo pomysl (max 1000 znakow, 5 dziennie).
func _ask_report() -> void:
	var left := Game.reports_left_today()
	var parts := _dialog(tr("REPORT_ASK") % [Game.REPORT_MAX_CHARS, left])
	var panel: PanelContainer = parts[0]
	panel.name = "ReportAsk"
	var box: VBoxContainer = parts[1]
	var edit := TextEdit.new()
	edit.name = "ReportEdit"
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 360)
	edit.set_meta("max_length", Game.REPORT_MAX_CHARS)
	edit.placeholder_text = tr("REPORT_PLACEHOLDER")
	box.add_child(edit)
	TextPrompt.attach(edit, tr("REPORT_PLACEHOLDER"))
	var count := Label.new()
	count.name = "ReportCount"
	count.theme_type_variation = &"NoteLabel"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(count)
	var status := Label.new()
	status.name = "ReportStatus"
	status.theme_type_variation = &"NoteLabel"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	var update := func() -> void:
		if edit.text.length() > Game.REPORT_MAX_CHARS:
			edit.text = edit.text.left(Game.REPORT_MAX_CHARS)
		count.text = "%d / %d" % [edit.text.length(), Game.REPORT_MAX_CHARS]
	update.call()
	edit.text_changed.connect(update)
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("REPORT_SEND")
	go.custom_minimum_size = Vector2(0, 100)
	go.disabled = left <= 0
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)
	var on_result := func(ok: bool, text: String) -> void:
		if not is_instance_valid(panel):
			return
		if ok:
			panel.queue_free()
			_info(text)
		else:
			status.text = text
			go.disabled = false
	Game.report_result.connect(on_result, CONNECT_ONE_SHOT)
	go.pressed.connect(func() -> void:
		var err := Game.send_report(edit.text)
		if err.is_empty():
			go.disabled = true
			status.text = tr("START_LOADING")
		else:
			status.text = err)


## Okienko z tekstem i przyciskiem Zamknij.
func _info(text: String) -> PanelContainer:
	var parts := _dialog(text)
	var panel: PanelContainer = parts[0]
	var ok := Button.new()
	ok.name = "Close"
	ok.theme_type_variation = &"PrimaryButton"
	ok.text = tr("OPTIONS_CLOSE")
	ok.custom_minimum_size = Vector2(0, 100)
	ok.pressed.connect(panel.queue_free)
	(parts[1] as VBoxContainer).add_child(ok)
	return panel


## 15.3.0 (ZG1): admin - lista zgloszen (najnowsze najpierw), dotkniecie = caly tekst.
func _open_reports() -> void:
	var parts := _dialog(tr("ADMIN_REPORTS_TITLE"))
	var panel: PanelContainer = parts[0]
	panel.name = "Reports"
	var box: VBoxContainer = parts[1]
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(0, 900)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var fill := func() -> void:
		if not is_instance_valid(list):
			return
		for c in list.get_children():
			c.queue_free()
		if Game.reports.is_empty():
			var none := Label.new()
			none.text = tr("ADMIN_REPORTS_NONE") if Game.reports_loaded else tr("START_LOADING")
			list.add_child(none)
		for i in Game.reports.size():
			var b := Button.new()
			b.name = "Report_%d" % i
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = report_line(i)
			if not bool((Game.reports[i]["payload"] as Dictionary).get("przeczytane", false)):
				b.theme_type_variation = &"BuyButton"
			var idx := i
			b.pressed.connect(func() -> void: _show_report(idx))
			list.add_child(b)
	fill.call()
	Events.resources_changed.connect(fill)
	panel.tree_exiting.connect(func() -> void: Events.resources_changed.disconnect(fill))
	var close_b := Button.new()
	close_b.name = "Close"
	close_b.text = tr("OPTIONS_CLOSE")
	close_b.pressed.connect(panel.queue_free)
	box.add_child(close_b)
	Game.refresh_reports()


## "3. 21.12 23:40 · 666478 Kurza Wolka · Tekst zgloszenia..."
static func report_line(i: int) -> String:
	var r: Dictionary = Game.reports[i]
	var p: Dictionary = r["payload"]
	var when := Time.get_datetime_dict_from_unix_time(int(float(p.get("czas", r["updated_at"])) + Daylight.polish_offset(float(p.get("czas", r["updated_at"])))))
	var head := str(p.get("tekst", "")).replace("\n", " ")
	if head.length() > 60:
		head = head.left(60) + "…"
	return "%d. %02d.%02d %02d:%02d · %s %s · %s" % [Game.reports.size() - i, when["day"], when["month"],
			when["hour"], when["minute"], str(p.get("kod", "")), str(p.get("nazwa", "")), head]


func _show_report(i: int) -> void:
	if i < 0 or i >= Game.reports.size():
		return
	var p: Dictionary = Game.reports[i]["payload"]
	var panel := _info("%s\n\n%s\n\n%s" % [report_line(i).get_slice(" · ", 0) + " · " + str(p.get("kod", "")) + " " + str(p.get("nazwa", "")),
			str(p.get("tekst", "")), tr("ADMIN_REPORT_VERSION") % str(p.get("wersja", "?"))])
	panel.name = "ReportOne"
	var read := Button.new()
	read.name = "Read"
	read.theme_type_variation = &"BuyButton"
	read.text = tr("ADMIN_REPORT_READ")
	read.custom_minimum_size = Vector2(0, 100)
	read.disabled = bool(p.get("przeczytane", false))
	read.pressed.connect(func() -> void:
		Game.admin_mark_report_read(i)
		panel.queue_free())
	panel.get_child(0).add_child(read)
	panel.get_child(0).move_child(read, panel.get_child(0).get_child_count() - 2)


## 15.2.0 (BN1): admin wpisuje tekst bannera (max Czas.BANNER_MAX, od 15.3.8 225 znakow), potem Tak / Anuluj.
func _ask_banner() -> void:
	var parts := _dialog(tr("ADMIN_BANNER_ASK") % Czas.BANNER_MAX)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var edit := LineEdit.new()
	edit.name = "BannerEdit"
	edit.max_length = Czas.BANNER_MAX
	edit.placeholder_text = tr("ADMIN_BANNER_PLACEHOLDER")
	edit.text = Czas.banner_text
	edit.custom_minimum_size = Vector2(0, 90)
	box.add_child(edit)
	TextPrompt.attach(edit, tr("ADMIN_BANNER_PLACEHOLDER"))
	var count := Label.new()
	count.name = "BannerCount"
	count.theme_type_variation = &"NoteLabel"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var update := func(t: String) -> void: count.text = "%d / %d" % [t.length(), Czas.BANNER_MAX]
	update.call(edit.text)
	edit.text_changed.connect(update)
	box.add_child(count)
	var send := func() -> void:
		var text := edit.text.strip_edges().left(Czas.BANNER_MAX)
		if text.is_empty():
			Events.notice.emit(tr("HINT_MESSAGE_EMPTY"))
			return
		panel.queue_free()
		_confirm(tr("ADMIN_BANNER_CONFIRM") % text, func() -> void: Game.admin_set_banner(text))
	var go := Button.new()
	go.name = "Send"
	go.theme_type_variation = &"BuyButton"
	go.text = tr("SEND_GO")
	go.custom_minimum_size = Vector2(0, 100)
	go.pressed.connect(send)
	box.add_child(go)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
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


## 14.2.0 (WK1, wlasciciel 1.12): po wczytaniu fermy z kodu nie zostaje
## zadne okienko - Opcje, klawiatura kodu, panele budynkow, osiagniecia.
func _close_all_popups() -> void:
	CloseX.close_all(get_tree())
	for node in _root.get_children():
		if node is OptionsPanel:
			(node as OptionsPanel).close()
		elif node.name == "BuildingPanel" and (node as Control).visible:
			node.call("close")
		elif node.name == "AchievementsPanel" and node.has_method("is_open") and node.call("is_open"):
			node.call("close_panel")


## 14.2.0 (PN1): wczytywana ferma ma PIN - 4 cyfry, Anuluj = nie wczytujemy.
func _ask_pin_for_load(code: String) -> void:
	var parts := _dialog(tr("PIN_ASK_LOAD") % code)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	panel.name = "PinAsk"
	var keypad := CodeKeypad.new()
	keypad.name = "PinKeypad"
	keypad.code_length = Game.PIN_LENGTH
	box.add_child(keypad)
	keypad.submitted.connect(func(pin: String) -> void:
		if Game.submit_pin(code, pin):
			panel.queue_free()
		else:
			keypad.clear())
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(func() -> void:
		Game.cancel_pin()
		panel.queue_free())
	box.add_child(cancel)


## 14.2.0 (PN1): Opcje -> PIN fermy. Bez PIN-u: nowy (dwa razy). Z PIN-em:
## Zmien (nowy dwa razy) albo Usun.
func open_pin_settings() -> void:
	if not Game.has_pin():
		_ask_new_pin("")
		return
	var parts := _dialog(tr("PIN_HAVE"))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	var change := Button.new()
	change.name = "PinChange"
	change.text = tr("PIN_CHANGE")
	change.custom_minimum_size = Vector2(0, 90)
	change.pressed.connect(func() -> void:
		panel.queue_free()
		_ask_new_pin(""))
	box.add_child(change)
	var remove := Button.new()
	remove.name = "PinRemove"
	remove.theme_type_variation = &"CullButton"
	remove.text = tr("PIN_REMOVE")
	remove.custom_minimum_size = Vector2(0, 90)
	remove.pressed.connect(func() -> void:
		panel.queue_free()
		_confirm(tr("PIN_REMOVE_ASK"), Game.remove_pin))
	box.add_child(remove)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)


## Nowy PIN: `first` pusty = pierwsze wpisanie, inaczej powtorzenie.
func _ask_new_pin(first: String) -> void:
	var parts := _dialog(tr("PIN_NEW") if first.is_empty() else tr("PIN_REPEAT"))
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]
	panel.name = "PinNew"
	var keypad := CodeKeypad.new()
	keypad.name = "PinKeypad"
	keypad.code_length = Game.PIN_LENGTH
	box.add_child(keypad)
	keypad.submitted.connect(func(pin: String) -> void:
		panel.queue_free()
		if first.is_empty():
			_ask_new_pin(pin)
		elif pin == first:
			Game.set_pin(pin)
		else:
			Events.notice.emit(tr("HINT_PIN_MISMATCH")))
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(panel.queue_free)
	box.add_child(cancel)
