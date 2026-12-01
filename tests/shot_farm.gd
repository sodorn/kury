extends Node
## Pomocniczy zrzut samej fermy (krzaki, drzewa) - bez testow.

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
	for i in 10:
		await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(OS.get_user_data_dir() + "/krzaki.png")
	get_tree().quit()
