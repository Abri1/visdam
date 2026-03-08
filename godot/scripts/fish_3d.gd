extends CharacterBody3D
class_name Fish3D

## 3D Fish — handles swimming AI, interactions, and idle behavior in 3D space.

@export var fish_type: String = "clownfish"
@export var fish_name: String = "Nemo"
@export var swim_speed: float = 1.5
@export var turn_speed: float = 2.0

# Swimming state
enum State { SWIMMING, FLEEING, EATING, FOLLOWING_CURSOR }
var state: State = State.SWIMMING

# Movement
var swim_direction: Vector3 = Vector3.RIGHT
var target_position: Vector3 = Vector3.ZERO
var time_to_next_decision: float = 0.0
var curiosity: float = 0.5

# Tank boundaries (local space)
var tank_min: Vector3 = Vector3(-4.0, -1.5, -1.5)
var tank_max: Vector3 = Vector3(4.0, 1.5, 1.5)

# Interaction
var is_being_dragged: bool = false
var hunger: float = 100.0
var happiness: float = 100.0

# Smooth rotation
var target_rotation_y: float = 0.0
var body_tilt: float = 0.0

# Per-type profiles
var fish_profiles: Dictionary = {
	"clownfish": {"speed": 1.2, "turn": 2.5, "curious": 0.7, "size": 0.4},
	"blue_tang": {"speed": 2.0, "turn": 1.8, "curious": 0.4, "size": 0.5},
	"goldfish": {"speed": 1.0, "turn": 3.0, "curious": 0.6, "size": 0.45},
}

func _ready() -> void:
	_apply_fish_profile()
	_pick_new_target()
	# Randomize starting position within tank
	position = Vector3(
		randf_range(tank_min.x, tank_max.x),
		randf_range(tank_min.y, tank_max.y),
		randf_range(tank_min.z, tank_max.z),
	)

func _apply_fish_profile() -> void:
	if fish_profiles.has(fish_type):
		var profile: Dictionary = fish_profiles[fish_type]
		swim_speed = profile["speed"]
		turn_speed = profile["turn"]
		curiosity = profile["curious"]
		scale = Vector3.ONE * profile["size"]

func _physics_process(delta: float) -> void:
	if is_being_dragged:
		return

	match state:
		State.SWIMMING:
			_swim_idle(delta)
		State.FLEEING:
			_flee(delta)
		State.EATING:
			_eat(delta)
		State.FOLLOWING_CURSOR:
			_follow_cursor(delta)

	# Smooth rotation to face movement direction
	_update_rotation(delta)

	# Keep fish inside tank bounds
	_clamp_to_tank()

	# Slow hunger drain
	hunger = max(0.0, hunger - delta * 0.5)

	move_and_slide()

func _swim_idle(delta: float) -> void:
	time_to_next_decision -= delta

	if time_to_next_decision <= 0.0 or position.distance_to(target_position) < 0.3:
		_pick_new_target()

	# Smoothly steer toward target
	var desired_direction := (target_position - position).normalized()
	swim_direction = swim_direction.lerp(desired_direction, turn_speed * delta)
	swim_direction = swim_direction.normalized()
	velocity = swim_direction * swim_speed

	# Add subtle bobbing
	velocity.y += sin(Time.get_ticks_msec() * 0.002 + position.x) * 0.15

func _flee(delta: float) -> void:
	velocity = swim_direction * swim_speed * 2.5
	time_to_next_decision -= delta
	if time_to_next_decision <= 0.0:
		state = State.SWIMMING
		_pick_new_target()

func _eat(delta: float) -> void:
	if position.distance_to(target_position) < 0.3:
		hunger = min(100.0, hunger + 30.0)
		happiness = min(100.0, happiness + 10.0)
		state = State.SWIMMING
		_pick_new_target()
	else:
		var dir := (target_position - position).normalized()
		velocity = dir * swim_speed * 1.5

func _follow_cursor(_delta: float) -> void:
	# Follow at current depth, moving toward target
	var dir := (target_position - position).normalized()
	velocity = dir * swim_speed * 0.8
	time_to_next_decision -= _delta
	if time_to_next_decision <= 0.0:
		state = State.SWIMMING
		_pick_new_target()

func _update_rotation(delta: float) -> void:
	if velocity.length() < 0.01:
		return

	# Face the direction of movement
	var flat_vel := Vector3(velocity.x, 0, velocity.z)
	if flat_vel.length() > 0.01:
		var target_basis := Basis.looking_at(flat_vel.normalized(), Vector3.UP)
		basis = basis.slerp(target_basis, turn_speed * delta)

	# Tilt slightly when turning/swimming up or down
	body_tilt = lerp(body_tilt, velocity.y * 0.3, delta * 2.0)
	rotation.z = body_tilt

	# Subtle tail waggle via slight roll oscillation
	rotation.z += sin(Time.get_ticks_msec() * 0.008) * 0.05

func _pick_new_target() -> void:
	target_position = Vector3(
		randf_range(tank_min.x, tank_max.x),
		randf_range(tank_min.y, tank_max.y),
		randf_range(tank_min.z, tank_max.z),
	)
	time_to_next_decision = randf_range(3.0, 8.0)

func _clamp_to_tank() -> void:
	position.x = clamp(position.x, tank_min.x, tank_max.x)
	position.y = clamp(position.y, tank_min.y, tank_max.y)
	position.z = clamp(position.z, tank_min.z, tank_max.z)

func feed(food_position: Vector3) -> void:
	target_position = food_position
	state = State.EATING

func scare(scare_position: Vector3) -> void:
	swim_direction = (position - scare_position).normalized()
	state = State.FLEEING
	time_to_next_decision = randf_range(1.0, 2.0)
