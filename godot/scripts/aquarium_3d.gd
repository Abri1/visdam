extends Node3D

## 3D Aquarium — manages fish, decorations, food, camera, and water.

@onready var fish_container: Node3D = $FishContainer
@onready var decoration_container: Node3D = $DecorationContainer
@onready var food_container: Node3D = $FoodContainer
@onready var camera: Camera3D = $Camera3D

var food_scene: PackedScene = null
var tap_ripple_script: GDScript = null

# Tank dimensions — Z max capped so fish stay behind the glass
var tank_min := Vector3(-4.0, -1.5, -2.5)
var tank_max := Vector3(4.0, 1.5, 0.5)

# Decoration dragging
var dragged_decoration: Node = null
var all_decorations: Array = []

# Available fish types (must match keys in fish_3d.gd fish_profiles)
var fish_types := ["clownfish", "blue_tang", "goldfish", "blowfish", "anglerfish", "puffer", "trout", "dory"]

# Current tank info
var tank_id: String = ""
var tank_type: String = "saltwater"

# Whether this instance handles input (false in app mode editor by default)
var input_enabled: bool = false

func _ready() -> void:
	food_scene = load("res://scenes/food_3d.tscn")
	tap_ripple_script = load("res://scripts/tap_ripple.gd")

	# Register as active aquarium
	GameManager.active_aquarium = self

func setup_input() -> void:
	## Connect input signals — call this for wallpaper mode or when editor gives focus.
	input_enabled = true
	InputManager.right_clicked.connect(_on_right_click)
	InputManager.left_clicked.connect(_on_left_click)
	InputManager.left_held.connect(_on_drag_start)
	InputManager.mouse_moved.connect(_on_drag_move)
	InputManager.left_released.connect(_on_drag_end)
	InputManager.scroll_up.connect(_on_scroll_up)
	InputManager.scroll_down.connect(_on_scroll_down)

	TrayController.feed_requested.connect(_on_feed_requested)
	TrayController.tap_requested.connect(_on_tap_requested)

func load_tank(p_tank_id: String, tank_data: Dictionary) -> void:
	## Load a tank from save data. Call after _ready.
	tank_id = p_tank_id
	tank_type = tank_data.get("type", "saltwater")

	# Apply tank type to environment
	var tank_env = get_node_or_null("TankEnvironment")
	if tank_env:
		tank_env.apply_tank_type(tank_type)

	# Spawn fish
	for fish_data in tank_data.get("fish", []):
		spawn_fish(fish_data["type"], fish_data["name"])

	# Load placed decorations into the environment
	var placed = tank_data.get("placed_decorations", [])
	if tank_env and placed.size() > 0:
		tank_env.load_placed_decorations(placed)

	call_deferred("_collect_decorations")

func spawn_fish(type: String, fish_name_str: String) -> Node:
	var fish_scn = load("res://scenes/fish_3d.tscn")
	var fish = fish_scn.instantiate()
	fish.fish_type = type
	fish.fish_name = fish_name_str
	fish.tank_min = tank_min
	fish.tank_max = tank_max
	fish_container.add_child(fish)
	return fish

func save_current_tank() -> void:
	## Save current state back to SaveManager.
	if tank_id == "":
		return
	var tank_data = SaveManager.get_tank(tank_id)
	if tank_data.is_empty():
		return

	# Save fish
	var fish_array: Array = []
	for fish in fish_container.get_children():
		fish_array.append({"type": fish.fish_type, "name": fish.fish_name})
	tank_data["fish"] = fish_array

	SaveManager.update_tank(tank_id, tank_data)

func _on_feed_requested() -> void:
	var x = randf_range(tank_min.x + 1.0, tank_max.x - 1.0)
	var world_pos = Vector3(x, tank_max.y, 0.0)
	var food = food_scene.instantiate()
	food.position = world_pos
	food_container.add_child(food)
	AudioManager.play_plop()

	var nearest_fish = null
	var nearest_dist = 999.0
	for fish in fish_container.get_children():
		if fish.state == fish.State.EATING:
			continue
		var dist = fish.position.distance_to(world_pos)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_fish = fish
	if nearest_fish != null:
		nearest_fish.feed(food)

func _on_tap_requested() -> void:
	# Use actual mouse position if possible, otherwise random
	var tap_pos := Vector3.ZERO
	var viewport = get_viewport()
	if viewport and camera:
		var mouse_pos = viewport.get_mouse_position()
		tap_pos = _screen_to_world(mouse_pos)
	if tap_pos == Vector3.ZERO:
		tap_pos = Vector3(
			randf_range(tank_min.x, tank_max.x),
			randf_range(tank_min.y, tank_max.y),
			0.0
		)
	_spawn_tap_ripple(tap_pos)
	AudioManager.play_tap()
	for fish in fish_container.get_children():
		if fish.position.distance_to(tap_pos) < 3.0:
			fish.scare(tap_pos)

func _on_right_click(pos: Vector2) -> void:
	if not input_enabled:
		return
	var viewport_height = get_viewport().get_visible_rect().size.y
	if pos.y <= viewport_height * 0.25:
		_drop_food_at_screen_pos(pos)

func _on_left_click(pos: Vector2) -> void:
	if not input_enabled:
		return
	var world_pos = _screen_to_world(pos)
	if world_pos != Vector3.ZERO:
		_spawn_tap_ripple(world_pos)
		AudioManager.play_tap()
		for fish in fish_container.get_children():
			if fish.position.distance_to(world_pos) < 3.0:
				fish.scare(world_pos)

func _drop_food_at_screen_pos(screen_pos: Vector2) -> void:
	var world_pos = _screen_to_world(screen_pos)
	if world_pos == Vector3.ZERO:
		return
	world_pos.y = tank_max.y
	var food = food_scene.instantiate()
	food.position = world_pos
	food_container.add_child(food)
	AudioManager.play_plop()

	var nearest_fish = null
	var nearest_dist = 999.0
	for fish in fish_container.get_children():
		if fish.state == fish.State.EATING:
			continue
		var dist = fish.position.distance_to(world_pos)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_fish = fish
	if nearest_fish != null:
		nearest_fish.feed(food)

func _screen_to_world(screen_pos: Vector2) -> Vector3:
	if camera == null:
		return Vector3.ZERO
	var from = camera.project_ray_origin(screen_pos)
	var direction = camera.project_ray_normal(screen_pos)
	if abs(direction.z) < 0.001:
		return Vector3.ZERO
	var t = -from.z / direction.z
	if t < 0:
		return Vector3.ZERO
	var hit = from + direction * t
	hit.x = clamp(hit.x, tank_min.x, tank_max.x)
	hit.y = clamp(hit.y, tank_min.y, tank_max.y)
	return hit

func _collect_decorations() -> void:
	all_decorations.clear()
	var tank_env = get_node_or_null("TankEnvironment")
	if tank_env == null:
		return
	for child in tank_env.get_children():
		if child.has_method("start_drag"):
			all_decorations.append(child)

func _find_decoration_at(screen_pos: Vector2) -> Node:
	var world_pos = _screen_to_world(screen_pos)
	if world_pos == Vector3.ZERO:
		return null
	var nearest = null
	var nearest_dist = 1.2
	for dec in all_decorations:
		if not is_instance_valid(dec):
			continue
		var dist = abs(dec.position.x - world_pos.x)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = dec
	return nearest

func _on_drag_start(screen_pos: Vector2) -> void:
	if not input_enabled:
		return
	var dec = _find_decoration_at(screen_pos)
	if dec != null:
		dragged_decoration = dec
		dec.start_drag()

func _on_drag_move(screen_pos: Vector2) -> void:
	if not input_enabled:
		return
	if dragged_decoration == null:
		return
	var world_pos = _screen_to_world(screen_pos)
	if world_pos != Vector3.ZERO:
		dragged_decoration.update_drag(world_pos)

func _on_drag_end(screen_pos: Vector2) -> void:
	if not input_enabled:
		return
	if dragged_decoration != null:
		dragged_decoration.end_drag()
		dragged_decoration = null

func _on_scroll_up() -> void:
	if not input_enabled:
		return
	if dragged_decoration != null:
		dragged_decoration.nudge_depth(-0.15)

func _on_scroll_down() -> void:
	if not input_enabled:
		return
	if dragged_decoration != null:
		dragged_decoration.nudge_depth(0.15)

func _spawn_tap_ripple(world_pos: Vector3) -> void:
	if tap_ripple_script == null:
		return
	var ripple = MeshInstance3D.new()
	ripple.set_script(tap_ripple_script)
	ripple.position = Vector3(world_pos.x, world_pos.y, 0.6)
	add_child(ripple)
