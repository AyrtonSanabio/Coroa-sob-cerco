extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	if packed == null:
		_fail("main.tscn nao carregou")
		return
	var main := packed.instantiate()
	root.add_child(main)
	for _frame in range(6): await process_frame
	if main.audio.approved_streams.size() != 15:
		_fail("audios aprovados incompletos: %d" % main.audio.approved_streams.size())
		return
	main._start_game()
	for _frame in range(12): await process_frame
	var game: Node = main.game
	var snapshot: Dictionary = game.presentation.validation_snapshot()
	if int(snapshot.get("available_models", 0)) != 9:
		_fail("modelos aprovados incompletos: %s" % snapshot)
		return
	if int(snapshot.get("available_vfx", 0)) != 7:
		_fail("VFX aprovados incompletos: %s" % snapshot)
		return
	if int(snapshot.get("loaded_models", 0)) < 7 or int(snapshot.get("visuals", 0)) < 10:
		_fail("camada 3D nao foi instanciada: %s" % snapshot)
		return
	for path in [
		"res://assets/textures/surfaces/forest_floor.jpg",
		"res://assets/textures/surfaces/stone_wall_02.jpg",
		"res://assets/textures/surfaces/wood_floor.jpg",
	]:
		if not ResourceLoader.exists(path):
			_fail("textura ausente: " + path)
			return
	print("ARCANO_ASSETS_OK ", snapshot, " audio=", main.audio.approved_streams.size())
	main.queue_free()
	for _frame in range(5): await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error("ARCANO_ASSETS_FAIL: " + message)
	quit(1)
