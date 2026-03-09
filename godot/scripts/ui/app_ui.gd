extends Control

## App UI — nav bar with three pages: Shop, Premium, and Edit.

var current_page: String = "edit"
var page_container: MarginContainer = null
var coins_label: Label = null
var nav_buttons: Dictionary = {}

func _ready() -> void:
	_build_shell()
	_switch_page("edit")

func _build_shell() -> void:
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Main layout
	var root_vbox = VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# ── Nav Bar ──
	_build_nav_bar(root_vbox)

	# ── Page area ──
	page_container = MarginContainer.new()
	page_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_container.add_theme_constant_override("margin_left", 0)
	page_container.add_theme_constant_override("margin_right", 0)
	page_container.add_theme_constant_override("margin_top", 0)
	page_container.add_theme_constant_override("margin_bottom", 0)
	root_vbox.add_child(page_container)

func _build_nav_bar(parent: VBoxContainer) -> void:
	var bar = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 50)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08)
	style.border_color = Color(0.1, 0.18, 0.3, 0.5)
	style.border_width_bottom = 1
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	bar.add_theme_stylebox_override("panel", style)
	parent.add_child(bar)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	bar.add_child(hbox)

	# Title
	var title = Label.new()
	title.text = "Desktop Aquarium"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.55, 0.72, 0.95))
	hbox.add_child(title)

	# Spacer
	var sp1 = Control.new()
	sp1.custom_minimum_size = Vector2(32, 0)
	hbox.add_child(sp1)

	# Nav tabs — use styled buttons
	_add_nav_tab(hbox, "Edit", "edit")
	_add_nav_tab(hbox, "Shop", "shop")
	_add_nav_tab(hbox, "Premium", "premium")

	# Right spacer
	var sp2 = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp2)

	# Coin display
	var coin_box = HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 6)
	hbox.add_child(coin_box)

	var coin_icon = Label.new()
	coin_icon.text = "Coins"
	coin_icon.add_theme_font_size_override("font_size", 12)
	coin_icon.add_theme_color_override("font_color", Color(0.7, 0.58, 0.2))
	coin_box.add_child(coin_icon)

	coins_label = Label.new()
	coins_label.text = str(SaveManager.get_coins())
	coins_label.add_theme_font_size_override("font_size", 15)
	coins_label.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
	coin_box.add_child(coins_label)

	# Spacer
	var sp3 = Control.new()
	sp3.custom_minimum_size = Vector2(20, 0)
	hbox.add_child(sp3)

	# Start Wallpaper button
	var wp_btn = UITheme.make_button("Start Wallpaper", UITheme.BTN_SUCCESS, 34)
	wp_btn.custom_minimum_size.x = 130
	wp_btn.add_theme_font_size_override("font_size", 12)
	wp_btn.pressed.connect(_on_start_wallpaper)
	hbox.add_child(wp_btn)

func _add_nav_tab(parent: HBoxContainer, text: String, page_id: String) -> void:
	var btn = UITheme.make_nav_button(text, page_id == current_page)
	btn.pressed.connect(_switch_page.bind(page_id))
	parent.add_child(btn)
	nav_buttons[page_id] = btn

var _editor_context: Dictionary = {}

func open_tank_editor(tank_id: String) -> void:
	_editor_context = {"tank_id": tank_id}
	_switch_page("tank_editor")

func navigate_to_edit() -> void:
	_switch_page("edit")

func _switch_page(page_id: String) -> void:
	current_page = page_id

	# Update tab highlights
	for id in nav_buttons:
		var btn: Button = nav_buttons[id]
		var active = (id == page_id)
		# Rebuild style for active state
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.2, 0.35) if active else Color(0.05, 0.08, 0.14, 0.0)
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6
		if active:
			style.border_width_bottom = 3
			style.border_color = Color(0.4, 0.7, 1.0)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY if active else UITheme.TEXT_SECONDARY)

	# Clear page area
	for child in page_container.get_children():
		child.queue_free()

	# Build page
	var page = Control.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL

	match page_id:
		"edit":
			page.set_script(load("res://scripts/ui/pages/edit_page.gd"))
			page_container.add_child(page)
		"shop":
			page.set_script(load("res://scripts/ui/pages/shop_page.gd"))
			page_container.add_child(page)
			if page.has_method("on_page_enter"):
				page.on_page_enter({})
		"premium":
			page.set_script(load("res://scripts/ui/pages/premium_page.gd"))
			page_container.add_child(page)
			if page.has_method("on_page_enter"):
				page.on_page_enter({})
		"tank_editor":
			page.set_script(load("res://scripts/ui/pages/tank_editor_page.gd"))
			page_container.add_child(page)
			if page.has_method("on_page_enter"):
				page.on_page_enter(_editor_context)

	_update_coins()

func _update_coins() -> void:
	if coins_label:
		coins_label.text = str(SaveManager.get_coins())

func _on_start_wallpaper() -> void:
	var tank_id = SaveManager.get_active_wallpaper_tank_id()
	if tank_id == "":
		var ids = SaveManager.get_all_tank_ids()
		if ids.size() > 0:
			tank_id = ids[0]
	if tank_id == "":
		return

	var app_controller = get_parent()
	if app_controller.has_method("start_wallpaper"):
		app_controller.start_wallpaper(tank_id)
