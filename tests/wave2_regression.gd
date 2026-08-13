extends SceneTree

const GameScript = preload("res://scripts/game.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

var failures: Array[String] = []
var scenarios := [
	[[4, "archer"]],
	[[4, "bombard"]],
	[[4, "storm"]],
	[[4, "solar"]],
	[[4, "archer"], [6, "bombard"]],
	[[4, "archer"], [5, "archer"]],
	[[4, "crypt"]],
	[[4, "frost"]],
	[[4, "dragon_roost"]],
	[[4, "archer"], [5, "banner"]],
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _test_ui_callbacks()
	await _test_watchdog_recovery()
	await _test_elapsed_clock_no_defeat()
	await _test_freed_enemy_cleanup()
	await _test_boss_resolve()
	for scenario_index in scenarios.size():
		for card_index in range(4):
			await _run_scenario(scenario_index, card_index)
	if failures.is_empty():
		print("WAVE2_REGRESSION_OK scenarios=", scenarios.size() * 4)
		quit(0)
	else:
		for failure in failures:
			push_error("WAVE2_REGRESSION_FAILURE: " + failure)
		quit(1)

func _test_ui_callbacks() -> void:
	var game := _new_game()
	await process_frame
	game._select_slot(4)
	var build_buttons: Array[Button] = []
	for child in game.hud.selection_box.get_children():
		if child is Button:
			build_buttons.append(child)
	if build_buttons.size() != 8:
		failures.append("Painel deveria expor oito botoes de torre")
	else:
		build_buttons[0].pressed.emit()
		if game.towers.size() != 1 or game.towers[0].tower_type != "archer":
			failures.append("Primeiro botao da interface nao construiu Arqueiros")
	game.queue_free()
	await process_frame

func _test_watchdog_recovery() -> void:
	var game := _new_game()
	await process_frame
	var orphan := ProjectileScript.new()
	game.add_child(orphan)
	orphan.game = game
	orphan.projectile_kind = "bomb"
	orphan.target_position = Vector2(400, 300)
	game.projectiles.append(orphan)
	game.state = "combat"
	game.spawn_schedule.clear()
	game.spawn_index = 0
	for _sample in 8:
		game._step_combat_watchdog(1.0)
	if game.watchdog_recoveries != 1 or game.state != "draft" or not game.projectiles.is_empty():
		failures.append("Watchdog nao recuperou um projetil orfao: " + _snapshot(game))
	game.queue_free()
	await process_frame

func _test_elapsed_clock_no_defeat() -> void:
	var game := _new_game()
	await process_frame
	game.start_wave()
	game.wave_elapsed = 500.0
	game._step_combat(0.02)
	if game.state == "defeat" or game.run_finished or game.wave_elapsed < 500.0:
		failures.append("Relogio decorrido nao pode causar derrota")
	game.queue_free()
	await process_frame

func _test_freed_enemy_cleanup() -> void:
	var game := _new_game()
	await process_frame
	var stale_enemy := EnemyScript.new()
	game.add_child(stale_enemy)
	game.enemies.append(stale_enemy)
	stale_enemy.dead = true
	stale_enemy.queue_free()
	await process_frame
	game.state = "combat"
	game.spawn_schedule.clear()
	game.spawn_index = 0
	game._step_combat(0.04)
	if not game.enemies.is_empty() or game.state != "draft":
		failures.append("Inimigo liberado deveria ser removido e concluir a onda: " + _snapshot(game))
	game.queue_free()
	await process_frame

func _test_boss_resolve() -> void:
	var game := _new_game()
	await process_frame
	var boss := EnemyScript.new()
	game.add_child(boss)
	boss.setup(game, "commander", game.routes[0], game.hero, 1.0, 1.0, 0)
	for _hit in 8:
		boss.apply_stun(1.15)
	if boss.resolve_immunity_remaining <= 0.0 or boss.stun_remaining > 0.0:
		failures.append("Atordoamentos repetidos deveriam ativar Determinacao do chefe")
	boss.step(4.1)
	boss.apply_stun(1.0)
	if boss.stun_remaining <= 0.0:
		failures.append("Chefe deve voltar a aceitar controle reduzido apos a imunidade")
	boss.queue_free()
	game.queue_free()
	await process_frame

func _run_scenario(scenario_index: int, card_index: int) -> void:
	var game := _new_game()
	await process_frame
	game.rng.seed = 9000 + scenario_index
	for build in scenarios[scenario_index]:
		game.selected_slot = int(build[0])
		game._on_build_requested(str(build[1]))
	_position_hero(game)
	game.start_wave()
	_step_until_wave_ends(game)
	if game.state != "draft":
		if game.state != "defeat":
			failures.append("Cenario %d ficou preso na onda 1: %s" % [scenario_index, _snapshot(game)])
		game.queue_free()
		await process_frame
		return
	var buttons: Array[Button] = []
	for panel in game.hud.draft_cards_box.get_children():
		for child in panel.get_child(0).get_children():
			if child is Button and str(child.get_meta("card_action", "")) == "choose":
				buttons.append(child)
	if buttons.size() != 4:
		failures.append("Draft deveria expor quatro escolhas no cenario %d" % scenario_index)
	else:
		buttons[card_index].pressed.emit()
		_complete_choice_flow(game)
	if game.current_wave != 2 or game.state != "prep":
		failures.append("Botao %d nao avancou corretamente: %s" % [card_index, _snapshot(game)])
		game.queue_free()
		await process_frame
		return
	_position_hero(game)
	game.start_wave()
	_step_until_wave_ends(game)
	if game.state not in ["draft", "defeat"]:
		failures.append("Cenario %d/carta %d ficou preso na onda 2: %s" % [scenario_index, card_index, _snapshot(game)])
	game.queue_free()
	await process_frame

func _new_game() -> Node:
	var game := GameScript.new()
	game.configure({"speed_2": false, "speed_4": false, "max_wave": 0, "renown": 0, "runs": 0})
	root.add_child(game)
	return game

func _position_hero(game: Node) -> void:
	game.hero.global_position = Vector2(610, 235)
	game.hero.destination = game.hero.global_position

func _step_until_wave_ends(game: Node) -> void:
	for _tick in 5000:
		if game.state != "combat":
			return
		game._process(0.04)

func _snapshot(game: Node) -> String:
	return "state=%s wave=%d spawn=%d/%d enemies=%d projectiles=%d effects=%d" % [
		game.state, game.current_wave, game.spawn_index, game.spawn_schedule.size(),
		game.enemies.size(), game.projectiles.size(), game.effects.size(),
	]

func _complete_choice_flow(game: Node) -> void:
	for _step in 4:
		if game.state == "auction":
			game._on_auction_skip_requested()
		elif game.state == "evolution":
			game._on_evolution_selected(0)
		elif game.state == "relic":
			game._on_relic_selected(0)
		else:
			return
