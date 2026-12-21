class_name ResourceCounter
extends PanelContainer
## Licznik zasobu w gornym pasku: ikona + liczba.

@export var icon: Texture2D
## Licznik pieniedzy pokazuje kwote ze zlotowkami, reszta - zwykla liczbe.
@export var is_money := false

## Kolory licznika z limitem: ostrzegawczy tuz przed koncem miejsca i czerwony,
## gdy miejsca juz nie ma.
const NEARLY_FULL_COLOR := Color(0.82, 0.52, 0.16)
const FULL_COLOR := Color(0.78, 0.20, 0.18)

var _value := -1.0
var _text := ""

@onready var _icon: TextureRect = $Row/Icon
@onready var _label: Label = $Row/Value


func _ready() -> void:
	_icon.texture = icon


## 13.1.0: duze liczby skrocone (500k, 12k), pasza w tonach.
@export var is_feed := false


func set_value(value: float) -> void:
	var text := NumberFormat.compact_feed(value) if is_feed else NumberFormat.compact(value)
	_set_text(value, text)


## Licznik z gornym limitem, np. "33/60" przy kurach: tyle ptakow mieszka
## w kurniku na tyle miejsc. Jaja w inkubatorze i pisklęta celowo sie tu NIE
## licza — proba pokazania ich jako "33+27/60" skonczyla sie tym, ze pasek
## byl nieczytelny. Rezerwacja miejsc widoczna jest w panelu Kurnika.
## 15.3.0 (IN1): `pending` - piskleta i jaja w inkubatorze, ktore juz maja
## zarezerwowane miejsce w kurniku ("174+96/270").
func set_value_of(value: int, limit: int, pending: int = 0) -> void:
	var shown := "%s/%s" % [NumberFormat.grouped(value), NumberFormat.grouped(limit)]
	if pending > 0:
		shown = "%s+%s/%s" % [NumberFormat.grouped(value), NumberFormat.grouped(pending), NumberFormat.grouped(limit)]
	_set_text(float(value), shown)
	value += pending
	if value >= limit:
		_label.add_theme_color_override("font_color", FULL_COLOR)
	elif value >= limit - 2:
		_label.add_theme_color_override("font_color", NEARLY_FULL_COLOR)
	else:
		_label.remove_theme_color_override("font_color")


func _set_text(value: float, text: String) -> void:
	if text == _text:
		return
	var animate := _value >= 0.0
	_value = value
	_text = text
	_label.text = text
	if animate:
		_pop()


func _pop() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(1.12, 1.12)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
