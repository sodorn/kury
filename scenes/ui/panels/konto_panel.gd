class_name KontoPanel
extends Control
## BZ1 (właściciel 29.12): okno konta gracza - logowanie / zakładanie konta,
## lista ferm konta i przypisanie fermy kodem + PIN-em.
## Bez zalogowania okno zasłania grę i nie da się go zamknąć (wymuszone
## konto). 15.3.6: konta dla wszystkich (Konta.enabled()).

static var instance: KontoPanel

var _dim: ColorRect
var _sheet: PanelContainer
var _box: VBoxContainer
var _register := false
var _status: Label
var _farms_box: VBoxContainer


## Otwiera okno (np. z Opcji).
static func open(parent: Node) -> void:
	if instance != null and is_instance_valid(instance):
		instance._build()
		return
	parent.add_child(KontoPanel.new())


## Czy okno ma się samo pokazać po starcie (konta włączone, brak logowania).
static func must_show() -> bool:
	return Konta.enabled() and not Konta.logged_in()


func _ready() -> void:
	instance = self
	name = "KontoPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = Color(0.19, 0.12, 0.07, 0.85)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.theme_type_variation = &"SheetPanel"
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	_sheet.custom_minimum_size = Vector2(900, 0)
	add_child(_sheet)
	Konta.result.connect(_on_result)
	Konta.farms_listed.connect(_on_farms)
	Konta.changed.connect(_build)
	_build()


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _clear() -> void:
	for child in _sheet.get_children():
		child.queue_free()
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 18)
	_sheet.add_child(_box)


func _label(text: String, variation: StringName = &"") -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if variation != &"":
		l.theme_type_variation = variation
	_box.add_child(l)
	return l


func _field(node_name: String, hint: String, kind: String, limit: int) -> LineEdit:
	var e := LineEdit.new()
	e.name = node_name
	e.placeholder_text = hint
	e.max_length = limit
	e.custom_minimum_size = Vector2(0, 96)
	e.secret = kind == "password"
	e.set_meta("input_type", kind)
	_box.add_child(e)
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
	_label(tr("KONTO_TITLE"), &"TitleLabel")
	if Konta.logged_in():
		_build_account()
	else:
		_build_login()
	_status = _label("", &"NoteLabel")
	_status.name = "Status"


func _build_login() -> void:
	_label(tr("KONTO_INTRO"))
	var login := _field("Login", tr("KONTO_LOGIN"), "text", Konta.LOGIN_MAX)
	var password := _field("Password", tr("KONTO_PASSWORD"), "password", 64)
	var password2: LineEdit = null
	if _register:
		password2 = _field("Password2", tr("KONTO_PASSWORD2"), "password", 64)
		_label(tr("KONTO_RULES"), &"NoteLabel")
	_button("Go", tr("KONTO_DO_REGISTER") if _register else tr("KONTO_DO_LOGIN"), &"BuyButton", func() -> void:
		if _register:
			if password.text != password2.text:
				_show(tr("KONTO_PASS_MISMATCH"))
				return
			Konta.register(login.text, password.text)
		else:
			Konta.log_in(login.text, password.text)
		_show(tr("KONTO_WAIT")))
	_button("Switch", tr("KONTO_SWITCH_TO_LOGIN") if _register else tr("KONTO_SWITCH_TO_REGISTER"), &"", func() -> void:
		_register = not _register
		_build())
	# 15.3.7 (właściciel 30.12): okno nie może zamknąć gry przed graczem,
	# któremu konto nie działa - „Graj bez konta” zamyka je do następnego
	# uruchomienia (fermy bez konta działają jak dotąd).
	_button("Skip", tr("KONTO_SKIP"), &"", func() -> void: queue_free())


func _build_account() -> void:
	_label(tr("KONTO_LOGGED_AS") % Konta.login_name())
	_label(tr("KONTO_MY_FARMS"), &"NoteLabel")
	_farms_box = VBoxContainer.new()
	_farms_box.name = "Farms"
	_farms_box.add_theme_constant_override("separation", 10)
	_box.add_child(_farms_box)
	Konta.list_farms()
	_label(tr("KONTO_CLAIM_TITLE"), &"NoteLabel")
	var code := _field("ClaimCode", tr("KONTO_CLAIM_CODE"), "tel", Cloud.CODE_LENGTH)
	# 15.3.6: podpowiedz - kod fermy z tego urzadzenia.
	if Cloud.player_id.length() == Cloud.CODE_LENGTH:
		code.text = Cloud.player_id
	var pin := _field("ClaimPin", tr("KONTO_CLAIM_PIN"), "tel", Game.PIN_LENGTH)
	_button("Claim", tr("KONTO_CLAIM_GO"), &"BuyButton", func() -> void:
		Konta.claim(code.text, pin.text)
		_show(tr("KONTO_WAIT")))
	_button("Close", tr("KONTO_CLOSE"), &"", func() -> void: queue_free())
	_button("Logout", tr("KONTO_LOGOUT"), &"", func() -> void: Konta.log_out())


func _show(text: String) -> void:
	if _status != null and is_instance_valid(_status):
		_status.text = text


func _on_result(action: String, ok: bool, msg: String) -> void:
	if not msg.is_empty():
		var text := tr(msg)
		if not ok and not Konta.last_error.is_empty() and msg.begins_with("KONTO_"):
			text += "\n(" + Konta.last_error.left(120) + ")"
		_show(text)
		Events.notice.emit(text)
	elif ok and action in ["rejestracja", "logowanie"]:
		Events.notice.emit(tr("KONTO_HELLO") % Konta.login_name())
	if ok and action == "przypisanie":
		Konta.list_farms()


func _on_farms(codes: Array) -> void:
	if _farms_box == null or not is_instance_valid(_farms_box):
		return
	for child in _farms_box.get_children():
		child.queue_free()
	if codes.is_empty():
		var none := Label.new()
		none.text = tr("KONTO_NO_FARMS")
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_farms_box.add_child(none)
		return
	for c: Variant in codes:
		var code := str(c)
		var b := Button.new()
		b.name = "Farm" + code
		b.text = tr("KONTO_OPEN_FARM") % code
		b.custom_minimum_size = Vector2(0, 90)
		b.pressed.connect(func() -> void:
			Game.open_my_farm(code)
			queue_free())
		_farms_box.add_child(b)
