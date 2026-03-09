extends Control

## Dashboard page — shows tank collection as cards.

var grid: GridContainer = null
var new_tank_dialog: PanelContainer = null

func on_page_enter(_context: Dictionary = {}) -> void:
	_build_ui()

func on_page_leave() -> void:
	pass

func _build_ui() -> void:
	# Clear previous
	for child in get_children():
		child.queue_free()

	var scroll = ScrollContainer.new()
	scroll.anchors_preset = Control.PRESET_FULL_RECT
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	scroll.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 24)
	margin.add_child(vbox)

	# Header row
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	vbox.add_child(header)

	header.add_child(UITheme.make_heading("My Tanks", 26))

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var new_btn = UITheme.make_button("+ New Tank", UITheme.BTN_SUCCESS, 42)
	new_btn.custom_minimum_size.x = 140
	new_btn.pressed.connect(_show_new_tank_dialog)
	header.add_child(new_btn)

	# Tank grid
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	_populate_grid()

func _populate_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()

	var tank_ids = SaveManager.get_all_tank_ids()
	var active_wp = SaveManager.get_active_wallpaper_tank_id()

	for tank_id in tank_ids:
		var tank_data = SaveManager.get_tank(tank_id)
		grid.add_child(_create_tank_card(tank_id, tank_data, tank_id == active_wp))

func _create_tank_card(tank_id: String, tank_data: Dictionary, is_wallpaper: bool) -> PanelContainer:
	var tank_type: String = tank_data.get("type", "freshwater")
	var type_cfg = TankConfig.get_tank_type_data(tank_type)
	var border_clr = UITheme.BORDER_ACTIVE if is_wallpaper else UITheme.BORDER

	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 220)

	var card_style = UITheme.make_panel_style(UITheme.BG_CARD, border_clr, 12)
	if is_wallpaper:
		card_style.border_width_left = 2
		card_style.border_width_right = 2
		card_style.border_width_top = 2
		card_style.border_width_bottom = 2
	card.add_theme_stylebox_override("panel", card_style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	# Color preview bar (represents tank type)
	var preview = ColorRect.new()
	preview.custom_minimum_size = Vector2(0, 70)
	preview.color = type_cfg.get("card_color", Color(0.1, 0.2, 0.15))
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(preview)

	# Wallpaper badge overlay on preview
	if is_wallpaper:
		var badge = UITheme.make_label("ACTIVE WALLPAPER", 10, Color(0.3, 0.8, 0.4))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		preview.add_child(badge)
		badge.anchors_preset = Control.PRESET_BOTTOM_WIDE
		badge.offset_top = -18

	# Tank name
	var name_label = UITheme.make_heading(tank_data.get("name", "Unnamed Tank"), 18)
	vbox.add_child(name_label)

	# Info row: type + fish count
	var info_row = HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 12)
	vbox.add_child(info_row)

	var type_label = UITheme.make_label(type_cfg.get("label", "Tank"), 12, UITheme.TEXT_SECONDARY)
	info_row.add_child(type_label)

	var fish_count = tank_data.get("fish", []).size()
	var fish_label = UITheme.make_label(str(fish_count) + " fish", 12, UITheme.TEXT_SECONDARY)
	info_row.add_child(fish_label)

	# Button row
	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var edit_btn = UITheme.make_button("Edit", UITheme.BTN_PRIMARY, 34)
	edit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_btn.pressed.connect(_on_edit_tank.bind(tank_id))
	btn_row.add_child(edit_btn)

	if not is_wallpaper:
		var wp_btn = UITheme.make_button("Set as Wallpaper", UITheme.BTN_PURPLE, 34)
		wp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wp_btn.pressed.connect(_on_set_wallpaper.bind(tank_id))
		btn_row.add_child(wp_btn)
	else:
		var stop_btn = UITheme.make_button("Stop Wallpaper", UITheme.BTN_DANGER, 34)
		stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stop_btn.pressed.connect(_on_stop_wallpaper)
		btn_row.add_child(stop_btn)

	return card

func _on_edit_tank(tank_id: String) -> void:
	var app_ui = get_parent().get_parent()
	if app_ui.has_method("navigate_to_editor"):
		app_ui.navigate_to_editor(tank_id)

func _on_set_wallpaper(tank_id: String) -> void:
	var app_controller = get_tree().root.get_node_or_null("Main")
	if app_controller and app_controller.has_method("switch_to_wallpaper"):
		app_controller.switch_to_wallpaper(tank_id)

func _on_stop_wallpaper() -> void:
	SaveManager.set_active_wallpaper_tank("")
	_build_ui()

# ── New Tank Dialog ──

func _show_new_tank_dialog() -> void:
	if new_tank_dialog:
		new_tank_dialog.queue_free()

	# Overlay
	var overlay = ColorRect.new()
	overlay.name = "DialogOverlay"
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.anchors_preset = Control.PRESET_FULL_RECT
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var center = CenterContainer.new()
	center.anchors_preset = Control.PRESET_FULL_RECT
	overlay.add_child(center)

	new_tank_dialog = PanelContainer.new()
	new_tank_dialog.custom_minimum_size = Vector2(400, 300)
	new_tank_dialog.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_ACTIVE, 12))
	center.add_child(new_tank_dialog)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	new_tank_dialog.add_child(vbox)

	vbox.add_child(UITheme.make_heading("Create New Tank", 20))

	# Name input
	vbox.add_child(UITheme.make_label("Tank Name", 13, UITheme.TEXT_SECONDARY))
	var name_input = LineEdit.new()
	name_input.name = "TankNameInput"
	name_input.placeholder_text = "My Awesome Tank"
	name_input.custom_minimum_size = Vector2(0, 36)
	name_input.add_theme_font_size_override("font_size", 14)
	var input_style = StyleBoxFlat.new()
	input_style.bg_color = Color(0.05, 0.08, 0.14)
	input_style.border_color = UITheme.BORDER
	input_style.border_width_left = 1
	input_style.border_width_right = 1
	input_style.border_width_top = 1
	input_style.border_width_bottom = 1
	input_style.corner_radius_top_left = 6
	input_style.corner_radius_top_right = 6
	input_style.corner_radius_bottom_left = 6
	input_style.corner_radius_bottom_right = 6
	input_style.content_margin_left = 10.0
	input_style.content_margin_right = 10.0
	name_input.add_theme_stylebox_override("normal", input_style)
	name_input.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	name_input.add_theme_color_override("font_placeholder_color", UITheme.TEXT_MUTED)
	vbox.add_child(name_input)

	# Tank type selection
	vbox.add_child(UITheme.make_label("Tank Type", 13, UITheme.TEXT_SECONDARY))

	var type_row = HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 12)
	vbox.add_child(type_row)

	var type_group = ButtonGroup.new()

	for type_id in TankConfig.TANK_TYPES:
		var type_data = TankConfig.TANK_TYPES[type_id]
		var radio = Button.new()
		radio.text = type_data["label"]
		radio.toggle_mode = true
		radio.button_group = type_group
		radio.name = "type_" + type_id
		radio.custom_minimum_size = Vector2(140, 40)
		radio.add_theme_font_size_override("font_size", 13)

		var style = StyleBoxFlat.new()
		style.bg_color = UITheme.BTN_SECONDARY
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6
		style.border_width_left = 1
		style.border_width_right = 1
		style.border_width_top = 1
		style.border_width_bottom = 1
		style.border_color = UITheme.BORDER
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		radio.add_theme_stylebox_override("normal", style)

		var pressed_s = style.duplicate()
		pressed_s.bg_color = UITheme.BTN_PRIMARY
		pressed_s.border_color = UITheme.BORDER_ACTIVE
		radio.add_theme_stylebox_override("pressed", pressed_s)

		var hover_s = style.duplicate()
		hover_s.bg_color = style.bg_color.lightened(0.1)
		radio.add_theme_stylebox_override("hover", hover_s)

		radio.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		radio.add_theme_color_override("font_pressed_color", UITheme.TEXT_PRIMARY)
		radio.mouse_filter = Control.MOUSE_FILTER_STOP

		if type_id == "freshwater":
			radio.button_pressed = true

		type_row.add_child(radio)

	# Buttons
	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var cancel_btn = UITheme.make_button("Cancel", UITheme.BTN_SECONDARY, 38)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(func(): overlay.queue_free(); new_tank_dialog = null)
	btn_row.add_child(cancel_btn)

	var create_btn = UITheme.make_button("Create", UITheme.BTN_SUCCESS, 38)
	create_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_btn.pressed.connect(func():
		var tank_name = name_input.text.strip_edges()
		if tank_name == "":
			tank_name = "New Tank"
		# Find selected type
		var selected_type = "freshwater"
		for btn in type_row.get_children():
			if btn is Button and btn.button_pressed:
				selected_type = btn.name.substr(5)  # remove "type_"
				break
		SaveManager.create_tank(tank_name, selected_type)
		overlay.queue_free()
		new_tank_dialog = null
		_build_ui()
	)
	btn_row.add_child(create_btn)
