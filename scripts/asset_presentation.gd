extends Node2D

const PROP_ROOT := "res://assets/models/props/"
const CREATURE_ROOT := "res://assets/models/creatures/"
const VFX_ROOT := "res://assets/textures/vfx/"

const MODEL_CABIN := PROP_ROOT + "18_log_cabin/peca_00.glb"
const MODEL_LOG := PROP_ROOT + "07_cartoon_fallen_tree/peca_00.glb"
const MODEL_BOULDER := PROP_ROOT + "25_low_poly_forest_boulder/peca_00.glb"
const MODEL_RING := PROP_ROOT + "27_Magic_Ring_Blue/peca_00.glb"
const MODEL_BRAZIER := PROP_ROOT + "32_medieval_brazier/peca_00.glb"
const MODEL_MUSHROOMS := PROP_ROOT + "39_mushrooms_blue_oyster/peca_00.glb"
const MODEL_WORKER := CREATURE_ROOT + "36_mushroom_boy/36_mushroom_boy.glb"
const MODEL_WARRIOR := CREATURE_ROOT + "38_mushroom_warrior/38_mushroom_warrior.glb"
const MODEL_RANGED := CREATURE_ROOT + "54_truffle_man/54_truffle_man.glb"

const APPROVED_MODELS := [
	MODEL_CABIN, MODEL_LOG, MODEL_BOULDER, MODEL_RING, MODEL_BRAZIER,
	MODEL_MUSHROOMS, MODEL_WORKER, MODEL_WARRIOR, MODEL_RANGED,
]
const APPROVED_VFX := [
	"circle_05.png", "flame_01.png", "magic_04.png", "smoke_04.png",
	"spark_06.png", "star_04.png", "twirl_03.png",
]
const STATIC_PROPS := [
	{"key": "static:ring", "path": MODEL_RING, "position": Vector2(640, 360), "size": 0.72, "spin": true},
	{"key": "static:brazier_nw", "path": MODEL_BRAZIER, "position": Vector2(585, 305), "size": 0.58},
	{"key": "static:brazier_ne", "path": MODEL_BRAZIER, "position": Vector2(695, 305), "size": 0.58},
	{"key": "static:brazier_sw", "path": MODEL_BRAZIER, "position": Vector2(585, 415), "size": 0.58},
	{"key": "static:brazier_se", "path": MODEL_BRAZIER, "position": Vector2(695, 415), "size": 0.58},
	{"key": "static:log_w", "path": MODEL_LOG, "position": Vector2(110, 590), "size": 0.74},
	{"key": "static:rock_e", "path": MODEL_BOULDER, "position": Vector2(1110, 600), "size": 0.62},
	{"key": "static:mushrooms", "path": MODEL_MUSHROOMS, "position": Vector2(1080, 120), "size": 0.54},
	{"key": "static:cabin", "path": MODEL_CABIN, "position": Vector2(120, 110), "size": 0.92},
]

var game: Node
var viewport_container: SubViewportContainer
var viewport: SubViewport
var camera: Camera3D
var world_root: Node3D
var visual_root: Node3D
var vfx_root: Node2D
var ambient_motes: CPUParticles2D
var model_cache: Dictionary = {}
var visuals: Dictionary = {}
var seen_effects: Dictionary = {}
var elapsed := 0.0
var visuals_ready := false


func setup(game_reference: Node) -> void:
	game = game_reference
	_setup_viewport()
	_setup_vfx()
	_sync_static_props({})
	set_process(true)


func _setup_viewport() -> void:
	viewport_container = SubViewportContainer.new()
	viewport_container.name = "Modelos 3D aprovados"
	viewport_container.position = Vector2.ZERO
	viewport_container.size = Vector2(1280, 720)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_container.stretch = true
	add_child(viewport_container)

	viewport = SubViewport.new()
	viewport.name = "Cena 3D do campo"
	viewport.size = Vector2i(1280, 720)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport_container.add_child(viewport)

	world_root = Node3D.new()
	viewport.add_child(world_root)
	visual_root = Node3D.new()
	world_root.add_child(visual_root)

	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.03, 0.02, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#dce7d6")
	environment.ambient_light_energy = 1.2
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment_node.environment = environment
	world_root.add_child(environment_node)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("#f0d7a5")
	key_light.light_energy = 1.55
	key_light.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	world_root.add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.light_color = Color("#86a9d4")
	fill_light.light_energy = 0.52
	fill_light.rotation_degrees = Vector3(-65.0, 145.0, 0.0)
	world_root.add_child(fill_light)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.4
	camera.position = Vector3(0.0, 14.0, 10.0)
	camera.current = true
	world_root.add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)


func _setup_vfx() -> void:
	vfx_root = Node2D.new()
	vfx_root.name = "VFX aprovados"
	vfx_root.z_index = 5
	add_child(vfx_root)
	ambient_motes = CPUParticles2D.new()
	ambient_motes.amount = 30
	ambient_motes.lifetime = 8.0
	ambient_motes.preprocess = 8.0
	ambient_motes.randomness = 0.82
	ambient_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ambient_motes.emission_rect_extents = Vector2(610, 325)
	ambient_motes.position = Vector2(640, 360)
	ambient_motes.direction = Vector2(0.8, -0.2)
	ambient_motes.spread = 28.0
	ambient_motes.initial_velocity_min = 5.0
	ambient_motes.initial_velocity_max = 13.0
	ambient_motes.scale_amount_min = 0.025
	ambient_motes.scale_amount_max = 0.07
	ambient_motes.color = Color(0.86, 0.76, 0.48, 0.16)
	ambient_motes.texture = _vfx_texture("circle_05.png")
	ambient_motes.emitting = true
	vfx_root.add_child(ambient_motes)


func _process(delta: float) -> void:
	elapsed += delta


func sync_visuals(hero: Node, towers: Array[Node], enemies: Array[Node], effects: Array[Node], selected_tower: Node = null) -> void:
	if camera == null:
		return
	var used: Dictionary = {}
	_sync_static_props(used)
	if is_instance_valid(hero) and bool(hero.alive):
		_sync_visual("hero:%d" % hero.get_instance_id(), _hero_spec(str(hero.class_id)), hero.global_position, true, false, used)
	for tower in towers:
		if not is_instance_valid(tower):
			continue
		_sync_visual("tower:%d" % tower.get_instance_id(), _tower_spec(str(tower.tower_type)), tower.global_position, false, tower == selected_tower, used)
	for enemy in enemies:
		if not is_instance_valid(enemy) or bool(enemy.dead):
			continue
		var spec := _enemy_spec(str(enemy.kind), enemy.data)
		if bool(enemy.data.get("boss", false)):
			spec["size"] = float(spec.get("size", 0.48)) * 1.35
		_sync_visual("enemy:%d" % enemy.get_instance_id(), spec, enemy.global_position, true, false, used)
	_sync_effects(effects)
	for key in visuals.keys():
		if not used.has(key):
			var stale: Node3D = visuals[key]
			if is_instance_valid(stale):
				stale.queue_free()
			visuals.erase(key)
	visuals_ready = not visuals.is_empty()


func _sync_static_props(used: Dictionary) -> void:
	for raw_spec in STATIC_PROPS:
		var spec: Dictionary = raw_spec
		var key := str(spec.key)
		_sync_visual(key, spec, spec.position, false, false, used)


func _sync_visual(key: String, spec: Dictionary, screen_position: Vector2, moving: bool, selected: bool, used: Dictionary) -> void:
	used[key] = true
	var holder: Node3D = visuals.get(key)
	if holder == null or not is_instance_valid(holder):
		holder = _create_visual(key, spec)
		if holder == null:
			return
		visuals[key] = holder
	var world_position := _screen_to_ground(screen_position)
	var previous: Vector3 = holder.get_meta("flat_position", world_position)
	var flat_position := Vector3(world_position.x, 0.0, world_position.z)
	var delta := flat_position - Vector3(previous.x, 0.0, previous.z)
	if moving:
		if delta.length_squared() > 0.000001:
			holder.rotation.y = lerp_angle(holder.rotation.y, atan2(delta.x, delta.z), 0.28)
		world_position.y += 0.035 + sin(elapsed * 6.0 + float(abs(key.hash()) % 13)) * 0.025
	elif bool(spec.get("spin", false)):
		holder.rotation.y = elapsed * 0.72 + float(abs(key.hash()) % 7)
	holder.set_meta("flat_position", flat_position)
	holder.position = world_position
	var pulse := 1.0 + (0.10 + sin(elapsed * 5.0) * 0.04 if selected else 0.0)
	holder.scale = Vector3.ONE * pulse


func _screen_to_ground(point: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	if absf(direction.y) < 0.0001:
		return Vector3.ZERO
	return origin + direction * (-origin.y / direction.y)


func _create_visual(key: String, spec: Dictionary) -> Node3D:
	var path := str(spec.get("path", ""))
	var scene: PackedScene = model_cache.get(path)
	if scene == null:
		var loaded := load(path)
		if loaded is PackedScene:
			scene = loaded
			model_cache[path] = scene
	if scene == null:
		push_warning("Modelo aprovado nao carregou: " + path)
		return null
	var holder := Node3D.new()
	holder.name = key
	visual_root.add_child(holder)
	var model := scene.instantiate()
	holder.add_child(model)
	var bounds := _combined_bounds(model)
	if bounds.size.length_squared() > 0.000001:
		var longest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var factor := float(spec.get("size", 0.55)) / maxf(0.001, longest)
		model.scale = Vector3.ONE * factor
		var center := bounds.position + bounds.size * 0.5
		model.position = Vector3(-center.x * factor, -bounds.position.y * factor, -center.z * factor)
	return holder


func _combined_bounds(root: Node3D) -> AABB:
	var has_bounds := false
	var minimum := Vector3(INF, INF, INF)
	var maximum := Vector3(-INF, -INF, -INF)
	for mesh_node in root.find_children("*", "MeshInstance3D", true, false):
		if mesh_node.mesh == null:
			continue
		var box: AABB = mesh_node.mesh.get_aabb()
		for index in range(8):
			var corner := Vector3(
				box.position.x + box.size.x * float(index & 1),
				box.position.y + box.size.y * float((index >> 1) & 1),
				box.position.z + box.size.z * float((index >> 2) & 1)
			)
			var point: Vector3 = root.to_local(mesh_node.to_global(corner))
			minimum = minimum.min(point)
			maximum = maximum.max(point)
			has_bounds = true
	return AABB(minimum, maximum - minimum) if has_bounds else AABB(Vector3.ZERO, Vector3.ONE)


func _tower_spec(kind: String) -> Dictionary:
	match kind:
		"archer", "crypt": return {"path": MODEL_CABIN, "size": 0.72}
		"storm", "banner": return {"path": MODEL_BRAZIER, "size": 0.62}
		"solar", "dragon": return {"path": MODEL_RING, "size": 0.68, "spin": true}
		_: return {"path": MODEL_BOULDER, "size": 0.62}


func _hero_spec(kind: String) -> Dictionary:
	match kind:
		"guardian": return {"path": MODEL_WARRIOR, "size": 0.66}
		"mage": return {"path": MODEL_RANGED, "size": 0.64}
		_: return {"path": MODEL_WORKER, "size": 0.62}


func _enemy_spec(kind: String, data: Dictionary) -> Dictionary:
	var faction := str(data.get("faction", ""))
	if kind in ["crossbow", "cultist", "warlock"] or faction == "conclave":
		return {"path": MODEL_RANGED, "size": 0.46}
	if kind in ["scout", "runner", "wisp"] or faction in ["wild", "undead"]:
		return {"path": MODEL_WORKER, "size": 0.44}
	return {"path": MODEL_WARRIOR, "size": 0.48}


func _sync_effects(effects: Array[Node]) -> void:
	for effect in effects:
		if not is_instance_valid(effect):
			continue
		var id := effect.get_instance_id()
		if seen_effects.has(id):
			continue
		seen_effects[id] = weakref(effect)
		_spawn_effect_vfx(effect.global_position, str(effect.kind), float(effect.maximum_radius))
	if seen_effects.size() > 256:
		for id in seen_effects.keys():
			var reference: WeakRef = seen_effects[id]
			if reference.get_ref() == null:
				seen_effects.erase(id)


func _spawn_effect_vfx(position_value: Vector2, kind: String, radius: float) -> void:
	var texture_name := "spark_06.png"
	var tint := Color(0.94, 0.78, 0.42, 0.9)
	match kind:
		"explosion":
			texture_name = "flame_01.png"
			tint = Color(1.0, 0.46, 0.16, 0.92)
		"frost":
			texture_name = "circle_05.png"
			tint = Color(0.52, 0.86, 1.0, 0.84)
		"curse":
			texture_name = "twirl_03.png"
			tint = Color(0.78, 0.32, 0.84, 0.86)
		"judgement":
			texture_name = "star_04.png"
			tint = Color(1.0, 0.82, 0.32, 0.94)
		"charge", "overclock":
			texture_name = "magic_04.png"
			tint = Color(0.42, 0.72, 1.0, 0.88)
	var amount := clampi(int(radius / 4.0), 8, 34)
	_burst(position_value, texture_name, tint, amount, clampf(radius * 0.75, 35.0, 110.0))
	if kind == "explosion":
		_burst(position_value, "smoke_04.png", Color(0.24, 0.22, 0.2, 0.55), maxi(6, amount / 2), clampf(radius * 0.48, 26.0, 72.0))


func _burst(position_value: Vector2, texture_name: String, tint: Color, amount: int, velocity: float) -> void:
	var particles := CPUParticles2D.new()
	particles.position = position_value
	particles.amount = amount
	particles.lifetime = 0.72
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.randomness = 0.72
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 180.0
	particles.gravity = Vector2(0.0, 55.0)
	particles.initial_velocity_min = velocity * 0.45
	particles.initial_velocity_max = velocity
	particles.angular_velocity_min = -160.0
	particles.angular_velocity_max = 160.0
	particles.scale_amount_min = 0.045
	particles.scale_amount_max = 0.13
	particles.color = tint
	particles.texture = _vfx_texture(texture_name)
	vfx_root.add_child(particles)
	particles.emitting = true
	get_tree().create_timer(1.2).timeout.connect(particles.queue_free)


func _vfx_texture(file_name: String) -> Texture2D:
	return load(VFX_ROOT + file_name) as Texture2D


func has_3d_visuals() -> bool:
	return visuals_ready


func validation_snapshot() -> Dictionary:
	var model_count := 0
	for path in APPROVED_MODELS:
		if ResourceLoader.exists(path): model_count += 1
	var vfx_count := 0
	for file_name in APPROVED_VFX:
		if ResourceLoader.exists(VFX_ROOT + file_name): vfx_count += 1
	return {
		"available_models": model_count,
		"available_vfx": vfx_count,
		"loaded_models": model_cache.size(),
		"visuals": visuals.size(),
		"visuals_ready": visuals_ready,
	}
