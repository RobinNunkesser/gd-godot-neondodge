extends Node3D

const ArcadeNav = preload("res://addons/arcade_ui/arcade_nav.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeRankings = preload("res://addons/arcade_ui/arcade_rankings.gd")
const ArcadeTouchOverlay = preload("res://addons/arcade_ui/arcade_touch_overlay.gd")

# --- Tuning Parameter ---
const ROAD_WIDTH: float = 14.0
const ROAD_LENGTH: float = 120.0
const PLAYER_SPEED: float = 16.0
const BASE_OBSTACLE_SPEED: float = 24.0
const SPAWN_INTERVAL: float = 0.55
const MAX_X: float = 5.8

# --- State ---
var in_lobby: bool = true
var is_game_over: bool = false
var score: int = 0
var time_survived: float = 0.0
var spawn_timer: float = 0.0
var shake_time: float = 0.0
var turbo_mode: bool = false
var pilot_name: String = "RUNNER"

# --- Node References ---
var camera: Camera3D
var player: Area3D
var player_mesh: MeshInstance3D
var road_mat: StandardMaterial3D
var score_label: Label
var game_over_label: Label
var obstacle_container: Node3D
var obstacles: Array[Area3D] = []

var ui_canvas: CanvasLayer
var ui_shell: ArcadeMenuShell
var ui_speed_btn: Button
var ui_name_btn: Button
var ui_lb_btn: Button
var ui_lb_label: Label
var ui_pause: ArcadePauseOverlay
var ui_match_over: ArcadeMatchOverOverlay
var ui_name_modal: ArcadeNameModal
var ui_touch: ArcadeTouchOverlay
var arcade_lb: ArcadeRankings
var rankings_eternal := false

func _ready() -> void:
	setup_environment()
	setup_road()
	setup_player()
	setup_ui()
	obstacle_container = Node3D.new()
	obstacle_container.name = "ObstacleContainer"
	add_child(obstacle_container)
	_setup_arcade_ui()
	_enter_lobby()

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

func _setup_arcade_ui() -> void:
	ui_canvas = CanvasLayer.new()
	ui_canvas.layer = 30
	add_child(ui_canvas)

	arcade_lb = ArcadeRankings.new("neondodge")

	ui_shell = ArcadeMenuShell.new("NEON DODGE 3D")
	ui_shell.set_singleplayer_mode(true, "TEMPO", "PILOT", "HIGHSCORES")
	ui_shell.apply_theme_preset(ArcadeTheme.Preset.CYBER_CYAN)
	ui_canvas.add_child(ui_shell)
	ui_shell.start_requested.connect(_start_game)

	ui_speed_btn = Button.new()
	ui_speed_btn.custom_minimum_size = Vector2(420, 48)
	ui_speed_btn.pressed.connect(func():
		turbo_mode = not turbo_mode
		_update_arena_ui()
		_update_summary()
	)
	ui_shell.arena_box.add_child(ui_speed_btn)
	ui_shell.wire_subpage_focus(ArcadeMenuShell.Page.ARENA, [ui_speed_btn])

	ui_name_btn = Button.new()
	ui_name_btn.custom_minimum_size = Vector2(420, 48)
	ui_name_btn.pressed.connect(func(): ui_name_modal.open(0, pilot_name))
	ui_shell.match_box.add_child(ui_name_btn)
	ui_shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [ui_name_btn])

	var lb_row := HBoxContainer.new()
	lb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_row.add_theme_constant_override("separation", 12)
	ui_shell.extra_box.add_child(lb_row)
	ui_lb_btn = Button.new()
	ui_lb_btn.text = "ANSICHT: HIGHSCORES"
	ui_lb_btn.custom_minimum_size = Vector2(180, 40)
	ui_lb_btn.pressed.connect(func():
		rankings_eternal = not rankings_eternal
		_refresh_lb()
	)
	lb_row.add_child(ui_lb_btn)
	var lb_reset := Button.new()
	lb_reset.text = "RESET"
	lb_reset.custom_minimum_size = Vector2(150, 40)
	lb_reset.pressed.connect(func():
		arcade_lb.reset_all()
		_refresh_lb()
	)
	lb_row.add_child(lb_reset)
	ui_lb_label = Label.new()
	ui_lb_label.custom_minimum_size = Vector2(540, 160)
	ui_lb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_shell.extra_box.add_child(ui_lb_label)
	ArcadeNav.wire_row_focus([ui_lb_btn, lb_reset], true)
	ui_shell.wire_subpage_focus(ArcadeMenuShell.Page.EXTRA, [ui_lb_btn])

	ui_pause = ArcadePauseOverlay.new()
	ui_canvas.add_child(ui_pause)
	ui_pause.resumed.connect(func(): get_tree().paused = false)
	ui_pause.restarted.connect(func():
		get_tree().paused = false
		_start_game()
	)
	ui_pause.returned_to_lobby.connect(func():
		get_tree().paused = false
		_enter_lobby()
	)

	ui_match_over = ArcadeMatchOverOverlay.new()
	ui_canvas.add_child(ui_match_over)
	ui_match_over.rematch_pressed.connect(_start_game)
	ui_match_over.lobby_pressed.connect(_enter_lobby)

	ui_name_modal = ArcadeNameModal.new()
	ui_canvas.add_child(ui_name_modal)
	ui_name_modal.name_confirmed.connect(func(_s: int, new_name: String):
		pilot_name = new_name
		_update_match_ui()
		_update_summary()
	)

	ui_touch = ArcadeTouchOverlay.new()
	ui_canvas.add_child(ui_touch)
	ui_touch.set_gameplay_active(false)

	_update_arena_ui()
	_update_match_ui()
	_refresh_lb()
	_update_summary()

func _update_arena_ui() -> void:
	if ui_speed_btn:
		ui_speed_btn.text = "START-TEMPO: %s" % ("TURBO (32 m/s)" if turbo_mode else "NORMAL (24 m/s)")

func _update_match_ui() -> void:
	if ui_name_btn:
		ui_name_btn.text = "PILOTNAME: %s (ÄNDERN)" % pilot_name

func _update_summary() -> void:
	if ui_shell:
		ui_shell.set_summary("Pilot: %s | Tempo: %s" % [pilot_name, "Turbo" if turbo_mode else "Normal"])

func _refresh_lb() -> void:
	if ui_shell and arcade_lb:
		ui_lb_btn.text = "ANSICHT: EWIG" if rankings_eternal else "ANSICHT: HIGHSCORES"
		var lb_box := ui_shell.extra_box.find_child("LbBox", true, false) as VBoxContainer
		if lb_box == null:
			var lb_scroll := ScrollContainer.new()
			lb_scroll.custom_minimum_size = Vector2(680, 220)
			lb_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			ui_shell.extra_box.add_child(lb_scroll)
			lb_box = VBoxContainer.new()
			lb_box.name = "LbBox"
			lb_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lb_box.add_theme_constant_override("separation", 6)
			lb_scroll.add_child(lb_box)
		if ui_lb_label:
			ui_lb_label.visible = false
		arcade_lb.populate_view(lb_box, "score", {"score": "PUNKTE", "seconds": "SEKUNDEN"}, rankings_eternal, -1)

func _enter_lobby() -> void:
	in_lobby = true
	if ui_match_over:
		ui_match_over.visible = false
	if ui_touch:
		ui_touch.set_gameplay_active(false)
	if ui_shell:
		ui_shell.visible = true
		ui_shell.show_page(ArcadeMenuShell.Page.MAIN)

func _start_game() -> void:
	in_lobby = false
	if ui_shell:
		ui_shell.visible = false
	if ui_match_over:
		ui_match_over.visible = false
	if ui_touch:
		ui_touch.set_gameplay_active(true)
	restart_game()

func _unhandled_input(event: InputEvent) -> void:
	if not in_lobby and not is_game_over and event.is_action_pressed("ui_cancel"):
		get_tree().paused = true
		if ui_pause:
			ui_pause.open()

func _process(delta: float) -> void:
	if in_lobby:
		return
	if is_game_over:
		return

	time_survived += delta
	var base_spd := 32.0 if turbo_mode else BASE_OBSTACLE_SPEED
	score = int(time_survived * 10.0)
	score_label.text = "SCORE: %d  |  ZEIT: %.1fs  |  SPEED: %.0f m/s" % [score, time_survived, base_spd]

	# Player Movement (Tastatur + Gamepad)
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		dir += 1.0
	if absf(dir) < 0.05 and Input.get_connected_joypads().size() > 0:
		var jx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(jx) >= 0.2:
			dir = clampf(jx, -1.0, 1.0)
		elif Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
			dir = -1.0
		elif Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
			dir = 1.0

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
	var current_speed = base_spd + (time_survived * 0.4)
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
	if is_game_over:
		return
	is_game_over = true
	shake_time = 0.4
	if ui_touch:
		ui_touch.set_gameplay_active(false)
	if arcade_lb:
		arcade_lb.record_result(pilot_name, {"score": score, "seconds": int(time_survived)})
		_refresh_lb()
	if ui_match_over:
		ui_match_over.open("💥 GAME OVER 💥", "Pilot: %s — Score: %d (%.1fs)" % [pilot_name, score, time_survived])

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
