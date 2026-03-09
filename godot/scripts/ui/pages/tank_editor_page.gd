extends Control

## Tank editor page — 3D preview + sidebar tools.

var tank_id: String = ""
var tank_data: Dictionary = {}
var aquarium_instance: Node = null
var sub_viewport: SubViewport = null
var sub_viewport_container: SubViewportContainer = null
var fish_list_container: VBoxContainer = null
var sidebar_vbox: VBoxContainer = null
var is_dragging: bool = false

func on_page_enter(context: Dictionary = {}) -> void:
	tank_id = context.get("tank_id", "")
	if tank_id == "":
		return
	tank_data = SaveManager.get_tank(tank_id)
	_build_ui()

func on_page_leave() -> void:
	# Save tank state and clean up
	if aquarium_instance and aquarium_instance.has_method("save_current_tank"):
		aquarium_instance.save_current_tank()
	_cleanup_aquarium()

func _cleanup_aquarium() -> void:
	if aquarium_instance:
		aquarium_instance.queue_free()
		aquarium_instance = null
	if sub_viewport:
		sub_viewport = null

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()
	aquarium_instance = null
	sub_viewport = null

	var hbox = HBoxContainer.new()
	hbox.anchors_preset = Control.PRESET_FULL_RECT
	hbox.add_theme_constant_override("separation", 0)
	add_child(hbox)

	# ── Left: 3D Preview ──
	var preview_panel = PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_stretch_ratio = 3.0
	var preview_style = StyleBoxFlat.new()
	preview_style.bg_color = Color(0.01, 0.03, 0.06)
	preview_panel.add_theme_stylebox_override("panel", preview_style)
	hbox.add_child(preview_panel)

	sub_viewport_container = SubViewportContainer.new()
	sub_viewport_container.stretch = true
	sub_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sub_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	sub_viewport_container.gui_input.connect(_on_preview_input)
	preview_panel.add_child(sub_viewport_container)

	sub_viewport = SubViewport.new()
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub_viewport.size = Vector2i(960, 540)
	sub_viewport_container.add_child(sub_viewport)

	# Instantiate aquarium scene into SubViewport
	var aquarium_scene = load("res://scenes/aquarium_3d.tscn")
	aquarium_instance = aquarium_scene.instantiate()
	sub_viewport.add_child(aquarium_instance)

	# Load tank data into the aquarium
	aquarium_instance.load_tank(tank_id, tank_data)
	# Enable input so drag functions work
	aquarium_instance.input_enabled = true

	# ── Right: Sidebar ──
	var sidebar = PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(300, 0)
	sidebar.size_flags_horizontal = Control.SIZE_FILL
	var sb_style = UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER, 0)
	sb_style.border_width_left = 1
	sb_style.border_width_right = 0
	sb_style.border_width_top = 0
	sb_style.border_width_bottom = 0
	sb_style.corner_radius_top_left = 0
	sb_style.corner_radius_top_right = 0
	sb_style.corner_radius_bottom_left = 0
	sb_style.corner_radius_bottom_right = 0
	sidebar.add_theme_stylebox_override("panel", sb_style)
	hbox.add_child(sidebar)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(scroll)

	sidebar_vbox = VBoxContainer.new()
	sidebar_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar_vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(sidebar_vbox)

	_build_sidebar()

func _build_sidebar() -> void:
	if sidebar_vbox == null:
		return
	for child in sidebar_vbox.get_children():
		child.queue_free()

	# Back button
	var back_btn = UITheme.make_button("< Back to Tanks", UITheme.BTN_SECONDARY, 34)
	back_btn.pressed.connect(_on_back)
	sidebar_vbox.add_child(back_btn)

	# Tank name
	var tank_name: String = tank_data.get("name", "Tank")
	sidebar_vbox.add_child(UITheme.make_heading(tank_name, 20))

	var type_cfg = TankConfig.get_tank_type_data(tank_data.get("type", "freshwater"))
	sidebar_vbox.add_child(UITheme.make_label(type_cfg.get("label", ""), 12, UITheme.TEXT_SECONDARY))

	sidebar_vbox.add_child(UITheme.make_separator())

	# ── Fish Section ──
	sidebar_vbox.add_child(UITheme.make_label("Fish", 15, Color(0.5, 0.7, 0.9)))

	fish_list_container = VBoxContainer.new()
	fish_list_container.add_theme_constant_override("separation", 4)
	sidebar_vbox.add_child(fish_list_container)
	_refresh_fish_list()

	# Fish add row with dropdown
	var fish_add_row = HBoxContainer.new()
	fish_add_row.add_theme_constant_override("separation", 6)
	sidebar_vbox.add_child(fish_add_row)

	var tank_type: String = tank_data.get("type", "freshwater")
	var allowed_fish = TankConfig.get_fish_for_tank_type(tank_type)
	var available_fish: Array = []
	for fish_id in allowed_fish:
		if SaveManager.owns_fish(fish_id):
			available_fish.append(fish_id)

	if available_fish.size() > 0:
		var fish_option = OptionButton.new()
		fish_option.name = "FishSelect"
		fish_option.custom_minimum_size = Vector2(120, 30)
		fish_option.add_theme_font_size_override("font_size", 12)
		for fish_id in available_fish:
			var cat = TankConfig.FISH_CATALOG.get(fish_id, {})
			fish_option.add_item(cat.get("name", fish_id))
			fish_option.set_item_metadata(fish_option.item_count - 1, fish_id)
		fish_add_row.add_child(fish_option)

		var add_fish_btn = UITheme.make_button("+ Add", UITheme.BTN_PRIMARY, 30)
		add_fish_btn.pressed.connect(_on_add_fish_from_dropdown.bind(fish_option))
		fish_add_row.add_child(add_fish_btn)
	else:
		fish_add_row.add_child(UITheme.make_label("No owned fish", 11, Color(0.4, 0.5, 0.6)))

	sidebar_vbox.add_child(UITheme.make_separator())

	# ── Decorations Section ──
	sidebar_vbox.add_child(UITheme.make_label("Decorations", 15, Color(0.5, 0.7, 0.9)))
	sidebar_vbox.add_child(UITheme.make_label("Drag to move decorations in the preview", 10, Color(0.4, 0.5, 0.6)))

	var deco_add_row = HBoxContainer.new()
	deco_add_row.add_theme_constant_override("separation", 6)
	sidebar_vbox.add_child(deco_add_row)

	var allowed_decos = TankConfig.get_decorations_for_tank_type(tank_type)
	var available_decos: Array = []
	for dec_id in allowed_decos:
		if SaveManager.owns_decoration(dec_id):
			available_decos.append(dec_id)

	if available_decos.size() > 0:
		var deco_option = OptionButton.new()
		deco_option.name = "DecoSelect"
		deco_option.custom_minimum_size = Vector2(120, 30)
		deco_option.add_theme_font_size_override("font_size", 12)
		for dec_id in available_decos:
			var cat = TankConfig.DECORATION_CATALOG.get(dec_id, {})
			deco_option.add_item(cat.get("name", dec_id))
			deco_option.set_item_metadata(deco_option.item_count - 1, dec_id)
		deco_add_row.add_child(deco_option)

		var add_deco_btn = UITheme.make_button("+ Place", UITheme.BTN_PRIMARY, 30)
		add_deco_btn.pressed.connect(_on_add_decoration.bind(deco_option))
		deco_add_row.add_child(add_deco_btn)
	else:
		deco_add_row.add_child(UITheme.make_label("No owned decorations", 11, Color(0.4, 0.5, 0.6)))

	sidebar_vbox.add_child(UITheme.make_separator())

	# ── Quick Actions ──
	sidebar_vbox.add_child(UITheme.make_label("Actions", 15, Color(0.5, 0.7, 0.9)))

	var feed_btn = UITheme.make_button("Feed Fish", UITheme.BTN_SUCCESS, 34)
	feed_btn.pressed.connect(_on_feed)
	sidebar_vbox.add_child(feed_btn)

	var tap_btn = UITheme.make_button("Tap Glass", Color(0.2, 0.3, 0.5), 34)
	tap_btn.pressed.connect(_on_tap)
	sidebar_vbox.add_child(tap_btn)

	sidebar_vbox.add_child(UITheme.make_separator())

	# ── Settings ──
	sidebar_vbox.add_child(UITheme.make_label("Settings", 15, Color(0.5, 0.7, 0.9)))

	sidebar_vbox.add_child(_create_slider_row("Bubbles", 0.05, 0.5,
		tank_data.get("settings", {}).get("bubble_rate", 0.15), _on_bubble_rate_changed))
	sidebar_vbox.add_child(_create_slider_row("Fog", 0.0, 0.08,
		tank_data.get("settings", {}).get("fog_density", 0.025), _on_fog_changed))

	sidebar_vbox.add_child(UITheme.make_separator())

	# ── Danger Zone ──
	var delete_btn = UITheme.make_button("Delete Tank", UITheme.BTN_DANGER, 34)
	delete_btn.pressed.connect(_on_delete_tank)
	sidebar_vbox.add_child(delete_btn)

func _refresh_fish_list() -> void:
	if fish_list_container == null:
		return
	for child in fish_list_container.get_children():
		child.queue_free()

	if aquarium_instance == null:
		return

	var fish_container = aquarium_instance.fish_container
	if fish_container == null:
		return

	for fish in fish_container.get_children():
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var label = UITheme.make_label("  " + fish.fish_name + " - " + fish.fish_type, 12, Color(0.7, 0.8, 0.9))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var remove_btn = UITheme.make_button("x", UITheme.BTN_DANGER, 24)
		remove_btn.custom_minimum_size = Vector2(28, 24)
		remove_btn.pressed.connect(_on_remove_fish.bind(fish))
		row.add_child(remove_btn)

		fish_list_container.add_child(row)

func _create_slider_row(label_text: String, min_val: float, max_val: float, default_val: float, callback: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var label = UITheme.make_label(label_text, 12, Color(0.6, 0.75, 0.85))
	label.custom_minimum_size = Vector2(60, 0)
	row.add_child(label)

	var slider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.value = default_val
	slider.step = 0.005
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(120, 0)
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	slider.value_changed.connect(callback)
	row.add_child(slider)

	return row

# ── Preview Input ──

func _on_preview_input(event: InputEvent) -> void:
	if aquarium_instance == null or sub_viewport_container == null:
		return
	# Convert mouse position from container space to SubViewport space
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		var vp_pos = _container_to_viewport_pos(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				is_dragging = true
				aquarium_instance._on_drag_start(vp_pos)
			else:
				if is_dragging:
					aquarium_instance._on_drag_end(vp_pos)
					is_dragging = false
				aquarium_instance._on_left_click(vp_pos)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			aquarium_instance._on_right_click(vp_pos)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			aquarium_instance._on_scroll_up()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aquarium_instance._on_scroll_down()
	elif event is InputEventMouseMotion and is_dragging:
		var mm: InputEventMouseMotion = event
		var vp_pos = _container_to_viewport_pos(mm.position)
		aquarium_instance._on_drag_move(vp_pos)

func _container_to_viewport_pos(container_pos: Vector2) -> Vector2:
	## Convert a position in the SubViewportContainer to SubViewport coordinates.
	var container_size = sub_viewport_container.size
	var vp_size = Vector2(sub_viewport.size)
	return container_pos * vp_size / container_size

# ── Callbacks ──

func _on_back() -> void:
	if aquarium_instance and aquarium_instance.has_method("save_current_tank"):
		aquarium_instance.save_current_tank()
	var app_ui = get_parent().get_parent()
	if app_ui.has_method("navigate_to_edit"):
		app_ui.navigate_to_edit()
	elif app_ui.has_method("navigate_to_dashboard"):
		app_ui.navigate_to_dashboard()

func _on_add_fish() -> void:
	if aquarium_instance == null:
		return
	var tank_type: String = tank_data.get("type", "freshwater")
	var allowed = TankConfig.get_fish_for_tank_type(tank_type)
	if allowed.is_empty():
		return

	# Only add fish we own
	var available: Array = []
	for fish_id in allowed:
		if SaveManager.owns_fish(fish_id):
			available.append(fish_id)
	if available.is_empty():
		return

	var type = available[randi() % available.size()]
	var fish_name = TankConfig.get_random_fish_name()
	aquarium_instance.spawn_fish(type, fish_name)

	# Update tank data
	var fish_array: Array = tank_data.get("fish", [])
	fish_array.append({"type": type, "name": fish_name})
	tank_data["fish"] = fish_array
	SaveManager.update_tank(tank_id, tank_data)

	call_deferred("_refresh_fish_list")

func _on_remove_fish(fish: Node) -> void:
	if not is_instance_valid(fish):
		return
	# Remove from tank data
	var fish_array: Array = tank_data.get("fish", [])
	for i in range(fish_array.size() - 1, -1, -1):
		if fish_array[i]["type"] == fish.fish_type and fish_array[i]["name"] == fish.fish_name:
			fish_array.remove_at(i)
			break
	tank_data["fish"] = fish_array
	SaveManager.update_tank(tank_id, tank_data)

	fish.queue_free()
	call_deferred("_refresh_fish_list")

func _on_add_fish_from_dropdown(option: OptionButton) -> void:
	if aquarium_instance == null:
		return
	var idx = option.selected
	if idx < 0:
		return
	var fish_type: String = option.get_item_metadata(idx)
	var fish_name = TankConfig.get_random_fish_name()
	aquarium_instance.spawn_fish(fish_type, fish_name)

	var fish_array: Array = tank_data.get("fish", [])
	fish_array.append({"type": fish_type, "name": fish_name})
	tank_data["fish"] = fish_array
	SaveManager.update_tank(tank_id, tank_data)
	call_deferred("_refresh_fish_list")

func _on_add_decoration(option: OptionButton) -> void:
	if aquarium_instance == null:
		return
	var idx = option.selected
	if idx < 0:
		return
	var dec_id: String = option.get_item_metadata(idx)
	var cat = TankConfig.DECORATION_CATALOG.get(dec_id, {})

	var decos: Array = tank_data.get("placed_decorations", [])
	var new_deco = {
		"id": dec_id + "_" + str(randi()),
		"type": dec_id.split("_")[0],
		"x": randf_range(-2.0, 2.0),
		"y": -1.7,
		"z": randf_range(-0.8, 0.0),
		"model": cat.get("model", ""),
		"scale": cat.get("scale", 0.5),
		"rot": randf_range(0.0, TAU),
	}
	decos.append(new_deco)
	tank_data["placed_decorations"] = decos
	SaveManager.update_tank(tank_id, tank_data)

	# Reload the aquarium to show the new decoration
	_reload_aquarium()

func _reload_aquarium() -> void:
	if aquarium_instance:
		aquarium_instance.queue_free()
		aquarium_instance = null
	tank_data = SaveManager.get_tank(tank_id)
	var aquarium_scene = load("res://scenes/aquarium_3d.tscn")
	aquarium_instance = aquarium_scene.instantiate()
	sub_viewport.add_child(aquarium_instance)
	aquarium_instance.load_tank(tank_id, tank_data)
	aquarium_instance.input_enabled = true
	call_deferred("_refresh_fish_list")

func _on_feed() -> void:
	if aquarium_instance and aquarium_instance.has_method("_on_feed_requested"):
		aquarium_instance._on_feed_requested()

func _on_tap() -> void:
	if aquarium_instance and aquarium_instance.has_method("_on_tap_requested"):
		aquarium_instance._on_tap_requested()

func _on_bubble_rate_changed(value: float) -> void:
	if aquarium_instance == null:
		return
	var spawner = aquarium_instance.get_node_or_null("BubbleSpawner")
	if spawner:
		spawner.bubble_rate = value
	tank_data.get("settings", {})["bubble_rate"] = value
	SaveManager.update_tank(tank_id, tank_data)

func _on_fog_changed(value: float) -> void:
	if aquarium_instance == null:
		return
	var tank_env = aquarium_instance.get_node_or_null("TankEnvironment")
	if tank_env and tank_env.world_env_node and tank_env.world_env_node.environment:
		tank_env.world_env_node.environment.volumetric_fog_density = value
	tank_data.get("settings", {})["fog_density"] = value
	SaveManager.update_tank(tank_id, tank_data)

func _on_delete_tank() -> void:
	SaveManager.delete_tank(tank_id)
	_cleanup_aquarium()
	var app_ui = get_parent().get_parent()
	if app_ui.has_method("navigate_to_edit"):
		app_ui.navigate_to_edit()
	elif app_ui.has_method("navigate_to_dashboard"):
		app_ui.navigate_to_dashboard()
