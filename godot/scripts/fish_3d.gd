extends Node3D
class_name Fish3D

## 3D Fish — handles swimming AI, interactions, and idle behavior in 3D space.

@export var fish_type: String = "clownfish"
@export var fish_name: String = "Nemo"
@export var swim_speed: float = 1.5
@export var turn_speed: float = 2.0

# Swimming state
enum State { IDLE, CRUISING, DARTING, FLEEING, EATING, SCHOOLING }
var state: int = State.CRUISING

# Movement
var swim_direction := Vector3.RIGHT
var target_position := Vector3.ZERO
var time_in_state: float = 0.0
var state_duration: float = 3.0

# Tank boundaries — Z capped so fish stay behind the glass (camera at Z=5.5)
var tank_min := Vector3(-4.0, -1.5, -2.5)
var tank_max := Vector3(4.0, 1.5, 0.5)

# Personality (set from profile)
var curiosity: float = 0.5
var energy: float = 0.5        # how active vs lazy
var preferred_depth: float = 0.0  # Y preference (-1 bottom, 0 mid, 1 top)

# Interaction
var is_being_dragged: bool = false
var hunger: float = 100.0
var happiness: float = 100.0
var food_target: Node = null

# Speed modulation — fish speed up and slow down naturally
var current_speed: float = 0.0
var target_speed: float = 0.0

# Smooth rotation
var body_tilt: float = 0.0

# Wander noise — gives organic, non-linear paths
var wander_angle: float = 0.0
var wander_timer: float = 0.0

# Schooling
var is_schooling_type: bool = false
var school_check_timer: float = 0.0
const SCHOOL_CHECK_INTERVAL: float = 0.5  # check for school mates every 0.5s
const SCHOOL_RADIUS: float = 3.0          # how far to look for school mates
const SCHOOL_MIN_FISH: int = 2            # need at least this many to school
const SEPARATION_DIST: float = 0.8        # keep this much distance from each other
const SEPARATION_WEIGHT: float = 1.8
const ALIGNMENT_WEIGHT: float = 1.0
const COHESION_WEIGHT: float = 0.7
var school_mates: Array = []               # cached nearby same-type fish

# Per-type profiles — model is the GLB filename in assets/models/fish/
var fish_profiles := {
	"clownfish": {"speed": 1.2, "turn": 2.5, "curious": 0.7, "energy": 0.6, "depth": 0.0, "model": "clownfish", "schools": false},
	"blue_tang": {"speed": 2.0, "turn": 1.8, "curious": 0.4, "energy": 0.8, "depth": 0.2, "model": "fish_blue", "schools": true},
	"goldfish": {"speed": 1.0, "turn": 3.0, "curious": 0.6, "energy": 0.4, "depth": -0.2, "model": "goldfish", "schools": false},
	"blowfish": {"speed": 0.8, "turn": 2.0, "curious": 0.5, "energy": 0.3, "depth": -0.3, "model": "blowfish", "schools": false},
	"anglerfish": {"speed": 0.7, "turn": 1.5, "curious": 0.3, "energy": 0.2, "depth": -0.6, "model": "anglerfish", "schools": false},
	"puffer": {"speed": 0.9, "turn": 2.2, "curious": 0.8, "energy": 0.5, "depth": 0.1, "model": "puffer", "schools": false},
	"trout": {"speed": 2.2, "turn": 1.6, "curious": 0.35, "energy": 0.9, "depth": 0.3, "model": "trout", "schools": true},
	"dory": {"speed": 1.6, "turn": 2.0, "curious": 0.6, "energy": 0.7, "depth": 0.1, "model": "dory", "schools": true},
	"angelfish": {"speed": 1.0, "turn": 2.8, "curious": 0.7, "energy": 0.5, "depth": 0.0, "model": "angelfish", "schools": false},
	"seahorse": {"speed": 0.5, "turn": 1.5, "curious": 0.6, "energy": 0.2, "depth": -0.1, "model": "seahorse", "schools": false},
}

# Desired fish body length in world units
const TARGET_FISH_SIZE: float = 0.6

var model_node: Node3D = null
var facing_angle: float = 0.0
var has_skeletal_anim: bool = false

func _ready() -> void:
	_load_model()
	_apply_fish_profile()
	_pick_new_target()
	position = Vector3(
		randf_range(tank_min.x, tank_max.x),
		randf_range(tank_min.y, tank_max.y),
		randf_range(tank_min.z, tank_max.z)
	)
	# Ensure root has no rotation — all visual rotation goes on model_node
	rotation = Vector3.ZERO

func _load_model() -> void:
	# Remove old primitive mesh nodes if present
	for child_name in ["Body", "Tail", "DorsalFin", "PectoralFin", "EyeWhite", "Eye"]:
		var child = get_node_or_null(child_name)
		if child:
			child.queue_free()

	# Determine which GLB to load
	var model_name = "clownfish"
	if fish_profiles.has(fish_type):
		model_name = fish_profiles[fish_type]["model"]

	var model_path = "res://assets/models/fish/" + model_name + ".glb"
	var scene = load(model_path)
	if scene:
		model_node = scene.instantiate()
		model_node.name = "Model"
		add_child(model_node)
		# Auto-normalize after one frame so the visual bounds are ready
		call_deferred("_normalize_model_size")
	else:
		# Fallback: create a simple capsule if model not found
		var body = MeshInstance3D.new()
		body.name = "Model"
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.2
		capsule.height = 0.8
		body.mesh = capsule
		body.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO)
		add_child(body)
		model_node = body

func _normalize_model_size() -> void:
	# Gather all mesh AABBs using global transforms relative to model_node
	var min_pt := Vector3(999, 999, 999)
	var max_pt := Vector3(-999, -999, -999)
	var found := false

	for child in _get_all_children(model_node):
		if child is VisualInstance3D:
			var child_aabb = child.get_aabb()
			if child_aabb.size.length() < 0.001:
				continue
			# Get all 8 corners of the AABB in model_node local space
			var rel_xform = model_node.global_transform.affine_inverse() * child.global_transform
			for ix in [0.0, 1.0]:
				for iy in [0.0, 1.0]:
					for iz in [0.0, 1.0]:
						var local_pt = child_aabb.position + child_aabb.size * Vector3(ix, iy, iz)
						var model_pt = rel_xform * local_pt
						min_pt = Vector3(min(min_pt.x, model_pt.x), min(min_pt.y, model_pt.y), min(min_pt.z, model_pt.z))
						max_pt = Vector3(max(max_pt.x, model_pt.x), max(max_pt.y, model_pt.y), max(max_pt.z, model_pt.z))
						found = true

	if not found:
		return

	var model_size = max_pt - min_pt
	var model_length = max(model_size.x, max(model_size.y, model_size.z))
	if model_length < 0.001:
		return

	var s = TARGET_FISH_SIZE / model_length
	model_node.scale = Vector3(s, s, s)
	print("[Fish] ", fish_type, " bounds=", snapped(model_size, Vector3(0.01, 0.01, 0.01)), " scale=", snapped(s, 0.001))
	_play_skeletal_animation()
	_apply_swim_shader()

func _play_skeletal_animation() -> void:
	## Find and play any embedded skeletal animation from the GLB.
	if model_node == null:
		return
	for child in _get_all_children(model_node):
		if child is AnimationPlayer:
			var anim_player: AnimationPlayer = child
			var anim_list = anim_player.get_animation_list()
			if anim_list.size() > 0:
				# Prefer "swim" or "sway", fall back to first animation
				var anim_name = anim_list[0]
				for name in anim_list:
					if name.to_lower().find("swim") >= 0 or name.to_lower().find("sway") >= 0:
						anim_name = name
						break
				anim_player.play(anim_name)
				anim_player.speed_scale = randf_range(0.8, 1.2)
				has_skeletal_anim = true
				print("[Fish] ", fish_type, " playing skeletal animation: ", anim_name)
			return

func _get_all_children(node: Node) -> Array:
	var result: Array = []
	result.append(node)
	for child in node.get_children():
		result.append_array(_get_all_children(child))
	return result

func _apply_swim_shader() -> void:
	var shader = load("res://assets/shaders/fish_swim.gdshader")
	if shader == null:
		return

	# Per-fish variation so they're not synchronized
	var speed_var = randf_range(2.5, 4.0)
	var fin_speed_var = randf_range(6.0, 10.0)
	var breathe_var = randf_range(0.8, 1.6)

	# Fish-type specific shimmer tints
	var shimmer_tints := {
		"clownfish": Color(1.0, 0.6, 0.2),
		"blue_tang": Color(0.2, 0.4, 1.0),
		"goldfish": Color(1.0, 0.8, 0.3),
		"dory": Color(0.15, 0.35, 0.95),
		"puffer": Color(0.5, 0.8, 0.3),
		"blowfish": Color(0.8, 0.7, 0.3),
		"trout": Color(0.4, 0.7, 0.5),
		"anglerfish": Color(0.4, 0.2, 0.5),
	}
	var shimmer_color: Color = shimmer_tints.get(fish_type, Color(0.3, 0.5, 0.9))

	for child in _get_all_children(model_node):
		if child is MeshInstance3D:
			var mesh_inst: MeshInstance3D = child
			if mesh_inst.mesh == null:
				continue

			# Compute mesh AABB for normalization (in local mesh space, pre-scale)
			var aabb = mesh_inst.mesh.get_aabb()
			var mesh_z_min = aabb.position.z
			var mesh_z_max = aabb.position.z + aabb.size.z
			var mesh_x_max = max(abs(aabb.position.x), abs(aabb.position.x + aabb.size.x))

			# Check every surface — each may have its own material/color
			for surf_idx in mesh_inst.mesh.get_surface_count():
				# Find the original material from all possible sources
				var orig_mat: Material = null
				if mesh_inst.material_override:
					orig_mat = mesh_inst.material_override
				elif mesh_inst.get_surface_override_material(surf_idx):
					orig_mat = mesh_inst.get_surface_override_material(surf_idx)
				elif mesh_inst.mesh.surface_get_material(surf_idx):
					orig_mat = mesh_inst.mesh.surface_get_material(surf_idx)

				var swim_mat = ShaderMaterial.new()
				swim_mat.shader = shader

				# Mesh extents for normalization
				swim_mat.set_shader_parameter("mesh_z_min", mesh_z_min)
				swim_mat.set_shader_parameter("mesh_z_max", mesh_z_max)
				swim_mat.set_shader_parameter("mesh_x_max", mesh_x_max)

				# Reduce shader displacement if skeletal animation handles body movement
				var shader_scale = 0.15 if has_skeletal_anim else 1.0

				# Body undulation
				swim_mat.set_shader_parameter("swim_speed", speed_var)
				swim_mat.set_shader_parameter("swim_intensity", 0.07 * shader_scale)
				swim_mat.set_shader_parameter("wave_length", 2.0)
				swim_mat.set_shader_parameter("tail_bias", 1.5)

				# Fin flutter
				swim_mat.set_shader_parameter("fin_speed", fin_speed_var)
				swim_mat.set_shader_parameter("fin_intensity", 0.04 * shader_scale)
				swim_mat.set_shader_parameter("fin_threshold", 0.3)

				# Breathing
				swim_mat.set_shader_parameter("breathe_speed", breathe_var)
				swim_mat.set_shader_parameter("breathe_amount", 0.015)

				# Shimmer
				swim_mat.set_shader_parameter("shimmer_strength", 0.15)
				swim_mat.set_shader_parameter("shimmer_speed", randf_range(0.5, 1.2))
				swim_mat.set_shader_parameter("shimmer_tint", Vector3(shimmer_color.r, shimmer_color.g, shimmer_color.b))

				# Copy texture/color from original material
				var found_texture := false
				var mat_color := Color(1, 1, 1, 1)
				if orig_mat is StandardMaterial3D:
					var std_mat: StandardMaterial3D = orig_mat
					mat_color = std_mat.albedo_color
					if std_mat.albedo_texture:
						swim_mat.set_shader_parameter("albedo_tex", std_mat.albedo_texture)
						found_texture = true
				elif orig_mat is ORMMaterial3D:
					var orm_mat: ORMMaterial3D = orig_mat
					mat_color = orm_mat.albedo_color
					if orm_mat.albedo_texture:
						swim_mat.set_shader_parameter("albedo_tex", orm_mat.albedo_texture)
						found_texture = true

				swim_mat.set_shader_parameter("albedo_color", mat_color)
				swim_mat.set_shader_parameter("has_texture", found_texture)

				mesh_inst.set_surface_override_material(surf_idx, swim_mat)

func _apply_fish_profile() -> void:
	if fish_profiles.has(fish_type):
		var profile = fish_profiles[fish_type]
		swim_speed = profile["speed"]
		turn_speed = profile["turn"]
		curiosity = profile["curious"]
		energy = profile["energy"]
		preferred_depth = profile["depth"]
		is_schooling_type = profile.get("schools", false)
		# Randomize personality slightly so same-species fish differ
		swim_speed *= randf_range(0.85, 1.15)
		energy *= randf_range(0.8, 1.2)
		preferred_depth += randf_range(-0.15, 0.15)
		# Start with a random facing
		facing_angle = randf_range(-PI, PI)
		wander_angle = facing_angle

var velocity := Vector3.ZERO

func _process(delta: float) -> void:
	if is_being_dragged:
		return

	time_in_state += delta

	match state:
		State.IDLE:
			_do_idle(delta)
		State.CRUISING:
			_do_cruise(delta)
		State.DARTING:
			_do_dart(delta)
		State.FLEEING:
			_do_flee(delta)
		State.EATING:
			_do_eat(delta)
		State.SCHOOLING:
			_do_school(delta)

	# Smooth speed transitions — fish accelerate and decelerate
	current_speed = lerp(current_speed, target_speed, 3.0 * delta)
	velocity = swim_direction * current_speed

	# Subtle vertical bobbing — natural buoyancy
	velocity.y += sin(Time.get_ticks_msec() * 0.0015 + hash(fish_name) % 1000 * 0.001) * 0.08

	# Gentle drift toward preferred depth
	var depth_target = lerp(tank_min.y, tank_max.y, (preferred_depth + 1.0) * 0.5)
	velocity.y += (depth_target - position.y) * 0.15 * delta

	# Wall avoidance — steer away from tank edges smoothly
	_avoid_walls(delta)

	# Decoration avoidance — soft steering around objects
	_avoid_decorations(delta)

	# Fish-to-fish avoidance (non-schooling fish, or when not in SCHOOLING state)
	if state != State.SCHOOLING:
		_avoid_other_fish(delta)

	position += velocity * delta
	_clamp_to_tank()

	rotation = Vector3.ZERO
	_update_rotation(delta)

	hunger = max(0.0, hunger - delta * 0.3)

	# Schooling check — periodically look for nearby same-type fish
	if is_schooling_type and state != State.FLEEING and state != State.EATING:
		school_check_timer += delta
		if school_check_timer >= SCHOOL_CHECK_INTERVAL:
			school_check_timer = 0.0
			_update_school_mates()

	# State transitions
	if time_in_state >= state_duration and state != State.EATING and state != State.FLEEING:
		_pick_next_state()

func _do_idle(delta: float) -> void:
	# Hovering in place with tiny movements — like a real resting fish
	target_speed = swim_speed * 0.05
	wander_timer += delta
	# Very slow, subtle drift
	wander_angle += sin(Time.get_ticks_msec() * 0.001 + hash(fish_name) % 100) * 0.3 * delta
	swim_direction = Vector3(sin(wander_angle), 0, cos(wander_angle)).normalized()

func _do_cruise(delta: float) -> void:
	# Gentle cruising — slow, relaxed movement
	target_speed = swim_speed * randf_range(0.2, 0.4)
	wander_timer += delta

	# Organic path: slowly shift wander angle with noise
	var noise_val = sin(wander_timer * 0.5 + hash(fish_name) % 1000) * cos(wander_timer * 0.3 + position.x)
	wander_angle += noise_val * 0.8 * delta

	# Gently steer toward target position
	if position.distance_to(target_position) > 0.5:
		var to_target = (target_position - position).normalized()
		var target_angle = atan2(to_target.x, to_target.z)
		wander_angle = lerp_angle(wander_angle, target_angle, 0.3 * delta)

	swim_direction = Vector3(sin(wander_angle), 0, cos(wander_angle)).normalized()

	# Rare micro-bursts
	if randf() < 0.002 * energy:
		current_speed = swim_speed * randf_range(0.5, 0.8)

func _do_dart(delta: float) -> void:
	# Quick burst in one direction then slow down
	var progress = time_in_state / state_duration
	if progress < 0.2:
		# Initial burst
		target_speed = swim_speed * 2.5
	elif progress < 0.5:
		# Gliding
		target_speed = swim_speed * 1.0
	else:
		# Coasting to a stop
		target_speed = swim_speed * 0.2

	# Hold direction during dart (slight wobble only)
	wander_angle += sin(Time.get_ticks_msec() * 0.01) * 0.1 * delta
	swim_direction = Vector3(sin(wander_angle), 0, cos(wander_angle)).normalized()

func _do_flee(delta: float) -> void:
	# Short startle — rapid deceleration from the initial burst
	var progress = time_in_state / state_duration
	target_speed = swim_speed * lerp(2.5, 0.1, progress * progress)  # quadratic ease-out

	# Hold flee direction but let it wobble slightly (panicked movement)
	wander_angle += sin(Time.get_ticks_msec() * 0.02) * 0.4 * delta
	swim_direction = Vector3(sin(wander_angle), 0, cos(wander_angle)).normalized()

	if time_in_state >= state_duration:
		# Brief pause after scare, then resume normal behavior
		_change_state(State.IDLE, randf_range(0.5, 1.5))

func _do_eat(delta: float) -> void:
	if food_target == null or not is_instance_valid(food_target):
		food_target = null
		_change_state(State.CRUISING, randf_range(3.0, 6.0))
		return

	target_position = food_target.position
	var dist = position.distance_to(target_position)

	if dist < 0.5:
		# Eat!
		hunger = min(100.0, hunger + 30.0)
		happiness = min(100.0, happiness + 10.0)
		food_target.eat()
		AudioManager.play_eat()
		food_target = null
		# Happy wiggle — dart away briefly
		_change_state(State.DARTING, randf_range(0.5, 1.0))
	else:
		# Swim toward food — eagerly but not in a perfect line
		var dir = (target_position - position).normalized()
		var target_angle = atan2(dir.x, dir.z)
		wander_angle = lerp_angle(wander_angle, target_angle, 4.0 * delta)
		swim_direction = Vector3(sin(wander_angle), dir.y * 0.5, cos(wander_angle)).normalized()
		# Speed depends on hunger — hungrier = faster
		target_speed = swim_speed * lerp(0.8, 1.8, 1.0 - hunger / 100.0)

func _do_school(delta: float) -> void:
	# Boids-style schooling with organic noise
	if school_mates.is_empty():
		# Lost the school, go back to cruising
		_change_state(State.CRUISING, randf_range(3.0, 6.0))
		return

	var separation := Vector3.ZERO
	var alignment := Vector3.ZERO
	var cohesion := Vector3.ZERO
	var mate_count := 0

	for mate in school_mates:
		if not is_instance_valid(mate):
			continue
		mate_count += 1
		var to_mate = mate.position - position
		var dist = to_mate.length()

		# Separation — push away from fish that are too close
		if dist < SEPARATION_DIST and dist > 0.01:
			separation -= to_mate.normalized() * (SEPARATION_DIST - dist) / SEPARATION_DIST

		# Alignment — match the heading of nearby fish
		alignment += mate.swim_direction

		# Cohesion — steer toward the group center
		cohesion += mate.position

	if mate_count == 0:
		_change_state(State.CRUISING, randf_range(3.0, 6.0))
		return

	alignment /= float(mate_count)
	cohesion = (cohesion / float(mate_count)) - position  # direction to center

	# Combine forces
	var steer = Vector3.ZERO
	steer += separation.normalized() * SEPARATION_WEIGHT if separation.length() > 0.01 else Vector3.ZERO
	steer += alignment.normalized() * ALIGNMENT_WEIGHT if alignment.length() > 0.01 else Vector3.ZERO
	steer += cohesion.normalized() * COHESION_WEIGHT if cohesion.length() > 0.01 else Vector3.ZERO

	# Add organic noise so the school isn't robotic
	wander_timer += delta
	var noise = sin(wander_timer * 1.2 + hash(fish_name) % 500) * 0.6
	wander_angle += noise * delta

	# Blend the boids steering with the current wander angle
	if steer.length() > 0.01:
		var steer_flat = Vector3(steer.x, 0, steer.z)
		if steer_flat.length() > 0.01:
			var steer_angle = atan2(steer_flat.x, steer_flat.z)
			wander_angle = lerp_angle(wander_angle, steer_angle, 2.5 * delta)
		# Allow vertical influence from cohesion (schools undulate up and down)
		swim_direction = Vector3(sin(wander_angle), steer.y * 0.3, cos(wander_angle)).normalized()
	else:
		swim_direction = Vector3(sin(wander_angle), 0, cos(wander_angle)).normalized()

	# School speed — gentle, relaxed group movement
	target_speed = swim_speed * randf_range(0.25, 0.45)

	# Rare individual burst within the school
	if randf() < 0.001:
		current_speed = swim_speed * randf_range(0.5, 0.8)

func _update_school_mates() -> void:
	school_mates.clear()

	# Find siblings in the same fish container
	var container = get_parent()
	if container == null:
		return

	for sibling in container.get_children():
		if sibling == self:
			continue
		if not (sibling is Fish3D):
			continue
		if sibling.fish_type != fish_type:
			continue
		if position.distance_to(sibling.position) <= SCHOOL_RADIUS:
			school_mates.append(sibling)

	# If we found enough mates and we're cruising/idle, start schooling
	if school_mates.size() >= SCHOOL_MIN_FISH and state in [State.CRUISING, State.IDLE]:
		_change_state(State.SCHOOLING, randf_range(6.0, 15.0))
	# If schooling but lost mates, exit
	elif school_mates.size() < SCHOOL_MIN_FISH and state == State.SCHOOLING:
		_change_state(State.CRUISING, randf_range(3.0, 6.0))

func _avoid_walls(delta: float) -> void:
	# Steer away from tank walls when getting close
	var margin = 0.8
	var steer = Vector3.ZERO

	if position.x < tank_min.x + margin:
		steer.x += (tank_min.x + margin - position.x) * 2.0
	elif position.x > tank_max.x - margin:
		steer.x += (tank_max.x - margin - position.x) * 2.0

	if position.y < tank_min.y + margin * 0.5:
		steer.y += (tank_min.y + margin * 0.5 - position.y) * 2.0
	elif position.y > tank_max.y - margin * 0.5:
		steer.y += (tank_max.y - margin * 0.5 - position.y) * 2.0

	if position.z < tank_min.z + margin * 0.5:
		steer.z += (tank_min.z + margin * 0.5 - position.z) * 2.0
	elif position.z > tank_max.z - margin * 0.5:
		steer.z += (tank_max.z - margin * 0.5 - position.z) * 2.0

	if steer.length() > 0.01:
		velocity += steer * delta * 3.0
		# Also nudge wander angle away from wall
		if abs(steer.x) > 0.01 or abs(steer.z) > 0.01:
			var away = Vector3(steer.x, 0, steer.z).normalized()
			var away_angle = atan2(away.x, away.z)
			wander_angle = lerp_angle(wander_angle, away_angle, 2.0 * delta)

func _avoid_other_fish(delta: float) -> void:
	var container = get_parent()
	if container == null:
		return

	var personal_space := 0.6
	var steer := Vector3.ZERO

	for sibling in container.get_children():
		if sibling == self:
			continue
		if not (sibling is Fish3D):
			continue
		var to_me = position - sibling.position
		var dist = to_me.length()
		if dist < personal_space and dist > 0.01:
			steer += to_me.normalized() * (personal_space - dist) / personal_space

	if steer.length() > 0.01:
		velocity += steer * delta * 2.5

func _avoid_decorations(delta: float) -> void:
	# Find decorations in the scene and steer around them
	var container = get_parent()
	if container == null:
		return
	var aquarium = container.get_parent()
	if aquarium == null:
		return
	var tank_env = aquarium.get_node_or_null("TankEnvironment")
	if tank_env == null:
		return

	var avoidance_radius := 1.0  # how far away to start steering
	var steer := Vector3.ZERO

	for child in tank_env.get_children():
		if not child.has_method("start_drag"):
			continue  # not a decoration
		var to_dec = position - child.position
		# Only check X/Y distance (decorations sit on floor, fish swim above)
		var dist_xz = Vector2(to_dec.x, to_dec.z).length()
		if dist_xz < avoidance_radius and dist_xz > 0.01:
			# Only avoid if fish is near the decoration's Y level (near the floor)
			var y_diff = position.y - child.position.y
			if y_diff < 0.8:  # only steer if fish is close to floor level
				var push_strength = (avoidance_radius - dist_xz) / avoidance_radius
				steer.x += to_dec.x / dist_xz * push_strength * 2.0
				steer.z += to_dec.z / dist_xz * push_strength * 1.5
				# Nudge upward to swim over decorations
				steer.y += push_strength * 1.0

	if steer.length() > 0.01:
		velocity += steer * delta * 3.0
		# Also adjust wander angle to steer around
		if abs(steer.x) > 0.01 or abs(steer.z) > 0.01:
			var away = Vector3(steer.x, 0, steer.z).normalized()
			var away_angle = atan2(away.x, away.z)
			wander_angle = lerp_angle(wander_angle, away_angle, 1.5 * delta)

func _pick_next_state() -> void:
	# If schooling type with mates nearby, prefer returning to school
	if is_schooling_type and school_mates.size() >= SCHOOL_MIN_FISH:
		# High chance to rejoin the school
		if randf() < 0.7:
			_change_state(State.SCHOOLING, randf_range(6.0, 15.0))
			return

	# Weight states — fish spend most of their time idle or slowly cruising
	var roll = randf()
	if roll < 0.45:
		# Nearly half the time: hover in place
		_change_state(State.IDLE, randf_range(4.0, 12.0))
	elif roll < 0.48:
		# Rare dart
		wander_angle += randf_range(-1.5, 1.5)
		_change_state(State.DARTING, randf_range(0.5, 1.0))
	else:
		# Slow cruise
		_pick_new_target()
		_change_state(State.CRUISING, randf_range(6.0, 15.0))

func _change_state(new_state: int, duration: float) -> void:
	state = new_state
	time_in_state = 0.0
	state_duration = duration

func _update_rotation(delta: float) -> void:
	if model_node == null:
		return

	# Face the movement direction using Y rotation
	# Fish models typically face -Z, so atan2 maps velocity to that convention
	var flat_vel = Vector3(velocity.x, 0, velocity.z)
	if flat_vel.length() > 0.05:
		var target_angle = atan2(flat_vel.x, flat_vel.z)
		facing_angle = lerp_angle(facing_angle, target_angle, 3.0 * delta)

	model_node.rotation.y = facing_angle

	# Subtle tilt based on vertical movement
	body_tilt = lerp(body_tilt, -velocity.y * 0.15, delta * 2.0)
	model_node.rotation.x = body_tilt

	# Gentle idle sway
	model_node.rotation.z = sin(Time.get_ticks_msec() * 0.003 + position.x * 2.0) * 0.03

func _pick_new_target() -> void:
	target_position = Vector3(
		randf_range(tank_min.x, tank_max.x),
		randf_range(tank_min.y, tank_max.y),
		randf_range(tank_min.z, tank_max.z)
	)

func _clamp_to_tank() -> void:
	position.x = clamp(position.x, tank_min.x, tank_max.x)
	position.y = clamp(position.y, tank_min.y, tank_max.y)
	position.z = clamp(position.z, tank_min.z, tank_max.z)

func feed(food_node: Node) -> void:
	food_target = food_node
	target_position = food_node.position
	_change_state(State.EATING, 30.0)

func scare(scare_position: Vector3) -> void:
	# Flee mostly sideways (X/Y) — ignore Z so they don't dive into the back wall
	var away = position - scare_position
	away.z = 0.0  # keep flee direction lateral
	if away.length() < 0.01:
		away = Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), 0)
	away = away.normalized()

	# Add some random scatter so fish don't all flee identically
	away.x += randf_range(-0.3, 0.3)
	away.y += randf_range(-0.2, 0.2)
	away = away.normalized()

	swim_direction = away
	wander_angle = atan2(away.x, away.z)
	# Short burst flee — just a quick startle, not a cross-tank sprint
	current_speed = swim_speed * 3.0  # instant burst
	_change_state(State.FLEEING, randf_range(0.4, 0.8))
