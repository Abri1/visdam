extends Control

## App UI — full-screen aquarium background, cyber-aquarium icon sidebar.

# ── Cyber palette ──
const CYBER_BLUE  := Color(0.2,   0.667, 1.0,  1.0)   # #33aaff
const CYBER_BG    := Color(0.02,  0.039, 0.059, 1.0)   # #050a0f
const CYBER_GOLD  := Color(1.0,   0.8,   0.0,  1.0)    # #ffcc00
const NAV_SEP     := Color(0.15,  0.35,  0.55, 0.45)
const NAV_WIDTH   := 88

var current_page: String = "my_tanks"
var page_container: Control = null
var nav_items: Dictionary = {}   # page_id -> {wrap, glow_bar, icon_lbl, text_lbl}
var gems_label: Label = null

# Background aquarium
var bg_viewport: SubViewport = null
var bg_aquarium: Node = null
var bg_tank_id: String = ""

func _ready() -> void:
	_build_shell()
	_switch_page("my_tanks")
	var active_id = SaveManager.get_active_wallpaper_tank_id()
	if active_id == "":
		var ids = SaveManager.get_all_tank_ids()
		if ids.size() > 0:
			active_id = ids[0]
	if active_id != "":
		set_background_tank(active_id)

func _build_shell() -> void:
	# ── Layer 0: full-screen aquarium SubViewport ──
	var bg_svc = SubViewportContainer.new()
	bg_svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_svc.stretch = true
	bg_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_svc)

	bg_viewport = SubViewport.new()
	bg_viewport.size = Vector2i(1920, 1080)
	bg_viewport.own_world_3d = true
	bg_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	bg_viewport.handle_input_locally = false
	bg_viewport.gui_disable_input = true
	bg_svc.add_child(bg_viewport)

	# ── Layer 1: subtle dark vignette ──
	var vignette = ColorRect.new()
	vignette.color = Color(0.01, 0.02, 0.04, 0.35)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	# ── Layer 2: UI ──
	var ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(ui)

	_build_side_nav(ui)

	page_container = Control.new()
	page_container.anchor_left  = 0.0
	page_container.anchor_right = 1.0
	page_container.anchor_top   = 0.0
	page_container.anchor_bottom = 1.0
	page_container.offset_left  = NAV_WIDTH
	page_container.mouse_filter = Control.MOUSE_FILTER_PASS
	ui.add_child(page_container)

# ═══════════════════════════════════════════
#  SIDE NAV — transparent glass, icon + label
# ═══════════════════════════════════════════

func _build_side_nav(parent: Control) -> void:
	# Transparent panel — only right separator visible
	var nav = PanelContainer.new()
	nav.anchor_right  = 0.0
	nav.anchor_bottom = 1.0
	nav.offset_right  = NAV_WIDTH
	nav.mouse_filter  = Control.MOUSE_FILTER_STOP

	var sep_style = StyleBoxFlat.new()
	sep_style.bg_color          = Color(0, 0, 0, 0)
	sep_style.border_color      = NAV_SEP
	sep_style.border_width_right = 1
	sep_style.content_margin_left   = 0.0
	sep_style.content_margin_right  = 0.0
	sep_style.content_margin_top    = 0.0
	sep_style.content_margin_bottom = 0.0
	nav.add_theme_stylebox_override("panel", sep_style)
	parent.add_child(nav)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(vbox)

	# Top spacer
	var sp_top = Control.new()
	sp_top.custom_minimum_size = Vector2(0, 28)
	vbox.add_child(sp_top)

	# Nav items
	_add_nav_item(vbox, "MY\nTANKS", "my_tanks")
	_add_nav_item(vbox, "SHOP",      "shop")
	_add_nav_item(vbox, "SETTINGS",  "settings")

	# Push currency to bottom
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	# Bottom separator
	var bot_sep = ColorRect.new()
	bot_sep.custom_minimum_size = Vector2(0, 1)
	bot_sep.color = NAV_SEP
	vbox.add_child(bot_sep)

	var sp_bot = Control.new()
	sp_bot.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(sp_bot)

	# Currency
	gems_label = _currency_lbl("GEMS: " + str(SaveManager.get_coins()), CYBER_BLUE.lightened(0.1))
	vbox.add_child(gems_label)
	vbox.add_child(_currency_lbl("GOLD: 50", CYBER_GOLD))

	var sp_bot2 = Control.new()
	sp_bot2.custom_minimum_size = Vector2(0, 14)
	vbox.add_child(sp_bot2)

func _currency_lbl(text: String, color: Color) -> Label:
	var lbl = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", color)
	if UITheme.font_semibold:
		lbl.add_theme_font_override("font", UITheme.font_semibold)
	return lbl

func _add_nav_item(parent: VBoxContainer, label_text: String, page_id: String) -> void:
	# Wrapper — full width, 72px tall, transparent bg, captures input
	var wrap = Control.new()
	wrap.custom_minimum_size = Vector2(NAV_WIDTH, 72)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(wrap)

	# Left glow bar (active indicator)
	var glow_bar = PanelContainer.new()
	glow_bar.anchor_top    = 0.0
	glow_bar.anchor_bottom = 1.0
	glow_bar.offset_right  = 3
	glow_bar.visible = false
	var glow_style = StyleBoxFlat.new()
	glow_style.bg_color      = CYBER_BLUE
	glow_style.shadow_color  = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.8)
	glow_style.shadow_size   = 8
	glow_style.shadow_offset = Vector2(2, 0)
	glow_bar.add_theme_stylebox_override("panel", glow_style)
	wrap.add_child(glow_bar)

	# Hover background (subtle tint, normally hidden)
	var hover_bg = ColorRect.new()
	hover_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hover_bg.color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.06)
	hover_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_bg.visible = false
	wrap.add_child(hover_bg)

	# Icon + label centered
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(center)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	# Icon — PNG TextureRect
	var icon_path_map: Dictionary = {
		"my_tanks": "res://assets/icons/nav_tanks.png",
		"shop":     "res://assets/icons/nav_shop.png",
		"settings": "res://assets/icons/nav_settings.png",
	}
	var icon_path: String = str(icon_path_map.get(page_id, ""))

	var icon_lbl = TextureRect.new()
	icon_lbl.custom_minimum_size = Vector2(28, 28)
	icon_lbl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_lbl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_lbl.modulate = Color(0.75, 0.85, 0.95)
	if icon_path != "":
		var abs_path: String = ProjectSettings.globalize_path(icon_path)
		var img := Image.new()
		if img.load(abs_path) == OK:
			icon_lbl.texture = ImageTexture.create_from_image(img)
	vbox.add_child(icon_lbl)

	var text_lbl = Label.new()
	text_lbl.text = label_text
	text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_lbl.add_theme_font_size_override("font_size", 7)
	if UITheme.font_semibold:
		text_lbl.add_theme_font_override("font", UITheme.font_semibold)
	text_lbl.add_theme_color_override("font_color", Color(0.55, 0.65, 0.75))
	vbox.add_child(text_lbl)

	# Input handling
	wrap.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_switch_page(page_id)
	)
	wrap.mouse_entered.connect(func():
		if not _is_nav_active(page_id):
			hover_bg.visible = true
	)
	wrap.mouse_exited.connect(func():
		hover_bg.visible = false
	)

	nav_items[page_id] = {
		"wrap": wrap,
		"glow_bar": glow_bar,
		"icon_lbl": icon_lbl,
		"text_lbl": text_lbl,
	}

func _is_nav_active(page_id: String) -> bool:
	return (page_id == current_page) or (page_id == "my_tanks" and current_page == "tank_editor")

func _update_nav_visuals() -> void:
	for id in nav_items:
		var item = nav_items[id]
		var active = _is_nav_active(id)
		item["glow_bar"].visible = active
		if active:
			item["icon_lbl"].modulate = CYBER_BLUE
			item["text_lbl"].add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
		else:
			item["icon_lbl"].modulate = Color(0.75, 0.85, 0.95)
			item["text_lbl"].add_theme_color_override("font_color", Color(0.45, 0.55, 0.65))

# ═══════════════════════════════════════════
#  PAGE ROUTING
# ═══════════════════════════════════════════

var _editor_context: Dictionary = {}

func open_tank_editor(tank_id: String) -> void:
	_editor_context = {"tank_id": tank_id}
	_switch_page("tank_editor")

func navigate_to_edit() -> void:
	_switch_page("my_tanks")

func _switch_page(page_id: String) -> void:
	current_page = page_id
	_update_nav_visuals()

	for child in page_container.get_children():
		child.queue_free()

	var page = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	match page_id:
		"my_tanks":
			page.set_script(load("res://scripts/ui/pages/my_tanks_page.gd"))
			page_container.add_child(page)
		"shop":
			page.set_script(load("res://scripts/ui/pages/shop_page.gd"))
			page_container.add_child(page)
			if page.has_method("on_page_enter"):
				page.on_page_enter({})
		"settings":
			page.set_script(load("res://scripts/ui/pages/settings_page.gd"))
			page_container.add_child(page)
			if page.has_method("on_page_enter"):
				page.on_page_enter({})
		"tank_editor":
			page.set_script(load("res://scripts/ui/pages/edit_page.gd"))
			page_container.add_child(page)
			if page.has_method("on_page_enter"):
				page.on_page_enter(_editor_context)

	_update_coins()

func _update_coins() -> void:
	if gems_label:
		gems_label.text = "GEMS: " + str(SaveManager.get_coins())

# ═══════════════════════════════════════════
#  BACKGROUND AQUARIUM
# ═══════════════════════════════════════════

func set_background_tank(tank_id: String) -> void:
	if tank_id == bg_tank_id and bg_aquarium != null:
		return
	bg_tank_id = tank_id
	if bg_aquarium:
		bg_aquarium.queue_free()
		bg_aquarium = null
	if tank_id == "":
		return
	var data = SaveManager.get_tank(tank_id)
	if data.is_empty():
		return
	var scene = load("res://scenes/aquarium_3d.tscn")
	if scene == null:
		return
	bg_aquarium = scene.instantiate()
	bg_viewport.add_child(bg_aquarium)
	bg_aquarium.load_tank(tank_id, data)
	var cam = bg_aquarium.get_node_or_null("Camera3D")
	if cam and "parallax_enabled" in cam:
		cam.parallax_enabled = true

func _on_start_wallpaper() -> void:
	var tank_id = SaveManager.get_active_wallpaper_tank_id()
	if tank_id == "":
		var ids = SaveManager.get_all_tank_ids()
		if ids.size() > 0:
			tank_id = ids[0]
	if tank_id == "":
		return
	var app = get_parent()
	if app.has_method("start_wallpaper"):
		app.start_wallpaper(tank_id)
