extends CanvasLayer

## Full-screen underwater effects overlay.
## Applies distortion + vignette as separate passes.

func _ready() -> void:
	layer = 10  # above 3D but below UI panels

	# Pass 1: Subtle underwater distortion
	var distortion_rect = ColorRect.new()
	distortion_rect.name = "DistortionRect"
	distortion_rect.anchors_preset = Control.PRESET_FULL_RECT
	distortion_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var distortion_shader = load("res://assets/shaders/underwater_distortion.gdshader")
	if distortion_shader:
		var mat = ShaderMaterial.new()
		mat.shader = distortion_shader
		mat.set_shader_parameter("distortion_strength", 0.001)
		mat.set_shader_parameter("wave_speed", 0.35)
		mat.set_shader_parameter("wave_scale_x", 7.0)
		mat.set_shader_parameter("wave_scale_y", 5.0)
		mat.set_shader_parameter("chromatic_amount", 0.0)
		distortion_rect.material = mat
	add_child(distortion_rect)

	# Pass 2: Vignette + color grading
	var vignette_rect = ColorRect.new()
	vignette_rect.name = "VignetteRect"
	vignette_rect.anchors_preset = Control.PRESET_FULL_RECT
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vignette_shader = load("res://assets/shaders/vignette.gdshader")
	if vignette_shader:
		var mat = ShaderMaterial.new()
		mat.shader = vignette_shader
		mat.set_shader_parameter("vignette_strength", 0.5)
		mat.set_shader_parameter("vignette_radius", 0.9)
		mat.set_shader_parameter("vignette_color", Color(0.005, 0.02, 0.05))
		mat.set_shader_parameter("tint_color", Color(0.88, 0.94, 1.0))
		mat.set_shader_parameter("tint_strength", 0.06)
		vignette_rect.material = mat
	add_child(vignette_rect)
