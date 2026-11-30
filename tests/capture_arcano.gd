extends SceneTree


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	root.size = Vector2i(1280, 720)
	AudioServer.set_bus_mute(0, true)
	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		push_error("CAPTURE_FAIL: main.tscn nao carregou")
		quit(1)
		return
	var main := scene.instantiate()
	root.add_child(main)
	for _frame in range(24): await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var menu_error := root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://evidencias/coroa_menu_arcano.png"))
	if menu_error != OK:
		push_error("CAPTURE_MENU_FAIL: %d" % menu_error)
		quit(1)
		return
	main._start_game()
	for _frame in range(12): await process_frame
	var game: Node = main.game
	game._select_slot(4)
	game._on_build_requested("archer")
	game._select_slot(6)
	game._on_build_requested("bombard")
	game.start_wave()
	for _step in range(130):
		game._process(0.04)
	for _frame in range(45): await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://evidencias/coroa_sob_cerco_arcano.png")
	var error := image.save_png(path)
	if error != OK:
		push_error("CAPTURE_FAIL: %d" % error)
		quit(1)
		return
	var snapshot: Dictionary = game.presentation.validation_snapshot()
	print("CAPTURE_OK ", path, " ", snapshot)
	main.queue_free()
	for _frame in range(5): await process_frame
	quit(0)
