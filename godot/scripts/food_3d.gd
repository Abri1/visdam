extends RigidBody3D

## 3D Food particle — sinks slowly, eaten by fish.

@export var lifetime: float = 15.0
var time_alive: float = 0.0

func _ready() -> void:
	gravity_scale = 0.1
	linear_damp = 2.0

	# Create mesh if not already set
	var mesh_node = get_node_or_null("MeshInstance3D")
	if mesh_node != null and mesh_node.mesh == null:
		var sphere = SphereMesh.new()
		sphere.radius = 0.03
		sphere.height = 0.06
		mesh_node.mesh = sphere
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.43, 0.33, 1.0)
		mat.roughness = 0.8
		mesh_node.material_override = mat

	# Create collision if not already set
	var col_node = get_node_or_null("CollisionShape3D")
	if col_node != null and col_node.shape == null:
		var shape = SphereShape3D.new()
		shape.radius = 0.04
		col_node.shape = shape

	apply_impulse(Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)))

func _process(delta: float) -> void:
	var drift = Vector3(
		sin(Time.get_ticks_msec() * 0.001 + position.x) * 0.002,
		0,
		cos(Time.get_ticks_msec() * 0.0015 + position.z) * 0.002
	)
	apply_central_force(drift)

	time_alive += delta
	if time_alive >= lifetime:
		queue_free()
		return

	if position.y < -2.0:
		queue_free()

func eat() -> void:
	queue_free()
