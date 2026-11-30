extends Node2D

const FOREST_TEXTURE := preload("res://assets/textures/surfaces/forest_floor.jpg")
const STONE_TEXTURE := preload("res://assets/textures/surfaces/stone_wall_02.jpg")
const WOOD_TEXTURE := preload("res://assets/textures/surfaces/wood_floor.jpg")

var routes: Array[PackedVector2Array] = []
var slots: Array[Dictionary] = []
var active_routes := 1
var selected_slot := -1
var hovered_slot := -1
var danger_pulse := 0.0
var visual_time := 0.0
var route_labels: Array[String] = []
var route_colors: Array[Color] = []


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func setup(route_data: Array[PackedVector2Array], slot_data: Array[Dictionary], labels: Array[String] = [], colors: Array[Color] = []) -> void:
	routes = route_data
	slots = slot_data
	route_labels = labels
	route_colors = colors
	queue_redraw()

func step(delta: float, danger: bool) -> void:
	visual_time += delta
	danger_pulse = move_toward(danger_pulse, 1.0 if danger else 0.0, delta * 3.5)
	queue_redraw()

func set_slot_state(selected: int, hovered: int) -> void:
	selected_slot = selected
	hovered_slot = hovered
	queue_redraw()

func _draw() -> void:
	_draw_ground()
	_draw_routes()
	_draw_gates()
	_draw_build_slots()
	_draw_castle_and_king()
	_draw_border()

func _draw_ground() -> void:
	draw_texture_rect(FOREST_TEXTURE, Rect2(0, 0, 1280, 720), true, Color(0.34, 0.47, 0.36, 0.72))
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.035, 0.09, 0.06, 0.68), true)
	for x in range(25, 1280, 58):
		for y in range(28, 720, 58):
			var offset: float = sin(float(x * 13 + y * 7)) * 8.0
			var color: Color = Color(0.13, 0.24, 0.17, 0.42) if int((x + y) / 58.0) % 2 == 0 else Color(0.10, 0.20, 0.14, 0.36)
			draw_circle(Vector2(x + offset, y - offset * 0.4), 13.0 + fmod(absf(offset), 7.0), color)
	var grove_points: Array[Vector2] = [Vector2(120, 110), Vector2(1080, 120), Vector2(130, 590), Vector2(1110, 600), Vector2(325, 90), Vector2(930, 650)]
	for point: Vector2 in grove_points:
		draw_circle(point, 48.0, Color(0.12, 0.24, 0.16, 0.68))
		draw_circle(point + Vector2(8, -6), 31.0, Color(0.16, 0.31, 0.21, 0.72))
		for angle in range(0, 360, 60):
			var twig: Vector2 = point + Vector2.from_angle(deg_to_rad(angle)) * 45.0
			draw_line(point, twig, Color("#15251c"), 5.0)

func _draw_routes() -> void:
	for route_index in routes.size():
		var route: PackedVector2Array = routes[route_index]
		var active: bool = route_index < active_routes
		var edge_color: Color = Color("#42392e") if active else Color("#2b302a")
		var road_color: Color = Color("#75624a") if active else Color("#3c443b")
		draw_polyline(route, edge_color, 76.0, true)
		draw_polyline(route, road_color, 64.0, true)
		draw_polyline(route, Color(0.78, 0.68, 0.51, 0.13) if active else Color(0.4, 0.45, 0.4, 0.08), 4.0, true)

func _draw_gates() -> void:
	for route_index in routes.size():
		var start: Vector2 = routes[route_index][0]
		var inward: Vector2 = (routes[route_index][1] - start).normalized()
		var tangent: Vector2 = inward.rotated(PI * 0.5)
		var center: Vector2 = start + inward * 28.0
		var active: bool = route_index < active_routes
		var stone: Color = Color("#8f806b") if active else Color("#505a50")
		draw_line(center - tangent * 38.0, center + tangent * 38.0, Color("#302b26"), 18.0)
		draw_line(center - tangent * 36.0, center + tangent * 36.0, stone, 12.0)
		if not active:
			for offset in [-22.0, 0.0, 22.0]:
				draw_line(center + tangent * offset - inward * 17.0, center + tangent * offset + inward * 17.0, Color("#8a5944"), 5.0)
		else:
			draw_circle(center, 7.0 + sin(visual_time * 4.0) * 2.0, Color("#b94d3c"))
		if active and route_index < route_labels.size():
			var road_anchor: Vector2 = routes[route_index][1] + inward * 42.0
			var label_position := Vector2(road_anchor.x - 80.0, road_anchor.y + 5.0)
			var label_color: Color = route_colors[route_index] if route_index < route_colors.size() else Color("#d8c49b")
			draw_string(ThemeDB.fallback_font, label_position, route_labels[route_index].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 160, 13, label_color)

func _draw_build_slots() -> void:
	for index in slots.size():
		var slot: Dictionary = slots[index]
		var position_value: Vector2 = slot.position
		if bool(slot.occupied):
			continue
		var color := Color("#e0b750")
		var alpha := 0.68
		var radius := 28.0
		if index == hovered_slot:
			alpha = 0.95
			radius = 32.0
		if index == selected_slot:
			color = Color("#f0d584")
			radius = 35.0 + sin(visual_time * 5.0) * 2.0
		draw_circle(position_value, radius, Color(0.08, 0.07, 0.04, 0.52))
		draw_arc(position_value, radius - 3.0, 0.0, TAU, 32, Color(color, alpha), 3.0)
		for angle in range(0, 360, 90):
			var marker: Vector2 = position_value + Vector2.from_angle(deg_to_rad(angle)) * (radius - 4.0)
			draw_circle(marker, 3.0, Color(color, alpha))

func _draw_castle_and_king() -> void:
	var center := Vector2(640, 360)
	if danger_pulse > 0.0:
		var danger_radius := 92.0 + sin(visual_time * 8.0) * 7.0
		draw_circle(center, danger_radius, Color(0.72, 0.12, 0.11, 0.1 * danger_pulse))
		draw_arc(center, danger_radius, 0.0, TAU, 64, Color(0.92, 0.24, 0.19, 0.72 * danger_pulse), 4.0)
	var courtyard := PackedVector2Array([center + Vector2(0, -79), center + Vector2(79, 0), center + Vector2(0, 79), center + Vector2(-79, 0)])
	var courtyard_uv := PackedVector2Array([Vector2(0.5, 0.0), Vector2(1.0, 0.5), Vector2(0.5, 1.0), Vector2(0.0, 0.5)])
	draw_polygon(courtyard, PackedColorArray([Color(0.58, 0.55, 0.48, 0.92)]), courtyard_uv, STONE_TEXTURE)
	draw_polyline(PackedVector2Array([courtyard[0], courtyard[1], courtyard[2], courtyard[3], courtyard[0]]), Color("#b2a58d"), 7.0, true)
	for corner in [Vector2(-55, -55), Vector2(55, -55), Vector2(55, 55), Vector2(-55, 55)]:
		draw_circle(center + corner, 18.0, Color("#3a3832"))
		draw_circle(center + corner, 14.0, Color("#887e6b"))
	var throne := center + Vector2(0, 9)
	draw_texture_rect(WOOD_TEXTURE, Rect2(throne - Vector2(24, 28), Vector2(48, 56)), true, Color(0.52, 0.34, 0.22, 0.82))
	draw_rect(Rect2(throne - Vector2(19, 23), Vector2(38, 46)), Color("#4c2c2b"), true)
	draw_rect(Rect2(throne - Vector2(14, 18), Vector2(28, 36)), Color("#9f3f3f"), true)
	draw_circle(center + Vector2(0, -10), 12.0, Color("#d9bd8d"))
	draw_colored_polygon(PackedVector2Array([center + Vector2(-12, -18), center + Vector2(-7, -35), center + Vector2(0, -24), center + Vector2(8, -37), center + Vector2(13, -18)]), Color("#e0b750"))
	draw_circle(center + Vector2(0, 2), 19.0, Color(0.7, 0.12, 0.13, 0.22))
	draw_string(ThemeDB.fallback_font, center + Vector2(-34, 104), "O REI", HORIZONTAL_ALIGNMENT_CENTER, 68, 16, Color("#e6d5ad"))

func _draw_border() -> void:
	draw_rect(Rect2(8, 8, 1264, 704), Color("#a88f62"), false, 3.0)
	draw_rect(Rect2(13, 13, 1254, 694), Color(0.84, 0.7, 0.4, 0.16), false, 1.0)
