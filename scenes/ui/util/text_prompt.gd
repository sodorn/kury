class_name TextPrompt
extends RefCounted
## 14.4.0 (TX1, wlasciciel 2.12): na telefonie w przegladarce pole tekstowe
## Godota nie przyjmowalo spacji (ani "_" / "-") w tytulach przelewow i
## nazwach ferm. Na webie z ekranem dotykowym dotkniecie pola otwiera
## systemowe okienko przegladarki (window.prompt) - klawiatura telefonu
## dziala tam w pelni: spacje, polskie litery, znaki. Na komputerze i w
## testach pole dziala jak zwykle.
##
## 14.4.1 (hotfix 3.12, wlasciciel: "przelew zawiesza gre"): okienko bylo
## otwierane wprost z focus_entered - po zamknieciu przegladarka oddawala
## fokus grze, pole znow dostawalo fokus i okienko otwieralo sie w kolko
## (gra wygladala na zawieszona). Teraz: pole nie bierze fokusu, okienko
## otwiera dotkniecie (puszczenie palca), prompt idzie w osobnym zadaniu JS
## (setTimeout), a gra co 0,1 s sprawdza wynik - nic nie blokuje petli gry
## i naraz moze byc tylko jedno okienko.

static var _busy := false


## Podpina pole (LineEdit albo TextEdit). `question` - tekst w okienku.
static func attach(field: Control, question: String) -> void:
	if not active():
		return
	field.focus_mode = Control.FOCUS_NONE
	field.gui_input.connect(func(event: InputEvent) -> void:
		var released := (event is InputEventMouseButton and not (event as InputEventMouseButton).pressed
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
				or (event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed)
		if released:
			field.accept_event()
			_ask(field, question))


static func active() -> bool:
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available()


static func _ask(field: Control, question: String) -> void:
	if _busy:
		return
	_busy = true
	var current := ""
	var limit := 0
	if field is LineEdit:
		current = (field as LineEdit).text
		limit = (field as LineEdit).max_length
	elif field is TextEdit:
		current = (field as TextEdit).text
	JavaScriptBridge.eval(("window.__kuryPrompt = {done: false, value: null};"
			+ "setTimeout(function () { var v = window.prompt(%s, %s);"
			+ " window.__kuryPrompt = {done: true, value: v}; }, 30);") % [
			JSON.stringify(question), JSON.stringify(current)])
	var tree := field.get_tree()
	var waited := 0.0
	while waited < 600.0:
		await tree.create_timer(0.1).timeout
		waited += 0.1
		if JavaScriptBridge.eval("window.__kuryPrompt && window.__kuryPrompt.done ? 1 : 0") == 1:
			break
	_busy = false
	var answer: Variant = JavaScriptBridge.eval("window.__kuryPrompt ? window.__kuryPrompt.value : null")
	if answer == null or not is_instance_valid(field):
		return
	var text := str(answer)
	if limit > 0:
		text = text.left(limit)
	if field is LineEdit:
		var line := field as LineEdit
		line.text = text
		line.text_changed.emit(text)
	elif field is TextEdit:
		var area := field as TextEdit
		area.text = text
		area.text_changed.emit()
