extends Control

## Edit page — manage tanks with grid layout for items and right-side live 3D preview.

var selected_tank_id: String = ""
var current_tab: String = "fish"

# 3D Preview
var sub_viewport: SubViewport = null
var aquarium_instance: Node = null
var preview_container: SubViewportContainer = null

# UI refs
var grid: GridContainer = null
var detail_panel: VBoxContainer = null
var tank_selector: OptionButton = null
var settings_container: VBoxContainer = null

func _ready() -> void:
	_build_ui()

func _exit_tree() -> void:
	if aquarium_instance:
		aquarium_instance.queue_free()
		aquarium_instance = null
	sub_viewport = null
	preview_container = null

# ═══════════════════════════════════════════
#  MAIN LAYOUT
# ═══════════════════════════════════════════

func _build_ui() -> void:
	if aquarium_instance:
		aquarium_instance.queue_free()
		aquarium_instance = null
	sub_viewport = null
	preview_container = null

	for child in get_children():
		child.queue_free()

	if selected_tank_id == "":
		var ids = SaveManager.get_all_tank_ids()
		if ids.size() > 0:
			selected_tank_id = ids[0]

	var root = HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# ── Left: Tank selector + category tabs + grid ──
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.5
	left.add_theme_constant_override("separation", 0)
	root.add_child(left)

	_build_tank_bar(left)
	_build_category_bar(left)
	_build_grid_area(left)

	# ── Right: Live preview + info ──
	_build_right_panel(root)

	_populate_grid()
	_load_aquarium()

# ═══════════════════════════════════════════
#  TANK SELECTOR BAR
# ═══════════════════════════════════════════

func _build_tank_bar(parent: VBoxContainer) -> void:
	var bar = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 44)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.04, 0.08)
	style.border_color = Color(0.1, 0.18, 0.3, 0.3)
	style.border_width_bottom = 1
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	bar.add_theme_stylebox_override("panel", style)
	parent.add_child(bar)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	bar.add_child(hbox)

	hbox.add_child(UITheme.make_label("Tank:", 12, UITheme.TEXT_SECONDARY))

	# Tank dropdown
	tank_selector = OptionButton.new()
	tank_selector.custom_minimum_size = Vector2(180, 30)
	tank_selector.add_theme_font_size_override("font_size", 12)
	var ids = SaveManager.get_all_tank_ids()
	var sel_idx = 0
	for i in range(ids.size()):
		var data = SaveManager.get_tank(ids[i])
		var fish_count = data.get("fish", []).size()
		tank_selector.add_item(data.get("name", "Tank") + " (" + str(fish_count) + ")")
		tank_selector.set_item_metadata(i, ids[i])
		if ids[i] == selected_tank_id:
			sel_idx = i
	if ids.size() > 0:
		tank_selector.selected = sel_idx
	tank_selector.item_selected.connect(func(idx):
		selected_tank_id = tank_selector.get_item_metadata(idx)
		_build_ui()
	)
	hbox.add_child(tank_selector)

	# Active wallpaper badge
	if selected_tank_id == SaveManager.get_active_wallpaper_tank_id():
		hbox.add_child(UITheme.make_label("Active Wallpaper", 10, Color(0.3, 0.75, 0.4)))

	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp)

	# New tank button
	var new_btn = UITheme.make_button("+ New Tank", UITheme.BTN_SUCCESS, 30)
	new_btn.pressed.connect(_show_new_tank_dialog)
	hbox.add_child(new_btn)

# ═══════════════════════════════════════════
#  CATEGORY TABS
# ═══════════════════════════════════════════

func _build_category_bar(parent: VBoxContainer) -> void:
	var bar = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 42)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.09)
	style.border_color = Color(0.1, 0.18, 0.3, 0.4)
	style.border_width_bottom = 1
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	bar.add_theme_stylebox_override("panel", style)
	parent.add_child(bar)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	bar.add_child(hbox)

	_add_tab(hbox, "Fish", "fish")
	_add_tab(hbox, "Decorations", "decorations")
	_add_tab(hbox, "Settings", "settings")

func _add_tab(parent: HBoxContainer, text: String, tab_id: String) -> void:
	var active = (tab_id == current_tab)
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(90, 34)
	btn.add_theme_font_size_override("font_size", 12)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.18, 0.3) if active else Color(0.04, 0.07, 0.12, 0.0)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	if active:
		style.border_width_bottom = 2
		style.border_color = Color(0.4, 0.7, 1.0)
	btn.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	hover.bg_color = Color(0.08, 0.14, 0.24)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY if active else UITheme.TEXT_SECONDARY)

	btn.pressed.connect(func(): current_tab = tab_id; _build_ui())
	parent.add_child(btn)

# ═══════════════════════════════════════════
#  GRID AREA
# ═══════════════════════════════════════════

func _build_grid_area(parent: VBoxContainer) -> void:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(margin)

	if current_tab == "settings":
		settings_container = VBoxContainer.new()
		settings_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		settings_container.add_theme_constant_override("separation", 12)
		margin.add_child(settings_container)
		grid = null
	else:
		grid = GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margin.add_child(grid)
		settings_container = null

func _populate_grid() -> void:
	if current_tab == "settings":
		_build_settings()
		return

	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()

	if selected_tank_id == "":
		grid.add_child(UITheme.make_label("Create a tank first", 14, UITheme.TEXT_MUTED))
		return

	var data = SaveManager.get_tank(selected_tank_id)
	var tank_type: String = data.get("type", "freshwater")

	if current_tab == "fish":
		_populate_fish_grid(data, tank_type)
	elif current_tab == "decorations":
		_populate_deco_grid(data, tank_type)

func _populate_fish_grid(data: Dictionary, tank_type: String) -> void:
	var fish_array: Array = data.get("fish", [])

	# Show current fish in tank
	for i in range(fish_array.size()):
		var fish = fish_array[i]
		var ftype: String = fish["type"]
		var cat = TankConfig.FISH_CATALOG.get(ftype, {})
		var card = _make_tank_item_card(ftype, cat, "fish", fish.get("name", "?"), i)
		grid.add_child(card)

	# Add button card
	_add_add_card("fish", tank_type)

func _populate_deco_grid(data: Dictionary, tank_type: String) -> void:
	var decos: Array = data.get("placed_decorations", [])

	for i in range(decos.size()):
		var dec = decos[i]
		var base_id = _get_deco_base_id(dec)
		var cat = TankConfig.DECORATION_CATALOG.get(base_id, {})
		var card = _make_tank_item_card(base_id, cat, "decoration", cat.get("name", "?"), i)
		grid.add_child(card)

	# Add button card
	_add_add_card("decoration", tank_type)

func _make_tank_item_card(item_id: String, data: Dictionary, category: String, display_name: String, index: int) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(150, 170)
	var style = UITheme.make_panel_style(Color(0.05, 0.09, 0.16), Color(0.15, 0.25, 0.4, 0.4), 8)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)

	# Thumbnail
	var thumb_frame = PanelContainer.new()
	thumb_frame.custom_minimum_size = Vector2(0, 80)
	var tstyle = StyleBoxFlat.new()
	tstyle.bg_color = Color(0.03, 0.05, 0.09)
	tstyle.corner_radius_top_left = 6
	tstyle.corner_radius_top_right = 6
	tstyle.corner_radius_bottom_left = 6
	tstyle.corner_radius_bottom_right = 6
	thumb_frame.add_theme_stylebox_override("panel", tstyle)
	vbox.add_child(thumb_frame)

	var tex: Texture2D = null
	if category == "fish":
		tex = ItemCards.get_fish_thumb(item_id)
	else:
		tex = ItemCards.get_deco_thumb(item_id)

	if tex:
		var img = TextureRect.new()
		img.texture = tex
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		img.custom_minimum_size = Vector2(0, 72)
		thumb_frame.add_child(img)
	else:
		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(0, 72)
		dot.color = data.get("color", Color(0.3, 0.3, 0.3))
		thumb_frame.add_child(dot)

	# Name
	var name_lbl = UITheme.make_label(display_name, 11, UITheme.TEXT_PRIMARY)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	# Type
	var type_lbl = UITheme.make_label(data.get("name", item_id), 9, UITheme.TEXT_MUTED)
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(type_lbl)

	# Remove button
	var rm = UITheme.make_button("Remove", UITheme.BTN_DANGER, 24)
	rm.add_theme_font_size_override("font_size", 10)
	if category == "fish":
		rm.pressed.connect(_on_remove_fish.bind(index))
	else:
		rm.pressed.connect(_on_remove_decoration.bind(index))
	vbox.add_child(rm)

	return card

func _add_add_card(category: String, tank_type: String) -> void:
	## Add card with dropdown to add new items to the tank.
	var available: Array = []
	if category == "fish":
		var allowed = TankConfig.get_fish_for_tank_type(tank_type)
		for fid in allowed:
			if SaveManager.owns_fish(fid):
				available.append(fid)
	else:
		var allowed = TankConfig.get_decorations_for_tank_type(tank_type)
		for did in allowed:
			if SaveManager.owns_decoration(did):
				available.append(did)

	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(150, 170)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.07, 0.12)
	style.border_color = Color(0.2, 0.4, 0.3, 0.4)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	if available.size() > 0:
		var plus = UITheme.make_label("+", 28, Color(0.3, 0.6, 0.4))
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(plus)

		var opt = OptionButton.new()
		opt.custom_minimum_size = Vector2(120, 26)
		opt.add_theme_font_size_override("font_size", 10)
		for iid in available:
			var cat = TankConfig.FISH_CATALOG.get(iid, {}) if category == "fish" else TankConfig.DECORATION_CATALOG.get(iid, {})
			opt.add_item(cat.get("name", iid))
			opt.set_item_metadata(opt.item_count - 1, iid)
		vbox.add_child(opt)

		var add_btn = UITheme.make_button("Add", UITheme.BTN_SUCCESS, 26)
		add_btn.add_theme_font_size_override("font_size", 10)
		if category == "fish":
			add_btn.pressed.connect(_on_add_fish.bind(opt))
		else:
			add_btn.pressed.connect(_on_add_decoration.bind(opt))
		vbox.add_child(add_btn)
	else:
		var lbl = UITheme.make_label("Visit Shop\nto buy items", 10, UITheme.TEXT_MUTED)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl)

	grid.add_child(card)

# ═══════════════════════════════════════════
#  SETTINGS TAB
# ═══════════════════════════════════════════

func _build_settings() -> void:
	if settings_container == null or selected_tank_id == "":
		return

	var data = SaveManager.get_tank(selected_tank_id)
	var settings: Dictionary = data.get("settings", {})

	settings_container.add_child(UITheme.make_heading("Tank Settings", 18))

	# Sliders in a clean grid
	var grid_panel = PanelContainer.new()
	grid_panel.custom_minimum_size = Vector2(400, 0)
	var gstyle = UITheme.make_panel_style(Color(0.04, 0.07, 0.12), Color(0.1, 0.18, 0.3, 0.3), 8)
	grid_panel.add_theme_stylebox_override("panel", gstyle)
	settings_container.add_child(grid_panel)

	var svbox = VBoxContainer.new()
	svbox.add_theme_constant_override("separation", 14)
	grid_panel.add_child(svbox)

	svbox.add_child(_make_slider("Bubbles", 0.05, 0.5, settings.get("bubble_rate", 0.15), 0.01,
		func(val): _save_setting("bubble_rate", val)))

	svbox.add_child(_make_slider("Fog Density", 0.0, 0.08, settings.get("fog_density", 0.025), 0.005,
		func(val): _save_setting("fog_density", val)))

	svbox.add_child(_make_slider("Light Intensity", 0.1, 2.0, settings.get("light_intensity", 1.0), 0.05,
		func(val): _save_setting("light_intensity", val)))

	# Actions
	settings_container.add_child(UITheme.make_separator())

	var actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	actions.custom_minimum_size = Vector2(400, 0)
	settings_container.add_child(actions)

	var is_wp = (selected_tank_id == SaveManager.get_active_wallpaper_tank_id())
	if not is_wp:
		var wp_btn = UITheme.make_button("Set as Wallpaper", UITheme.BTN_PURPLE, 36)
		wp_btn.pressed.connect(func():
			SaveManager.set_active_wallpaper_tank(selected_tank_id)
			_build_ui()
		)
		actions.add_child(wp_btn)

	var del_btn = UITheme.make_button("Delete Tank", UITheme.BTN_DANGER, 34)
	del_btn.pressed.connect(_on_delete_tank)
	actions.add_child(del_btn)

func _make_slider(label_text: String, min_val: float, max_val: float, default_val: float, step: float, callback: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl = UITheme.make_label(label_text, 12, UITheme.TEXT_SECONDARY)
	lbl.custom_minimum_size = Vector2(100, 0)
	row.add_child(lbl)
	var slider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.value = default_val
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(120, 0)
	slider.value_changed.connect(callback)
	row.add_child(slider)
	var val_lbl = UITheme.make_label(str(snapped(default_val, step)), 11, UITheme.TEXT_MUTED)
	val_lbl.custom_minimum_size = Vector2(40, 0)
	slider.value_changed.connect(func(v): val_lbl.text = str(snapped(v, step)))
	row.add_child(val_lbl)
	return row

# ═══════════════════════════════════════════
#  RIGHT PANEL — Live 3D Preview
# ═══════════════════════════════════════════

func _build_right_panel(parent: HBoxContainer) -> void:
	var sidebar = PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(380, 0)
	sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.035, 0.07)
	style.border_color = Color(0.1, 0.18, 0.3, 0.5)
	style.border_width_left = 1
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	sidebar.add_theme_stylebox_override("panel", style)
	parent.add_child(sidebar)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(vbox)

	# Preview viewport
	var stack = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(stack)

	preview_container = SubViewportContainer.new()
	preview_container.stretch = true
	preview_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(preview_container)

	sub_viewport = SubViewport.new()
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub_viewport.size = Vector2i(380, 500)
	preview_container.add_child(sub_viewport)

	# Overlay: tank name
	if selected_tank_id != "":
		var data = SaveManager.get_tank(selected_tank_id)
		var name_lbl = UITheme.make_heading(data.get("name", ""), 16)
		name_lbl.anchor_left = 0.0
		name_lbl.anchor_top = 0.0
		name_lbl.offset_left = 12
		name_lbl.offset_top = 8
		name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		name_lbl.add_theme_constant_override("shadow_offset_x", 1)
		name_lbl.add_theme_constant_override("shadow_offset_y", 1)
		stack.add_child(name_lbl)

	# Action buttons overlay
	var actions = HBoxContainer.new()
	actions.anchor_left = 0.0
	actions.anchor_top = 1.0
	actions.anchor_right = 1.0
	actions.anchor_bottom = 1.0
	actions.offset_left = 8
	actions.offset_top = -44
	actions.offset_right = -8
	actions.offset_bottom = -8
	actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	actions.add_theme_constant_override("separation", 6)
	stack.add_child(actions)

	var feed_btn = UITheme.make_button("Feed", UITheme.BTN_SUCCESS, 30)
	feed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_btn.pressed.connect(func():
		if aquarium_instance and aquarium_instance.has_method("_on_feed_requested"):
			aquarium_instance._on_feed_requested()
	)
	actions.add_child(feed_btn)

	var tap_btn = UITheme.make_button("Tap Glass", UITheme.BTN_PRIMARY, 30)
	tap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tap_btn.pressed.connect(func():
		if aquarium_instance and aquarium_instance.has_method("_on_tap_requested"):
			aquarium_instance._on_tap_requested()
	)
	actions.add_child(tap_btn)

	# No tank placeholder
	var no_label = Label.new()
	no_label.name = "NoTankLabel"
	no_label.text = "Select or create a tank"
	no_label.add_theme_font_size_override("font_size", 14)
	no_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	no_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	no_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(no_label)

# ═══════════════════════════════════════════
#  AQUARIUM PREVIEW
# ═══════════════════════════════════════════

const _BASE_LIGHT_ENERGY := {
	"SunLight": 1.2, "TankTopLight": 2.2, "CausticLight": 0.7,
	"FillLight": 0.35, "RimLight": 0.25,
}

func _load_aquarium() -> void:
	if aquarium_instance:
		aquarium_instance.queue_free()
		aquarium_instance = null

	if sub_viewport == null or selected_tank_id == "":
		_set_preview_visible(false)
		return

	var data = SaveManager.get_tank(selected_tank_id)
	if data.is_empty():
		_set_preview_visible(false)
		return

	var scene = load("res://scenes/aquarium_3d.tscn")
	if scene == null:
		return
	aquarium_instance = scene.instantiate()
	sub_viewport.add_child(aquarium_instance)
	aquarium_instance.load_tank(selected_tank_id, data)

	# Apply saved light intensity
	var settings: Dictionary = data.get("settings", {})
	_apply_light_intensity(settings.get("light_intensity", 1.0))
	_set_preview_visible(true)

func _set_preview_visible(vis: bool) -> void:
	if preview_container:
		preview_container.visible = vis
	var stack = preview_container.get_parent() if preview_container else null
	if stack:
		var lbl = stack.get_node_or_null("NoTankLabel")
		if lbl:
			lbl.visible = not vis

func _apply_light_intensity(multiplier: float) -> void:
	if not aquarium_instance:
		return
	for light_name in _BASE_LIGHT_ENERGY:
		var light = aquarium_instance.get_node_or_null(light_name)
		if light:
			light.light_energy = _BASE_LIGHT_ENERGY[light_name] * multiplier

# ═══════════════════════════════════════════
#  CALLBACKS
# ═══════════════════════════════════════════

func _on_add_fish(option: OptionButton) -> void:
	var idx = option.selected
	if idx < 0:
		return
	var fish_id: String = option.get_item_metadata(idx)
	var fish_name = TankConfig.get_random_fish_name()

	var data = SaveManager.get_tank(selected_tank_id)
	var arr: Array = data.get("fish", [])
	arr.append({"type": fish_id, "name": fish_name})
	data["fish"] = arr
	SaveManager.update_tank(selected_tank_id, data)

	if aquarium_instance and aquarium_instance.has_method("spawn_fish"):
		aquarium_instance.spawn_fish(fish_id, fish_name)
	_build_ui()

func _on_remove_fish(index: int) -> void:
	var data = SaveManager.get_tank(selected_tank_id)
	var arr: Array = data.get("fish", [])
	if index < 0 or index >= arr.size():
		return
	arr.remove_at(index)
	data["fish"] = arr
	SaveManager.update_tank(selected_tank_id, data)

	if aquarium_instance:
		var container = aquarium_instance.get_node_or_null("FishContainer")
		if container and index < container.get_child_count():
			container.get_child(index).queue_free()
	_build_ui()

func _on_add_decoration(option: OptionButton) -> void:
	var idx = option.selected
	if idx < 0:
		return
	var dec_id: String = option.get_item_metadata(idx)
	var cat = TankConfig.DECORATION_CATALOG.get(dec_id, {})

	var data = SaveManager.get_tank(selected_tank_id)
	var decos: Array = data.get("placed_decorations", [])
	decos.append({
		"id": dec_id + "_" + str(randi()),
		"type": dec_id.split("_")[0],
		"x": randf_range(-3.0, 3.0),
		"y": -1.7,
		"z": randf_range(-0.8, 0.0),
		"model": cat.get("model", ""),
		"scale": cat.get("scale", 0.5),
		"rot": randf_range(0.0, TAU),
	})
	data["placed_decorations"] = decos
	SaveManager.update_tank(selected_tank_id, data)
	_load_aquarium()
	_build_ui()

func _on_remove_decoration(index: int) -> void:
	var data = SaveManager.get_tank(selected_tank_id)
	var decos: Array = data.get("placed_decorations", [])
	if index < 0 or index >= decos.size():
		return
	decos.remove_at(index)
	data["placed_decorations"] = decos
	SaveManager.update_tank(selected_tank_id, data)
	_load_aquarium()
	_build_ui()

func _save_setting(key: String, value: float) -> void:
	var data = SaveManager.get_tank(selected_tank_id)
	if not data.has("settings"):
		data["settings"] = {}
	data["settings"][key] = value
	SaveManager.update_tank(selected_tank_id, data)

	if aquarium_instance:
		if key == "bubble_rate":
			var spawner = aquarium_instance.get_node_or_null("BubbleSpawner")
			if spawner:
				spawner.bubble_rate = value
		elif key == "fog_density":
			var tank_env = aquarium_instance.get_node_or_null("TankEnvironment")
			if tank_env:
				var wenv = tank_env.get_node_or_null("WorldEnvironment")
				if wenv and wenv.environment:
					wenv.environment.volumetric_fog_density = value
		elif key == "light_intensity":
			_apply_light_intensity(value)

func _on_delete_tank() -> void:
	SaveManager.delete_tank(selected_tank_id)
	selected_tank_id = ""
	var ids = SaveManager.get_all_tank_ids()
	if ids.size() > 0:
		selected_tank_id = ids[0]
	_build_ui()

func _get_deco_base_id(dec: Dictionary) -> String:
	var dec_id_raw: String = dec.get("id", "")
	var base_id = dec_id_raw.split("_")[0]
	if base_id.length() > 1:
		for k in TankConfig.DECORATION_CATALOG:
			if dec_id_raw.begins_with(k):
				return k
	var dec_type: String = dec.get("type", "")
	for k in TankConfig.DECORATION_CATALOG:
		if k.begins_with(dec_type):
			return k
	return base_id

# ═══════════════════════════════════════════
#  NEW TANK DIALOG
# ═══════════════════════════════════════════

func _show_new_tank_dialog() -> void:
	var overlay = ColorRect.new()
	overlay.name = "NewTankOverlay"
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().root.add_child(overlay)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var dialog = PanelContainer.new()
	dialog.custom_minimum_size = Vector2(380, 260)
	dialog.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.1, 0.18, 0.98), Color(0.3, 0.5, 0.8, 0.5), 12))
	center.add_child(dialog)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	dialog.add_child(vbox)

	vbox.add_child(UITheme.make_heading("New Tank", 20))
	vbox.add_child(UITheme.make_label("Name", 11, UITheme.TEXT_SECONDARY))

	var name_input = LineEdit.new()
	name_input.placeholder_text = "My Tank"
	name_input.custom_minimum_size = Vector2(0, 34)
	name_input.add_theme_font_size_override("font_size", 14)
	var input_style = StyleBoxFlat.new()
	input_style.bg_color = Color(0.04, 0.07, 0.12)
	input_style.border_color = Color(0.2, 0.35, 0.55, 0.5)
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(6)
	input_style.content_margin_left = 10.0
	input_style.content_margin_right = 10.0
	name_input.add_theme_stylebox_override("normal", input_style)
	name_input.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	name_input.add_theme_color_override("font_placeholder_color", Color(0.35, 0.4, 0.5))
	vbox.add_child(name_input)

	vbox.add_child(UITheme.make_label("Type", 11, UITheme.TEXT_SECONDARY))

	var type_row = HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 10)
	vbox.add_child(type_row)

	var type_group = ButtonGroup.new()
	for type_id in TankConfig.TANK_TYPES:
		var cfg = TankConfig.TANK_TYPES[type_id]
		var btn = UITheme.make_button(cfg["label"], UITheme.BTN_SECONDARY, 36)
		btn.toggle_mode = true
		btn.button_group = type_group
		btn.name = type_id
		if type_id == "freshwater":
			btn.button_pressed = true
		type_row.add_child(btn)

	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var cancel_btn = UITheme.make_button("Cancel", UITheme.BTN_SECONDARY, 36)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(func(): overlay.queue_free())
	btn_row.add_child(cancel_btn)

	var create_btn = UITheme.make_button("Create", UITheme.BTN_SUCCESS, 36)
	create_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_btn.pressed.connect(func():
		var tname = name_input.text.strip_edges()
		if tname == "":
			tname = "New Tank"
		var sel_type = "freshwater"
		for btn in type_row.get_children():
			if btn is Button and btn.button_pressed:
				sel_type = btn.name
				break
		var new_id = SaveManager.create_tank(tname, sel_type)
		selected_tank_id = new_id
		overlay.queue_free()
		_build_ui()
	)
	btn_row.add_child(create_btn)
