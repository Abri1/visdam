extends Control

## Collection page — view all owned tanks, fish, and decorations.

func _ready() -> void:
	_build_ui()

func on_page_enter(_context: Dictionary = {}) -> void:
	_build_ui()

func on_page_leave() -> void:
	pass

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	var scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 28)
	margin.add_child(vbox)

	# ── Tanks Section ──
	_build_tanks_section(vbox)

	# ── Fish Section ──
	_build_fish_section(vbox)

	# ── Decorations Section ──
	_build_deco_section(vbox)

# ═══════════════════════════════════════════
#  TANKS
# ═══════════════════════════════════════════

func _build_tanks_section(parent: VBoxContainer) -> void:
	var tank_ids = SaveManager.get_all_tank_ids()

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	parent.add_child(header)

	header.add_child(UITheme.make_heading("Tanks", 18))
	header.add_child(UITheme.make_label("(" + str(tank_ids.size()) + ")", 14, UITheme.TEXT_MUTED))

	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(sp)

	var new_btn = UITheme.make_button("+ New Tank", UITheme.ACCENT_SUCCESS, 32)
	new_btn.add_theme_font_size_override("font_size", 11)
	new_btn.pressed.connect(_show_new_tank_dialog)
	header.add_child(new_btn)

	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(grid)

	var active_wp = SaveManager.get_active_wallpaper_tank_id()

	for tank_id in tank_ids:
		var data = SaveManager.get_tank(tank_id)
		var is_active = (tank_id == active_wp)

		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(280, 140)
		var card_style = UITheme.make_glass_panel(UITheme.BG_ELEVATED, 10)
		if is_active:
			card_style.border_color = UITheme.BORDER_ACTIVE
			card_style.border_width_top = 2
		card.add_theme_stylebox_override("panel", card_style)

		# Hover
		var hover_style = UITheme.make_glass_panel_hover(UITheme.BG_HOVER, 10)
		if is_active:
			hover_style.border_color = UITheme.BORDER_ACTIVE
		card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hover_style))
		card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", card_style))

		var cvbox = VBoxContainer.new()
		cvbox.add_theme_constant_override("separation", 8)
		card.add_child(cvbox)

		# Tank name
		cvbox.add_child(UITheme.make_heading(data.get("name", "Tank"), 16))

		# Info row
		var info = HBoxContainer.new()
		info.add_theme_constant_override("separation", 12)
		cvbox.add_child(info)

		var type_cfg = TankConfig.get_tank_type_data(data.get("type", "freshwater"))
		info.add_child(UITheme.make_label(type_cfg.get("label", ""), 11, UITheme.TEXT_SECONDARY))

		var fish_count = data.get("fish", []).size()
		info.add_child(UITheme.make_label(str(fish_count) + " fish", 11, UITheme.TEXT_SECONDARY))

		var deco_count = data.get("placed_decorations", []).size()
		info.add_child(UITheme.make_label(str(deco_count) + " decor", 11, UITheme.TEXT_MUTED))

		if is_active:
			cvbox.add_child(UITheme.make_label("Active Wallpaper", 10, UITheme.TEXT_SUCCESS))

		# Edit button
		var edit_btn = UITheme.make_button("Open in Designer", UITheme.ACCENT_PRIMARY, 30)
		edit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit_btn.add_theme_font_size_override("font_size", 11)
		edit_btn.pressed.connect(_on_open_tank.bind(tank_id))
		cvbox.add_child(edit_btn)

		grid.add_child(card)

# ═══════════════════════════════════════════
#  FISH
# ═══════════════════════════════════════════

func _build_fish_section(parent: VBoxContainer) -> void:
	var owned_fish = SaveManager.get_owned_fish() if SaveManager.has_method("get_owned_fish") else _get_owned_fish_fallback()

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	parent.add_child(header)

	header.add_child(UITheme.make_heading("Fish", 18))
	header.add_child(UITheme.make_label("(" + str(owned_fish.size()) + " owned)", 14, UITheme.TEXT_MUTED))

	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(grid)

	for fish_id in TankConfig.FISH_CATALOG:
		var data = TankConfig.FISH_CATALOG[fish_id]
		var owned = fish_id in owned_fish

		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(150, 130)

		var card_style = UITheme.make_glass_panel(UITheme.BG_ELEVATED if owned else Color(0.03, 0.04, 0.07), 8)
		if not owned:
			card_style.border_color = Color(0.08, 0.12, 0.18, 0.15)
		card_style.content_margin_left = 8.0
		card_style.content_margin_right = 8.0
		card_style.content_margin_top = 8.0
		card_style.content_margin_bottom = 8.0
		card.add_theme_stylebox_override("panel", card_style)

		if owned:
			var hover_style = UITheme.make_glass_panel_hover(UITheme.BG_HOVER, 8)
			hover_style.content_margin_left = 8.0
			hover_style.content_margin_right = 8.0
			hover_style.content_margin_top = 8.0
			hover_style.content_margin_bottom = 8.0
			card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hover_style))
			card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", card_style))

		var cvbox = VBoxContainer.new()
		cvbox.add_theme_constant_override("separation", 4)
		card.add_child(cvbox)

		# Thumbnail
		var thumb = PanelContainer.new()
		thumb.custom_minimum_size = Vector2(0, 65)
		var tstyle = StyleBoxFlat.new()
		tstyle.bg_color = Color(0.015, 0.03, 0.05)
		tstyle.set_corner_radius_all(6)
		thumb.add_theme_stylebox_override("panel", tstyle)
		cvbox.add_child(thumb)

		var tex = ItemCards.get_fish_thumb(fish_id)
		if tex:
			var img = TextureRect.new()
			img.texture = tex
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			img.custom_minimum_size = Vector2(0, 58)
			if not owned:
				img.modulate = Color(0.4, 0.4, 0.4, 0.5)
			thumb.add_child(img)

		var name_lbl = UITheme.make_label(data.get("name", fish_id), 11,
			UITheme.TEXT_PRIMARY if owned else UITheme.TEXT_MUTED)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvbox.add_child(name_lbl)

		if not owned:
			var lock_lbl = UITheme.make_label("Locked", 9, UITheme.TEXT_MUTED)
			lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cvbox.add_child(lock_lbl)

		grid.add_child(card)

# ═══════════════════════════════════════════
#  DECORATIONS
# ═══════════════════════════════════════════

func _build_deco_section(parent: VBoxContainer) -> void:
	var owned_decos = SaveManager.get_owned_decorations() if SaveManager.has_method("get_owned_decorations") else _get_owned_decos_fallback()

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	parent.add_child(header)

	header.add_child(UITheme.make_heading("Decorations", 18))
	header.add_child(UITheme.make_label("(" + str(owned_decos.size()) + " owned)", 14, UITheme.TEXT_MUTED))

	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(grid)

	for dec_id in TankConfig.DECORATION_CATALOG:
		var data = TankConfig.DECORATION_CATALOG[dec_id]
		var owned = dec_id in owned_decos

		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(150, 130)

		var card_style = UITheme.make_glass_panel(UITheme.BG_ELEVATED if owned else Color(0.03, 0.04, 0.07), 8)
		if not owned:
			card_style.border_color = Color(0.08, 0.12, 0.18, 0.15)
		card_style.content_margin_left = 8.0
		card_style.content_margin_right = 8.0
		card_style.content_margin_top = 8.0
		card_style.content_margin_bottom = 8.0
		card.add_theme_stylebox_override("panel", card_style)

		if owned:
			var hover_style = UITheme.make_glass_panel_hover(UITheme.BG_HOVER, 8)
			hover_style.content_margin_left = 8.0
			hover_style.content_margin_right = 8.0
			hover_style.content_margin_top = 8.0
			hover_style.content_margin_bottom = 8.0
			card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hover_style))
			card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", card_style))

		var cvbox = VBoxContainer.new()
		cvbox.add_theme_constant_override("separation", 4)
		card.add_child(cvbox)

		var thumb = PanelContainer.new()
		thumb.custom_minimum_size = Vector2(0, 65)
		var tstyle = StyleBoxFlat.new()
		tstyle.bg_color = Color(0.015, 0.03, 0.05)
		tstyle.set_corner_radius_all(6)
		thumb.add_theme_stylebox_override("panel", tstyle)
		cvbox.add_child(thumb)

		var tex = ItemCards.get_deco_thumb(dec_id)
		if tex:
			var img = TextureRect.new()
			img.texture = tex
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			img.custom_minimum_size = Vector2(0, 58)
			if not owned:
				img.modulate = Color(0.4, 0.4, 0.4, 0.5)
			thumb.add_child(img)

		var name_lbl = UITheme.make_label(data.get("name", dec_id), 11,
			UITheme.TEXT_PRIMARY if owned else UITheme.TEXT_MUTED)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvbox.add_child(name_lbl)

		if not owned:
			var lock_lbl = UITheme.make_label("Locked", 9, UITheme.TEXT_MUTED)
			lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cvbox.add_child(lock_lbl)

		grid.add_child(card)

# ═══════════════════════════════════════════
#  HELPERS
# ═══════════════════════════════════════════

func _get_owned_fish_fallback() -> Array:
	var owned: Array = []
	for fish_id in TankConfig.FISH_CATALOG:
		if SaveManager.owns_fish(fish_id):
			owned.append(fish_id)
	return owned

func _get_owned_decos_fallback() -> Array:
	var owned: Array = []
	for dec_id in TankConfig.DECORATION_CATALOG:
		if SaveManager.owns_decoration(dec_id):
			owned.append(dec_id)
	return owned

func _on_open_tank(tank_id: String) -> void:
	var app_ui = get_parent().get_parent()
	if app_ui.has_method("open_tank_editor"):
		app_ui.open_tank_editor(tank_id)
	elif app_ui.has_method("navigate_to_edit"):
		app_ui.navigate_to_edit()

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
	dialog.custom_minimum_size = Vector2(400, 280)
	dialog.add_theme_stylebox_override("panel", UITheme.make_glass_panel(
		Color(0.03, 0.055, 0.1, 0.98), 14))
	center.add_child(dialog)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	dialog.add_child(vbox)

	vbox.add_child(UITheme.make_heading("New Tank", 20))
	vbox.add_child(UITheme.make_label("Name", 12, UITheme.TEXT_SECONDARY))

	var name_input = LineEdit.new()
	name_input.placeholder_text = "My Tank"
	name_input.custom_minimum_size = Vector2(0, 36)
	name_input.add_theme_font_size_override("font_size", 14)
	if UITheme.font_regular:
		name_input.add_theme_font_override("font", UITheme.font_regular)
	var input_style = StyleBoxFlat.new()
	input_style.bg_color = Color(0.025, 0.04, 0.075)
	input_style.border_color = UITheme.GLASS_EDGE
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(8)
	input_style.content_margin_left = 12.0
	input_style.content_margin_right = 12.0
	name_input.add_theme_stylebox_override("normal", input_style)
	name_input.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	name_input.add_theme_color_override("font_placeholder_color", UITheme.TEXT_MUTED)
	vbox.add_child(name_input)

	vbox.add_child(UITheme.make_label("Type", 12, UITheme.TEXT_SECONDARY))

	var type_row = HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 10)
	vbox.add_child(type_row)

	var type_group = ButtonGroup.new()
	for type_id in TankConfig.TANK_TYPES:
		var cfg = TankConfig.TANK_TYPES[type_id]
		var btn = UITheme.make_button(cfg["label"], UITheme.ACCENT_MUTED, 36)
		btn.toggle_mode = true
		btn.button_group = type_group
		btn.name = type_id
		if type_id == "freshwater":
			btn.button_pressed = true
		type_row.add_child(btn)

	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var cancel_btn = UITheme.make_button("Cancel", UITheme.ACCENT_MUTED, 38)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(func(): overlay.queue_free())
	btn_row.add_child(cancel_btn)

	var create_btn = UITheme.make_button("Create", UITheme.ACCENT_SUCCESS, 38)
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
		SaveManager.create_tank(tname, sel_type)
		overlay.queue_free()
		_build_ui()
	)
	btn_row.add_child(create_btn)
