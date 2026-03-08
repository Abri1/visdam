extends CharacterBody2D
class_name Fish

## Base fish class — handles swimming AI, interactions, and idle behavior.

@export var fish_type: String = "clownfish"
@export var fish_name: String = "Nemo"
@export var swim_speed: float = 50.0
@export var turn_speed: float = 2.0
@export var wander_range: float = 200.0

# Swimming state
enum State { IDLE, SWIMMING, FLEEING, EATING, FOLLOWING_CURSOR }
var state: State = State.SWIMMING

# Movement
var swim_direction: Vector2 = Vector2.RIGHT
var target_position: Vector2 = Vector2.ZERO
var time_to_next_decision: float = 0.0
var tank_bounds: Rect2 = Rect2(100, 100, 1720, 880)

# Visual
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow

# Interaction
var is_being_dragged: bool = false
var hunger: float = 100.0
var happiness: float = 100.0

## Per-type swim characteristics
var fish_profiles: Dictionary = {
	"clownfish": {"speed": 45.0, "turn": 2.5, "curious": 0.7},
	"blue_tang": {"speed": 65.0, "turn": 1.8, "curious": 0.4},
	"goldfish": {"speed": 35.0, "turn": 3.0, "curious": 0.6},
}
var curiosity: float = 0.5  # Chance to follow cursor vs flee

func _ready() -> void:
	_apply_fish_profile()
	_pick_new_target()
	InputManager.left_clicked.connect(_on_screen_clicked)
	InputManager.tap_glass.connect(_on_glass_tapped)

func _apply_fish_profile() -> void:
	if fish_profiles.has(fish_type):
		var profile: Dictionary = fish_profiles[fish_type]
		swim_speed = profile["speed"]
		turn_speed = profile["turn"]
		curiosity = profile["curious"]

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

	# Flip sprite based on direction
	if sprite:
		sprite.flip_h = velocity.x < 0

	# Slow hunger drain
	hunger = max(0.0, hunger - delta * 0.5)

	move_and_slide()

func _swim_idle(delta: float) -> void:
	time_to_next_decision -= delta

	if time_to_next_decision <= 0.0 or position.distance_to(target_position) < 20.0:
		_pick_new_target()

	# Smoothly steer toward target
	var desired_direction := (target_position - position).normalized()
	swim_direction = swim_direction.lerp(desired_direction, turn_speed * delta)
	velocity = swim_direction * swim_speed

	# Add subtle vertical bobbing
	velocity.y += sin(Time.get_ticks_msec() * 0.002) * 10.0

func _flee(delta: float) -> void:
	# Swim away quickly, then return to idle after a moment
	velocity = swim_direction * swim_speed * 2.5
	time_to_next_decision -= delta
	if time_to_next_decision <= 0.0:
		state = State.SWIMMING
		_pick_new_target()

func _eat(delta: float) -> void:
	# Move toward food, eat it, gain hunger
	if position.distance_to(target_position) < 15.0:
		hunger = min(100.0, hunger + 30.0)
		happiness = min(100.0, happiness + 10.0)
		state = State.SWIMMING
		_pick_new_target()
	else:
		var dir := (target_position - position).normalized()
		velocity = dir * swim_speed * 1.5

func _follow_cursor(delta: float) -> void:
	var mouse_pos := get_viewport().get_mouse_position()
	var dir := (mouse_pos - position).normalized()
	velocity = dir * swim_speed * 0.8
	# Stop following after a while
	time_to_next_decision -= delta
	if time_to_next_decision <= 0.0:
		state = State.SWIMMING
		_pick_new_target()

func _pick_new_target() -> void:
	# Pick a random point within the tank bounds
	target_position = Vector2(
		randf_range(tank_bounds.position.x, tank_bounds.end.x),
		randf_range(tank_bounds.position.y, tank_bounds.end.y),
	)
	time_to_next_decision = randf_range(3.0, 8.0)

func feed(food_position: Vector2) -> void:
	target_position = food_position
	state = State.EATING

func scare(scare_position: Vector2) -> void:
	swim_direction = (position - scare_position).normalized()
	state = State.FLEEING
	time_to_next_decision = randf_range(1.0, 2.0)

func _on_screen_clicked(click_pos: Vector2) -> void:
	# If clicked near this fish, it reacts
	if position.distance_to(click_pos) < 80.0:
		# Curious fish follow, shy fish flee
		if randf() < curiosity:
			state = State.FOLLOWING_CURSOR
			time_to_next_decision = 3.0
		else:
			scare(click_pos)

func _on_glass_tapped(tap_pos: Vector2) -> void:
	scare(tap_pos)

func start_drag() -> void:
	is_being_dragged = true
	velocity = Vector2.ZERO
	InputManager.start_drag(self)
	InputManager.mouse_dragging.connect(_on_dragged)
	InputManager.mouse_drag_ended.connect(_on_drag_ended)

func _on_dragged(pos: Vector2) -> void:
	position = pos

func _on_drag_ended(pos: Vector2) -> void:
	is_being_dragged = false
	# Clamp back into tank
	position.x = clamp(pos.x, tank_bounds.position.x, tank_bounds.end.x)
	position.y = clamp(pos.y, tank_bounds.position.y, tank_bounds.end.y)
	InputManager.mouse_dragging.disconnect(_on_dragged)
	InputManager.mouse_drag_ended.disconnect(_on_drag_ended)
	state = State.SWIMMING
	_pick_new_target()
