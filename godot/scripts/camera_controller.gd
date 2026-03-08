extends Camera3D

## Aquarium camera with subtle idle sway for a living feel.

@export var sway_amount: float = 0.05
@export var sway_speed: float = 0.3

var base_position: Vector3
var base_rotation: Vector3

func _ready() -> void:
	base_position = position
	base_rotation = rotation

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001

	# Gentle position sway
	position.x = base_position.x + sin(t * sway_speed) * sway_amount
	position.y = base_position.y + sin(t * sway_speed * 0.7 + 1.0) * sway_amount * 0.5

	# Very subtle rotation
	rotation.z = base_rotation.z + sin(t * sway_speed * 0.5) * 0.003
