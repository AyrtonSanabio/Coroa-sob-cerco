extends SceneTree

const Rules = preload("res://scripts/game_rules.gd")
const GameScript = preload("res://scripts/game.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const AudioManagerScript = preload("res://scripts/audio_manager.gd")

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _test_audio_system()
	_test_tower_rules()
	_test_wave_rules()
	_test_card_draws()
	_test_expansion_rules()
	await _test_game_integration()
	await _test_economy_expansion()
	await _test_tower_expansion()
	await _test_selected_combat_cards()
	await _test_hero_classes()
	await _test_starting_packages()
	await _test_threat_and_endless()
	if failures.is_empty():
		print("TESTS_OK checks=", checks)
		quit(0)
	else:
		for failure in failures:
			push_error("TEST_FAILURE: " + failure)
		print("TESTS_FAILED count=", failures.size(), " checks=", checks)
		quit(1)

func _test_audio_system() -> void:
	var manager := AudioManagerScript.new()
	root.add_child(manager)
	manager.setup(false)
	_check(manager.sounds.size() >= 21, "Audio deve mapear ao menos 21 eventos")
	_check(manager.approved_streams.size() == 15, "Todos os 15 audios aprovados devem carregar")
	_check(manager.players.size() == 20, "Audio deve possuir um pool de 20 canais")
	_check(manager.music_player.stream != null, "Musica aprovada deve existir")
	_check(manager.music_player.playing, "Musica deve iniciar em reproducao")
	for event_name in ["ui", "build", "upgrade", "coins", "wave", "clear", "defeat", "victory", "card", "relic", "danger", "revive", "arrow", "bomb", "storm", "solar", "soul", "frost", "dragon", "quake", "meteor"]:
		_check(manager.sounds.has(event_name), "Efeito de audio ausente: %s" % event_name)
	var arrow: AudioStreamWAV = manager.sounds.arrow
	_check(arrow.data.size() > 1000, "Efeito de flecha aprovado deve conter audio")
	manager.play("arrow")
	_check(manager.last_event == "arrow", "Gerenciador deve registrar efeito reproduzido")
	_check(manager.players.any(func(player: AudioStreamPlayer) -> bool: return player.playing), "Efeito deve ocupar um canal de reproducao")
	manager.set_mode("game")
	_check(is_equal_approx(manager.music_player.volume_db, -19.0), "Musica de combate deve usar volume proprio")
	_check(manager.toggle_mute(), "Atalho de audio deve ativar mudo")
	_check(not manager.music_player.playing, "Mudo deve interromper a musica")
	manager.queue_free()
	await process_frame

func _test_tower_rules() -> void:
	_check(int(Rules.TOWERS.archer.cost) == 70, "Arqueiros devem custar 70")
	_check(int(Rules.TOWERS.bombard.cost) == 105, "Bombarda deve custar 105")
	_check(Rules.get_upgrade_cost("archer", 1) == 55, "Primeiro upgrade de Arqueiros incorreto")
	_check(Rules.get_total_investment("archer", 4) == 365, "Investimento total de Arqueiros incorreto")
	_check(Rules.get_sell_value("archer", 4) == 273, "Venda deve devolver 75% arredondado para baixo")
	var ranger: Dictionary = Rules.get_tower_stats("archer", 4, "ranger")
	var ballista: Dictionary = Rules.get_tower_stats("archer", 4, "ballista")
	_check(float(ranger.cooldown) < float(ballista.cooldown), "Patrulheiros devem atacar mais rapido que Balista")
	_check(float(ballista.damage) > float(ranger.damage), "Balista deve causar mais dano por disparo")
	var mortar: Dictionary = Rules.get_tower_stats("bombard", 4, "mortar")
	var trebuchet: Dictionary = Rules.get_tower_stats("bombard", 4, "trebuchet")
	_check(float(mortar.burn) > 0.0, "Morteiro deve aplicar fogo")
	_check(float(trebuchet.stun) > 0.0, "Trebuchet deve atordoar")
	var lightning: Dictionary = Rules.get_tower_stats("storm", 4, "lightning")
	var thunder_bell: Dictionary = Rules.get_tower_stats("storm", 4, "thunder_bell")
	_check(int(lightning.chain_count) > 3, "Pinaculo deve encadear varios alvos")
	_check(float(thunder_bell.stun) > float(lightning.stun), "Sino deve controlar melhor que Pinaculo")
	var beacon: Dictionary = Rules.get_tower_stats("solar", 4, "beacon")
	var prism: Dictionary = Rules.get_tower_stats("solar", 4, "prism")
	_check(float(beacon.focus_growth) > float(prism.focus_growth), "Farol deve concentrar dano mais rapido")
	_check(int(prism.split_count) >= 3, "Prisma final deve dividir o feixe")
	_check(Rules.get_upgrade_cost("archer", 4) == 210, "Maestria de Arqueiros deve ter custo proprio")
	var mastery: Dictionary = Rules.get_tower_stats("archer", 5, "ballista", "siege_harpoon")
	_check(float(mastery.boss_damage) >= 1.75, "Arpao de Cerco deve especializar dano contra chefes")

func _test_wave_rules() -> void:
	for wave in range(1, 21):
		var schedule := Rules.get_wave(wave)
		_check(not schedule.is_empty(), "Onda %d nao pode estar vazia" % wave)
		var last_time := -1.0
		for entry in schedule:
			_check(float(entry.at) >= last_time, "Agenda da onda %d precisa estar ordenada" % wave)
			last_time = float(entry.at)
	var expected_bosses := {5: "commander", 10: "wild_chief", 15: "death_lord", 20: "elder_dragon"}
	for wave in expected_bosses:
		var schedule := Rules.get_wave(wave)
		_check(schedule.any(func(entry: Dictionary) -> bool: return entry.kind == expected_bosses[wave]), "Onda %d deve conter o chefe da faccao" % wave)
	_check(Rules.get_active_route_count(1) == 1, "Campanha deve iniciar com uma rota")
	_check(Rules.get_active_route_count(6) == 2, "Onda 6 deve abrir a segunda rota")
	_check(Rules.get_active_route_count(11) == 3, "Onda 11 deve abrir a terceira rota")
	_check(Rules.get_active_route_count(16) == 4, "Onda 16 deve abrir a quarta rota")

func _test_card_draws() -> void:
	var rng := RandomNumberGenerator.new()
	for seed_value in range(1, 80):
		rng.seed = seed_value
		var cards := Rules.draw_cards(rng, {})
		_check(cards.size() == 4, "Sorteio deve oferecer quatro cartas")
		_check(cards.any(func(card: Dictionary) -> bool: return card.kind == "tower"), "Sorteio precisa garantir carta de torre")
	var owned := {"split_arrow": 1, "royal_archers": 1}
	rng.seed = 991
	for _attempt in 20:
		var cards := Rules.draw_cards(rng, owned)
		_check(not cards.any(func(card: Dictionary) -> bool: return card.id == "split_arrow" or card.id == "royal_archers"), "Carta no limite nao pode reaparecer")

func _test_expansion_rules() -> void:
	_check(Rules.TOWER_ORDER.size() == 8, "Catalogo deve conter oito tipos de torre")
	for tower_type in Rules.TOWER_ORDER:
		_check(Rules.TOWERS.has(tower_type), "Tipo %s deve existir nas regras" % tower_type)
		_check(Rules.TOWERS[tower_type].upgrade_costs.size() == 4, "%s deve possuir quatro melhorias" % tower_type)
		_check(Rules.TOWERS[tower_type].branches.size() == 2, "%s deve possuir duas especializacoes" % tower_type)
		for branch_id in Rules.TOWERS[tower_type].branches:
			_check(Rules.get_masteries(tower_type, branch_id).size() == 2, "%s/%s deve possuir duas maestrias" % [tower_type, branch_id])
	for card_id in ["war_auction", "reroll_debt", "elite_spoils", "salvage_rights", "hero_insurance", "risk_contract", "tiered_interest", "piercing_arrow", "hunter_mark", "armor_break", "long_fuse", "storm_polarity", "storm_overload", "royal_capacitor", "grounding", "solar_executor", "mirror_network"]:
		_check(not _card_by_id(card_id).is_empty(), "Carta escolhida ausente: %s" % card_id)
	_check(Rules.get_card_evolutions("piercing_arrow").size() == 2, "Flecha Perfurante deve ramificar no grau 3")
	_check(Rules.RELICS.size() == 1 and Rules.RELICS[0].id == "dragon_heart", "Coracao Draconico deve estar no conjunto de reliquias")

func _test_game_integration() -> void:
	var game := GameScript.new()
	game.configure({"speed_2": true, "speed_4": false, "max_wave": 0, "renown": 0, "runs": 0})
	root.add_child(game)
	await process_frame
	_check(game.state == "prep", "Jogo deve iniciar em preparacao")
	_check(game.routes.size() == 4, "Mapa deve ter quatro rotas")
	_check(game.slots.size() == 16, "Mapa deve ter dezesseis pontos de construcao")
	_check(game.speed_unlocks[2] == true and game.speed_unlocks[4] == false, "Desbloqueios de velocidade devem respeitar o perfil")

	game._select_slot(4)
	game._on_build_requested("archer")
	game._select_slot(6)
	game._on_build_requested("bombard")
	_check(game.towers.size() == 2, "Duas torres deveriam ter sido construidas")
	_check(game.gold == 5, "Construcao inicial deveria deixar 5 de ouro")
	_check(game.slots[4].occupied and game.slots[6].occupied, "Pontos construidos devem ficar ocupados")

	game.start_wave()
	_check(game.state == "combat", "Botao de onda deve iniciar combate")
	for _tick in 1600:
		if game.state != "combat":
			break
		game._step_combat(0.04)
	_check(game.state == "draft", "Defesa basica deve sobreviver e abrir a escolha de carta")
	_check(game.kills == 8, "Todos os oito soldados da primeira onda deveriam morrer")

	var tithe: Dictionary = _card_by_id("tower_tithe")
	var bounty: Dictionary = _card_by_id("bounty_charter")
	game._apply_card(tithe)
	game._apply_card(bounty)
	_check(int(game.modifiers.tower_income) == 5, "Dizimo deve gerar renda por construcao")
	_check(int(game.categories.Realeza) == 2, "Duas cartas devem ativar a primeira sinergia de Realeza")
	_check(float(game.modifiers.wave_bonus) > 1.0, "Sinergia de Realeza deve aumentar bonus de onda")

	game._on_enemy_reached_throne(null)
	_check(game.state == "defeat" and game.run_finished, "Um unico contato com o rei deve encerrar a tentativa")
	game.queue_free()
	await process_frame

func _test_economy_expansion() -> void:
	var auction_game := GameScript.new()
	auction_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(auction_game)
	await process_frame
	auction_game.state = "draft"
	auction_game.offered_cards = [_card_by_id("war_auction"), _card_by_id("fletching"), _card_by_id("black_powder"), _card_by_id("storm_coils")]
	auction_game._on_card_selected(0)
	_check(auction_game.state == "auction" and auction_game.rejected_cards.size() == 3, "Leilao deve oferecer as tres cartas rejeitadas")
	auction_game._on_auction_skip_requested()
	_check(auction_game.state == "prep" and auction_game.current_wave == 2, "Pular leilao deve concluir o draft")
	auction_game.queue_free()
	await process_frame

	var reroll_game := GameScript.new()
	reroll_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(reroll_game)
	await process_frame
	reroll_game._apply_card(_card_by_id("reroll_debt"))
	reroll_game._open_draft()
	reroll_game._on_card_lock_requested(1)
	var locked_id := str(reroll_game.offered_cards[1].id)
	reroll_game._on_reroll_requested()
	_check(str(reroll_game.offered_cards[1].id) == locked_id, "Carta travada deve manter sua posicao no rerrolamento")
	_check(is_equal_approx(reroll_game.next_wave_enemy_hp_bonus, 0.05), "Rerrolamento gratis deve adicionar 5% de vida")
	reroll_game.queue_free()
	await process_frame

	var evolution_game := GameScript.new()
	evolution_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(evolution_game)
	await process_frame
	var piercing := _card_by_id("piercing_arrow")
	evolution_game._apply_card(piercing)
	evolution_game._apply_card(piercing)
	evolution_game.state = "draft"
	evolution_game.offered_cards = [piercing, _card_by_id("fletching"), _card_by_id("black_powder"), _card_by_id("storm_coils")]
	evolution_game._on_card_selected(0)
	_check(evolution_game.state == "evolution", "Terceiro grau deve abrir duas evolucoes")
	evolution_game._on_evolution_selected(0)
	_check(evolution_game.card_evolutions.get("piercing_arrow", "") == "piercing_volley", "Evolucao escolhida deve ser registrada")
	evolution_game.queue_free()
	await process_frame

	var insurance_game := GameScript.new()
	insurance_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(insurance_game)
	await process_frame
	insurance_game._apply_card(_card_by_id("hero_insurance"))
	insurance_game.gold = 600
	insurance_game.state = "combat"
	insurance_game.hero.alive = false
	insurance_game.hero.respawn_remaining = 8.0
	insurance_game._on_revive_requested()
	_check(insurance_game.hero.alive and insurance_game.gold == 100, "Seguro deve ressuscitar o heroi por exatamente 500 ouro")
	insurance_game.queue_free()
	await process_frame

	var salvage_game := GameScript.new()
	salvage_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(salvage_game)
	await process_frame
	salvage_game.gold = 1000
	salvage_game.selected_slot = 4
	salvage_game._on_build_requested("archer")
	salvage_game._apply_card(_card_by_id("salvage_rights"))
	salvage_game.selected_slot = 4
	salvage_game._on_sell_requested()
	_check(salvage_game.gold == 1000 and int(salvage_game.slots[4].locked_until_wave) == 1, "Venda integral deve devolver 100% e bloquear o ponto")
	salvage_game.selected_slot = 4
	salvage_game._on_build_requested("archer")
	_check(salvage_game.towers.is_empty(), "Ponto vendido nao pode ser reutilizado na mesma onda")
	salvage_game.current_wave = 2
	salvage_game._on_build_requested("archer")
	_check(salvage_game.towers.size() == 1, "Ponto vendido deve liberar depois de uma onda")
	salvage_game.queue_free()
	await process_frame

	var risk_game := GameScript.new()
	risk_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(risk_game)
	await process_frame
	risk_game._apply_card(_card_by_id("risk_contract"))
	risk_game._on_risk_contract_requested()
	var base_count := Rules.get_wave(1).size()
	risk_game.start_wave()
	_check(risk_game.wave_risk_bonus_active and risk_game.spawn_schedule.size() >= base_count + ceili(base_count * 0.25), "Contrato deve adicionar 25% de inimigos")
	risk_game.queue_free()
	await process_frame

	var interest_game := GameScript.new()
	interest_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(interest_game)
	await process_frame
	interest_game.gold = 250
	interest_game._apply_card(_card_by_id("tiered_interest"))
	interest_game._finish_wave()
	_check(interest_game.gold == 309, "Cada centena deve render exatamente 8 de ouro depois da recompensa")
	interest_game.queue_free()
	await process_frame

func _test_tower_expansion() -> void:
	var game := GameScript.new()
	game.configure({"speed_2": true, "speed_4": false})
	root.add_child(game)
	await process_frame
	game.gold = 100000
	for index in Rules.TOWER_ORDER.size():
		var tower_type: String = Rules.TOWER_ORDER[index]
		game.selected_slot = index
		game._on_build_requested(tower_type)
		var tower: Node = game.towers.back()
		while tower.level < 5:
			var choice := ""
			if tower.level == 2:
				choice = str(Rules.TOWERS[tower_type].branches.keys()[0])
			elif tower.level == 4:
				choice = str(Rules.get_masteries(tower_type, tower.branch).keys()[0])
			game.selected_slot = index
			game._on_upgrade_requested(choice)
		_check(tower.level == 5 and not tower.mastery.is_empty(), "%s deve chegar ao nivel 5 com maestria" % tower_type)
	var banner: Node = game.towers[Rules.TOWER_ORDER.find("banner")]
	var archer: Node = game.towers[Rules.TOWER_ORDER.find("archer")]
	banner.global_position = archer.global_position + Vector2(40, 0)
	var support := game.tower_support_for(archer)
	_check(float(support.damage) > 1.0 and float(support.rate) > 1.0, "Estandarte de Guerra deve apoiar torres proximas")
	var crypt: Node = game.towers[Rules.TOWER_ORDER.find("crypt")]
	game._spawn_enemy("soldier", 0)
	var enemy: Node = game.enemies.back()
	enemy.global_position = crypt.global_position
	crypt.on_enemy_killed(enemy)
	_check(crypt.souls == 1, "Cripta deve recolher alma de abate proximo")
	var frost: Node = game.towers[Rules.TOWER_ORDER.find("frost")]
	_check(float(frost.current_stats().slow) < 1.0, "Bastiao de Gelo deve aplicar lentidao")
	var dragon: Node = game.towers[Rules.TOWER_ORDER.find("dragon_roost")]
	_check(float(dragon.current_stats().damage) > 100.0, "Poleiro Draconico deve ser uma torre cara e poderosa")
	game.queue_free()
	await process_frame

func _test_selected_combat_cards() -> void:
	var game := GameScript.new()
	game.configure({"speed_2": true, "speed_4": false})
	root.add_child(game)
	await process_frame
	game._apply_card(_card_by_id("static_field"))
	var target := EnemyScript.new()
	game.add_child(target)
	target.setup(game, "scout", game.routes[0], game.hero, 1.0, 1.0, 0)
	game.enemies.append(target)
	game._apply_hit(target, {"damage": 1.0, "source": "storm", "electric": true, "conductive": true})
	_check(target.conductive_stacks == 1, "Campo Estatico deve adicionar carga condutiva")
	var hp_before_detonation: float = target.hp
	game._apply_hit(target, {"damage": 1.0, "source": "bombard", "detonate_conductive": true})
	_check(target.conductive_stacks == 0 and target.hp <= hp_before_detonation - 19.0, "Bombarda deve detonar a carga condutiva")

	var overload := _card_by_id("storm_overload")
	game._apply_card(overload)
	game._apply_card(overload)
	game._apply_card(overload)
	var hp_before_overload: float = target.hp
	for _hit in 5:
		game._apply_hit(target, {"damage": 1.0, "source": "storm", "electric": true})
	_check(target.storm_hits == 0 and target.hp < hp_before_overload - 5.5, "Quinto choque deve detonar Sobrecarga")

	var polarity := _card_by_id("storm_polarity")
	game._apply_card(polarity)
	game._apply_card(polarity)
	game._apply_card(polarity)
	var endpoint := EnemyScript.new()
	game.add_child(endpoint)
	endpoint.setup(game, "soldier", game.routes[0], game.hero, 1.0, 1.0, 0)
	endpoint.path_index = 4
	endpoint.global_position = game.routes[0][3]
	game.enemies.append(endpoint)
	var distant_hp := target.hp
	game._apply_hit(endpoint, {"damage": 10.0, "source": "storm", "electric": true})
	_check(target.hp <= distant_hp - 2.5, "Polaridade deve compartilhar 25% entre as extremidades da rota")

	var payout_game := GameScript.new()
	payout_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(payout_game)
	await process_frame
	payout_game.gold = 0
	payout_game._apply_card(_card_by_id("elite_spoils"))
	for enemy_kind in ["soldier", "draconian", "commander"]:
		var payout_enemy := EnemyScript.new()
		payout_game.add_child(payout_enemy)
		payout_enemy.setup(payout_game, enemy_kind, payout_game.routes[0], payout_game.hero, 1.0, 1.0, 0)
		payout_game._on_enemy_killed(payout_enemy, payout_enemy.reward)
	_check(payout_game.gold == 213, "Espolios devem pagar 5 por comum, 28 por draconiano e 180 por chefe")

	var tower_game := GameScript.new()
	tower_game.configure({"speed_2": true, "speed_4": false})
	root.add_child(tower_game)
	await process_frame
	tower_game.gold = 5000
	var fuse := _card_by_id("long_fuse")
	tower_game._apply_card(fuse)
	tower_game._apply_card(fuse)
	tower_game._apply_card(fuse)
	tower_game.selected_slot = 4
	tower_game._on_build_requested("bombard")
	var bomb_target := EnemyScript.new()
	tower_game.add_child(bomb_target)
	bomb_target.setup(tower_game, "soldier", tower_game.routes[0], tower_game.hero, 1.0, 1.0, 0)
	bomb_target.global_position = tower_game.towers[0].global_position + Vector2(30, 0)
	tower_game.enemies.append(bomb_target)
	tower_game.towers[0]._attack(bomb_target)
	_check(tower_game.projectiles[0].velocity < 250.0 and float(tower_game.projectiles[0].payload.damage) >= 63.0, "Pavio Longo grau 3 deve reduzir velocidade e dar +50% dano")

	var grounding := _card_by_id("grounding")
	tower_game._apply_card(grounding)
	tower_game._apply_card(grounding)
	tower_game._apply_card(grounding)
	tower_game.selected_slot = 5
	tower_game._on_build_requested("storm")
	var boss := EnemyScript.new()
	tower_game.add_child(boss)
	boss.setup(tower_game, "commander", tower_game.routes[0], tower_game.hero, 1.0, 1.0, 0)
	boss.global_position = tower_game.towers[1].global_position + Vector2(30, 0)
	tower_game.enemies.append(boss)
	var projectile_count := tower_game.projectiles.size()
	tower_game.towers[1]._attack(boss)
	var grounding_payload: Dictionary = tower_game.projectiles[projectile_count].payload
	_check(float(grounding_payload.stun) == 0.0 and float(grounding_payload.damage) > 30.0, "Aterramento deve trocar stun por dano contra chefe")

	game.queue_free()
	payout_game.queue_free()
	tower_game.queue_free()
	await process_frame

func _test_hero_classes() -> void:
	for class_id in ["guardian", "artificer", "mage"]:
		var game := GameScript.new()
		game.configure({"speed_2": true, "speed_4": false}, class_id)
		root.add_child(game)
		await process_frame
		game.state = "combat"
		_check(game.hero.class_id == class_id, "Classe %s deve chegar ao runtime" % class_id)
		var descriptions: Array[String] = game.hero.ability_descriptions()
		_check(descriptions.size() == 3, "Classe %s deve descrever as tres habilidades" % class_id)
		_check(descriptions.all(func(text: String) -> bool: return "Recarga atual:" in text and "\n" in text), "Tooltips de %s devem trazer detalhes e recarga" % class_id)
		game._update_hud()
		_check(game.hud.ability_buttons[0].tooltip_text == descriptions[0], "HUD deve aplicar o tooltip detalhado de %s" % class_id)
		if class_id == "guardian":
			_check(game.hero.use_quake(), "Guardiao deve usar Golpe Sismico")
			_check(game.hero.use_charge(Vector2(700, 400)), "Guardiao deve usar Investida")
			_check(game.hero.use_judgement(), "Guardiao deve usar Julgamento")
		elif class_id == "artificer":
			_check(game.hero.use_instant_ability(0), "Artifice deve usar Cravos")
			_check(game.hero.use_instant_ability(1), "Artifice deve usar Sobrecarga")
			_check(game.hero.use_instant_ability(2), "Artifice deve invocar Maquina de Guerra")
			_check(game.towers.size() == 1 and game.towers[0].slot_index == -1, "Maquina de Guerra deve ser torre temporaria")
		else:
			_check(game.hero.use_instant_ability(0), "Feiticeiro deve usar Campo Gelido")
			_check(game.hero.use_instant_ability(1), "Feiticeiro deve usar Maldicao")
			_check(game.hero.use_instant_ability(2), "Feiticeiro deve usar Meteoros")
		game.queue_free()
		await process_frame

func _test_starting_packages() -> void:
	var expected_towers := {6: 4, 11: 8, 16: 14}
	var expected_gold := {6: 320, 11: 720, 16: 1280}
	for wave in [6, 11, 16]:
		for package_id in ["balanced", "siege", "arcane"]:
			var game := GameScript.new()
			game.configure({"speed_2": true, "speed_4": true}, "guardian", wave, package_id, 0)
			root.add_child(game)
			await process_frame
			_check(game.current_wave == wave, "Checkpoint deve iniciar na onda %d" % wave)
			_check(game.towers.size() == int(expected_towers[wave]), "Checkpoint %d/%s deve montar a defesa esperada" % [wave, package_id])
			_check(game.gold == int(expected_gold[wave]), "Checkpoint %d deve fornecer ouro de retomada" % wave)
			_check(game.world_art.active_routes == Rules.get_active_route_count(wave), "Checkpoint %d deve abrir as rotas corretas" % wave)
			var card_stacks := 0
			for count in game.owned_cards.values():
				card_stacks += int(count)
			_check(card_stacks == wave - 1, "Pacote %s da onda %d deve simular as cartas puladas" % [package_id, wave])
			game.queue_free()
			await process_frame

func _test_threat_and_endless() -> void:
	var previous_boss_scale := 0.0
	for threat in range(0, 6):
		var game := GameScript.new()
		game.configure({"speed_2": true, "speed_4": true}, "guardian", 1, "balanced", threat)
		root.add_child(game)
		await process_frame
		game.current_wave = 5
		game.start_wave()
		var base_size := Rules.get_wave(5, game.faction_order).size()
		_check(game.spawn_schedule.size() >= base_size, "Ameaca %d nao pode remover inimigos" % threat)
		var boss_entry: Dictionary = {}
		for entry in game.spawn_schedule:
			if bool(Rules.ENEMIES[str(entry.kind)].get("boss", false)):
				boss_entry = entry
				break
		_check(not boss_entry.is_empty(), "Onda de chefe deve manter o comandante na ameaca %d" % threat)
		if not boss_entry.is_empty():
			var boss_scale := float(boss_entry.hp_scale)
			_check(boss_scale >= previous_boss_scale, "Vida do chefe deve crescer com a ameaca")
			previous_boss_scale = boss_scale
			_check(float(boss_entry.speed_scale) >= 1.0, "Ameaca nao pode reduzir a velocidade do chefe")
		if threat >= 3:
			_check(game.spawn_schedule.size() > base_size, "Ameaca %d deve adicionar reforcos" % threat)
		game.queue_free()
		await process_frame

	var endless_game := GameScript.new()
	endless_game.configure({"speed_2": true, "speed_4": true}, "guardian")
	root.add_child(endless_game)
	await process_frame
	endless_game.current_wave = 20
	endless_game.state = "victory"
	endless_game.run_finished = true
	endless_game._enter_endless_mode()
	_check(endless_game.endless_mode and endless_game.state == "draft", "Continuar deve abrir o draft do modo infinito")
	_check(endless_game.endless_mutations == 1, "Modo infinito deve iniciar com uma mutacao")
	endless_game._on_card_selected(0)
	_complete_choice_flow(endless_game)
	_check(endless_game.current_wave == 21 and endless_game.state == "prep", "Carta do infinito deve avancar para a onda 21")
	endless_game.start_wave()
	_check(endless_game.state == "combat" and not endless_game.spawn_schedule.is_empty(), "Onda 21 infinita precisa ser jogavel")
	_check(endless_game.spawn_schedule.all(func(entry: Dictionary) -> bool: return int(entry.route) < 4), "Infinito deve usar apenas as quatro entradas do mapa")
	endless_game.queue_free()
	await process_frame

func _card_by_id(card_id: String) -> Dictionary:
	for card in Rules.CARDS:
		if card.id == card_id:
			return card
	return {}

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

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
