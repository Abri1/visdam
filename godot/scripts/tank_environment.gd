extends Node3D

## Manages the 3D tank environment — sand, rocks, plants, glass, and lighting.

func _ready() -> void:
	_create_tank()
	_create_sand()
	_create_rocks()
	_create_plants()
	_create_coral()

func _create_tank() -> void:
	# Back glass panel
	var back := MeshInstance3D.new()
	var back_mesh := PlaneMesh.new()
	back_mesh.size = Vector2(9.0, 4.5)
	back.mesh = back_mesh
	back.position = Vector3(0, 0, -2.0)
	back.rotation.x = deg_to_rad(90)
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.03, 0.1, 0.2, 1.0)
	back_mat.roughness = 0.9
	back.material_override = back_mat
	add_child(back)

func _create_sand() -> void:
	var sand := MeshInstance3D.new()
	var sand_mesh := PlaneMesh.new()
	sand_mesh.size = Vector2(9.0, 4.0)
	sand.mesh = sand_mesh
	sand.position = Vector3(0, -1.8, 0)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.55, 0.48, 0.37)
	sand_mat.roughness = 0.95
	sand.material_override = sand_mat
	add_child(sand)

func _create_rocks() -> void:
	var rock_positions := [
		Vector3(-3.5, -1.6, -0.5),
		Vector3(-3.2, -1.5, -0.3),
		Vector3(3.0, -1.6, 0.2),
		Vector3(3.4, -1.55, -0.1),
		Vector3(0.5, -1.65, -0.8),
	]
	var rock_sizes := [
		Vector3(0.6, 0.3, 0.5),
		Vector3(0.4, 0.25, 0.35),
		Vector3(0.8, 0.4, 0.6),
		Vector3(0.5, 0.3, 0.4),
		Vector3(0.35, 0.2, 0.3),
	]

	for i in range(rock_positions.size()):
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rock_sizes[i].x
		mesh.height = rock_sizes[i].y * 2.0
		rock.mesh = mesh
		rock.position = rock_positions[i]
		rock.scale = rock_sizes[i] / rock_sizes[i].x  # Non-uniform for natural look

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(
			randf_range(0.3, 0.45),
			randf_range(0.3, 0.4),
			randf_range(0.3, 0.38),
		)
		mat.roughness = 0.85
		rock.material_override = mat
		add_child(rock)

func _create_plants() -> void:
	var plant_positions := [
		Vector3(-3.0, -1.5, -0.8),
		Vector3(-2.7, -1.5, -0.6),
		Vector3(2.8, -1.5, -0.5),
		Vector3(2.5, -1.5, -0.7),
		Vector3(-0.5, -1.5, -1.0),
	]

	for pos in plant_positions:
		_add_plant_strand(pos, randf_range(1.0, 2.0))

func _add_plant_strand(base_pos: Vector3, height: float) -> void:
	# Each plant is a few stretched boxes swaying
	for i in range(3):
		var strand := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.04, height * randf_range(0.6, 1.0), 0.02)
		strand.mesh = mesh
		strand.position = base_pos + Vector3(randf_range(-0.1, 0.1), height * 0.4, randf_range(-0.05, 0.05))
		strand.rotation.z = randf_range(-0.2, 0.2)

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(
			randf_range(0.05, 0.15),
			randf_range(0.35, 0.55),
			randf_range(0.05, 0.15),
		)
		mat.roughness = 0.7
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.85
		strand.material_override = mat
		add_child(strand)

func _create_coral() -> void:
	var coral_positions := [
		Vector3(0.0, -1.5, -0.5),
		Vector3(0.3, -1.5, -0.6),
		Vector3(-0.2, -1.5, -0.4),
	]

	for pos in coral_positions:
		var coral := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = randf_range(0.12, 0.25)
		mesh.height = randf_range(0.2, 0.45)
		coral.mesh = mesh
		coral.position = pos + Vector3(0, mesh.height * 0.5, 0)

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(
			randf_range(0.8, 1.0),
			randf_range(0.1, 0.4),
			randf_range(0.3, 0.6),
		)
		mat.roughness = 0.6
		mat.emission_enabled = true
		mat.emission = mat.albedo_color * 0.2
		mat.emission_energy_multiplier = 0.3
		coral.material_override = mat
		add_child(coral)
