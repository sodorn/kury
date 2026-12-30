class_name KontoPanel
extends Control
## BZ1 (właściciel 29.12): okno konta gracza - logowanie / zakładanie konta,
## lista ferm konta i przypisanie fermy kodem + PIN-em.
##
## 15.3.9 (właściciel 30.12): okno pokazuje się ZAWSZE po starcie gry (nikt
## nie jest zalogowany automatycznie). Nazwa gracza i - przy „Zapamiętaj
## mnie” - przepustka konta zostają na urządzeniu, więc wystarczy kliknąć
## „Zaloguj” (hasła gra nie zapisuje). Okno ma własną warstwę nad całą grą
## (także nad świątecznymi animacjami) i motyw gry. Ferma przypisana do
## konta nie otworzy się bez zalogowania na to konto (Game.farm_locked) -
## wtedy okna nie da się zamknąć.

static var instance: KontoPanel

const LAYER := 45
const WIDTH := 940.0

var _sheet: PanelContainer
var _box: VBoxContainer
var _register := false
var _status: Label
var _farms_box: VBoxContainer
## Po zalogowaniu z okna startowego jedna ferma otwiera się sama.
var _auto_open := false


## Otwiera okno (start gry, Opcje, wylogowanie, zablokowana ferma).
static func open(parent: Node) -> void:
	if instance != null and is_instance_valid(instance):
		instance._build()
		return
	var layer := CanvasLayer.new()
	layer.name = "KontoLayer"
	layer.layer = LAYER
	parent.add_child(layer)
	layer.add_child(KontoPanel.new())


## Czy okno ma się samo pokazać po starcie (konta włączone, brak logowania).
static func must_show() -> bool:
	return Konta.enabled() and not Konta.logged_in()


func _ready() -> void:
	instance = self
	name = "KontoPanel"
	theme = UiTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.19, 0.12, 0.07, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.custom_minimum_size = Vector2(minf(WIDTH, get_viewport_rect().size.x - 40.0), 0)
	center.add_child(_sheet)
	Konta.result.connect(_on_result)
	Konta.farms_listed.connect(_on_farms)
	Konta.changed.connect(_build)
	_auto_open = not Konta.logged_in()
	_build()


func _exit_tree() -> void:
	if instance == self:
		instance = null


## Zamyka okno razem z jego warstwą.
func close() -> void:
	var layer := get_parent()
	if layer is CanvasLayer and layer.name == "KontoLayer":
		layer.queue_free()
	else:
		queue_free()


## Okno da się zamknąć, gdy bieżąca ferma nie jest zablokowana.
func _can_close() -> bool:
	return not Game.farm_locked


func _clear() -> void:
	for child in _sheet.get_children():
		child.queue_free()
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 20)
	_sheet.add_child(_box)


func _label(text: String, variation: StringName = &"", parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if variation != &"":
		l.theme_type_variation = variation
	(parent if parent != null else _box).add_child(l)
	return l


func _section(text: String) -> void:
	var sep := HSeparator.new()
	_box.add_child(sep)
	var l := _label(text, &"GroupLabel")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _field(node_name: String, hint: String, kind: String, limit: int, parent: Node = null) -> LineEdit:
	var e := LineEdit.new()
	e.name = node_name
	e.placeholder_text = hint
	e.max_length = limit
	e.custom_minimum_size = Vector2(0, 96)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.secret = kind == "password"
	e.set_meta("input_type", kind)
	(parent if parent != null else _box).add_child(e)
	TextPrompt.attach(e, hint)
	return e


func _button(node_name: String, text: String, variation: StringName, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.custom_minimum_size = Vector2(0, 100)
	if variation != &"":
		b.theme_type_variation = variation
	b.pressed.connect(action)
	_box.add_child(b)
	return b


func _build() -> void:
	if not is_inside_tree():
		return
	_clear()
	# Nagłówek: tytuł + własny X (gdy wolno zamknąć).
	var head := HBoxContainer.new()
	head.name = "Head"
	_box.add_child(head)
	var title := Label.new()
	title.text = tr("KONTO_TITLE")
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	if _can_close():
		var x := TextureButton.new()
		x.name = "Close"
		x.texture_normal = load("res://assets/ui/icon_close.svg")
		x.ignore_texture_size = true
		x.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		x.custom_minimum_size = Vector2(84, 84)
		x.pressed.connect(close)
		head.add_child(x)
	if Game.farm_locked:
		_label(tr("KONTO_FARM_LOCKED_NOTE") % Cloud.player_id, &"NoteLabel")
	if Konta.logged_in():
		_build_account()
	else:
		_build_login()
	_status = _label("", &"NoteLabel")
	_status.name = "Status"


func _remember_box() -> void:
	var remember := CheckBox.new()
	remember.name = "Remember"
	remember.text = tr("KONTO_REMEMBER")
	remember.button_pressed = Konta.remember
	remember.toggled.connect(func(on: bool) -> void: Konta.remember = on)
	_box.add_child(remember)


func _build_login() -> void:
	_label(tr("KONTO_INTRO_REGISTER") if _register else tr("KONTO_INTRO"))
	_label(tr("KONTO_LOGIN"), &"NoteLabel").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var login := _field("Login", tr("KONTO_LOGIN"), "text", Konta.LOGIN_MAX)
	_label(tr("KONTO_PASSWORD"), &"NoteLabel").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var password := _field("Password", tr("KONTO_PASSWORD"), "password", 64)
	var password2: LineEdit = null
	if _register:
		password2 = _field("Password2", tr("KONTO_PASSWORD2"), "password", 64)
		_label(tr("KONTO_RULES"), &"NoteLabel")
	else:
		login.text = Konta.saved_login()
		# Zapamiętane logowanie: hasło nie jest potrzebne (pokazujemy kropki).
		var saved_hint := func(t: String) -> void:
			password.placeholder_text = tr("KONTO_PASSWORD_SAVED") if Konta.has_saved(t) \
					else tr("KONTO_PASSWORD")
		saved_hint.call(login.text)
		login.text_changed.connect(saved_hint)
	_remember_box()
	_button("Go", tr("KONTO_DO_REGISTER") if _register else tr("KONTO_DO_LOGIN"), &"BuyButton", func() -> void:
		if _register:
			if password.text != password2.text:
				_show(tr("KONTO_PASS_MISMATCH"))
				return
			Konta.register(login.text, password.text)
		elif password.text.is_empty() and Konta.has_saved(login.text):
			Konta.log_in_saved()
		else:
			Konta.log_in(login.text, password.text)
		_show(tr("KONTO_WAIT")))
	_button("Switch", tr("KONTO_SWITCH_TO_LOGIN") if _register else tr("KONTO_SWITCH_TO_REGISTER"), &"", func() -> void:
		_register = not _register
		_build())
	# 15.3.7: „Graj bez konta” - tylko gdy bieżąca ferma nie jest czyjaś.
	if _can_close():
		_button("Skip", tr("KONTO_SKIP"), &"", close)


func _build_account() -> void:
	_label(tr("KONTO_LOGGED_AS") % Konta.login_name())
	_section(tr("KONTO_MY_FARMS"))
	_farms_box = VBoxContainer.new()
	_farms_box.name = "Farms"
	_farms_box.add_theme_constant_override("separation", 12)
	_box.add_child(_farms_box)
	_label(tr("KONTO_LOADING"), &"NoteLabel", _farms_box)
	Konta.list_farms()
	_section(tr("KONTO_CLAIM_TITLE"))
	_label(tr("KONTO_CLAIM_HELP"), &"NoteLabel").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var row := HBoxContainer.new()
	row.name = "ClaimRow"
	row.add_theme_constant_override("separation", 16)
	_box.add_child(row)
	var code := _field("ClaimCode", tr("KONTO_CLAIM_CODE"), "tel", Cloud.CODE_LENGTH, row)
	var pin := _field("ClaimPin", tr("KONTO_CLAIM_PIN"), "tel", Game.PIN_LENGTH, row)
	pin.size_flags_stretch_ratio = 0.6
	_button("Claim", tr("KONTO_CLAIM_GO"), &"BuyButton", func() -> void:
		Konta.claim(code.text, pin.text)
		_show(tr("KONTO_WAIT")))
	_box.add_child(HSeparator.new())
	_button("Logout", tr("KONTO_LOGOUT"), &"CullButton", func() -> void: Game.log_out_player())


func _show(text: String) -> void:
	if _status != null and is_instance_valid(_status):
		_status.text = text


func _on_result(action: String, ok: bool, msg: String) -> void:
	if not msg.is_empty():
		var text := tr(msg)
		if not ok and not Konta.last_error.is_empty() and msg.begins_with("KONTO_") \
				and msg in ["KONTO_SERVER", "KONTO_NOT_CONFIRMED"]:
			text += "\n(" + Konta.last_error.left(120) + ")"
		_show(text)
		Events.notice.emit(text)
	elif ok and action in ["rejestracja", "logowanie"]:
		Events.notice.emit(tr("KONTO_HELLO") % Konta.login_name())
	if ok and action == "przypisanie":
		Konta.list_farms()


## Otwiera fermę konta. Bieżąca, odblokowana ferma - tylko zamyka okno.
func _open_farm(code: String) -> void:
	if code == Cloud.player_id and not Game.farm_locked and Game.state != null \
			and Game.farm_access_ok(Game.farm_owner):
		get_tree().call_group("start_panel", "close_if_open")
		close()
		return
	Game.open_my_farm(code)
	close()


func _on_farms(codes: Array) -> void:
	if _farms_box == null or not is_instance_valid(_farms_box):
		return
	for child in _farms_box.get_children():
		child.queue_free()
	if codes.is_empty():
		_auto_open = false
		_label(tr("KONTO_NO_FARMS"), &"", _farms_box)
		return
	# Po zalogowaniu z okna startowego jedyna ferma konta otwiera się sama.
	if _auto_open and codes.size() == 1:
		_auto_open = false
		_open_farm(str(codes[0]))
		return
	_auto_open = false
	for c: Variant in codes:
		var code := str(c)
		var b := Button.new()
		b.name = "Farm" + code
		b.theme_type_variation = &"PrimaryButton"
		var now := code == Cloud.player_id and not Game.farm_locked
		b.text = tr("KONTO_PLAY_FARM_NOW" if now else "KONTO_PLAY_FARM") % code
		b.custom_minimum_size = Vector2(0, 96)
		b.pressed.connect(_open_farm.bind(code))
		_farms_box.add_child(b)
