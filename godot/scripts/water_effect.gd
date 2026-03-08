extends ColorRect

## Lightweight water overlay — tints the scene blue and adds subtle caustic movement.

@export var water_color: Color = Color(0.1, 0.3, 0.6, 0.15)
@export var caustic_speed: float = 0.5
@export var caustic_intensity: float = 0.05

func _ready() -> void:
	color = water_color
	# Apply the water shader if available
	if material:
		material.set_shader_parameter("caustic_speed", caustic_speed)
		material.set_shader_parameter("caustic_intensity", caustic_intensity)
