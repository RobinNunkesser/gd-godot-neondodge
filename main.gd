extends Node3D

# --- Tuning Parameter ---
const ROAD_WIDTH: float = 14.0
const ROAD_LENGTH: float = 120.0
const PLAYER_SPEED: float = 16.0
const BASE_OBSTACLE_SPEED: float = 24.0
const SPAWN_INTERVAL: float = 0.55
const MAX_X: float = 5.8

# --- State ---
var is_game_over: bool = false
var score: int = 0
var time_survived: float = 0.0
var spawn_timer: float = 0.0
var shake_time: float = 0.0

# --- Node References ---
var camera: Camera3D
var player: Area3D
var player_mesh: MeshInstance3D
var road_mat: StandardMaterial3D
var score_label: Label
var game_over_label: Label
var obstacle_container: Node3D
var obstacles: Array[Area3D] = []

func _ready() -> void:
	setup_environment()
	setup_road()
	setup_player()
	setup_ui()
	obstacle_container = Node3D.new()
	obstacle_container.name = "ObstacleContainer"
	add_child(obstacle_container)

func setup_environment() -> void:
	# Camera
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 4.2, 7.5)
	camera.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	camera.current = true
	add_child(camera)

	# Directional Light
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
	sun.light_color = Color(0.9, 0.95, 1.0)
	sun.light_energy = 0.6
	add_child(sun)

	# WorldEnvironment for Neon Glow
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.08)
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.2

	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

func setup_road() -> void:
	# Ground Plane
	var road_mesh_inst = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(ROAD_WIDTH, ROAD_LENGTH)
	road_mesh_inst.mesh = plane
	road_mesh_inst.position = Vector3(0.0, 0.0, -ROAD_LENGTH * 0.35)

	road_mat = StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.05, 0.07, 0.12)
	road_mat.roughness = 0.8
	road_mesh_inst.material_override = road_mat
	add_child(road_mesh_inst)

	# Neon Rails (Left and Right)
	for side in [-1.0, 1.0]:
		var rail = MeshInstance3D.new()
		var box = BoxMesh.new()
		box.size = Vector3(0.35, 0.4, ROAD_LENGTH)
		rail.mesh = box
		rail.position = Vector3(side * (ROAD_WIDTH * 0.5), 0.2, -ROAD_LENGTH * 0.35)

		var rail_mat = StandardMaterial3D.new()
		rail_mat.albedo_color = Color(0.0, 0.8, 1.0)
		rail_mat.emission_enabled = true
		rail_mat.emission = Color(0.0, 0.85, 1.0)
		rail_mat.emission_energy_multiplier = 2.5
		rail.material_override = rail_mat
		add_child(rail)

func setup_player() -> void:
	player = Area3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 0.5, 0.0)

	# Collision Shape
	var col = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(1.6, 0.8, 2.0)
	col.shape = box_shape
	player.add_child(col)

	# Mesh (Stylized Cyberpunk Ship / Wedge)
	player_mesh = MeshInstance3D.new()
	var prism = PrismMesh.new()
	prism.size = Vector3(1.6, 0.8, 2.0)
	player_mesh.mesh = prism
	player_mesh.rotation_degrees = Vector3(-90.0, 180.0, 0.0)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.9, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.95, 1.0)
	mat.emission_energy_multiplier = 2.0
	mat.metallic = 0.8
	mat.roughness = 0.2
	player_mesh.material_override = mat
	player.add_child(player_mesh)

	add_child(player)

func setup_ui() -> void:
	var canvas_layer = CanvasLayer.new()
	add_child(canvas_layer)

	# Score Label
	score_label = Label.new()
	score_label.text = "SCORE: 0  |  ZEIT: 0.0s"
	score_label.offset_left = 30
	score_label.offset_top = 25
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_color_override("font_color", Color(0.0, 0.9, 1.0))
	canvas_layer.add_child(score_label)

	# Controls Hint
	var hint = Label.new()
	hint.text = "Steuerung: [A] / [D] oder [Pfeiltasten]  |  [R] = Neustart"
	hint.offset_left = 30
	hint.offset_top = 60
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.6, 0.7, 0.85))
	canvas_layer.add_child(hint)

	# Game Over Banner
	game_over_label = Label.new()
	game_over_label.text = "💥 KOLLISION - GAME OVER 💥\nDrücke [R] oder [Leertaste] für Neustart"
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_over_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_label.add_theme_font_size_override("font_size", 36)
	game_over_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.4))
	game_over_label.visible = false
	canvas_layer.add_child(game_over_label)

func _process(delta: float) -> void:
	if is_game_over:
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R):
			restart_game()
		return

	time_survived += delta
	score = int(time_survived * 10.0)
	score_label.text = "SCORE: %d  |  ZEIT: %.1fs  |  SPEED: %.0f m/s" % [score, time_survived, BASE_OBSTACLE_SPEED]

	# Player Movement
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		dir += 1.0

	player.position.x = clamp(player.position.x + dir * PLAYER_SPEED * delta, -MAX_X, MAX_X)
	# Dynamic roll banking
	player_mesh.rotation.z = lerp_angle(player_mesh.rotation.z, -dir * 0.35, 12.0 * delta)

	# Spawning
	spawn_timer += delta
	var dynamic_interval = max(0.25, SPAWN_INTERVAL - (time_survived * 0.008))
	if spawn_timer >= dynamic_interval:
		spawn_timer = 0.0
		spawn_obstacle()

	# Update Obstacles
	var current_speed = BASE_OBSTACLE_SPEED + (time_survived * 0.4)
	for i in range(obstacles.size() - 1, -1, -1):
		var obs = obstacles[i]
		obs.position.z += current_speed * delta

		# Check Collision
		if not is_game_over and player.overlaps_area(obs):
			trigger_game_over()
			break

		# Despawn
		if obs.position.z > 8.0:
			obstacles.remove_at(i)
			obs.queue_free()

	# Camera Shake
	if shake_time > 0.0:
		shake_time -= delta
		var shake_offset = Vector3(
			randf_range(-0.3, 0.3) * (shake_time / 0.4),
			randf_range(-0.3, 0.3) * (shake_time / 0.4),
			0.0
		)
		camera.position = Vector3(0.0, 4.2, 7.5) + shake_offset
	else:
		camera.position = Vector3(0.0, 4.2, 7.5)

func spawn_obstacle() -> void:
	var obs = Area3D.new()
	obs.name = "Obstacle"

	# Random Lane position
	var spawn_x = randf_range(-MAX_X, MAX_X)
	obs.position = Vector3(spawn_x, 0.5, -ROAD_LENGTH * 0.7)

	# Collision
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(1.8, 1.0, 1.8)
	col.shape = shape
	obs.add_child(col)

	# Neon Magenta Mesh
	var mesh_inst = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(1.8, 1.0, 1.8)
	mesh_inst.mesh = box

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.0, 0.5)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.0, 0.6)
	mat.emission_energy_multiplier = 3.0
	mesh_inst.material_override = mat
	obs.add_child(mesh_inst)

	obstacle_container.add_child(obs)
	obstacles.append(obs)

func trigger_game_over() -> void:
	is_game_over = true
	shake_time = 0.4
	game_over_label.visible = true

func restart_game() -> void:
	is_game_over = false
	time_survived = 0.0
	score = 0
	spawn_timer = 0.0
	shake_time = 0.0
	game_over_label.visible = false
	player.position = Vector3(0.0, 0.5, 0.0)
	player_mesh.rotation.z = 0.0

	for obs in obstacles:
		obs.queue_free()
	obstacles.clear()
