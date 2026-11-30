extends Node2D

signal killed(enemy: Node, reward: int)
signal reached_throne(enemy: Node)
signal split_requested(enemy: Node, child_kind: String, count: int)
signal summon_requested(enemy: Node, child_kind: String)

const Rules = preload("res://scripts/game_rules.gd")

var kind := "soldier"
var data: Dictionary = {}
var game: Node
var path: PackedVector2Array = PackedVector2Array()
var path_index := 1
var route_index := 0
var max_hp := 1.0
var hp := 1.0
var move_speed := 50.0
var reward := 0
var collision_radius := 12.0
var hero: Node
var dead := false
var stun_remaining := 0.0
var burn_remaining := 0.0
var burn_damage := 0.0
var ranged_cooldown := 0.0
var attack_flash := 0.0
var visual_time := 0.0
var total_path_length := 1.0
var shield_hp := 0.0
var max_shield_hp := 0.0
var revived := false
var blink_used := false
var summons_left := 0
var summon_cooldown := 4.5
var flying := false
var slow_remaining := 0.0
var slow_multiplier := 1.0
var vulnerability_remaining := 0.0
var vulnerability_amount := 0.0
var resolve := 0.0
var resolve_immunity_remaining := 0.0
var conductive_stacks := 0
var storm_hits := 0
var bounty_marked := false
var hunter_marks: Dictionary = {}

func setup(game_reference: Node, enemy_kind: String, route: PackedVector2Array, hero_reference: Node, health_scale: float = 1.0, speed_scale: float = 1.0, route_id: int = 0) -> void:
	game = game_reference
	kind = enemy_kind
	data = Rules.ENEMIES[kind]
	path = route
	hero = hero_reference
	route_index = route_id
	max_hp = float(data.hp) * health_scale
	hp = max_hp
	move_speed = float(data.speed) * speed_scale
	reward = int(data.gold)
	collision_radius = float(data.radius)
	shield_hp = float(data.get("shield", 0.0)) * health_scale
	max_shield_hp = shield_hp
	flying = bool(data.get("flying", false))
	summons_left = 4 if bool(data.get("boss", false)) else 2
	global_position = path[0]
	total_path_length = 0.0
	for index in range(1, path.size()):
		total_path_length += path[index - 1].distance_to(path[index])
	queue_redraw()

func setup_at(game_reference: Node, enemy_kind: String, route: PackedVector2Array, hero_reference: Node, position_value: Vector2, next_path_index: int, health_scale: float, speed_scale: float, route_id: int) -> void:
	setup(game_reference, enemy_kind, route, hero_reference, health_scale, speed_scale, route_id)
	global_position = position_value
	path_index = clampi(next_path_index, 1, path.size() - 1)

func step(delta: float) -> void:
	if dead:
		return
	visual_time += delta
	if bool(data.get("boss", false)):
		if resolve_immunity_remaining > 0.0:
			resolve_immunity_remaining = maxf(0.0, resolve_immunity_remaining - delta)
			if resolve_immunity_remaining <= 0.0:
				resolve = 45.0
		else:
			resolve = maxf(0.0, resolve - delta * 8.0)
	if slow_remaining > 0.0:
		slow_remaining = maxf(0.0, slow_remaining - delta)
		if slow_remaining <= 0.0: slow_multiplier = 1.0
	if vulnerability_remaining > 0.0:
		vulnerability_remaining = maxf(0.0, vulnerability_remaining - delta)
		if vulnerability_remaining <= 0.0: vulnerability_amount = 0.0
	attack_flash = maxf(0.0, attack_flash - delta)
	ranged_cooldown = maxf(0.0, ranged_cooldown - delta)
	if burn_remaining > 0.0:
		burn_remaining = maxf(0.0, burn_remaining - delta)
		take_damage(burn_damage * delta)
		if dead:
			return
	if stun_remaining > 0.0:
		stun_remaining = maxf(0.0, stun_remaining - delta)
		queue_redraw()
		return
	if bool(data.get("blinks", false)) and not blink_used and progress_ratio() >= 0.46:
		blink_used = true
		_advance_along_path(95.0)
	if data.has("summons") and summons_left > 0:
		summon_cooldown -= delta
		if summon_cooldown <= 0.0 and progress_ratio() > 0.12 and progress_ratio() < 0.84:
			summons_left -= 1
			summon_cooldown = 5.8
			summon_requested.emit(self, str(data.summons))
	_try_ranged_attack()
	var haste: float = game.enemy_speed_multiplier(self) if is_instance_valid(game) else 1.0
	_advance_along_path(move_speed * haste * slow_multiplier * delta)
	queue_redraw()

func take_damage(amount: float, ignores_shield: bool = false) -> void:
	if dead or amount <= 0.0:
		return
	amount *= 1.0 + vulnerability_amount
	if shield_hp > 0.0 and not ignores_shield:
		var absorbed := minf(shield_hp, amount)
		shield_hp -= absorbed
		amount -= absorbed
		if amount <= 0.0:
			queue_redraw()
			return
	hp -= amount
	if hp <= 0.0:
		if bool(data.get("revives", false)) and not revived:
			revived = true
			hp = max_hp * 0.42
			stun_remaining = 1.35
			queue_redraw()
			return
		dead = true
		if data.has("split_kind"):
			split_requested.emit(self, str(data.split_kind), int(data.get("split_count", 2)))
		killed.emit(self, reward)
		queue_free()
	else:
		queue_redraw()

func apply_stun(duration: float) -> void:
	if not bool(data.get("boss", false)):
		stun_remaining = maxf(stun_remaining, duration)
		return
	if resolve_immunity_remaining > 0.0:
		return
	var duration_multiplier := lerpf(0.50, 0.15, resolve / 100.0)
	stun_remaining = maxf(stun_remaining, duration * duration_multiplier)
	resolve = minf(100.0, resolve + maxf(20.0, duration * 30.0))
	if resolve >= 100.0:
		stun_remaining = 0.0
		resolve_immunity_remaining = 4.0

func apply_burn(damage_per_second: float, duration: float) -> void:
	burn_damage = maxf(burn_damage, damage_per_second)
	burn_remaining = maxf(burn_remaining, duration)

func apply_slow(multiplier: float, duration: float) -> void:
	if flying:
		return
	slow_multiplier = minf(slow_multiplier, clampf(multiplier, 0.25, 1.0))
	slow_remaining = maxf(slow_remaining, duration)

func apply_vulnerability(amount: float, duration: float) -> void:
	vulnerability_amount = maxf(vulnerability_amount, amount)
	vulnerability_remaining = maxf(vulnerability_remaining, duration)

func add_conductive(amount: int = 1) -> void:
	conductive_stacks = mini(6, conductive_stacks + amount)
	queue_redraw()

func consume_conductive() -> int:
	var consumed := conductive_stacks
	conductive_stacks = 0
	queue_redraw()
	return consumed

func hunter_mark_bonus(source_id: int, rank: int, shared: bool, extra_cap: float) -> float:
	if rank <= 0:
		return 0.0
	var key := 0 if shared else source_id
	var current := float(hunter_marks.get(key, 0.0))
	var caps := [0.0, 0.14, 0.22, 0.30]
	var increments := [0.0, 0.02, 0.025, 0.03]
	hunter_marks[key] = minf(float(caps[rank]) + extra_cap, current + float(increments[rank]))
	return current

func distance_remaining() -> float:
	if dead or path_index >= path.size():
		return 0.0
	var remaining := global_position.distance_to(path[path_index])
	for index in range(path_index + 1, path.size()):
		remaining += path[index - 1].distance_to(path[index])
	return remaining

func progress_ratio() -> float:
	return clampf(1.0 - distance_remaining() / total_path_length, 0.0, 1.0)

func _advance_along_path(distance_to_move: float) -> void:
	var remaining_move := distance_to_move
	while remaining_move > 0.0 and path_index < path.size():
		var target := path[path_index]
		var segment_distance := global_position.distance_to(target)
		if segment_distance <= remaining_move:
			global_position = target
			remaining_move -= segment_distance
			path_index += 1
		else:
			global_position = global_position.move_toward(target, remaining_move)
			remaining_move = 0.0
	if path_index >= path.size() and not dead:
		dead = true
		reached_throne.emit(self)
		queue_free()

func _try_ranged_attack() -> void:
	if not bool(data.get("ranged", false)) or ranged_cooldown > 0.0:
		return
	if not is_instance_valid(hero) or not hero.is_alive():
		return
	var attack_range := 245.0 if kind != "commander" else 290.0
	if global_position.distance_to(hero.global_position) > attack_range:
		return
	var damage := 10.0
	if bool(data.get("boss", false)): damage = 19.0
	if bool(data.get("burns_hero", false)): damage += 5.0
	if is_instance_valid(game): damage *= 1.0 + game.threat_level * 0.08
	hero.take_damage(damage)
	ranged_cooldown = 1.65 if bool(data.get("boss", false)) else 2.4
	attack_flash = 0.16
	queue_redraw()

func _draw() -> void:
	if data.is_empty():
		return
	if _uses_3d_visuals():
		_draw_3d_indicators()
		return
	var bob := sin(visual_time * 6.0 + global_position.x * 0.01) * 1.5
	draw_set_transform(Vector2(0.0, bob))
	draw_circle(Vector2(2.0, 7.0), collision_radius + 2.0, Color(0.04, 0.04, 0.03, 0.35))
	draw_circle(Vector2.ZERO, collision_radius + 2.5, Color("#302b27"))
	draw_circle(Vector2.ZERO, collision_radius, data.color)
	match kind:
		"soldier":
			draw_rect(Rect2(-collision_radius - 4.0, -7.0, 7.0, 15.0), Color("#68737b"), true)
			draw_line(Vector2(3.0, -8.0), Vector2(9.0, 8.0), Color("#d2c6a4"), 2.5)
		"scout":
			draw_colored_polygon(PackedVector2Array([Vector2(-9, 4), Vector2(0, -13), Vector2(9, 4)]), Color("#80583f"))
			draw_circle(Vector2.ZERO, 5.0, Color("#d6bc8b"))
		"crossbow":
			draw_line(Vector2(-9, -7), Vector2(9, 7), Color("#d8c28f"), 2.5)
			draw_line(Vector2(-9, 7), Vector2(9, -7), Color("#d8c28f"), 2.5)
		"commander":
			draw_circle(Vector2.ZERO, collision_radius - 5.0, Color("#b5484d"))
			draw_colored_polygon(PackedVector2Array([Vector2(-11, -15), Vector2(-6, -26), Vector2(0, -17), Vector2(7, -27), Vector2(12, -14)]), Color("#e0b750"))
			draw_arc(Vector2.ZERO, collision_radius + 6.0, 0.0, TAU, 32, Color("#e0b750"), 3.0)
		_:
			var faction := str(data.get("faction", ""))
			match faction:
				"wild":
					draw_colored_polygon(PackedVector2Array([Vector2(-10, 7), Vector2(0, -15), Vector2(11, 7)]), Color("#665034"))
				"undead":
					draw_circle(Vector2(-4, -3), 2.5, Color("#b7e0c8"))
					draw_circle(Vector2(4, -3), 2.5, Color("#b7e0c8"))
					draw_line(Vector2(-7, 7), Vector2(7, -7), Color("#d1ccb0"), 2.0)
				"conclave":
					draw_colored_polygon(PackedVector2Array([Vector2(0, -15), Vector2(13, 10), Vector2(-13, 10)]), Color(0.38, 0.12, 0.24, 0.8))
					draw_circle(Vector2.ZERO, 4.0, Color("#d0789b"))
				"draconic":
					draw_colored_polygon(PackedVector2Array([Vector2(-10, -7), Vector2(-18, -17), Vector2(-4, -12)]), Color("#d09a62"))
					draw_colored_polygon(PackedVector2Array([Vector2(10, -7), Vector2(18, -17), Vector2(4, -12)]), Color("#d09a62"))
			if bool(data.get("boss", false)):
				draw_arc(Vector2.ZERO, collision_radius + 6.0, 0.0, TAU, 32, Color("#e0b750"), 3.0)
	if flying:
		draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-collision_radius - 12, -8), Vector2(-collision_radius - 5, 10)]), Color(data.color, 0.68))
		draw_colored_polygon(PackedVector2Array([Vector2(6, 0), Vector2(collision_radius + 12, -8), Vector2(collision_radius + 5, 10)]), Color(data.color, 0.68))
	if stun_remaining > 0.0:
		draw_arc(Vector2.ZERO, collision_radius + 7.0, 0.0, TAU, 18, Color("#8fd9e8"), 3.0)
	if burn_remaining > 0.0:
		draw_circle(Vector2(0, -collision_radius - 5), 4.0 + sin(visual_time * 11.0), Color("#ef7c36"))
	if slow_remaining > 0.0:
		draw_arc(Vector2.ZERO, collision_radius + 5.0, 0.0, TAU, 20, Color("#83c6d8"), 2.0)
	if vulnerability_remaining > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -collision_radius - 9), Vector2(5, -collision_radius - 2), Vector2(0, -collision_radius + 1), Vector2(-5, -collision_radius - 2)]), Color("#d86f9d"))
	if conductive_stacks > 0:
		draw_arc(Vector2.ZERO, collision_radius + 9.0, -1.8, 1.4, 12, Color("#9ee7f4"), 2.0)
		for index in conductive_stacks:
			draw_circle(Vector2(-7.5 + index * 3.0, collision_radius + 7.0), 1.4, Color("#d8fbff"))
	if bounty_marked:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -collision_radius - 20), Vector2(7, -collision_radius - 11), Vector2(0, -collision_radius - 7), Vector2(-7, -collision_radius - 11)]), Color("#f1c451"))
	if attack_flash > 0.0 and is_instance_valid(hero):
		draw_line(Vector2.ZERO, to_local(hero.global_position), Color("#e6c77a"), 2.0)
	draw_set_transform(Vector2.ZERO)
	var bar_width := collision_radius * 2.2
	var bar_position := Vector2(-bar_width * 0.5, -collision_radius - 11.0)
	draw_rect(Rect2(bar_position, Vector2(bar_width, 4.0)), Color("#281d1d"), true)
	draw_rect(Rect2(bar_position, Vector2(bar_width * clampf(hp / max_hp, 0.0, 1.0), 4.0)), Color("#cf4f4f"), true)
	if max_shield_hp > 0.0 and shield_hp > 0.0:
		draw_rect(Rect2(bar_position + Vector2(0, -5), Vector2(bar_width, 3.0)), Color("#1f2f3c"), true)
		draw_rect(Rect2(bar_position + Vector2(0, -5), Vector2(bar_width * shield_hp / max_shield_hp, 3.0)), Color("#79a9c9"), true)
	if bool(data.get("boss", false)):
		var resolve_position := bar_position + Vector2(0, 7)
		draw_rect(Rect2(resolve_position, Vector2(bar_width, 3.0)), Color("#231f2a"), true)
		var resolve_color := Color("#f0c56a") if resolve_immunity_remaining <= 0.0 else Color("#eee3c1")
		draw_rect(Rect2(resolve_position, Vector2(bar_width * resolve / 100.0, 3.0)), resolve_color, true)


func _uses_3d_visuals() -> bool:
	return is_instance_valid(game) and is_instance_valid(game.presentation) and bool(game.presentation.has_3d_visuals())


func _draw_3d_indicators() -> void:
	draw_circle(Vector2(2.0, 8.0), collision_radius + 2.0, Color(0.04, 0.04, 0.03, 0.38))
	draw_arc(Vector2.ZERO, collision_radius + 2.5, 0.0, TAU, 24, Color(data.color, 0.72), 2.0)
	if bool(data.get("boss", false)):
		draw_arc(Vector2.ZERO, collision_radius + 7.0, 0.0, TAU, 32, Color("#e0b750"), 3.0)
	if flying:
		draw_arc(Vector2.ZERO, collision_radius + 10.0, -2.7, -0.45, 14, Color(data.color, 0.7), 2.0)
		draw_arc(Vector2.ZERO, collision_radius + 10.0, 0.45, 2.7, 14, Color(data.color, 0.7), 2.0)
	if stun_remaining > 0.0:
		draw_arc(Vector2.ZERO, collision_radius + 7.0, 0.0, TAU, 18, Color("#8fd9e8"), 3.0)
	if burn_remaining > 0.0:
		draw_circle(Vector2(0, -collision_radius - 5), 4.0 + sin(visual_time * 11.0), Color("#ef7c36"))
	if slow_remaining > 0.0:
		draw_arc(Vector2.ZERO, collision_radius + 5.0, 0.0, TAU, 20, Color("#83c6d8"), 2.0)
	if vulnerability_remaining > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -collision_radius - 9), Vector2(5, -collision_radius - 2), Vector2(0, -collision_radius + 1), Vector2(-5, -collision_radius - 2)]), Color("#d86f9d"))
	if conductive_stacks > 0:
		draw_arc(Vector2.ZERO, collision_radius + 9.0, -1.8, 1.4, 12, Color("#9ee7f4"), 2.0)
	if bounty_marked:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -collision_radius - 20), Vector2(7, -collision_radius - 11), Vector2(0, -collision_radius - 7), Vector2(-7, -collision_radius - 11)]), Color("#f1c451"))
	var bar_width := collision_radius * 2.2
	var bar_position := Vector2(-bar_width * 0.5, -collision_radius - 11.0)
	draw_rect(Rect2(bar_position, Vector2(bar_width, 4.0)), Color("#281d1d"), true)
	draw_rect(Rect2(bar_position, Vector2(bar_width * clampf(hp / max_hp, 0.0, 1.0), 4.0)), Color("#cf4f4f"), true)
	if max_shield_hp > 0.0 and shield_hp > 0.0:
		draw_rect(Rect2(bar_position + Vector2(0, -5), Vector2(bar_width, 3.0)), Color("#1f2f3c"), true)
		draw_rect(Rect2(bar_position + Vector2(0, -5), Vector2(bar_width * shield_hp / max_shield_hp, 3.0)), Color("#79a9c9"), true)
