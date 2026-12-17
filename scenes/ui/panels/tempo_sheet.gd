class_name TempoSheet
extends PanelContainer
## 13.7.0 (wlasciciel 29.11): ferma admina (000000), okienko "Tempo gry".
## 14.2.0 (TG1, wlasciciel 1.12): grupy ustawia sie w CZASIE ZEGARA, nie
## mnoznikiem - kazda grupa ma jedna wartosc wzorcowa (np. "jajo leghorna
## co 11 min"), a zmiana przelicza mnoznik grupy (w srodku dalej
## Czas.factor = tempo_gry x mnoznik grupy). Tempo calej gry zostaje
## mnoznikiem i dziala na wszystko. "Domyslne" = wartosci z data/czas.json
## (od 14.2.0 = ustawienia admina z 1.12). "Zapisz" chowa szkic; na
## WSZYSTKIE fermy wysyla dopiero "Wyslij na wszystkie fermy" (Panel admina).

var _pending := {}
var _values := {}
var _example: Label
var _calc: Label


func _ready() -> void:
	name = "TempoSheet"
	theme_type_variation = &"SheetPanel"
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -480
	offset_right = 480
	offset_top = -760
	offset_bottom = 760
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = tr("TEMPO_TITLE")
	box.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"NoteLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = tr("TEMPO_HINT")
	box.add_child(hint)
	_add_row(box, "tempo_gry", tr("TEMPO_GLOBAL"))
	for group: String in Czas.GROUPS:
		_add_row(box, group, tr("TEMPO_GROUP_" + group.to_upper()) + " – " + tr("TEMPO_REF_" + group.to_upper()))
	_example = Label.new()
	_example.name = "Example"
	_example.theme_type_variation = &"NoteLabel"
	_example.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_example)
	# 15.2.1 (AD3, wlasciciel 17.12): zycie NOWYCH ptakow - tu, przy innych
	# regulacjach czasu (dziala od razu, bez przycisku Zapisz).
	box.add_child(HSeparator.new())
	box.add_child(_life_row())
	box.add_child(HSeparator.new())
	# 15.0.4 (KL1): kalkulator zarobku (przelacznik admina "kalkulator").
	_calc = Label.new()
	_calc.name = "Calc"
	_calc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var calc_font := load("res://assets/fonts/DejaVuSansMono.ttf") as Font
	if calc_font != null:
		_calc.add_theme_font_override("font", calc_font)
	_calc.add_theme_font_size_override("font_size", 24)
	box.add_child(_calc)
	var save := Button.new()
	save.name = "Save"
	save.theme_type_variation = &"PrimaryButton"
	save.text = tr("TEMPO_SAVE")
	save.pressed.connect(func() -> void:
		Game.admin_set_tempo(pending_settings())
		hide()
		_refresh_options())
	box.add_child(save)
	var reset := Button.new()
	reset.name = "Reset"
	reset.text = tr("TEMPO_RESET_ALL")
	reset.pressed.connect(func() -> void:
		var base := Czas.file_settings()
		_pending = {"tempo_gry": float(base["tempo_gry"])}
		for group: String in Czas.GROUPS:
			_pending[group] = float((base["tempo"] as Dictionary)[group])
		_refresh())
	box.add_child(reset)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("DIALOG_CANCEL")
	cancel.pressed.connect(hide)
	box.add_child(cancel)


func _refresh_options() -> void:
	var options := get_parent()
	if options != null and options.has_method("_refresh_values"):
		options.call("_refresh_values")


## Otwiera z obecnymi ustawieniami gry (albo niewyslanym szkicem admina).
func open() -> void:
	var now := Game.admin_draft_tempo()
	_pending = {"tempo_gry": float(now["tempo_gry"])}
	for group: String in Czas.GROUPS:
		_pending[group] = float((now["tempo"] as Dictionary).get(group, 1.0))
	_refresh()
	show()


## Mnozniki do zapisu (jak w historii ustawien): tempo_gry + tempo grup.
func pending_settings() -> Dictionary:
	var tempo := {}
	for group: String in Czas.GROUPS:
		tempo[group] = clampf(float(_pending.get(group, 1.0)), Czas.TEMPO_MIN, Czas.TEMPO_MAX)
	return {"tempo_gry": float(_pending.get("tempo_gry", 1.0)), "tempo": tempo}


## Wartosc wzorcowa grupy w CZASIE NATURY (sekundy). Na zegarku:
## / (tempo_gry x mnoznik grupy).
static func reference_nature(group: String) -> float:
	var bal := GameData.balance()
	var leghorn := GameData.breed("leghorn")
	match group:
		"jaja":
			return float(leghorn.get("egg_seconds", 0.0))
		"pasza":
			return float(bal.get("hunger", {}).get("grace_seconds", 0.0))
		"inkubacja":
			return float(leghorn.get("incubate_seconds", 0.0))
		"dorastanie":
			return float(leghorn.get("grow_seconds", 0.0))
		"psucie":
			return float(bal.get("economy", {}).get("egg_spoil_seconds", 0.0))
		"lis":
			return float(bal.get("fox", {}).get("roll_seconds", 0.0))
		"choroba":
			return float(bal.get("disease", {}).get("calm_seconds_min", 0.0))
		"budowy":
			var ups: Array = bal.get("buildings", {}).get("coop", {}).get("upgrades", [])
			return float((ups[0] as Dictionary).get("build_seconds", 0.0)) if not ups.is_empty() else 0.0
		"pies":
			var dogs: Array = bal.get("buildings", {}).get("dog", {}).get("upgrades", [])
			if dogs.is_empty():
				return 0.0
			var dog: Dictionary = dogs[mini(2, dogs.size() - 1)]
			return (float(dog.get("life_seconds_min", 0.0)) + float(dog.get("life_seconds_max", 0.0))) / 2.0
		"zwloki":
			return float(bal.get("disease", {}).get("corpse_plague_seconds", 0.0))
		"starzenie":
			var birds: Dictionary = bal.get("birds", {})
			return (float(birds.get("life_seconds_min", 0.0)) + float(birds.get("life_seconds_max", 0.0))) / 2.0
	return 0.0


## Czas wzorcowy grupy na ZEGARKU przy ustawieniach z okienka (sekundy).
func clock_seconds(group: String) -> float:
	var factor := float(_pending.get("tempo_gry", 1.0)) * float(_pending.get(group, 1.0))
	return reference_nature(group) / maxf(0.000001, factor)


## Ustawia czas wzorcowy grupy na zegarku -> przelicza mnoznik grupy.
func set_clock(group: String, seconds: float) -> void:
	var nature := reference_nature(group)
	if nature <= 0.0:
		return
	seconds = maxf(1.0, seconds)
	var factor := nature / (seconds * maxf(0.000001, float(_pending.get("tempo_gry", 1.0))))
	_pending[group] = clampf(factor, Czas.TEMPO_MIN, Czas.TEMPO_MAX)
	_refresh()


## Krok "+" / "−" dopasowany do skali: do 10 min co minute, do 1 h co 5 min,
## do doby co 15 min, wyzej co godzine.
static func clock_step(seconds: float) -> float:
	if seconds < 600.0:
		return 60.0
	if seconds < 3600.0:
		return 300.0
	if seconds < 86400.0:
		return 900.0
	return 3600.0


## ÷2 / ×2. Tempo calej gry: mnoznik (calkowity). Grupa: CZAS na zegarku
## (×2 = dwa razy dluzej).
func scale_value(key: String, factor: float) -> void:
	if key == "tempo_gry":
		_pending[key] = whole_tempo(float(_pending.get(key, 1.0)) * factor)
		_refresh()
	else:
		set_clock(key, clock_seconds(key) * factor)


## "+" / "−". Tempo calej gry o dokladnie 1; grupa o krok czasu.
func step_value(key: String, delta: int) -> void:
	if key == "tempo_gry":
		_pending[key] = whole_tempo(round(float(_pending.get(key, 1.0))) + delta)
		_refresh()
		return
	set_clock(key, snap_step(clock_seconds(key), delta))


## 14.4.0 (TS1, wlasciciel 2.12): "+" / "−" do RÓWNEJ wartosci kroku, np. przy
## kroku 5 min: 33 -> 35 (+) albo 30 (−), dalej 40, 45... Minimum 1 min.
static func snap_step(now: float, delta: int) -> float:
	var step := clock_step(now if delta > 0 else now - 1.0)
	var units := now / step
	var target := (floorf(units + 0.0001) + 1.0) * step if delta > 0 \
			else (ceilf(units - 0.0001) - 1.0) * step
	return maxf(60.0, target)



## Grupa wraca do wartosci domyslnej (data/czas.json).
func default_value(key: String) -> void:
	var base := Czas.file_settings()
	if key == "tempo_gry":
		_pending[key] = float(base["tempo_gry"])
	else:
		_pending[key] = float((base["tempo"] as Dictionary)[key])
	_refresh()


## Tempo z panelu: liczba calkowita, od 1 do Czas.TEMPO_MAX.
static func whole_tempo(value: float) -> float:
	return clampf(round(value), 1.0, Czas.TEMPO_MAX)


func _add_row(box: VBoxContainer, key: String, text: String) -> void:
	# 14.4.0 (TS1): "Domyslne" w linii z opisem - wartosc ma wiecej miejsca
	# i nie lamie sie w waskiej kolumnie.
	var head := HBoxContainer.new()
	head.name = "Head_" + key
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var row := HBoxContainer.new()
	row.name = "Row_" + key
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for pair: Array in [["÷2", 0.5], ["−", -1], ["+", 1], ["×2", 2.0]]:
		var button := Button.new()
		button.text = pair[0]
		button.custom_minimum_size = Vector2(96, 76)
		if pair[0] == "−" or pair[0] == "+":
			var delta: int = pair[1]
			button.pressed.connect(func() -> void: step_value(key, delta))
		else:
			var factor: float = pair[1]
			button.pressed.connect(func() -> void: scale_value(key, factor))
		row.add_child(button)
		if pair[0] == "−":
			var value := Label.new()
			value.name = "Value"
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.custom_minimum_size = Vector2(200, 0)
			value.add_theme_font_size_override("font_size", 28)
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(value)
			_values[key] = value
	var reset := Button.new()
	reset.name = "Default"
	reset.text = tr("TEMPO_DEFAULT")
	reset.custom_minimum_size = Vector2(0, 64)
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset.pressed.connect(func() -> void: default_value(key))
	head.add_child(reset)


func _refresh() -> void:
	var base := Czas.file_settings()
	for key: String in _values:
		var value: Label = _values[key]
		if key == "tempo_gry":
			value.text = "×%s" % _fmt(float(_pending.get(key, 1.0)))
			continue
		var text := NumberFormat.duration(clock_seconds(key))
		# Lis: kostka nie czesciej niz fox.min_roll_real_seconds zegara.
		if key == "lis":
			var floor_s := float(GameData.balance().get("fox", {}).get("min_roll_real_seconds", 0.0))
			if clock_seconds(key) < floor_s:
				text = tr("TEMPO_FOX_FLOOR") % NumberFormat.duration(floor_s)
		var is_default := absf(float(_pending.get(key, 1.0)) - float((base["tempo"] as Dictionary)[key])) < 0.0001 \
				and absf(float(_pending.get("tempo_gry", 1.0)) - float(base["tempo_gry"])) < 0.0001
		value.text = text + ("" if not is_default else "\n" + tr("TEMPO_IS_DEFAULT"))
	_example.text = tr("TEMPO_EXAMPLE2") % _fmt(float(base["tempo_gry"]))
	_calc.visible = Czas.switch_on("kalkulator")
	if _calc.visible:
		_calc.text = calc_text(Czas.settings_at(), pending_settings())


## 15.0.4 (KL1): tabelka "teraz -> po zmianie" dla trzech wzorcowych ferm.
static func calc_text(now: Dictionary, after: Dictionary) -> String:
	var a := EarningsCalc.all(now)
	var b := EarningsCalc.all(after)
	var lines: PackedStringArray = [TranslationServer.translate("KL1_TITLE")]
	for i in a.size():
		lines.append("")
		lines.append(TranslationServer.translate(String(EarningsCalc.FARMS[i][0])))
		for key: String in ["eggs", "chicks", "feed", "net"]:
			var x := float((a[i] as Dictionary)[key])
			var y := float((b[i] as Dictionary)[key])
			var pct := ""
			if absf(x) > 0.01:
				pct = " (%+d%%)" % int(round((y - x) / absf(x) * 100.0))
			lines.append("  %-8s %9s -> %9s%s" % [TranslationServer.translate("KL1_" + key.to_upper()),
					NumberFormat.money(x), NumberFormat.money(y), pct])
		lines.append("  %-8s %9s -> %9s" % [TranslationServer.translate("KL1_DAY"),
				NumberFormat.money(float((a[i] as Dictionary)["net"]) * 24.0),
				NumberFormat.money(float((b[i] as Dictionary)["net"]) * 24.0)])
	lines.append("")
	lines.append(TranslationServer.translate("KL1_NOTE"))
	return "\n".join(lines)


static func _fmt(value: float) -> String:
	if value >= 10.0 or absf(value - round(value)) < 0.01:
		return str(int(round(value)))
	return ("%.2f" % value).rstrip("0").rstrip(".").replace(".", ",")


## 15.0.5 (ZY1): najdluzsze zycie ptaka w dniach, od razu na wszystkie fermy.
func _life_row() -> Control:
	var box := VBoxContainer.new()
	box.name = "LifeDays"
	var label := Label.new()
	label.name = "LifeLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var update := func() -> void:
		label.text = tr("ADMIN_LIFE_DAYS") % [Game.bird_life_max_days(), Game.bird_life_min_days()]
	for d: int in [-5, -1, 1, 5]:
		var b := Button.new()
		b.name = "Life%+d" % d
		b.text = "%+d" % d
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 92)
		b.pressed.connect(func() -> void:
			Game.admin_set_life_days(Game.bird_life_max_days() + d)
			update.call())
		row.add_child(b)
	update.call()
	return box
