extends Node2D
class_name Aquarium

## Main aquarium enclosure — manages fish, decorations, food, and water effects.

@onready var fish_container: Node2D = $FishContainer
@onready var decoration_container: Node2D = $DecorationContainer
@onready var particle_container: Node2D = $ParticleContainer
@onready var water_overlay: ColorRect = $WaterOverlay
@onready var background: Sprite2D = $Background

var food_scene: PackedScene = preload("res://scenes/food_particle.tscn")

# Fish textures mapped by type
var fish_textures: Dictionary = {
	"clownfish": preload("res://assets/sprites/fish_clownfish.svg"),
	"blue_tang": preload("res://assets/sprites/fish_blue_tang.svg"),
	"goldfish": preload("res://assets/sprites/fish_goldfish.svg"),
}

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
	var fish_scene := preload("res://scenes/fish.tscn")
	var fish: Fish = fish_scene.instantiate()
	fish.fish_type = type
	fish.fish_name = fish_name
	fish.position = pos
	fish_container.add_child(fish)

	# Assign the correct texture for this fish type
	if fish_textures.has(type):
		var texture: Texture2D = fish_textures[type]
		var frames := SpriteFrames.new()
		frames.add_animation("swim")
		frames.add_frame("swim", texture)
		frames.set_animation_loop("swim", true)
		fish.get_node("Sprite").sprite_frames = frames
		fish.get_node("Sprite").play("swim")
		fish.get_node("Shadow").texture = texture

	return fish

func _on_right_click(pos: Vector2) -> void:
	# Only allow feeding in the top 25% of the tank (water surface)
	var viewport_height := get_viewport().get_visible_rect().size.y
	if pos.y <= viewport_height * 0.25:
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
