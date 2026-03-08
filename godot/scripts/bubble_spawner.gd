extends Node3D

## Spawns 3D bubbles that rise from the bottom of the tank.

@export var spawn_interval: float = 0.8
@export var bubble_count: int = 1

var timer: float = 0.0

func _process(delta: float) -> void:
	timer += delta
	if timer >= spawn_interval:
		timer = 0.0
		_spawn_bubble()

func _spawn_bubble() -> void:
	for i in range(bubble_count):
		var bubble := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		var size := randf_range(0.02, 0.08)
		mesh.radius = size
		mesh.height = size * 2.0
		bubble.mesh = mesh

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.7, 0.85, 1.0, 0.25)
		mat.roughness = 0.1
		mat.metallic = 0.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.5, 0.7, 1.0)
		mat.emission_energy_multiplier = 0.2
		bubble.material_override = mat

		bubble.position = Vector3(
			randf_range(-3.5, 3.5),
			-1.8,
			randf_range(-1.2, 1.0),
		)

		add_child(bubble)

		# Animate rising via a tween
		var rise_time := randf_range(4.0, 8.0)
		var target_y := randf_range(1.5, 2.0)
		var drift_x := randf_range(-0.5, 0.5)

		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(bubble, "position:y", target_y, rise_time).set_ease(Tween.EASE_OUT)
		tween.tween_property(bubble, "position:x", bubble.position.x + drift_x, rise_time)
		# Wobble in z
		tween.tween_property(bubble, "position:z",
			bubble.position.z + randf_range(-0.3, 0.3), rise_time * 0.5).set_ease(Tween.EASE_IN_OUT)

		# Fade and remove
		tween.chain().tween_callback(bubble.queue_free)
