extends Node2D

var kind := "impact"
var maximum_radius := 50.0
var duration := 0.45
var elapsed := 0.0
var dead := false

func setup(position_value: Vector2, effect_kind: String, radius_value: float) -> void:
	global_position = position_value
	kind = effect_kind
	maximum_radius = radius_value
	if kind == "judgement": duration = 0.85
	queue_redraw()

func step(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration:
		dead = true
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var progress := clampf(elapsed / duration, 0.0, 1.0)
	var radius := lerpf(8.0, maximum_radius, ease(progress, 0.55))
	var alpha := 1.0 - progress
	match kind:
		"explosion":
			draw_circle(Vector2.ZERO, radius, Color(0.92, 0.39, 0.16, alpha * 0.34))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.72, 0.3, alpha), 4.0)
		"quake":
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.69, 0.78, 0.82, alpha), 6.0)
			for angle in range(0, 360, 45):
				draw_line(Vector2.from_angle(deg_to_rad(angle)) * radius * 0.45, Vector2.from_angle(deg_to_rad(angle)) * radius, Color(0.75, 0.68, 0.5, alpha), 3.0)
		"charge":
			draw_circle(Vector2.ZERO, radius, Color(0.34, 0.62, 0.82, alpha * 0.28))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.62, 0.82, 0.95, alpha), 4.0)
		"judgement":
			draw_circle(Vector2.ZERO, radius, Color(0.94, 0.74, 0.25, alpha * 0.18))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.98, 0.86, 0.46, alpha), 7.0)
		"caltrops":
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.78, 0.62, 0.35, alpha), 3.0)
			for angle in range(0, 360, 30):
				var point := Vector2.from_angle(deg_to_rad(angle)) * radius * 0.72
				draw_line(point - Vector2(3, 3), point + Vector2(3, 3), Color(0.85, 0.82, 0.72, alpha), 2.0)
		"overclock":
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.92, 0.65, 0.24, alpha), 5.0)
			draw_arc(Vector2.ZERO, radius * 0.72, -progress * TAU, TAU - progress * TAU, 32, Color(1.0, 0.83, 0.44, alpha), 3.0)
		"frost":
			draw_circle(Vector2.ZERO, radius, Color(0.35, 0.72, 0.86, alpha * 0.18))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.58, 0.88, 0.96, alpha), 4.0)
		"curse":
			draw_circle(Vector2.ZERO, radius, Color(0.52, 0.20, 0.56, alpha * 0.16))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.82, 0.42, 0.76, alpha), 4.0)
		_:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.95, 0.87, 0.65, alpha), 3.0)
