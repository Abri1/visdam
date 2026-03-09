extends MeshInstance3D

## Tap ripple effect — spawned at the point of a glass tap.
## Expands concentric rings outward then fades and self-destructs.

var time_alive: float = 0.0
var duration: float = 0.8
var shader_mat: ShaderMaterial = null

func _ready() -> void:
	# Create a quad facing the camera
	var quad = QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	mesh = quad

	var shader = load("res://assets/shaders/tap_ripple.gdshader")
	if shader:
		shader_mat = ShaderMaterial.new()
		shader_mat.shader = shader
		shader_mat.set_shader_parameter("time_alive", 0.0)
		shader_mat.set_shader_parameter("max_radius", 1.0)
		shader_mat.set_shader_parameter("duration", duration)
		shader_mat.set_shader_parameter("ripple_color", Color(0.4, 0.6, 0.85, 0.2))
		shader_mat.set_shader_parameter("ring_count", 3.0)
		material_override = shader_mat

func _process(delta: float) -> void:
	time_alive += delta
	if shader_mat:
		shader_mat.set_shader_parameter("time_alive", time_alive)
	if time_alive >= duration:
		queue_free()
