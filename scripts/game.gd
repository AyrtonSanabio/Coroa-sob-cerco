extends Node2D

signal restart_requested
signal menu_requested
signal progress_changed(changes: Dictionary)

const Rules = preload("res://scripts/game_rules.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const TowerScript = preload("res://scripts/tower.gd")
const HeroScript = preload("res://scripts/hero.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const EffectScript = preload("res://scripts/effect.gd")
const WorldArtScript = preload("res://scripts/world_art.gd")
const HudScript = preload("res://scripts/game_hud.gd")
const AssetPresentationScript = preload("res://scripts/asset_presentation.gd")
const CAMPAIGN_WAVES := 20

var profile: Dictionary = {}
var hero_class := "guardian"
var starting_wave := 1
var starting_package := "balanced"
var threat_level := 0
var rng := RandomNumberGenerator.new()
var faction_order: Array[String] = ["iron", "wild", "undead", "draconic"]
var routes: Array[PackedVector2Array] = []
var slots: Array[Dictionary] = []
var enemies: Array[Node] = []
var towers: Array[Node] = []
var projectiles: Array[Node] = []
var effects: Array[Node] = []

var world_art: Node2D
var presentation: Node2D
var hero: Node2D
var hud: CanvasLayer
var audio: Node
var hero_spawn_position := Vector2(640, 490)

var state := "prep"
var current_wave := 1
var gold := 180
var kills := 0
var simulation_speed := 1
var speed_unlocks := {1: true, 2: false, 4: false}
var spawn_schedule: Array[Dictionary] = []
var spawn_index := 0
var wave_elapsed := 0.0
var selected_slot := -1
var hovered_slot := -1
var targeting_ability := ""
var danger := false
var message_remaining := 0.0
var rerolls := 1
var offered_cards: Array[Dictionary] = []
var locked_card_index := -1
var rejected_cards: Array[Dictionary] = []
var owned_cards: Dictionary = {}
var card_evolutions: Dictionary = {}
var owned_relics: Dictionary = {}
var categories: Dictionary = {}
var offered_relics: Array[Dictionary] = []
var pending_boss_relic := false
var pending_after_evolution := ""
var pending_evolution_card_id := ""
var pending_card_title := ""
var auction_price := 120
var risk_contract_active := false
var wave_risk_bonus_active := false
var next_wave_enemy_hp_bonus := 0.0
var interest_blocked_for_wave := false
var core_attack_timer := 0.0
var run_finished := false
var defeat_enemy := ""
var defeat_route := -1
var endless_mode := false
var endless_mutations := 0
var run_recorded := false
var watchdog_sample_remaining := 1.0
var watchdog_stall_seconds := 0.0
var watchdog_signature := ""
var watchdog_recoveries := 0

var modifiers := {
	"archer_damage": 1.0,
	"archer_rate": 1.0,
	"archer_split": false,
	"bombard_damage": 1.0,
	"bombard_radius": 1.0,
	"bombard_burn": 0.0,
	"storm_damage": 1.0,
	"storm_chain": 0,
	"storm_stun": 0.0,
	"solar_damage": 1.0,
	"solar_range": 1.0,
	"solar_focus": 0.0,
	"solar_split": 0,
	"hero_damage": 1.0,
	"hero_cooldown": 1.0,
	"hero_range": 0.0,
	"tower_income": 0,
	"kill_gold": 0,
	"interest": 0.0,
	"wave_bonus": 1.0,
	"core_attack": false,
	"auction": false,
	"free_rerolls": false,
	"elite_spoils": false,
	"full_refund": false,
	"hero_insurance": false,
	"risk_contract": false,
	"interest_per_100": 0,
	"archer_pierce_rank": 0,
	"hunter_mark_rank": 0,
	"armor_break_rank": 0,
	"long_fuse_rank": 0,
	"storm_polarity_rank": 0,
	"storm_overload_rank": 0,
	"storm_capacitor_rank": 0,
	"storm_grounding_rank": 0,
	"solar_executor_rank": 0,
	"solar_mirrors_rank": 0,
	"static_field": false,
	"bounty_hunt": false,
	"fire_arrows": false,
	"lightning_arrows": false,
	"command_line": false,
	"forced_march": false,
	"dragon_heart": false,
	"pierce_frequency_bonus": 0,
	"pierce_target_bonus": 0,
	"mark_cap_bonus": 0.0,
	"shared_hunter_mark": false,
	"armor_break_power_bonus": 0.0,
	"armor_break_spread": false,
	"long_fuse_power_bonus": 0.0,
	"long_fuse_normal_speed": false,
	"polarity_power_bonus": 0.0,
	"polarity_always": false,
	"overload_frequency_bonus": 0,
	"overload_power_bonus": 0.0,
	"capacitor_frequency_bonus": 0,
	"capacitor_chain_bonus": 0,
	"grounding_power_bonus": 0.0,
	"grounding_slow": false,
	"executor_threshold_bonus": 0.0,
	"executor_power_bonus": 0.0,
	"mirror_power_bonus": 0.0,
	"mirror_range_bonus": 0.0,
}

func configure(profile_data: Dictionary, selected_hero_class: String = "guardian", requested_start_wave: int = 1, package_id: String = "balanced", selected_threat: int = 0) -> void:
	profile = profile_data.duplicate(true)
	hero_class = selected_hero_class
	starting_wave = requested_start_wave if requested_start_wave in [1, 6, 11, 16] else 1
	current_wave = starting_wave
	starting_package = package_id
	threat_level = clampi(selected_threat, 0, 5)

func play_sound(event_name: String, intensity: float = 1.0) -> void:
	if is_instance_valid(audio):
		audio.play(event_name, intensity)

func _ready() -> void:
	rng.randomize()
	if int(profile.get("campaign_wins", 0)) > 0:
		var faction_pool: Array[String] = ["iron", "wild", "undead", "conclave", "draconic"]
		faction_pool.shuffle()
		faction_order = faction_pool.slice(0, 4)
	_build_map_data()
	world_art = WorldArtScript.new()
	add_child(world_art)
	var faction_labels: Array[String] = []
	var faction_colors: Array[Color] = []
	for faction_id in faction_order:
		faction_labels.append(str(Rules.FACTIONS[faction_id].name))
		faction_colors.append(Rules.FACTIONS[faction_id].color)
	world_art.setup(routes, slots, faction_labels, faction_colors)
	presentation = AssetPresentationScript.new()
	presentation.name = "Acervo aprovado do Laboratorio Arcano"
	add_child(presentation)
	presentation.setup(self)
	hero = HeroScript.new()
	add_child(hero)
	hero.setup(self, hero_spawn_position, hero_class)
	hud = HudScript.new()
	add_child(hud)
	_connect_hud()
	speed_unlocks[2] = bool(profile.get("speed_2", false))
	speed_unlocks[4] = bool(profile.get("speed_4", false))
	world_art.active_routes = Rules.get_active_route_count(current_wave)
	if starting_wave > 1:
		_apply_starting_package()
		show_message("Pacote de retomada aplicado com cerca de 90% do poder esperado.", Color("#e0c888"), 5.5)
	else:
		show_message("Prepare a defesa. Um unico invasor no trono encerra a tentativa.", Color("#e0c888"), 5.5)
	hud.update_synergies(categories)
	_update_hud()

func _process(delta: float) -> void:
	if message_remaining > 0.0:
		message_remaining = maxf(0.0, message_remaining - delta)
		if message_remaining <= 0.0:
			hud.show_message("")
	if state == "combat":
		var simulation_delta := delta * simulation_speed
		_step_combat(simulation_delta)
		_step_combat_watchdog(delta)
	else:
		if state == "prep":
			hero.step(delta)
		_step_effects(delta)
	world_art.step(delta, danger)
	if is_instance_valid(presentation):
		presentation.sync_visuals(hero, towers, enemies, effects, _selected_tower())
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if run_finished or state in ["draft", "auction", "evolution", "relic"]:
		return
	if event.is_action_pressed("cancel_action"):
		targeting_ability = ""
		selected_slot = -1
		hud.hide_selection()
		world_art.set_slot_state(selected_slot, hovered_slot)
		return
	if event.is_action_pressed("ability_1"):
		_on_ability_requested(0)
		return
	if event.is_action_pressed("ability_2"):
		_on_ability_requested(1)
		return
	if event.is_action_pressed("ability_3"):
		_on_ability_requested(2)
		return
	if event is InputEventMouseMotion and state == "prep":
		hovered_slot = _slot_at(event.position)
		world_art.set_slot_state(selected_slot, hovered_slot)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point: Vector2 = event.position
		if targeting_ability == "charge" and state == "combat":
			if hero.use_charge(point):
				show_message("Investida Real!", Color("#82bddd"), 1.3)
			targeting_ability = ""
			return
		if state == "prep":
			var clicked_slot := _slot_at(point)
			if clicked_slot >= 0:
				_select_slot(clicked_slot)
				return
		selected_slot = -1
		hud.hide_selection()
		world_art.set_slot_state(selected_slot, hovered_slot)
		if state == "prep" or state == "combat":
			hero.set_destination(point)

func _step_combat(delta: float) -> void:
	hero.step(delta)
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy): enemy.step(delta)
	for tower in towers.duplicate():
		if is_instance_valid(tower): tower.step(delta)
	for projectile in projectiles.duplicate():
		if is_instance_valid(projectile): projectile.step(delta)
	_step_effects(delta)
	_step_spawning(delta)
	_step_core_attack(delta)
	_cleanup_arrays()
	_update_danger()
	if spawn_index >= spawn_schedule.size() and enemies.is_empty() and state == "combat":
		_finish_wave()

func _step_effects(delta: float) -> void:
	for effect in effects.duplicate():
		if is_instance_valid(effect): effect.step(delta)

func _step_spawning(delta: float) -> void:
	wave_elapsed += delta
	while spawn_index < spawn_schedule.size() and float(spawn_schedule[spawn_index].at) <= wave_elapsed:
		var entry: Dictionary = spawn_schedule[spawn_index]
		_spawn_enemy(str(entry.kind), int(entry.get("route", 0)), float(entry.get("hp_scale", 1.0)), float(entry.get("speed_scale", 1.0)), bool(entry.get("bounty", false)))
		spawn_index += 1

func _step_core_attack(delta: float) -> void:
	if not bool(modifiers.core_attack):
		return
	core_attack_timer = maxf(0.0, core_attack_timer - delta)
	if core_attack_timer > 0.0:
		return
	var target: Node
	var closest: float = INF
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead:
			var distance: float = enemy.global_position.distance_to(Vector2(640, 360))
			if distance < 250.0 and distance < closest:
				closest = distance
				target = enemy
	if is_instance_valid(target):
		spawn_projectile(Vector2(640, 345), target, "hero", {"damage": 36.0, "splash": 0.0, "burn": 0.0, "stun": 0.0, "source": "core"})
		core_attack_timer = 2.4

func start_wave() -> void:
	if state != "prep" or current_wave < 1 or (current_wave > CAMPAIGN_WAVES and not endless_mode):
		return
	selected_slot = -1
	hovered_slot = -1
	targeting_ability = ""
	hud.hide_selection()
	world_art.set_slot_state(-1, -1)
	world_art.active_routes = Rules.get_active_route_count(current_wave)
	spawn_schedule = Rules.get_wave(current_wave, faction_order)
	_apply_threat_to_schedule()
	_apply_card_wave_modifiers()
	spawn_index = 0
	wave_elapsed = 0.0
	watchdog_sample_remaining = 1.0
	watchdog_stall_seconds = 0.0
	watchdog_signature = ""
	state = "combat"
	play_sound("wave")
	_write_runtime_event("START wave=%d threat=%d towers=%d schedule=%d" % [current_wave, threat_level, towers.size(), spawn_schedule.size()])
	show_message("A onda %d comecou." % current_wave, Color("#e4c16c"), 1.8)

func spawn_projectile(start: Vector2, target: Node, projectile_kind: String, payload: Dictionary) -> void:
	if not is_instance_valid(target):
		return
	var projectile := ProjectileScript.new()
	add_child(projectile)
	projectile.setup(self, start, target, projectile_kind, payload)
	projectiles.append(projectile)

func resolve_projectile(projectile: Node, target: Node) -> void:
	var payload: Dictionary = projectile.payload
	var impact_position: Vector2 = projectile.global_position
	var splash := float(payload.get("splash", 0.0))
	if splash > 0.0:
		for enemy in enemies.duplicate():
			if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(impact_position) <= splash:
				_apply_hit(enemy, payload)
		spawn_effect(impact_position, "explosion", splash)
	elif is_instance_valid(target) and not target.dead:
		_apply_hit(target, payload)
		spawn_effect(impact_position, "impact", 24.0)

func spawn_effect(position_value: Vector2, effect_kind: String, radius: float) -> void:
	var effect := EffectScript.new()
	add_child(effect)
	effect.setup(position_value, effect_kind, radius)
	effects.append(effect)

func spawn_temporary_tower(position_value: Vector2, tower_type: String, lifetime: float) -> void:
	var tower := TowerScript.new()
	add_child(tower)
	tower.setup_temporary(self, tower_type, clamp_hero_position(position_value), lifetime)
	towers.append(tower)

func clamp_hero_position(point: Vector2) -> Vector2:
	return Vector2(clampf(point.x, 45.0, 1235.0), clampf(point.y, 92.0, 610.0))

func show_message(text: String, color: Color = Color.WHITE, duration: float = 2.5) -> void:
	message_remaining = duration
	if is_instance_valid(hud): hud.show_message(text, color)

func _spawn_enemy(kind: String, route_index: int = 0, health_scale: float = 1.0, speed_scale: float = 1.0, bounty: bool = false) -> void:
	var enemy := EnemyScript.new()
	add_child(enemy)
	enemy.setup(self, kind, routes[route_index], hero, health_scale, speed_scale, route_index)
	if bounty:
		enemy.bounty_marked = true
		enemy.reward += 100 + current_wave * 5
	enemy.killed.connect(_on_enemy_killed)
	enemy.reached_throne.connect(_on_enemy_reached_throne)
	enemy.split_requested.connect(_on_enemy_split_requested)
	enemy.summon_requested.connect(_on_enemy_summon_requested)
	enemies.append(enemy)

func _spawn_enemy_at(source: Node, kind: String, offset: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(source):
		return
	var health_scale: float = source.max_hp / float(Rules.ENEMIES[source.kind].hp)
	var speed_scale: float = source.move_speed / float(Rules.ENEMIES[source.kind].speed)
	var enemy := EnemyScript.new()
	add_child(enemy)
	enemy.setup_at(self, kind, routes[source.route_index], hero, source.global_position + offset, source.path_index, health_scale * 0.72, speed_scale, source.route_index)
	enemy.killed.connect(_on_enemy_killed)
	enemy.reached_throne.connect(_on_enemy_reached_throne)
	enemy.split_requested.connect(_on_enemy_split_requested)
	enemy.summon_requested.connect(_on_enemy_summon_requested)
	enemies.append(enemy)

func _on_enemy_split_requested(source: Node, child_kind: String, count: int) -> void:
	for index in count:
		var offset := Vector2.from_angle(TAU * float(index) / maxf(1.0, count)) * 11.0
		_spawn_enemy_at(source, child_kind, offset)

func _on_enemy_summon_requested(source: Node, child_kind: String) -> void:
	_spawn_enemy_at(source, child_kind, Vector2(10, 6))

func enemy_speed_multiplier(enemy: Node) -> float:
	var multiplier := 1.0
	for ally in enemies:
		if ally == enemy or not is_instance_valid(ally) or ally.dead or ally.route_index != enemy.route_index:
			continue
		var aura := float(ally.data.get("haste_aura", 1.0))
		if aura > 1.0 and ally.global_position.distance_to(enemy.global_position) <= 155.0:
			multiplier = maxf(multiplier, aura)
	return multiplier

func tower_support_for(receiver: Node) -> Dictionary:
	var damage_multiplier := 1.0
	var rate_multiplier := 1.0
	for tower in towers:
		if tower == receiver or not is_instance_valid(tower) or tower.tower_type != "banner":
			continue
		var stats := Rules.get_tower_stats(tower.tower_type, tower.level, tower.branch, tower.mastery)
		if tower.global_position.distance_to(receiver.global_position) <= float(stats.range):
			damage_multiplier = maxf(damage_multiplier, 1.0 + float(stats.support_damage))
			rate_multiplier = maxf(rate_multiplier, 1.0 + float(stats.support_rate))
	return {"damage": damage_multiplier, "rate": rate_multiplier}

func solar_shared_focus(receiver: Node, target_id: int) -> float:
	var rank := int(modifiers.solar_mirrors_rank)
	if rank <= 0:
		return 1.0
	var efficiency: float = float([0.0, 0.25, 0.38, 0.50][rank]) + float(modifiers.mirror_power_bonus)
	var network_range := 185.0 + float(modifiers.mirror_range_bonus)
	var strongest := 1.0
	for tower in towers:
		if tower == receiver or not is_instance_valid(tower) or tower.tower_type != "solar":
			continue
		if tower.focus_target_id == target_id and tower.global_position.distance_to(receiver.global_position) <= network_range:
			strongest = maxf(strongest, 1.0 + (tower.focus_multiplier - 1.0) * efficiency)
	return strongest

func _apply_hit(enemy: Node, payload: Dictionary) -> void:
	var damage := float(payload.get("damage", 0.0))
	var source := str(payload.get("source", ""))
	if source == "archer" and int(payload.get("hunter_mark_rank", 0)) > 0:
		var mark_bonus: float = enemy.hunter_mark_bonus(
			int(payload.get("source_tower_id", 0)), int(payload.hunter_mark_rank),
			bool(modifiers.shared_hunter_mark), float(modifiers.mark_cap_bonus)
		)
		damage *= 1.0 + mark_bonus
	if source == "bombard" and bool(payload.get("detonate_conductive", false)):
		var charges: int = enemy.consume_conductive()
		if charges > 0:
			damage += charges * 18.0
			spawn_effect(enemy.global_position, "storm", 34.0 + charges * 4.0)
	enemy.take_damage(damage)
	if not is_instance_valid(enemy) or enemy.dead:
		return
	if bool(payload.get("conductive", false)):
		enemy.add_conductive(1)
	if source == "archer" and float(payload.get("electrify_chance", 0.0)) > 0.0 and rng.randf() < float(payload.electrify_chance):
		enemy.add_conductive(1)
	if bool(payload.get("electric", false)):
		var overload_rank := int(modifiers.storm_overload_rank) if source == "storm" else 0
		if overload_rank > 0:
			enemy.storm_hits += 1
			var threshold := 5 - int(modifiers.overload_frequency_bonus)
			if enemy.storm_hits >= threshold:
				enemy.storm_hits = 0
				var overload_ratio: float = float([0.0, 0.80, 1.10, 1.40][overload_rank]) + float(modifiers.overload_power_bonus)
				enemy.take_damage(damage * overload_ratio)
				spawn_effect(enemy.global_position, "storm", 58.0)
		if int(modifiers.storm_polarity_rank) > 0 and is_instance_valid(enemy) and not enemy.dead:
			_apply_polarity(enemy, damage)
	var burn := float(payload.get("burn", 0.0))
	if burn > 0.0:
		if bool(modifiers.dragon_heart) and rng.randf() < 0.25:
			burn *= 2.0
		enemy.apply_burn(burn, 3.0)
	var stun := float(payload.get("stun", 0.0))
	if stun > 0.0:
		enemy.apply_stun(stun)
	var slow := float(payload.get("slow", 1.0))
	if slow < 1.0:
		enemy.apply_slow(slow, float(payload.get("slow_duration", 2.0)))
	var vulnerability := float(payload.get("vulnerability", 0.0))
	if vulnerability > 0.0:
		enemy.apply_vulnerability(vulnerability, float(payload.get("vulnerability_duration", 3.0)))
	if source == "archer" and bool(payload.get("spread_fire", false)) and enemy.burn_remaining > 0.0:
		_spread_fire(enemy)

func _spread_fire(source_enemy: Node) -> void:
	var closest: Node
	var closest_distance := 105.0
	for candidate in enemies:
		if not is_instance_valid(candidate) or candidate.dead or candidate == source_enemy:
			continue
		var distance: float = candidate.global_position.distance_to(source_enemy.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = candidate
	if is_instance_valid(closest):
		closest.apply_burn(source_enemy.burn_damage * 0.65, minf(3.0, source_enemy.burn_remaining))

func _apply_polarity(hit_enemy: Node, damage: float) -> void:
	var route_enemies: Array[Node] = []
	for candidate in enemies:
		if is_instance_valid(candidate) and not candidate.dead and candidate.route_index == hit_enemy.route_index:
			route_enemies.append(candidate)
	if route_enemies.size() < 2:
		return
	route_enemies.sort_custom(func(left: Node, right: Node) -> bool: return left.distance_remaining() < right.distance_remaining())
	var first: Node = route_enemies[0]
	var last: Node = route_enemies[-1]
	if not bool(modifiers.polarity_always) and hit_enemy != first and hit_enemy != last:
		return
	var counterpart: Node = last if hit_enemy == first else first
	if hit_enemy != first and hit_enemy != last:
		counterpart = first if hit_enemy.global_position.distance_to(first.global_position) > hit_enemy.global_position.distance_to(last.global_position) else last
	var ratios := [0.0, 0.10, 0.17, 0.25]
	counterpart.take_damage(damage * (float(ratios[int(modifiers.storm_polarity_rank)]) + float(modifiers.polarity_power_bonus)))
	spawn_effect(counterpart.global_position, "storm", 28.0)

func _on_enemy_killed(enemy: Node, reward: int) -> void:
	kills += 1
	var payout := reward
	if bool(modifiers.elite_spoils) and is_instance_valid(enemy):
		if bool(enemy.data.get("boss", false)):
			payout = int(round(reward * 2.0))
		elif bool(enemy.data.get("elite", false)) or str(enemy.data.get("faction", "")) == "draconic":
			payout = int(round(reward * 1.75))
		else:
			payout = maxi(1, int(floor(reward * 0.75)))
	gold += payout + int(modifiers.kill_gold)
	for tower in towers:
		if is_instance_valid(tower):
			tower.on_enemy_killed(enemy)

func _on_enemy_reached_throne(enemy: Node) -> void:
	if run_finished:
		return
	if is_instance_valid(enemy):
		defeat_enemy = str(enemy.data.name)
		defeat_route = int(enemy.route_index)
	state = "defeat"
	run_finished = true
	simulation_speed = 1
	danger = true
	play_sound("defeat")
	var renown := int(maxi(5, current_wave * 8 + kills / 3) * (1.0 + threat_level * 0.25))
	_write_runtime_event("DEFEAT wave=%d enemy=%s route=%d kills=%d" % [current_wave, defeat_enemy, defeat_route, kills])
	progress_changed.emit({"max_wave": current_wave, "renown_add": renown, "runs_add": 0 if run_recorded else 1})
	hud.show_outcome(false, "O REI CAIU", "%s atravessou a defesa e alcancou o trono.\n\nOnda: %d\nInimigos derrotados: %d\nRenome recebido: %d" % [defeat_enemy if not defeat_enemy.is_empty() else "Um invasor", current_wave, kills, renown])

func _finish_wave() -> void:
	state = "resolving"
	danger = false
	simulation_speed = 1
	play_sound("clear")
	for projectile in projectiles.duplicate():
		if is_instance_valid(projectile):
			projectile.expire()
	projectiles.clear()
	var base_multiplier := float(modifiers.wave_bonus)
	if bool(modifiers.forced_march):
		base_multiplier *= 1.35
	if wave_risk_bonus_active:
		base_multiplier *= 1.60
	var base_bonus := int(round(Rules.get_wave_bonus(current_wave) * base_multiplier))
	var permanent_tower_count := towers.filter(func(tower: Node) -> bool: return is_instance_valid(tower) and tower.slot_index >= 0).size()
	var construction_income := permanent_tower_count * int(modifiers.tower_income)
	var banner_income := 0
	for tower in towers:
		if is_instance_valid(tower) and tower.slot_index >= 0 and tower.tower_type == "banner":
			banner_income += int(tower.current_stats().wave_income)
	gold += base_bonus + construction_income + banner_income
	var interest := 0
	if not interest_blocked_for_wave:
		interest += int(floor(gold * float(modifiers.interest)))
		interest += int(floor(float(gold) / 100.0)) * int(modifiers.interest_per_100)
	gold += interest
	interest_blocked_for_wave = false
	var income_parts: Array[String] = ["+%d conclusao" % base_bonus]
	if construction_income > 0: income_parts.append("+%d construcoes" % construction_income)
	if banner_income > 0: income_parts.append("+%d estandartes" % banner_income)
	if interest > 0: income_parts.append("+%d juros" % interest)
	_write_runtime_event("FINISH wave=%d kills=%d gold=%d recoveries=%d" % [current_wave, kills, gold, watchdog_recoveries])
	show_message("Onda vencida: %s" % ", ".join(income_parts), Color("#8fca9b"), 3.5)
	hero.cooldowns = [0.0, 0.0, 0.0]
	hero.hp = minf(hero.max_hp, hero.hp + 35.0) if hero.alive else hero.hp
	if current_wave >= CAMPAIGN_WAVES and not endless_mode:
		_complete_campaign()
		return
	if current_wave % 5 == 0:
		rerolls = mini(2, rerolls + 1)
		if current_wave == 5:
			speed_unlocks[2] = true
			progress_changed.emit({"max_wave": 5, "speed_2": true})
			show_message("Primeiro comandante derrotado: velocidade 2x liberada.", Color("#e0b750"), 4.0)
		else:
			progress_changed.emit({"max_wave": current_wave})
	if endless_mode and current_wave % 5 == 0:
		endless_mutations += 1
		show_message("Mutacao inimiga %d: vida e velocidade aumentaram." % endless_mutations, Color("#d06b67"), 4.0)
	pending_boss_relic = current_wave % 5 == 0
	_open_draft("rara" if pending_boss_relic else "")

func _complete_campaign() -> void:
	state = "victory"
	run_finished = true
	run_recorded = true
	play_sound("victory")
	speed_unlocks[2] = true
	speed_unlocks[4] = true
	var renown := int((260 + gold / 10) * (1.0 + threat_level * 0.25))
	progress_changed.emit({"max_wave": CAMPAIGN_WAVES, "renown_add": renown, "runs_add": 1, "speed_2": true, "speed_4": true, "campaign_wins_add": 1, "threat_unlock": mini(5, threat_level + 1)})
	hud.show_outcome(true, "A COROA RESISTIU", "Os quatro comandantes foram derrotados e a campanha esta concluida.\n\nInimigos derrotados: %d\nOuro restante: %d\nAmeaca: %d\nRenome recebido: %d\n\nVelocidade 4x, campanhas variaveis e o modo infinito estao liberados." % [kills, gold, threat_level, renown], true)

func _open_draft(minimum_rarity: String = "") -> void:
	state = "draft"
	locked_card_index = -1
	offered_cards = Rules.draw_cards(rng, owned_cards, minimum_rarity, 4)
	hud.show_cards(offered_cards, categories, rerolls, owned_cards, locked_card_index, bool(modifiers.free_rerolls))

func _on_card_selected(index: int) -> void:
	if state != "draft" or index < 0 or index >= offered_cards.size():
		return
	var card := offered_cards[index]
	play_sound("card")
	pending_card_title = str(card.title)
	rejected_cards.clear()
	for offered_index in offered_cards.size():
		if offered_index != index:
			rejected_cards.append(offered_cards[offered_index])
	_apply_card(card)
	if _open_evolution_if_needed(card, "auction"):
		return
	_after_main_card()

func _after_main_card() -> void:
	if bool(modifiers.auction) and not rejected_cards.is_empty():
		state = "auction"
		hud.show_auction(rejected_cards, gold, auction_price, owned_cards)
		return
	_open_relic_or_finish()

func _on_card_lock_requested(index: int) -> void:
	if state != "draft" or index < 0 or index >= offered_cards.size():
		return
	locked_card_index = -1 if locked_card_index == index else index
	play_sound("lock", 0.7)
	hud.show_cards(offered_cards, categories, rerolls, owned_cards, locked_card_index, bool(modifiers.free_rerolls))

func _on_auction_card_requested(index: int) -> void:
	if state != "auction" or index < 0 or index >= rejected_cards.size() or gold < auction_price:
		return
	var card := rejected_cards[index]
	if int(owned_cards.get(card.id, 0)) >= int(card.max):
		return
	gold -= auction_price
	play_sound("auction")
	_apply_card(card)
	if _open_evolution_if_needed(card, "relic"):
		return
	_open_relic_or_finish()

func _on_auction_skip_requested() -> void:
	if state == "auction":
		_open_relic_or_finish()

func _open_evolution_if_needed(card: Dictionary, after: String) -> bool:
	var card_id := str(card.id)
	var evolutions := Rules.get_card_evolutions(card_id)
	if int(owned_cards.get(card_id, 0)) < 3 or evolutions.is_empty() or card_evolutions.has(card_id):
		return false
	pending_after_evolution = after
	pending_evolution_card_id = card_id
	state = "evolution"
	hud.show_evolutions(card, evolutions)
	return true

func _on_evolution_selected(index: int) -> void:
	if state != "evolution":
		return
	var card_id := pending_evolution_card_id
	var evolutions := Rules.get_card_evolutions(card_id)
	if card_id.is_empty() or index < 0 or index >= evolutions.size():
		return
	var evolution: Dictionary = evolutions[index]
	play_sound("upgrade")
	card_evolutions[card_id] = str(evolution.id)
	pending_evolution_card_id = ""
	_apply_evolution(evolution)
	if pending_after_evolution == "auction":
		_after_main_card()
	else:
		_open_relic_or_finish()

func _open_relic_or_finish() -> void:
	if pending_boss_relic:
		offered_relics = Rules.available_relics(owned_relics)
		if not offered_relics.is_empty():
			state = "relic"
			hud.show_relics(offered_relics)
			return
	_finalize_draft()

func _on_relic_selected(index: int) -> void:
	if state != "relic" or index < 0 or index >= offered_relics.size():
		return
	var relic := offered_relics[index]
	play_sound("relic")
	owned_relics[relic.id] = true
	if str(relic.effect) == "dragon_heart":
		modifiers.dragon_heart = true
	show_message("Reliquia obtida: %s." % str(relic.title), Color("#e0ad4f"), 3.5)
	_finalize_draft()

func _finalize_draft() -> void:
	hud.hide_cards()
	pending_boss_relic = false
	rejected_cards.clear()
	current_wave += 1
	var previous_routes := Rules.get_active_route_count(current_wave - 1)
	var new_routes := Rules.get_active_route_count(current_wave)
	world_art.active_routes = new_routes
	state = "prep"
	hud.update_synergies(categories)
	if new_routes > previous_routes:
		var faction: Dictionary = Rules.FACTIONS[faction_order[new_routes - 1]]
		show_message("Nova entrada aberta: %s avanca pela estrada." % str(faction.name), faction.color, 4.5)
	else:
		show_message("%s foi adicionada a estrategia." % pending_card_title, Color("#d8d1bd"), 2.8)

func _on_reroll_requested() -> void:
	if state != "draft" or (rerolls <= 0 and not bool(modifiers.free_rerolls)):
		return
	if bool(modifiers.free_rerolls):
		next_wave_enemy_hp_bonus += 0.05
	else:
		rerolls -= 1
	play_sound("reroll")
	if locked_card_index >= 0 and locked_card_index < offered_cards.size():
		var locked_card: Dictionary = offered_cards[locked_card_index]
		var replacement := Rules.draw_cards(rng, owned_cards, "", 3, [str(locked_card.id)])
		replacement.insert(mini(locked_card_index, replacement.size()), locked_card)
		offered_cards = replacement
	else:
		offered_cards = Rules.draw_cards(rng, owned_cards, "", 4)
	hud.show_cards(offered_cards, categories, rerolls, owned_cards, locked_card_index, bool(modifiers.free_rerolls))

func _enter_endless_mode() -> void:
	if state != "victory":
		return
	endless_mode = true
	run_finished = false
	state = "draft"
	endless_mutations = 1
	hud.hide_outcome()
	show_message("Infinito iniciado. Mutacao inimiga: +vida e +velocidade.", Color("#d06b67"), 4.5)
	_open_draft("rara")

func _apply_card(card: Dictionary) -> void:
	owned_cards[card.id] = int(owned_cards.get(card.id, 0)) + 1
	var category := str(card.category)
	var old_category_count := int(categories.get(category, 0))
	categories[category] = old_category_count + 1
	var value := float(card.value)
	match str(card.effect):
		"archer_damage": modifiers.archer_damage += value
		"archer_rate": modifiers.archer_rate += value
		"archer_split": modifiers.archer_split = true
		"bombard_damage": modifiers.bombard_damage += value
		"bombard_radius": modifiers.bombard_radius += value
		"bombard_burn": modifiers.bombard_burn += value
		"storm_damage": modifiers.storm_damage += value
		"storm_chain": modifiers.storm_chain += int(value)
		"storm_stun": modifiers.storm_stun += value
		"solar_damage": modifiers.solar_damage += value
		"solar_focus": modifiers.solar_focus += value
		"solar_split": modifiers.solar_split += int(value)
		"hero_damage": modifiers.hero_damage += value
		"hero_cooldown": modifiers.hero_cooldown = maxf(0.5, float(modifiers.hero_cooldown) - value)
		"hero_range": modifiers.hero_range += value
		"tower_income": modifiers.tower_income += int(value)
		"kill_gold": modifiers.kill_gold += int(value)
		"interest": modifiers.interest = minf(0.35, float(modifiers.interest) + value)
		"gold_now": gold += int(value)
		"core_attack": modifiers.core_attack = true
		"auction": modifiers.auction = true; auction_price = int(value)
		"free_rerolls": modifiers.free_rerolls = true
		"elite_spoils": modifiers.elite_spoils = true
		"full_refund": modifiers.full_refund = true
		"hero_insurance": modifiers.hero_insurance = true
		"risk_contract": modifiers.risk_contract = true
		"interest_per_100": modifiers.interest_per_100 = int(value)
		"archer_pierce": modifiers.archer_pierce_rank = int(owned_cards[card.id])
		"hunter_mark": modifiers.hunter_mark_rank = int(owned_cards[card.id])
		"armor_break": modifiers.armor_break_rank = int(owned_cards[card.id])
		"long_fuse": modifiers.long_fuse_rank = int(owned_cards[card.id])
		"storm_polarity": modifiers.storm_polarity_rank = int(owned_cards[card.id])
		"storm_overload": modifiers.storm_overload_rank = int(owned_cards[card.id])
		"storm_capacitor": modifiers.storm_capacitor_rank = int(owned_cards[card.id])
		"storm_grounding": modifiers.storm_grounding_rank = int(owned_cards[card.id])
		"solar_executor": modifiers.solar_executor_rank = int(owned_cards[card.id])
		"solar_mirrors": modifiers.solar_mirrors_rank = int(owned_cards[card.id])
		"static_field": modifiers.static_field = true
		"bounty_hunt": modifiers.bounty_hunt = true
		"fire_arrows": modifiers.fire_arrows = true
		"lightning_arrows": modifiers.lightning_arrows = true
		"command_line": modifiers.command_line = true
		"forced_march": modifiers.forced_march = true
	_apply_category_threshold(category, int(categories[category]))

func _apply_evolution(evolution: Dictionary) -> void:
	var value := float(evolution.value)
	match str(evolution.effect):
		"pierce_frequency": modifiers.pierce_frequency_bonus += int(value)
		"pierce_power": modifiers.pierce_target_bonus += 2
		"mark_cap": modifiers.mark_cap_bonus += value
		"shared_mark": modifiers.shared_hunter_mark = true
		"armor_break_power": modifiers.armor_break_power_bonus += value
		"armor_break_spread": modifiers.armor_break_spread = true
		"long_fuse_power": modifiers.long_fuse_power_bonus += value
		"long_fuse_speed": modifiers.long_fuse_normal_speed = true
		"polarity_power": modifiers.polarity_power_bonus += value
		"polarity_always": modifiers.polarity_always = true
		"overload_frequency": modifiers.overload_frequency_bonus += int(value)
		"overload_power": modifiers.overload_power_bonus += value
		"capacitor_frequency": modifiers.capacitor_frequency_bonus += int(value)
		"capacitor_chain": modifiers.capacitor_chain_bonus += int(value)
		"grounding_power": modifiers.grounding_power_bonus += value
		"grounding_slow": modifiers.grounding_slow = true
		"executor_threshold": modifiers.executor_threshold_bonus += value
		"executor_power": modifiers.executor_power_bonus += value
		"mirror_power": modifiers.mirror_power_bonus += value
		"mirror_range": modifiers.mirror_range_bonus += value
	show_message("Evolucao escolhida: %s." % str(evolution.title), Color("#e0ad4f"), 3.0)

func _apply_category_threshold(category: String, count: int) -> void:
	if count == 2:
		match category:
			"Disparos": modifiers.archer_rate *= 1.15
			"Cerco": modifiers.bombard_radius *= 1.15
			"Guardiao": modifiers.hero_damage *= 1.20
			"Realeza": modifiers.wave_bonus *= 1.25
			"Tempestade": modifiers.storm_chain += 1
			"Sagrado": modifiers.solar_range = 1.15
	elif count == 4:
		match category:
			"Disparos": modifiers.archer_split = true
			"Cerco": modifiers.bombard_burn += 5.0
			"Guardiao": modifiers.hero_cooldown *= 0.80
			"Realeza": modifiers.kill_gold += 3
			"Tempestade": modifiers.storm_stun += 0.32
			"Sagrado": modifiers.solar_split += 1

func _select_slot(index: int) -> void:
	selected_slot = index
	world_art.set_slot_state(selected_slot, hovered_slot)
	var slot: Dictionary = slots[index]
	if bool(slot.occupied) and is_instance_valid(slot.tower):
		for tower in towers:
			if is_instance_valid(tower): tower.set_selected(tower == slot.tower)
		_show_selected_tower()
	else:
		for tower in towers:
			if is_instance_valid(tower): tower.set_selected(false)
		var locked_until := int(slot.get("locked_until_wave", 0))
		hud.show_empty_slot(gold, current_wave <= locked_until, locked_until)

func _on_build_requested(tower_type: String) -> void:
	if state != "prep" or selected_slot < 0:
		return
	var slot: Dictionary = slots[selected_slot]
	if bool(slot.occupied) or current_wave <= int(slot.get("locked_until_wave", 0)) or not Rules.TOWERS.has(tower_type):
		return
	var cost := int(Rules.TOWERS[tower_type].cost)
	if gold < cost:
		return
	gold -= cost
	if int(modifiers.interest_per_100) > 0:
		interest_blocked_for_wave = true
	var tower := TowerScript.new()
	add_child(tower)
	tower.setup(self, tower_type, selected_slot, slot.position)
	towers.append(tower)
	slot.occupied = true
	slot.tower = tower
	slots[selected_slot] = slot
	world_art.slots = slots
	world_art.queue_redraw()
	play_sound("build")
	_select_slot(selected_slot)
	show_message("%s construida." % str(Rules.TOWERS[tower_type].name), Color("#d6b766"), 1.8)

func _on_upgrade_requested(branch: String) -> void:
	var tower := _selected_tower()
	if state != "prep" or not is_instance_valid(tower):
		return
	var cost := Rules.get_upgrade_cost(tower.tower_type, tower.level)
	if cost <= 0 or gold < cost:
		return
	if tower.level in [2, 4] and branch.is_empty():
		return
	gold -= cost
	tower.upgrade(branch)
	play_sound("upgrade")
	_show_selected_tower()
	show_message("A torre alcancou o nivel %d." % tower.level, Color("#d6b766"), 1.7)

func _on_sell_requested() -> void:
	var tower := _selected_tower()
	if state != "prep" or not is_instance_valid(tower):
		return
	var value := Rules.get_total_investment(tower.tower_type, tower.level) if bool(modifiers.full_refund) else Rules.get_sell_value(tower.tower_type, tower.level)
	gold += value
	var slot: Dictionary = slots[selected_slot]
	slot.occupied = false
	slot.tower = null
	if bool(modifiers.full_refund):
		slot.locked_until_wave = current_wave
	slots[selected_slot] = slot
	towers.erase(tower)
	tower.queue_free()
	play_sound("coins")
	world_art.slots = slots
	selected_slot = -1
	hud.hide_selection()
	world_art.set_slot_state(-1, hovered_slot)
	show_message("Torre vendida por %d ouro." % value, Color("#c8b884"), 1.8)

func _on_priority_requested() -> void:
	var tower := _selected_tower()
	if not is_instance_valid(tower):
		return
	tower.cycle_priority()
	play_sound("ui", 0.7)
	_show_selected_tower()

func _show_selected_tower() -> void:
	var tower := _selected_tower()
	if not is_instance_valid(tower):
		return
	var stats: Dictionary = tower.current_stats()
	hud.show_tower({
		"name": Rules.TOWERS[tower.tower_type].name,
		"level": tower.level,
		"branch": tower.branch,
		"mastery": tower.mastery,
		"damage": stats.damage,
		"range": stats.range,
		"cooldown": stats.cooldown,
		"upgrade_cost": Rules.get_upgrade_cost(tower.tower_type, tower.level),
		"sell_value": Rules.get_total_investment(tower.tower_type, tower.level) if bool(modifiers.full_refund) else Rules.get_sell_value(tower.tower_type, tower.level),
		"priority": tower.priority_name(),
		"branches": Rules.TOWERS[tower.tower_type].branches,
		"masteries": Rules.get_masteries(tower.tower_type, tower.branch),
	}, gold)

func _on_risk_contract_requested() -> void:
	if state != "prep" or not bool(modifiers.risk_contract):
		return
	risk_contract_active = not risk_contract_active
	play_sound("risk")
	show_message("Contrato de Risco %s." % ("ativado" if risk_contract_active else "cancelado"), Color("#d6b766"), 2.0)

func _on_revive_requested() -> void:
	if state != "combat" or hero.alive or not bool(modifiers.hero_insurance) or gold < 500:
		return
	gold -= 500
	hero.force_respawn()
	play_sound("revive")
	show_message("O Seguro do Heroi restaurou o defensor por 500 ouro.", Color("#8fca9b"), 3.0)

func _selected_tower() -> Node:
	if selected_slot < 0 or selected_slot >= slots.size():
		return null
	var tower: Variant = slots[selected_slot].tower
	return tower if is_instance_valid(tower) else null

func _slot_at(point: Vector2) -> int:
	for index in slots.size():
		if point.distance_to(slots[index].position) <= 34.0:
			return index
	return -1

func _on_ability_requested(index: int) -> void:
	if state != "combat" or not hero.alive:
		return
	if hero.class_id == "guardian" and index == 1:
		if hero.can_use_ability(1):
			targeting_ability = "charge"
			show_message("Clique no destino da Investida Real.", Color("#82bddd"), 3.0)
		return
	if hero.use_instant_ability(index):
		show_message(hero.ability_names()[index].trim_prefix("Q  ").trim_prefix("W  ").trim_prefix("R  ") + "!", Color("#e0c26d"), 1.5)

func _on_speed_selected(speed: int) -> void:
	if not bool(speed_unlocks.get(speed, false)):
		return
	simulation_speed = speed
	play_sound("ui", 0.65)
	if danger and speed > 1:
		simulation_speed = 1

func _update_danger() -> void:
	var was_danger := danger
	danger = false
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.distance_remaining() < 170.0:
			danger = true
			break
	if danger and not was_danger:
		play_sound("danger")
	if danger and simulation_speed > 1:
		simulation_speed = 1
		show_message("Perigo no trono: velocidade reduzida para 1x.", Color("#ef6b5c"), 3.0)
	elif danger and not was_danger:
		show_message("Um inimigo entrou na zona critica!", Color("#ef6b5c"), 2.2)

func _update_hud() -> void:
	if not is_instance_valid(hud) or not is_instance_valid(hero):
		return
	var state_text: String = str({
		"prep": "Preparacao",
		"combat": "Combate",
		"draft": "Conselho de guerra",
		"auction": "Leilao de guerra",
		"evolution": "Evolucao de carta",
		"relic": "Reliquia do comandante",
		"resolving": "Onda concluida",
		"victory": "Vitoria",
		"defeat": "Derrota",
	}.get(state, state))
	if threat_level > 0:
		state_text += " | Ameaca %d" % threat_level
	if state == "combat":
		state_text += " | %d +%d" % [enemies.size(), maxi(0, spawn_schedule.size() - spawn_index)]
	hud.update_status({
		"wave": current_wave, "gold": gold, "state": state, "state_text": state_text,
		"danger": danger, "hero_alive": hero.alive, "hero_hp": hero.hp,
		"hero_max_hp": hero.max_hp, "hero_respawn": hero.respawn_remaining,
		"hero_name": {"guardian": "GUARDIAO", "artificer": "ARTIFICE", "mage": "FEITICEIRO"}.get(hero.class_id, "HEROI"),
		"speed": simulation_speed, "speed_unlocks": speed_unlocks,
		"threat": threat_level,
		"wave_elapsed": wave_elapsed,
		"cooldowns": hero.cooldowns, "ability_names": hero.ability_names(),
		"ability_descriptions": hero.ability_descriptions(), "can_start": not towers.is_empty(),
		"risk_available": bool(modifiers.risk_contract), "risk_active": risk_contract_active,
		"revive_available": bool(modifiers.hero_insurance) and not hero.alive,
		"revive_affordable": gold >= 500,
	})

func _cleanup_arrays() -> void:
	# In Godot, a queued Node becomes an invalid Object before a typed filter can cast it.
	# Removing backwards preserves Array[Node] and avoids the runtime conversion error.
	for index in range(enemies.size() - 1, -1, -1):
		if not is_instance_valid(enemies[index]) or enemies[index].dead:
			enemies.remove_at(index)
	for index in range(projectiles.size() - 1, -1, -1):
		if not is_instance_valid(projectiles[index]) or projectiles[index].dead:
			projectiles.remove_at(index)
	for index in range(effects.size() - 1, -1, -1):
		if not is_instance_valid(effects[index]) or effects[index].dead:
			effects.remove_at(index)
	for index in range(towers.size() - 1, -1, -1):
		if not is_instance_valid(towers[index]):
			towers.remove_at(index)

func _step_combat_watchdog(real_delta: float) -> void:
	if state != "combat":
		return
	watchdog_sample_remaining -= real_delta
	if watchdog_sample_remaining > 0.0:
		return
	watchdog_sample_remaining = 1.0
	var signature := _combat_progress_signature()
	if signature == watchdog_signature:
		watchdog_stall_seconds += 1.0
	else:
		watchdog_signature = signature
		watchdog_stall_seconds = 0.0
	if watchdog_stall_seconds >= 6.0:
		_recover_stalled_combat(signature)

func _combat_progress_signature() -> String:
	var distance_bucket := 0
	var health_bucket := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead:
			distance_bucket += int(enemy.distance_remaining() / 12.0)
			health_bucket += int(maxf(0.0, enemy.hp) / 5.0)
	return "%d:%d:%d:%d:%d" % [spawn_index, enemies.size(), projectiles.size(), distance_bucket, health_bucket]

func _recover_stalled_combat(signature: String) -> void:
	watchdog_recoveries += 1
	_write_runtime_event("WATCHDOG wave=%d signature=%s elapsed=%.2f enemies=%d projectiles=%d" % [current_wave, signature, wave_elapsed, enemies.size(), projectiles.size()])
	for projectile in projectiles.duplicate():
		if is_instance_valid(projectile):
			projectile.expire()
	projectiles.clear()
	_cleanup_arrays()
	if spawn_index >= spawn_schedule.size() and enemies.is_empty():
		_finish_wave()
		return
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		enemy.stun_remaining = 0.0
		enemy.slow_remaining = 0.0
		enemy.slow_multiplier = 1.0
		if not is_finite(enemy.move_speed) or enemy.move_speed <= 0.0:
			enemy.move_speed = float(Rules.ENEMIES[enemy.kind].speed)
		enemy._advance_along_path(2.0)
	show_message("Combate recuperado automaticamente.", Color("#e0b750"), 3.0)
	watchdog_signature = ""
	watchdog_stall_seconds = 0.0

func _write_runtime_event(message: String) -> void:
	var path := "user://runtime.log"
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE
	var file := FileAccess.open(path, mode)
	if file == null:
		return
	file.seek_end()
	file.store_line("%s %s" % [Time.get_datetime_string_from_system(), message])

func _connect_hud() -> void:
	hud.start_wave_pressed.connect(start_wave)
	hud.speed_selected.connect(_on_speed_selected)
	hud.build_requested.connect(_on_build_requested)
	hud.upgrade_requested.connect(_on_upgrade_requested)
	hud.sell_requested.connect(_on_sell_requested)
	hud.priority_requested.connect(_on_priority_requested)
	hud.ability_requested.connect(_on_ability_requested)
	hud.card_selected.connect(_on_card_selected)
	hud.card_lock_requested.connect(_on_card_lock_requested)
	hud.reroll_requested.connect(_on_reroll_requested)
	hud.auction_card_requested.connect(_on_auction_card_requested)
	hud.auction_skip_requested.connect(_on_auction_skip_requested)
	hud.evolution_selected.connect(_on_evolution_selected)
	hud.relic_selected.connect(_on_relic_selected)
	hud.risk_contract_requested.connect(_on_risk_contract_requested)
	hud.revive_requested.connect(_on_revive_requested)
	hud.restart_requested.connect(func() -> void: restart_requested.emit())
	hud.menu_requested.connect(func() -> void: menu_requested.emit())
	hud.continue_requested.connect(_enter_endless_mode)

func _apply_starting_package() -> void:
	var layouts := {
		6: [[4, "archer", 3, "ranger"], [6, "bombard", 2, ""], [5, "storm", 2, ""], [0, "archer", 2, ""]],
		11: [[4, "archer", 3, "ranger"], [6, "bombard", 3, "mortar"], [5, "storm", 3, "lightning"], [0, "archer", 2, ""], [7, "storm", 3, "lightning"], [8, "bombard", 3, "mortar"], [9, "archer", 2, ""], [1, "solar", 2, ""]],
		16: [[4, "archer", 4, "ranger"], [6, "bombard", 3, "mortar"], [5, "storm", 3, "lightning"], [0, "archer", 3, "ranger"], [7, "storm", 3, "lightning"], [8, "bombard", 3, "mortar"], [9, "archer", 2, ""], [1, "solar", 3, "prism"], [10, "solar", 3, "prism"], [11, "bombard", 3, "mortar"], [12, "archer", 2, ""], [2, "storm", 2, ""], [13, "storm", 2, ""], [14, "solar", 2, ""]],
	}
	for item in layouts.get(starting_wave, []):
		_place_package_tower(int(item[0]), str(item[1]), int(item[2]), str(item[3]))
	gold = {6: 320, 11: 720, 16: 1280}.get(starting_wave, 180)
	var sequences := {
		"balanced": ["fletching", "black_powder", "storm_coils", "solar_lens", "royal_training", "tower_tithe", "rapid_volley", "wide_blast", "storm_echo", "white_flame", "battle_focus", "bounty_charter", "split_arrow", "burning_pitch", "holy_refraction"],
		"siege": ["black_powder", "wide_blast", "storm_coils", "tower_tithe", "burning_pitch", "storm_echo", "black_powder", "charged_air", "bounty_charter", "wide_blast", "storm_coils", "compound_treasury", "burning_pitch", "rapid_volley", "royal_training"],
		"arcane": ["storm_coils", "solar_lens", "royal_training", "tower_tithe", "storm_echo", "white_flame", "charged_air", "holy_refraction", "battle_focus", "compound_treasury", "solar_lens", "storm_coils", "long_watch", "solar_lens", "bounty_charter"],
	}
	var desired_cards := starting_wave - 1
	var sequence: Array = sequences.get(starting_package, sequences.balanced)
	var sequence_index := 0
	var applied := 0
	while applied < desired_cards and sequence_index < sequence.size() * 3:
		var card := _card_by_id(str(sequence[sequence_index % sequence.size()]))
		sequence_index += 1
		if card.is_empty() or int(owned_cards.get(card.id, 0)) >= int(card.max):
			continue
		_apply_card(card)
		applied += 1
	world_art.slots = slots
	world_art.queue_redraw()

func _place_package_tower(slot_index: int, tower_type: String, target_level: int, branch: String) -> void:
	if slot_index < 0 or slot_index >= slots.size() or bool(slots[slot_index].occupied):
		return
	var slot: Dictionary = slots[slot_index]
	var tower := TowerScript.new()
	add_child(tower)
	tower.setup(self, tower_type, slot_index, slot.position)
	while tower.level < target_level:
		tower.upgrade(branch if tower.level == 2 else "")
	towers.append(tower)
	slot.occupied = true
	slot.tower = tower
	slots[slot_index] = slot

func _card_by_id(card_id: String) -> Dictionary:
	for card in Rules.CARDS:
		if str(card.id) == card_id:
			return card
	return {}

func _apply_card_wave_modifiers() -> void:
	var speed_multiplier := 1.0
	if bool(modifiers.forced_march):
		speed_multiplier *= 1.12
	if bool(modifiers.dragon_heart):
		speed_multiplier *= 1.10
	for index in spawn_schedule.size():
		var entry: Dictionary = spawn_schedule[index]
		entry.speed_scale = float(entry.get("speed_scale", 1.0)) * speed_multiplier
		entry.hp_scale = float(entry.get("hp_scale", 1.0)) * (1.0 + next_wave_enemy_hp_bonus)
		spawn_schedule[index] = entry
	next_wave_enemy_hp_bonus = 0.0
	wave_risk_bonus_active = risk_contract_active
	risk_contract_active = false
	if wave_risk_bonus_active:
		var sources: Array[Dictionary] = []
		for entry in spawn_schedule:
			if not bool(Rules.ENEMIES[str(entry.kind)].get("boss", false)):
				sources.append(entry)
		var extra_count := ceili(spawn_schedule.size() * 0.25)
		for offset in extra_count:
			if sources.is_empty():
				break
			var duplicate: Dictionary = sources[offset % sources.size()].duplicate()
			duplicate.at = float(duplicate.at) + 0.18 + floori(float(offset) / sources.size()) * 0.11
			spawn_schedule.append(duplicate)
	if bool(modifiers.bounty_hunt):
		var candidates: Array[int] = []
		for index in spawn_schedule.size():
			if not bool(Rules.ENEMIES[str(spawn_schedule[index].kind)].get("boss", false)):
				candidates.append(index)
		if not candidates.is_empty():
			var bounty_index := candidates[rng.randi_range(0, candidates.size() - 1)]
			var bounty_entry: Dictionary = spawn_schedule[bounty_index]
			bounty_entry.hp_scale = float(bounty_entry.hp_scale) * 1.75
			bounty_entry.bounty = true
			spawn_schedule[bounty_index] = bounty_entry
	spawn_schedule.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.at) < float(right.at))

func _apply_threat_to_schedule() -> void:
	if threat_level <= 0 and endless_mutations <= 0:
		return
	var hp_multiplier := 1.0 + threat_level * 0.14 + endless_mutations * 0.10
	var speed_multiplier := 1.0 + threat_level * 0.025 + endless_mutations * 0.015
	var additions: Array[Dictionary] = []
	var non_boss_seen := 0
	var fallback_reinforcement: Dictionary = {}
	for index in spawn_schedule.size():
		var entry: Dictionary = spawn_schedule[index]
		entry.hp_scale = float(entry.get("hp_scale", 1.0)) * hp_multiplier
		entry.speed_scale = float(entry.get("speed_scale", 1.0)) * speed_multiplier
		var is_boss: bool = bool(Rules.ENEMIES[str(entry.kind)].get("boss", false))
		if threat_level >= 4 and is_boss:
			entry.hp_scale *= 1.45
		spawn_schedule[index] = entry
		if is_boss:
			continue
		non_boss_seen += 1
		fallback_reinforcement = entry
		if threat_level >= 3 and non_boss_seen % 7 == 0:
			var duplicate := entry.duplicate()
			duplicate.at = float(entry.at) + 0.22
			duplicate.hp_scale *= 0.82
			additions.append(duplicate)
	if threat_level >= 3 and additions.is_empty() and not fallback_reinforcement.is_empty():
		var reinforcement := fallback_reinforcement.duplicate()
		reinforcement.at = float(fallback_reinforcement.at) + 0.22
		reinforcement.hp_scale *= 0.82
		additions.append(reinforcement)
	spawn_schedule.append_array(additions)
	spawn_schedule.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.at) < float(right.at))

func _build_map_data() -> void:
	routes = [
		PackedVector2Array([Vector2(640, -38), Vector2(640, 94), Vector2(535, 160), Vector2(535, 270), Vector2(640, 332), Vector2(640, 360)]),
		PackedVector2Array([Vector2(1318, 360), Vector2(1145, 360), Vector2(1080, 255), Vector2(920, 255), Vector2(700, 360), Vector2(640, 360)]),
		PackedVector2Array([Vector2(640, 758), Vector2(640, 625), Vector2(760, 565), Vector2(760, 475), Vector2(660, 405), Vector2(640, 360)]),
		PackedVector2Array([Vector2(-38, 360), Vector2(135, 360), Vector2(205, 465), Vector2(370, 465), Vector2(580, 370), Vector2(640, 360)]),
	]
	var positions := [
		Vector2(495, 285), Vector2(785, 285), Vector2(495, 435), Vector2(785, 435),
		Vector2(535, 92), Vector2(748, 145), Vector2(430, 225),
		Vector2(1135, 260), Vector2(1005, 390), Vector2(865, 175),
		Vector2(745, 620), Vector2(535, 585), Vector2(850, 515),
		Vector2(140, 260), Vector2(275, 510), Vector2(395, 365),
	]
	for index in positions.size():
		slots.append({"position": positions[index], "occupied": false, "tower": null, "route": maxi(0, (index - 4) / 3 + 1), "locked_until_wave": 0})
