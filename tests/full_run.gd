extends SceneTree

const Rules = preload("res://scripts/game_rules.gd")
const GameScript = preload("res://scripts/game.gd")

var failures: Array[String] = []
var longest_wave := 0.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := GameScript.new()
	game.configure({"speed_2": true, "speed_4": false, "max_wave": 0, "renown": 0, "runs": 0})
	root.add_child(game)
	await process_frame
	game.rng.seed = 20260809
	_build(game, 4, "archer")
	_build(game, 6, "bombard")
	for expected_wave in range(1, 21):
		_spend_for_defense(game)
		_position_hero(game)
		game.start_wave()
		for _tick in 4000:
			if game.state != "combat":
				break
			game._step_combat(0.04)
		longest_wave = maxf(longest_wave, game.wave_elapsed)
		if game.state == "defeat":
			failures.append("Estrategia basica foi derrotada na onda %d por %s na rota %d; ouro=%d torres=%s" % [expected_wave, game.defeat_enemy, game.defeat_route, game.gold, _tower_summary(game)])
			break
		if expected_wave < 20:
			if game.state != "draft":
				failures.append("Onda %d nao terminou no draft" % expected_wave)
				break
			_pick_combat_card(game)
			if game.current_wave != expected_wave + 1:
				failures.append("Draft nao avancou para a onda seguinte")
				break
	if game.state != "victory":
		failures.append("Estrategia basica nao derrotou o comandante")
	if game.kills < 450:
		failures.append("Contagem de abates da campanha parece incompleta: %d" % game.kills)
	if failures.is_empty():
		print("FULL_RUN_OK waves=20 kills=", game.kills, " gold=", game.gold, " towers=", game.towers.size(), " longest_wave=", snappedf(longest_wave, 0.01), "s")
		quit(0)
	else:
		for failure in failures:
			push_error("FULL_RUN_FAILURE: " + failure)
		quit(1)

func _spend_for_defense(game: Node) -> void:
	var build_order := [
		[5, "storm", 2], [0, "archer", 3],
		[7, "storm", 6], [8, "bombard", 6], [1, "solar", 8], [9, "archer", 9],
		[10, "solar", 11], [11, "bombard", 11], [2, "storm", 12], [12, "archer", 13], [3, "bombard", 14],
		[13, "storm", 16], [14, "solar", 16], [15, "bombard", 18],
	]
	for item in build_order:
		var slot_index: int = item[0]
		var tower_type: String = item[1]
		var required_wave: int = item[2]
		if game.current_wave >= required_wave and not bool(game.slots[slot_index].occupied) and game.gold >= int(Rules.TOWERS[tower_type].cost):
			_build(game, slot_index, tower_type)
	for _purchase in 24:
		var best_tower: Node
		var best_cost := 999999
		for tower in game.towers:
			if tower.level >= 5:
				continue
			var cost := Rules.get_upgrade_cost(tower.tower_type, tower.level)
			if cost < best_cost and cost <= game.gold:
				best_cost = cost
				best_tower = tower
		if not is_instance_valid(best_tower):
			break
		game.selected_slot = best_tower.slot_index
		var branch := ""
		if best_tower.level == 2:
			branch = {"archer": "ranger", "bombard": "mortar", "storm": "lightning", "solar": "prism"}[best_tower.tower_type]
		elif best_tower.level == 4:
			branch = str(Rules.get_masteries(best_tower.tower_type, best_tower.branch).keys()[0])
		game._on_upgrade_requested(branch)

func _pick_combat_card(game: Node) -> void:
	var preferred_effects := []
	if game.current_wave <= 8:
		preferred_effects = ["tower_income", "interest", "kill_gold", "gold_now"]
	preferred_effects += ["storm_chain", "solar_split", "archer_damage", "bombard_damage", "storm_damage", "solar_damage", "archer_rate", "bombard_radius", "hero_damage"]
	var selected_index := 0
	for effect in preferred_effects:
		for index in game.offered_cards.size():
			if game.offered_cards[index].effect == effect:
				selected_index = index
				game._on_card_selected(selected_index)
				_complete_choice_flow(game)
				return
	game._on_card_selected(selected_index)
	_complete_choice_flow(game)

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

func _build(game: Node, slot_index: int, tower_type: String) -> void:
	game.selected_slot = slot_index
	game._on_build_requested(tower_type)

func _position_hero(game: Node) -> void:
	var support_positions: Array[Vector2] = [Vector2(600, 245), Vector2(900, 315), Vector2(700, 510), Vector2(360, 410)]
	var route_index := Rules.get_active_route_count(game.current_wave) - 1
	game.hero.set_destination(support_positions[route_index])
	for _step in 50:
		game.hero.step(0.08)

func _tower_summary(game: Node) -> String:
	var parts: Array[String] = []
	for tower in game.towers:
		parts.append("%s%d@s%d" % [tower.tower_type, tower.level, tower.slot_index])
	return ",".join(parts)
