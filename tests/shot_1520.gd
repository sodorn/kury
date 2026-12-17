extends Node
## 15.2.0: zrzuty - banner admina + Zuk Paruvex na wybiegu. Bez testow.

func _ready() -> void:
	Daylight.force = 0
	Tutorial.auto_start = false
	if not Cloud.is_test_server():
		Cloud.use_test_server()
	_run.call_deferred()


func _run() -> void:
	SaveGame.clear()
	Game.new_game()
	Game.state.intro_seen = true
	Game.is_new_player = false
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child(main)
	for i in 40:
		await get_tree().process_frame
	var start := main.find_child("StartPanel", true, false)
	if start != null:
		start.hide()
	for n: Node in get_tree().root.find_children("NewsPanel", "", true, false):
		(n as CanvasItem).hide()
	Game.state.corpses.append(Corpse.create("leghorn", Vector2(500, 1400), "fox"))
	Czas.banner_text = "Dziś o 20:00 prace techniczne"
	Events.resources_changed.emit()
	Events.paruvex_arrived.emit()
	for i in 400:
		await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(OS.get_user_data_dir() + "/shot_1520.png")
	get_tree().quit()
