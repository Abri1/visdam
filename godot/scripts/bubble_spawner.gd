extends Node3D

## Air pump bubble spawner — uses GPUParticles3D for efficient rendering.
## Single draw call instead of individual MeshInstance3D nodes per bubble.

# Air stone position (back-left corner of tank)
@export var air_stone_position := Vector3(-3.0, -1.7, -1.0)
@export var bubble_rate: float = 0.15  # base seconds between bubbles
@export var stream_width: float = 0.15  # how spread out the stream is

var air_stone_mesh: MeshInstance3D = null
var air_tube_mesh: MeshInstance3D = null
var bubble_particles: GPUParticles3D = null
var rate_scale: float = 1.0

func _ready() -> void:
	_create_air_stone()
	_create_air_tube()
	_create_bubble_particles()

func _create_air_stone() -> void:
	air_stone_mesh = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.06
	mesh.bottom_radius = 0.07
	mesh.height = 0.12
	air_stone_mesh.mesh = mesh
	air_stone_mesh.position = air_stone_position

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.4, 0.42)
	mat.roughness = 0.95
	air_stone_mesh.material_override = mat
	add_child(air_stone_mesh)

func _create_air_tube() -> void:
	air_tube_mesh = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.012
	mesh.bottom_radius = 0.012
	mesh.height = 1.0
	air_tube_mesh.mesh = mesh

	air_tube_mesh.position = Vector3(
		air_stone_position.x,
		air_stone_position.y,
		air_stone_position.z - 0.5
	)
	air_tube_mesh.rotation.x = deg_to_rad(90)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.35, 0.15)
	mat.roughness = 0.6
	air_tube_mesh.material_override = mat
	add_child(air_tube_mesh)

func _create_bubble_particles() -> void:
	bubble_particles = GPUParticles3D.new()
	bubble_particles.name = "BubbleParticles"
	bubble_particles.amount = 40
	bubble_particles.lifetime = 5.0
	bubble_particles.speed_scale = 1.0
	bubble_particles.emitting = true
	bubble_particles.position = Vector3(
		air_stone_position.x,
		air_stone_position.y + 0.08,
		air_stone_position.z
	)
	bubble_particles.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 4, 2))

	# Process material — controls particle physics
	var mat = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(stream_width, 0.01, stream_width * 0.5)

	# Rise upward
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 8.0
	mat.initial_velocity_min = 0.5
	mat.initial_velocity_max = 0.8
	mat.gravity = Vector3(0, 0.1, 0)  # slight upward boost

	# Wobble via turbulence
	mat.turbulence_enabled = true
	mat.turbulence_noise_strength = 0.8
	mat.turbulence_noise_speed_random = 0.5
	mat.turbulence_noise_speed = Vector3(0.3, 0.1, 0.3)
	mat.turbulence_noise_scale = 4.0
	mat.turbulence_influence_min = 0.3
	mat.turbulence_influence_max = 0.6

	# Size variation — small to medium bubbles
	mat.scale_min = 0.4
	mat.scale_max = 1.2

	# Slight growth over lifetime
	mat.scale_curve = _create_scale_curve()

	# Fade out near the top
	mat.color = Color(0.75, 0.88, 1.0, 0.3)
	mat.color_ramp = _create_fade_gradient()

	bubble_particles.process_material = mat

	# Draw pass — single small sphere
	var sphere = SphereMesh.new()
	sphere.radius = 0.03
	sphere.height = 0.06

	var draw_mat = StandardMaterial3D.new()
	draw_mat.albedo_color = Color(0.75, 0.88, 1.0, 0.2)
	draw_mat.roughness = 0.05
	draw_mat.metallic = 0.3
	draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw_mat.emission_enabled = true
	draw_mat.emission = Color(0.5, 0.7, 1.0)
	draw_mat.emission_energy_multiplier = 0.15
	draw_mat.rim_enabled = true
	draw_mat.rim = 0.6
	draw_mat.rim_tint = 0.3
	sphere.material = draw_mat

	bubble_particles.draw_pass_1 = sphere
	add_child(bubble_particles)

func _create_scale_curve() -> Curve:
	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.8))
	curve.add_point(Vector2(0.5, 1.0))
	curve.add_point(Vector2(0.85, 1.3))
	curve.add_point(Vector2(1.0, 1.5))
	return curve

func _create_fade_gradient() -> Gradient:
	var gradient = Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.6))
	gradient.add_point(0.7, Color(1, 1, 1, 0.4))
	gradient.set_color(gradient.get_point_count() - 1, Color(1, 1, 1, 0.0))
	return gradient

func set_rate_scale(scale: float) -> void:
	rate_scale = clamp(scale, 0.0, 1.0)
	if bubble_particles:
		if rate_scale <= 0.0:
			bubble_particles.emitting = false
		else:
			bubble_particles.emitting = true
			bubble_particles.speed_scale = rate_scale
