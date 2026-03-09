extends Node

## Handles mouse input on the desktop wallpaper layer.

signal left_clicked(position: Vector2)
signal right_clicked(position: Vector2)
signal left_held(position: Vector2)
signal left_released(position: Vector2)
signal mouse_moved(position: Vector2)
signal tap_glass(position: Vector2)
signal scroll_up()
signal scroll_down()

var is_left_held: bool = false
var left_hold_time: float = 0.0
var left_press_pos := Vector2.ZERO

# How long you need to hold before it becomes a drag (seconds)
const DRAG_THRESHOLD: float = 0.15
const DRAG_DISTANCE: float = 5.0

var is_dragging_decoration: bool = false

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				is_left_held = true
				left_hold_time = 0.0
				left_press_pos = mouse_event.position
			else:
				if is_dragging_decoration:
					left_released.emit(mouse_event.position)
					is_dragging_decoration = false
				elif left_hold_time < DRAG_THRESHOLD:
					# Short click — tap the glass
					left_clicked.emit(mouse_event.position)
				is_left_held = false
				left_hold_time = 0.0

		elif mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			if mouse_event.pressed:
				right_clicked.emit(mouse_event.position)

		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if mouse_event.pressed:
				scroll_up.emit()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mouse_event.pressed:
				scroll_down.emit()

	elif event is InputEventMouseMotion:
		if is_left_held:
			mouse_moved.emit(event.position)
			# Check if we've held long enough or moved far enough to start dragging
			if not is_dragging_decoration:
				if left_hold_time >= DRAG_THRESHOLD or left_press_pos.distance_to(event.position) > DRAG_DISTANCE:
					is_dragging_decoration = true
					left_held.emit(event.position)

func _process(delta: float) -> void:
	if is_left_held:
		left_hold_time += delta
