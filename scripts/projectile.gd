extends Node2D

var game: Node
var target: Node
var target_position := Vector2.ZERO
var velocity := 520.0
var payload: Dictionary = {}
var projectile_kind := "arrow"
var dead := false
var trail: Array[Vector2] = []
var lifetime := 0.0

func setup(game_reference: Node, start: Vector2, target_reference: Node, kind: String, hit_payload: Dictionary) -> void:
	game = game_reference
	global_position = start
	target = target_reference
	projectile_kind = kind
	payload = hit_payload
	if is_instance_valid(target):
		target_position = target.global_position
	match projectile_kind:
		"arrow", "hero": velocity = 610.0
		"storm": velocity = 920.0
		"solar": velocity = 1150.0
		"soul": velocity = 720.0
		"frost": velocity = 680.0
		"dragon_storm": velocity = 860.0
		"dragon_fire": velocity = 470.0
		_: velocity = 360.0
	velocity *= float(payload.get("velocity_multiplier", 1.0))
	queue_redraw()

func step(delta: float) -> void:
	if dead:
		return
	lifetime += delta
	if lifetime >= 6.0 or not target_position.is_finite():
		expire()
		return
	if is_instance_valid(target) and not target.dead:
		target_position = target.global_position
	elif projectile_kind != "bomb":
		dead = true
		queue_free()
		return
	trail.push_front(global_position)
	if trail.size() > 5:
		trail.pop_back()
	var travel := velocity * delta
	if global_position.distance_to(target_position) <= travel + 5.0:
		global_position = target_position
		dead = true
		game.resolve_projectile(self, target if is_instance_valid(target) else null)
		queue_free()
		return
	global_position = global_position.move_toward(target_position, travel)
	queue_redraw()

func expire() -> void:
	if dead:
		return
	dead = true
	queue_free()

func _draw() -> void:
	if projectile_kind == "bomb":
		draw_circle(Vector2.ZERO, 7.0, Color("#2c2722"))
		draw_circle(Vector2(-2, -2), 3.0, Color("#cb7142"))
	elif projectile_kind in ["storm", "dragon_storm"]:
		var storm_direction := (target_position - global_position).normalized()
		draw_line(-storm_direction * 12.0, storm_direction * 8.0, Color("#a9e5f2"), 6.0 if projectile_kind == "dragon_storm" else 4.0)
		draw_circle(Vector2.ZERO, 4.0, Color("#e5f9ff"))
	elif projectile_kind == "solar":
		var solar_direction := (target_position - global_position).normalized()
		draw_line(-solar_direction * 16.0, solar_direction * 10.0, Color("#ffe78a"), 5.0)
		draw_line(-solar_direction * 12.0, solar_direction * 8.0, Color("#fff8d0"), 2.0)
	elif projectile_kind == "soul":
		draw_circle(Vector2.ZERO, 6.0, Color("#9ad6b2"))
		draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 14, Color(0.55, 0.35, 0.68, 0.8), 2.0)
	elif projectile_kind == "frost":
		draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(6, 5), Vector2(-6, 5)]), Color("#c5edf5"))
	elif projectile_kind == "dragon_fire":
		draw_circle(Vector2.ZERO, 9.0, Color("#ef7c36"))
		draw_circle(Vector2(-3, -2), 4.0, Color("#ffe080"))
	else:
		var direction := (target_position - global_position).normalized()
		draw_line(-direction * 9.0, direction * 7.0, Color("#eed9a3") if projectile_kind == "arrow" else Color("#f3c969"), 3.0)
		draw_circle(direction * 7.0, 2.5, Color("#f6e4b8"))
	for index in trail.size():
		var local_point := to_local(trail[index])
		var alpha := 0.18 * (1.0 - float(index) / maxf(1.0, trail.size()))
		draw_circle(local_point, 2.0, Color(0.95, 0.72, 0.34, alpha))
