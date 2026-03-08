extends Node2D
class_name Aquarium

## Main aquarium enclosure — manages fish, decorations, food, and water effects.

@onready var fish_container: Node2D = $FishContainer
@onready var decoration_container: Node2D = $DecorationContainer
@onready var particle_container: Node2D = $ParticleContainer
@onready var water_overlay: ColorRect = $WaterOverlay
@onready var background: Sprite2D = $Background

var food_scene: PackedScene = preload("res://scenes/food_particle.tscn")

func _ready() -> void:
	InputManager.right_clicked.connect(_on_right_click)
	InputManager.left_clicked.connect(_on_left_click)
	_load_aquarium_state()

func _load_aquarium_state() -> void:
	var data: Dictionary = SaveManager.aquarium_data
	if data.is_empty():
		return

	# Spawn saved fish
	for fish_data in data.get("fish", []):
		spawn_fish(fish_data["type"], fish_data["name"],
			Vector2(fish_data["x"], fish_data["y"]))

func spawn_fish(type: String, fish_name: String, pos: Vector2) -> Fish:
	# For now create a placeholder fish — will use proper scenes per type later
	var fish_scene := preload("res://scenes/fish.tscn")
	var fish: Fish = fish_scene.instantiate()
	fish.fish_type = type
	fish.fish_name = fish_name
	fish.position = pos
	fish_container.add_child(fish)
	return fish

func _on_right_click(pos: Vector2) -> void:
	# Right click = drop food
	drop_food(pos)

func _on_left_click(pos: Vector2) -> void:
	# Tap the glass — scares nearby fish
	InputManager.tap_glass.emit(pos)
	_spawn_tap_ripple(pos)

func drop_food(pos: Vector2) -> void:
	if food_scene:
		var food := food_scene.instantiate()
		food.position = pos
		particle_container.add_child(food)

		# Notify nearby fish
		for fish in fish_container.get_children():
			if fish is Fish and fish.position.distance_to(pos) < 400.0:
				fish.feed(pos)

func _spawn_tap_ripple(pos: Vector2) -> void:
	# TODO: Spawn a ripple effect at tap position
	pass
