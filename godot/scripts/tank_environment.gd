extends Node3D

## Manages the 3D tank environment — tank frame, sand, water effects,
## lighting atmosphere, and decorations.

var current_tank_type: String = "saltwater"
var world_env_node: WorldEnvironment = null

func _ready() -> void:
	_create_tank_frame()
	_create_tank()
	_create_sand()
	_create_water_surface()
	_create_caustics()
	_create_god_rays()
	_create_floating_particles()
	_create_world_environment()

func apply_tank_type(tank_type: String) -> void:
	## Apply visual theme for the given tank type.
	current_tank_type = tank_type
	var cfg = TankConfig.get_tank_type_data(tank_type)

	# Update environment
	if world_env_node and world_env_node.environment:
		var env = world_env_node.environment
		env.fog_light_color = cfg["fog_color"]
		env.fog_density = cfg["fog_density"]
		env.volumetric_fog_density = cfg["volumetric_fog_density"]
		env.volumetric_fog_albedo = cfg["volumetric_fog_albedo"]
		env.ambient_light_color = cfg["ambient_color"]
		env.background_color = cfg["background_color"]

	# Update caustics color
	var caustics = get_node_or_null("Caustics")
	if caustics and caustics.material_override:
		caustics.material_override.set_shader_parameter("caustic_color", cfg["caustic_color"])

	# Update god ray color
	var rays = get_node_or_null("GodRays")
	if rays and rays.material_override:
		rays.material_override.set_shader_parameter("ray_color", cfg["god_ray_color"])

	# Update water surface
	var surface = get_node_or_null("WaterSurface")
	if surface and surface.material_override:
		surface.material_override.set_shader_parameter("line_color", cfg["water_surface_color"])

func load_placed_decorations(decorations: Array) -> void:
	## Load saved decorations. Called by aquarium_3d after apply_tank_type.
	if decorations.size() > 0:
		for data in decorations:
			var pos = Vector3(data.get("x", 0), data.get("y", -1.7), data.get("z", 0))
			var model_path: String = data.get("model", "")
			var scl: float = data.get("scale", 0.5)
			var rot: float = data.get("rot", 0.0)
			var dec = _create_decoration(data.get("type", "rock"), pos)
			dec.decoration_id = data.get("id", "")
			if model_path != "":
				var scene = load(model_path)
				if scene:
					dec.get_node("Mesh").visible = false
					var model = scene.instantiate()
					# If a specific mesh node is requested, extract just that node
					var mesh_node_name: String = data.get("mesh_node", "")
					if mesh_node_name != "":
						var target = model.find_child(mesh_node_name, true, false)
						if target:
							var extracted = target.duplicate()
							extracted.scale = Vector3.ONE * scl
							extracted.rotation.y = rot
							dec.add_child(extracted)
							model.queue_free()
						else:
							model.scale = Vector3.ONE * scl
							model.rotation.y = rot
							dec.add_child(model)
					else:
						model.scale = Vector3.ONE * scl
						model.rotation.y = rot
						dec.add_child(model)
					_play_decoration_animation(dec)
	else:
		_spawn_default_decorations()

func _spawn_default_decorations() -> void:
	## Spawn decorations appropriate for the current tank type.
	var type_data = TankConfig.get_tank_type_data(current_tank_type)
	var default_decs: Array = type_data.get("default_decorations", [])

	# Place a few of each default decoration type
	for dec_id in default_decs:
		var catalog = TankConfig.DECORATION_CATALOG.get(dec_id, {})
		if catalog.is_empty():
			continue
		var model_path: String = catalog.get("model", "")
		var scene = load(model_path)
		if scene == null:
			continue
		var scl: float = catalog.get("scale", 0.5)
		var mesh_node_name: String = catalog.get("mesh_node", "")
		# Place 2-3 of each at random positions
		var count = randi_range(2, 3)
		for i in count:
			var pos = Vector3(
				randf_range(-3.5, 3.5),
				-1.7,
				randf_range(-2.0, 0.0)
			)
			var rot = randf_range(0.0, TAU)
			_place_glb_decoration(dec_id, pos, scene, scl, rot, model_path, mesh_node_name)

# ──────────────────────────── Tank frame ────────────────────────────

func _create_tank_frame() -> void:
	var frame_mat = StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.02, 0.02, 0.03)
	frame_mat.roughness = 0.4
	frame_mat.metallic = 0.2

	_add_frame_bar(Vector3(0, 2.35, 0.3), Vector3(9.4, 0.12, 0.5), frame_mat)
	_add_frame_bar(Vector3(0, -2.0, 0.3), Vector3(9.4, 0.1, 0.5), frame_mat)
	_add_frame_bar(Vector3(-4.65, 0.18, 0.3), Vector3(0.1, 4.5, 0.5), frame_mat)
	_add_frame_bar(Vector3(4.65, 0.18, 0.3), Vector3(0.1, 4.5, 0.5), frame_mat)

	var glass = MeshInstance3D.new()
	var glass_mesh = PlaneMesh.new()
	glass_mesh.size = Vector2(9.0, 0.06)
	glass.mesh = glass_mesh
	glass.rotation.x = deg_to_rad(90)
	glass.position = Vector3(0, 2.28, 0.4)
	var glass_mat = StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.5, 0.6, 0.7, 0.12)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.4, 0.5, 0.6)
	glass_mat.emission_energy_multiplier = 0.15
	glass.material_override = glass_mat
	add_child(glass)

func _add_frame_bar(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var bar = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	bar.mesh = mesh
	bar.position = pos
	bar.material_override = mat
	add_child(bar)

# ──────────────────────────── Tank structure ────────────────────────────

func _create_tank() -> void:
	var back = MeshInstance3D.new()
	var back_mesh = PlaneMesh.new()
	back_mesh.size = Vector2(9.0, 5.0)
	back.mesh = back_mesh
	back.position = Vector3(0, 0, -3.0)
	back.rotation.x = deg_to_rad(90)
	var back_mat = StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.015, 0.045, 0.1, 1.0)
	back_mat.roughness = 0.95
	back.material_override = back_mat
	add_child(back)

	for side in [-1.0, 1.0]:
		var wall = MeshInstance3D.new()
		var wall_mesh = PlaneMesh.new()
		wall_mesh.size = Vector2(5.0, 5.0)
		wall.mesh = wall_mesh
		wall.position = Vector3(side * 4.5, 0, -1.0)
		wall.rotation.x = deg_to_rad(90)
		wall.rotation.y = deg_to_rad(-90 * side)
		var wall_mat = StandardMaterial3D.new()
		wall_mat.albedo_color = Color(0.01, 0.04, 0.1, 0.7)
		wall_mat.roughness = 0.95
		wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wall.material_override = wall_mat
		add_child(wall)

	var ceiling = MeshInstance3D.new()
	var ceiling_mesh = PlaneMesh.new()
	ceiling_mesh.size = Vector2(9.0, 5.0)
	ceiling.mesh = ceiling_mesh
	ceiling.position = Vector3(0, 2.3, -1.0)
	ceiling.rotation.x = deg_to_rad(180)
	var ceiling_mat = StandardMaterial3D.new()
	ceiling_mat.albedo_color = Color(0.008, 0.02, 0.04, 1.0)
	ceiling_mat.roughness = 1.0
	ceiling.material_override = ceiling_mat
	add_child(ceiling)

func _create_sand() -> void:
	# Try to load the 3D sand bed model with debris
	var sand_scene = load("res://assets/models/decorations/sand_bed.glb")
	if sand_scene:
		var sand_model = sand_scene.instantiate()
		sand_model.position = Vector3(0, -1.8, 0)
		sand_model.scale = Vector3(1.0, 1.0, 1.0)
		add_child(sand_model)
		# Apply new PBR sand texture to all MeshInstance3D children
		var sand_mat = _make_sand_material()
		for child in sand_model.find_children("*", "MeshInstance3D", true):
			child.material_override = sand_mat
	else:
		# Fallback: flat plane with PBR textures
		var sand = MeshInstance3D.new()
		var sand_mesh = PlaneMesh.new()
		sand_mesh.size = Vector2(9.0, 5.0)
		sand.mesh = sand_mesh
		sand.position = Vector3(0, -1.8, 0)

		sand.material_override = _make_sand_material()
		add_child(sand)

func _load_img_tex(abs_path: String) -> ImageTexture:
	var img := Image.new()
	if img.load(abs_path) == OK:
		return ImageTexture.create_from_image(img)
	return null

func _make_sand_material() -> StandardMaterial3D:
	var base := ProjectSettings.globalize_path("res://assets/textures/sand/")
	var mat := StandardMaterial3D.new()
	var color_tex  := _load_img_tex(base + "Ground093A_2K-JPG_Color.jpg")
	var normal_tex := _load_img_tex(base + "Ground093A_2K-JPG_NormalGL.jpg")
	var rough_tex  := _load_img_tex(base + "Ground093A_2K-JPG_Roughness.jpg")
	var ao_tex     := _load_img_tex(base + "Ground093A_2K-JPG_AmbientOcclusion.jpg")
	if color_tex:
		mat.albedo_texture = color_tex
	else:
		mat.albedo_color = Color(0.55, 0.48, 0.37)
	if normal_tex:
		mat.normal_enabled = true
		mat.normal_texture = normal_tex
	if rough_tex:
		mat.roughness_texture = rough_tex
	else:
		mat.roughness = 0.95
	if ao_tex:
		mat.ao_enabled = true
		mat.ao_texture = ao_tex
	mat.uv1_scale = Vector3(4, 4, 1)
	return mat

# ──────────────────────────── Water effects ────────────────────────────

func _create_water_surface() -> void:
	var surface = MeshInstance3D.new()
	surface.name = "WaterSurface"
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(9.0, 1.0)
	mesh.subdivide_width = 80
	mesh.subdivide_depth = 8
	surface.mesh = mesh
	surface.rotation.x = deg_to_rad(90)
	surface.position = Vector3(0, 2.15, -0.5)

	var shader = load("res://assets/shaders/water_surface.gdshader")
	if shader:
		var mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("line_color", Color(0.4, 0.6, 0.8, 0.35))
		mat.set_shader_parameter("glow_color", Color(0.12, 0.25, 0.45, 0.1))
		mat.set_shader_parameter("speed", 0.35)
		mat.set_shader_parameter("wave_scale", 4.5)
		mat.set_shader_parameter("wave_height", 0.1)
		surface.material_override = mat
	add_child(surface)

func _create_caustics() -> void:
	var caustics = MeshInstance3D.new()
	caustics.name = "Caustics"
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(9.0, 5.0)
	caustics.mesh = mesh
	caustics.position = Vector3(0, -1.78, 0)

	var shader = load("res://assets/shaders/caustics_3d.gdshader")
	if shader:
		var mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("speed", 0.3)
		mat.set_shader_parameter("scale", 8.0)
		mat.set_shader_parameter("intensity", 0.18)
		mat.set_shader_parameter("caustic_color", Color(0.35, 0.6, 0.85, 1.0))
		caustics.material_override = mat
	add_child(caustics)

func _create_god_rays() -> void:
	var rays = MeshInstance3D.new()
	rays.name = "GodRays"
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(10.0, 5.0)
	rays.mesh = mesh
	rays.position = Vector3(0, 0.3, -1.5)
	rays.rotation.x = deg_to_rad(90)

	var shader = load("res://assets/shaders/god_rays.gdshader")
	if shader:
		var mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("ray_count", 7.0)
		mat.set_shader_parameter("ray_speed", 0.04)
		mat.set_shader_parameter("ray_intensity", 0.2)
		mat.set_shader_parameter("ray_color", Color(0.4, 0.65, 0.9, 1.0))
		mat.set_shader_parameter("ray_sharpness", 2.5)
		mat.set_shader_parameter("ray_angle", 0.15)
		rays.material_override = mat
	add_child(rays)

func _create_floating_particles() -> void:
	var particles = GPUParticles3D.new()
	particles.name = "FloatingDust"
	particles.amount = 150
	particles.lifetime = 15.0
	particles.speed_scale = 0.25
	particles.visibility_aabb = AABB(Vector3(-5, -2.5, -3), Vector3(10, 5, 5))
	particles.emitting = true

	var mat = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(4.2, 1.8, 2.5)
	mat.direction = Vector3(0.2, 0.3, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 0.01
	mat.initial_velocity_max = 0.06
	mat.gravity = Vector3(0, 0.005, 0)
	mat.scale_min = 0.3
	mat.scale_max = 1.2
	particles.process_material = mat

	var draw_pass = SphereMesh.new()
	draw_pass.radius = 0.006
	draw_pass.height = 0.012
	particles.draw_pass_1 = draw_pass

	var draw_mat = StandardMaterial3D.new()
	draw_mat.albedo_color = Color(0.75, 0.82, 0.9, 0.25)
	draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw_mat.emission_enabled = true
	draw_mat.emission = Color(0.5, 0.6, 0.7)
	draw_mat.emission_energy_multiplier = 0.15
	draw_pass.material = draw_mat

	add_child(particles)

func _create_world_environment() -> void:
	var env = Environment.new()

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.04, 0.08, 1.0)

	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.14, 0.24)
	env.fog_density = 0.015
	env.fog_light_energy = 0.35

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	env.volumetric_fog_albedo = Color(0.08, 0.16, 0.28)
	env.volumetric_fog_emission = Color(0.03, 0.08, 0.15)
	env.volumetric_fog_emission_energy = 0.5
	env.volumetric_fog_length = 12.0

	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 0.7

	env.tonemap_exposure = 0.95

	env.ambient_light_color = Color(0.1, 0.18, 0.28)
	env.ambient_light_energy = 0.5
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR

	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 0.5

	env.ssr_enabled = true
	env.ssr_max_steps = 32
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0

	world_env_node = WorldEnvironment.new()
	world_env_node.name = "WorldEnvironment"
	world_env_node.environment = env
	add_child(world_env_node)

# ──────────────────────────── Decorations ────────────────────────────

func _place_glb_decoration(type: String, pos: Vector3, scene: PackedScene, scl: float, rot: float, model_path: String, mesh_node_name: String = "") -> void:
	var dec = _create_decoration(type, pos)
	dec.get_node("Mesh").visible = false
	var model = scene.instantiate()
	if mesh_node_name != "":
		var target = model.find_child(mesh_node_name, true, false)
		if target:
			var extracted = target.duplicate()
			extracted.scale = Vector3.ONE * scl
			extracted.rotation.y = rot
			dec.add_child(extracted)
			model.queue_free()
		else:
			model.scale = Vector3.ONE * scl
			model.rotation.y = rot
			dec.add_child(model)
	else:
		model.scale = Vector3.ONE * scl
		model.rotation.y = rot
		dec.add_child(model)
	_play_decoration_animation(dec)
	dec.set_meta("model_path", model_path)
	dec.set_meta("model_scale", scl)
	dec.set_meta("model_rot", rot)

func _create_decoration(type: String, pos: Vector3) -> Node:
	var dec = Node3D.new()
	dec.set_script(load("res://scripts/decoration_3d.gd"))
	dec.decoration_type = type
	dec.position = pos

	var mesh_node = MeshInstance3D.new()
	mesh_node.name = "Mesh"
	dec.add_child(mesh_node)

	var area = Area3D.new()
	area.name = "ClickArea"
	var col = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = 0.5
	col.shape = shape
	area.add_child(col)
	dec.add_child(area)

	add_child(dec)
	return dec

func _play_decoration_animation(model: Node) -> void:
	## Find and play any AnimationPlayer in the model (e.g. kelp sway, chest open).
	for child in _get_all_children(model):
		if child is AnimationPlayer:
			var anim_player: AnimationPlayer = child
			var anim_list = anim_player.get_animation_list()
			if anim_list.size() > 0:
				var anim_name = anim_list[0]
				for aname in anim_list:
					var lower = aname.to_lower()
					if lower.find("sway") >= 0 or lower.find("idle") >= 0 or lower.find("loop") >= 0:
						anim_name = aname
						break
				anim_player.play(anim_name)
				anim_player.speed_scale = randf_range(0.7, 1.3)
			return

func _get_all_children(node: Node) -> Array:
	var result: Array = []
	for child in node.get_children():
		result.append(child)
		result.append_array(_get_all_children(child))
	return result
