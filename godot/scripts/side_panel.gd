extends CanvasLayer

## Slide-out side panel UI — hover near the right edge to reveal.
## Contains feed, tap, fish management, and settings controls.

var panel: PanelContainer = null
var is_visible: bool = false
var panel_width: float = 280.0
var hover_zone_width: float = 20.0
var slide_speed: float = 8.0
var target_x: float = 0.0

var fish_list_container: VBoxContainer = null
var coins_display: Label = null

func _ready() -> void:
	layer = 50
	_build_ui()

var _coins_refresh_timer: float = 0.0

func _process(delta: float) -> void:
	if panel == null:
		return

	# Refresh coin display every 5 seconds
	_coins_refresh_timer += delta
	if _coins_refresh_timer >= 5.0:
		_coins_refresh_timer = 0.0
		_update_coins_display()

	var mouse_pos = panel.get_global_mouse_position()
	var screen_size = get_viewport().get_visible_rect().size

	# Show when mouse near right edge or over panel
	var should_show = mouse_pos.x >= screen_size.x - hover_zone_width
	if is_visible and mouse_pos.x >= screen_size.x - panel_width - 10.0:
		should_show = true

	is_visible = should_show
	target_x = screen_size.x - panel_width if is_visible else screen_size.x + 5.0
	panel.position.x = lerp(panel.position.x, target_x, slide_speed * delta)
	panel.size = Vector2(panel_width, screen_size.y)

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.name = "SidePanel"

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.18, 0.88)
	style.border_color = Color(0.2, 0.4, 0.6, 0.5)
	style.border_width_left = 2
	style.corner_radius_top_left = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", style)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	# ── Title + Coins ──
	var title_row = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	vbox.add_child(title_row)

	var title = Label.new()
	title.text = "Aquarium"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)

	coins_display = Label.new()
	coins_display.add_theme_font_size_override("font_size", 14)
	coins_display.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	title_row.add_child(coins_display)
	_update_coins_display()

	_add_separator(vbox)

	# ── Quick Actions ──
	_add_section_label(vbox, "Actions")

	var feed_btn = _create_button("Feed Fish", Color(0.15, 0.4, 0.25))
	feed_btn.pressed.connect(_on_feed_pressed)
	vbox.add_child(feed_btn)

	var tap_btn = _create_button("Tap Glass", Color(0.2, 0.3, 0.5))
	tap_btn.pressed.connect(_on_tap_pressed)
	vbox.add_child(tap_btn)

	var shop_btn = _create_button("Shop", Color(0.35, 0.25, 0.5))
	shop_btn.pressed.connect(_on_shop_pressed)
	vbox.add_child(shop_btn)

	_add_separator(vbox)

	# ── Fish ──
	_add_section_label(vbox, "Fish")

	fish_list_container = VBoxContainer.new()
	fish_list_container.add_theme_constant_override("separation", 4)
	vbox.add_child(fish_list_container)

	var add_fish_btn = _create_button("+ Add Fish", Color(0.15, 0.3, 0.45))
	add_fish_btn.pressed.connect(_on_add_fish_pressed)
	vbox.add_child(add_fish_btn)

	_add_separator(vbox)

	# ── Settings ──
	_add_section_label(vbox, "Settings")
	vbox.add_child(_create_slider_row("Bubbles", 0.05, 0.5, 0.15, _on_bubble_rate_changed))
	vbox.add_child(_create_slider_row("Fog", 0.0, 0.08, 0.025, _on_fog_changed))

	# Start off-screen
	var screen_size = get_viewport().get_visible_rect().size
	panel.position = Vector2(screen_size.x + 5.0, 0)
	panel.size = Vector2(panel_width, screen_size.y)

	add_child(panel)
	call_deferred("_refresh_fish_list")

func _add_section_label(parent: VBoxContainer, text: String) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.5, 0.7, 0.9))
	parent.add_child(label)

func _create_button(text: String, color: Color) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 38)

	var normal = StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	btn.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = color.lightened(0.2)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed = normal.duplicate()
	pressed.bg_color = color.darkened(0.15)
	btn.add_theme_stylebox_override("pressed", pressed)

	var focus = normal.duplicate()
	focus.border_color = Color(0.4, 0.6, 0.9, 0.6)
	focus.border_width_left = 2
	focus.border_width_right = 2
	focus.border_width_top = 2
	focus.border_width_bottom = 2
	btn.add_theme_stylebox_override("focus", focus)

	btn.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	btn.add_theme_font_size_override("font_size", 14)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	return btn

func _create_slider_row(label_text: String, min_val: float, max_val: float, default_val: float, callback: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(60, 0)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.6, 0.75, 0.85))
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

func _add_separator(parent: VBoxContainer) -> void:
	var sep = HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	parent.add_child(sep)

func _refresh_fish_list() -> void:
	if fish_list_container == null:
		return
	for child in fish_list_container.get_children():
		child.queue_free()

	var aquarium = _get_aquarium()
	if aquarium == null:
		return

	for fish in aquarium.fish_container.get_children():
		var label = Label.new()
		label.text = "  " + fish.fish_name + " — " + fish.fish_type
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.7, 0.8, 0.9))
		fish_list_container.add_child(label)

func _get_aquarium() -> Node:
	var main = get_tree().root.get_node_or_null("Main")
	if main:
		return main.get_node_or_null("Aquarium")
	return null

# ── Callbacks ──

func _on_feed_pressed() -> void:
	TrayController.feed_requested.emit()

func _on_tap_pressed() -> void:
	TrayController.tap_requested.emit()

func _on_shop_pressed() -> void:
	var shop = get_tree().root.get_node_or_null("Main/ShopPanel")
	if shop:
		shop.open_shop()
		shop.shop_closed.connect(_on_shop_closed, CONNECT_ONE_SHOT)

func _on_shop_closed() -> void:
	_update_coins_display()
	call_deferred("_refresh_fish_list")

func _update_coins_display() -> void:
	if coins_display == null:
		return
	var coins = SaveManager.aquarium_data.get("coins", 0)
	coins_display.text = str(int(coins)) + " coins"

func _on_add_fish_pressed() -> void:
	var aquarium = _get_aquarium()
	if aquarium == null:
		return
	var types = aquarium.fish_types
	var type = types[randi() % types.size()]
	var names = ["Bubbles", "Finn", "Coral", "Pearl", "Flash", "Ripple", "Sunny", "Shadow", "Ziggy", "Drift"]
	var fish_name = names[randi() % names.size()]
	aquarium.spawn_fish(type, fish_name)

	var fish_array = SaveManager.aquarium_data.get("fish", [])
	fish_array.append({"type": type, "name": fish_name})
	SaveManager.aquarium_data["fish"] = fish_array
	SaveManager.save_data()
	call_deferred("_refresh_fish_list")

func _on_bubble_rate_changed(value: float) -> void:
	var aquarium = _get_aquarium()
	if aquarium == null:
		return
	var spawner = aquarium.get_node_or_null("BubbleSpawner")
	if spawner:
		spawner.bubble_rate = value

func _on_fog_changed(value: float) -> void:
	var aquarium = _get_aquarium()
	if aquarium == null:
		return
	var tank_env = aquarium.get_node_or_null("TankEnvironment")
	if tank_env == null:
		return
	var world_env = tank_env.get_node_or_null("WorldEnvironment")
	if world_env and world_env.environment:
		world_env.environment.volumetric_fog_density = value
