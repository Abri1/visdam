extends RigidBody3D

## 3D Food particle — sinks slowly, eaten by fish.

@export var lifetime: float = 15.0

var time_alive: float = 0.0

func _ready() -> void:
	gravity_scale = 0.1
	linear_damp = 2.0
	# Small random horizontal push
	apply_impulse(Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)))

func _process(delta: float) -> void:
	# Gentle horizontal drift
	var drift := Vector3(
		sin(Time.get_ticks_msec() * 0.001 + position.x) * 0.002,
		0,
		cos(Time.get_ticks_msec() * 0.0015 + position.z) * 0.002,
	)
	apply_central_force(drift)

	time_alive += delta
	if time_alive >= lifetime:
		queue_free()

	# Fade out near end of life
	if time_alive > lifetime * 0.7:
		var mesh := get_node_or_null("MeshInstance3D")
		if mesh and mesh.material_override:
			var alpha := lerp(1.0, 0.0, (time_alive - lifetime * 0.7) / (lifetime * 0.3))
			mesh.material_override.albedo_color.a = alpha

	# Remove if it sinks to bottom
	if position.y < -2.0:
		queue_free()

func eat() -> void:
	queue_free()
