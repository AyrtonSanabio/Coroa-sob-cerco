extends Node2D

const Rules = preload("res://scripts/game_rules.gd")

var game: Node
var tower_type := "archer"
var slot_index := -1
var level := 1
var branch := ""
var mastery := ""
var target_priority_index := 0
var attack_cooldown := 0.0
var attack_count := 0
var souls := 0
var selected := false
var recoil := 0.0
var visual_time := 0.0
var focus_target_id := 0
var focus_multiplier := 1.0
var temporary_remaining := -1.0

func setup(game_reference: Node, type_id: String, build_slot: int, position_value: Vector2) -> void:
	game = game_reference
	tower_type = type_id
	slot_index = build_slot
	global_position = position_value
	queue_redraw()

func setup_temporary(game_reference: Node, type_id: String, position_value: Vector2, lifetime: float) -> void:
	setup(game_reference, type_id, -1, position_value)
	temporary_remaining = lifetime
	level = 3
	branch = "lightning" if type_id == "storm" else "ranger"

func step(delta: float) -> void:
	if temporary_remaining >= 0.0:
		temporary_remaining -= delta
		if temporary_remaining <= 0.0:
			queue_free()
			return
	visual_time += delta
	recoil = maxf(0.0, recoil - delta * 5.0)
	if tower_type == "banner":
		queue_redraw()
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if attack_cooldown <= 0.0:
		var target := _select_target()
		if is_instance_valid(target):
			_attack(target)
	queue_redraw()

func upgrade(selected_branch: String = "") -> void:
	if level >= 5:
		return
	level += 1
	if level == 3:
		branch = selected_branch
	elif level == 5:
		mastery = selected_branch
	queue_redraw()

func cycle_priority() -> void:
	target_priority_index = (target_priority_index + 1) % Rules.PRIORITIES.size()

func priority_name() -> String:
	return Rules.PRIORITIES[target_priority_index]

func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()

func current_stats() -> Dictionary:
	var stats := Rules.get_tower_stats(tower_type, level, branch, mastery)
	match tower_type:
		"archer":
			stats.damage *= float(game.modifiers.archer_damage)
			stats.cooldown /= float(game.modifiers.archer_rate)
		"bombard":
			stats.damage *= float(game.modifiers.bombard_damage)
			stats.splash *= float(game.modifiers.bombard_radius)
			stats.burn += float(game.modifiers.bombard_burn)
		"storm":
			stats.damage *= float(game.modifiers.storm_damage)
			stats.chain_count += int(game.modifiers.storm_chain)
			stats.stun += float(game.modifiers.storm_stun)
		"solar":
			stats.damage *= float(game.modifiers.solar_damage)
			stats.range *= float(game.modifiers.solar_range)
			stats.focus_growth += float(game.modifiers.solar_focus)
			stats.split_count += int(game.modifiers.solar_split)
		"crypt":
			stats.damage *= 1.0 + minf(10.0, souls) * 0.035
		"frost":
			pass
		"dragon_roost":
			pass
	if tower_type != "banner":
		var support: Dictionary = game.tower_support_for(self)
		stats.damage *= float(support.damage)
		stats.cooldown /= float(support.rate)
	if is_instance_valid(game.hero):
		stats.cooldown /= game.hero.tower_rate_multiplier(global_position)
	return stats

func on_enemy_killed(enemy: Node) -> void:
	if tower_type != "crypt" or not is_instance_valid(enemy):
		return
	if global_position.distance_to(enemy.global_position) <= float(current_stats().range):
		souls = mini(18 if mastery == "ossuary" else 12, souls + 1)
		queue_redraw()

func _select_target() -> Node:
	var stats := current_stats()
	var candidates: Array[Node] = []
	for enemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) <= float(stats.range):
			if tower_type in ["bombard", "frost"] and enemy.flying:
				continue
			candidates.append(enemy)
	if candidates.is_empty():
		return null
	var best := candidates[0]
	for candidate in candidates:
		match target_priority_index:
			0:
				if candidate.distance_remaining() < best.distance_remaining(): best = candidate
			1:
				if candidate.distance_remaining() > best.distance_remaining(): best = candidate
			2:
				if candidate.hp > best.hp: best = candidate
			3:
				if candidate.hp < best.hp: best = candidate
	return best

func _attack(target: Node) -> void:
	var stats := current_stats()
	var damage := float(stats.damage)
	attack_count += 1
	var is_boss := bool(target.data.get("boss", false))
	if is_boss:
		damage *= float(stats.boss_damage)
	if tower_type == "solar":
		if target.get_instance_id() == focus_target_id:
			focus_multiplier = minf(3.2, focus_multiplier + float(stats.focus_growth))
		else:
			focus_target_id = target.get_instance_id()
			focus_multiplier = 1.0
		var mirror_rank := int(game.modifiers.solar_mirrors_rank)
		if mirror_rank > 0:
			focus_multiplier = maxf(focus_multiplier, game.solar_shared_focus(self, focus_target_id))
		damage *= focus_multiplier
		var executor_rank := int(game.modifiers.solar_executor_rank)
		if executor_rank > 0:
			var threshold := 0.25 + float(game.modifiers.executor_threshold_bonus)
			if target.hp / target.max_hp <= threshold:
				damage *= 1.0 + [0.0, 0.25, 0.45, 0.65][executor_rank] + float(game.modifiers.executor_power_bonus)
	if tower_type == "frost" and target.slow_remaining > 0.0 and branch == "crystal":
		damage *= 1.60 if level >= 4 else 1.35
	if tower_type == "crypt" and souls > 0:
		damage *= 1.0 + minf(5.0, souls) * 0.08
		souls -= 1
	var long_fuse_rank := int(game.modifiers.long_fuse_rank) if tower_type == "bombard" else 0
	if long_fuse_rank > 0:
		damage *= 1.0 + [0.0, 0.20, 0.35, 0.50][long_fuse_rank] + float(game.modifiers.long_fuse_power_bonus)
	if tower_type == "storm" and is_boss and int(game.modifiers.storm_grounding_rank) > 0:
		damage *= 1.0 + [0.0, 0.20, 0.32, 0.45][int(game.modifiers.storm_grounding_rank)] + float(game.modifiers.grounding_power_bonus)
	if float(stats.crit_chance) > 0.0 and game.rng.randf() < float(stats.crit_chance):
		damage *= 1.9
	var payload := {
		"damage": damage,
		"splash": float(stats.splash),
		"burn": float(stats.burn),
		"stun": float(stats.stun),
		"slow": float(stats.slow),
		"slow_duration": float(stats.slow_duration),
		"vulnerability": float(stats.vulnerability),
		"vulnerability_duration": float(stats.vulnerability_duration),
		"source": tower_type,
		"source_tower_id": get_instance_id(),
		"velocity_multiplier": 1.0 if long_fuse_rank <= 0 or bool(game.modifiers.long_fuse_normal_speed) else 0.58,
		"electric": tower_type == "storm" or (tower_type == "dragon_roost" and branch == "storm_dragon"),
	}
	if tower_type == "storm" and is_boss and int(game.modifiers.storm_grounding_rank) > 0:
		payload.stun = 0.0
		if bool(game.modifiers.grounding_slow):
			payload.slow = 0.72
			payload.slow_duration = 2.5
	if tower_type in ["storm", "dragon_roost"] and (tower_type == "storm" or branch == "storm_dragon"):
		payload.conductive = bool(game.modifiers.static_field) or tower_type == "dragon_roost"
	if tower_type == "bombard":
		payload.detonate_conductive = bool(game.modifiers.static_field)
		var armor_rank := int(game.modifiers.armor_break_rank)
		if armor_rank > 0:
			payload.vulnerability = [0.0, 0.10, 0.15, 0.20][armor_rank] + float(game.modifiers.armor_break_power_bonus)
			payload.vulnerability_duration = 3.0
	if tower_type == "archer":
		payload.hunter_mark_rank = int(game.modifiers.hunter_mark_rank)
		payload.electrify_chance = 0.25 if bool(game.modifiers.lightning_arrows) else 0.0
		payload.spread_fire = bool(game.modifiers.fire_arrows)
	var projectile_kind: String = str({
		"archer": "arrow", "bombard": "bomb", "storm": "storm", "solar": "solar",
		"crypt": "soul", "frost": "frost", "dragon_roost": "dragon_storm" if branch == "storm_dragon" else "dragon_fire",
	}.get(tower_type, "arrow"))
	game.spawn_projectile(global_position, target, projectile_kind, payload)
	game.play_sound(projectile_kind)
	if tower_type == "archer" and bool(game.modifiers.archer_split):
		var secondary := _secondary_target(target, float(stats.range))
		if is_instance_valid(secondary):
			var split_payload := payload.duplicate()
			split_payload.damage = damage * 0.45
			game.spawn_projectile(global_position, secondary, "arrow", split_payload)
	var pierce_count := int(stats.pierce_count)
	if tower_type == "archer" and int(game.modifiers.archer_pierce_rank) > 0:
		var pierce_frequency := 4 - int(game.modifiers.pierce_frequency_bonus)
		if attack_count % maxi(2, pierce_frequency) == 0:
			pierce_count += int(game.modifiers.archer_pierce_rank) + int(game.modifiers.pierce_target_bonus)
			_attack_piercing(target, payload, pierce_count, [0.0, 0.65, 0.78, 0.90][int(game.modifiers.archer_pierce_rank)])
	elif pierce_count > 0:
		_attack_piercing(target, payload, pierce_count, 0.82)
	var capacitor_triggered := false
	var chain_count := int(stats.chain_count)
	if tower_type == "storm" and int(game.modifiers.storm_capacitor_rank) > 0:
		var capacitor_frequency := 9 - int(game.modifiers.storm_capacitor_rank) - int(game.modifiers.capacitor_frequency_bonus)
		capacitor_triggered = attack_count % maxi(3, capacitor_frequency) == 0
		if capacitor_triggered:
			chain_count += int(game.modifiers.storm_capacitor_rank) + int(game.modifiers.capacitor_chain_bonus)
	if tower_type == "storm" or (tower_type == "dragon_roost" and branch == "storm_dragon"):
		_attack_chain(target, payload, chain_count)
	elif tower_type == "solar" and int(stats.split_count) > 0:
		_attack_solar_splits(target, payload, int(stats.split_count))
	elif tower_type == "crypt" and int(stats.split_count) > 0:
		_attack_solar_splits(target, payload, int(stats.split_count))
	attack_cooldown = float(stats.cooldown)
	if capacitor_triggered:
		attack_cooldown = 0.05
	recoil = 1.0

func _attack_piercing(primary: Node, payload: Dictionary, count: int, damage_ratio: float) -> void:
	var candidates: Array[Node] = []
	for enemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy != primary and enemy.route_index == primary.route_index:
			if global_position.distance_to(enemy.global_position) <= float(current_stats().range):
				candidates.append(enemy)
	candidates.sort_custom(func(left: Node, right: Node) -> bool: return left.distance_remaining() < right.distance_remaining())
	for index in mini(count, candidates.size()):
		var pierce_payload := payload.duplicate()
		pierce_payload.damage = float(payload.damage) * pow(damage_ratio, index + 1)
		game.spawn_projectile(global_position, candidates[index], str({"solar": "solar", "archer": "arrow"}.get(tower_type, "arrow")), pierce_payload)

func _attack_chain(primary: Node, payload: Dictionary, count: int) -> void:
	var previous := primary
	var visited: Array[int] = [primary.get_instance_id()]
	for jump in count:
		var next_target: Node
		var best_distance := 125.0
		for enemy in game.enemies:
			if not is_instance_valid(enemy) or enemy.dead or enemy.get_instance_id() in visited:
				continue
			var distance: float = previous.global_position.distance_to(enemy.global_position)
			if distance < best_distance:
				best_distance = distance
				next_target = enemy
		if not is_instance_valid(next_target):
			break
		var chain_payload := payload.duplicate()
		chain_payload.damage = float(payload.damage) * pow(0.78, jump + 1)
		game.spawn_projectile(previous.global_position, next_target, "storm", chain_payload)
		visited.append(next_target.get_instance_id())
		previous = next_target

func _attack_solar_splits(primary: Node, payload: Dictionary, count: int) -> void:
	var emitted := 0
	for enemy in game.enemies:
		if emitted >= count:
			break
		if is_instance_valid(enemy) and not enemy.dead and enemy != primary and global_position.distance_to(enemy.global_position) <= float(current_stats().range):
			var split_payload := payload.duplicate()
			split_payload.damage = float(payload.damage) * 0.55
			game.spawn_projectile(global_position, enemy, "solar", split_payload)
			emitted += 1

func _secondary_target(primary: Node, attack_range: float) -> Node:
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy != primary and not enemy.dead and global_position.distance_to(enemy.global_position) <= attack_range:
			return enemy
	return null

func _draw() -> void:
	var definition: Dictionary = Rules.TOWERS[tower_type]
	if selected:
		var stats := current_stats()
		draw_circle(Vector2.ZERO, float(stats.range), Color(0.86, 0.72, 0.35, 0.07))
		draw_arc(Vector2.ZERO, float(stats.range), 0.0, TAU, 80, Color(0.86, 0.72, 0.35, 0.46), 2.0)
	if _uses_3d_visuals():
		draw_circle(Vector2(3, 8), 24.0, Color(0.03, 0.025, 0.02, 0.38))
		draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, Color(definition.color, 0.78), 2.5)
		for index in level:
			draw_circle(Vector2(-9.0 + index * 6.0, 30.0), 2.0, Color("#e0b750"))
		if level >= 5:
			draw_arc(Vector2.ZERO, 31.0, 0.0, TAU, 32, Color("#f2d77d"), 2.0)
		if temporary_remaining >= 0.0:
			draw_arc(Vector2.ZERO, 34.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(temporary_remaining / 14.0, 0.0, 1.0), 32, Color("#f0c766"), 3.0)
		return
	draw_circle(Vector2(3, 7), 27.0, Color(0.05, 0.04, 0.03, 0.32))
	draw_circle(Vector2.ZERO, 25.0, Color("#3e3830"))
	draw_circle(Vector2.ZERO, 21.0, Color("#8c8069"))
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		var point := Vector2.from_angle(angle) * 22.0
		draw_rect(Rect2(point - Vector2(5, 5), Vector2(10, 10)), Color("#a99b7f"), true)
	if tower_type == "archer":
		draw_circle(Vector2.ZERO, 13.0, definition.color)
		draw_line(Vector2(-9, 9), Vector2(9, -9), Color("#e2c38f"), 3.0)
		draw_arc(Vector2.ZERO, 11.0, -1.1, 1.1, 16, Color("#3e2d21"), 2.0)
		if branch == "ballista":
			draw_line(Vector2(-17, 0), Vector2(17, 0), Color("#39271b"), 5.0)
		elif branch == "ranger":
			draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 24, Color("#75a16f"), 3.0)
	elif tower_type == "bombard":
		draw_circle(Vector2.ZERO, 14.0, definition.color)
		var barrel_offset := Vector2(0, -8.0 - recoil * 4.0)
		draw_rect(Rect2(barrel_offset - Vector2(5, 14), Vector2(10, 24)), Color("#332b28"), true)
		if branch == "mortar":
			draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 24, Color("#d1814e"), 3.0)
		elif branch == "trebuchet":
			draw_line(Vector2(-15, 12), Vector2(14, -16), Color("#5e3e26"), 5.0)
	elif tower_type == "storm":
		draw_circle(Vector2.ZERO, 14.0, definition.color)
		for angle in range(0, 360, 120):
			var start := Vector2.from_angle(deg_to_rad(angle + visual_time * 25.0)) * 5.0
			var finish := Vector2.from_angle(deg_to_rad(angle + 35.0 + visual_time * 25.0)) * 17.0
			draw_line(start, finish, Color("#b1e0ef"), 2.5)
		if branch == "thunder_bell":
			draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 24, Color("#d4bd72"), 4.0)
	elif tower_type == "solar":
		draw_circle(Vector2.ZERO, 15.0, definition.color)
		draw_circle(Vector2.ZERO, 8.0 + sin(visual_time * 5.0) * 2.0, Color("#fff0a6"))
		for angle in range(0, 360, 90):
			draw_line(Vector2.from_angle(deg_to_rad(angle)) * 10.0, Vector2.from_angle(deg_to_rad(angle)) * 19.0, Color("#efd373"), 3.0)
		if branch == "prism":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -19), Vector2(15, 10), Vector2(-15, 10)]), Color(0.9, 0.85, 0.55, 0.45))
	elif tower_type == "crypt":
		draw_circle(Vector2.ZERO, 15.0, definition.color)
		draw_colored_polygon(PackedVector2Array([Vector2(-12, 11), Vector2(0, -18), Vector2(12, 11)]), Color("#4c3e5e"))
		draw_circle(Vector2(0, -3), 5.0, Color("#b9e1bd"))
		for index in mini(6, souls):
			var soul_point := Vector2.from_angle(visual_time + TAU * index / 6.0) * 18.0
			draw_circle(soul_point, 2.5, Color("#9ad6b2"))
	elif tower_type == "banner":
		draw_line(Vector2(-7, 18), Vector2(-7, -20), Color("#5a4028"), 5.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-5, -18), Vector2(17, -12), Vector2(-5, 1)]), definition.color)
		draw_circle(Vector2(-7, -22), 4.0, Color("#e0b750"))
		if branch == "royal_mint":
			draw_circle(Vector2(9, -8), 5.0, Color("#efca5e"))
	elif tower_type == "frost":
		draw_circle(Vector2.ZERO, 15.0, definition.color)
		for angle in range(0, 360, 60):
			draw_line(Vector2.ZERO, Vector2.from_angle(deg_to_rad(angle)) * 19.0, Color("#d7f4fa"), 2.5)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -15), Vector2(9, 7), Vector2(-9, 7)]), Color("#bce9f2"))
	else:
		draw_circle(Vector2.ZERO, 15.0, definition.color)
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 8), Vector2(-22, -10), Vector2(-5, -5)]), Color("#d27a45"))
		draw_colored_polygon(PackedVector2Array([Vector2(15, 8), Vector2(22, -10), Vector2(5, -5)]), Color("#d27a45"))
		draw_circle(Vector2(0, -5), 7.0, Color("#722d27"))
		if branch == "storm_dragon":
			draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 20, Color("#9edbea"), 3.0)
	for index in level:
		draw_circle(Vector2(-9.0 + index * 6.0, 30.0), 2.0, Color("#e0b750"))
	if level >= 5:
		draw_arc(Vector2.ZERO, 31.0, 0.0, TAU, 32, Color("#f2d77d"), 2.0)
	if temporary_remaining >= 0.0:
		draw_arc(Vector2.ZERO, 34.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(temporary_remaining / 14.0, 0.0, 1.0), 32, Color("#f0c766"), 3.0)


func _uses_3d_visuals() -> bool:
	return is_instance_valid(game) and is_instance_valid(game.presentation) and bool(game.presentation.has_3d_visuals())
