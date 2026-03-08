extends Node

## Handles mouse input on the desktop wallpaper layer.

signal left_clicked(position: Vector2)
signal right_clicked(position: Vector2)
signal mouse_dragging(position: Vector2)
signal mouse_drag_ended(position: Vector2)
signal tap_glass(position: Vector2)

var is_dragging: bool = false
var drag_target: Node2D = null

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed:
			match mouse_event.button_index:
				MOUSE_BUTTON_LEFT:
					left_clicked.emit(mouse_event.position)
				MOUSE_BUTTON_RIGHT:
					right_clicked.emit(mouse_event.position)
		else:
			if is_dragging:
				is_dragging = false
				mouse_drag_ended.emit(mouse_event.position)
				drag_target = null

	elif event is InputEventMouseMotion and is_dragging:
		mouse_dragging.emit(event.position)

func start_drag(target: Node2D) -> void:
	is_dragging = true
	drag_target = target
