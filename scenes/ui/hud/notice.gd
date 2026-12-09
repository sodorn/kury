class_name Notice
extends PanelContainer
## Krotkie komunikaty, np. "skonczyla sie pasza".
##
## 14.6.0 (NT1 + NT2, wlasciciel 3.12 / 4.12): komunikaty nie sa juz u gory
## (zaslanialy gwiazdke i zebatke) i nie zastepuja sie nawzajem (dwa naraz
## przykrywaly jeden drugi). Teraz ustawiaja sie w kolejce NA DOLE ekranu:
## kazdy komunikat to osobny dymek, nowy pojawia sie na dole, starsze
## przesuwaja sie w gore i znikaja po kolei. Najwyzej MAX_VISIBLE naraz;
## ten sam tekst nie dubluje sie (przedluza tylko czas istniejacego).
## Ten wezel (z hud.tscn) sluzy jako wzor wygladu i sam jest ukryty.

const VISIBLE_SECONDS := 4.5
const FADE := 0.25
const MAX_VISIBLE := 4
const BOTTOM_MARGIN := 70.0

var _stack: VBoxContainer


func _ready() -> void:
	modulate.a = 0.0
	hide()
	_stack = VBoxContainer.new()
	_stack.name = "NoticeStack"
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.alignment = BoxContainer.ALIGNMENT_END
	_stack.add_theme_constant_override("separation", 10)
	_stack.anchor_left = 0.5
	_stack.anchor_right = 0.5
	_stack.anchor_top = 1.0
	_stack.anchor_bottom = 1.0
	_stack.offset_left = -480.0
	_stack.offset_right = 480.0
	_stack.offset_top = -BOTTOM_MARGIN
	_stack.offset_bottom = -BOTTOM_MARGIN
	_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Osobna warstwa nad HUD-em - komunikat widac nad kazdym okienkiem, a
	# kolejnosc okienek w HUD-zie sie nie zmienia.
	var layer := CanvasLayer.new()
	layer.name = "NoticeLayer"
	layer.layer = 50
	layer.add_child(_stack)
	add_child(layer)
	# CanvasLayer przerywa dziedziczenie motywu HUD-u - ten sam motyw gry.
	_stack.theme = UiTheme.build()
	Events.notice.connect(show_text)


## Ile komunikatow jest teraz na ekranie (testy).
func visible_count() -> int:
	if _stack == null or not is_instance_valid(_stack):
		return 0
	return _stack.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()


func show_text(text: String) -> void:
	if text.is_empty() or _stack == null:
		return
	for child: Node in _stack.get_children():
		if child.is_queued_for_deletion():
			continue
		if child.has_meta("text") and str(child.get_meta("text")) == text:
			_start(child as Control)
			return
	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.set_meta("text", text)
	var style := get_theme_stylebox("panel")
	if style != null:
		bubble.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.theme_type_variation = &"NoteLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	bubble.add_child(label)
	bubble.modulate.a = 0.0
	_stack.add_child(bubble)
	var alive: Array = _stack.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	while alive.size() > MAX_VISIBLE:
		(alive.pop_front() as Node).queue_free()
	_start(bubble)


func _start(bubble: Control) -> void:
	if bubble.has_meta("tween"):
		var old: Variant = bubble.get_meta("tween")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tween := bubble.create_tween()
	bubble.set_meta("tween", tween)
	tween.tween_property(bubble, "modulate:a", 1.0, FADE)
	tween.tween_interval(VISIBLE_SECONDS)
	tween.tween_property(bubble, "modulate:a", 0.0, FADE)
	tween.tween_callback(bubble.queue_free)
