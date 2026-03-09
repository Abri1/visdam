extends CanvasLayer

## Minimal slide-out panel for wallpaper mode — just feed & tap buttons.

var panel: PanelContainer = null
var is_visible: bool = false
var panel_width: float = 200.0
var hover_zone_width: float = 20.0
var slide_speed: float = 8.0
var target_x: float = 0.0

func _ready() -> void:
	layer = 50
	_build_ui()

func _process(delta: float) -> void:
	if panel == null:
		return

	var mouse_pos = panel.get_global_mouse_position()
	var screen_size = get_viewport().get_visible_rect().size

	var should_show = mouse_pos.x >= screen_size.x - hover_zone_width
	if is_visible and mouse_pos.x >= screen_size.x - panel_width - 10.0:
		should_show = true

	is_visible = should_show
	target_x = screen_size.x - panel_width if is_visible else screen_size.x + 5.0
	panel.position.x = lerp(panel.position.x, target_x, slide_speed * delta)
	panel.size = Vector2(panel_width, screen_size.y)

func _build_ui() -> void:
	panel = PanelContainer.new()

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.18, 0.85)
	style.border_color = Color(0.2, 0.4, 0.6, 0.5)
	style.border_width_left = 2
	style.corner_radius_top_left = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title = UITheme.make_label("Aquarium", 18, UITheme.TEXT_HEADING)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	vbox.add_child(UITheme.make_separator())

	var edit_btn = UITheme.make_button("Edit Tank", UITheme.BTN_PRIMARY)
	edit_btn.pressed.connect(_open_app)
	vbox.add_child(edit_btn)

	vbox.add_child(UITheme.make_separator())

	var feed_btn = UITheme.make_button("Feed Fish", UITheme.BTN_SUCCESS)
	feed_btn.pressed.connect(func(): TrayController.feed_requested.emit())
	vbox.add_child(feed_btn)

	var tap_btn = UITheme.make_button("Tap Glass", Color(0.2, 0.3, 0.5))
	tap_btn.pressed.connect(func(): TrayController.tap_requested.emit())
	vbox.add_child(tap_btn)

	var screen_size = get_viewport().get_visible_rect().size
	panel.position = Vector2(screen_size.x + 5.0, 0)
	panel.size = Vector2(panel_width, screen_size.y)

	add_child(panel)

func _open_app() -> void:
	## Launch the app UI as a separate process (non-wallpaper mode).
	var godot_path = OS.get_executable_path()
	var project_path = ProjectSettings.globalize_path("res://")
	OS.create_process(godot_path, ["--path", project_path])
