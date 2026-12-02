class_name TextPrompt
extends RefCounted
## 14.4.0 (TX1, wlasciciel 2.12): na telefonie w przegladarce pole tekstowe
## Godota nie przyjmowalo spacji (ani "_" / "-") w tytulach przelewow i
## nazwach ferm. Na webie z ekranem dotykowym dotkniecie pola otwiera
## systemowe okienko przegladarki (window.prompt) - klawiatura telefonu
## dziala tam w pelni: spacje, polskie litery, znaki. Na komputerze i w
## testach pole dziala jak zwykle.


## Podpina pole (LineEdit albo TextEdit). `question` - tekst w okienku.
static func attach(field: Control, question: String) -> void:
	if not active():
		return
	field.focus_entered.connect(func() -> void: _ask(field, question))


static func active() -> bool:
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available()


static func _ask(field: Control, question: String) -> void:
	field.release_focus()
	var current := ""
	var limit := 0
	if field is LineEdit:
		current = (field as LineEdit).text
		limit = (field as LineEdit).max_length
	elif field is TextEdit:
		current = (field as TextEdit).text
	var answer: Variant = JavaScriptBridge.eval("window.prompt(%s, %s)" % [
			JSON.stringify(question), JSON.stringify(current)])
	if answer == null:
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
