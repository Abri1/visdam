extends Node

## Shared 3D thumbnail and item card system — glass-edged cards with hover reactions.

# Fish model filename lookup
const FISH_MODELS := {
	"clownfish": "clownfish", "blue_tang": "fish_blue", "goldfish": "goldfish",
	"blowfish": "blowfish", "anglerfish": "anglerfish", "puffer": "puffer",
	"trout": "trout", "dory": "dory",
}

# Thumbnail cache
var _thumb_cache: Dictionary = {}
var _thumb_viewports: Array[SubViewport] = []

# Detail preview viewport
var _detail_vp: SubViewport = null
var _detail_pivot: Node3D = null
var _detail_model: Node = null

# ═══════════════════════════════════════════
#  THUMBNAIL SYSTEM
# ═══════════════════════════════════════════

func get_fish_thumb(fish_type: String) -> Texture2D:
	var key = "fish_" + fish_type
	if _thumb_cache.has(key):
		return _thumb_cache[key]
	var model_name = FISH_MODELS.get(fish_type, "clownfish")
	var path = "res://assets/models/fish/" + model_name + ".glb"
	return _create_thumb(key, path)

func get_deco_thumb(dec_id: String) -> Texture2D:
	var key = "deco_" + dec_id
	if _thumb_cache.has(key):
		return _thumb_cache[key]
	var cat = TankConfig.DECORATION_CATALOG.get(dec_id, {})
	var path: String = cat.get("model", "")
	if path == "":
		return null
	# Skip thumbnail for large FBX packs — use color swatch instead
	if cat.has("mesh_node"):
		return null
	return _create_thumb(key, path)

func _create_thumb(cache_key: String, model_path: String) -> Texture2D:
	var scene = load(model_path)
	if scene == null:
		return null

	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(80, 80)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X

	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.05, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.45, 0.6)
	env.ambient_light_energy = 0.45
	var we = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var cam = Camera3D.new()
	cam.transform.origin = Vector3(0, 0.05, 1.8)
	cam.fov = 35
	vp.add_child(cam)

	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 30, 0)
	light.light_energy = 0.85
	vp.add_child(light)

	var fill = OmniLight3D.new()
	fill.transform.origin = Vector3(-1, 0.5, 1.5)
	fill.light_energy = 0.3
	fill.omni_range = 5.0
	vp.add_child(fill)

	add_child(vp)
	_thumb_viewports.append(vp)

	var pivot = Node3D.new()
	vp.add_child(pivot)
	var model = scene.instantiate()
	pivot.add_child(model)

	var aabb = _get_model_aabb(model)
	var max_dim = max(aabb.size.x, max(aabb.size.y, aabb.size.z))
	if max_dim > 0.001:
		var s = 1.0 / max_dim
		model.scale = Vector3(s, s, s)
		model.position = -aabb.get_center() * s

	pivot.rotation_degrees.y = -90.0
	pivot.rotation_degrees.x = -10.0

	var tex = vp.get_texture()
	_thumb_cache[cache_key] = tex
	return tex

# ═══════════════════════════════════════════
#  DETAIL PREVIEW
# ═══════════════════════════════════════════

func get_detail_viewport() -> SubViewport:
	if _detail_vp != null and is_instance_valid(_detail_vp):
		return _detail_vp

	_detail_vp = SubViewport.new()
	_detail_vp.own_world_3d = true
	_detail_vp.size = Vector2i(300, 300)
	_detail_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_detail_vp.transparent_bg = true
	_detail_vp.msaa_3d = Viewport.MSAA_4X

	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.04, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.45, 0.6)
	env.ambient_light_energy = 0.5
	var we = WorldEnvironment.new()
	we.environment = env
	_detail_vp.add_child(we)

	var cam = Camera3D.new()
	cam.transform.origin = Vector3(0, 0.05, 1.6)
	cam.fov = 40
	_detail_vp.add_child(cam)

	var key_light = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-40, 30, 0)
	key_light.light_energy = 1.0
	_detail_vp.add_child(key_light)

	var fill_light = OmniLight3D.new()
	fill_light.transform.origin = Vector3(-1.5, 0.5, 1.5)
	fill_light.light_energy = 0.4
	fill_light.omni_range = 6.0
	_detail_vp.add_child(fill_light)

	var rim_light = OmniLight3D.new()
	rim_light.transform.origin = Vector3(1.0, 0.3, -1.0)
	rim_light.light_energy = 0.2
	rim_light.omni_range = 5.0
	_detail_vp.add_child(rim_light)

	_detail_pivot = Node3D.new()
	_detail_vp.add_child(_detail_pivot)

	add_child(_detail_vp)
	return _detail_vp

func show_detail_model(model_path: String) -> Texture2D:
	var vp = get_detail_viewport()

	if _detail_model and is_instance_valid(_detail_model):
		_detail_model.queue_free()
		_detail_model = null

	var scene = load(model_path)
	if scene == null:
		return vp.get_texture()

	_detail_model = scene.instantiate()
	_detail_pivot.add_child(_detail_model)

	var aabb = _get_model_aabb(_detail_model)
	var max_dim = max(aabb.size.x, max(aabb.size.y, aabb.size.z))
	if max_dim > 0.001:
		var s = 1.0 / max_dim
		_detail_model.scale = Vector3(s, s, s)
		_detail_model.position = -aabb.get_center() * s

	_detail_pivot.rotation_degrees = Vector3(-10.0, -90.0, 0.0)
	return vp.get_texture()

func get_fish_model_path(fish_type: String) -> String:
	var model_name = FISH_MODELS.get(fish_type, "clownfish")
	return "res://assets/models/fish/" + model_name + ".glb"

func get_deco_model_path(dec_id: String) -> String:
	var cat = TankConfig.DECORATION_CATALOG.get(dec_id, {})
	return cat.get("model", "")

# ═══════════════════════════════════════════
#  ITEM CARD — Glass-edged with hover reaction
# ═══════════════════════════════════════════

func make_item_card(item_id: String, data: Dictionary, category: String, is_owned: bool, is_selected: bool, on_click: Callable) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(155, 170)

	# Glass panel style
	var normal_style: StyleBoxFlat
	if is_selected:
		normal_style = UITheme.make_glass_panel(UITheme.BG_ACTIVE, 12)
		normal_style.border_color = UITheme.BORDER_ACTIVE
		normal_style.border_width_top = 2
		normal_style.shadow_color = Color(0.2, 0.4, 0.7, 0.25)
		normal_style.shadow_size = 10
	else:
		normal_style = UITheme.make_glass_panel(UITheme.BG_ELEVATED, 12)
		if is_owned:
			normal_style.border_color = UITheme.BORDER_SUCCESS

	normal_style.content_margin_left = 10.0
	normal_style.content_margin_right = 10.0
	normal_style.content_margin_top = 10.0
	normal_style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", normal_style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	# Thumbnail area
	var thumb_frame = PanelContainer.new()
	thumb_frame.custom_minimum_size = Vector2(0, 88)
	var tstyle = StyleBoxFlat.new()
	tstyle.bg_color = Color(0.02, 0.035, 0.065)
	tstyle.set_corner_radius_all(8)
	tstyle.border_color = Color(0.1, 0.18, 0.28, 0.15)
	tstyle.border_width_top = 1
	thumb_frame.add_theme_stylebox_override("panel", tstyle)
	vbox.add_child(thumb_frame)

	var tex: Texture2D = null
	if category == "fish":
		tex = get_fish_thumb(item_id)
	else:
		tex = get_deco_thumb(item_id)

	if tex:
		var img = TextureRect.new()
		img.texture = tex
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		img.custom_minimum_size = Vector2(0, 80)
		thumb_frame.add_child(img)
	else:
		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(0, 80)
		dot.color = data.get("color", Color(0.15, 0.15, 0.15))
		thumb_frame.add_child(dot)

	# Name
	var name_lbl = UITheme.make_label(data.get("name", "?"), 12, UITheme.TEXT_PRIMARY)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	# Price / Owned badge
	if is_owned:
		var owned_lbl = UITheme.make_label("Owned", 10, UITheme.TEXT_SUCCESS)
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(owned_lbl)
	else:
		var price_lbl = UITheme.make_label(str(data.get("price", 0)) + " coins", 10, UITheme.TEXT_GOLD)
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(price_lbl)

	# Click handler
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			on_click.call()
	)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Hover reaction — glass glow effect
	var hover_style = normal_style.duplicate()
	hover_style.bg_color = UITheme.BG_HOVER
	hover_style.border_color = UITheme.GLASS_EDGE_HOVER
	hover_style.border_width_top = 2
	hover_style.shadow_color = Color(0.15, 0.35, 0.55, 0.2)
	hover_style.shadow_size = 8
	hover_style.shadow_offset = Vector2(0, 3)

	card.mouse_entered.connect(func():
		if not is_selected:
			card.add_theme_stylebox_override("panel", hover_style)
	)
	card.mouse_exited.connect(func():
		if not is_selected:
			card.add_theme_stylebox_override("panel", normal_style)
	)

	return card

# ═══════════════════════════════════════════
#  AABB UTILITIES
# ═══════════════════════════════════════════

func _get_model_aabb(node: Node) -> AABB:
	var result = AABB()
	var found = false
	for child in _get_all_children(node):
		if child is MeshInstance3D and child.mesh:
			var mesh_aabb = child.mesh.get_aabb()
			var xform = Transform3D.IDENTITY
			var current: Node = child
			while current != null and current != node:
				if current is Node3D:
					xform = current.transform * xform
				current = current.get_parent()
			var transformed = _transform_aabb(xform, mesh_aabb)
			if not found:
				result = transformed
				found = true
			else:
				result = result.merge(transformed)
	if not found:
		result = AABB(Vector3(-0.5, -0.5, -0.5), Vector3(1, 1, 1))
	return result

func _transform_aabb(xform: Transform3D, aabb: AABB) -> AABB:
	var min_pt = aabb.position
	var max_pt = aabb.position + aabb.size
	var corners := [
		Vector3(min_pt.x, min_pt.y, min_pt.z),
		Vector3(max_pt.x, min_pt.y, min_pt.z),
		Vector3(min_pt.x, max_pt.y, min_pt.z),
		Vector3(max_pt.x, max_pt.y, min_pt.z),
		Vector3(min_pt.x, min_pt.y, max_pt.z),
		Vector3(max_pt.x, min_pt.y, max_pt.z),
		Vector3(min_pt.x, max_pt.y, max_pt.z),
		Vector3(max_pt.x, max_pt.y, max_pt.z),
	]
	var first = xform * corners[0]
	var result = AABB(first, Vector3.ZERO)
	for i in range(1, 8):
		result = result.expand(xform * corners[i])
	return result

func _get_all_children(node: Node) -> Array:
	var result: Array = [node]
	for child in node.get_children():
		result.append_array(_get_all_children(child))
	return result
