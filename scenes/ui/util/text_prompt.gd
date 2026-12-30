class_name TextPrompt
extends RefCounted
## Pola tekstowe na telefonie w przegladarce (nazwa fermy, tytul przelewu,
## wiadomosc admina, imie na urodziny).
##
## Historia:
## - 14.4.0 (TX1): pole Godota na telefonie nie przyjmowalo spacji, "_" ani
##   "-" -> systemowe okienko przegladarki (window.prompt).
## - 14.4.1: okienko otwieralo sie w kolko (fokus) -> otwieranie dotknieciem.
## - 14.7.0 (TX2, wlasciciel 3.12): czarne okienko „Komunikat ze strony…”
##   wygladalo brzydko. Teraz nad polem gry pojawia sie zwykle pole HTML
##   (<input> / <textarea>) w kolorach gry, dokladnie w miejscu pola Godota.
##   Klawiatura telefonu dziala w pelni (spacje, polskie litery, znaki).
##   Tekst na biezaco trafia do pola gry; Enter albo dotkniecie obok konczy
##   pisanie. Na komputerze i w testach pole dziala jak zwykle.

static var _busy := false


## Podpina pole (LineEdit albo TextEdit). `question` - podpowiedz w polu.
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
			_edit(field, question))


## 15.3.7 (właściciel 30.12, zgłoszenie kolegi): na komputerze w przeglądarce
## nie dało się nic wpisać w pola konta (nazwa / hasło) - pole Godota nie
## dostawało klawiatury. Teraz pole HTML także na komputerze (cała gra web).
static func active() -> bool:
	return OS.has_feature("web")


## Kod JS: tworzy pole HTML nad podanym prostokatem (we wspolrzednych gry).
const JS_OPEN := """
(function (x, y, w, h, vw, multi, value, hint, limit, kind) {
  var old = document.getElementById('kury-input');
  if (old) old.remove();
  var canvas = document.querySelector('canvas');
  var r = canvas.getBoundingClientRect();
  var s = r.width / vw;
  var el = document.createElement(multi ? 'textarea' : 'input');
  el.id = 'kury-input';
  // BZ1: haslo (kropki) i liczby (klawiatura cyfr) - meta "input_type".
  if (!multi) el.type = kind || 'text';
  if (kind === 'tel') el.inputMode = 'numeric';
  el.value = value;
  el.placeholder = hint;
  if (limit > 0) el.maxLength = limit;
  el.autocomplete = 'off';
  el.style.cssText = 'position:fixed;z-index:1000;box-sizing:border-box;'
    + 'left:' + (r.left + x * s) + 'px;top:' + (r.top + y * s) + 'px;'
    + 'width:' + (w * s) + 'px;height:' + (h * s) + 'px;'
    + 'font:600 ' + Math.max(16, 30 * s) + 'px sans-serif;color:#5A3E2B;'
    + 'background:#FFF8E8;border:' + Math.max(2, 4 * s) + 'px solid #8A5A44;'
    + 'border-radius:' + (18 * s) + 'px;padding:0 ' + (18 * s) + 'px;outline:none;resize:none;';
  window.__kuryInput = {done: false, value: value};
  var finish = function () {
    if (window.__kuryInput.done) return;
    window.__kuryInput = {done: true, value: el.value};
    el.remove();
  };
  el.addEventListener('input', function () { window.__kuryInput.value = el.value; });
  el.addEventListener('blur', finish);
  el.addEventListener('keydown', function (e) {
    if (e.key === 'Enter' && !(multi && e.shiftKey)) { e.preventDefault(); finish(); }
  });
  document.body.appendChild(el);
  el.focus();
  try { el.setSelectionRange(el.value.length, el.value.length); } catch (e) {}
})(%s, %s, %s, %s, %s, %s, %s, %s, %s, %s);
"""


static func _edit(field: Control, question: String) -> void:
	if _busy:
		return
	_busy = true
	var rect := field.get_global_rect()
	var view := field.get_viewport().get_visible_rect().size
	var multi := field is TextEdit
	var current := (field as LineEdit).text if field is LineEdit else (field as TextEdit).text
	var limit := (field as LineEdit).max_length if field is LineEdit else int(field.get_meta("max_length", 0))
	JavaScriptBridge.eval(JS_OPEN % [rect.position.x, rect.position.y, rect.size.x, rect.size.y,
			view.x, "true" if multi else "false", JSON.stringify(current), JSON.stringify(question), limit,
			JSON.stringify(String(field.get_meta("input_type", "text")))])
	var tree := field.get_tree()
	var waited := 0.0
	var last := current
	while waited < 900.0:
		await tree.create_timer(0.1).timeout
		waited += 0.1
		if not is_instance_valid(field) or not field.is_visible_in_tree():
			JavaScriptBridge.eval("var e = document.getElementById('kury-input'); if (e) e.blur();")
		var value: Variant = JavaScriptBridge.eval("window.__kuryInput ? window.__kuryInput.value : ''")
		if is_instance_valid(field) and value != null and str(value) != last:
			last = str(value)
			_put_text(field, last)
		if JavaScriptBridge.eval("window.__kuryInput && window.__kuryInput.done ? 1 : 0") == 1:
			break
	_busy = false
	var final: Variant = JavaScriptBridge.eval("window.__kuryInput ? window.__kuryInput.value : null")
	if final != null and is_instance_valid(field):
		_put_text(field, str(final))


static func _put_text(field: Control, text: String) -> void:
	if field is LineEdit:
		var line := field as LineEdit
		if line.max_length > 0:
			text = text.left(line.max_length)
		if line.text != text:
			line.text = text
			line.text_changed.emit(text)
	elif field is TextEdit:
		var area := field as TextEdit
		if area.text != text:
			area.text = text
			area.text_changed.emit()
