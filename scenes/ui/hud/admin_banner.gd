class_name AdminBanner
extends PanelContainer
## 15.2.0 (BN1, wlasciciel 17.12): krotka wiadomosc admina u gory ekranu
## u WSZYSTKICH graczy (np. "Dzis o 20:00 prace techniczne"). Jasnoniebieskie
## tlo, granatowe litery, bez zamykania - wisi, dopoki admin nie wylaczy.
## Tekst: Czas.banner_text (wiersz "ustawienia_gry", klucz "banner").

const BG := Color("#CFE8F7")
const TEXT := Color("#1C2E5E")
const TOP := 186.0

var _label: Label


func _ready() -> void:
	name = "AdminBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_left = 150
	offset_right = -150
	offset_top = TOP
	offset_bottom = TOP
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = Color("#8FBEDD")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.name = "BannerText"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", TEXT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	Events.resources_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var text := Czas.banner_text
	visible = not text.is_empty()
	if _label.text != text:
		_label.text = text


## Wysokosc paska (0, gdy ukryty) - baner konkursu przesuwa sie pod niego.
func used_height() -> float:
	return size.y + 10.0 if visible else 0.0
