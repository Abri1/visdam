extends Node3D

## Hologram ghost for drag-and-place item preview.
## Instantiate a copy of the item's 3D model, attach this script,
## and call follow_mouse() each frame from the editor.

@export var ghost_color: Color = Color(0.1, 0.55, 1.0, 1.0)

var _material: ShaderMaterial = null
var is_valid_placement: bool = true

func _ready() -> void:
	var shader = load("res://assets/shaders/hologram.gdshader")
	if shader:
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.set_shader_parameter("rim_color", ghost_color)
		_apply_material(self)

func _apply_material(node: Node) -> void:
	if node is MeshInstance3D:
		node.material_override = _material
	for child in node.get_children():
		_apply_material(child)

func set_valid(valid: bool) -> void:
	is_valid_placement = valid
	if _material:
		var col = ghost_color if valid else Color(1.0, 0.2, 0.1, 1.0)
		_material.set_shader_parameter("rim_color", col)
