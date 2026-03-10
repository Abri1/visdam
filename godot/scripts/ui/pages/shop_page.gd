extends Control

## Shop page — browse and purchase fish, decorations, and coin packs.

var current_tab: String = "fish"
var selected_item_id: String = ""
var selected_category: String = ""
var grid: GridContainer = null
var detail_panel: VBoxContainer = null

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

	# Left: tabs + grid
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 3.0
	left.add_theme_constant_override("separation", 0)
	root.add_child(left)

	_build_tab_bar(left)

	if current_tab == "coins":
		_build_coin_packs(left)
	else:
		_build_grid_area(left)

	# Right: detail sidebar
	if current_tab != "coins":
		_build_detail_sidebar(root)

	if current_tab != "coins":
		_populate_grid()
		if selected_item_id != "":
			_update_detail()

# ═══════════════════════════════════════════
#  TAB BAR
# ═══════════════════════════════════════════

func _build_tab_bar(parent: VBoxContainer) -> void:
	var bar = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 48)
	var style = StyleBoxFlat.new()
	style.bg_color = UITheme.BG_SURFACE
	style.border_color = UITheme.BORDER_SUBTLE
	style.border_width_bottom = 1
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	bar.add_theme_stylebox_override("panel", style)
	parent.add_child(bar)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	bar.add_child(hbox)

	_add_tab(hbox, "Fish", "fish")
	_add_tab(hbox, "Decorations", "decorations")
	_add_tab(hbox, "Coins", "coins")

func _add_tab(parent: HBoxContainer, text: String, tab_id: String) -> void:
	var accent = Color(0.85, 0.65, 0.2) if tab_id == "coins" else Color(0.3, 0.6, 0.85)
	var btn = UITheme.make_tab_button(text, tab_id == current_tab, accent)
	btn.pressed.connect(func(): current_tab = tab_id; selected_item_id = ""; _build_ui())
	parent.add_child(btn)

# ═══════════════════════════════════════════
#  GRID AREA
# ═══════════════════════════════════════════

func _build_grid_area(parent: VBoxContainer) -> void:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(margin)

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(grid)

func _populate_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()

	var items: Array[Dictionary] = []

	if current_tab == "fish":
		for fish_id in TankConfig.FISH_CATALOG:
			var data: Dictionary = TankConfig.FISH_CATALOG[fish_id]
			items.append({"id": fish_id, "data": data, "category": "fish"})
	elif current_tab == "decorations":
		for dec_id in TankConfig.DECORATION_CATALOG:
			var data: Dictionary = TankConfig.DECORATION_CATALOG[dec_id]
			items.append({"id": dec_id, "data": data, "category": "decoration"})

	if items.size() == 0:
		grid.add_child(UITheme.make_label("No items", 14, UITheme.TEXT_MUTED))
		return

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
	style.bg_color = Color(0.018, 0.032, 0.06)
	style.border_color = UITheme.GLASS_EDGE
	style.border_width_left = 1
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	sidebar.add_theme_stylebox_override("panel", style)
	parent.add_child(sidebar)

	detail_panel = VBoxContainer.new()
	detail_panel.add_theme_constant_override("separation", 12)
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

	# 3D preview
	# Skip detail 3D preview for FBX-packed items (too heavy to instantiate)
	var skip_preview = not is_fish and TankConfig.DECORATION_CATALOG.get(selected_item_id, {}).has("mesh_node")
	var model_path = "" if skip_preview else (ItemCards.get_fish_model_path(selected_item_id) if is_fish else ItemCards.get_deco_model_path(selected_item_id))
	if model_path != "":
		var tex = ItemCards.show_detail_model(model_path)
		if tex:
			var preview_frame = PanelContainer.new()
			preview_frame.custom_minimum_size = Vector2(0, 220)
			preview_frame.add_theme_stylebox_override("panel", UITheme.make_glass_panel(Color(0.012, 0.025, 0.05), 10))
			detail_panel.add_child(preview_frame)

			var img = TextureRect.new()
			img.texture = tex
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			img.custom_minimum_size = Vector2(0, 200)
			preview_frame.add_child(img)

	detail_panel.add_child(UITheme.make_heading(data.get("name", "?"), 20))

	var type_text = "Fish" if is_fish else "Decoration"
	detail_panel.add_child(UITheme.make_label(type_text, 11, UITheme.TEXT_MUTED))

	var desc = UITheme.make_label(data.get("desc", ""), 13, UITheme.TEXT_SECONDARY)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_panel.add_child(desc)

	# Tank compatibility
	var types: Array = data.get("tank_types", [])
	var compat_text = ""
	for t in types:
		if compat_text != "":
			compat_text += ", "
		compat_text += t.capitalize()
	detail_panel.add_child(UITheme.make_label("Works in: " + compat_text, 11, UITheme.TEXT_MUTED))

	var sp = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_child(sp)

	# Purchase area
	var owned = SaveManager.owns_fish(selected_item_id) if is_fish else SaveManager.owns_decoration(selected_item_id)
	if owned:
		var owned_box = PanelContainer.new()
		owned_box.add_theme_stylebox_override("panel", UITheme.make_glass_panel(Color(0.04, 0.12, 0.08, 0.8), 8))
		var owned_lbl = UITheme.make_label("Owned", 15, UITheme.TEXT_SUCCESS)
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owned_box.add_child(owned_lbl)
		detail_panel.add_child(owned_box)
	else:
		var price: int = data.get("price", 0)
		var can_afford = SaveManager.get_coins() >= price

		var price_lbl = UITheme.make_label(str(price) + " coins", 18, UITheme.TEXT_GOLD if can_afford else Color(0.5, 0.28, 0.28))
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail_panel.add_child(price_lbl)

		var buy_btn = UITheme.make_button("Buy Now", UITheme.ACCENT_SUCCESS if can_afford else UITheme.ACCENT_MUTED, 42)
		buy_btn.disabled = not can_afford
		buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_btn.pressed.connect(func(): _on_buy(selected_category, selected_item_id, price))
		detail_panel.add_child(buy_btn)

		if not can_afford:
			detail_panel.add_child(UITheme.make_label("Not enough coins", 10, Color(0.5, 0.28, 0.28)))

func _on_buy(category: String, item_id: String, price: int) -> void:
	if not SaveManager.spend_coins(price):
		return
	if category == "fish":
		SaveManager.unlock_fish(item_id)
	else:
		SaveManager.unlock_decoration(item_id)
	_build_ui()
	var app_ui = get_parent().get_parent()
	if app_ui and app_ui.has_method("_update_coins"):
		app_ui._update_coins()

# ═══════════════════════════════════════════
#  COIN PACKS
# ═══════════════════════════════════════════

func _build_coin_packs(parent: VBoxContainer) -> void:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(vbox)

	vbox.add_child(UITheme.make_heading("Coin Packs", 20))
	vbox.add_child(UITheme.make_label("Top up your coins to unlock more items", 13, UITheme.TEXT_SECONDARY))

	var coin_grid = GridContainer.new()
	coin_grid.columns = 3
	coin_grid.add_theme_constant_override("h_separation", 16)
	coin_grid.add_theme_constant_override("v_separation", 16)
	coin_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(coin_grid)

	var packs = [
		{"name": "Starter", "coins": 100, "bonus": "", "color": Color(0.1, 0.22, 0.4)},
		{"name": "Explorer", "coins": 300, "bonus": "+50", "color": Color(0.12, 0.26, 0.45)},
		{"name": "Collector", "coins": 500, "bonus": "+150", "color": Color(0.15, 0.3, 0.5)},
		{"name": "Aquarist", "coins": 1000, "bonus": "+400", "color": Color(0.24, 0.18, 0.4)},
		{"name": "Marine Master", "coins": 2500, "bonus": "+1200", "color": Color(0.35, 0.24, 0.1)},
		{"name": "Ocean King", "coins": 5000, "bonus": "+3000", "color": Color(0.45, 0.33, 0.06)},
	]

	for pack in packs:
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(230, 180)

		var card_style = UITheme.make_glass_panel(pack["color"].darkened(0.6), 10)
		card_style.border_color = Color(pack["color"].r + 0.1, pack["color"].g + 0.1, pack["color"].b + 0.1, 0.25)
		card_style.border_width_top = 2
		card.add_theme_stylebox_override("panel", card_style)

		# Hover
		var hover_style = card_style.duplicate()
		hover_style.border_color = Color(pack["color"].r + 0.2, pack["color"].g + 0.2, pack["color"].b + 0.2, 0.4)
		hover_style.shadow_color = Color(pack["color"].r, pack["color"].g, pack["color"].b, 0.15)
		hover_style.shadow_size = 8
		card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hover_style))
		card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", card_style))

		var cvbox = VBoxContainer.new()
		cvbox.add_theme_constant_override("separation", 8)
		cvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(cvbox)

		cvbox.add_child(UITheme.make_heading(pack["name"], 15))

		var coins_lbl = UITheme.make_label(str(pack["coins"]) + " Coins", 22, UITheme.TEXT_GOLD)
		coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvbox.add_child(coins_lbl)

		if pack["bonus"] != "":
			var bonus = UITheme.make_label(pack["bonus"] + " bonus", 11, UITheme.TEXT_SUCCESS)
			bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cvbox.add_child(bonus)

		var sp = Control.new()
		sp.custom_minimum_size = Vector2(0, 2)
		cvbox.add_child(sp)

		var total_coins: int = pack["coins"]
		if pack["bonus"] != "":
			var bonus_str: String = pack["bonus"].replace("+", "").strip_edges()
			if bonus_str.is_valid_int():
				total_coins += bonus_str.to_int()

		var btn = UITheme.make_button("Get Coins", pack["color"], 36)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func():
			SaveManager.add_coins(total_coins)
			_build_ui()
			var app_ui = get_parent().get_parent()
			if app_ui and app_ui.has_method("_update_coins"):
				app_ui._update_coins()
		)
		cvbox.add_child(btn)

		coin_grid.add_child(card)
