extends Node3D
class_name Decoration3D

## A draggable decoration in the aquarium.

@export var decoration_type: String = "rock"
@export var decoration_id: String = ""
var is_being_dragged: bool = false
var drag_offset := Vector3.ZERO

# Floor level — decorations sit on the sand
var floor_y: float = -1.5
# Tank bounds for clamping
var tank_min := Vector3(-4.0, -1.8, -2.5)
var tank_max := Vector3(4.0, 1.5, 0.5)

func _ready() -> void:
	if decoration_id == "":
		decoration_id = decoration_type + "_" + str(randi())

func start_drag() -> void:
	is_being_dragged = true

func update_drag(world_pos: Vector3) -> void:
	if not is_being_dragged:
		return
	position.x = clamp(world_pos.x, tank_min.x, tank_max.x)
	position.y = clamp(world_pos.y, floor_y, floor_y + 1.0)

func nudge_depth(amount: float) -> void:
	position.z = clamp(position.z + amount, tank_min.z, tank_max.z)

func end_drag() -> void:
	is_being_dragged = false
	position.y = floor_y
	_save_position()

func _save_position() -> void:
	# Find the owning aquarium's tank_id and save to that tank's data
	var aquarium = _get_aquarium()
	if aquarium == null or aquarium.tank_id == "":
		return

	var tank_data = SaveManager.get_tank(aquarium.tank_id)
	if tank_data.is_empty():
		return

	var decorations: Array = tank_data.get("placed_decorations", [])
	var entry = {
		"id": decoration_id,
		"type": decoration_type,
		"x": position.x,
		"y": position.y,
		"z": position.z,
		"model": get_meta("model_path", ""),
		"scale": get_meta("model_scale", 0.5),
		"rot": get_meta("model_rot", 0.0),
	}
	var found = false
	for i in range(decorations.size()):
		if decorations[i]["id"] == decoration_id:
			decorations[i] = entry
			found = true
			break
	if not found:
		decorations.append(entry)
	tank_data["placed_decorations"] = decorations
	SaveManager.update_tank(aquarium.tank_id, tank_data)

func _get_aquarium() -> Node:
	# Walk up the tree to find the aquarium node
	var node = get_parent()
	while node != null:
		if node.has_method("save_current_tank"):
			return node
		node = node.get_parent()
	return GameManager.active_aquarium
