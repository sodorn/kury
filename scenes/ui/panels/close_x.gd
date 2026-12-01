class_name CloseX
extends TextureButton
## 14.2.0 (XZ1, wlasciciel 1.12): czerwony "X" w prawym gornym rogu KAZDEGO
## wyskakujacego okienka. X robi dokladnie to samo co widoczny w okienku
## przycisk Anuluj / Zamknij / Wroc (naciska go), wiec nic nie zapisuje
## ani nie wysyla. Okienko bez takiego przycisku (koniec gry, gra
## wstrzymana) X nie dostaje.
##
## Doczepiany automatycznie: CloseX.watch(tree) slucha node_added i kazdy
## PanelContainer w stylu SheetPanel (albo wezel "Sheet") dostaje X.

const SIZE := 84.0
const MARGIN := 16.0
const CANCEL_NAMES := ["Cancel", "Close", "AdminClose", "No", "Back"]
const CANCEL_KEYS := ["DIALOG_CANCEL", "ADMIN_CANCEL", "OPTIONS_CLOSE", "ACH_CLOSE",
		"UNLOCK_CARD_CLOSE", "CONFIRM_NO"]

var _sheet: Control
var _target: BaseButton
var _scan := 0.0


static func watch(tree: SceneTree) -> void:
	if tree.has_meta("close_x_watch"):
		return
	tree.set_meta("close_x_watch", true)
	tree.node_added.connect(func(node: Node) -> void:
		if node is PanelContainer:
			(func() -> void: CloseX._check(node)).call_deferred())
	_scan_all(tree.root)


## 14.2.0 (WK1): zamyka WSZYSTKIE otwarte okienka z X (po wczytaniu fermy).
## Kilka przebiegow - zamkniecie jednego moze odslonic drugie.
static func close_all(tree: SceneTree) -> void:
	for _round in 4:
		var any := false
		for node in tree.get_nodes_in_group(&"close_x"):
			var x := node as CloseX
			x._refresh()
			if x.visible and x.is_visible_in_tree():
				x._on_pressed()
				any = true
		if not any:
			return


static func _scan_all(node: Node) -> void:
	if node is PanelContainer:
		CloseX._check(node)
	for child in node.get_children():
		_scan_all(child)


static func _check(node: Node) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.has_meta("close_x"):
		return
	var panel := node as PanelContainer
	if panel.theme_type_variation != &"SheetPanel" and panel.name != "Sheet":
		return
	# Panel budynku ma juz wlasne X (TextureButton "Close" w naglowku).
	var own := panel.find_child("Close", true, false)
	if own is TextureButton:
		return
	panel.set_meta("close_x", true)
	var x := CloseX.new()
	x._sheet = panel
	panel.add_child(x)


func _ready() -> void:
	name = "CloseX"
	add_to_group(&"close_x")
	top_level = true
	z_index = 20
	texture_normal = load("res://assets/ui/icon_close.svg")
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	size = Vector2(SIZE, SIZE)
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pressed.connect(_on_pressed)
	_refresh()


func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.2
		_refresh()
	if visible and is_instance_valid(_sheet):
		var rect := _sheet.get_global_rect()
		global_position = Vector2(rect.end.x - SIZE - MARGIN, rect.position.y + MARGIN)


func _refresh() -> void:
	_target = _find_cancel(_sheet) if is_instance_valid(_sheet) else null
	visible = _target != null


## Widoczny przycisk Anuluj / Zamknij w okienku (najblizszy - pierwszy
## znaleziony w kolejnosci drzewa).
func _find_cancel(node: Node) -> BaseButton:
	for child in node.get_children():
		if child == self:
			continue
		if child is Button and (child as Button).is_visible_in_tree() and _is_cancel(child as Button):
			return child as Button
		var deeper := _find_cancel(child)
		if deeper != null:
			return deeper
	return null


func _is_cancel(button: Button) -> bool:
	if CANCEL_NAMES.has(String(button.name)):
		return true
	for key: String in CANCEL_KEYS:
		if button.text == tr(key):
			return true
	return false


func _on_pressed() -> void:
	_refresh()
	if _target != null and not _target.disabled:
		_target.pressed.emit()
