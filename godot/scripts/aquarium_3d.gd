extends Node3D
class_name Aquarium3D

## 3D Aquarium — manages fish, decorations, food, camera, and water.

@onready var fish_container: Node3D = $FishContainer
@onready var decoration_container: Node3D = $DecorationContainer
@onready var food_container: Node3D = $FoodContainer
@onready var camera: Camera3D = $Camera3D

var food_scene: PackedScene = preload("res://scenes/food_3d.tscn")

# Tank dimensions
var tank_min: Vector3 = Vector3(-4.0, -1.5, -1.5)
var tank_max: Vector3 = Vector3(4.0, 1.5, 1.5)

# Feeding zone: top 25% of tank
var feed_zone_y: float = 0.75  # tank_max.y * 0.5 (top quarter)

# Fish color palettes per type
var fish_colors: Dictionary = {
	"clownfish": Color(1.0, 0.42, 0.17),
	"blue_tang": Color(0.08, 0.4, 0.75),
	"goldfish": Color(1.0, 0.56, 0.0),
}

var fish_accent_colors: Dictionary = {
	"clownfish": Color(1.0, 1.0, 1.0),
	"blue_tang": Color(1.0, 0.84, 0.0),
	"goldfish": Color(1.0, 0.7, 0.2),
}

func _ready() -> void:
	InputManager.right_clicked.connect(_on_right_click)
	InputManager.left_clicked.connect(_on_left_click)
	_load_aquarium_state()

func _load_aquarium_state() -> void:
	var data: Dictionary = SaveManager.aquarium_data
	if data.is_empty():
		return

	for fish_data in data.get("fish", []):
		spawn_fish(fish_data["type"], fish_data["name"])

func spawn_fish(type: String, fish_name: String) -> Fish3D:
	var fish_scene := preload("res://scenes/fish_3d.tscn")
	var fish: Fish3D = fish_scene.instantiate()
	fish.fish_type = type
	fish.fish_name = fish_name
	fish.tank_min = tank_min
	fish.tank_max = tank_max
	fish_container.add_child(fish)

	# Set fish color based on type
	_apply_fish_material(fish, type)

	return fish

func _apply_fish_material(fish: Fish3D, type: String) -> void:
	var color: Color = fish_colors.get(type, Color.WHITE)
	var accent: Color = fish_accent_colors.get(type, Color.WHITE)

	# Apply to body mesh
	var body := fish.get_node_or_null("Body")
	if body and body is MeshInstance3D:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.3
		mat.metallic = 0.1
		mat.emission_enabled = true
		mat.emission = color * 0.15
		mat.emission_energy_multiplier = 0.5
		body.material_override = mat

	# Apply to tail mesh
	var tail := fish.get_node_or_null("Tail")
	if tail and tail is MeshInstance3D:
		var tail_mat := StandardMaterial3D.new()
		tail_mat.albedo_color = color.lerp(accent, 0.3)
		tail_mat.roughness = 0.4
		tail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tail_mat.albedo_color.a = 0.85
		tail.material_override = tail_mat

	# Apply to fins
	for fin_name in ["DorsalFin", "PectoralFin"]:
		var fin := fish.get_node_or_null(fin_name)
		if fin and fin is MeshInstance3D:
			var fin_mat := StandardMaterial3D.new()
			fin_mat.albedo_color = color.lightened(0.2)
			fin_mat.roughness = 0.5
			fin_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fin_mat.albedo_color.a = 0.7
			fin.material_override = fin_mat

	# Eye
	var eye := fish.get_node_or_null("Eye")
	if eye and eye is MeshInstance3D:
		var eye_mat := StandardMaterial3D.new()
		eye_mat.albedo_color = Color(0.05, 0.05, 0.08)
		eye_mat.roughness = 0.1
		eye_mat.metallic = 0.3
		eye.material_override = eye_mat

	var eye_white := fish.get_node_or_null("EyeWhite")
	if eye_white and eye_white is MeshInstance3D:
		var ew_mat := StandardMaterial3D.new()
		ew_mat.albedo_color = Color(0.95, 0.95, 0.95)
		ew_mat.roughness = 0.2
		eye_white.material_override = ew_mat

func _on_right_click(pos: Vector2) -> void:
	# Only allow feeding in the top 25% of the screen
	var viewport_height := get_viewport().get_visible_rect().size.y
	if pos.y <= viewport_height * 0.25:
		_drop_food_at_screen_pos(pos)

func _on_left_click(pos: Vector2) -> void:
	# Tap the glass — scare nearby fish
	var world_pos := _screen_to_world(pos)
	if world_pos != Vector3.ZERO:
		for fish in fish_container.get_children():
			if fish is Fish3D and fish.position.distance_to(world_pos) < 3.0:
				fish.scare(world_pos)

func _drop_food_at_screen_pos(screen_pos: Vector2) -> void:
	var world_pos := _screen_to_world(screen_pos)
	if world_pos == Vector3.ZERO:
		return

	# Clamp food to top of tank
	world_pos.y = tank_max.y

	if food_scene:
		var food := food_scene.instantiate()
		food.position = world_pos
		food_container.add_child(food)

		# Notify nearby fish
		for fish in fish_container.get_children():
			if fish is Fish3D and fish.position.distance_to(world_pos) < 5.0:
				fish.feed(world_pos)

func _screen_to_world(screen_pos: Vector2) -> Vector3:
	if not camera:
		return Vector3.ZERO

	# Cast ray from camera through screen position
	var from := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)

	# Intersect with the Z=0 plane (center of tank)
	if abs(direction.z) < 0.001:
		return Vector3.ZERO

	var t := -from.z / direction.z
	if t < 0:
		return Vector3.ZERO

	var hit := from + direction * t
	hit.x = clamp(hit.x, tank_min.x, tank_max.x)
	hit.y = clamp(hit.y, tank_min.y, tank_max.y)
	return hit
