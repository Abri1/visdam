extends Control

## Settings page — app preferences, performance, wallpaper config, about.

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
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	scroll.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 28)
	vbox.custom_minimum_size = Vector2(500, 0)
	margin.add_child(vbox)

	vbox.add_child(UITheme.make_heading("Settings", 22))

	# ── Performance ──
	_build_section(vbox, "Performance", func(section: VBoxContainer):
		section.add_child(UITheme.make_label("Choose a performance mode based on your system", 12, UITheme.TEXT_MUTED))

		var perf_row = HBoxContainer.new()
		perf_row.add_theme_constant_override("separation", 8)
		section.add_child(perf_row)

		var perf_group = ButtonGroup.new()
		for mode in [["Full (60fps)", "Full"], ["Reduced (30fps)", "Reduced"], ["Minimal (15fps)", "Minimal"]]:
			var btn = UITheme.make_button(mode[0], UITheme.ACCENT_MUTED, 36)
			btn.toggle_mode = true
			btn.button_group = perf_group
			if mode[1] == "Full":
				btn.button_pressed = true
			btn.pressed.connect(_on_perf_changed.bind(mode[1]))
			perf_row.add_child(btn)
	)

	# ── Wallpaper ──
	_build_section(vbox, "Wallpaper", func(section: VBoxContainer):
		var active_id = SaveManager.get_active_wallpaper_tank_id()
		if active_id != "":
			var data = SaveManager.get_tank(active_id)
			section.add_child(UITheme.make_label("Active: " + data.get("name", "Unknown"), 13, UITheme.TEXT_SECONDARY))
		else:
			section.add_child(UITheme.make_label("No wallpaper tank set", 13, UITheme.TEXT_MUTED))

		section.add_child(UITheme.make_label("Use the Design page to set a tank as your wallpaper", 11, UITheme.TEXT_MUTED))
	)

	# ── Display ──
	_build_section(vbox, "Display", func(section: VBoxContainer):
		section.add_child(UITheme.make_label("Resolution: " + str(get_viewport().get_visible_rect().size), 12, UITheme.TEXT_SECONDARY))

		var gpu = RenderingServer.get_video_adapter_name()
		section.add_child(UITheme.make_label("GPU: " + gpu, 12, UITheme.TEXT_SECONDARY))
	)

	# ── About ──
	_build_section(vbox, "About", func(section: VBoxContainer):
		section.add_child(UITheme.make_label("Desktop Aquarium v0.1", 13, UITheme.TEXT_SECONDARY))
		section.add_child(UITheme.make_label("Built with Godot 4.6.1", 12, UITheme.TEXT_MUTED))
		section.add_child(UITheme.make_label("A serene desktop wallpaper experience", 12, UITheme.TEXT_MUTED))
	)

func _build_section(parent: VBoxContainer, title: String, builder: Callable) -> void:
	var section_panel = PanelContainer.new()
	section_panel.add_theme_stylebox_override("panel", UITheme.make_glass_panel(UITheme.BG_ELEVATED, 10))
	parent.add_child(section_panel)

	var section = VBoxContainer.new()
	section.add_theme_constant_override("separation", 12)
	section_panel.add_child(section)

	section.add_child(UITheme.make_heading(title, 16))
	builder.call(section)

func _on_perf_changed(mode_name: String) -> void:
	if mode_name == "Full":
		GameManager.set_performance_mode(GameManager.PerformanceMode.FULL)
	elif mode_name == "Reduced":
		GameManager.set_performance_mode(GameManager.PerformanceMode.REDUCED)
	else:
		GameManager.set_performance_mode(GameManager.PerformanceMode.MINIMAL)
