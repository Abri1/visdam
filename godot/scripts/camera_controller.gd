extends Camera3D

## Aquarium camera with subtle idle sway and mouse parallax for depth.

@export var sway_amount: float = 0.05
@export var sway_speed: float = 0.3
@export var parallax_strength: float = 0.15
@export var parallax_smoothing: float = 3.0
@export var parallax_enabled: bool = true

var base_position: Vector3
var base_rotation: Vector3
var mouse_offset: Vector2 = Vector2.ZERO
var target_mouse_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	base_position = position
	base_rotation = rotation

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001

	# Mouse parallax — map mouse position to -1..1 range
	if parallax_enabled:
		var viewport = get_viewport()
		if viewport:
			var screen_size = viewport.get_visible_rect().size
			if screen_size.x > 0 and screen_size.y > 0:
				var mouse_pos = viewport.get_mouse_position()
				target_mouse_offset.x = (mouse_pos.x / screen_size.x - 0.5) * 2.0
				target_mouse_offset.y = (mouse_pos.y / screen_size.y - 0.5) * 2.0
	else:
		target_mouse_offset = Vector2.ZERO

	# Smooth the mouse tracking so it feels gentle
	mouse_offset = mouse_offset.lerp(target_mouse_offset, parallax_smoothing * delta)

	# Gentle position sway + mouse parallax
	position.x = base_position.x + sin(t * sway_speed) * sway_amount + mouse_offset.x * parallax_strength
	position.y = base_position.y + sin(t * sway_speed * 0.7 + 1.0) * sway_amount * 0.5 - mouse_offset.y * parallax_strength * 0.6

	# Very subtle rotation — tilt toward mouse for depth effect
	rotation.z = base_rotation.z + sin(t * sway_speed * 0.5) * 0.003
	rotation.y = base_rotation.y - mouse_offset.x * 0.008
	rotation.x = base_rotation.x + mouse_offset.y * 0.005
