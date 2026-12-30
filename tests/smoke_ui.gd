extends Node
## Test dymny z oknem: uruchamia scene glowna i sprawdza, czy rozgrywka
## reaguje — budynki otwieraja panel, kury stoja na wybiegu, jajko da sie
## zebrac dotknieciem, a przyciski w sklepie dzialaja. Zapisuje zrzuty ekranu.
##   godot --path . res://tests/smoke_ui.tscn -- <katalog_na_zrzuty>
## Wymaga wyswietlania (na serwerze: xvfb-run).

var _failed := 0
var _out_dir := "user://"
var _main: Node


func _ready() -> void:
	# 13.0: testy ida w dzien, niezaleznie od godziny uruchomienia.
	Daylight.force = 0
	# 13.8.0: samouczek sam sie nie pokazuje (zaslanialby klikane przyciski);
	# ma osobny test w _test_options.
	Tutorial.auto_start = false
	NewsPanel.auto_start = false
	OptionsPanel.auto_name = false
	# Testy NIGDY na prawdziwy serwer (patrz Cloud.use_test_server). Wyjatek:
	# backend.json wskazuje lokalny udawany serwer - wtedy zostawiamy go.
	if not Cloud.is_test_server():
		Cloud.use_test_server()
	_check(Cloud.is_test_server(), "test dymny nie rozmawia z baza graczy")
	# Odroczone, bo w trakcie _ready() drzewo sceny jest zajete i add_child()
	# na korzeniu zostalby odrzucony.
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0].trim_suffix("/") + "/"

	# Gra wczytuje zapis przy starcie, wiec przed zbudowaniem sceny kasujemy go
	# i zaczynamy od stanu poczatkowego — inaczej kolejne uruchomienia testu
	# dziedziczylyby stado i jaja z poprzedniego.
	SaveGame.clear()
	Game.new_game()

	# Przy wlaczonym serwerze odpowiedz na startowy pull przychodzi po chwili
	# i podmienia stan gry. Czekamy na nia tutaj, zeby nie wpadla w srodek
	# ktoregos testu i nie sprzatnela mu jaj z wybiegu.
	if Cloud.is_enabled():
		await get_tree().create_timer(3.0).timeout
		SaveGame.clear()
		Game.new_game()

	# Udajemy swieze urzadzenie, zeby zobaczyc ekran powitalny. Pierwszy test
	# go zamyka, wiec reszta leci jak zwykle.
	Game.is_new_player = true

	_main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child(_main)
	await _frames(20)
	# Symulacja chodzi dalej w tle i przy wolnym renderze (xvfb) potrafi w czasie
	# testu znosić jaja, co psuje liczenia. Na czas testu ja zatrzymujemy
	# i zmieniamy stan recznie.
	Game.set_process(false)
	# GAME OVER tylko we wlasnym tescie - inne testy zostawiaja stado bez
	# koguta albo bez grosza i plansza zaslonilaby reszte.
	Game.game_over_enabled = false
	_shot("farma.png")

	await _test_start_screen()
	await _test_buildings()
	await _test_hens()
	await _test_egg_pickup()
	await _test_shop()
	await _test_options()
	await _test_incubator_panel()
	await _test_sell_hen()
	await _test_no_feed_notice()
	await _test_unlock_popup()
	await _test_farm_code_restore()
	await _test_sick_and_fox_look()
	await _test_fox_lurk_and_fence()
	await _test_bush_dog_rush()
	await _test_feed_panels()
	_test_map_level_badges()
	await _test_night_view()
	await _test_upgrade_looks()
	await _test_panel_width()
	await _test_dog_breeds()
	await _test_fox_death()
	await _test_achievements()
	await _test_away_report()
	await _test_birthday()
	await _test_fire()
	await _test_xmas()
	await _test_flock()
	await _test_news()
	await _test_contest_ui()
	await _test_1530_ui()
	await _test_game_over_screen()
	await _test_konto_panel()

	SaveGame.clear()
	print("TEST DYMNY: %s" % ("OK" if _failed == 0 else "%d BLEDOW" % _failed))
	get_tree().quit(1 if _failed > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  OK   " + label)
	else:
		_failed += 1
		printerr("  BLAD " + label)


func _test_buildings() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	var title: Label = panel.get_node("Sheet/Content/Header/Title")
	for def: Dictionary in GameData.buildings():
		var id: String = def["id"]
		var building: Node2D = _main.get_node("Farm/Objects").get_node(id.capitalize())
		await _tap(_canvas_point(building, Vector2(0, -150)))
		await _frames(30)
		_check(panel.is_open() and title.text == tr(def["name"]), "panel budynku '%s'" % id)
		if id == "shop":
			_shot("panel_sklep.png")
		if id == "coop":
			await _check_dog_offer(panel)
		if id == "incubator":
			# 14.0 (I1): przycisk "Wloz po 3 jaja kazdej rasy" na gorze listy.
			var each := panel.find_child("IncubateEach", true, false) as Button
			_check(each != null and each.visible and each.text.contains("każdej rasy"),
					"I1: przycisk wkladania jaj kazdej rasy")
			await _check_incubator_upgrade(panel)
		await _tap(Vector2(540, 260))
		await _frames(30)
		_check(not panel.visible, "panel '%s' zamyka sie dotknieciem tla" % id)



## Pies ma byc do kupienia OD RAZU, bez plotu jako warunku, i ma stac przed
## plotem, bo jest tanszy. Wlasciciel szukal go w panelu i nie znalazl —
## test pilnuje, zeby przycisk nie zniknal po jakiejs przyszlej przebudowie.
func _check_dog_offer(panel: Control) -> void:
	await _frames(20)
	var rows: VBoxContainer = panel.get_node(
			"Sheet/Content/Scroll/Gutter/Scrollable/Rows")
	var actions: VBoxContainer = panel.get_node(
			"Sheet/Content/Scroll/Gutter/Scrollable/Upgrades")
	var scrollable: VBoxContainer = panel.get_node("Sheet/Content/Scroll/Gutter/Scrollable")
	_check(actions.get_index() < rows.get_index(),
			"rozbudowa stoi NAD informacjami o budynku (wlasciciel, 25.11)")
	var stany := "\n".join(_labels_in(rows))
	_check(stany.contains(tr("PANEL_FOX_FENCE")), "kurnik pokazuje stan plotu")
	_check(stany.contains(tr("PANEL_FOX_DOG")), "kurnik pokazuje stan psa")

	var pies := -1
	var plot := -1
	var teksty: Array[String] = []
	var index := 0
	for node in _controls_of_type(actions, "Button"):
		var button := node as Button
		if not button.visible:
			continue
		teksty.append(button.text)
		if button.text.contains(tr("PANEL_BUY_DOG").split(" za")[0]) and pies < 0:
			pies = index
		if button.text.contains(tr("PANEL_GUARD_SLIDE").split(" za")[0]) and plot < 0:
			plot = index
		index += 1
	# 14.2.0 (PS1): psa nie kupuje sie juz w kurniku - jest w sklepie.
	_check(pies < 0, "14.2.0: w kurniku nie ma juz zakupu psa: %s" % "; ".join(teksty))
	_check(plot >= 0, "jest przycisk zakupu plotu")
	# Szukamy NIEPODSTAWIONYCH wzorcow, a nie samego znaku procenta — napis
	# o plocie slusznie zawiera "60%".
	for tekst in teksty:
		var czysty := tekst.contains("%s") or tekst.contains("%d")
		_check(not czysty, "przycisk ma podstawione wszystkie wartosci: %s" % tekst)
	# 12.22 (wlasciciel 25.11): rozbudowa, pies i plot to NISKIE suwaki na jedna
	# linijke, a nazwa i dzialanie stoja malym drukiem nad nimi.
	await _frames(4)
	for node in _controls_of_type(actions, "Button"):
		var b := node as Button
		# 15.0.0 (KW1): "Stado" to przejscie do panelu, nie transakcja.
		if b.visible and b.name != "OpenFlock" and b.name != "CancelUpgrade":
			_check(b is SlideButton and (b as SlideButton).compact and b.size.y <= 80.0,
					"suwak na jedna linijke: '%s' (%.0f px)" % [b.text, b.size.y])
	var opisy: Array[String] = []
	for node in actions.find_children("*", "Label", true, false):
		if (node as Label).is_visible_in_tree() and not (node as Label).text.is_empty():
			opisy.append((node as Label).text)
	var opis := " | ".join(opisy)
	var nastepny := String(Game.state.upgrade_entry("coop").get("name", ""))
	_check(opis.contains(nastepny), "nad suwakiem widac nazwe nastepnego kurnika '%s' (%s)" % [nastepny, opis])
	_check(opis.contains(_first_name("guard")),
			"nad suwakiem widac nazwe plotu z pliku rozbudow (%s)" % opis)
	_shot("panel_kurnik_suwaki.png")


func _first_name(id: String) -> String:
	return String((GameData.balance()["buildings"][id]["upgrades"][0] as Dictionary).get("name", ""))


## Wlasciciel zglosil, ze przycisk rozbudowy inkubatora jest "caly czas
## wyszarzony". Sprawdzamy to wprost: z pusta kiesznia ma byc wyszarzony,
## a po dosypaniu pieniedzy — klikalny.
func _check_incubator_upgrade(panel: Control) -> void:
	var actions: VBoxContainer = panel.get_node(
			"Sheet/Content/Scroll/Gutter/Scrollable/Upgrades")
	var cena := float(Game.state.next_incubator_upgrade().get("price", 0))
	_check(cena > 0.0, "jest co kupowac w inkubatorze (%.0f zl)" % cena)

	var przycisk: Button = null
	for node in _controls_of_type(actions, "Button"):
		var b := node as Button
		if b.visible and b.text.contains(tr("PANEL_UPGRADE_SLIDE").split(" za")[0]):
			przycisk = b
	_check(przycisk != null, "jest przycisk rozbudowy inkubatora")
	if przycisk == null:
		return

	var kasa := Game.state.money
	Game.state.money = cena - 1.0
	await _frames(20)
	_check(przycisk.disabled, "bez pieniedzy przycisk jest wyszarzony")
	_check(przycisk.text.contains(tr("PANEL_MISSING_MONEY").split(" ")[0]),
			"wyszarzony przycisk mowi, ze brakuje pieniedzy")
	# Dopisek nie moze sie mnozyc przy kolejnych odswiezeniach.
	var raz := przycisk.text
	await _frames(40)
	_check(przycisk.text == raz,
			"napis nie rosnie przy kazdym odswiezeniu (%s)" % przycisk.text)

	Game.state.money = cena + 10.0
	# 14.8.4: na wolnym serwerze CI 20 klatek bywalo za malo na odswiezenie.
	await _frames(20)
	for i in 20:
		if not przycisk.disabled:
			break
		await _frames(10)
	_check(not przycisk.disabled,
			"z pieniedzmi przycisk da sie kliknac (tekst: %s)" % przycisk.text)

	_check(przycisk is SlideButton, "rozbudowa to suwak, nie zwykly przycisk")
	var poziom := Game.state.incubator_level
	await _tap(przycisk.get_global_rect().get_center())
	await _frames(10)
	_check(not Game.state.is_building("incubator"), "samo dotkniecie suwaka nic nie buduje")
	await _slide(przycisk as SlideButton)
	await _frames(20)
	_check(Game.state.is_building("incubator"), "przesuniety suwak zaczyna budowe")
	_check(Game.state.incubator_level == poziom, "w trakcie budowy poziom jeszcze stary")
	_check(przycisk.disabled and przycisk.text.contains(tr("BUILD_WHAT_INCUBATOR") + " w budowie"),
			"w trakcie budowy suwak mowi, ze trwa budowa (%s)" % przycisk.text)
	var paski := 0
	for node in _controls_of_type(actions, "ProgressBar"):
		if (node as Control).is_visible_in_tree():
			paski += 1
	_check(paski == 1, "pod suwakiem widac pasek budowy")
	_shot("panel_inkubator_budowa.png")
	# Tabliczka na budynku na farmie.
	var farm: Node2D = _main.get_node("Farm")
	farm._sync_buildings()
	await _frames(4)
	var tabliczka := farm.get_node_or_null("Objects/Incubator/BuildSign")
	_check(tabliczka != null, "nad inkubatorem wisi tabliczka budowy")
	if tabliczka != null:
		var napis := (tabliczka.get_node("Box/Rows/Label") as Label).text
		_check(napis.contains(":") and napis.begins_with(tr("BUILD_WHAT_INCUBATOR")),
				"RB2: tabliczka mowi, co sie buduje, i odlicza czas (%s)" % napis)
	panel.close()
	await _frames(30)
	_shot("budowa_na_farmie.png")
	(Game.state.construction["incubator"] as Array)[0] = 0.001
	Simulation.advance(Game.state, 1.0)
	farm._sync_buildings()
	await _frames(10)
	_check(Game.state.incubator_level == poziom + 1,
			"po budowie inkubator ma kolejny poziom (%d -> %d)" % [poziom, Game.state.incubator_level])
	_check(farm.get_node_or_null("Objects/Incubator/BuildSign") == null,
			"po budowie tabliczka znika")
	Events.building_tapped.emit("incubator", null)
	await _frames(30)
	Game.state.money = kasa


## Widoczny przycisk o danym napisie, gdziekolwiek w interfejsie.
func _button_labelled(label: String) -> Button:
	for node in _controls_of_type(_main, "Button"):
		var button := node as Button
		if button.visible and button.is_visible_in_tree() and button.text == label:
			return button
	return null


func _test_hens() -> void:
	var hens := _nodes_of_type("FarmChicken")
	_check(hens.size() == Game.state.hen_count(), "liczba kur w scenie zgadza sie ze stanem gry")
	var before: Array[Vector2] = []
	for hen: Node2D in hens:
		before.append(hen.position)
	await _frames(90)
	var moved := 0
	for i in hens.size():
		if (hens[i] as Node2D).position.distance_to(before[i]) > 1.0:
			moved += 1
	_check(moved > 0, "kury chodza po wybiegu (ruszylo sie %d z %d)" % [moved, hens.size()])


func _test_egg_pickup() -> void:
	Game.state.eggs_on_ground.append("leghorn")
	Game.state.eggs_on_ground.append("leghorn")
	Events.eggs_laid.emit(2)
	# Scena dokleja jajka przy swoim cyklicznym odswiezeniu, a nie od razu po
	# sygnale — czekamy, az dojdzie do dwoch, zamiast zgadywac liczbe klatek.
	var eggs := await _wait_for_nodes("GroundEgg", 2)
	_check(eggs.size() == 2, "jajka pojawily sie na wybiegu (jest %d)" % eggs.size())
	_shot("jajka.png")
	if eggs.is_empty():
		return
	# Jedno dotkniecie zgarnia wszystko w promieniu `run.pickup_radius`.
	# Ustawiamy jajka tak, zeby jedno bylo w zasiegu, a drugie daleko poza nim.
	var radius := float(GameData.balance().get("run", {}).get("pickup_radius", 300.0))
	var first := eggs[0] as Node2D
	var second := eggs[1] as Node2D
	second.position = first.position + Vector2(0.0, radius * 0.5)
	var far := eggs[2] as Node2D if eggs.size() > 2 else null
	var stored_before := Game.state.egg_count()
	await _tap(_canvas_point(first, Vector2(0, -38)))
	await _frames(40)
	_check(Game.state.egg_count() == stored_before + 2,
			"jedno dotkniecie zgarnia jajka z calego poblizu (+%d)" % [
				Game.state.egg_count() - stored_before])
	var left := await _wait_for_nodes("GroundEgg", 0)
	_check(left.is_empty(), "zebrane jajka znikaja z wybiegu (zostalo %d)" % left.size())

	# Jajko poza promieniem ma zostac na miejscu.
	Game.state.eggs_on_ground.append("leghorn")
	Game.state.eggs_on_ground.append("leghorn")
	Events.eggs_laid.emit(2)
	var pair := await _wait_for_nodes("GroundEgg", 2)
	if pair.size() == 2:
		var near := pair[0] as Node2D
		var away := pair[1] as Node2D
		away.position = near.position + Vector2(radius * 2.0, 0.0)
		var before_far := Game.state.egg_count()
		await _tap(_canvas_point(near, Vector2(0, -38)))
		await _frames(40)
		_check(Game.state.egg_count() == before_far + 1,
				"jajko poza promieniem zostaje na wybiegu")
		var rest := await _wait_for_nodes("GroundEgg", 1)
		_check(rest.size() == 1, "i dalej tam lezy (jest %d)" % rest.size())
		for node in rest:
			(node as GroundEgg).collect()
		await _frames(30)
	# 14.9.0 (JZ2): duzo jajek - jedno dotkniecie = jedno odswiezenie ekranu.
	for i in 150:
		Game.state.eggs_on_ground.append("leghorn")
	Events.resources_changed.emit()
	var many := await _wait_for_nodes("GroundEgg", 100)
	if not many.is_empty():
		var refreshes := [0]
		var count_it := func() -> void: refreshes[0] += 1
		Events.resources_changed.connect(count_it)
		var before_many := Game.state.egg_count()
		var t0 := Time.get_ticks_msec()
		(many[0] as GroundEgg)._collect_around()
		var took := Time.get_ticks_msec() - t0
		Events.resources_changed.disconnect(count_it)
		_check(refreshes[0] == 1 and Game.state.egg_count() > before_many,
				"JZ2: dotkniecie przy 150 jajkach - jedno odswiezenie (%d), zebrane %d, %d ms"
				% [refreshes[0], Game.state.egg_count() - before_many, took])
		Game.state.eggs_on_ground.clear()
		Events.resources_changed.emit()
		await _frames(30)


## 13.1.0: zebatka z opcjami pokazuje wersje gry i kod fermy.
func _test_options() -> void:
	var panel := _main.get_node_or_null("Hud/Root/OptionsPanel") as OptionsPanel
	_check(panel != null, "jest panel opcji")
	if panel == null:
		return
	var bp := _main.get_node("Hud/Root/BuildingPanel")
	if bp.has_method("close"):
		bp.call("close")
	await _frames(10)
	var gear := panel.get_node("Gear") as Button
	gear.emit_signal("pressed")
	await _frames(10)
	_check(panel.is_open(), "zebatka otwiera opcje")
	var version := panel.find_child("OPTIONS_VERSION", true, false) as Label
	_check(version != null and version.text == GameData.VERSION, "w opcjach widac wersje gry")
	_shot("opcje.png")
	# 14.4.0 (OP1): okno w ekranie, przewija sie; przyciski nad informacjami.
	var o_sheet := panel.get_node("Sheet") as Control
	var o_box := panel.find_child("Box", true, false) as VBoxContainer
	var vp := _main.get_viewport().get_visible_rect().size
	_check(o_sheet.get_global_rect().end.y <= vp.y + 1.0 and o_sheet.get_global_rect().position.y >= -1.0
			and panel.find_child("Scroll", true, false) is ScrollContainer,
			"OP1: Opcje mieszcza sie w ekranie i przewijaja (%s)" % str(o_sheet.get_global_rect()))
	var load_idx := panel.find_child("LoadCode", true, false).get_index()
	var ver_idx := version.get_parent().get_index()
	_check(o_box != null and load_idx < ver_idx and panel.find_child("EggMode", true, false) != null,
			"OP1/JZ1: przyciski nad informacjami, jest wybor zbierania jajek")
	# 14.9.0 (PG1): podrecznik gracza na caly ekran, przewijany.
	(panel.find_child("Handbook", true, false) as Button).pressed.emit()
	await _frames(8)
	var hb := panel.find_child("HandbookSheet", true, false) as Control
	var hb_text := panel.find_child("HandbookSheet", true, false).find_child("Text", true, false) as Label if hb != null else null
	_check(hb != null and hb.visible and hb_text != null and hb_text.text.contains("PODRECZNIK GRACZA")
			and hb_text.text.contains("POZAR") and hb.get_global_rect().size.y > vp.y * 0.9,
			"PG1: podrecznik na caly ekran z aktualna trescia")
	_shot("opcje_podrecznik.png")
	var hb_scroll := hb.find_child("HandbookScroll", true, false) as ScrollContainer if hb != null else null
	if hb_scroll != null:
		hb_scroll.scroll_vertical = 2400
		await _frames(3)
		_shot("opcje_podrecznik_dalej.png")
	if hb != null:
		(hb.find_child("Close", true, false) as Button).pressed.emit()
		await _frames(3)
		_check(not hb.visible and panel.is_open(), "PG1: Zamknij wraca do opcji")
	# 13.6.0: nazwa fermy.
	var name_label := panel.find_child("OPTIONS_FARM_NAME", true, false) as Label
	_check(name_label != null, "w opcjach jest nazwa fermy")
	(panel.find_child("Rename", true, false) as Button).pressed.emit()
	await _frames(5)
	_check(panel.is_renaming(), "przycisk Nazwij ferme otwiera okienko")
	var edit := panel.find_child("NameEdit", true, false) as LineEdit
	edit.text = "  Kurza   Wolka  "
	_shot("opcje_nazwa.png")
	(panel.find_child("RenameSheet", true, false).find_child("Ok", true, false) as Button).pressed.emit()
	await _frames(5)
	_check(not panel.is_renaming() and Game.state.farm_name == "Kurza Wolka",
			"OK zapisuje nazwe (jest '%s')" % Game.state.farm_name)
	_check(name_label.text == "Kurza Wolka", "nazwa widoczna w opcjach")
	# 13.7.0: suwak czy klik.
	(panel.find_child("ButtonModes", true, false) as Button).pressed.emit()
	await _frames(5)
	var bsheet := panel.find_child("ButtonsSheet", true, false) as ButtonsSheet
	_check(bsheet != null and bsheet.visible, "Opcje -> suwak czy klik otwiera liste")
	if bsheet != null:
		var toggle := bsheet.find_child("Kind_kupno_ptakow", true, false) as Button
		_check(toggle != null and toggle.text == "Suwak", "kupno kury domyslnie suwak")
		_shot("opcje_przyciski.png")
		toggle.pressed.emit()
		await _frames(3)
		_check(toggle.text == "Klik" and not Game.use_slider("kupno_ptakow"), "przelaczenie na klik")
		toggle.pressed.emit()
		await _frames(3)
		bsheet.hide()
	_check(not (panel.find_child("Tempo", true, false) as Button).visible, "zwykla ferma nie widzi tempa gry")
	# Okienko tempa admina samo w sobie.
	var tsheet := TempoSheet.new()
	panel.add_child(tsheet)
	await _frames(2)
	tsheet.open()
	var start_tempo := float(Czas.current()["tempo_gry"])
	tsheet.scale_value("tempo_gry", 0.5)
	await _frames(3)
	_check(is_equal_approx(float(tsheet.pending_settings()["tempo_gry"]), maxf(1.0, round(start_tempo * 0.5))),
			"tempo admina: ÷2 zmienia tempo w okienku (calkowite)")
	var half := float(tsheet.pending_settings()["tempo_gry"])
	var plus := tsheet.find_child("Row_tempo_gry", true, false).get_child(3) as Button
	plus.pressed.emit()
	await _frames(2)
	_check(is_equal_approx(float(tsheet.pending_settings()["tempo_gry"]), half + 1.0),
			"T1: przycisk + dodaje dokladnie 1")
	var minus := tsheet.find_child("Row_tempo_gry", true, false).get_child(1) as Button
	minus.pressed.emit()
	minus.pressed.emit()
	await _frames(2)
	_check(is_equal_approx(float(tsheet.pending_settings()["tempo_gry"]), maxf(1.0, half - 1.0)),
			"T1: przycisk - odejmuje dokladnie 1")
	# 14.2.0 (TG1): grupy w CZASIE ZEGARA - "+" wydluza czas, "×2" podwaja,
	# "Domyslne" wraca do pliku; tempo calej gry dziala na wszystko.
	tsheet.default_value("tempo_gry")
	tsheet.default_value("budowy")
	await _frames(2)
	_check(absf(tsheet.clock_seconds("budowy") - 300.0) < 1.0, "TG1: domyslnie kurnik poz. 2 buduje sie 5 min")
	var bud_value := tsheet.find_child("Row_budowy", true, false).find_child("Value", true, false) as Label
	_check(bud_value.text.contains("5 min"), "TG1: okienko pokazuje czas na zegarku (%s)" % bud_value.text)
	(tsheet.find_child("Row_budowy", true, false).get_child(3) as Button).pressed.emit()
	await _frames(2)
	_check(absf(tsheet.clock_seconds("budowy") - 360.0) < 1.0, "TG1: '+' dodaje 1 min (%.0f s)" % tsheet.clock_seconds("budowy"))
	tsheet.scale_value("budowy", 2.0)
	await _frames(2)
	_check(absf(tsheet.clock_seconds("budowy") - 720.0) < 1.0, "TG1: 'x2' podwaja czas")
	var stary_f := float(tsheet.pending_settings()["tempo"]["budowy"])
	tsheet.scale_value("tempo_gry", 2.0)
	await _frames(2)
	_check(absf(tsheet.clock_seconds("budowy") - 360.0) < 1.0
			and is_equal_approx(float(tsheet.pending_settings()["tempo"]["budowy"]), stary_f),
			"TG1: 2x szybsza cala gra = czasy grup o polowe krotsze")
	tsheet.default_value("tempo_gry")
	(tsheet.find_child("Head_budowy", true, false).find_child("Default", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(absf(tsheet.clock_seconds("budowy") - 300.0) < 1.0, "TG1: Domyslne wraca do 5 min")
	_check(tsheet.find_child("Row_zwloki", true, false) != null, "ZW1: suwak 'Zwloki roznosza zaraze'")
	# 15.0.4 (KL1): kalkulator zarobku - tylko przy wlaczonym przelaczniku.
	var calc := tsheet.find_child("Calc", true, false) as Label
	_check(calc != null and not calc.visible, "KL1: kalkulator ukryty, gdy przelacznik wylaczony")
	var sw_keep: Dictionary = Czas.switches.duplicate()
	var sw_on := sw_keep.duplicate()
	sw_on["kalkulator"] = true
	Czas.set_switches(sw_on, false)
	tsheet.scale_value("jaja", 0.5)
	await _frames(3)
	_check(calc.visible and calc.text.contains("SZACUNKOWY ZAROBEK") and calc.text.contains("%"),
			"KL1: kalkulator pokazuje zarobek teraz -> po zmianie")
	var tscroll: ScrollContainer = null
	for c in tsheet.get_children():
		if c is ScrollContainer:
			tscroll = c
	if tscroll != null:
		tscroll.ensure_control_visible(calc)
		await _frames(3)
	_shot("tempo_kalkulator.png")
	tsheet.default_value("jaja")
	Czas.set_switches(sw_keep, false)
	# 14.4.0 (TS1): "+" / "-" do rownej wartosci kroku.
	_check(is_equal_approx(TempoSheet.snap_step(33 * 60.0, 1), 35 * 60.0)
			and is_equal_approx(TempoSheet.snap_step(33 * 60.0, -1), 30 * 60.0)
			and is_equal_approx(TempoSheet.snap_step(28 * 60.0, 1), 30 * 60.0)
			and is_equal_approx(TempoSheet.snap_step(90.5, 1), 120.0)
			and is_equal_approx(TempoSheet.snap_step(3.4 * 86400.0, 1), 3.4 * 86400.0 + 3600.0 - fmod(3.4 * 86400.0, 3600.0))
			and is_equal_approx(TempoSheet.snap_step(60 * 60.0, -1), 55 * 60.0),
			"TS1: +/- dochodzi do rownych wartosci (33 -> 35 / 30 min, 1 h -> 55 min)")
	_shot("opcje_tempo_admin.png")
	tsheet.queue_free()
	# 13.8.0 (B2a): wczytanie fermy z kodu w Opcjach, nie w kurniku.
	gear.emit_signal("pressed")
	await _frames(5)
	(panel.find_child("LoadCode", true, false) as Button).emit_signal("pressed")
	await _frames(5)
	var code_sheet := panel.find_child("CodeSheet", true, false) as Control
	_check(code_sheet != null and code_sheet.visible and code_sheet.find_child("Keypad", true, false) != null,
			"B2a: Opcje -> Wczytaj ferme z kodu: klawiatura")
	_shot("opcje_kod.png")
	(code_sheet.find_child("Back", true, false) as Button).emit_signal("pressed")
	await _frames(3)
	# 13.8.1: godziny dnia i "Wyslij na wszystkie fermy" - tylko admin.
	_check(not (panel.find_child("DayHours", true, false) as Button).visible
			and not (panel.find_child("PublishAll", true, false) as Button).visible,
			"13.8.1: zwykla ferma nie widzi godzin dnia ani wysylki")
	_check(not (panel.get_node("AdminHex") as Button).visible, "A12: zwykla ferma nie widzi heksagramu")
	var real_code := Cloud.player_id
	Cloud.player_id = Game.ADMIN_CODE
	Game.admin_draft.clear()
	panel.close()
	await _frames(3)
	var hex := panel.get_node("AdminHex") as Button
	_check(hex.visible and _main.find_child("AdminBar", true, false) == null,
			"14.1.2 (A12): admin ma zloty heksagram, paska przyciskow na dole nie ma")
	panel.close()
	await _frames(3)
	_shot("admin_heksagram.png")
	hex.emit_signal("pressed")
	await _frames(5)
	var admin_sheet := panel.get_node("AdminSheet") as Control
	_check(admin_sheet.visible and panel.is_admin_open(), "A12: heksagram otwiera panel admina")
	# 14.9.0 (AD2): zakladki LOKALNIE / INNA FERMA / GLOBALNIE, kategorie.
	var tab_local := admin_sheet.find_child("AdminTab_local", true, false) as Control
	var tab_other := admin_sheet.find_child("AdminTab_other", true, false) as Control
	var tab_global := admin_sheet.find_child("AdminTab_global", true, false) as Control
	_check(tab_local != null and tab_local.visible and not tab_other.visible and not tab_global.visible,
			"AD2: panel admina otwiera sie na zakladce Lokalnie")
	var n_local := tab_local.find_children("Admin_*", "Button", true, false).size()
	var n_other := tab_other.find_children("Admin_*", "Button", true, false).size()
	_check(n_local == 13 and n_other == 12, "AD2: przyciski w zakladkach (lokalnie %d, inna ferma %d)" % [n_local, n_other])
	_shot("admin_tab_lokalnie.png")
	(admin_sheet.find_child("AdminTabButton_other", true, false) as Button).emit_signal("pressed")
	await _frames(5)
	_check(tab_other.visible and not tab_local.visible, "AD2: zakladka Inna ferma")
	_shot("admin_tab_inna.png")
	(admin_sheet.find_child("AdminTabButton_global", true, false) as Button).emit_signal("pressed")
	await _frames(5)
	var publish := panel.find_child("PublishAll", true, false) as Button
	_check(publish.is_visible_in_tree() and publish.text == tr("OPTIONS_PUBLISH")
			and tab_global.is_ancestor_of(publish), "admin: Wyslij na wszystkie fermy w zakladce Globalnie")
	var local_grid := admin_sheet.find_child("Local", true, false) as GridContainer
	_check(local_grid != null and (local_grid.get_child(0) as Button).theme_type_variation == &"BuyButton"
			and publish.theme_type_variation != &"" , "A12: LOKALNIE zielone, GLOBALNIE osobno")
	var g_entry := panel.find_child("Global_wejscie", true, false) as Button
	_check(g_entry != null and g_entry.is_visible_in_tree() and tab_global.is_ancestor_of(g_entry),
			"AD2: blokada wejscia (czas leci) w pracach administracyjnych")
	_shot("admin_tab_globalnie.png")
	# 15.1.0 (KW1): ogloszenie konkursu z panelu admina.
	var ann := admin_sheet.find_child("Admin_ContestAnnounce", true, false) as Button
	_check(ann != null and admin_sheet.find_child("Admin_ContestCancel", true, false) != null,
			"KW1: admin - Ogloś konkurs i Odwolaj konkursy")
	if ann != null:
		ann.pressed.emit()
		await _frames(5)
		var csheet := panel.find_child("ContestSheet", true, false) as Control
		_check(csheet != null and (csheet.find_child("Day", true, false) as OptionButton).item_count == 7
				and (csheet.find_child("Hour", true, false) as OptionButton).item_count == 24
				and (csheet.find_child("Breed", true, false) as OptionButton).item_count == GameData.breeds().size(),
				"KW1: okno ogloszenia - 7 dni, 24 godziny, wszystkie rasy")
		_shot("admin_konkurs.png")
		if csheet != null:
			(csheet.find_child("Close", true, false) as Button).pressed.emit()
			await _frames(3)
	_check(admin_sheet.find_child("Admin_Message", true, false) != null
			and admin_sheet.find_child("Admin_AllMessage", true, false) != null
			and admin_sheet.find_child("Switch_pies_dobieg", true, false) != null,
			"WD1/PS2: wiadomosc na ferme, globalnie i przelacznik psa w panelu admina")
	_shot("admin_panel.png")
	(panel.find_child("DayHours", true, false) as Button).emit_signal("pressed")
	await _frames(5)
	var hours := panel.find_child("HoursSheet", true, false) as Control
	_check(hours != null and hours.visible, "B2c: okienko godzin dnia (admin)")
	var was_fixed := bool(Czas.hours["stale"])
	(hours.find_child("Mode", true, false) as Button).emit_signal("pressed")
	await _frames(2)
	_check(bool(Game.admin_draft_hours()["stale"]) != was_fixed and bool(Czas.hours["stale"]) == was_fixed,
			"13.8.1: przelacznik godzin idzie do szkicu, nie dziala od razu")
	var start_h := int(Game.admin_draft_hours()["od"])
	(hours.find_child("Row_HOURS_START", true, false).find_child("Plus", true, false) as Button).emit_signal("pressed")
	await _frames(2)
	_check(int(Game.admin_draft_hours()["od"]) == mini(12, start_h + 1), "B2c: dzien od +1 h (szkic)")
	_shot("opcje_godziny.png")
	(hours.find_child("Back", true, false) as Button).emit_signal("pressed")
	await _frames(3)
	_check(publish.text == tr("OPTIONS_PUBLISH_PENDING"), "admin: przycisk pokazuje niewyslane zmiany")
	_shot("opcje_wyslij.png")
	publish.emit_signal("pressed")
	await _frames(3)
	_check(bool(Czas.hours["stale"]) != was_fixed and Daylight.fixed_hours == bool(Czas.hours["stale"]),
			"13.8.1: Wyslij - godziny dzialaja od razu u admina")
	# 14.1.1: przyciski globalne admina + zaslona u gracza.
	# 14.5.0: jeden przycisk "Przerwa techniczna" (blokada) - osobna pauza ukryta.
	var gp := panel.find_child("Global_blokada", true, false) as Button
	var gpause := panel.find_child("Global_pauza", true, false) as Button
	_check(gp != null and gp.visible and gpause != null and not gpause.visible
			and gp.text.contains("Przerwa techniczna") and panel.find_child("Global_wylaczenie", true, false) != null,
			"14.5.0: Przerwa techniczna (jeden przycisk) / Wylacz gre")
	if gp != null:
		gp.pressed.emit()
		await _frames(3)
		_shot("admin_pauza_pytanie.png")
		var gask := panel.find_child("GlobalAsk", true, false)
		_check(gask != null and gask.find_child("Yes", true, false) != null, "pauza: potwierdzenie Tak / Anuluj")
		if gask != null:
			gask.queue_free()
	Cloud.player_id = real_code
	var t0 := Time.get_unix_time_from_system()
	Czas.set_pause_state([[t0 - 5.0, 0.0]], true, false, false, false)
	var overlay := _main.find_child("FrozenOverlay", true, false) as FrozenOverlay
	if overlay != null:
		overlay.refresh()
	await _frames(3)
	_check(overlay != null and overlay.visible, "gracz widzi zaslone pauzy")
	_shot("gracz_pauza.png")
	# 14.2.1: z zaslony da sie wejsc tylko na ferme admina.
	if overlay != null:
		(overlay.find_child("AdminLogin", true, false) as Button).pressed.emit()
		await _frames(3)
		var akp := overlay.find_child("AdminKeypad", true, false) as CodeKeypad
		_check(akp != null and akp.is_visible_in_tree(), "14.2.1: zaslona ma wejscie admina")
		if akp != null:
			akp.submitted.emit("123456")
			await _frames(2)
			_check(Cloud.player_id == real_code, "14.2.1: inny kod niz 000000 nie wchodzi")
		_shot("gracz_pauza_admin.png")
	Czas.set_pause_state([], false, false, false, false)
	if overlay != null:
		overlay.refresh()
	await _frames(2)
	_check(overlay != null and not overlay.visible, "po wznowieniu zaslona znika")
	Cloud.player_id = Game.ADMIN_CODE
	Czas.set_hours({"stale": false, "od": 7, "do": 20}, false)
	Game.apply_day_hours()
	Game.admin_draft.clear()
	Cloud.player_id = real_code
	# 13.8.0 (B3): samouczek z Opcji - 8 okienek, Dalej do konca.
	(panel.find_child("Tutorial", true, false) as Button).emit_signal("pressed")
	await _frames(5)
	var tut := Tutorial.instance
	_check(tut != null and tut.is_showing() and not panel.is_open(), "B3: samouczek z Opcji")
	if tut != null:
		_shot("samouczek.png")
		var nxt := tut.find_child("Next", true, false) as Button
		for i in Tutorial.STEPS.size():
			nxt.emit_signal("pressed")
			await _frames(1)
		_check(not tut.is_showing() and Game.state.tutorial_seen, "B3: samouczek konczy sie po 8 okienkach")
	# 14.0 (T2, NF1): tempo gry w Opcjach i okienko "Nowa ferma".
	gear.emit_signal("pressed")
	await _frames(5)
	var tempo_now := panel.find_child("OPTIONS_TEMPO_NOW", true, false) as Label
	_check(tempo_now != null and tempo_now.text == "×%s" % str(int(round(float(Czas.current()["tempo_gry"])))),
			"T2: Opcje pokazuja tempo gry (%s)" % (tempo_now.text if tempo_now else "brak"))
	_shot("opcje_14.png")
	# 14.4.0 (DZ2): dziennik miesci sie w szerokosci ekranu, z dlugimi wpisami.
	for i in 5:
		Game.journal("Bardzo dlugi wpis dziennika numer %d, ktory musi sie zawinac w kilku liniach i nie wyjsc poza ekran telefonu." % i)
	var dz := JournalSheet.open(_main.get_node("Hud/Root"))
	await _frames(10)
	var dz_rect := dz.get_global_rect()
	_check(dz_rect.position.x >= -1.0 and dz_rect.end.x <= _main.get_viewport().get_visible_rect().size.x + 1.0,
			"DZ2: dziennik w szerokosci ekranu (%s)" % str(dz_rect))
	_shot("dziennik.png")
	dz.queue_free()
	await _frames(5)
	(panel.find_child("NewFarm", true, false) as Button).emit_signal("pressed")
	await _frames(5)
	var nf := panel.find_child("NewFarmSheet", true, false) as Control
	_check(nf != null and nf.visible and (nf.find_child("Ask", true, false) as Label).text.contains(Cloud.player_id),
			"NF1: okienko Nowa ferma z przypomnieniem obecnego kodu")
	_shot("nowa_ferma.png")
	var code_before := Cloud.player_id
	(nf.find_child("No", true, false) as Button).emit_signal("pressed")
	await _frames(3)
	_check(not nf.visible and Cloud.player_id == code_before, "NF1: Anuluj niczego nie zmienia")
	panel.close()
	await _frames(3)
	# Lopata (A6): widac ja przy zwlokach, zakopuje wszystkie.
	var shovel := _main.get_node_or_null("Hud/Root/Shovel") as Button
	Game.state.corpses.append(Corpse.create("leghorn", Vector2(500, 1300), "disease"))
	Game.state.corpses.append(Corpse.create("leghorn", Vector2(600, 1300), "fox"))
	Events.resources_changed.emit()
	await _frames(40)
	_check(shovel != null and shovel.visible, "A6: lopata widoczna przy zwlokach")
	_shot("lopata.png")
	if shovel != null:
		shovel.emit_signal("pressed")
		await _frames(3)
		_check(Game.state.corpses.is_empty() and not shovel.visible, "A6: lopata zakopuje wszystkie zwloki")
	panel.close()
	await _frames(5)
	# 13.6.0: admin - Prezent i Rzuc urok z lista ferm.
	var hud := _main.get_node("Hud")
	hud.call("_pick_farm", "ADMIN_PICK_GIFT_TITLE", Callable(hud, "_ask_gift_amount"))
	await _frames(5)
	var picker := _main.get_node_or_null("Hud/Root/FarmPicker") as FarmPicker
	_check(picker != null, "Prezent otwiera liste ferm")
	if picker != null:
		picker.show_rows([
			{"player_id": "130090", "updated_at": 1795700000, "name": "Kolega", "unlocked": []},
			{"player_id": "555123", "updated_at": 1795600000, "name": "", "unlocked": []},
		], true)
		await _frames(3)
		var pick := picker.find_child("Farm_555123", true, false) as Button
		_check(pick != null and pick.text.contains("Ferma Bez Nazwy") and pick.text.contains("555123"),
				"lista admina: nazwa i kod")
		_shot("admin_prezent_lista.png")
		pick.pressed.emit()
		await _frames(5)
		var ask := _main.get_node_or_null("Hud/Root/FoxFarmAsk")
		_check(ask != null, "po wyborze fermy okno kwoty")
		_shot("admin_prezent_kwota.png")
		if ask != null:
			_check(ask.find_child("TitleEdit", true, false) != null, "14.2.0 (PT1): przelew admina ma pole Tytulem")
			await _frames(15)
			var x := ask.get_node_or_null("CloseX") as CloseX
			_check(x != null and x.is_visible_in_tree(), "14.2.0 (XZ1): okienko kwoty ma czerwony X")
			if x != null:
				x.pressed.emit()
				await _frames(3)
				_check(not is_instance_valid(ask) or ask.is_queued_for_deletion(), "XZ1: X zamyka okienko")
			if is_instance_valid(ask):
				ask.queue_free()
	await _frames(3)
	await _test_send_sheet()


## 14.1.0: magazyn - Wyslij przelew / pasze / Rzuc klatwe (zwykly gracz).
func _test_send_sheet() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if panel.visible:
		panel.close()
		await _frames(30)
	Game.state.money = 5000.0
	Game.state.feed = 300.0
	Game.state.curse_day = -1
	panel.open("storage")
	await _frames(10)
	await _frames(20)
	var actions: Node = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Actions")
	var send := actions.find_child("SendMoney", true, false) as Button
	var feed := actions.find_child("SendFeed", true, false) as Button
	var curse := actions.find_child("Curse", true, false) as Button
	_check(send != null and feed != null and curse != null, "magazyn: przelew, pasza i klatwa")
	if send == null:
		return
	_check(curse.text.contains("200"), "klatwa pokazuje koszt 200 zl")
	_shot("magazyn_przesylki.png")
	send.pressed.emit()
	await _frames(5)
	var sheet := panel.get_parent().get_node_or_null("SendSheet") as SendSheet
	_check(sheet != null, "Wyslij przelew otwiera liste ferm")
	if sheet == null:
		return
	var list := sheet.find_child("Farms", true, false) as VBoxContainer
	sheet.show_rows(list, [
		{"player_id": "130090", "name": "Kolega"},
		{"player_id": "555123", "name": ""},
	], true)
	await _frames(3)
	var pick := list.find_child("Farm_555123", true, false) as Button
	_check(pick != null and not pick.text.contains("555123"), "gracz widzi nazwe fermy bez kodu")
	_shot("przelew_lista.png")
	pick.pressed.emit()
	await _frames(5)
	_check(sheet.find_child("TitleEdit", true, false) != null and sheet.find_child("Amount", true, false) != null,
			"po wyborze: kwota i pole Tytulem")
	_check(not (sheet.find_child("Title", true, false) as Label).text.contains("555123"),
			"okno kwoty nie zdradza kodu cudzej fermy")
	(sheet.find_child("TitleEdit", true, false) as LineEdit).text = "zapomoga"
	_shot("przelew_kwota.png")
	sheet.queue_free()
	await _frames(3)
	curse.pressed.emit()
	await _frames(5)
	var csheet := panel.get_parent().get_node_or_null("SendSheet") as SendSheet
	if csheet != null:
		var clist := csheet.find_child("Farms", true, false) as VBoxContainer
		csheet.show_rows(clist, [{"player_id": "555123", "name": "Wredna"}], true)
		await _frames(3)
		(clist.find_child("Farm_555123", true, false) as Button).pressed.emit()
		await _frames(5)
		_check(csheet.find_child("Yes", true, false) != null, "klatwa: potwierdzenie Tak / Anuluj")
		_shot("klatwa_pytanie.png")
		csheet.queue_free()
	panel.close()
	await _frames(20)


func _test_shop() -> void:
	Game.state.eggs = {"leghorn": 6}
	Game.state.money = 500.0
	var shop: Node2D = _main.get_node("Farm/Objects/Shop")
	await _tap(_canvas_point(shop, Vector2(0, -150)))
	await _frames(30)
	var actions: VBoxContainer = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Actions")
	# 14.4.0 (SZ1): zakladki Kury / Psy / Inne.
	var tab_hens := actions.get_node_or_null("Tab_hens") as VBoxContainer
	var tab_dogs := actions.get_node_or_null("Tab_dogs") as VBoxContainer
	var tab_other := actions.get_node_or_null("Tab_other") as VBoxContainer
	_check(actions.get_node_or_null("ShopTabs") != null and tab_hens != null and tab_dogs != null and tab_other != null,
			"SZ1: sklep ma zakladki Kury / Psy / Inne")
	if tab_hens == null or tab_dogs == null or tab_other == null:
		return
	(actions.get_node("ShopTabs/TabButton_hens") as Button).pressed.emit()
	await _frames(5)
	_check(tab_hens.visible and not tab_dogs.visible and not tab_other.visible, "SZ1: zakladka Kury pokazuje tylko kury")
	# 14.6.0 (SZ2): okno sklepu ma ten sam rozmiar w kazdej zakladce.
	var sz_sheet := _main.get_node("Hud/Root/BuildingPanel/Sheet") as Control
	var sz_h := sz_sheet.get_global_rect()
	(actions.get_node("ShopTabs/TabButton_other") as Button).pressed.emit()
	await _frames(8)
	var sz_other := sz_sheet.get_global_rect()
	(actions.get_node("ShopTabs/TabButton_hens") as Button).pressed.emit()
	await _frames(8)
	var sz_back := sz_sheet.get_global_rect()
	_check(absf(sz_other.size.y - sz_h.size.y) < 2.0 and absf(sz_back.size.y - sz_h.size.y) < 2.0
			and absf(sz_back.position.y - sz_h.position.y) < 2.0,
			"SZ2: sklep nie kurczy sie po zmianie zakladki (%s / %s / %s)" % [sz_h, sz_other, sz_back])
	# 14.6.0 (NT1/NT2): dwa komunikaty naraz - oba widoczne, na dole, pod ikonami.
	var notice := _main.get_node("Hud/Root/Notice") as Notice
	Events.notice.emit("Pierwszy komunikat testowy")
	Events.notice.emit("Drugi komunikat testowy, troche dluzszy, zeby sie zawinal w dwie linie")
	Events.notice.emit("Pierwszy komunikat testowy")
	await _frames(20)
	var nstack := _main.find_child("NoticeStack", true, false) as Control
	var vh := _main.get_viewport().get_visible_rect().size.y
	_check(notice.visible_count() == 2 and nstack != null
			and nstack.get_global_rect().end.y <= vh and nstack.get_global_rect().position.y > vh * 0.5,
			"NT1/NT2: 2 komunikaty w kolejce na dole ekranu (%d, %s)" % [notice.visible_count(), nstack.get_global_rect() if nstack else Rect2()])
	_shot("komunikaty.png")
	_shot("sklep_kury.png")
	# + naglowek i karty magicznych stworzen (14.8.3, SW2; ukryte, gdy brak).
	_check(tab_dogs.get_child_count() == 2 + Game.dog_entries().size() + FarmState.MAGIC_KINDS.size()
			and tab_dogs.get_child(0).name == "DogsHeader",
			"SZ1: zakladka Psy - naglowek i %d kart psow" % Game.dog_entries().size())
	_check(tab_hens.get_child_count() == 5 + Game.listed_breeds().size(),
			"SZ1: zakladka Kury - polowa kur/kogutow, Sprzedaj..., szczepienie, szczepienie, notka i karty ras (jest %d)" % tab_hens.get_child_count())
	(actions.get_node("ShopTabs/TabButton_dogs") as Button).pressed.emit()
	await _frames(5)
	var rows: Array[Node] = []
	rows.assign(tab_hens.get_children())
	_check(tab_dogs.visible and not tab_hens.visible, "SZ1: zakladka Psy")
	_shot("sklep_psy.png")
	(actions.get_node("ShopTabs/TabButton_other") as Button).pressed.emit()
	await _frames(5)
	_check(tab_other.visible and tab_other.get_node_or_null("TradeColumns") != null, "SZ1: zakladka Inne - pasza i jaja")
	_shot("sklep_inne.png")
	var buy_col := actions.find_child("BuyColumn", true, false) as VBoxContainer
	var sell_col := actions.find_child("SellColumn", true, false) as VBoxContainer
	_check(buy_col != null and sell_col != null and buy_col.get_index() < sell_col.get_index(),
			"kupno po lewej, sprzedaz po prawej")
	if buy_col == null or sell_col == null:
		return
	var most := sell_col.get_node_or_null("SellEggsMost") as Button
	_check(most != null and most.text.begins_with("80%"), "przycisk '80%%' jaj (%s)" % (most.text if most else "brak"))
	var all_eggs := sell_col.get_node_or_null("SellEggsAll") as Button
	_check(all_eggs != null and all_eggs.text.begins_with("Wszystkie"), "przycisk 'Wszystkie' jaja")
	var flock := actions.find_child("SellFlockMost", true, false) as Button
	_check(flock is SlideButton and flock.text.begins_with("Sprzedaj połowę kur każdej rasy ("), "suwak 'Sprzedaj polowe kur' (%s)" % (flock.text if flock else "brak"))
	var roosters := actions.find_child("SellFlockRoosters", true, false) as Button
	_check(roosters is SlideButton and roosters.text.begins_with("Sprzedaj połowę kogutów każdej rasy"),
			"15.3.8: osobny suwak 'Sprzedaj polowe kogutow' (%s)" % (roosters.text if roosters else "brak"))
	# 15.3.9: "Sprzedaj..." - duze okno: zakladki, lista ras z polami (0), zostaje otwarte.
	var pick := actions.find_child("SellPick", true, false) as Button
	_check(pick != null and pick.text == "Sprzedaj...", "15.3.8: przycisk 'Sprzedaj...'")
	if pick != null:
		var hens_before := Game.state.chickens.size()
		pick.pressed.emit()
		await _frames(3)
		var dlg := get_tree().root.find_child("SellSheet", true, false)
		_check(dlg != null, "15.3.9: okno Sprzedaj... otwarte")
		if dlg != null:
			var sell_rows := dlg.find_child("SellRows", true, false) as VBoxContainer
			var first_row: Node = sell_rows.get_child(0) if sell_rows != null and sell_rows.get_child_count() > 0 else null
			var am := first_row.find_child("Amount", true, false) as LineEdit if first_row != null else null
			_check(am != null and am.text == "0", "15.3.9: lista ras kur z polem ilosci (domyslnie 0)")
			_shot("sprzedaj_okno.png")
			if am != null:
				am.text = "1"
				(dlg.find_child("Yes", true, false) as Button).pressed.emit()
				await _frames(3)
				_check(Game.state.chickens.size() == hens_before - 1 and is_instance_valid(dlg)
						and dlg.is_inside_tree(), "15.3.9: sprzedana 1 kura, okno dalej otwarte")
			(dlg.find_child("SellPickRoosters", true, false) as Button).pressed.emit()
			await _frames(3)
			_check(sell_rows.get_child_count() > 0, "15.3.9: zakladka Koguty")
			(dlg.find_child("Close", true, false) as TextureButton).pressed.emit()
			await _frames(3)
			_check(not is_instance_valid(dlg) or not dlg.is_inside_tree(), "15.3.9: X zamyka okno")
	_check(buy_col.get_node("Feed0").theme_type_variation == &"BuyButton"
			and sell_col.get_node("SellEggs").theme_type_variation == &"SellButton",
			"kup zielone (BuyButton), sprzedaj zolte (SellButton)")

	# Jaja schodza partiami po 100, a resztka ponizej setki tez.
	Game.state.eggs.clear()
	Game.state.egg_ages.clear()
	Game.state.add_egg("leghorn", 150)
	await _frames(20)
	var sprzedaz := sell_col.get_node("SellEggs") as Button
	_check(sprzedaz.text.begins_with("100 jaj ·"),
			"przycisk sprzedaje setke (jest '%s')" % sprzedaz.text)
	var money_before: float = Game.state.money
	sprzedaz.emit_signal("pressed")
	await _frames(20)
	_check(Game.state.egg_count() == 50 and Game.state.money > money_before,
			"po sprzedazy setki zostaje 50 jaj (jest %d)" % Game.state.egg_count())
	_check(sprzedaz.text.begins_with("50 jaj ·"), "potem przycisk sprzedaje resztke")
	all_eggs.emit_signal("pressed")
	await _frames(10)
	_check(Game.state.egg_count() == 0, "'Wszystkie' sprzedaje reszte")
	_check(sprzedaz.disabled and all_eggs.disabled, "bez jaj przyciski sa wyszarzone")
	# 14.6.0 (PA1): limit paszy - do testu magazyn na najwyzszym poziomie.
	Game.state.set_building_level("storage", 9)
	Events.resources_changed.emit()
	await _frames(10)
	# Pasza: worek i big-bag zwykle, 10 T suwakiem.
	var worek := buy_col.get_node("Feed0") as Button
	var bigbag := buy_col.get_node("Feed1") as Button
	var cysterna := buy_col.get_node_or_null("Feed2") as Button
	_check(not (worek is SlideButton) and not (bigbag is SlideButton) and cysterna is SlideButton,
			"worek i big-bag klikiem, 10 T suwakiem")
	_check(worek.text == "Worek 20 kg · 40 zł" and bigbag.text == "Big-bag 500 kg · 800 zł"
			and cysterna != null and cysterna.text.begins_with("Cysterna 10 T · 16"),
			"napisy paszy: '%s' | '%s' | '%s'" % [worek.text, bigbag.text, cysterna.text if cysterna else ""])
	var szczepionka := actions.find_child("Vaccine", true, false) as Button
	_check(szczepionka != null and not (szczepionka is SlideButton), "szczepienie zwyklym przyciskiem")
	var feed_before: float = Game.state.feed
	worek.emit_signal("pressed")
	await _frames(10)
	_check(is_equal_approx(Game.state.feed, feed_before + 20.0), "worek dosypuje 20 kg")
	Game.state.money += 800.0
	await _frames(10)
	bigbag.emit_signal("pressed")
	await _frames(10)
	_check(is_equal_approx(Game.state.feed, feed_before + 520.0), "big-bag dosypuje 500 kg")

	# Dalej suwaki na kartach ras - zakladka Kury musi byc widoczna.
	(actions.get_node("ShopTabs/TabButton_hens") as Button).pressed.emit()
	await _frames(10)
	# Kazda rasa ma teraz widoczny przycisk zakupu — sklep nie ma blokad.
	var first_card: int = rows.size() - Game.listed_breeds().size()
	var open_card := _card_button(rows[first_card])
	var last_card := _card_button(rows[rows.size() - 1])
	_check(open_card != null and open_card.visible, "karta rasy startowej ma przycisk zakupu")
	if open_card != null:
		var kury := Game.state.hens_of_breed("leghorn")
		var koguty := Game.state.hens_of_breed("leghorn", false, true)
		var karta: Node = rows[first_card]
		var kolko := karta.find_child("HenBadge", true, false) as Control
		var kolko_k := karta.find_child("RoosterBadge", true, false) as Control
		_check(open_card is SlideButton and not open_card.text.contains("masz"),
				"kupno kury: suwak bez dopisku 'masz' (%s)" % open_card.text)
		_check(kolko != null and kolko.visible and (kolko.get_child(0) as Label).text == str(kury)
				and kolko_k != null and (kolko_k.get_child(0) as Label).text == str(koguty),
				"obok nazwy rasy kolka z liczba kur (%d) i kogutow (%d)" % [kury, koguty])
	_check(last_card != null and last_card.visible, "najdrozsza rasa tez ma przycisk zakupu")
	_check(last_card != null and last_card.disabled, "ale bez pieniedzy przycisk jest wyszarzony")

	var hens_before: int = Game.state.hen_count()
	_check(open_card != null and open_card.text.begins_with("Kup kurę ") and not open_card.text.contains("\n"),
			"przycisk mowi 'Kup kurę' (jest '%s')" % (open_card.text if open_card else ""))
	# Dwie kolumny (12.20): obok kupna kury jej sprzedaz, pod spodem kogut.
	var trade_row := open_card.get_parent() if open_card else null
	_check(trade_row is HBoxContainer and trade_row.get_child_count() == 2,
			"kup i sprzedaj stoja obok siebie")
	if trade_row is HBoxContainer and trade_row.get_child_count() == 2:
		var right := trade_row.get_child(1) as Button
		_check(right != null and right.text.begins_with("Sprzedaj kurę"), "po prawej sprzedaz kury")
		_check(absf(open_card.size.x - right.size.x) < 4.0, "obie kolumny rownej szerokosci")
		_check(open_card.size.x < get_viewport().get_visible_rect().size.x * 0.5,
				"suwak zajmuje pol karty (%.0f px)" % open_card.size.x)
		_check(open_card.size.y <= 80.0, "suwak kupna jest niski, na jedna linijke (%.0f px)" % open_card.size.y)
		var next_row := trade_row.get_parent().get_child(trade_row.get_index() + 1)
		_check(next_row is HBoxContainer and (next_row.get_child(0) as Button).text.begins_with("Kup koguta")
				and (next_row.get_child(1) as Button).text.begins_with("Sprzedaj koguta"),
				"drugi wiersz: kup koguta | sprzedaj koguta")
	# Kupno suwakiem (od 12.19): dotkniecie nic nie robi, przesuniecie do
	# polowy tez nie. Od 12.20 wystarczy 2/3 drogi.
	_check(open_card is SlideButton, "kupno kury to suwak")
	if open_card is SlideButton:
		_scroll_into_view(open_card)
		await _frames(10)
		await _tap(open_card.get_global_rect().get_center())
		await _frames(10)
		_check(Game.state.hen_count() == hens_before, "samo dotkniecie nie kupuje")
		var status: Label = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Body/Text/Status")
		_check(status.text == tr("PANEL_SLIDE_HINT"), "dotkniecie podpowiada, zeby przesunac")
		await _slide(open_card as SlideButton, 0.5)
		await _frames(10)
		_check(Game.state.hen_count() == hens_before, "przesuniecie do polowy nie kupuje")
		await _slide(open_card as SlideButton, 0.6, true)
		_shot("suwak_w_trakcie.png")
		await _slide_release(open_card as SlideButton, 0.6)
		await _frames(20)
		_check(Game.state.hen_count() == hens_before, "puszczony przed 2/3 suwak wraca, nic nie kupuje")
		await _slide(open_card as SlideButton, 0.72, true)
		_check((open_card as SlideButton).ready_to_fire(), "za 2/3 suwak sygnalizuje gotowosc")
		await _frames(3)
		_shot("suwak_gotowy.png")
		await _slide_release(open_card as SlideButton, 0.72)
		await _frames(30)
	await _dismiss_unlock_popup()
	_check(Game.state.hen_count() == hens_before + 1, "zakup kury dziala po przesunieciu suwaka do 2/3")
	_check(_nodes_of_type("FarmChicken").size() == Game.state.hen_count(), "kupiona kura pojawila sie na wybiegu (wezly %d, kury %d, noc %s)" % [_nodes_of_type("FarmChicken").size(), Game.state.hen_count(), Daylight.is_night_now()])
	_shot("panel_po_zakupach.png")

	# Kogut: kupiony przez sklep ma stanac na wybiegu z wlasna grafika.
	var cocks_before := Game.state.rooster_count()
	Game.state.money = 100000.0
	_check(Game.buy_hen("rhode", true), "sklep sprzedaje koguta")
	_check(Game.state.rooster_count() == cocks_before + 1, "kogut doliczony do stada")
	# Pierwsza sztuka rasy rhode, wiec wyskakuje okienko z jej historia —
	# dopoki stoi otwarte, blokuje dotkniecia kolejnych budynkow.
	await _frames(30)
	await _dismiss_unlock_popup()
	var cocks := await _wait_for_nodes("FarmChicken", Game.state.hen_count())
	var rooster_nodes := 0
	for node in cocks:
		if (node as FarmChicken).is_rooster:
			rooster_nodes += 1
	_check(rooster_nodes == Game.state.rooster_count(), "koguty stoja na wybiegu (jest %d)" % rooster_nodes)
	# Zdjecie samego wybiegu, bez panelu sklepu na wierzchu.
	var shop_panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if shop_panel.visible:
		shop_panel.close()
		await _frames(30)
	_shot("wybieg_z_kogutem.png")


## Inkubator: wlozenie jaj, wyklucie pisklecia i jego dorosniecie.
func _test_incubator_panel() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if panel.visible:
		panel.close()
		await _frames(30)
	# 15.0.0 (KW1): do inkubatora ida jaja zaplodnione.
	Game.state.fert_eggs.clear()
	Game.state.add_fert("leghorn", [2, 2, 2])
	Game.state.add_fert("leghorn", [2, 2, 2])
	_ensure_pair("leghorn")
	var incubator: Node2D = _main.get_node("Farm/Objects/Incubator")
	await _tap(_canvas_point(incubator, Vector2(0, -150)))
	await _frames(30)
	_shot("panel_inkubator.png")

	var actions: VBoxContainer = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Actions")
	var put: Button = null
	for child in actions.get_children():
		var button := child as Button
		if button != null and button.visible and not button.disabled:
			put = button
			break
	_check(put != null, "inkubator pokazuje przycisk wlozenia jaj")
	if put == null:
		return
	var eggs_before := Game.state.fert_total()
	put.emit_signal("pressed")
	await _frames(20)
	_check(Game.state.incubating.size() >= 1, "jaja trafily do inkubatora")
	_check(Game.state.fert_total() < eggs_before, "jaja znikly z magazynu")

	# Koledzy zglosili, ze pasek postepu byl goly: nie bylo ani procentow,
	# ani czasu. Szukamy ich w panelu po wlozeniu jaj.
	await _frames(20)
	# Wiersze stanu zostaly w Rows, paski postepu przeniosly sie do Bars pod
	# przyciskami — zagladamy w oba miejsca.
	var rows: VBoxContainer = _main.get_node(
			"Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Rows")
	var bars: VBoxContainer = _main.get_node(
			"Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Bars")
	var texts := _labels_in(rows)
	texts.append_array(_labels_in(bars))
	var joined := "\n".join(texts)
	_check(joined.contains("%"), "pasek inkubatora podaje procent postepu")
	_check(joined.contains(tr("PANEL_INCUBATOR_GROUP")),
			"paski maja naglowek grupy '%s'" % tr("PANEL_INCUBATOR_GROUP"))
	_check(joined.contains(tr("PANEL_LEVEL")), "panel pokazuje poziom inkubatora")
	# Swieza partia stoi na zerze, i tak ma byc. Puszczamy czwiartke czasu
	# wykluwania, zeby zobaczyc, czy pasek faktycznie rusza.
	# 13.7.0: wyleg i dorastanie trwaja godziny - na czas tej czesci testu
	# te dwie grupy biegna 1000x szybciej (historia tempa jak u admina).
	Czas.set_history([{"od": 0.0, "tempo_gry": 48.0, "tempo": {"inkubacja": 1000.0, "dorastanie": 1000.0}}], false)
	var quarter := Czas.to_real("inkubacja", float(GameData.breed("leghorn").get("incubate_seconds", 0.0))) \
			* 0.25 / Game.state.incubation_speed()
	Simulation.advance(Game.state, quarter)
	await _frames(30)
	var has_bar := false
	for bar in _controls_of_type(bars, "ProgressBar"):
		if (bar as ProgressBar).visible and (bar as ProgressBar).value > 0.0:
			has_bar = true
	_check(has_bar, "pasek postepu wypelnia sie, a nie stoi na zerze")
	var moved := "\n".join(_labels_in(bars))
	_check(not moved.contains("0%"), "po cwiartce czasu nie pisze juz 0 procent")
	_shot("panel_inkubator_postep.png")

	# Przyspieszamy czas, zeby zobaczyc pisklę i dorosla kure na wybiegu.
	var breed_id: String = Game.state.incubating[0].breed_id
	Simulation.advance(Game.state, Czas.to_real("inkubacja", float(GameData.breed(breed_id).get("incubate_seconds", 0))) + 1.0)
	await _frames(40)
	_check(Game.state.chicks.size() == 1, "pisklę sie wykluło")
	var with_chick := await _wait_for_nodes("FarmChicken", Game.state.hen_count() + 1)
	_check(with_chick.size() == Game.state.hen_count() + 1,
			"pisklę pojawilo sie na wybiegu")
	_shot("pisklę.png")

	var hens_before: int = Game.state.hen_count()
	Simulation.advance(Game.state, Czas.to_real("dorastanie", float(GameData.breed(breed_id).get("grow_seconds", 0))) + 1.0)
	Czas.set_history([], false)
	await _frames(40)
	_check(Game.state.hen_count() == hens_before + 1, "pisklę wyroslo w kure")
	var grown := await _wait_for_nodes("FarmChicken", Game.state.hen_count())
	_check(grown.size() == Game.state.hen_count(), "wybieg nadazyl za zmiana")


## Wszystkie napisy z etykiet w galezi — do sprawdzania, co panel naprawde
## pokazuje, bez zgadywania sciezek do kazdego wiersza osobno.
func _labels_in(root: Node) -> Array[String]:
	var found: Array[String] = []
	for node in _controls_of_type(root, "Label"):
		var label := node as Label
		if label.visible and not label.text.is_empty():
			found.append(label.text)
	return found


func _controls_of_type(root: Node, type_name: String) -> Array[Node]:
	var found: Array[Node] = []
	if root.is_class(type_name):
		found.append(root)
	for child in root.get_children():
		found.append_array(_controls_of_type(child, type_name))
	return found


## Sprzedaz kury w sklepie: stado maleje, pieniedzy przybywa, kura znika
## z wybiegu. Handel kurami siedzi teraz w sklepie, razem z jajami i pasza.
func _test_sell_hen() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if panel.visible:
		panel.close()
		await _frames(30)
	var shop: Node2D = _main.get_node("Farm/Objects/Shop")
	await _tap(_canvas_point(shop, Vector2(0, -150)))
	await _frames(30)
	_shot("panel_sklep.png")

	var actions: VBoxContainer = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Actions")
	# Karta rasy to pionowy box: zdjecie z opisem, potem kup / sprzedaj / mieso.
	var sell_button: Button = null
	for child in actions.get_children():
		var card := child as VBoxContainer
		if card == null:
			continue
		# Od 12.20 przyciski siedza w wierszach po dwa (kup | sprzedaj).
		for inner in card.find_children("*", "Button", true, false):
			var button := inner as Button
			if button != null and button.visible and not button.disabled \
					and button.text.begins_with(tr("PANEL_SELL_HEN").left(13)):
				sell_button = button
				break
		if sell_button != null:
			break
	_check(sell_button != null, "sklep pokazuje przycisk sprzedazy posiadanej rasy")
	if sell_button == null:
		return
	var hens_before: int = Game.state.hen_count()
	var money_before: float = Game.state.money
	# 12.22 (wlasciciel 25.11): suwak tylko przy kupnie, sprzedaz to zwykle
	# dotkniecie.
	_check(not (sell_button is SlideButton) and sell_button.size.y <= 80.0,
			"sprzedaz kury to zwykly niski przycisk, nie suwak (%s, %.0f px)" % [
				sell_button.get_class(), sell_button.size.y])
	_scroll_into_view(sell_button)
	await _frames(10)
	var ekran := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	_check(ekran.encloses(sell_button.get_global_rect()), "przycisk sprzedazy miesci sie na ekranie")
	await _tap(sell_button.get_global_rect().get_center())
	await _seconds(2.0)
	_check(_button_labelled(tr("CONFIRM_YES")) == null, "zadnego okienka 'na pewno?'")
	_check(Game.state.hen_count() == hens_before - 1, "sprzedaz zmniejsza stado")
	_check(Game.state.money > money_before, "sprzedaz kury daje pieniadze")
	_check(_nodes_of_type("FarmChicken").size() <= Game.state.hen_count(),
			"sprzedana kura znika z wybiegu")


func _test_no_feed_notice() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if panel.visible:
		panel.close()
		await _frames(30)
	# Pusty magazyn zatrzymuje cale gospodarstwo, wiec melduje sie okienkiem,
	# a nie znikajacym paskiem.
	var alert: Control = _main.get_node("Hud/Root/AlertPanel")
	Game.state.feed = 0.0
	Game.set_process(true)
	await _frames(10)
	Game.set_process(false)
	await _frames(30)
	_check(alert.visible, "brak paszy melduje sie okienkiem")
	_shot("brak_paszy.png")
	var ok_button := _find_button(alert)
	if ok_button != null:
		ok_button.emit_signal("pressed")
		await _frames(40)
	# Magazyn trzeba uzupelnic, inaczej kolejne testy dostana to okienko
	# w najmniej spodziewanym momencie.
	Game.state.feed = 100000.0


## Klawisz klawiatury kodu o danym napisie.
func _keypad_key(keypad: Node, label: String) -> Button:
	for child in keypad.get_children():
		for inner in child.get_children():
			var key := inner as Button
			if key != null and key.text == label:
				return key
	return null


## Pierwszy przycisk w poddrzewie — okienka maja ich po jednym.
func _find_button(root: Node) -> Button:
	for child in root.get_children():
		if child is Button:
			return child
		var deeper := _find_button(child)
		if deeper != null:
			return deeper
	return null


## Przycisk ukryty w karcie rasy.
## Pierwszy przycisk na karcie rasy — "Kup". Karta jest pionowym boxem:
## u gory zdjecie z opisem, pod nim kup / sprzedaj / mieso.
func _card_button(row: Node) -> Button:
	for child in row.get_children():
		if child is Button:
			return child
		for inner in child.get_children():
			if inner is Button:
				return inner
	return null


# --- narzedzia ----------------------------------------------------------


func _nodes_of_type(class_name_wanted: String) -> Array[Node]:
	var found: Array[Node] = []
	for child in _main.get_node("Farm/Objects").get_children():
		if child.get_script() != null and child.get_script().get_global_name() == class_name_wanted:
			found.append(child)
	return found


## Czeka, az w scenie pojawi sie zadana liczba wezlow danego typu. Zwraca to,
## co zastanie po ostatniej probie, zeby test mogl sam powiedziec, czego brakuje.
func _wait_for_nodes(class_name_wanted: String, wanted: int, tries: int = 12) -> Array[Node]:
	var found := _nodes_of_type(class_name_wanted)
	for i in tries:
		if found.size() == wanted:
			break
		await _frames(10)
		found = _nodes_of_type(class_name_wanted)
	return found


func _canvas_point(node: Node2D, offset: Vector2) -> Vector2:
	return node.get_global_transform_with_canvas() * offset


## Dotkniecie w punkcie podanym we wspolrzednych widoku (1080x1920) — tak jak
## zwraca je `_canvas_point`. `Input.parse_input_event` udaje zdarzenie z systemu,
## a system podaje piksele OKNA, ktore przy `window_width_override=486` sa 0,45
## raza mniejsze. Bez przeliczenia przez `get_screen_transform` dotkniecie ladowalo
## ponad dwa razy dalej niz cel i zaden budynek sie nie otwieral.
func _tap(viewport_point: Vector2) -> void:
	var point := get_viewport().get_screen_transform() * viewport_point
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(4)


## Przesuwa suwak prawdziwymi zdarzeniami myszy (na telefonie dotyk jest
## zamieniany na mysz). `fraction` - jak daleko, `hold` - nie puszczaj.
## Od 12.20 `fraction` to czesc DROGI GALKI (SlideButton.travel()), a nie
## szerokosci pola - droga jest przycieta do MAX_TRAVEL px.
func _slide(slide: SlideButton, fraction: float = 1.0, hold: bool = false) -> void:
	var rect := slide.get_global_rect()
	var start := Vector2(rect.position.x + 50.0, rect.get_center().y)
	var screen := get_viewport().get_screen_transform()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = screen * start
	press.global_position = press.position
	Input.parse_input_event(press)
	await _frames(2)
	var end_x := start.x + _slide_px(slide, fraction)
	for i in 12:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		var x := lerpf(start.x, end_x, float(i + 1) / 12.0)
		motion.position = screen * Vector2(x, start.y)
		motion.global_position = motion.position
		Input.parse_input_event(motion)
		await _frames(1)
	if not hold:
		await _slide_release(slide, fraction)


func _slide_release(slide: SlideButton, fraction: float) -> void:
	var rect := slide.get_global_rect()
	var screen := get_viewport().get_screen_transform()
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = screen * Vector2(rect.position.x + 50.0 + _slide_px(slide, fraction),
			rect.get_center().y)
	release.global_position = release.position
	Input.parse_input_event(release)
	await _frames(3)


## Ile pikseli przesunac palcem, zeby galka przejechala `fraction` drogi.
## Suwak odejmuje polowe progu zamiaru (INTENT_PX), wiec go dodajemy.
func _slide_px(slide: SlideButton, fraction: float) -> float:
	return SlideButton.INTENT_PX * 0.5 + slide.travel() * fraction


## Przewija panel tak, zeby kontrolka byla widoczna (suwak trzeba zlapac).
func _scroll_into_view(control: Control) -> void:
	var scroll: ScrollContainer = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll")
	scroll.ensure_control_visible(control)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Czeka ZEGARKIEM, nie klatkami. Animacje lisa trwaja 0,6 s i 2,7 s
## realnego czasu, a liczba klatek na sekunde zalezy od obciazenia maszyny:
## na szybszym przebiegu 240 klatek mijalo w pol sekundy i test wywalal sie
## na tym, ze lis "nie znikl", choc jego animacja dopiero sie zaczela.
func _seconds(duration: float) -> void:
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _shot(file_name: String) -> void:
	get_tree().root.get_texture().get_image().save_png(_out_dir + file_name)


## Okienko "nowa rasa odblokowana": zlota ramka, historia rasy, przycisk.
func _test_unlock_popup() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if panel.visible:
		panel.close()
		await _frames(30)

	var popup: Control = _main.get_node("Hud/Root/UnlockPanel")
	await _dismiss_unlock_popup()
	_check(not popup.visible, "okienko rasy jest schowane, dopoki nic sie nie pojawi")

	# Rasa z konca drabinki, zeby bylo widac i historie, i wysoka cene.
	Events.breed_unlocked.emit("cemani")
	await _frames(45)
	_check(popup.visible, "okienko pokazuje sie po odblokowaniu rasy")
	var lore: Label = popup.get_node("Sheet/Content/Scroll/Text/Lore")
	var facts: Label = popup.get_node("Sheet/Content/Scroll/Text/Facts")
	var breed_name: Label = popup.get_node("Sheet/Content/Name")
	_check(breed_name.text == tr(GameData.breed("cemani").get("name", "")), "nazwa rasy w naglowku")
	_check(lore.text.length() > 80, "historia rasy jest wypelniona")
	_check(not lore.text.begins_with("BREED_"), "historia ma tlumaczenie, a nie goly klucz")
	_check(facts.visible and facts.text.count("•") == 3 and not facts.text.contains("BREED_"),
			"trzy ciekawostki z tlumaczeniem")
	_check((popup.get_node("Sheet/Content/Congrats") as Label).text == tr("UNLOCK_CONGRATS")
			and (popup.get_node("Sheet/Content/Title") as Label).text.contains("fermie"),
			"gratulacje: masz nowa rase na fermie")
	var portrait := popup.get_node("Sheet/Content/Frame/Pair/Portrait") as TextureRect
	_check(portrait.texture != null and portrait.texture.resource_path.ends_with("cemani_kura_portret.webp"),
			"w okienku malowany portret kury (jest %s)" % (portrait.texture.resource_path if portrait.texture else "brak"))
	var cock_portrait := popup.get_node("Sheet/Content/Frame/Pair/RoosterPortrait") as TextureRect
	_check(cock_portrait.visible and cock_portrait.texture != null
			and cock_portrait.texture.resource_path.ends_with("cemani_kogut_portret.webp"),
			"14.0: obok portret koguta")
	var sheet := popup.get_node("Sheet") as Control
	var ekran := get_viewport().get_visible_rect().size
	_check(sheet.size.y >= ekran.y * 0.85,
			"okienko zajmuje prawie caly ekran (%.0f z %.0f px)" % [sheet.size.y, ekran.y])
	_check(portrait.size.x >= 420.0 and portrait.size.x + cock_portrait.size.x >= 860.0,
			"portrety kury i koguta sa duze (%.0f + %.0f px)" % [portrait.size.x, cock_portrait.size.x])
	_check(ekran.x >= sheet.get_global_rect().end.x and sheet.get_global_rect().position.x >= 0.0,
			"okienko miesci sie w szerokosci ekranu")
	_shot("okienko_rasy.png")

	# Druga rasa czeka w kolejce i pokazuje sie po zamknieciu pierwszej.
	Events.breed_unlocked.emit("dongtao")
	await _frames(10)
	_check(breed_name.text == tr(GameData.breed("cemani").get("name", "")),
			"druga rasa czeka, nie podmienia pierwszej")
	(popup.get_node("Sheet/Content/Close") as Button).emit_signal("pressed")
	await _frames(60)
	_check(popup.visible, "po zamknieciu pokazuje sie kolejna rasa z kolejki")
	_check(breed_name.text == tr(GameData.breed("dongtao").get("name", "")), "teraz druga rasa")
	(popup.get_node("Sheet/Content/Close") as Button).emit_signal("pressed")
	await _frames(60)
	_check(not popup.visible, "po pustej kolejce okienko sie chowa")


## Przejecie farmy po kodzie przepisanym z innego urzadzenia.
##
## Uruchamia sie tylko przeciwko atrapie serwera na localhost — nie chcemy,
## zeby test dymny pukal do prawdziwej bazy gracza.
func _test_farm_code_restore() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/backend.json"))
	var config: Dictionary = parsed if parsed is Dictionary else {}
	var url := String(config.get("url", ""))
	if not Cloud.is_enabled() or not url.begins_with("http://localhost"):
		return

	const CODE := "ABCD-EFGH-2345"
	const MONEY := 777777.0
	var own_code := Cloud.player_id
	_check(own_code != CODE, "wlasny kod rozni sie od przepisywanego")

	# Zly kod ma zostac odrzucony, zanim cokolwiek poleci do serwera.
	_check(not Game.restore_from_code("za krotki"), "niepoprawny kod odrzucony")
	_check(Cloud.player_id == own_code, "po zlym kodzie farma sie nie zmienia")
	_check(not Game.restore_from_code(own_code), "wlasny kod nie ma czego wczytywac")

	# Farma z serwera wygrywa, chociaz lokalny zapis jest swiezszy.
	Game.state.money = 1.0
	Game.save()
	await _frames(10)
	_check(Game.restore_from_code("abcd efgh 2345"), "kod przyjety mimo malych liter i spacji")
	_check(Cloud.player_id == CODE, "kod farmy przestawiony")
	await get_tree().create_timer(3.0).timeout
	_check(is_equal_approx(Game.state.money, MONEY),
			"wczytano farme z serwera (konto %.0f zl)" % Game.state.money)
	_check(Game.state.hen_count() > 0, "stado przyszlo razem z zapisem")

	# Po przejeciu farmy zapis lokalny ma juz nowy stan.
	var local := SaveGame.load_state()
	_check(not local.is_empty() and is_equal_approx((local["state"] as FarmState).money, MONEY),
			"przejeta farma zapisala sie lokalnie")

	# --- wyscig, przez ktory wczytywanie farmy nie dzialalo ---------------
	# 1. Autozapis w trakcie czekania na odpowiedz. Kod farmy jest juz
	#    przestawiony, wiec push wrzucilby nasz lokalny stan na cudze miejsce
	#    i skasowal farme, po ktora gracz wlasnie siegnal.
	Cloud.set_player_id(own_code)
	SaveGame.clear()
	Game.new_game()
	Game.state.money = 1.0
	await _frames(10)
	_check(Game.restore_from_code(CODE), "kod przyjety po raz drugi")
	Game.save()                      # tak jak zrobilby autozapis
	await get_tree().create_timer(3.0).timeout
	_check(is_equal_approx(Game.state.money, MONEY),
			"autozapis nie przykryl cudzej farmy (konto %.0f zl)" % Game.state.money)

	# 2. Startowe pobranie w locie, a gracz wpisuje kod. Spozniona odpowiedz
	#    nie moze ani skasowac oczekiwania, ani podmienic stanu.
	Cloud.set_player_id(own_code)
	SaveGame.clear()
	Game.new_game()
	Game.state.money = 2.0
	Game.save()
	await _frames(10)
	Cloud.pull()                     # zapytanie o wlasna farme, jeszcze w locie
	_check(Game.restore_from_code(CODE), "kod przyjety mimo trwajacego zapytania")
	await get_tree().create_timer(3.0).timeout
	_check(is_equal_approx(Game.state.money, MONEY),
			"farma wczytana mimo wyscigu z pobraniem startowym (konto %.0f zl)" % Game.state.money)

	Cloud.set_player_id(own_code)
	SaveGame.clear()
	Game.new_game()


## Ekran powitalny na swiezym urzadzeniu: nowa farma, kod i wejscie do gry.
func _test_start_screen() -> void:
	var start: Control = _main.get_node("Hud/Root/StartPanel")
	await _frames(30)
	_check(start.visible, "ekran powitalny pokazuje sie na swiezym urzadzeniu")
	_check(not Game.is_processing(), "gospodarstwo stoi, dopoki gracz nie zacznie")
	var choice: Control = start.get_node("Sheet/Content/Choice")
	var created: Control = start.get_node("Sheet/Content/Created")
	_check(choice.visible and not created.visible, "najpierw wybor: nowa farma albo kod")
	_shot("ekran_startowy.png")
	var konto_b := choice.get_node_or_null("Konto") as Button
	_check(konto_b != null and konto_b.visible == Konta.enabled() and konto_b.text == "Zaloguj się na konto gracza",
			"15.3.10: przycisk logowania na konto na ekranie powitalnym")

	# Klawiatura numeryczna w grze. Pole tekstowe Godota nie wpuszczalo cyfr
	# na telefonie, wiec kod wpisuje sie wlasnymi przyciskami — i to one
	# musza dzialac, a nie klawiatura systemowa.
	var keypad: CodeKeypad = start.get_node("Sheet/Content/Choice/CodeRow/Keypad")
	_check(keypad != null and keypad.visible, "klawiatura kodu jest na ekranie")
	if keypad != null:
		for digit in ["7", "5", "6", "3", "6", "2"]:
			var key := _keypad_key(keypad, digit)
			_check(key != null, "klawisz %s istnieje" % digit)
			if key != null:
				key.emit_signal("pressed")
		await _frames(5)
		_check(keypad.code() == "756362", "cyfry wchodza do kodu (jest '%s')" % keypad.code())
		var ok := _keypad_key(keypad, tr("CODE_OK"))
		_check(ok != null and not ok.disabled, "przy komplecie cyfr zatwierdzenie jest aktywne")
		var back := _keypad_key(keypad, tr("CODE_BACK"))
		if back != null:
			back.emit_signal("pressed")
			await _frames(5)
		_check(keypad.code() == "75636", "kasowanie zabiera ostatnia cyfre")
		# Wiecej cyfr niz miesci kod ma byc zignorowane.
		for digit in ["1", "9"]:
			var key := _keypad_key(keypad, digit)
			if key != null:
				key.emit_signal("pressed")
		await _frames(5)
		_check(keypad.code() == "756361", "kod nie rosnie ponad szesc cyfr (jest '%s')" % keypad.code())
		_shot("klawiatura_kodu.png")

		# Odpowiedz serwera musi byc widoczna W OKIENKU. Pasek z komunikatem
		# lezy w drzewie przed ekranem powitalnym i jest przez niego zaslaniany,
		# wiec gracz wpisywal kod i nie widzial zupelnie nic.
		var status: Label = start.get_node("Sheet/Content/Choice/CodeRow/Status")
		_check(not status.visible, "dopoki nic sie nie dzieje, miejsce na komunikat jest puste")
		(start.get_node("Sheet/Content/Choice/CodeRow/Load") as Button).emit_signal("pressed")
		await _frames(5)
		_check(status.visible and not status.text.is_empty(),
				"po nacisnieciu wczytywania okienko od razu cos mowi")
		# Czekamy na odpowiedz albo na uplyniecie czasu zapytania.
		for i in 60:
			if not (start.get_node("Sheet/Content/Choice/CodeRow/Load") as Button).disabled:
				break
			await _frames(10)
		_check(status.visible and not status.text.is_empty(),
				"wynik proby widac w okienku: '%s'" % status.text)
		keypad.clear()
		await _frames(5)
		_check(keypad.code().is_empty(), "czyszczenie kasuje caly kod")

	(start.get_node("Sheet/Content/Choice/NewFarm") as Button).emit_signal("pressed")
	await _frames(20)
	_check(created.visible and not choice.visible, "po zalozeniu farmy pokazuje sie kod")
	var code: String = (start.get_node("Sheet/Content/Created/Code") as Label).text
	_check(Cloud.is_short_code(code), "kod farmy to szesc cyfr (jest '%s')" % code)
	_check(code == Cloud.player_id, "pokazany kod to kod tej farmy")
	_shot("ekran_kod.png")

	(start.get_node("Sheet/Content/Created/Play") as Button).emit_signal("pressed")
	await _frames(40)
	_check(not start.visible, "po nacisnieciu Zaczynamy ekran znika")
	_check(Game.is_processing(), "gospodarstwo rusza")
	_check(not Game.is_new_player, "gra nie uznaje juz gracza za nowego")

	# Po zamknieciu ekranu symulacje zatrzymujemy, jak reszta testu tego oczekuje.
	Game.set_process(false)


## Zamyka okienko z historia rasy, jesli wlasnie wyskoczylo. Po zmianie
## z wersji 9.0 pokazuje sie przy pierwszym zakupie kazdej rasy i — jako
## okno modalne — przykrywa sklep.
func _dismiss_unlock_popup() -> void:
	var popup: Control = _main.get_node("Hud/Root/UnlockPanel")
	while popup.visible:
		(popup.get_node("Sheet/Content/Close") as Button).emit_signal("pressed")
		await _frames(40)


## Oprawa choroby i lisa: zgnilozielona kura z mgielka, okienko ostrzezenia
## i chmura piór po napasci.
func _test_sick_and_fox_look() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	if panel.visible:
		panel.close()
		await _frames(30)

	# Chora kura: zielen, przechylenie i mgla zamiast dawnej ikonki.
	Game.state.chickens.clear()
	for i in 6:
		Game.state.chickens.append(Chicken.create("leghorn"))
	Game.state.chickens[0].sick = true
	Game.state.chickens[1].sick = true
	await _frames(80)
	var sick_nodes := 0
	var mist_on := 0
	# 14.8.4: na wolnym serwerze CI farma odswieza sie wolniej - czekamy
	# (do ~10 s), az obie chore kury pojawia sie na wybiegu.
	for attempt in 20:
		sick_nodes = 0
		mist_on = 0
		for node in _nodes_of_type("FarmChicken"):
			var animal := node as FarmChicken
			if not animal.is_sick:
				continue
			sick_nodes += 1
			if (animal.get_node("Mist") as CPUParticles2D).emitting:
				mist_on += 1
		if sick_nodes >= 2:
			break
		Game.state.chickens[0].sick = true
		Game.state.chickens[1].sick = true
		await _frames(30)
	_check(sick_nodes == 2, "obie chore kury widac na wybiegu")
	_check(mist_on == sick_nodes, "od kazdej chorej kury idzie mgielka")
	_check(_main.get_node_or_null("Hud/Root/UnlockPanel") != null, "okienko rasy nadal w scenie")
	_shot("chore_kury.png")

	# Okienko ostrzezenia o chorobie.
	var alert: Control = _main.get_node("Hud/Root/AlertPanel")
	_check(not alert.visible, "ostrzezenie schowane, dopoki nic sie nie dzieje")
	Events.alert.emit(tr("ALERT_SICK_TITLE"), tr("ALERT_SICK_BODY") % "Leghorn")
	await _frames(40)
	_check(alert.visible, "ostrzezenie o chorobie pokazuje sie jako okienko")
	_check((alert.get_node("Sheet/Content/Title") as Label).text == tr("ALERT_SICK_TITLE"),
			"naglowek ostrzezenia")
	_shot("okienko_choroba.png")
	(alert.get_node("Sheet/Content/Close") as Button).emit_signal("pressed")
	await _frames(40)
	_check(not alert.visible, "ostrzezenie da sie zamknac")

	# Lis: wejscie, komunikat i chmura piór przy napasci. Stan gry musi
	# mowic, ze wizyta trwa - od 12.18 lis sam sprawdza fox_visit_left
	# i wychodzi, gdy wizyta w grze sie skonczyla.
	Game.state.fox_visit_left = 7.0
	Game.state.fox_taps_left = 20
	Events.fox_arrived.emit(3, 7.0)
	await _seconds(1.0)
	var foxes := _nodes_of_type("FarmFox")
	_check(foxes.size() == 1, "lis wszedl na wybieg")
	# Drugi sygnal przyjscia NIE moze dolozyc drugiego lisa. Wlasciciel
	# skonczyl z trzema naraz, ktore nie odchodzily.
	Events.fox_arrived.emit(3, 7.0)
	Events.fox_arrived.emit(3, 7.0)
	await _frames(20)
	_check(_nodes_of_type("FarmFox").size() == 1, "na wybiegu jest najwyzej JEDEN lis")
	_shot("lis_na_wybiegu.png")
	Events.fox_visited.emit(3)
	Events.fox_victims.emit(["leghorn", "marans", "cemani"])
	await _frames(20)
	var feathers_on := false
	var blood_on := false
	for node in foxes:
		feathers_on = feathers_on or (node.get_node("Feathers") as CPUParticles2D).emitting
		blood_on = blood_on or (node.get_node("Blood") as CPUParticles2D).emitting
	_check(feathers_on, "po napasci leca piora")
	# Piora w kolorze ofiar: jedna fontanna na kure, barwy z breeds.json.
	var fontanny := 0
	var ciemne := false
	for node in foxes:
		for child in (node as Node).get_children():
			var p := child as CPUParticles2D
			if p == null or p.texture == null or not p.texture.resource_path.ends_with("feather.svg"):
				continue
			if p.emitting and p.color_initial_ramp != null:
				fontanny += 1
				if p.color_initial_ramp.get_color(0).v < 0.4:
					ciemne = true
	_check(fontanny == 3, "trzy ofiary to trzy fontanny piór (jest %d)" % fontanny)
	_check(ciemne, "piora cemani/marans sa ciemne, nie biale")
	_check(blood_on, "po napasci leci krew")
	# Plamy krwi zostaja na wybiegu, wiec sa dziecmi kontenera, nie lisa.
	# Plamy krwi leza w warstwie dekoracji POD zwierzetami, zeby nie zaslanialy
	# kur i nie wygladaly, jakby unosily sie w powietrzu.
	var splats := 0
	var splat_scale := Vector2.ONE
	var decals_children := _main.get_node("Farm/Decals").get_children()
	for child in decals_children:
		var sprite := child as Sprite2D
		if sprite != null and sprite.texture != null \
				and sprite.texture.resource_path.ends_with("blood_splat.svg"):
			splats += 1
			splat_scale = sprite.scale
	_check(splats > 0, "plamy krwi leza w warstwie dekoracji (jest %d)" % splats)
	var decals: Node2D = _main.get_node("Farm/Decals")
	var objects: Node2D = _main.get_node("Farm/Objects")
	_check(decals.get_index() > (_main.get_node("Farm/Ground") as Node2D).get_index(),
			"warstwa plam jest NAD trawa, inaczej plam w ogole nie widac")
	_check(decals.get_index() < objects.get_index(),
			"warstwa plam jest POD zwierzetami")
	# Urwane glowy wylatuja z miejsca napasci i laduja na wybiegu.
	var heads := 0
	for child in decals_children:
		var sprite := child as Sprite2D
		if sprite != null and sprite.texture != null \
				and sprite.texture.resource_path.ends_with("hen_head.svg"):
			heads += 1
	_check(heads > 0, "po napasci lataja urwane glowy (jest %d)" % heads)
	_check(splat_scale.y < splat_scale.x,
			"plama jest splaszczona, czyli lezy na ziemi (%.2f x %.2f)" % [splat_scale.x, splat_scale.y])
	_shot("lis_piora.png")

	# Napasc NIE konczy wizyty: lis poluje dalej, az skonczy mu sie czas.
	await _seconds(1.5)
	_check(_nodes_of_type("FarmFox").size() == 1, "po napasci lis zostaje i poluje dalej")
	_shot("lis_krew.png")

	# Ale po swoim czasie odchodzi sam, bez zadnego sygnalu z gry
	# (przeskakuje plot i chowa sie w krzakach - to trwa ok. 2 s).
	await _seconds(9.5)
	_check(_nodes_of_type("FarmFox").is_empty(), "lis odchodzi sam, gdy minie jego czas")

	# Lis zawrocony przez plot: ma przebiec i zniknac, nic nie zabierajac.
	var flock_before := Game.state.hen_count()
	Events.fox_repelled.emit()
	await _frames(20)
	var repelled := _nodes_of_type("FarmFox")
	_check(repelled.size() == 1, "zawrocony lis pokazuje sie na wybiegu")
	_check(not (repelled[0] as FarmFox).input_pickable,
			"zawroconego lisa nie da sie przeganiac, bo juz odchodzi")
	_shot("lis_zawrocony.png")
	await _seconds(9.0)
	_check(_nodes_of_type("FarmFox").is_empty(), "zawrocony lis sam znika z wybiegu")
	_check(Game.state.hen_count() == flock_before, "zawrocony lis nic nie zabral")


## Rozbudowa ma byc WIDOCZNA na farmie, nie tylko w panelu. Plot ma rosnac
## z kazdym poziomem obrony, a budynki zmieniac wyglad na progach 3 i 6.
## 13.0: noc - kury znikaja z wybiegu (spia w kurniku), farma ciemnieje.
func _test_night_view() -> void:
	var farm: Node2D = _main.get_node("Farm")
	Daylight.force = 1
	farm.call("_sync_night")
	await _seconds(2.0)
	# 13.4.0: wieczorem kury wracaja pochodem do kurnika, drzwi zamykaja sie
	# po ostatniej.
	var wracaja := 0
	for a in farm.find_children("*", "FarmChicken", true, false):
		if (a as FarmChicken).in_parade and not (a as FarmChicken).leaving:
			wracaja += 1
	_shot("noc_powrot.png")
	var widoczne := 99
	for i in 30:
		widoczne = 0
		for a in farm.find_children("*", "FarmChicken", true, false):
			if not (a as FarmChicken).leaving:
				widoczne += 1
		if widoczne == 0:
			break
		await _seconds(1.0)
	await _seconds(1.0)
	_shot("noc.png")
	_check(bool(farm.get("night")) and widoczne == 0 and farm.modulate != Color.WHITE,
			"w nocy kury wracaja do kurnika, farma ciemnieje (zostalo na wybiegu: %d)" % widoczne)
	_check(not farm.call("coop_door_open"), "po ostatniej kurze drzwi kurnika sie zamykaja")
	Daylight.force = 0
	farm.call("_sync_night")
	await _seconds(1.0)
	_check(farm.modulate == Color.WHITE and farm.find_children("*", "FarmChicken", true, false).size() > 0,
			"rano kury wracaja na wybieg")
	_check(farm.call("coop_door_open"), "rano drzwi kurnika sie otwieraja")


## 13.0: poziom budynku w kolku przy budynku na mapie.
func _test_map_level_badges() -> void:
	for id: String in ["coop", "storage", "incubator"]:
		var found: Building = null
		for b in _main.find_children("*", "Building", true, false):
			if (b as Building).building_id == id:
				found = b
		_check(found != null and found.level_badge_text() == str(Game.state.building_level(id) + 1),
				"%s: na mapie kolko z poziomem (%s)" % [id, found.level_badge_text() if found else "brak"])


func _test_upgrade_looks() -> void:
	var farm: Node2D = _main.get_node("Farm")
	var fence: Sprite2D = farm.get_node("Objects/FenceFront")

	var seen: Array[String] = []
	var feet: Array[float] = []
	var heights: Array[float] = []
	for level in 5:
		Game.state.guard_level = level
		farm._sync_buildings()
		await _frames(2)
		seen.append(fence.texture.resource_path)
		heights.append(float(fence.texture.get_height()))
		# Dol plotu musi zostac na tej samej linii trawy, inaczej wyzszy plot
		# zaklada sie na wybieg albo wisi w powietrzu.
		feet.append(fence.position.y + fence.offset.y + fence.texture.get_height())

	var unique := {}
	for path: String in seen:
		unique[path] = true
	_check(unique.size() == 5, "kazdy poziom plotu ma wlasny wyglad (jest %d)" % unique.size())

	var rosnie := true
	for i in range(1, heights.size()):
		if heights[i] <= heights[i - 1]:
			rosnie = false
	_check(rosnie, "kolejny plot jest wyzszy od poprzedniego")

	var rowno := true
	for value: float in feet:
		if absf(value - feet[0]) > 0.5:
			rowno = false
	_check(rowno, "dol plotu stoi na tej samej linii na kazdym poziomie")

	Game.state.guard_level = 0
	farm._sync_buildings()

	# 13.5.0: kazdy z 10 poziomow ma wlasny rysunek (ZADANIA E1).
	for node_name: String in ["Coop", "Incubator", "Storage"]:
		var building: Node2D = farm.get_node("Objects/" + node_name)
		var sprite: Sprite2D = building.get_node("Sprite")
		var id := String(building.building_id)
		var base_size: Vector2 = Vector2(480, 440)
		var looks := {}
		for level in 12:
			Game.state.set_building_level(id, level)
			farm._sync_buildings()
			await _frames(1)
			looks[sprite.texture.resource_path] = true
			_check(sprite.texture.get_size() == base_size,
					"'%s' lvl %d ma to samo plotno, wiec nie przeskakuje" % [id, level + 1])
			if level >= 9:
				_shot("budynek_%s_%d.png" % [id, level + 1])
		_check(looks.size() == 12, "15.4 (MG1): '%s' ma 12 roznych wygladow (%d)" % [id, looks.size()])
		Game.state.set_building_level(id, 0)
	farm._sync_buildings()


## Owczarek ma byc INNYM psem niz kundel i ma byc wiekszy.
func _test_dog_breeds() -> void:
	var farm: Node2D = _main.get_node("Farm")
	Game.state.dog_level = 1
	farm._sync_dog()
	await _frames(4)
	var dogs := _nodes_of_type("FarmDog")
	_check(dogs.size() == 1, "po kupieniu psa stoi na farmie dokladnie jeden (jest %d)" % dogs.size())
	if dogs.is_empty():
		return
	var dog: Node2D = dogs[0]
	var kundel: Texture2D = dog.get_node("Sprite").texture
	var maly: float = dog.scale.x * kundel.get_width()

	Game.state.dog_level = 4
	farm._sync_dog()
	await _frames(4)
	var owczarek: Texture2D = dog.get_node("Sprite").texture
	var duzy: float = dog.scale.x * owczarek.get_width()
	_check(owczarek != kundel, "owczarek to inny sprajt niz kundel")
	_check(duzy > maly * 1.12, "owczarek jest wyraznie wiekszy (%.0f vs %.0f)" % [duzy, maly])

	# Lis musi byc mniejszy od psa — wlasciciel zglaszal odwrotnie.
	# Skale czytamy ze scen, a nie wpisujemy w test — inaczej test przestaje
	# pilnowac czegokolwiek w chwili, w ktorej ktos zmieni rozmiar postaci.
	var scena_lisa: PackedScene = load("res://scenes/farm/fox.tscn")
	var lis: Node2D = scena_lisa.instantiate()
	var lis_szerokosc: float = lis.scale.x * FarmFox.BODY_WIDTH
	lis.free()
	_check(lis_szerokosc < maly,
			"lis jest mniejszy od kundla (%.0f vs %.0f)" % [lis_szerokosc, maly])
	_shot("psy.png")
	# 15.3.11: nowe rysunki wilczura i kangala (PNG od wlasciciela).
	_check(owczarek.resource_path.ends_with("dog_shepherd.png"), "15.3.11: wilczur z nowego rysunku")
	Game.state.dog_level = 5
	farm._sync_dog()
	await _frames(4)
	var kangal: Texture2D = dog.get_node("Sprite").texture
	_check(kangal.resource_path.ends_with("dog_kangal.png") and dog.scale.x * kangal.get_width() > duzy,
			"15.3.11: kangal z nowego rysunku, wiekszy od wilczura")
	_shot("pies_kangal.png")
	Game.state.dog_level = 0
	farm._sync_dog()


## Pies wygryziony lis ma odejsc OD RAZU, a zabity — zostac rozszarpany
## w kaluzy krwi. Wczesniej scena pilnowala wylacznie wlasnego zegara, wiec
## lis skrocony przez psa dalej stal na wybiegu.
func _test_fox_death() -> void:
	var decals: Node2D = _main.get_node("Farm/Decals")
	for child in decals.get_children():
		child.queue_free()
	await _frames(4)

	# 0. Licznik trafien nad lisem: bez niego nikt nie wie, ze lisa odgania
	# sie palcem. Koledzy zglaszali to jako pierwsza rzecz na liscie.
	# fox_visit_left musi byc ustawione recznie — sam sygnal tylko stawia
	# sprajt, a poke_fox() pyta stan gry, czy lis faktycznie jest na wybiegu.
	Game.state.fox_taps_left = 20
	Game.state.fox_hp_max = 20
	Game.state.fox_visit_left = 60.0
	Events.fox_arrived.emit(5, 60.0)
	await _seconds(1.2)
	var lisy := _nodes_of_type("FarmFox")
	_check(lisy.size() == 1, "lis wszedl przed psem")
	if not lisy.is_empty():
		# 13.0.2: zamiast liczby - czerwony pasek zycia, na poczatku pelny.
		var pasek: ProgressBar = null
		for child in (lisy[0] as Node).get_children():
			if child is ProgressBar:
				pasek = child
		_check(pasek != null and pasek.visible and pasek.value == 20 and pasek.max_value == 20,
				"nad lisem stoi pelny pasek zycia")
		(lisy[0] as FarmFox)._hit()
		await _frames(4)
		_check(pasek != null and pasek.value == 19, "pasek zycia spada po trafieniu palcem")
		# Ugryzienie psa tez zabiera zycie i pasek to pokazuje.
		Game.state.fox_taps_left = 9
		Events.fox_bitten.emit()
		await _frames(4)
		_check(pasek != null and pasek.value == 9, "pasek zycia spada po ugryzieniu psa")
		await _seconds(0.3)
		_shot("lis_licznik.png")
		Game.state.fox_taps_left = 20
		Game.state.fox_visit_left = 0.0
	Events.fox_chased.emit()
	await _frames(4)
	var uciekajacy := _nodes_of_type("FarmFox")
	_check(not uciekajacy.is_empty() and (uciekajacy[0] as FarmFox).phase == FarmFox.Phase.LEAVE,
			"wygryziony lis od razu ucieka, nie czeka na swoj zegar")
	_check(uciekajacy.is_empty() or not (uciekajacy[0] as FarmFox).input_pickable,
			"uciekajacego lisa nie da sie juz klikac")
	await _seconds(4.0)
	_check(_nodes_of_type("FarmFox").is_empty(),
			"wygryziony lis przeskakuje plot i znika w krzakach")

	# 2. Zabity: krew, strzepy i zwloki, ktore znikaja dopiero po chwili.
	Game.state.fox_visit_left = 60.0
	Events.fox_arrived.emit(5, 60.0)
	await _seconds(1.2)
	var foxes := _nodes_of_type("FarmFox")
	_check(foxes.size() == 1, "drugi lis wszedl na wybieg")
	if foxes.is_empty():
		return
	var fox := foxes[0] as FarmFox
	var before := fox.position
	Events.fox_killed.emit()
	# Zegarem, nie klatkami: upadek trwa 0,22 s, a na serwerze CI 30 klatek
	# mija szybciej (12.18 - CI zlapal lisa w polowie upadku).
	await _seconds(0.6)
	_check((fox.get_node("Blood") as CPUParticles2D).emitting, "przy zabiciu leci krew")
	var czerwone := 0
	var najwieksza := 0.0
	for child in decals.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		if not sprite.texture.resource_path.ends_with("blood_splat.svg"):
			continue
		czerwone += 1
		najwieksza = maxf(najwieksza, sprite.scale.x)
	_check(czerwone >= 8, "po lisie zostaje kaluza i strzepy (plam: %d)" % czerwone)
	_check(najwieksza >= 3.0, "kaluza po lisie jest wieksza niz po kurze (%.1f)" % najwieksza)
	_check(absf(fox.position.x - before.x) < 40.0,
			"zabity lis zostaje na miejscu, nie ucieka za ekran")
	var martwy: Vector2 = fox.rig().scale.abs()
	_check(martwy.y < martwy.x * 0.5,
			"zwloki lisa leza plasko na trawie (%.2f x %.2f)" % [martwy.x, martwy.y])
	_shot("lis_rozszarpany.png")
	await _seconds(3.6)
	_check(_nodes_of_type("FarmFox").is_empty(), "zwloki lisa w koncu znikaja")


## Od 12.18 lis najpierw czai sie w krzakach, potem podchodzi pod plot.
## Plot wygral - lis drapie i wraca w krzaki. Plot przegral - przeskakuje
## i poluje galopem. Wlasciciel: "zeby bylo widac, ze plot cos robi".
## 13.2.0: z owczarkiem klik w krzak = lis wyskakuje, pies NAPRAWDE biegnie
## za nim, lis ucieka poza ekran (bez samego napisu).
func _test_bush_dog_rush() -> void:
	for node in _nodes_of_type("FarmFox"):
		node.queue_free()
	await _frames(4)
	var farm: Node2D = _main.get_node("Farm")
	var stary_pies := Game.state.dog_level
	Game.state.dog_level = 4
	farm._sync_dog()
	await _frames(4)
	var pies := farm.get("_dog") as Node2D
	Game.state.fox_lurk_left = 20.0
	Events.fox_lurking.emit(20.0)
	await _seconds(1.0)
	var lisy := _nodes_of_type("FarmFox")
	if lisy.is_empty() or pies == null:
		_check(false, "lis i pies na miejscu")
		return
	var lis := lisy[0] as FarmFox
	var krzak: Node2D = null
	var best := INF
	# 14.2.0 (K1): wszystkie krzaki, z ktorych wychodzi lis (takze nowe).
	for bush_name: String in farm.BUSHES:
		var bush := farm.get_node("Objects/" + bush_name) as Node2D
		if bush.position.distance_to(lis.position) < best:
			best = bush.position.distance_to(lis.position)
			krzak = bush
	var pies_start := pies.position
	_check(farm.tap_bush(krzak), "klik w krzak wyplasza lisa")
	await _seconds(1.0)
	_check(lis.phase == FarmFox.Phase.LEAVE, "owczarek przegania lisa z krzakow")
	_check(pies.position.distance_to(pies_start) > 60.0, "pies naprawde biegnie za lisem")
	# 13.8.2 (L2): przegnany przez owczarka NIE wraca na pewno - czeka na kostke.
	_check(Game.state.fox_lurk_left <= 0.0 and Game.state.fox_comeback_left == 0.0,
			"lis przegnany przez owczarka odszedl i nie wraca na pewno")
	_shot("pies_goni_z_krzakow.png")
	await _seconds(2.5)
	Game.state.dog_level = stary_pies
	Game.state.fox_comeback_left = 0.0
	farm._sync_dog()


func _test_fox_lurk_and_fence() -> void:
	for node in _nodes_of_type("FarmFox"):
		node.queue_free()
	await _frames(4)
	var farm: Node2D = _main.get_node("Farm")
	var run: Rect2 = Simulation.run_area()
	Game.state.guard_level = 2
	farm._sync_buildings()
	Game.state.fox_lurk_left = 8.0
	Events.fox_lurking.emit(8.0)
	await _seconds(1.2)
	var lisy := _nodes_of_type("FarmFox")
	_check(lisy.size() == 1, "lis pojawia sie w krzakach")
	if lisy.is_empty():
		return
	var lis := lisy[0] as FarmFox
	_check(lis.phase == FarmFox.Phase.LURK, "lis najpierw czai sie (faza LURK)")
	# 13.2.0 (wlasciciel 29.11): schowanego lisa nie klika sie - klika sie
	# krzak; krzak sie trzesie, lis wyskakuje na widok.
	_check(not lis.input_pickable, "schowany lis nie jest klikalny")
	var najblizszy := INF
	var jego_krzak: Node2D = null
	for bush_name: String in farm.BUSHES:
		var bush := farm.get_node("Objects/" + bush_name) as Node2D
		var d := bush.position.distance_to(lis.position)
		if d < najblizszy:
			najblizszy = d
			jego_krzak = bush
	_check(najblizszy < 80.0, "lis stoi przy krzaku (%.0f px, lis %s, krzak %s)" % [najblizszy, str(lis.position),
			jego_krzak.name if jego_krzak != null else "-"])
	_check(not run.has_point(lis.position), "w krzakach lis jest poza wybiegiem")
	_shot("lis_w_krzakach.png")
	await _tap(_canvas_point(jego_krzak, Vector2(0, -55)))
	await _seconds(0.5)
	_check(lis.is_flushed() and lis.input_pickable, "klik w krzak wyplasza lisa na widok")
	_shot("lis_wyploszony.png")
	await _seconds(7.4)
	_check(lis.phase == FarmFox.Phase.AT_FENCE, "po czajeniu lis stoi pod plotem (faza %d)" % lis.phase)
	_check(not run.has_point(lis.position), "pod plotem lis jest jeszcze poza wybiegiem")
	_shot("lis_pod_plotem.png")
	var stado := Game.state.hen_count()
	Events.fox_repelled.emit()
	await _seconds(0.6)
	_check(lis.phase == FarmFox.Phase.TURN_BACK, "plot wygral: lis zawraca")
	_shot("lis_drapie_pod_plotem.png")
	await _seconds(6.0)
	_check(_nodes_of_type("FarmFox").is_empty(), "zawrocony lis znika w krzakach")
	_check(Game.state.hen_count() == stado, "zawrocony lis nic nie zabral")

	# Plot przegral: przeskok i galop. Lapy musza pracowac.
	Events.fox_lurking.emit(4.5)
	await _seconds(5.0)
	lisy = _nodes_of_type("FarmFox")
	_check(lisy.size() == 1, "drugi lis pod plotem")
	if lisy.is_empty():
		return
	lis = lisy[0] as FarmFox
	Game.state.fox_visit_left = 30.0
	Game.state.fox_taps_left = 20
	Events.fox_arrived.emit(3, 30.0)
	await _seconds(0.25)
	_check(lis.phase == FarmFox.Phase.ENTER, "lis przeskakuje plot")
	_shot("lis_skacze_przez_plot.png")
	await _seconds(1.0)
	_check(lis.phase == FarmFox.Phase.HUNT, "po skoku lis poluje na wybiegu")
	_check(run.grow(10.0).has_point(lis.position), "lis jest na wybiegu")
	var lapa := lis.rig().get_node("Body/Front/Leg_front_near") as Node2D
	var katy: Array[float] = []
	for i in 24:
		katy.append(lapa.rotation)
		await _seconds(0.05)
	var rozrzut: float = katy.max() - katy.min()
	_check(rozrzut > 0.4, "lapy pracuja w biegu (rozrzut %.2f rad)" % rozrzut)
	_shot("lis_galop.png")
	Game.state.fox_visit_left = 0.0
	await _seconds(4.0)
	_check(_nodes_of_type("FarmFox").is_empty(),
			"po koncu wizyty w grze lis sam odchodzi, bez sygnalu (blad z 272180)")
	Game.state.guard_level = 0
	farm._sync_buildings()


## Panele kurnika i magazynu na farmie jak u wlasciciela (22 kury, magazyn
## na poziomie 1). Wlasciciel zglosil, ze "cena paszy wyglada blednie".
func _test_feed_panels() -> void:
	Game.state.chickens.clear()
	for i in 22:
		Game.state.chickens.append(Chicken.create("leghorn"))
	Game.state.chickens.append(Chicken.create("leghorn", true))
	Game.state.storage_level = 1
	Game.state.feed = 1040.0
	Game.state.money = 1431.0
	for id: String in ["coop", "storage"]:
		Events.building_tapped.emit(id, null)
		await _frames(20)
		var rows: Node = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Rows")
		var teksty: Array[String] = []
		for label in rows.find_children("*", "Label", true, false):
			if (label as Label).visible and not (label as Label).text.is_empty():
				teksty.append((label as Label).text)
		var calosc := " | ".join(teksty)
		if id == "storage":
			_check(not calosc.contains(" 0 zł/kg"), "cena paszy nie wychodzi jako 0 zl/kg (%s)" % calosc)
			# 12.26: magazyn nie zmienia ceny paszy, wiec nie pisze o niej.
			_check(not calosc.contains("zł/kg"), "magazyn nie pokazuje ceny paszy (%s)" % calosc)
		# Wlasciciel 25.11: zadnego "rabatu" ani "hurtu" nigdzie w panelu.
		var panel_node: Node = _main.get_node("Hud/Root/BuildingPanel/Sheet")
		var wszystko: Array[String] = []
		for c in panel_node.find_children("*", "", true, false):
			if (c is Label or c is Button) and (c as Control).is_visible_in_tree():
				wszystko.append(c.text)
		var caly := " | ".join(wszystko).to_lower()
		_check(not caly.contains("rabat") and not caly.contains("hurt"),
				"panel %s bez slow rabat/hurt" % id)
		var akcje: Node = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable/Actions")
		var przyciski: Array[String] = []
		for b in akcje.find_children("*", "Button", true, false):
			przyciski.append((b as Button).text)

		_shot("panel_%s.png" % id)
		Events.notice.emit("")
		var panel: Node = _main.get_node("Hud/Root/BuildingPanel")
		if panel.has_method("close"):
			panel.close()
		await _frames(20)


## 12.25: dlugie nazwy poziomow rozpychaly panel szerzej niz ekran, a raz
## rozepchniety panel zostawal szeroki tez w sklepie (zrzut wlasciciela:
## tekst uciety na krawedziach). Kazdy budynek na kazdym poziomie miesci sie.
func _test_panel_width() -> void:
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	var sheet: Control = panel.get_node("Sheet")
	var ekran := get_viewport().get_visible_rect().size.x
	var zle: Array[String] = []
	var stary := [Game.state.coop_level, Game.state.storage_level, Game.state.incubator_level]
	for lv in [0, 3, 6, 9]:
		Game.state.coop_level = lv
		Game.state.storage_level = lv
		Game.state.incubator_level = lv
		for id: String in ["coop", "storage", "incubator", "shop"]:
			Events.building_tapped.emit(id, null)
			await _frames(12)
			var r := sheet.get_global_rect()
			if r.position.x < -0.5 or r.end.x > ekran + 0.5:
				zle.append("%s poz.%d: %.0f..%.0f" % [id, lv, r.position.x, r.end.x])
			panel.close()
			await _frames(8)
	_check(zle.is_empty(), "panele mieszcza sie w szerokosci ekranu (%s)" % ", ".join(zle))
	Game.state.coop_level = stary[0]
	Game.state.storage_level = stary[1]
	Game.state.incubator_level = stary[2]


## GAME OVER: pelny ekran, duzy napis, tekst wlasciciela i restart pod tym
## samym kodem.
func _test_game_over_screen() -> void:
	var over: Control = _main.get_node("Hud/Root/GameOverPanel")
	_check(over != null and not over.visible, "plansza GAME OVER czeka ukryta")
	var code := Cloud.player_id
	Game.game_over_enabled = true
	# 14.2.0 (GO1): game over tylko przy wylaczonych doplatach ARiMR.
	var sw_go := Czas.switches.duplicate()
	Czas.set_switches({"doplaty": false}, false)
	Game.state.chickens.clear()
	Game.state.chicks.clear()
	Game.state.incubating.clear()
	Game.state.eggs = {}
	Game.state.money = 3.0
	Game._check_game_over()
	await _seconds(1.2)
	_check(over.visible, "bankrut widzi plansze GAME OVER")
	var ekran := get_viewport().get_visible_rect()
	_check(over.get_global_rect().encloses(ekran) or over.get_global_rect().size == ekran.size,
			"plansza zakrywa caly ekran")
	_check(over.get_index() == over.get_parent().get_child_count() - 1, "plansza lezy na wierzchu (%s)"
			% str(over.get_parent().get_children().slice(-3).map(func(n: Node) -> String: return n.name)))
	var title := over.get_node("Margin/Content/Title") as Label
	var body := over.get_node("Margin/Content/Body") as Label
	_check(title.text == "GAME OVER", "napis GAME OVER")
	_check(body.text.contains("marnym hodowcą") and body.text.contains("bankructwo"),
			"tekst o marnym hodowcy i bankructwie")
	_shot("game_over.png")
	var button := over.get_node("Margin/Content/Restart") as Button
	await _tap(button.get_global_rect().get_center())
	await _seconds(0.8)
	_check(not over.visible, "po restarcie plansza znika")
	_check(Game.state.hen_count() > 0 and Game.state.money > 3.0, "restart daje swieza ferme")
	_check(Cloud.player_id == code, "kod fermy zostaje ten sam")
	Game.game_over_enabled = false
	Czas.set_switches(sw_go, false)


## Osiagniecia: gwiazdka w lewym gornym rogu, siatka kart ras, zdobyta karta
## otwiera wielkie okno z portretem i ciekawostkami.
func _test_achievements() -> void:
	var ach: Control = _main.get_node("Hud/Root/AchievementsPanel")
	var star := ach.get_node("Star") as Button
	_check(star.visible and star.get_global_rect().position.x < 200.0
			and star.get_global_rect().position.y < 300.0, "gwiazdka osiagniec w lewym gornym rogu")
	# 12.22: znaku "★" nie ma w czcionce (w przegladarce byl prostokat "26 05").
	var ikona := star.get_node_or_null("StarIcon") as StarIcon
	_check(star.text.is_empty() and ikona != null and ikona.size.x > 50.0
			and ikona.points().size() == 10, "gwiazdka narysowana wielokatem, bez znaku z czcionki")
	Game.state.mark_owned("cemani")
	await _tap(star.get_global_rect().get_center())
	await _frames(10)
	_check(ach.is_open(), "gwiazdka otwiera osiagniecia")
	var grid := ach.get_node("Sheet/Content").find_child("Grid", true, false) as GridContainer
	_check(grid != null and grid.get_child_count() == Game.listed_breeds().size(), "karta dla kazdej rasy")
	var card := grid.get_node_or_null("Card_cemani") as Button
	_check(card != null and not card.disabled, "zdobyta karta cemani jest aktywna")
	var locked := grid.get_node_or_null("Card_onagadori") as Button
	if not Game.state.has_ever_owned("onagadori"):
		_check(locked != null and locked.disabled
				and (locked.find_child("Name", true, false) as Label).text == "???",
				"niezdobyta karta to sylwetka i znaki zapytania")
	_shot("osiagniecia.png")
	card.pressed.emit()
	await _seconds(0.6)
	var popup: Control = _main.get_node("Hud/Root/UnlockPanel")
	_check(popup.visible and not (popup.get_node("Sheet/Content/Congrats") as Label).visible,
			"karta rasy otwiera wielkie okno bez gratulacji")
	_shot("karta_rasy.png")
	(popup.get_node("Sheet/Content/Close") as Button).pressed.emit()
	await _seconds(0.5)
	# 12.30: lista ferm z kodami. W tescie serwer jest martwy, wiec lista ma
	# pokazac komunikat zamiast wisiec, a przycisk wraca do kart.
	var farms_btn := ach.find_child("FarmsButton", true, false) as Button
	_check(farms_btn != null and farms_btn.visible, "przycisk innych ferm w osiagnieciach")
	farms_btn.pressed.emit()
	await _seconds(1.5)
	var farms := ach.find_child("Farms", true, false) as VBoxContainer
	_check(ach.is_listing() and farms != null and farms.get_child_count() > 0,
			"lista ferm cos pokazuje")
	_shot("osiagniecia_fermy_blad.png")
	# Udawana odpowiedz serwera: dwie cudze fermy.
	ach._on_farms_listed([
		{"player_id": "130090", "updated_at": 1795700000, "unlocked": ["leghorn", "rhode", "marans", "cemani"]},
		{"player_id": "555123", "updated_at": 1795600000, "name": "Zielona Grzeda", "unlocked": ["leghorn"]},
	], true)
	await _frames(5)
	var row := farms.get_node_or_null("Farm_130090") as Button
	# 13.6.0: inni gracze widza tylko nazwe, bez kodu.
	_check(row != null and not row.text.contains("130090") and row.text.contains("Ferma Bez Nazwy")
			and row.text.contains("4/"), "cudza ferma na liscie z nazwa (bez kodu) i kartami")
	var named := farms.get_node_or_null("Farm_555123") as Button
	_check(named != null and named.text.contains("Zielona Grzeda") and not named.text.contains("555123"),
			"nazwana ferma pokazuje nazwe")
	_check(farms.get_node_or_null("Farm_" + Cloud.player_id) != null, "wlasna ferma na liscie")
	_shot("osiagniecia_fermy.png")
	# 14.6.0 (OS1): duzo ferm z dlugimi nazwami - okno w szerokosci ekranu,
	# lista przewija sie do ostatniej fermy.
	var many: Array = []
	for i in 25:
		many.append({"player_id": "%06d" % (700000 + i), "updated_at": 1795700000 - i,
				"name": "Bardzo dobra ferma z dlugą nazwą numer %d" % i, "unlocked": ["leghorn"]})
	ach._on_farms_listed(many, true)
	await _frames(10)
	var os_sheet := ach.get_node("Sheet") as Control
	var vw := _main.get_viewport().get_visible_rect().size.x
	_check(os_sheet.get_global_rect().position.x >= -1.0 and os_sheet.get_global_rect().end.x <= vw + 1.0,
			"OS1: Fermy graczy w szerokosci ekranu (%s)" % str(os_sheet.get_global_rect()))
	var os_scroll := ach.find_child("FarmsScroll", true, false) as ScrollContainer
	os_scroll.scroll_vertical = 100000
	await _frames(5)
	var last := farms.get_node_or_null("Farm_700024") as Control
	_check(last != null and os_scroll.get_global_rect().encloses(Rect2(last.get_global_rect().position, Vector2(1, last.size.y))),
			"OS1: lista przewija sie do ostatniej fermy")
	_shot("osiagniecia_fermy_dlugie.png")
	ach._on_farms_listed([
		{"player_id": "130090", "updated_at": 1795700000, "unlocked": ["leghorn", "rhode", "marans", "cemani"]},
		{"player_id": "555123", "updated_at": 1795600000, "name": "Zielona Grzeda", "unlocked": ["leghorn"]},
	], true)
	await _frames(5)
	row = farms.get_node_or_null("Farm_130090") as Button
	row.pressed.emit()
	await _frames(5)
	_check(not ach.is_listing() and ach.viewing_code() == "130090", "dotkniecie kodu pokazuje tamta ferme")
	var cemani_card := grid.get_node_or_null("Card_cemani") as Button
	var marans_card := grid.get_node_or_null("Card_marans") as Button
	_check(cemani_card != null and not cemani_card.disabled and marans_card != null
			and not marans_card.disabled, "karty cudzej fermy")
	ach.show_stats(Game.state, 1795700000)
	await _frames(5)
	var stats := ach.find_child("Stats", true, false) as GridContainer
	_check(stats != null and stats.visible and stats.get_child_count() == 22,
			"statystyki cudzej fermy: 11 wierszy")
	_shot("osiagniecia_cudza.png")
	farms_btn.pressed.emit()
	await _frames(3)
	farms_btn.pressed.emit()
	await _frames(5)
	_check(not ach.is_listing() and grid.get_child_count() == Game.listed_breeds().size(),
			"powrot z listy ferm do kart")
	ach.close_panel()
	await _frames(5)
	_check(not ach.is_open(), "osiagniecia sie zamykaja")


## Kronika fermy po dlugiej przerwie.
## 14.5.0 (UR1): event urodzinowy - dekoracje, paczka, 35 kur + kogut, rasa w sklepie.
func _test_birthday() -> void:
	CloseX.close_all(_main.get_tree())
	await _frames(5)
	var layer := _main.find_child("Birthday", true, false) as BirthdayLayer
	_check(layer != null and not layer.visible, "UR1: warstwa urodzin jest, ale bez eventu niewidoczna")
	_check(not Game.breed_listed("sebright"), "UR1: Sebright ukryta w sklepie przed urodzinami")
	Game.birthday_set(true, "Ola")
	await _frames(30)
	_check(layer.visible and layer.gift_waiting(), "UR1: dekoracje i paczka po wlaczeniu")
	_check(Game.breed_listed("sebright"), "UR1: Sebright w sklepie na fermie z urodzinami")
	_shot("urodziny_paczka.png")
	var before := Game.state.chickens.size()
	layer.open_gift()
	await _frames(25)
	_shot("urodziny_wybuch.png")
	var sebright := Game.state.chickens.filter(func(c: Chicken) -> bool: return c.breed_id == "sebright")
	var roosters := sebright.filter(func(c: Chicken) -> bool: return c.is_rooster)
	_check(Game.state.chickens.size() == before + 36 and sebright.size() == 36 and roosters.size() == 1,
			"UR1: z paczki 35 kur i 1 kogut (%d, kogutow %d)" % [sebright.size(), roosters.size()])
	_check(not layer.gift_waiting() and Game.birthday_open() == 0, "UR1: paczka tylko raz")
	# Karta nowej rasy wyskakuje 4 s po paczce - poczekaj i zamknij.
	await _seconds(4.5)
	var unlock := _main.get_node("Hud/Root/UnlockPanel") as Control
	_check(unlock.visible, "UR1: po paczce karta nowej rasy")
	CloseX.close_all(_main.get_tree())
	await _frames(90)
	_shot("urodziny_po.png")
	var saved: FarmState = SaveGame.from_dict(SaveGame.to_dict(Game.state))["state"]
	_check(saved.birthday_on and saved.birthday_opened and saved.birthday_name == "Ola", "UR1: urodziny w zapisie")
	Game.birthday_set(false)
	await _frames(5)
	_check(not layer.visible and Game.breed_listed("sebright"), "UR1: po evencie dekoracje znikaja, rasa zostaje (ma ja)")


## 14.7.0 (PZ1): pozar - wybor budynku (admin), ogien, 998, woz, gaszenie,
## pogorzelisko, odbudowa w panelu; znaczek "Pożar!".
func _test_fire() -> void:
	CloseX.close_all(_main.get_tree())
	await _frames(10)
	var day_force := Daylight.force
	Daylight.force = 0
	var kept := [Game.state.storage_level, Game.state.feed, Game.state.money]
	var layer := _main.find_child("Fire", true, false) as FireLayer
	_check(layer != null and not layer.visible, "PZ1: warstwa pozaru jest, bez pozaru niewidoczna")
	var real_code := Cloud.player_id
	Cloud.player_id = Game.ADMIN_CODE
	var hud := _main.get_node("Hud")
	hud.call("_ask_fire", Cloud.player_id)
	await _frames(10)
	var ask := _main.get_node("Hud/Root/FoxFarmAsk") as Control
	_check(ask != null and ask.find_child("Fire_coop", true, false) != null
			and ask.find_child("Fire_storage", true, false) != null
			and ask.find_child("Fire_incubator", true, false) != null, "PZ1: admin wybiera budynek")
	_shot("admin_pozar_budynek.png")
	(ask.find_child("Fire_coop", true, false) as Button).emit_signal("pressed")
	await _frames(10)
	var confirm := _main.get_node("Hud/Root/FoxFarmAsk") as Control
	_check(confirm.find_child("Yes", true, false) != null, "PZ1: potem Tak / Anuluj")
	(confirm.find_child("Yes", true, false) as Button).emit_signal("pressed")
	Cloud.player_id = real_code
	await _frames(20)
	_check(Game.state.is_burning("coop") and layer.visible, "PZ1: kurnik plonie, ogien na farmie")
	var alert: Control = _main.get_node("Hud/Root/AlertPanel")
	_check(alert.visible, "PZ1: okienko o pozarze")
	_shot("pozar_okienko.png")
	CloseX.close_all(_main.get_tree())
	var ok_button := _find_button(alert)
	if alert.visible and ok_button != null:
		ok_button.emit_signal("pressed")
	await _frames(40)
	var badge := _main.find_child("FireBadge", true, false) as Button
	_check(badge != null and badge.visible, "PZ1: znaczek Pożar! na ekranie")
	var call := layer.get_node("Call998_coop") as Button
	_check(call.visible, "PZ1: 998 nad plonacym budynkiem")
	_shot("pozar.png")
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	panel.open("coop")
	await _frames(30)
	var in_panel := panel.find_child("Call998", true, false) as Button
	_check(in_panel != null and in_panel.visible, "PZ1: 998 tez w panelu kurnika")
	_shot("pozar_panel.png")
	panel.close()
	await _frames(30)
	call.emit_signal("pressed")
	await _frames(10)
	_check(Game.state.firefighters_called("coop") and not call.visible, "PZ1: 998 wzywa straz")
	var f: Array = Game.state.fires["coop"]
	f[1] = float(f[3]) * 0.4
	await _frames(10)
	_check(Simulation.run_area().has_point(layer.truck_park()), "WS1: woz parkuje na srodku wybiegu")
	_shot("pozar_woz.png")
	f[2] = float(f[2]) + float(f[1])
	f[1] = 0.0
	await _frames(10)
	_check(Game.state.fire_phase("coop") == "water", "PZ1: gaszenie")
	_shot("pozar_gaszenie.png")
	f[2] = 0.5
	var out := Simulation.advance(Game.state, 30.0, true)
	Game._journal_result(out, Time.get_unix_time_from_system())
	Game._fire_results(out)
	await _frames(10)
	CloseX.close_all(_main.get_tree())
	ok_button = _find_button(alert)
	if alert.visible and ok_button != null:
		ok_button.emit_signal("pressed")
	await _seconds(1.2)
	_check(Game.state.ruin_of("coop") == "damaged" and not badge.visible, "PZ1: ugaszony - budynek do odbudowy")
	_shot("pozar_ugaszony.png")
	# Magazyn splonal - panel z "Zbuduj na nowo".
	Game.start_fire("storage")
	(Game.state.fires["storage"] as Array)[0] = 1.0
	out = Simulation.advance(Game.state, 30.0, true)
	Game._journal_result(out, Time.get_unix_time_from_system())
	Game._fire_results(out)
	await _frames(10)
	CloseX.close_all(_main.get_tree())
	for i in 3:
		ok_button = _find_button(alert)
		if alert.visible and ok_button != null:
			ok_button.emit_signal("pressed")
			await _frames(30)
	await _seconds(1.2)
	_check(Game.state.ruin_of("storage") == "burned" and Game.state.storage_level == 0, "PZ1: magazyn splonal")
	_shot("pozar_spalony.png")
	Game.state.money = 1000000.0
	panel.open("storage")
	await _frames(30)
	var upgrades: Node = _main.get_node("Hud/Root/BuildingPanel/Sheet/Content/Scroll/Gutter/Scrollable")
	var found := false
	for b: Node in upgrades.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text.begins_with(tr("PANEL_REBUILD_NEW_SLIDE").split(" za ")[0]):
			found = true
	_check(found, "PZ1: w panelu magazynu suwak Zbuduj na nowo")
	_shot("pozar_panel_odbudowa.png")
	panel.close()
	await _frames(30)
	_check(_journal_has_text("Straż ugasiła") and _journal_has_text("spłonął"), "PZ1: dziennik fermy")
	Game.state.fires.clear()
	Game.state.ruins.clear()
	Game.state.storage_level = int(kept[0])
	Game.state.feed = float(kept[1])
	Game.state.money = float(kept[2])
	Daylight.force = day_force
	Events.resources_changed.emit()
	await _frames(30)


## 14.8.0 (SW1): Mikolaj z saniami, paczka, jaja, inkubator, stworzenia.
func _test_xmas() -> void:
	CloseX.close_all(_main.get_tree())
	await _frames(10)
	var layer := _main.find_child("Xmas", true, false) as XmasLayer
	_check(layer != null and layer.sleigh_state() == "", "SW1: warstwa swiat jest, bez sani")
	Game.xmas_set(true, true)
	await _frames(20)
	_check(layer.sleigh_state() == "arriving", "SW1: Mikolaj wjezdza")
	_shot("swieta_przyjazd.png")
	await _seconds(3.8)
	_check(layer.sleigh_state() == "parked" and layer.gift_waiting(), "SW1: sanie stoja na wybiegu z paczka")
	_shot("swieta_sanie.png")
	layer.open_gift()
	await _seconds(0.5)
	_check(Game.state.magic_ground.size() == 3 and layer.sleigh_state() == "leaving"
			and layer.stars_flying() == 3, "SW1: paczka wybucha, gwiazdy leca, Mikolaj odjezdza")
	_shot("swieta_wybuch.png")
	await _seconds(0.9)
	_shot("swieta_gwiazdy.png")
	await _seconds(2.4)
	var panel: Control = _main.get_node("Hud/Root/BuildingPanel")
	_check(layer.sleigh_state() == "" and layer.stars_flying() == 0, "SW1: Mikolaj odjechal, gwiazdy spadly")
	_check(not panel.visible, "SW1: po paczce nic nie wyskakuje")
	var alert: Control = _main.get_node("Hud/Root/AlertPanel")
	_shot("swieta_jaja.png")
	for item: Array in Game.state.magic_ground.duplicate():
		layer.collect_egg(int(item[1]))
	await _frames(20)
	_check(Game.state.magic_ground.is_empty() and Game.state.magic_eggs.size() == 3 and not panel.visible,
			"SW1: jaja zebrane z ziemi, bez okienek")
	panel.open("incubator")
	await _frames(30)
	var put := panel.find_child("MagicPut", true, false) as Button
	_check(panel.visible and put != null and put.visible, "SW1: w inkubatorze przycisk Wloz tajemnicze jaja")
	_shot("swieta_inkubator.png")
	put.emit_signal("pressed")
	await _frames(20)
	_check(Game.state.magic_incubating.size() == 3, "SW1: jaja w inkubatorze")
	var unknown := 0
	for l: Node in panel.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.contains(tr("MAGIC_UNKNOWN_HEN")):
			unknown += 1
	_check(unknown == 3, "SW1: 3 paski 'Wykluwa sie: nieznana kura' (%d)" % unknown)
	_shot("swieta_inkubator_paski.png")
	panel.close()
	await _frames(30)
	_shot("swieta_inkubacja.png")
	for item: Array in Game.state.magic_incubating:
		item[1] = 0.5
	var out := Simulation.advance(Game.state, 5.0, true)
	Game._journal_result(out, Time.get_unix_time_from_system())
	Game._magic_results(out)
	await _frames(10)
	CloseX.close_all(_main.get_tree())
	for i in 8:
		var ok_button := _find_button(alert)
		if alert.visible and ok_button != null:
			ok_button.emit_signal("pressed")
			await _frames(20)
	await _seconds(2.5)
	_check(layer.walkers_count() == 3, "SW1: 3 stworzenia chodza po wybiegu")
	var walking := 0
	for node: Node in layer.get_children():
		if node is Sprite2D and (node as Sprite2D).material is ShaderMaterial:
			walking += 1
	_check(walking == 3, "14.8.4: stworzenia z chodem (shader nog) (%d)" % walking)
	_shot("swieta_stworzenia.png")
	# SW2: sklep - stworzenia jak pies, z "Odeslij".
	panel.open("shop")
	await _frames(30)
	var card := panel.find_child("Creature_smok", true, false) as Control
	_check(card != null and card.find_child("SendAway", true, false) != null, "SW2: smok w sklepie z Odeslij")
	var dogs_tab := panel.find_child("TabButton_dogs", true, false) as Button
	if dogs_tab != null:
		dogs_tab.emit_signal("pressed")
	await _frames(20)
	var scroll := panel.find_child("Scroll", true, false) as ScrollContainer
	if scroll != null and card != null:
		scroll.ensure_control_visible(card)
	await _frames(20)
	_shot("swieta_sklep.png")
	panel.close()
	await _frames(30)
	Game.xmas_set(false)
	await _frames(10)
	_check(layer.walkers_count() == 0 and layer.leaving_count() == 3, "SW2: po swietach stworzenia odbiegaja")
	await _seconds(0.6)
	_shot("swieta_odbiegaja.png")
	await _seconds(3.0)
	_check(layer.leaving_count() == 0, "SW2: stworzenia zniknely za plansza")


func _journal_has_text(fragment: String) -> bool:
	for item: Array in Game.state.journal:
		if String(item[1]).contains(fragment):
			return true
	return false


func _test_away_report() -> void:
	var panel: Control = _main.get_node("Hud/Root/AwayReportPanel")
	var fake := {"eggs_laid": 820, "eggs_lost": 300, "eggs_spoiled": 0, "hatched": 0, "grown_up": 0,
		"fox_blocked": 1, "fox_took": 5, "died_disease": 0, "died_hunger": 0, "got_sick": 0,
		"out_of_feed": false, "built": [], "outbreaks": 0,
		"log": [{"t": 1800.0, "kind": "fox_blocked"},
			{"t": 9000.0, "kind": "fox", "taken": 5, "massacre": false, "dog": ""},
			{"t": 12000.0, "kind": "storage_full"}]}
	Events.away_report.emit(Game.build_away_report(fake, 7.5 * 3600.0, 12))
	await _seconds(0.8)
	_check(panel.visible, "kronika fermy sie pokazuje")
	_check(panel.summary_text().contains("820") and panel.summary_text().contains("5"),
			"kronika ma podsumowanie")
	_check(panel.log_text().split("\n").size() == 3, "dziennik ma trzy wpisy z godzinami")
	_shot("kronika_fermy.png")
	(panel.find_child("Close", true, false) as Button).pressed.emit()
	await _seconds(0.5)
	_check(not panel.visible, "kronika sie zamyka")



## 15.0.0 (KW1): Stado - lista ptakow z cechami, para, ulubiony, sprzedaz.
func _test_flock() -> void:
	var bp := _main.get_node("Hud/Root/BuildingPanel")
	if bp.has_method("close"):
		bp.call("close")
	Game.state.chickens.clear()
	Game.state.breed_pairs.clear()
	for i in 4:
		Game.state.chickens.append(Chicken.create("leghorn"))
	Game.state.chickens.append(Chicken.create_rooster("leghorn"))
	Game.state.chickens.append(Chicken.create("rhode"))
	Game.state.ensure_bird_ids()
	Game.state.chickens[0].traits = [2, 9, 3]
	Game.state.chickens[1].traits = [8, 1, 1]
	Events.resources_changed.emit()
	await _frames(5)
	Events.building_tapped.emit("coop", null)
	await _frames(8)
	var open_btn := bp.find_child("OpenFlock", true, false) as Button
	_check(open_btn != null and open_btn.visible, "KW1: w kurniku jest przycisk Stado")
	if open_btn == null:
		return
	open_btn.pressed.emit()
	await _frames(8)
	var fp := _main.get_node_or_null("Hud/Root/FlockPanel") as FlockPanel
	_check(fp != null and fp.visible, "KW1: Stado sie otwiera")
	if fp == null:
		return
	var fvp := _main.get_viewport().get_visible_rect().size
	var frect := (fp.get_node("Sheet") as Control).get_global_rect()
	_check(frect.position.x >= -1.0 and frect.end.x <= fvp.x + 1.0 and frect.end.y <= fvp.y + 1.0,
			"KW1: Stado miesci sie w ekranie (%s)" % str(frect))
	var list := fp.find_child("List", true, false)
	_check(list.get_child_count() == 5, "KW1: lista leghornow - 5 ptakow (%d)" % list.get_child_count())
	var first := list.get_child(0)
	_check(first.name == "Bird_%d" % Game.state.chickens[0].id, "KW1: sortowanie po urodzie - najladniejsza na gorze")
	var traits_label := first.find_child("Traits", true, false) as Label
	_check(traits_label != null and traits_label.text.contains("Uroda 9"), "KW1: karta pokazuje cechy (%s)" % (traits_label.text if traits_label else ""))
	(fp.find_child("Sort_strength", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(list.get_child(0).name == "Bird_%d" % Game.state.chickens[1].id, "KW1: sortowanie po sile")
	_shot("stado.png")
	# Para: kogut + kura.
	var cock_id := Game.state.chickens[4].id
	var hen_id := Game.state.chickens[0].id
	(list.find_child("Bird_%d" % hen_id, true, false).find_child("Pair", true, false) as Button).pressed.emit()
	await _frames(3)
	(list.find_child("Bird_%d" % cock_id, true, false).find_child("Pair", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(Game.state.pair_birds("leghorn").size() == 2, "KW1: para ustawiona z kart")
	_check((fp.find_child("Pair", true, false) is Label) and (fp.find_child("Pair", true, false) as Label).text.contains("#%d" % cock_id),
			"KW1: naglowek pokazuje pare")
	var hen_card := list.find_child("Bird_%d" % hen_id, true, false)
	_check(hen_card != null and String(hen_card.get_meta("style", "")) == "pair",
			"15.0.3: ptak w parze ma zielona karte")
	_shot("stado_para.png")
	# 15.3.1 (PR2): zajete miejsce w parze - pytanie o zamiane (Tak / Anuluj).
	var other_hen := Game.state.chickens[1].id
	(list.find_child("Bird_%d" % other_hen, true, false).find_child("Pair", true, false) as Button).pressed.emit()
	await _frames(3)
	var swap_ask := fp.get_node_or_null("PairSwapAsk")
	_check(swap_ask != null and (swap_ask.find_child("Text", true, false) as Label).text.contains("#%d" % hen_id)
			and (swap_ask.find_child("Text", true, false) as Label).text.contains("#%d" % other_hen)
			and Game.state.pair_birds("leghorn")[1].id == hen_id,
			"PR2: zajete miejsce w parze - pytanie o zamiane, para jeszcze bez zmian")
	_shot("stado_para_zamiana.png")
	if swap_ask != null:
		(swap_ask.find_child("Cancel", true, false) as Button).pressed.emit()
		await _frames(3)
	_check(Game.state.pair_birds("leghorn")[1].id == hen_id, "PR2: Anuluj - para bez zmian")
	(list.find_child("Bird_%d" % other_hen, true, false).find_child("Pair", true, false) as Button).pressed.emit()
	await _frames(3)
	swap_ask = fp.get_node_or_null("PairSwapAsk")
	if swap_ask != null:
		(swap_ask.find_child("Yes", true, false) as Button).pressed.emit()
		await _frames(3)
	_check(Game.state.pair_birds("leghorn").size() == 2 and Game.state.pair_birds("leghorn")[1].id == other_hen,
			"PR2: Tak - nowa kura w parze")
	Game.swap_pair(hen_id)
	await _frames(3)
	# Ulubiony: duza zlota gwiazdka i na gorze listy.
	var fav_id := Game.state.chickens[2].id
	(list.find_child("Bird_%d" % fav_id, true, false).find_child("Fav", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(Game.state.chickens[2].fav, "KW1: ulubiony zaznaczony")
	# 15.0.5 (SO1): ulubiony na gorze tylko bez sortowania (odznaczony przycisk).
	var sort_btn := fp.find_child("Sort_strength", true, false) as Button
	sort_btn.pressed.emit()
	await _frames(3)
	_check(list.get_child(0).name == "Bird_%d" % fav_id and list.get_child(0).find_child("FavStar", true, false) != null,
			"SO1: bez sortowania ulubiony na gorze z duza gwiazdka")
	_check(sort_btn.theme_type_variation != &"PrimaryButton", "SO1: drugie dotkniecie odznacza sortowanie")
	_shot("stado_ulubiony.png")
	# 15.3.0 (SO2): gwiazdka obok filtrow - tylko ulubione.
	var fav_filter := fp.find_child("Filter_fav", true, false) as Button
	fav_filter.pressed.emit()
	await _frames(3)
	var only_fav := true
	for card in list.get_children():
		if card.name.begins_with("Bird_") and not Game.state.bird_by_id(int(String(card.name).substr(5))).fav:
			only_fav = false
	_check(fav_filter.theme_type_variation == &"PrimaryButton" and only_fav and list.get_child(0).name == "Bird_%d" % fav_id,
			"SO2: gwiazdka pokazuje tylko ulubione i jest podswietlona")
	_shot("stado_tylko_ulubione.png")
	fav_filter.pressed.emit()
	await _frames(3)
	_check(list.get_child_count() > 1, "SO2: drugie dotkniecie gwiazdki - wszystkie")
	# 15.3.0 (PR1): przeciaganie po liscie przewija ja.
	var sc := fp.find_child("Scroll", true, false) as ScrollContainer
	var mid := sc.get_global_rect().get_center()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = mid
	fp._input(ev)
	var mv := InputEventMouseMotion.new()
	mv.position = mid - Vector2(0, 200)
	fp._input(mv)
	await _frames(3)
	_check(sc.scroll_vertical > 0 and fp._dragged, "PR1: przeciagniecie listy przewija ja (%d)" % sc.scroll_vertical)
	ev.pressed = false
	fp._input(ev)
	sc.scroll_vertical = 0
	fp._dragged = false
	# Sprzedaz konkretnego ptaka: Tak / Anuluj.
	var sell_id := Game.state.chickens[3].id
	(list.find_child("Bird_%d" % sell_id, true, false).find_child("Sell", true, false) as Button).pressed.emit()
	await _frames(3)
	var ask := fp.get_node_or_null("SellAsk")
	_check(ask != null and ask.find_child("Yes", true, false) != null and ask.find_child("Cancel", true, false) != null,
			"KW1: sprzedaz pyta Tak / Anuluj")
	_shot("stado_sprzedaz.png")
	(ask.find_child("Yes", true, false) as Button).pressed.emit()
	await _frames(5)
	_check(Game.state.bird_by_id(sell_id) == null, "KW1: Tak sprzedaje tego ptaka")
	# Nastepna rasa.
	(fp.find_child("NextBreed", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(fp.current_breed() == "rhode", "KW1: strzalka przechodzi do nastepnej rasy")
	(fp.find_child("Close", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(not fp.visible, "KW1: Zamknij chowa Stado")
	# Jajo zaplodnione na wybiegu ma zlota gwiazdke.
	Game.state.eggs_on_ground.append(FarmState.FERT_PREFIX + "leghorn")
	(Game.state.fert_ground.get_or_add("leghorn", []) as Array).append([3, 3, 3])
	Events.resources_changed.emit()
	await _seconds(1.5)
	var star_found := false
	for node in _main.find_children("*", "Area2D", true, false):
		var egg := node as GroundEgg
		if egg != null and egg.breed_id == FarmState.FERT_PREFIX + "leghorn" and egg.get_node_or_null("FertStar") != null:
			star_found = true
	_check(star_found, "KW1: jajo zaplodnione na wybiegu ma gwiazdke")
	_shot("jajo_zaplodnione.png")
	Game.state.eggs_on_ground.clear()
	Game.state.fert_ground.clear()
	Game.state.fert_eggs.clear()
	Game.state.breed_pairs.clear()
	await _test_1504_ui()


## 15.0.0 (wlasciciel 14.12): okienko CO NOWEGO - zamyka sie tylko X-em,
## potem caly tekst w dzienniku.
func _test_news() -> void:
	Game.state.news_seen = ""
	var journal_before := Game.state.journal.size()
	NewsPanel.auto_start = true
	await _seconds(1.5)
	var np := _main.get_node_or_null("Hud/Root/NewsPanel") as NewsPanel
	_check(np != null and np.is_showing(), "CO NOWEGO: okienko wyskakuje po wejsciu do gry")
	if np == null:
		NewsPanel.auto_start = false
		return
	var body := np.find_child("Body", true, false) as Label
	_check(body != null and body.text.contains("KONTA GRACZY"), "CO NOWEGO: tekst o kontach (15.3.6)")
	_shot("co_nowego.png")
	# Dotkniecie obok okienka niczego nie zamyka.
	_tap(Vector2(20, 20))
	await _frames(5)
	_check(np.is_showing(), "CO NOWEGO: dotkniecie obok nie zamyka")
	(np.find_child("X", true, false) as Button).pressed.emit()
	await _frames(5)
	_check(not np.is_showing() and Game.state.news_seen == NewsPanel.news_version(), "CO NOWEGO: X zamyka i zapamietuje")
	var last: Array = Game.state.journal[Game.state.journal.size() - 1]
	_check(Game.state.journal.size() > journal_before and String(last[1]).contains("KONTA GRACZY"),
			"CO NOWEGO: caly tekst w dzienniku")
	await _seconds(1.5)
	_check(not np.is_showing(), "CO NOWEGO: drugi raz sie nie pokazuje")
	NewsPanel.auto_start = false


## 15.0.4: OS1 (zablokowana sprzedaz w Stadzie), RB1 (przerwij rozbudowe),
## SK1 (napis o limicie skupu).
func _test_1504_ui() -> void:
	var fp := _main.get_node_or_null("Hud/Root/FlockPanel") as FlockPanel
	Game.state.ensure_bird_ids()
	var hen: Chicken = null
	for b: Chicken in Game.state.chickens:
		if b.breed_id == "leghorn" and not b.is_rooster:
			hen = b
			break
	if fp != null and hen != null:
		hen.fav = true
		fp.open("leghorn")
		await _frames(5)
		var card := fp.find_child("Bird_%d" % hen.id, true, false)
		var sell := card.find_child("Sell", true, false) as Button
		_check(sell.has_meta("locked") and sell.text.contains("sprzedaży"), "OS1: ulubiony - sprzedaz zablokowana na karcie")
		sell.pressed.emit()
		await _frames(3)
		var msg := fp.get_node_or_null("Message")
		_check(msg != null and (msg.find_child("Text", true, false) as Label).text.contains("usuń gwiazdkę")
				and Game.state.bird_by_id(hen.id) != null, "OS1: dotkniecie mowi, jak odblokowac")
		_shot("os1_zablokowana.png")
		if msg != null:
			msg.queue_free()
		hen.fav = false
		fp.close()
		await _frames(2)
	# RB1: przycisk w panelu budynku w trakcie rozbudowy.
	Game.state.money = 1.0e7
	Game.state.construction.clear()
	Game.upgrade_building("storage")
	Events.building_tapped.emit("storage", null)
	await _frames(8)
	var bp := _main.get_node("Hud/Root/BuildingPanel")
	var cancel := bp.find_child("CancelUpgrade", true, false) as Button
	_check(cancel != null and cancel.visible, "RB1: przycisk Przerwij rozbudowe w panelu")
	if cancel != null:
		var bscroll := bp.find_child("Scroll", true, false) as ScrollContainer
		if bscroll != null:
			bscroll.scroll_vertical = 0
			await _frames(3)
	_shot("rb1_przerwij.png")
	if cancel != null:
		var money_before := Game.state.money
		cancel.pressed.emit()
		await _frames(3)
		var hud_root := _main.get_node("Hud/Root")
		var dialog := hud_root.get_child(hud_root.get_child_count() - 1)
		var yes := dialog.find_child("Yes", true, false) as Button
		_check(yes != null, "RB1: pytanie Tak / Anuluj")
		if yes != null:
			yes.pressed.emit()
			await _frames(3)
		_check(not Game.state.is_building("storage") and Game.state.money > money_before, "RB1: Tak przerywa i zwraca pieniadze")
	# SK1: napis o limicie przy wlaczonym skupie.
	var keep: Dictionary = Czas.switches.duplicate()
	var on := keep.duplicate()
	on["skup_limit"] = true
	Czas.set_switches(on, false)
	Game.state.add_egg("leghorn", 50)
	Events.building_tapped.emit("shop", null)
	await _frames(8)
	var note := bp.find_child("MarketNote", true, false) as Label
	_check(note != null and note.visible and note.text.contains("po pełnej cenie"), "SK1: sklep mowi, ile jeszcze dzis")
	Czas.set_switches(keep, false)
	if bp.has_method("close"):
		bp.call("close")
	await _frames(3)


## 15.1.0 (KW1): baner konkursu, okno konkursu, zgloszenie, medale.
func _test_contest_ui() -> void:
	var now := Time.get_unix_time_from_system()
	Game.state.contest_entry = {}
	Game.state.chickens.clear()
	for i in 2:
		Game.state.chickens.append(Chicken.create("leghorn"))
	Game.state.ensure_bird_ids()
	Game.state.chickens[0].traits = [3, 9, 2]
	Game.state.money = 10000.0
	Game.contests = [{"id": "ksmoke", "kat": "kury", "rasa": "leghorn", "start": now - 60.0,
			"koniec": now + 36000.0, "status": "ogloszony", "wyniki": []}]
	Game.state.contest_seen["ksmoke"] = "ogloszony"
	Events.resources_changed.emit()
	await _frames(5)
	var cp := _main.get_node_or_null("Hud/Root/ContestPanel") as ContestPanel
	_check(cp != null and cp.banner.visible and cp.banner.text.contains("Leghorn"), "KW1: baner konkursu na gorze")
	_shot("konkurs_baner.png")
	if cp == null:
		return
	cp.banner.pressed.emit()
	await _frames(5)
	_check(cp.is_open(), "KW1: baner otwiera okno konkursu")
	var row := cp.find_child("Bird_%d" % Game.state.chickens[0].id, true, false)
	_check(row != null and cp.find_child("List", true, false).get_child(0) == row, "KW1: najladniejsza kura na gorze listy")
	_shot("konkurs_okno.png")
	var bird_id := Game.state.chickens[0].id
	(row.find_child("Enter", true, false) as Button).pressed.emit()
	await _frames(3)
	var hud_root := _main.get_node("Hud/Root")
	var dialog := hud_root.get_child(hud_root.get_child_count() - 1)
	var yes := dialog.find_child("Yes", true, false) as Button
	_check(yes != null, "KW1: zgloszenie pyta Tak / Anuluj")
	if yes != null:
		yes.pressed.emit()
		await _frames(5)
	_check(Game.state.bird_by_id(bird_id) == null and String(Game.state.contest_entry.get("c", "")) == "ksmoke",
			"KW1: ptak zgloszony i wyjechal")
	_shot("konkurs_zgloszony.png")
	(cp.find_child("Close", true, false) as Button).pressed.emit()
	await _frames(3)
	# Wyniki - medal w Osiagnieciach.
	Game.contests[0]["status"] = "rozstrzygniety"
	Game.contests[0]["wyniki"] = [{"p": Cloud.player_id, "f": "Test", "id": bird_id, "u": 9, "m": 1}]
	Game.process_contests()
	await _frames(5)
	var alert := hud_root.get_node_or_null("AlertPanel") as Control
	if alert != null and alert.visible:
		_shot("konkurs_wyniki.png")
		for i in 3:
			var ok_btn := _find_button(alert)
			if alert.visible and ok_btn != null:
				ok_btn.emit_signal("pressed")
				await _frames(5)
	await _frames(5)
	_check(Game.state.medals.size() == 1 and Game.state.bird_by_id(bird_id) != null, "KW1: zloty medal, ptak wrocil")
	var ach := hud_root.get_node("AchievementsPanel")
	ach.call("open")
	await _frames(5)
	(ach.find_child("TabMedals", true, false) as Button).pressed.emit()
	await _frames(5)
	_check(ach.find_child("Medal_0", true, false) != null, "KW1: zakladka Medale w Osiagnieciach")
	_shot("osiagniecia_medale.png")
	# 15.3.0 (wlasciciel 22.12): ranking medali innych ferm w liscie ferm.
	if ach.get("_listing"):
		ach.call("_on_farms_button")
	ach.call("_on_farms_button")
	await _frames(2)
	ach.call("_on_farms_listed", [
		{"player_id": "222222", "name": "Kurza Wolka", "updated_at": 1, "unlocked": [], "clock": 0, "medals": [2, 1, 0]},
		{"player_id": "333333", "name": "Bez Medali", "updated_at": 3, "unlocked": [], "clock": 0, "medals": [0, 0, 0]},
		{"player_id": "444444", "name": "Brazowa", "updated_at": 2, "unlocked": [], "clock": 0, "medals": [0, 0, 3]},
	], true)
	await _frames(3)
	var r1 := ach.find_child("Rank_222222", true, false) as Button
	var r2 := ach.find_child("Rank_444444", true, false) as Button
	_check(r1 != null and r2 != null and ach.find_child("Rank_333333", true, false) == null
			and r1.text.begins_with("1.") and r1.text.contains("Kurza Wolka") and not r1.text.contains("222222"),
			"MEDALE: ranking innych ferm - najpierw zlote, bez kodow, bez ferm bez medali")
	var ff := ach.find_child("Farm_222222", true, false) as Button
	_check(ff != null and ff.text.contains("medale 2/1/0"), "MEDALE: liczba medali przy fermie na liscie")
	var f3 := ach.find_child("Farm_333333", true, false) as Control
	var f4 := ach.find_child("Farm_444444", true, false) as Control
	_check(not (ach.find_child("Tabs", true, false) as Control).visible and f3 != null and f4 != null and ff != null
			and f3.get_index() < f4.get_index() and f4.get_index() < ff.get_index(),
			"OS3: lista ferm bez zakladek, inne fermy - ostatnio aktywne na gorze")
	_shot("osiagniecia_ranking_medali.png")
	ach.call("_on_farms_button")
	await _frames(3)
	ach.call("close_panel")
	Game.contests = []
	Game.state.medals.clear()
	Events.resources_changed.emit()
	await _frames(3)


## 15.3.0: NF2 wymuszona nazwa fermy, ZG1 zgloszenie, IN1 linia kurnika.
func _test_1530_ui() -> void:
	var opts := _main.get_node_or_null("Hud/Root/OptionsPanel") as OptionsPanel
	var keep_name := Game.state.farm_name
	Game.state.farm_name = ""
	OptionsPanel.auto_name = true
	await _frames(70)
	var sheet := opts.find_child("RenameSheet", true, false) as Control
	_check(sheet != null and sheet.visible and not (sheet.find_child("Cancel", true, false) as Button).visible,
			"NF2: ferma bez nazwy - okienko Nazwij swoja ferme bez Anuluj")
	_shot("nazwij_ferme.png")
	opts.close()
	await _frames(3)
	_check(sheet.visible, "NF2: okienka nie da sie zamknac bez nazwy")
	opts.confirm_rename()
	await _frames(3)
	_check(sheet.visible and Game.state.farm_name.is_empty(), "NF2: pusta nazwa odrzucona")
	(opts.find_child("NameEdit", true, false) as LineEdit).text = "Testowa Zagroda"
	opts.confirm_rename()
	await _frames(5)
	_check(not sheet.visible and Game.state.farm_name == "Testowa Zagroda", "NF2: po nadaniu nazwy okienko znika")
	OptionsPanel.auto_name = false
	Game.state.farm_name = keep_name
	# ZG1: okienko zgloszenia.
	var hud := _main.get_node("Hud")
	hud._ask_report()
	await _frames(3)
	var ask := hud.find_child("ReportAsk", true, false) as Control
	_check(ask != null and ask.find_child("ReportEdit", true, false) != null and ask.find_child("Send", true, false) != null
			and ask.find_child("Cancel", true, false) != null, "ZG1: okienko zgloszenia - pole, Wyslij, Anuluj")
	if ask != null:
		(ask.find_child("ReportEdit", true, false) as TextEdit).text = "Przyklad zgloszenia z testu."
		await _frames(2)
		_shot("zgloszenie.png")
		(ask.find_child("Cancel", true, false) as Button).pressed.emit()
		await _frames(3)
	# ZM1: zakladka Zamowienia w sklepie.
	var b1 := Chicken.create("leghorn")
	b1.traits = [1, 4, 1]
	var b2 := Chicken.create("leghorn")
	b2.traits = [2, 3, 1]
	Game.state.chickens.append(b1)
	Game.state.chickens.append(b2)
	Game.state.ensure_bird_ids()
	Game.state.order = {"day": Daylight.polish_day(GameClock.now()), "at": GameClock.now() - 600.0, "status": "open",
			"breed": "leghorn", "rooster": false, "n": 2, "trait": 1, "min": 3, "price": 30.0}
	var shop: Node2D = _main.get_node("Farm/Objects/Shop")
	await _tap(_canvas_point(shop, Vector2(0, -120)))
	await _frames(30)
	var panel := _main.get_node("Hud/Root/BuildingPanel")
	var tabb := panel.find_child("TabButton_orders", true, false) as Button
	_check(tabb != null, "ZM1: sklep ma zakladke Zamowienia")
	if tabb != null:
		tabb.pressed.emit()
		await _frames(5)
		var go := panel.find_child("OrderGo", true, false) as Button
		_check(go != null and go.visible and not go.disabled, "ZM1: Zrealizuj aktywny przy pasujacych ptakach")
		_shot("zamowienie.png")
		var money0 := Game.state.money
		go.pressed.emit()
		await _frames(5)
		_check(String(Game.state.order["status"]) == "done" and Game.state.money > money0, "ZM1: Zrealizuj z panelu sklepu")
		(panel.find_child("TabButton_hens", true, false) as Button).pressed.emit()
	panel.close()
	await _frames(20)


## 15.3.0 (KR3): wyleg tylko z pary - testy inkubatora ustawiaja pare.
func _ensure_pair(breed_id: String) -> void:
	if Game.state.pair_birds(breed_id).size() == 2:
		return
	var cock: Chicken = null
	var hen: Chicken = null
	for b: Chicken in Game.state.chickens:
		if b.breed_id != breed_id:
			continue
		if b.is_rooster and cock == null:
			cock = b
		elif not b.is_rooster and hen == null:
			hen = b
	if cock == null:
		cock = Chicken.create(breed_id)
		cock.is_rooster = true
		Game.state.chickens.append(cock)
	if hen == null:
		hen = Chicken.create(breed_id)
		Game.state.chickens.append(hen)
	Game.state.ensure_bird_ids()
	Game.state.breed_pairs[breed_id] = [cock.id, hen.id]


## BZ1 (pilot kont): okno konta - logowanie, przelaczenie na zakladanie,
## bez kont okno sie nie pokazuje samo.
func _test_konto_panel() -> void:
	_check(not KontoPanel.must_show(), "BZ1: bez trybu testowego okno konta sie nie pokazuje")
	Konta.log_out()
	Konta.set_test_mode(true)
	var was_enabled: Variant = Cloud._config.get("enabled", false)
	Cloud._config["enabled"] = true
	_check(KontoPanel.must_show(), "BZ1: w trybie testowym bez logowania okno konta jest wymuszone")
	var root: Control = _main.get_node("Hud/Root")
	KontoPanel.open(root)
	await _frames(10)
	var panel: Control = KontoPanel.instance
	_check(panel != null and panel.get_parent() is CanvasLayer and panel.theme != null,
			"15.3.9: okno konta na wlasnej warstwie, z motywem gry")
	_shot("konto_logowanie.png")
	_check(panel != null and panel.find_child("Login", true, false) != null
			and panel.find_child("Password", true, false) != null
			and panel.find_child("Password2", true, false) == null
			and panel.find_child("Remember", true, false) != null
			and panel.find_child("Skip", true, false) != null, "BZ1: okno logowania z „Graj bez konta” i „Zapamietaj” (15.3.9)")
	# 15.3.9: ferma przypisana do cudzego konta - okna nie da sie zamknac.
	Game.farm_locked = true
	panel._build()
	await _frames(3)
	_check(panel.find_child("Skip", true, false) == null and panel.find_child("Close", true, false) == null,
			"15.3.9: zablokowana ferma - bez X i bez „Graj bez konta”")
	Game.farm_locked = false
	panel._build()
	await _frames(3)
	(panel.find_child("Switch", true, false) as Button).pressed.emit()
	await _frames(10)
	_check(panel.find_child("Password2", true, false) != null, "BZ1: zakladanie konta - powtorz haslo")
	_shot("konto_rejestracja.png")
	(panel.find_child("Password", true, false) as LineEdit).text = "Abc"
	(panel.find_child("Password2", true, false) as LineEdit).text = "Abd"
	(panel.find_child("Go", true, false) as Button).pressed.emit()
	await _frames(5)
	_check((panel.find_child("Status", true, false) as Label).text == tr("KONTO_PASS_MISMATCH"), "BZ1: rozne hasla")
	(panel as KontoPanel).close()
	Konta.set_test_mode(false)
	Cloud._config["enabled"] = was_enabled
	await _frames(5)

