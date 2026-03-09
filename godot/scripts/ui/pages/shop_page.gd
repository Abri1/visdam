extends Control

## Shop page — browse and buy fish & decorations with grid layout and detail sidebar.

var current_tab: String = "all"
var filter_type: String = "all"
var selected_item_id: String = ""
var selected_category: String = ""
var grid: GridContainer = null
var detail_panel: VBoxContainer = null
var detail_thumb_rect: TextureRect = null

func _ready() -> void:
	_build_ui()

func on_page_enter(_context: Dictionary = {}) -> void:
	_build_ui()

func on_page_leave() -> void:
	pass

# ═══════════════════════════════════════════
#  MAIN LAYOUT
# ═══════════════════════════════════════════

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	var root = HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# ── Left: Grid area ──
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 3.0
	left.add_theme_constant_override("separation", 0)
	root.add_child(left)

	_build_category_bar(left)
	_build_grid_area(left)

	# ── Right: Detail sidebar ──
	_build_detail_sidebar(root)

	_populate_grid()
	if selected_item_id != "":
		_update_detail()

# ═══════════════════════════════════════════
#  CATEGORY FILTER BAR
# ═══════════════════════════════════════════

func _build_category_bar(parent: VBoxContainer) -> void:
	var bar = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 48)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.09)
	style.border_color = Color(0.1, 0.18, 0.3, 0.4)
	style.border_width_bottom = 1
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	bar.add_theme_stylebox_override("panel", style)
	parent.add_child(bar)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(hbox)

	# Category tabs
	_add_cat_tab(hbox, "All Items", "all")
	_add_cat_tab(hbox, "Fish", "fish")
	_add_cat_tab(hbox, "Decorations", "decorations")
	_add_cat_tab(hbox, "Sale", "sale")

	# Spacer
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp)

	# Water type filter
	var filter_lbl = UITheme.make_label("Filter:", 11, UITheme.TEXT_MUTED)
	hbox.add_child(filter_lbl)
	_add_filter_btn(hbox, "All", "all")
	_add_filter_btn(hbox, "Fresh", "freshwater")
	_add_filter_btn(hbox, "Salt", "saltwater")

func _add_cat_tab(parent: HBoxContainer, text: String, tab_id: String) -> void:
	var active = (tab_id == current_tab)
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(80, 36)
	btn.add_theme_font_size_override("font_size", 12)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.18, 0.3) if active else Color(0.04, 0.07, 0.12, 0.0)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	if active:
		style.border_width_bottom = 2
		style.border_color = Color(0.4, 0.7, 1.0)
	btn.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	hover.bg_color = Color(0.08, 0.14, 0.24)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY if active else UITheme.TEXT_SECONDARY)

	btn.pressed.connect(func(): current_tab = tab_id; _build_ui())
	parent.add_child(btn)

func _add_filter_btn(parent: HBoxContainer, text: String, filt: String) -> void:
	var active = (filt == filter_type)
	var btn = UITheme.make_button(text, UITheme.BTN_PRIMARY if active else UITheme.BTN_SECONDARY, 28)
	btn.custom_minimum_size = Vector2(50, 28)
	btn.add_theme_font_size_override("font_size", 10)
	btn.pressed.connect(func(): filter_type = filt; _build_ui())
	parent.add_child(btn)

# ═══════════════════════════════════════════
#  GRID AREA
# ═══════════════════════════════════════════

func _build_grid_area(parent: VBoxContainer) -> void:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var scroll_style = StyleBoxFlat.new()
	scroll_style.bg_color = Color(0.02, 0.035, 0.07)
	scroll_style.content_margin_left = 16.0
	scroll_style.content_margin_right = 16.0
	scroll_style.content_margin_top = 12.0
	scroll_style.content_margin_bottom = 12.0
	scroll.add_theme_stylebox_override("panel", scroll_style)
	parent.add_child(scroll)

	# Wrap in a margin
	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(margin)

	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(grid)

func _populate_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()

	var items: Array[Dictionary] = []

	# Collect items based on tab
	if current_tab == "all" or current_tab == "fish" or current_tab == "sale":
		for fish_id in TankConfig.FISH_CATALOG:
			var data: Dictionary = TankConfig.FISH_CATALOG[fish_id]
			if filter_type != "all" and filter_type not in data.get("tank_types", []):
				continue
			items.append({"id": fish_id, "data": data, "category": "fish"})

	if current_tab == "all" or current_tab == "decorations" or current_tab == "sale":
		for dec_id in TankConfig.DECORATION_CATALOG:
			var data: Dictionary = TankConfig.DECORATION_CATALOG[dec_id]
			if filter_type != "all" and filter_type not in data.get("tank_types", []):
				continue
			items.append({"id": dec_id, "data": data, "category": "decoration"})

	if items.size() == 0:
		var empty = UITheme.make_label("No items found", 14, UITheme.TEXT_MUTED)
		grid.add_child(empty)
		return

	# Auto-select first if none selected
	if selected_item_id == "" and items.size() > 0:
		selected_item_id = items[0]["id"]
		selected_category = items[0]["category"]

	for item in items:
		var iid: String = item["id"]
		var cat: String = item["category"]
		var owned = SaveManager.owns_fish(iid) if cat == "fish" else SaveManager.owns_decoration(iid)
		var card = ItemCards.make_item_card(iid, item["data"], cat, owned, iid == selected_item_id,
			func(): _select_item(iid, cat))
		grid.add_child(card)

func _select_item(item_id: String, category: String) -> void:
	selected_item_id = item_id
	selected_category = category
	_build_ui()

# ═══════════════════════════════════════════
#  DETAIL SIDEBAR
# ═══════════════════════════════════════════

func _build_detail_sidebar(parent: HBoxContainer) -> void:
	var sidebar = PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(300, 0)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.085)
	style.border_color = Color(0.1, 0.18, 0.3, 0.5)
	style.border_width_left = 1
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	sidebar.add_theme_stylebox_override("panel", style)
	parent.add_child(sidebar)

	detail_panel = VBoxContainer.new()
	detail_panel.add_theme_constant_override("separation", 10)
	sidebar.add_child(detail_panel)

func _update_detail() -> void:
	if detail_panel == null:
		return
	for child in detail_panel.get_children():
		child.queue_free()

	var data: Dictionary
	var is_fish = (selected_category == "fish")
	if is_fish:
		data = TankConfig.FISH_CATALOG.get(selected_item_id, {})
	else:
		data = TankConfig.DECORATION_CATALOG.get(selected_item_id, {})

	if data.is_empty():
		detail_panel.add_child(UITheme.make_label("Select an item", 14, UITheme.TEXT_MUTED))
		return

	# Large 3D preview
	var model_path = ItemCards.get_fish_model_path(selected_item_id) if is_fish else ItemCards.get_deco_model_path(selected_item_id)
	if model_path != "":
		var tex = ItemCards.show_detail_model(model_path)
		if tex:
			var preview_frame = PanelContainer.new()
			preview_frame.custom_minimum_size = Vector2(0, 220)
			var pstyle = StyleBoxFlat.new()
			pstyle.bg_color = Color(0.02, 0.04, 0.08)
			pstyle.corner_radius_top_left = 8
			pstyle.corner_radius_top_right = 8
			pstyle.corner_radius_bottom_left = 8
			pstyle.corner_radius_bottom_right = 8
			pstyle.border_color = Color(0.1, 0.18, 0.3, 0.3)
			pstyle.border_width_left = 1
			pstyle.border_width_right = 1
			pstyle.border_width_top = 1
			pstyle.border_width_bottom = 1
			preview_frame.add_theme_stylebox_override("panel", pstyle)
			detail_panel.add_child(preview_frame)

			var img = TextureRect.new()
			img.texture = tex
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			img.custom_minimum_size = Vector2(0, 200)
			preview_frame.add_child(img)

	# Item name
	detail_panel.add_child(UITheme.make_heading(data.get("name", "?"), 22))

	# Type tag
	var type_text = "Fish" if is_fish else "Decoration"
	detail_panel.add_child(UITheme.make_label(type_text, 11, UITheme.TEXT_MUTED))

	# Description
	detail_panel.add_child(UITheme.make_label(data.get("desc", ""), 13, UITheme.TEXT_SECONDARY))

	# Tank compatibility
	var types: Array = data.get("tank_types", [])
	var compat_text = ""
	for t in types:
		if compat_text != "":
			compat_text += ", "
		compat_text += t.capitalize()
	detail_panel.add_child(UITheme.make_label("Works in: " + compat_text, 11, UITheme.TEXT_MUTED))

	# Spacer
	var sp = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_child(sp)

	# Price + Buy
	var owned = SaveManager.owns_fish(selected_item_id) if is_fish else SaveManager.owns_decoration(selected_item_id)
	if owned:
		var owned_box = PanelContainer.new()
		var owned_style = UITheme.make_panel_style(Color(0.1, 0.2, 0.15, 0.8), Color(0.2, 0.5, 0.3, 0.5), 8)
		owned_box.add_theme_stylebox_override("panel", owned_style)
		var owned_lbl = UITheme.make_label("Owned", 16, Color(0.3, 0.75, 0.4))
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owned_box.add_child(owned_lbl)
		detail_panel.add_child(owned_box)
	else:
		var price: int = data.get("price", 0)
		var can_afford = SaveManager.get_coins() >= price

		var price_lbl = UITheme.make_label(str(price) + " coins", 18, UITheme.TEXT_GOLD if can_afford else Color(0.6, 0.3, 0.3))
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail_panel.add_child(price_lbl)

		var buy_btn = UITheme.make_button("Buy Now", UITheme.BTN_SUCCESS if can_afford else UITheme.BTN_SECONDARY, 42)
		buy_btn.disabled = not can_afford
		buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_btn.pressed.connect(func(): _on_buy(selected_category, selected_item_id, price))
		detail_panel.add_child(buy_btn)

		if not can_afford:
			detail_panel.add_child(UITheme.make_label("Not enough coins", 10, Color(0.6, 0.3, 0.3)))

func _on_buy(category: String, item_id: String, price: int) -> void:
	if not SaveManager.spend_coins(price):
		return
	if category == "fish":
		SaveManager.unlock_fish(item_id)
	else:
		SaveManager.unlock_decoration(item_id)
	_build_ui()
	# Update coins in nav bar
	var app_ui = get_parent().get_parent()
	if app_ui and app_ui.has_method("_update_coins"):
		app_ui._update_coins()
