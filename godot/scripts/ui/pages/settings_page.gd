extends Control

## Settings page — app preferences.

func on_page_enter(_context: Dictionary = {}) -> void:
	_build_ui()

func on_page_leave() -> void:
	pass

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	var margin = MarginContainer.new()
	margin.anchors_preset = Control.PRESET_FULL_RECT
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 20)
	vbox.custom_minimum_size = Vector2(500, 0)
	margin.add_child(vbox)

	vbox.add_child(UITheme.make_heading("Settings", 26))
	vbox.add_child(UITheme.make_separator())

	# ── Performance ──
	vbox.add_child(UITheme.make_label("Performance", 16, Color(0.5, 0.7, 0.9)))

	var perf_row = HBoxContainer.new()
	perf_row.add_theme_constant_override("separation", 10)
	vbox.add_child(perf_row)

	var perf_group = ButtonGroup.new()
	for mode_name in ["Full (60fps)", "Reduced (30fps)", "Minimal (15fps)"]:
		var btn = UITheme.make_button(mode_name, UITheme.BTN_SECONDARY, 36)
		btn.toggle_mode = true
		btn.button_group = perf_group
		if mode_name.begins_with("Full"):
			btn.button_pressed = true
		btn.pressed.connect(_on_perf_changed.bind(mode_name))
		perf_row.add_child(btn)

	vbox.add_child(UITheme.make_separator())

	# ── About ──
	vbox.add_child(UITheme.make_label("About", 16, Color(0.5, 0.7, 0.9)))
	vbox.add_child(UITheme.make_label("Desktop Aquarium v0.1", 13, UITheme.TEXT_SECONDARY))
	vbox.add_child(UITheme.make_label("Built with Godot 4.6.1", 12, UITheme.TEXT_MUTED))

func _on_perf_changed(mode_name: String) -> void:
	if mode_name.begins_with("Full"):
		GameManager.set_performance_mode(GameManager.PerformanceMode.FULL)
	elif mode_name.begins_with("Reduced"):
		GameManager.set_performance_mode(GameManager.PerformanceMode.REDUCED)
	else:
		GameManager.set_performance_mode(GameManager.PerformanceMode.MINIMAL)
