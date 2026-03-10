extends Control

## Gallery View — cyber-aquarium preset card grid.
## 4-column grid, live thumbnails, ghost EDIT/APPLY buttons, gold active border.

# ── Cyber palette (mirrors app_ui) ──
const CYBER_BLUE  := Color(0.2,   0.667, 1.0,  1.0)   # #33aaff
const CYBER_GOLD  := Color(1.0,   0.8,   0.0,  1.0)   # #ffcc00
const CARD_BG     := Color(0.04,  0.075, 0.12, 0.88)
const BORDER_IDLE := Color(0.14,  0.2,   0.28, 0.85)   # dark gray
const BORDER_HOVER:= Color(0.25,  0.45,  0.65, 0.9)

var grid: GridContainer = null
var _tank_viewports: Array = []

func _ready() -> void:
	_build_ui()

func on_page_enter(_ctx: Dictionary = {}) -> void:
	_build_ui()

func _exit_tree() -> void:
	_free_viewports()

func _free_viewports() -> void:
	for vp in _tank_viewports:
		if is_instance_valid(vp):
			vp.queue_free()
	_tank_viewports.clear()

# ═══════════════════════════════════════════
#  LAYOUT
# ═══════════════════════════════════════════

func _build_ui() -> void:
	_free_viewports()
	for child in get_children():
		child.queue_free()

	# Outer margin container
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   28)
	margin.add_theme_constant_override("margin_right",  28)
	margin.add_theme_constant_override("margin_top",    24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	# ── Header row (spacer + CREATE NEW TANK button) ──
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 0)
	vbox.add_child(header)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(_make_create_btn())

	# ── Scrollable grid ──
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode   = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(scroll)

	# Style the scrollbar to be minimal/dark
	var sb_style = StyleBoxFlat.new()
	sb_style.bg_color = Color(0.15, 0.25, 0.38, 0.6)
	sb_style.set_corner_radius_all(3)
	scroll.add_theme_stylebox_override("scroll", sb_style)
	var sg_style = StyleBoxFlat.new()
	sg_style.bg_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.5)
	sg_style.set_corner_radius_all(3)
	scroll.add_theme_stylebox_override("scroll_focus", sg_style)

	var inner = MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("margin_right", 6)
	scroll.add_child(inner)

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(grid)

	_populate_grid()

# ─────────────────────────────────────────
#  CREATE NEW TANK button — ghost pill
# ─────────────────────────────────────────
func _make_create_btn() -> Button:
	var btn = Button.new()
	btn.text = "CREATE NEW TANK"
	btn.custom_minimum_size = Vector2(190, 38)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 11)
	if UITheme.font_semibold:
		btn.add_theme_font_override("font", UITheme.font_semibold)
	btn.add_theme_color_override("font_color", CYBER_BLUE)

	var n = StyleBoxFlat.new()
	n.bg_color = Color(0, 0, 0, 0)
	n.border_color = CYBER_BLUE
	n.set_border_width_all(1)
	n.set_corner_radius_all(19)
	n.content_margin_left  = 18.0
	n.content_margin_right = 18.0
	btn.add_theme_stylebox_override("normal", n)

	var h = n.duplicate()
	h.bg_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.1)
	h.border_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 1.0)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", n)

	btn.pressed.connect(_show_new_tank_dialog)
	return btn

# ═══════════════════════════════════════════
#  GRID POPULATION
# ═══════════════════════════════════════════

func _populate_grid() -> void:
	var ids = SaveManager.get_all_tank_ids()
	var active_id = SaveManager.get_active_wallpaper_tank_id()

	if ids.is_empty():
		var hint = UITheme.make_label("No tanks yet — create your first one!", 13, UITheme.TEXT_MUTED)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(hint)
		return

	for tank_id in ids:
		grid.add_child(_make_tank_card(tank_id, tank_id == active_id))

# ═══════════════════════════════════════════
#  TANK CARD
# ═══════════════════════════════════════════

func _make_tank_card(tank_id: String, is_active: bool) -> Control:
	var data      = SaveManager.get_tank(tank_id)
	var tank_name : String = data.get("name", "Tank")
	var fish_count: int    = (data.get("fish", []) as Array).size()
	var deco_count: int    = (data.get("placed_decorations", []) as Array).size()

	# Outer card
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP

	var card_n = _card_style(is_active, false)
	var card_h = _card_style(false, true)
	card.add_theme_stylebox_override("panel", card_n)
	card.mouse_entered.connect(func():
		if not is_active:
			card.add_theme_stylebox_override("panel", card_h)
	)
	card.mouse_exited.connect(func():
		card.add_theme_stylebox_override("panel", card_n)
	)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	card.add_child(vbox)

	# ── Thumbnail ──
	vbox.add_child(_make_thumbnail(tank_id, data))

	# ── Info area ──
	var info_margin = MarginContainer.new()
	info_margin.add_theme_constant_override("margin_left",   12)
	info_margin.add_theme_constant_override("margin_right",  12)
	info_margin.add_theme_constant_override("margin_top",    10)
	info_margin.add_theme_constant_override("margin_bottom", 4)
	vbox.add_child(info_margin)

	var info_vbox = VBoxContainer.new()
	info_vbox.add_theme_constant_override("separation", 3)
	info_margin.add_child(info_vbox)

	var name_lbl = Label.new()
	name_lbl.text = tank_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	if UITheme.font_semibold:
		name_lbl.add_theme_font_override("font", UITheme.font_semibold)
	info_vbox.add_child(name_lbl)

	var stats_lbl = Label.new()
	stats_lbl.text = str(fish_count) + " fish  ·  " + str(deco_count) + " decor"
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 9)
	stats_lbl.add_theme_color_override("font_color", Color(0.38, 0.5, 0.62))
	if UITheme.font_regular:
		stats_lbl.add_theme_font_override("font", UITheme.font_regular)
	info_vbox.add_child(stats_lbl)

	# ── Button row ──
	var btn_margin = MarginContainer.new()
	btn_margin.add_theme_constant_override("margin_left",   12)
	btn_margin.add_theme_constant_override("margin_right",  12)
	btn_margin.add_theme_constant_override("margin_top",    8)
	btn_margin.add_theme_constant_override("margin_bottom", 12)
	vbox.add_child(btn_margin)

	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	btn_margin.add_child(btn_row)

	var edit_btn = _make_ghost_btn("EDIT",  Color(0.25, 0.45, 0.65, 0.7))
	edit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_btn.pressed.connect(_on_edit.bind(tank_id))
	btn_row.add_child(edit_btn)

	# APPLY button — filled style if this is the active tank
	var apply_btn: Button
	if is_active:
		apply_btn = _make_ghost_btn("APPLY", CYBER_GOLD)
		apply_btn.add_theme_color_override("font_color", CYBER_GOLD)
	else:
		apply_btn = _make_ghost_btn("APPLY", Color(0.65, 0.4, 0.15, 0.8))
	apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_btn.pressed.connect(_on_apply.bind(tank_id))
	btn_row.add_child(apply_btn)

	return card

func _card_style(is_active: bool, is_hover: bool) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.set_corner_radius_all(12)
	s.content_margin_left   = 0.0
	s.content_margin_right  = 0.0
	s.content_margin_top    = 0.0
	s.content_margin_bottom = 0.0
	s.set_border_width_all(1)

	if is_active:
		s.bg_color     = Color(0.06, 0.1, 0.16, 0.9)
		s.border_color = CYBER_GOLD
		s.shadow_color  = Color(CYBER_GOLD.r, CYBER_GOLD.g, CYBER_GOLD.b, 0.35)
		s.shadow_size   = 10
	elif is_hover:
		s.bg_color     = Color(0.06, 0.11, 0.18, 0.92)
		s.border_color = BORDER_HOVER
	else:
		s.bg_color     = CARD_BG
		s.border_color = BORDER_IDLE

	return s

func _make_thumbnail(tank_id: String, data: Dictionary) -> Control:
	var wrapper = Control.new()
	wrapper.custom_minimum_size = Vector2(0, 148)
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.clip_contents = true

	# Rounded-top clipping panel
	var clip = PanelContainer.new()
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cs = StyleBoxFlat.new()
	cs.bg_color = Color(0.02, 0.04, 0.07)
	cs.corner_radius_top_left    = 11
	cs.corner_radius_top_right   = 11
	cs.corner_radius_bottom_left = 0
	cs.corner_radius_bottom_right = 0
	cs.content_margin_left   = 0.0
	cs.content_margin_right  = 0.0
	cs.content_margin_top    = 0.0
	cs.content_margin_bottom = 0.0
	clip.add_theme_stylebox_override("panel", cs)
	wrapper.add_child(clip)

	var svc = SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(svc)

	var sv = SubViewport.new()
	sv.size = Vector2i(192, 108)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.handle_input_locally = false
	sv.gui_disable_input = true
	sv.own_world_3d = true
	svc.add_child(sv)
	_tank_viewports.append(sv)

	var scene = load("res://scenes/aquarium_3d.tscn")
	if scene:
		var aq = scene.instantiate()
		sv.add_child(aq)
		aq.load_tank(tank_id, data)
		var cam = aq.get_node_or_null("Camera3D")
		if cam and "parallax_enabled" in cam:
			cam.parallax_enabled = false

	return wrapper

func _make_ghost_btn(text: String, border: Color) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 28)
	btn.add_theme_font_size_override("font_size", 10)
	if UITheme.font_semibold:
		btn.add_theme_font_override("font", UITheme.font_semibold)
	btn.add_theme_color_override("font_color", Color(border.r, border.g, border.b, 0.9))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var n = StyleBoxFlat.new()
	n.bg_color = Color(0, 0, 0, 0)
	n.border_color = Color(border.r, border.g, border.b, 0.55)
	n.set_border_width_all(1)
	n.set_corner_radius_all(14)
	n.content_margin_left  = 6.0
	n.content_margin_right = 6.0
	btn.add_theme_stylebox_override("normal", n)

	var h = n.duplicate()
	h.bg_color = Color(border.r, border.g, border.b, 0.12)
	h.border_color = border
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", n)
	return btn

# ═══════════════════════════════════════════
#  CALLBACKS
# ═══════════════════════════════════════════

func _on_edit(tank_id: String) -> void:
	var app_ui = _get_app_ui()
	if app_ui and app_ui.has_method("open_tank_editor"):
		app_ui.open_tank_editor(tank_id)

func _on_apply(tank_id: String) -> void:
	SaveManager.set_active_wallpaper_tank(tank_id)
	var app_ui = _get_app_ui()
	if app_ui and app_ui.has_method("set_background_tank"):
		app_ui.bg_tank_id = ""
		app_ui.set_background_tank(tank_id)
	_build_ui()

func _get_app_ui() -> Node:
	var node = get_parent()
	while node != null:
		if node.has_method("set_background_tank"):
			return node
		node = node.get_parent()
	return null

# ═══════════════════════════════════════════
#  NEW TANK DIALOG
# ═══════════════════════════════════════════

func _show_new_tank_dialog() -> void:
	var overlay = ColorRect.new()
	overlay.color = Color(0.0, 0.02, 0.04, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().root.add_child(overlay)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var dialog = PanelContainer.new()
	dialog.custom_minimum_size = Vector2(420, 300)

	var dlg_s = StyleBoxFlat.new()
	dlg_s.bg_color = Color(0.04, 0.08, 0.13, 0.98)
	dlg_s.border_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.5)
	dlg_s.set_border_width_all(1)
	dlg_s.set_corner_radius_all(14)
	dlg_s.content_margin_left   = 28.0
	dlg_s.content_margin_right  = 28.0
	dlg_s.content_margin_top    = 24.0
	dlg_s.content_margin_bottom = 24.0
	dlg_s.shadow_color = Color(0, 0, 0, 0.5)
	dlg_s.shadow_size  = 20
	dialog.add_theme_stylebox_override("panel", dlg_s)
	center.add_child(dialog)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	dialog.add_child(vbox)

	var heading = Label.new()
	heading.text = "NEW TANK"
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	if UITheme.font_bold:
		heading.add_theme_font_override("font", UITheme.font_bold)
	vbox.add_child(heading)

	vbox.add_child(UITheme.make_label("Name", 11, Color(0.45, 0.6, 0.75)))

	var name_input = LineEdit.new()
	name_input.placeholder_text = "My Tank"
	name_input.custom_minimum_size = Vector2(0, 38)
	name_input.add_theme_font_size_override("font_size", 14)
	if UITheme.font_regular:
		name_input.add_theme_font_override("font", UITheme.font_regular)
	var input_style = StyleBoxFlat.new()
	input_style.bg_color = Color(0.03, 0.06, 0.1)
	input_style.border_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.35)
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(8)
	input_style.content_margin_left = 12.0
	input_style.content_margin_right = 12.0
	name_input.add_theme_stylebox_override("normal", input_style)
	name_input.add_theme_stylebox_override("focus",  input_style)
	name_input.add_theme_color_override("font_color",             Color(0.9, 0.95, 1.0))
	name_input.add_theme_color_override("font_placeholder_color", Color(0.3, 0.4, 0.5))
	vbox.add_child(name_input)

	vbox.add_child(UITheme.make_label("Type", 11, Color(0.45, 0.6, 0.75)))

	var type_row = HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 10)
	vbox.add_child(type_row)

	var type_group = ButtonGroup.new()
	for type_id in TankConfig.TANK_TYPES:
		var cfg = TankConfig.TANK_TYPES[type_id]
		var btn = _make_ghost_btn(cfg["label"], CYBER_BLUE)
		btn.toggle_mode = true
		btn.button_group = type_group
		btn.name = type_id
		btn.custom_minimum_size = Vector2(100, 36)
		if type_id == "freshwater":
			btn.button_pressed = true
		type_row.add_child(btn)

	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var cancel_btn = _make_ghost_btn("CANCEL", Color(0.4, 0.5, 0.6))
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size.y = 38
	cancel_btn.pressed.connect(func(): overlay.queue_free())
	btn_row.add_child(cancel_btn)

	var create_btn = _make_ghost_btn("CREATE", CYBER_BLUE)
	create_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_btn.custom_minimum_size.y = 38
	create_btn.pressed.connect(func():
		var tname = name_input.text.strip_edges()
		if tname == "": tname = "New Tank"
		var sel_type = "freshwater"
		for btn in type_row.get_children():
			if btn is Button and btn.button_pressed:
				sel_type = btn.name
				break
		SaveManager.create_tank(tname, sel_type)
		overlay.queue_free()
		_build_ui()
	)
	btn_row.add_child(create_btn)
