extends Node2D

const FOREST_TEXTURE := preload("res://assets/textures/surfaces/forest_floor.jpg")
const CASTLE_TEXTURE := preload("res://assets/textures/surfaces/castle_brick_01.jpg")

var time := 0.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(FOREST_TEXTURE, Rect2(0, 0, 1280, 720), true, Color(0.24, 0.32, 0.25, 0.55))
	for y in range(0, 720, 12):
		var factor := float(y) / 720.0
		var color := Color("#111c18").lerp(Color("#2c211e"), factor)
		color.a = 0.86
		draw_rect(Rect2(0, y, 1280, 13), color, true)
	var moon := Vector2(1045, 125)
	draw_circle(moon, 78.0, Color(0.88, 0.78, 0.55, 0.08))
	draw_circle(moon, 53.0, Color(0.94, 0.84, 0.63, 0.14))
	for index in 22:
		var angle := float(index * 83 % 360)
		var radius := 190.0 + float(index * 47 % 440)
		var point := Vector2(640, 330) + Vector2.from_angle(deg_to_rad(angle)) * radius
		var shimmer := 0.35 + sin(time * 1.7 + index) * 0.2
		draw_circle(point, 1.5 + float(index % 3), Color(0.89, 0.78, 0.53, shimmer))
	_draw_castle_silhouette()
	draw_rect(Rect2(0, 620, 1280, 100), Color("#0b100d"), true)
	for x in range(0, 1280, 70):
		draw_colored_polygon(PackedVector2Array([Vector2(x, 640), Vector2(x + 35, 575 - (x % 4) * 7), Vector2(x + 70, 640)]), Color("#111a15"))
	draw_rect(Rect2(10, 10, 1260, 700), Color("#9f875c"), false, 3.0)

func _draw_castle_silhouette() -> void:
	var base_y := 580.0
	var stone := Color("#151714")
	draw_texture_rect(CASTLE_TEXTURE, Rect2(845, 330, 330, 250), true, Color(0.18, 0.17, 0.15, 0.88))
	draw_rect(Rect2(845, 330, 330, 250), Color(stone, 0.62), true)
	for x in [850.0, 950.0, 1070.0]:
		draw_rect(Rect2(x, 260, 80, 320), stone, true)
		for crenel in range(4):
			draw_rect(Rect2(x + crenel * 22, 240, 14, 28), stone, true)
	draw_colored_polygon(PackedVector2Array([Vector2(900, 330), Vector2(1010, 220), Vector2(1120, 330)]), stone)
	draw_rect(Rect2(990, 435, 62, base_y - 435), Color("#090b09"), true)
	draw_circle(Vector2(1021, 435), 31.0, Color("#090b09"))
	for window in [Vector2(880, 310), Vector2(980, 285), Vector2(1100, 310), Vector2(910, 410), Vector2(1130, 410)]:
		draw_rect(Rect2(window - Vector2(5, 13), Vector2(10, 26)), Color(0.88, 0.54, 0.22, 0.32 + sin(time * 2.0 + window.x) * 0.08), true)
