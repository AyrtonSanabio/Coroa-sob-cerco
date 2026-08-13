extends Node

const GameScript = preload("res://scripts/game.gd")
const BackdropScript = preload("res://scripts/menu_backdrop.gd")
const AudioManagerScript = preload("res://scripts/audio_manager.gd")

const SAVE_PATH := "user://progress.json"

var profile := {
	"version": 1,
	"max_wave": 0,
	"renown": 0,
	"runs": 0,
	"campaign_wins": 0,
	"max_threat": 0,
	"speed_2": false,
	"speed_4": false,
	"audio_muted": false,
}
var menu_nodes: Array[Node] = []
var game: Node
var audio: Node
var selected_class := "guardian"
var selected_start_wave := 1
var selected_package := "balanced"
var selected_threat := 0
var quitting := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_load_profile()
	audio = AudioManagerScript.new()
	add_child(audio)
	audio.setup(bool(profile.get("audio_muted", false)))
	_show_menu()
	_run_capture_if_requested()

func _show_menu() -> void:
	_clear_current_view()
	if is_instance_valid(audio):
		audio.set_mode("menu")
	var backdrop := BackdropScript.new()
	add_child(backdrop)
	menu_nodes.append(backdrop)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	menu_nodes.append(root)
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman"])
	theme.default_font = font
	theme.default_font_size = 17
	root.theme = theme

	var eyebrow := _label("UM TOWER DEFENSE ROGUELITE MEDIEVAL", 16, Color("#c8ad75"))
	eyebrow.position = Vector2(72, 78)
	eyebrow.size = Vector2(620, 30)
	root.add_child(eyebrow)
	var title := _label("COROA\nSOB CERCO", 64, Color("#ead9ae"))
	title.position = Vector2(66, 108)
	title.size = Vector2(590, 160)
	root.add_child(title)
	var rule := ColorRect.new()
	rule.position = Vector2(72, 282)
	rule.size = Vector2(440, 3)
	rule.color = Color("#a64042")
	root.add_child(rule)
	var premise := _label("Quatro estradas levam ao trono.\nTorres compram tempo. Seu defensor ocupa a brecha.\nUm unico golpe no rei encerra a tentativa.", 20, Color("#cfc6af"))
	premise.position = Vector2(72, 310)
	premise.size = Vector2(590, 110)
	premise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(premise)

	var class_title := _label("ESCOLHA DO DEFENSOR", 15, Color("#c8ad75"))
	class_title.position = Vector2(72, 447)
	class_title.size = Vector2(620, 24)
	root.add_child(class_title)
	var cards := HBoxContainer.new()
	cards.position = Vector2(72, 480)
	cards.size = Vector2(660, 112)
	cards.add_theme_constant_override("separation", 14)
	root.add_child(cards)
	cards.add_child(_class_card("GUARDIAO", "Controle e impacto", "guardian"))
	cards.add_child(_class_card("ARTIFICE", "Torres e armadilhas", "artificer"))
	cards.add_child(_class_card("FEITICEIRO", "Lentidao e maldicoes", "mage"))

	var start := _button("DEFENDER O TRONO")
	start.position = Vector2(72, 620)
	start.size = Vector2(310, 58)
	start.pressed.connect(_start_game)
	root.add_child(start)
	var quit := _button("SAIR", true)
	quit.position = Vector2(400, 620)
	quit.size = Vector2(140, 58)
	quit.pressed.connect(_graceful_quit)
	root.add_child(quit)

	var run_panel := PanelContainer.new()
	run_panel.position = Vector2(770, 72)
	run_panel.size = Vector2(430, 330)
	run_panel.add_theme_stylebox_override("panel", _style(Color(0.07, 0.08, 0.07, 0.92), Color("#776546"), 2, 10))
	root.add_child(run_panel)
	var run_box := VBoxContainer.new()
	run_box.add_theme_constant_override("separation", 9)
	run_panel.add_child(run_box)
	run_box.add_child(_label("PREPARAR TENTATIVA", 18, Color("#e4ca8d")))
	run_box.add_child(_label("Ponto de partida", 13, Color("#a99d85")))
	var checkpoint_box := HBoxContainer.new()
	run_box.add_child(checkpoint_box)
	for wave_value in [1, 6, 11, 16]:
		var wave_id: int = int(wave_value)
		var unlocked: bool = wave_id == 1 or int(profile.max_wave) >= wave_id - 1
		checkpoint_box.add_child(_choice_button("Onda %d" % wave_id, selected_start_wave == wave_id, not unlocked, _select_checkpoint.bind(wave_id)))
	run_box.add_child(_label("Pacote de retomada (90% do poder esperado)", 13, Color("#a99d85")))
	var package_box := HBoxContainer.new()
	run_box.add_child(package_box)
	for package_value in [["balanced", "Equilibrado"], ["siege", "Cerco"], ["arcane", "Arcano"]]:
		var package_id: String = str(package_value[0])
		var package_label: String = str(package_value[1])
		package_box.add_child(_choice_button(package_label, selected_package == package_id, selected_start_wave == 1, _select_package.bind(package_id)))
	run_box.add_child(_label("Nivel de ameaca  |  +25% Renome por nivel", 13, Color("#a99d85")))
	var threat_box := HBoxContainer.new()
	run_box.add_child(threat_box)
	for threat_value in range(0, 6):
		var threat_id: int = int(threat_value)
		var threat_unlocked: bool = threat_id <= int(profile.max_threat)
		threat_box.add_child(_choice_button(str(threat_id), selected_threat == threat_id, not threat_unlocked, _select_threat.bind(threat_id)))

	var record_panel := PanelContainer.new()
	record_panel.position = Vector2(920, 475)
	record_panel.size = Vector2(280, 150)
	record_panel.add_theme_stylebox_override("panel", _style(Color(0.07, 0.08, 0.07, 0.88), Color("#776546"), 2, 10))
	root.add_child(record_panel)
	var record := _label("REGISTRO DA COROA\n\nMaior onda: %d\nRenome: %d\nVitorias: %d\nAmeaca maxima: %d\nVelocidades: 1x%s%s" % [
		int(profile.max_wave), int(profile.renown), int(profile.campaign_wins),
		int(profile.max_threat),
		" / 2x" if bool(profile.speed_2) else "", " / 4x" if bool(profile.speed_4) else "",
	], 15, Color("#d5c7aa"))
	record_panel.add_child(record)

	var slice_notice := _label("CAMPANHA  |  20 ONDAS  |  QUATRO INVASOES  |  M: SOM", 13, Color("#8f8877"))
	slice_notice.position = Vector2(735, 666)
	slice_notice.size = Vector2(475, 24)
	slice_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(slice_notice)

func _start_game() -> void:
	_clear_current_view()
	if is_instance_valid(audio):
		audio.set_mode("game")
	game = GameScript.new()
	game.audio = audio
	game.configure(profile, selected_class, selected_start_wave, selected_package, selected_threat)
	add_child(game)
	game.restart_requested.connect(_start_game)
	game.menu_requested.connect(_show_menu)
	game.progress_changed.connect(_on_progress_changed)

func _select_checkpoint(wave: int) -> void:
	selected_start_wave = wave
	_show_menu()

func _select_package(package_id: String) -> void:
	selected_package = package_id
	_show_menu()

func _select_threat(threat: int) -> void:
	selected_threat = threat
	_show_menu()

func _on_progress_changed(changes: Dictionary) -> void:
	profile.max_wave = maxi(int(profile.max_wave), int(changes.get("max_wave", 0)))
	profile.renown = int(profile.renown) + int(changes.get("renown_add", 0))
	profile.runs = int(profile.runs) + int(changes.get("runs_add", 0))
	profile.campaign_wins = int(profile.campaign_wins) + int(changes.get("campaign_wins_add", 0))
	profile.max_threat = maxi(int(profile.max_threat), int(changes.get("threat_unlock", 0)))
	if bool(changes.get("speed_2", false)): profile.speed_2 = true
	if bool(changes.get("speed_4", false)): profile.speed_4 = true
	_save_profile()

func _load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for key in profile:
			if parsed.has(key): profile[key] = parsed[key]

func _save_profile() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(profile, "  "))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_audio") and is_instance_valid(audio):
		profile.audio_muted = audio.toggle_mute()
		_save_profile()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_graceful_quit()

func _graceful_quit() -> void:
	if quitting:
		return
	quitting = true
	if is_instance_valid(audio):
		audio.shutdown()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()

func _clear_current_view() -> void:
	if is_instance_valid(game):
		remove_child(game)
		game.queue_free()
		game = null
	for node in menu_nodes:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	menu_nodes.clear()

func _run_capture_if_requested() -> void:
	var args := OS.get_cmdline_user_args()
	if "--audio-smoke" in args:
		await get_tree().process_frame
		for event_name in ["ui", "build", "wave", "arrow", "bomb", "storm", "frost", "dragon", "victory"]:
			audio.play(event_name)
			await get_tree().process_frame
		print("AUDIO_SMOKE_OK sounds=", audio.sounds.size(), " players=", audio.players.size(), " music=", audio.music_player.stream != null)
		audio.shutdown()
		await get_tree().create_timer(0.12).timeout
		_clear_current_view()
		audio.queue_free()
		audio = null
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().call_deferred("quit")
	elif "--startup-smoke" in args:
		for _frame in 120:
			await get_tree().process_frame
		print("STARTUP_SMOKE_OK audio=", is_instance_valid(audio), " menu_nodes=", menu_nodes.size())
		await _graceful_quit()
	elif "--capture-menu" in args:
		await get_tree().process_frame
		await get_tree().process_frame
		_capture_view("user://coroa_menu.png")
		get_tree().quit()
	elif "--capture-game" in args:
		_start_game()
		await get_tree().process_frame
		game._select_slot(4)
		game._on_build_requested("archer")
		game._select_slot(6)
		game._on_build_requested("bombard")
		await get_tree().process_frame
		_capture_view("user://coroa_jogo.png")
		get_tree().quit()
	elif "--capture-combat" in args:
		_start_game()
		await get_tree().process_frame
		game._select_slot(4)
		game._on_build_requested("archer")
		game._select_slot(6)
		game._on_build_requested("bombard")
		game.start_wave()
		for _step in 90:
			game._process(0.04)
		await get_tree().process_frame
		_capture_view("user://coroa_combate.png")
		get_tree().quit()
	elif "--capture-draft" in args:
		_start_game()
		await get_tree().process_frame
		game.rng.seed = 20260810
		game._open_draft()
		await get_tree().process_frame
		_capture_view("user://coroa_draft.png")
		get_tree().quit()

func _capture_view(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		push_warning("Captura indisponivel no driver headless.")
		return
	var texture := get_viewport().get_texture()
	if texture == null:
		push_warning("Captura indisponivel no driver de renderizacao atual.")
		return
	var image := texture.get_image()
	if image == null:
		push_warning("Captura indisponivel no driver de renderizacao atual.")
		return
	var error := image.save_png(path)
	print("CAPTURE_PATH=", path, " ERROR=", error)

func _class_card(title: String, description: String, class_id: String) -> Button:
	var button := Button.new()
	button.text = "%s\n%s" % [title, description]
	button.custom_minimum_size = Vector2(205, 105)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 15)
	var selected := selected_class == class_id
	button.add_theme_stylebox_override("normal", _style(Color("#302c23") if selected else Color("#191c19"), Color("#d4ae61") if selected else Color("#596057"), 3 if selected else 1, 8))
	button.add_theme_stylebox_override("hover", _style(Color("#403727"), Color("#d4ae61"), 2, 8))
	_connect_button_audio(button)
	button.pressed.connect(func() -> void:
		selected_class = class_id
		_show_menu()
	)
	return button

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, subdued: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("#f0e4c8"))
	button.add_theme_stylebox_override("normal", _style(Color("#2b2b25") if subdued else Color("#7f3438"), Color("#7b6a4d") if subdued else Color("#d0aa5c"), 2, 8))
	button.add_theme_stylebox_override("hover", _style(Color("#453b2d") if subdued else Color("#9d4144"), Color("#dfbc6f"), 2, 8))
	button.add_theme_stylebox_override("pressed", _style(Color("#211f1b"), Color("#ead084"), 2, 8))
	_connect_button_audio(button)
	return button

func _choice_button(text: String, selected: bool, disabled: bool, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.toggle_mode = true
	button.button_pressed = selected
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 36
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_stylebox_override("normal", _style(Color("#24251f"), Color("#55594f"), 1, 5))
	button.add_theme_stylebox_override("hover", _style(Color("#403727"), Color("#d4ae61"), 2, 5))
	button.add_theme_stylebox_override("pressed", _style(Color("#67473b"), Color("#e0b750"), 2, 5))
	button.add_theme_stylebox_override("disabled", _style(Color("#171917"), Color("#383b36"), 1, 5))
	_connect_button_audio(button)
	button.pressed.connect(callback)
	return button

func _connect_button_audio(button: Button) -> void:
	button.mouse_entered.connect(func() -> void:
		if is_instance_valid(audio): audio.play("ui", 0.65)
	)
	button.pressed.connect(func() -> void:
		if is_instance_valid(audio): audio.play("ui")
	)

func _style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
