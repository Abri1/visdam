extends Control

## Tank Editor — floating glass frame over background, TANK PROPERTIES card,
## horizontal item tray at bottom. Background aquarium is managed by AppUI.

const CYBER_BLUE := Color(0.2,  0.667, 1.0,  1.0)   # #33aaff
const CYBER_GOLD := Color(1.0,  0.8,   0.0,  1.0)   # #ffcc00

var selected_tank_id: String = ""
var current_tab: String = "fish"

# UI refs
var items_hbox: HBoxContainer = null
var properties_card: PanelContainer = null

func _ready() -> void:
	pass  # on_page_enter drives setup

func on_page_enter(context: Dictionary) -> void:
	selected_tank_id = context.get("tank_id", "")
	if selected_tank_id == "":
		var ids = SaveManager.get_all_tank_ids()
		if ids.size() > 0:
			selected_tank_id = ids[0]
	# Push tank to background
	var app_ui = _get_app_ui()
	if app_ui and app_ui.has_method("set_background_tank"):
		app_ui.bg_tank_id = ""  # force reload with correct tank
		app_ui.set_background_tank(selected_tank_id)
	_build_ui()

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()
	items_hbox = null
	properties_card = null

	# ── Back button — top left ──
	_build_back_button()

	# ── Center glass tank frame ──
	_build_glass_frame()

	# ── TANK PROPERTIES card — top right ──
	_build_properties_card()

	# ── Bottom item tray ──
	_build_bottom_tray()

	# Populate items
	_populate_items()

# ═══════════════════════════════════════════
#  BACK BUTTON
# ═══════════════════════════════════════════

func _build_back_button() -> void:
	var btn = Button.new()
	btn.text = "← MY TANKS"
	btn.anchor_left = 0.0
	btn.anchor_right = 0.0
	btn.anchor_top = 0.0
	btn.anchor_bottom = 0.0
	btn.offset_left = 16
	btn.offset_right = 148
	btn.offset_top = 16
	btn.offset_bottom = 42
	btn.grow_horizontal = Control.GROW_DIRECTION_END

	btn.add_theme_font_size_override("font_size", 11)
	if UITheme.font_semibold:
		btn.add_theme_font_override("font", UITheme.font_semibold)
	btn.add_theme_color_override("font_color", Color(0.4, 0.75, 0.95))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var n = StyleBoxFlat.new()
	n.bg_color = Color(0.04, 0.08, 0.15, 0.75)
	n.border_color = Color(0.3, 0.6, 0.85, 0.4)
	n.set_border_width_all(1)
	n.set_corner_radius_all(6)
	n.content_margin_left = 12.0
	n.content_margin_right = 12.0
	btn.add_theme_stylebox_override("normal", n)
	var h = n.duplicate()
	h.bg_color = Color(0.06, 0.13, 0.24, 0.9)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", n)

	btn.pressed.connect(func():
		var app_ui = _get_app_ui()
		if app_ui and app_ui.has_method("navigate_to_edit"):
			app_ui.navigate_to_edit()
	)
	add_child(btn)

# ═══════════════════════════════════════════
#  GLASS FRAME — centered decorative border
# ═══════════════════════════════════════════

func _build_glass_frame() -> void:
	# Fills the screen minus room for top controls and bottom tray
	var area = MarginContainer.new()
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.add_theme_constant_override("margin_left", 20)
	area.add_theme_constant_override("margin_right", 20)
	area.add_theme_constant_override("margin_top", 55)
	area.add_theme_constant_override("margin_bottom", 225)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(area)

	var arc = AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.alignment_horizontal = AspectRatioContainer.ALIGNMENT_CENTER
	arc.alignment_vertical = AspectRatioContainer.ALIGNMENT_CENTER
	arc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(arc)

	# Outer glow border
	var outer = PanelContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer_style = StyleBoxFlat.new()
	outer_style.bg_color = Color(0, 0, 0, 0)
	outer_style.border_color = Color(0.3, 0.7, 1.0, 0.45)
	outer_style.set_border_width_all(2)
	outer_style.set_corner_radius_all(4)
	outer_style.shadow_color = Color(0.15, 0.5, 0.9, 0.25)
	outer_style.shadow_size = 12
	outer_style.content_margin_left = 0.0
	outer_style.content_margin_right = 0.0
	outer_style.content_margin_top = 0.0
	outer_style.content_margin_bottom = 0.0
	outer.add_theme_stylebox_override("panel", outer_style)
	arc.add_child(outer)

	# Tank name label — top left of frame
	if selected_tank_id != "":
		var data = SaveManager.get_tank(selected_tank_id)
		var name_lbl = UITheme.make_heading(data.get("name", ""), 13)
		name_lbl.anchor_left = 0.0
		name_lbl.anchor_top = 0.0
		name_lbl.offset_left = 10
		name_lbl.offset_top = 6
		name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		name_lbl.add_theme_constant_override("shadow_offset_x", 1)
		name_lbl.add_theme_constant_override("shadow_offset_y", 1)
		outer.add_child(name_lbl)

	# Active badge
	if selected_tank_id == SaveManager.get_active_wallpaper_tank_id():
		var badge = UITheme.make_label("● ACTIVE", 9, UITheme.TEXT_SUCCESS)
		badge.anchor_left = 0.0
		badge.anchor_top = 0.0
		badge.offset_left = 10
		badge.offset_top = 24
		badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		badge.add_theme_constant_override("shadow_offset_x", 1)
		badge.add_theme_constant_override("shadow_offset_y", 1)
		outer.add_child(badge)

	# Corner accent lines (decorative)
	_add_corner_accents(outer)

func _add_corner_accents(parent: Control) -> void:
	var corner_color = Color(0.3, 0.75, 1.0, 0.6)
	var thickness = 2
	var length = 24

	# Top-left
	_add_accent_rect(parent, 0, 0, length, thickness, corner_color)
	_add_accent_rect(parent, 0, 0, thickness, length, corner_color)
	# Top-right
	_add_accent_rect(parent, 1.0, 0, -length, thickness, corner_color)
	_add_accent_rect(parent, 1.0, 0, -thickness, length, corner_color)
	# Bottom-left
	_add_accent_rect(parent, 0, 1.0, length, -thickness, corner_color)
	_add_accent_rect(parent, 0, 1.0, thickness, -length, corner_color)
	# Bottom-right
	_add_accent_rect(parent, 1.0, 1.0, -length, -thickness, corner_color)
	_add_accent_rect(parent, 1.0, 1.0, -thickness, -length, corner_color)

func _add_accent_rect(parent: Control, anchor_x: float, anchor_y: float, w: int, h: int, color: Color) -> void:
	var r = ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = anchor_x
	r.anchor_right = anchor_x
	r.anchor_top = anchor_y
	r.anchor_bottom = anchor_y
	if w > 0:
		r.offset_left = 0
		r.offset_right = w
	else:
		r.offset_left = w
		r.offset_right = 0
	if h > 0:
		r.offset_top = 0
		r.offset_bottom = h
	else:
		r.offset_top = h
		r.offset_bottom = 0
	parent.add_child(r)

# ═══════════════════════════════════════════
#  TANK PROPERTIES CARD — top right
# ═══════════════════════════════════════════

func _build_properties_card() -> void:
	properties_card = PanelContainer.new()
	properties_card.anchor_left   = 1.0
	properties_card.anchor_right  = 1.0
	properties_card.anchor_top    = 0.0
	properties_card.anchor_bottom = 0.0
	properties_card.offset_left   = -270
	properties_card.offset_right  = -16
	properties_card.offset_top    = 16
	properties_card.offset_bottom = 158
	properties_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	var style = StyleBoxFlat.new()
	style.bg_color     = Color(0.03, 0.06, 0.11, 0.88)
	style.border_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.4)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left   = 16.0
	style.content_margin_right  = 16.0
	style.content_margin_top    = 13.0
	style.content_margin_bottom = 13.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size  = 10
	properties_card.add_theme_stylebox_override("panel", style)
	add_child(properties_card)

	_refresh_properties_card()

func _refresh_properties_card() -> void:
	if properties_card == null:
		return
	for child in properties_card.get_children():
		child.queue_free()

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	properties_card.add_child(vbox)

	var heading = Label.new()
	heading.text = "TANK PROPERTIES"
	heading.add_theme_font_size_override("font_size", 10)
	heading.add_theme_color_override("font_color", CYBER_BLUE.lightened(0.2))
	if UITheme.font_bold:
		heading.add_theme_font_override("font", UITheme.font_bold)
	vbox.add_child(heading)

	var sep = ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.3, 0.65, 0.9, 0.3)
	vbox.add_child(sep)

	if selected_tank_id == "":
		vbox.add_child(UITheme.make_label("No tank selected", 11, UITheme.TEXT_MUTED))
		return

	var data = SaveManager.get_tank(selected_tank_id)
	var fish_arr: Array = data.get("fish", [])
	var deco_arr: Array = data.get("placed_decorations", [])
	var tank_type: String = data.get("type", "freshwater").to_upper()
	var max_fish: int = TankConfig.TANK_TYPES.get(data.get("type", "freshwater"), {}).get("max_fish", 20)
	var max_deco: int = 15

	_add_prop_row(vbox, "SIZE:", tank_type, UITheme.TEXT_GOLD)
	_add_prop_row(vbox, "LOAD:", str(fish_arr.size()) + "/" + str(max_fish) + " FISH", Color(0.3, 0.75, 1.0))
	_add_prop_row(vbox, "DECOR:", str(deco_arr.size()) + "/" + str(max_deco) + " ITEMS", Color(0.3, 0.75, 1.0))

	var sep2 = ColorRect.new()
	sep2.custom_minimum_size = Vector2(0, 1)
	sep2.color = Color(0.3, 0.65, 0.9, 0.2)
	vbox.add_child(sep2)

	# Set as wallpaper button
	var is_wp = (selected_tank_id == SaveManager.get_active_wallpaper_tank_id())
	if not is_wp:
		var wp_btn = _make_prop_btn("Set as Wallpaper", UITheme.ACCENT_TEAL)
		wp_btn.pressed.connect(func():
			SaveManager.set_active_wallpaper_tank(selected_tank_id)
			_refresh_properties_card()
		)
		vbox.add_child(wp_btn)

func _add_prop_row(parent: VBoxContainer, label_text: String, value_text: String, value_color: Color) -> void:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var lbl = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	if UITheme.font_regular:
		lbl.add_theme_font_override("font", UITheme.font_regular)
	row.add_child(lbl)

	var val = Label.new()
	val.text = value_text
	val.add_theme_font_size_override("font_size", 11)
	val.add_theme_color_override("font_color", value_color)
	if UITheme.font_semibold:
		val.add_theme_font_override("font", UITheme.font_semibold)
	row.add_child(val)

func _make_prop_btn(text: String, color: Color) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 28)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 10)
	if UITheme.font_medium:
		btn.add_theme_font_override("font", UITheme.font_medium)
	btn.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var n = StyleBoxFlat.new()
	n.bg_color = color
	n.set_corner_radius_all(6)
	n.content_margin_left = 8.0
	n.content_margin_right = 8.0
	btn.add_theme_stylebox_override("normal", n)
	var h = n.duplicate()
	h.bg_color = color.lightened(0.1)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", n)
	return btn

# ═══════════════════════════════════════════
#  BOTTOM ITEM TRAY
# ═══════════════════════════════════════════

func _build_bottom_tray() -> void:
	# Outer anchor wrapper
	var tray_anchor = Control.new()
	tray_anchor.anchor_left   = 0.5
	tray_anchor.anchor_right  = 0.5
	tray_anchor.anchor_top    = 1.0
	tray_anchor.anchor_bottom = 1.0
	tray_anchor.offset_left   = -430
	tray_anchor.offset_right  = 430
	tray_anchor.offset_top    = -225
	tray_anchor.offset_bottom = -18
	tray_anchor.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tray_anchor.grow_vertical   = Control.GROW_DIRECTION_BEGIN
	add_child(tray_anchor)

	# ── Blur background layer ──
	var blur_rect = ColorRect.new()
	blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur_shader = load("res://assets/shaders/ui_glass_blur.gdshader")
	if blur_shader:
		var bmat = ShaderMaterial.new()
		bmat.shader = blur_shader
		blur_rect.material = bmat
	else:
		blur_rect.color = Color(0.03, 0.06, 0.1, 0.85)
	tray_anchor.add_child(blur_rect)

	# ── Glass border panel on top ──
	var tray = PanelContainer.new()
	tray.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tray_style = StyleBoxFlat.new()
	tray_style.bg_color     = Color(0, 0, 0, 0)   # transparent — blur layer shows
	tray_style.border_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.35)
	tray_style.set_border_width_all(1)
	tray_style.set_corner_radius_all(14)
	tray_style.content_margin_left   = 16.0
	tray_style.content_margin_right  = 16.0
	tray_style.content_margin_top    = 12.0
	tray_style.content_margin_bottom = 12.0
	tray.add_theme_stylebox_override("panel", tray_style)
	tray_anchor.add_child(tray)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	tray.add_child(vbox)

	# ── Tab bar ──
	_build_tab_bar(vbox)

	# ── Horizontal scroll item row ──
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode   = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size    = Vector2(0, 116)
	scroll.size_flags_horizontal  = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	items_hbox = HBoxContainer.new()
	items_hbox.add_theme_constant_override("separation", 10)
	items_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scroll.add_child(items_hbox)

func _build_tab_bar(parent: VBoxContainer) -> void:
	var tab_row = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(tab_row)

	var tabs = [["FISH", "fish"], ["DECOR", "decorations"], ["SUBSTRATE", "substrate"], ["LIGHTING", "tank"]]
	for tab_data in tabs:
		var btn = _make_tab_button(tab_data[0], tab_data[1])
		tab_row.add_child(btn)

func _make_tab_button(text: String, tab_id: String) -> Button:
	var is_active = (tab_id == current_tab)
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(110, 32)
	btn.add_theme_font_size_override("font_size", 10)
	if UITheme.font_semibold:
		btn.add_theme_font_override("font", UITheme.font_semibold)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var n = StyleBoxFlat.new()
	n.set_corner_radius_all(16)
	n.content_margin_left  = 16.0
	n.content_margin_right = 16.0
	n.set_border_width_all(1)
	if is_active:
		n.bg_color     = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.18)
		n.border_color = CYBER_BLUE
	else:
		n.bg_color     = Color(0, 0, 0, 0)
		n.border_color = Color(0.25, 0.38, 0.52, 0.55)
	btn.add_theme_stylebox_override("normal", n)

	var h = n.duplicate()
	if not is_active:
		h.bg_color     = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.07)
		h.border_color = Color(CYBER_BLUE.r, CYBER_BLUE.g, CYBER_BLUE.b, 0.6)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", CYBER_BLUE if is_active else Color(0.5, 0.62, 0.75))

	btn.pressed.connect(func():
		current_tab = tab_id
		_build_ui()
	)
	return btn

# ═══════════════════════════════════════════
#  ITEM POPULATION
# ═══════════════════════════════════════════

func _populate_items() -> void:
	if items_hbox == null:
		return
	for child in items_hbox.get_children():
		child.queue_free()

	if selected_tank_id == "":
		items_hbox.add_child(UITheme.make_label("No tank selected", 12, UITheme.TEXT_MUTED))
		return

	var data = SaveManager.get_tank(selected_tank_id)
	var tank_type: String = data.get("type", "freshwater")

	match current_tab:
		"fish":
			_populate_fish(data, tank_type)
		"decorations":
			_populate_decos(data, tank_type)
		"substrate":
			# Substrate — future feature placeholder
			var hint = UITheme.make_label("Substrate coming soon", 12, UITheme.TEXT_MUTED)
			items_hbox.add_child(hint)
		"tank":
			_populate_lighting(data)

func _populate_fish(data: Dictionary, tank_type: String) -> void:
	var fish_array: Array = data.get("fish", [])
	for i in range(fish_array.size()):
		var fish = fish_array[i]
		var ftype: String = fish["type"]
		var cat = TankConfig.FISH_CATALOG.get(ftype, {})
		items_hbox.add_child(_make_item_card(ftype, cat, "fish", fish.get("name", ftype), i))
	_add_add_item_card("fish", tank_type)

func _populate_decos(data: Dictionary, tank_type: String) -> void:
	var decos: Array = data.get("placed_decorations", [])
	for i in range(decos.size()):
		var dec = decos[i]
		var base_id = _get_deco_base_id(dec)
		var cat = TankConfig.DECORATION_CATALOG.get(base_id, {})
		items_hbox.add_child(_make_item_card(base_id, cat, "decoration", cat.get("name", base_id), i))
	_add_add_item_card("decoration", tank_type)

func _populate_lighting(data: Dictionary) -> void:
	var settings: Dictionary = data.get("settings", {})
	# Lighting controls as horizontal cards
	items_hbox.add_child(_make_slider_card("Bubbles", 0.05, 0.5, settings.get("bubble_rate", 0.15), 0.01,
		func(v): _save_setting("bubble_rate", v)))
	items_hbox.add_child(_make_slider_card("Fog", 0.0, 0.08, settings.get("fog_density", 0.025), 0.005,
		func(v): _save_setting("fog_density", v)))
	items_hbox.add_child(_make_slider_card("Light", 0.1, 2.0, settings.get("light_intensity", 1.0), 0.05,
		func(v): _save_setting("light_intensity", v)))

	var sep = ColorRect.new()
	sep.custom_minimum_size = Vector2(1, 0)
	sep.color = UITheme.GLASS_EDGE
	items_hbox.add_child(sep)

	var del_btn = UITheme.make_button("Delete Tank", UITheme.ACCENT_DANGER, 34)
	del_btn.custom_minimum_size = Vector2(130, 0)
	del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	del_btn.pressed.connect(_on_delete_tank)
	items_hbox.add_child(del_btn)

func _make_item_card(item_id: String, data: Dictionary, category: String, display_name: String, index: int) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(100, 110)

	var n_style = StyleBoxFlat.new()
	n_style.bg_color = Color(0.05, 0.1, 0.17, 0.85)
	n_style.border_color = Color(0.25, 0.5, 0.75, 0.35)
	n_style.set_border_width_all(1)
	n_style.set_corner_radius_all(10)
	n_style.content_margin_left = 8.0
	n_style.content_margin_right = 8.0
	n_style.content_margin_top = 8.0
	n_style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", n_style)

	var h_style = n_style.duplicate()
	h_style.bg_color = Color(0.08, 0.16, 0.28, 0.95)
	h_style.border_color = Color(0.3, 0.65, 1.0, 0.7)
	card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", h_style))
	card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", n_style))

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	# Thumbnail
	var thumb_frame = PanelContainer.new()
	thumb_frame.custom_minimum_size = Vector2(64, 64)
	var ts = StyleBoxFlat.new()
	ts.bg_color = Color(0.02, 0.04, 0.08)
	ts.set_corner_radius_all(6)
	ts.content_margin_left = 0.0
	ts.content_margin_right = 0.0
	ts.content_margin_top = 0.0
	ts.content_margin_bottom = 0.0
	thumb_frame.add_theme_stylebox_override("panel", ts)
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
		img.custom_minimum_size = Vector2(64, 64)
		img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		thumb_frame.add_child(img)

	# Name
	var name_lbl = Label.new()
	name_lbl.text = display_name.to_upper()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 8)
	name_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	if UITheme.font_semibold:
		name_lbl.add_theme_font_override("font", UITheme.font_semibold)
	name_lbl.clip_text = true
	vbox.add_child(name_lbl)

	# Remove button
	var rm = Button.new()
	rm.text = "✕"
	rm.custom_minimum_size = Vector2(20, 20)
	rm.anchor_right = 1.0
	rm.anchor_bottom = 0.0
	rm.offset_right = 0
	rm.offset_top = 0
	rm.offset_bottom = 20
	rm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rm.add_theme_font_size_override("font_size", 9)
	rm.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	var rm_n = StyleBoxFlat.new()
	rm_n.bg_color = Color(0, 0, 0, 0)
	rm.add_theme_stylebox_override("normal", rm_n)
	rm.add_theme_stylebox_override("hover", rm_n)
	rm.add_theme_stylebox_override("focus", rm_n)
	if category == "fish":
		rm.pressed.connect(_on_remove_fish.bind(index))
	else:
		rm.pressed.connect(_on_remove_decoration.bind(index))
	card.add_child(rm)

	return card

func _add_add_item_card(category: String, tank_type: String) -> void:
	var available: Array = []
	if category == "fish":
		for fid in TankConfig.get_fish_for_tank_type(tank_type):
			if SaveManager.owns_fish(fid):
				available.append(fid)
	else:
		for did in TankConfig.get_decorations_for_tank_type(tank_type):
			if SaveManager.owns_decoration(did):
				available.append(did)

	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(120, 110)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.07, 0.12, 0.7)
	style.border_color = UITheme.BORDER_SUCCESS
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	if available.size() > 0:
		var opt = OptionButton.new()
		opt.custom_minimum_size = Vector2(100, 26)
		opt.add_theme_font_size_override("font_size", 10)
		if UITheme.font_regular:
			opt.add_theme_font_override("font", UITheme.font_regular)
		for iid in available:
			var cat = TankConfig.FISH_CATALOG.get(iid, {}) if category == "fish" else TankConfig.DECORATION_CATALOG.get(iid, {})
			opt.add_item(cat.get("name", iid))
			opt.set_item_metadata(opt.item_count - 1, iid)
		vbox.add_child(opt)

		var add_btn = UITheme.make_button("+ Add", UITheme.ACCENT_SUCCESS, 26)
		add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_btn.add_theme_font_size_override("font_size", 10)
		if category == "fish":
			add_btn.pressed.connect(_on_add_fish.bind(opt))
		else:
			add_btn.pressed.connect(_on_add_decoration.bind(opt))
		vbox.add_child(add_btn)
	else:
		vbox.add_child(UITheme.make_label("Visit Shop", 10, UITheme.TEXT_MUTED))
		vbox.add_child(UITheme.make_label("to buy more", 10, UITheme.TEXT_MUTED))

	items_hbox.add_child(card)

func _make_slider_card(label_text: String, min_val: float, max_val: float, default_val: float, step: float, callback: Callable) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(160, 110)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.17, 0.85)
	style.border_color = Color(0.25, 0.5, 0.75, 0.3)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var lbl_row = HBoxContainer.new()
	vbox.add_child(lbl_row)
	lbl_row.add_child(UITheme.make_label(label_text, 11, UITheme.TEXT_SECONDARY))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_row.add_child(sp)
	var val_lbl = UITheme.make_label(str(snapped(default_val, step)), 10, UITheme.TEXT_MUTED)
	lbl_row.add_child(val_lbl)

	var slider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.value = default_val
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(callback)
	slider.value_changed.connect(func(v): val_lbl.text = str(snapped(v, step)))
	vbox.add_child(slider)

	return card

# ═══════════════════════════════════════════
#  CALLBACKS
# ═══════════════════════════════════════════

func _on_add_fish(option: OptionButton) -> void:
	var idx = option.selected
	if idx < 0: return
	var fish_id: String = option.get_item_metadata(idx)
	var data = SaveManager.get_tank(selected_tank_id)
	var arr: Array = data.get("fish", [])
	arr.append({"type": fish_id, "name": TankConfig.get_random_fish_name()})
	data["fish"] = arr
	SaveManager.update_tank(selected_tank_id, data)
	_reload_background()
	_build_ui()

func _on_remove_fish(index: int) -> void:
	var data = SaveManager.get_tank(selected_tank_id)
	var arr: Array = data.get("fish", [])
	if index < 0 or index >= arr.size(): return
	arr.remove_at(index)
	data["fish"] = arr
	SaveManager.update_tank(selected_tank_id, data)
	_reload_background()
	_build_ui()

func _on_add_decoration(option: OptionButton) -> void:
	var idx = option.selected
	if idx < 0: return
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
	_reload_background()
	_build_ui()

func _on_remove_decoration(index: int) -> void:
	var data = SaveManager.get_tank(selected_tank_id)
	var decos: Array = data.get("placed_decorations", [])
	if index < 0 or index >= decos.size(): return
	decos.remove_at(index)
	data["placed_decorations"] = decos
	SaveManager.update_tank(selected_tank_id, data)
	_reload_background()
	_build_ui()

func _save_setting(key: String, value: float) -> void:
	var data = SaveManager.get_tank(selected_tank_id)
	if not data.has("settings"):
		data["settings"] = {}
	data["settings"][key] = value
	SaveManager.update_tank(selected_tank_id, data)
	# Apply to background aquarium
	var app_ui = _get_app_ui()
	if app_ui == null or not is_instance_valid(app_ui.bg_aquarium):
		return
	var aq = app_ui.bg_aquarium
	if key == "bubble_rate":
		var s = aq.get_node_or_null("BubbleSpawner")
		if s: s.bubble_rate = value
	elif key == "fog_density":
		var tank_env = aq.get_node_or_null("TankEnvironment")
		if tank_env:
			var wenv = tank_env.get_node_or_null("WorldEnvironment")
			if wenv and wenv.environment:
				wenv.environment.volumetric_fog_density = value
	elif key == "light_intensity":
		_apply_light_intensity(aq, value)

func _apply_light_intensity(aq: Node, multiplier: float) -> void:
	const BASE := {"SunLight": 1.2, "TankTopLight": 2.2, "CausticLight": 0.7, "FillLight": 0.35, "RimLight": 0.25}
	for light_name in BASE:
		var light = aq.get_node_or_null(light_name)
		if light:
			light.light_energy = BASE[light_name] * multiplier

func _on_delete_tank() -> void:
	SaveManager.delete_tank(selected_tank_id)
	selected_tank_id = ""
	var app_ui = _get_app_ui()
	if app_ui and app_ui.has_method("navigate_to_edit"):
		app_ui.navigate_to_edit()

func _reload_background() -> void:
	var app_ui = _get_app_ui()
	if app_ui and app_ui.has_method("set_background_tank"):
		app_ui.bg_tank_id = ""
		app_ui.set_background_tank(selected_tank_id)

func _get_app_ui() -> Node:
	var node = get_parent()
	while node != null:
		if node.has_method("set_background_tank"):
			return node
		node = node.get_parent()
	return null

func _get_deco_base_id(dec: Dictionary) -> String:
	var dec_id_raw: String = dec.get("id", "")
	for k in TankConfig.DECORATION_CATALOG:
		if dec_id_raw.begins_with(k):
			return k
	var dec_type: String = dec.get("type", "")
	for k in TankConfig.DECORATION_CATALOG:
		if k.begins_with(dec_type):
			return k
	return dec_id_raw.split("_")[0]
