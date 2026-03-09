extends Control

## Premium page — exclusive items and coin top-up.

var current_tab: String = "coins"

func _ready() -> void:
	_build_ui()

func on_page_enter(_context: Dictionary = {}) -> void:
	_build_ui()

# ═══════════════════════════════════════════
#  MAIN LAYOUT
# ═══════════════════════════════════════════

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	var root = VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	_build_tab_bar(root)
	_build_content(root)

func _build_tab_bar(parent: VBoxContainer) -> void:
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
	bar.add_child(hbox)

	_add_tab(hbox, "Coin Packs", "coins")
	_add_tab(hbox, "Premium Items", "premium")

func _add_tab(parent: HBoxContainer, text: String, tab_id: String) -> void:
	var active = (tab_id == current_tab)
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(110, 36)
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
		style.border_color = Color(0.8, 0.6, 0.2)
	btn.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	hover.bg_color = Color(0.08, 0.14, 0.24)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", UITheme.TEXT_GOLD if active else UITheme.TEXT_SECONDARY)

	btn.pressed.connect(func(): current_tab = tab_id; _build_ui())
	parent.add_child(btn)

# ═══════════════════════════════════════════
#  CONTENT
# ═══════════════════════════════════════════

func _build_content(parent: VBoxContainer) -> void:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(margin)

	if current_tab == "coins":
		_build_coin_packs(margin)
	else:
		_build_premium_items(margin)

func _build_coin_packs(parent: MarginContainer) -> void:
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(vbox)

	vbox.add_child(UITheme.make_heading("Coin Packs", 20))
	vbox.add_child(UITheme.make_label("Top up your coins to unlock more fish and decorations", 12, UITheme.TEXT_SECONDARY))

	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	var packs = [
		{"name": "Starter", "coins": 100, "bonus": "", "color": Color(0.15, 0.3, 0.5)},
		{"name": "Explorer", "coins": 300, "bonus": "+50 bonus", "color": Color(0.2, 0.35, 0.55)},
		{"name": "Collector", "coins": 500, "bonus": "+150 bonus", "color": Color(0.25, 0.4, 0.6)},
		{"name": "Aquarist", "coins": 1000, "bonus": "+400 bonus", "color": Color(0.35, 0.25, 0.5)},
		{"name": "Marine Master", "coins": 2500, "bonus": "+1200 bonus", "color": Color(0.5, 0.35, 0.15)},
		{"name": "Ocean King", "coins": 5000, "bonus": "+3000 bonus", "color": Color(0.6, 0.45, 0.1)},
	]

	for pack in packs:
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 180)
		var card_style = UITheme.make_panel_style(pack["color"].darkened(0.6), pack["color"].darkened(0.2), 10)
		card_style.border_width_left = 2
		card_style.border_width_right = 2
		card_style.border_width_top = 2
		card_style.border_width_bottom = 2
		card.add_theme_stylebox_override("panel", card_style)

		var cvbox = VBoxContainer.new()
		cvbox.add_theme_constant_override("separation", 8)
		cvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(cvbox)

		cvbox.add_child(UITheme.make_heading(pack["name"], 16))

		var coins_lbl = UITheme.make_label(str(pack["coins"]) + " Coins", 22, UITheme.TEXT_GOLD)
		coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvbox.add_child(coins_lbl)

		if pack["bonus"] != "":
			var bonus = UITheme.make_label(pack["bonus"], 11, Color(0.4, 0.8, 0.4))
			bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cvbox.add_child(bonus)

		var sp = Control.new()
		sp.custom_minimum_size = Vector2(0, 4)
		cvbox.add_child(sp)

		var total_coins: int = pack["coins"]
		# Parse bonus
		if pack["bonus"] != "":
			var bonus_str: String = pack["bonus"].replace("+", "").replace(" bonus", "").strip_edges()
			if bonus_str.is_valid_int():
				total_coins += bonus_str.to_int()

		var btn = UITheme.make_button("Get Coins", pack["color"], 36)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func():
			SaveManager.add_coins(total_coins)
			_build_ui()
			# Update nav bar coins
			var app_ui = get_parent().get_parent()
			if app_ui and app_ui.has_method("_update_coins"):
				app_ui._update_coins()
		)
		cvbox.add_child(btn)

		grid.add_child(card)

func _build_premium_items(parent: MarginContainer) -> void:
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(vbox)

	vbox.add_child(UITheme.make_heading("Premium Items", 20))
	vbox.add_child(UITheme.make_label("Exclusive items coming soon!", 14, UITheme.TEXT_SECONDARY))

	# Placeholder
	var placeholder = PanelContainer.new()
	placeholder.custom_minimum_size = Vector2(0, 200)
	var pstyle = UITheme.make_panel_style(Color(0.04, 0.07, 0.12), Color(0.15, 0.25, 0.4, 0.3), 10)
	placeholder.add_theme_stylebox_override("panel", pstyle)
	vbox.add_child(placeholder)

	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	placeholder.add_child(center)

	var coming = VBoxContainer.new()
	coming.add_theme_constant_override("separation", 8)
	center.add_child(coming)

	var icon = UITheme.make_label("Coming Soon", 18, UITheme.TEXT_GOLD)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coming.add_child(icon)

	var desc = UITheme.make_label("Premium fish, rare decorations, and exclusive tank themes", 12, UITheme.TEXT_MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coming.add_child(desc)
