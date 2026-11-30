extends Node2D

signal died
signal respawned

var game: Node
var class_id := "guardian"
var destination := Vector2.ZERO
var max_hp := 180.0
var hp := 180.0
var move_speed := 235.0
var attack_range := 155.0
var attack_cooldown := 0.0
var cooldowns := [0.0, 0.0, 0.0]
var alive := true
var respawn_remaining := 0.0
var moving := false
var visual_time := 0.0
var attack_flash := 0.0
var artificer_boost_remaining := 0.0

func setup(game_reference: Node, start_position: Vector2, selected_class: String = "guardian") -> void:
	game = game_reference
	class_id = selected_class
	match class_id:
		"artificer":
			max_hp = 145.0
			move_speed = 245.0
			attack_range = 185.0
		"mage":
			max_hp = 125.0
			move_speed = 250.0
			attack_range = 205.0
		_:
			max_hp = 180.0
			move_speed = 235.0
			attack_range = 155.0
	hp = max_hp
	global_position = start_position
	destination = start_position
	queue_redraw()

func step(delta: float) -> void:
	visual_time += delta
	if not alive:
		respawn_remaining = maxf(0.0, respawn_remaining - delta)
		if respawn_remaining <= 0.0:
			alive = true
			hp = max_hp
			global_position = game.hero_spawn_position
			destination = global_position
			respawned.emit()
			game.play_sound("revive")
			game.show_message("O Guardiao retornou ao trono.", Color("#8fca9b"))
		queue_redraw()
		return
	attack_flash = maxf(0.0, attack_flash - delta)
	artificer_boost_remaining = maxf(0.0, artificer_boost_remaining - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	for index in cooldowns.size():
		cooldowns[index] = maxf(0.0, cooldowns[index] - delta)
	moving = global_position.distance_to(destination) > 4.0
	if moving:
		global_position = global_position.move_toward(destination, move_speed * delta)
	else:
		global_position = destination
		_try_auto_attack()
	queue_redraw()

func set_destination(point: Vector2) -> void:
	if not alive:
		return
	destination = game.clamp_hero_position(point)

func is_alive() -> bool:
	return alive

func take_damage(amount: float) -> void:
	if not alive:
		return
	var reduction := 0.35 if class_id == "guardian" and not moving else 0.10 if class_id == "artificer" and not moving else 0.0
	hp -= amount * (1.0 - reduction)
	if hp <= 0.0:
		alive = false
		respawn_remaining = 8.0
		died.emit()
		game.play_sound("hero_down")
		game.show_message("O Guardiao caiu. Retorno em 8 segundos.", Color("#d2695f"))
	queue_redraw()

func can_use_ability(index: int) -> bool:
	return alive and index >= 0 and index < cooldowns.size() and cooldowns[index] <= 0.0

func ability_names() -> Array[String]:
	match class_id:
		"artificer": return ["Q  CRAVOS", "W  SOBRECARGA", "R  MAQUINA DE GUERRA"]
		"mage": return ["Q  CAMPO GELIDO", "W  MALDICAO", "R  CHUVA DE METEOROS"]
		_: return ["Q  GOLPE SISMICO", "W  INVESTIDA REAL", "R  JULGAMENTO"]

func ability_base_cooldowns() -> Array[float]:
	match class_id:
		"artificer": return [9.0, 15.0, 44.0]
		"mage": return [10.0, 16.0, 46.0]
		_: return [8.0, 12.0, 42.0]

func ability_descriptions() -> Array[String]:
	var damage_multiplier := float(game.modifiers.hero_damage)
	var cooldown_multiplier := float(game.modifiers.hero_cooldown)
	match class_id:
		"artificer":
			return [
				"CRAVOS\nCausa %.0f de dano em um raio de 135.\nReduz a velocidade de inimigos terrestres em 52%% por 6s.\nRecarga atual: %.1fs." % [24.0 * damage_multiplier, 9.0 * cooldown_multiplier],
				"SOBRECARGA\nDurante 8s, torres em um raio de 205 atacam 65%% mais rapido.\nA aura passiva do Artifice concede 22%% fora da Sobrecarga.\nRecarga atual: %.1fs." % [15.0 * cooldown_multiplier],
				"MAQUINA DE GUERRA\nCria uma Torre da Tempestade temporaria de nivel 3 por 14s.\nEla surge ao lado do Artifice e usa a especializacao Relampejante.\nRecarga atual: %.1fs." % [44.0 * cooldown_multiplier],
			]
		"mage":
			return [
				"CAMPO GELIDO\nCausa %.0f de dano em um raio de 175.\nReduz a velocidade de inimigos terrestres em 48%% por 5,5s.\nRecarga atual: %.1fs." % [36.0 * damage_multiplier, 10.0 * cooldown_multiplier],
				"MALDICAO\nInimigos em um raio de 245 recebem 34%% mais dano por 8s.\nAfeta unidades terrestres, voadoras e chefes.\nRecarga atual: %.1fs." % [16.0 * cooldown_multiplier],
				"CHUVA DE METEOROS\nAtinge todos os inimigos do mapa por %.0f de dano.\nAplica 12 de dano por segundo durante 4s: %.0f de dano total por alvo.\nRecarga atual: %.1fs." % [145.0 * damage_multiplier, 193.0 * damage_multiplier, 46.0 * cooldown_multiplier],
			]
		_:
			return [
				"GOLPE SISMICO\nCausa %.0f de dano em um raio de 100.\nAtordoa inimigos terrestres por 1,15s; chefes usam Determinacao.\nRecarga atual: %.1fs." % [52.0 * damage_multiplier, 8.0 * cooldown_multiplier],
				"INVESTIDA REAL\nAvanca ate 245 de distancia em direcao ao clique.\nCausa %.0f de dano num corredor de 42 e atordoa terrestres por 0,9s.\nRecarga atual: %.1fs." % [44.0 * damage_multiplier, 12.0 * cooldown_multiplier],
				"JULGAMENTO\nCausa %.0f de dano em um raio de 260.\nAtordoa por 2,2s e tambem atinge unidades voadoras.\nRecarga atual: %.1fs." % [115.0 * damage_multiplier, 42.0 * cooldown_multiplier],
			]

func use_instant_ability(index: int) -> bool:
	match class_id:
		"artificer":
			match index:
				0: return _use_caltrops()
				1: return _use_overclock()
				2: return _use_war_machine()
		"mage":
			match index:
				0: return _use_frost_field()
				1: return _use_curse()
				2: return _use_meteor_rain()
		"guardian":
			if index == 0: return use_quake()
			if index == 2: return use_judgement()
	return false

func use_quake() -> bool:
	if not can_use_ability(0):
		return false
	var damage := 52.0 * float(game.modifiers.hero_damage)
	for enemy in game.enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead and not enemy.flying and global_position.distance_to(enemy.global_position) <= 100.0:
			enemy.take_damage(damage)
			if is_instance_valid(enemy): enemy.apply_stun(1.15)
	cooldowns[0] = 8.0 * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "quake", 105.0)
	game.play_sound("quake")
	return true

func use_charge(point: Vector2) -> bool:
	if not can_use_ability(1):
		return false
	var destination_point: Vector2 = game.clamp_hero_position(point)
	var start := global_position
	var direction := destination_point - start
	if direction.length() > 245.0:
		destination_point = start + direction.normalized() * 245.0
	for enemy in game.enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead and not enemy.flying and _distance_to_segment(enemy.global_position, start, destination_point) <= 42.0:
			enemy.take_damage(44.0 * float(game.modifiers.hero_damage))
			if is_instance_valid(enemy): enemy.apply_stun(0.9)
	global_position = destination_point
	destination = destination_point
	cooldowns[1] = 12.0 * float(game.modifiers.hero_cooldown)
	game.spawn_effect(destination_point, "charge", 58.0)
	game.play_sound("hero_charge")
	return true

func use_judgement() -> bool:
	if not can_use_ability(2):
		return false
	for enemy in game.enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) <= 260.0:
			enemy.take_damage(115.0 * float(game.modifiers.hero_damage))
			if is_instance_valid(enemy): enemy.apply_stun(2.2)
	cooldowns[2] = 42.0 * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "judgement", 265.0)
	game.play_sound("hero_judgement")
	return true

func cooldown_fraction(index: int) -> float:
	var bases := ability_base_cooldowns()
	return clampf(cooldowns[index] / (bases[index] * float(game.modifiers.hero_cooldown)), 0.0, 1.0)

func tower_rate_multiplier(tower_position: Vector2) -> float:
	if not alive:
		return 1.0
	var distance := global_position.distance_to(tower_position)
	var multiplier := 1.0
	if class_id == "artificer" and distance <= 205.0:
		multiplier *= 1.65 if artificer_boost_remaining > 0.0 else 1.22
	if bool(game.modifiers.command_line) and distance <= 185.0:
		multiplier *= 1.22
	return multiplier

func force_respawn() -> void:
	if alive:
		return
	alive = true
	hp = max_hp
	respawn_remaining = 0.0
	global_position = game.hero_spawn_position
	destination = global_position
	respawned.emit()
	queue_redraw()

func _use_caltrops() -> bool:
	if not can_use_ability(0): return false
	for enemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) <= 135.0:
			enemy.take_damage(24.0 * float(game.modifiers.hero_damage))
			if is_instance_valid(enemy): enemy.apply_slow(0.48, 6.0)
	cooldowns[0] = ability_base_cooldowns()[0] * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "caltrops", 140.0)
	game.play_sound("hero_trap")
	return true

func _use_overclock() -> bool:
	if not can_use_ability(1): return false
	artificer_boost_remaining = 8.0
	cooldowns[1] = ability_base_cooldowns()[1] * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "overclock", 210.0)
	game.play_sound("hero_overclock")
	return true

func _use_war_machine() -> bool:
	if not can_use_ability(2): return false
	game.spawn_temporary_tower(global_position + Vector2(35, 0), "storm", 14.0)
	cooldowns[2] = ability_base_cooldowns()[2] * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "overclock", 240.0)
	game.play_sound("hero_overclock")
	return true

func _use_frost_field() -> bool:
	if not can_use_ability(0): return false
	for enemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) <= 175.0:
			enemy.take_damage(36.0 * float(game.modifiers.hero_damage))
			if is_instance_valid(enemy): enemy.apply_slow(0.52, 5.5)
	cooldowns[0] = ability_base_cooldowns()[0] * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "frost", 180.0)
	game.play_sound("hero_frost")
	return true

func _use_curse() -> bool:
	if not can_use_ability(1): return false
	for enemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) <= 245.0:
			enemy.apply_vulnerability(0.34, 8.0)
	cooldowns[1] = ability_base_cooldowns()[1] * float(game.modifiers.hero_cooldown)
	game.spawn_effect(global_position, "curse", 250.0)
	game.play_sound("hero_curse")
	return true

func _use_meteor_rain() -> bool:
	if not can_use_ability(2): return false
	for enemy in game.enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.take_damage(145.0 * float(game.modifiers.hero_damage))
			if is_instance_valid(enemy): enemy.apply_burn(12.0, 4.0)
			game.spawn_effect(enemy.global_position, "explosion", 55.0)
	cooldowns[2] = ability_base_cooldowns()[2] * float(game.modifiers.hero_cooldown)
	game.play_sound("meteor")
	return true

func _try_auto_attack() -> void:
	if attack_cooldown > 0.0:
		return
	var current_range := attack_range + float(game.modifiers.hero_range)
	var target: Node
	var best_remaining := INF
	for enemy in game.enemies:
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) <= current_range:
			if enemy.distance_remaining() < best_remaining:
				best_remaining = enemy.distance_remaining()
				target = enemy
	if not is_instance_valid(target):
		return
	var base_damage := 24.0 if class_id == "guardian" else 18.0 if class_id == "artificer" else 21.0
	var payload := {
		"damage": base_damage * float(game.modifiers.hero_damage),
		"splash": 28.0 if class_id == "mage" else 0.0, "burn": 0.0, "stun": 0.0, "source": "hero",
	}
	game.spawn_projectile(global_position, target, "hero", payload)
	game.play_sound("arrow" if class_id == "guardian" else "storm" if class_id == "artificer" else "soul", 0.6)
	attack_cooldown = 0.82 if class_id == "guardian" else 0.66 if class_id == "artificer" else 0.96
	attack_flash = 0.12

func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	if segment.length_squared() <= 0.001:
		return point.distance_to(start)
	var projection := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * projection)

func _draw() -> void:
	if not alive:
		draw_circle(Vector2.ZERO, 18.0, Color(0.75, 0.74, 0.7, 0.18))
		draw_arc(Vector2.ZERO, 22.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - respawn_remaining / 8.0), 28, Color("#e0b750"), 3.0)
		return
	if _uses_3d_visuals():
		draw_circle(Vector2(3, 10), 19.0, Color(0.03, 0.03, 0.025, 0.36))
		if not moving:
			draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 28, Color(0.38, 0.68, 0.87, 0.62), 2.0)
		var model_bar_position := Vector2(-24, -35)
		draw_rect(Rect2(model_bar_position, Vector2(48, 5)), Color("#241d1d"), true)
		draw_rect(Rect2(model_bar_position, Vector2(48.0 * clampf(hp / max_hp, 0.0, 1.0), 5)), Color("#62a06c"), true)
		return
	var bob := sin(visual_time * 8.0) * (1.5 if moving else 0.5)
	draw_set_transform(Vector2(0, bob))
	draw_circle(Vector2(3, 9), 20.0, Color(0.03, 0.03, 0.025, 0.35))
	draw_circle(Vector2.ZERO, 19.0, Color("#2e3440"))
	var class_color := Color("#365878") if class_id == "guardian" else Color("#8a6339") if class_id == "artificer" else Color("#654e8a")
	draw_colored_polygon(PackedVector2Array([Vector2(-13, 13), Vector2(-9, -10), Vector2(0, -20), Vector2(9, -10), Vector2(13, 13)]), class_color)
	draw_circle(Vector2(0, -7), 8.0, Color("#d8bd91"))
	if class_id == "guardian":
		draw_rect(Rect2(-16, -2, 9, 19), Color("#aeb6bd"), true)
		draw_line(Vector2(8, -11), Vector2(15, 13), Color("#e6d5ad"), 3.0)
	elif class_id == "artificer":
		draw_circle(Vector2(-10, 5), 7.0, Color("#d6a65c"))
		draw_arc(Vector2(-10, 5), 10.0, 0.0, TAU, 12, Color("#5b4731"), 3.0)
		draw_line(Vector2(7, -8), Vector2(16, 9), Color("#d6a65c"), 4.0)
	else:
		draw_circle(Vector2(-11, 3), 8.0, Color("#a987d1"))
		draw_arc(Vector2(-11, 3), 11.0, 0.0, TAU, 18, Color("#d4bbef"), 2.0)
		draw_line(Vector2(9, -13), Vector2(14, 14), Color("#c6a7e8"), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -18), Vector2(-2, -27), Vector2(2, -19), Vector2(7, -28), Vector2(9, -17)]), Color("#e0b750"))
	if not moving:
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 28, Color(0.38, 0.68, 0.87, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO)
	var bar_position := Vector2(-24, -35)
	draw_rect(Rect2(bar_position, Vector2(48, 5)), Color("#241d1d"), true)
	draw_rect(Rect2(bar_position, Vector2(48.0 * clampf(hp / max_hp, 0.0, 1.0), 5)), Color("#62a06c"), true)


func _uses_3d_visuals() -> bool:
	return is_instance_valid(game) and is_instance_valid(game.presentation) and bool(game.presentation.has_3d_visuals())
