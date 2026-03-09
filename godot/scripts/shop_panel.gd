extends CanvasLayer

## Full-screen shop overlay — browse and buy fish & decorations.
## Opened via the Shop button in the side panel.

signal item_purchased(category: String, item_id: String)
signal shop_closed

var overlay: ColorRect = null
var shop_container: PanelContainer = null
var coins_label: Label = null
var grid: GridContainer = null
var current_tab: String = "fish"

# ── Shop Catalog ──

var fish_catalog := {
	"clownfish": {"name": "Clownfish", "price": 50, "color": Color(1.0, 0.45, 0.15), "desc": "Curious & friendly"},
	"goldfish": {"name": "Goldfish", "price": 30, "color": Color(1.0, 0.75, 0.2), "desc": "Classic & calm"},
	"blue_tang": {"name": "Blue Tang", "price": 50, "color": Color(0.2, 0.45, 0.9), "desc": "Fast swimmer"},
	"puffer": {"name": "Puffer", "price": 75, "color": Color(0.6, 0.8, 0.3), "desc": "Curious & round"},
	"trout": {"name": "Trout", "price": 80, "color": Color(0.5, 0.7, 0.6), "desc": "Energetic & quick"},
	"blowfish": {"name": "Blowfish", "price": 100, "color": Color(0.8, 0.7, 0.4), "desc": "Slow & steady"},
	"anglerfish": {"name": "Anglerfish", "price": 150, "color": Color(0.3, 0.2, 0.4), "desc": "Deep dweller"},
}

var decoration_catalog := {
	"kelp": {"name": "Kelp", "price": 20, "color": Color(0.2, 0.6, 0.25), "model": "res://assets/models/decorations/kelp.glb", "scale": 0.7, "desc": "Sways gently"},
	"rock_single": {"name": "Rock", "price": 25, "color": Color(0.45, 0.4, 0.35), "model": "res://assets/models/decorations/rock_single.glb", "scale": 0.6, "desc": "Natural stone"},
	"rocks_cluster": {"name": "Rock Cluster", "price": 40, "color": Color(0.5, 0.45, 0.38), "model": "res://assets/models/decorations/rocks_cluster.glb", "scale": 0.6, "desc": "Grouped rocks"},
	"coral_orange": {"name": "Orange Coral", "price": 45, "color": Color(0.9, 0.5, 0.2), "model": "res://assets/models/decorations/coral_orange.glb", "scale": 0.25, "desc": "Vibrant coral"},
	"anemone": {"name": "Anemone", "price": 50, "color": Color(0.7, 0.3, 0.6), "model": "res://assets/models/decorations/anemone.glb", "scale": 0.2, "desc": "Soft & flowing"},
	"coral_reef_set": {"name": "Coral Reef", "price": 60, "color": Color(0.3, 0.6, 0.7), "model": "res://assets/models/decorations/coral_reef_set.glb", "scale": 0.35, "desc": "Full reef piece"},
}

# Coin generation
var coin_timer: float = 0.0
const COIN_INTERVAL := 60.0  # seconds per coin tick
const COINS_PER_FISH := 1    # coins per fish per tick

func _ready() -> void:
	layer = 60  # Above side panel
	visible = false
	_ensure_save_data()

func _process(delta: float) -> void:
	# Passive coin income
	coin_timer += delta
	if coin_timer >= COIN_INTERVAL:
		coin_timer -= COIN_INTERVAL
		_earn_passive_coins()

func _ensure_save_data() -> void:
	if not SaveManager.aquarium_data.has("coins"):
		SaveManager.aquarium_data["coins"] = 200
	if not SaveManager.aquarium_data.has("owned_fish"):
		# Migrate: mark starter fish as owned types
		SaveManager.aquarium_data["owned_fish"] = ["clownfish", "blue_tang", "goldfish"]
	if not SaveManager.aquarium_data.has("owned_decorations"):
		SaveManager.aquarium_data["owned_decorations"] = ["rock_single", "kelp"]
	SaveManager.save_data()

func _earn_passive_coins() -> void:
	var fish_count = SaveManager.aquarium_data.get("fish", []).size()
	if fish_count <= 0:
		return
	var earned = fish_count * COINS_PER_FISH
	SaveManager.aquarium_data["coins"] = get_coins() + earned
	SaveManager.save_data()
	# Update display if shop is open
	if visible and coins_label:
		coins_label.text = str(get_coins())

func get_coins() -> int:
	return int(SaveManager.aquarium_data.get("coins", 0))

func spend_coins(amount: int) -> bool:
	var current = get_coins()
	if current < amount:
		return false
	SaveManager.aquarium_data["coins"] = current - amount
	SaveManager.save_data()
	return true

func owns_fish(fish_id: String) -> bool:
	var owned: Array = SaveManager.aquarium_data.get("owned_fish", [])
	return fish_id in owned

func owns_decoration(dec_id: String) -> bool:
	var owned: Array = SaveManager.aquarium_data.get("owned_decorations", [])
	return dec_id in owned

# ── Open / Close ──

func open_shop() -> void:
	visible = true
	_build_ui()

func close_shop() -> void:
	visible = false
	# Clean up UI
	for child in get_children():
		child.queue_free()
	overlay = null
	shop_container = null
	coins_label = null
	grid = null
	shop_closed.emit()

# ── UI Construction ──

func _build_ui() -> void:
	# Clear previous
	for child in get_children():
		child.queue_free()

	# Dark overlay
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.7)
	overlay.anchors_preset = Control.PRESET_FULL_RECT
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	# Center container for the shop panel
	var center = CenterContainer.new()
	center.anchors_preset = Control.PRESET_FULL_RECT
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_child(center)

	# Main shop panel
	shop_container = PanelContainer.new()
	shop_container.custom_minimum_size = Vector2(700, 500)
	shop_container.mouse_filter = Control.MOUSE_FILTER_STOP

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.1, 0.18, 0.95)
	panel_style.border_color = Color(0.2, 0.4, 0.65, 0.6)
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 2
	panel_style.corner_radius_top_left = 12
	panel_style.corner_radius_top_right = 12
	panel_style.corner_radius_bottom_left = 12
	panel_style.corner_radius_bottom_right = 12
	panel_style.content_margin_left = 20.0
	panel_style.content_margin_right = 20.0
	panel_style.content_margin_top = 16.0
	panel_style.content_margin_bottom = 16.0
	shop_container.add_theme_stylebox_override("panel", panel_style)
	center.add_child(shop_container)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	shop_container.add_child(vbox)

	# ── Header row: title + coins + close ──
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var title = Label.new()
	title.text = "Shop"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	# Coin display
	var coin_box = HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 6)
	header.add_child(coin_box)

	var coin_icon = Label.new()
	coin_icon.text = "Coins:"
	coin_icon.add_theme_font_size_override("font_size", 16)
	coin_icon.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	coin_box.add_child(coin_icon)

	coins_label = Label.new()
	coins_label.text = str(get_coins())
	coins_label.add_theme_font_size_override("font_size", 18)
	coins_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	coin_box.add_child(coins_label)

	# Close button
	var close_btn = Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.add_theme_font_size_override("font_size", 16)
	var close_style = StyleBoxFlat.new()
	close_style.bg_color = Color(0.5, 0.15, 0.15)
	close_style.corner_radius_top_left = 6
	close_style.corner_radius_top_right = 6
	close_style.corner_radius_bottom_left = 6
	close_style.corner_radius_bottom_right = 6
	close_btn.add_theme_stylebox_override("normal", close_style)
	var close_hover = close_style.duplicate()
	close_hover.bg_color = Color(0.7, 0.2, 0.2)
	close_btn.add_theme_stylebox_override("hover", close_hover)
	close_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	close_btn.pressed.connect(close_shop)
	close_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	header.add_child(close_btn)

	# ── Tab buttons ──
	var tab_row = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vbox.add_child(tab_row)

	var fish_tab = _create_tab_button("Fish", "fish")
	tab_row.add_child(fish_tab)

	var deco_tab = _create_tab_button("Decorations", "decorations")
	tab_row.add_child(deco_tab)

	# Passive income hint
	var hint = Label.new()
	hint.text = "  +1 coin/min per fish"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.5, 0.65, 0.5))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tab_row.add_child(hint)

	# ── Separator ──
	var sep = HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	vbox.add_child(sep)

	# ── Scrollable item grid ──
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	vbox.add_child(scroll)

	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	_populate_grid()

func _create_tab_button(text: String, tab_id: String) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(100, 34)
	btn.add_theme_font_size_override("font_size", 14)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP

	var is_active = (tab_id == current_tab)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.3, 0.5) if is_active else Color(0.1, 0.15, 0.25)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_bottom = 3 if is_active else 0
	style.border_color = Color(0.4, 0.7, 1.0)
	btn.add_theme_stylebox_override("normal", style)

	var hover = style.duplicate()
	hover.bg_color = style.bg_color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", hover)

	btn.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0) if is_active else Color(0.5, 0.6, 0.7))
	btn.pressed.connect(_on_tab_pressed.bind(tab_id))
	return btn

func _on_tab_pressed(tab_id: String) -> void:
	current_tab = tab_id
	_build_ui()  # Rebuild to update tab highlight & grid

func _populate_grid() -> void:
	if grid == null:
		return

	for child in grid.get_children():
		child.queue_free()

	if current_tab == "fish":
		for fish_id in fish_catalog:
			var data = fish_catalog[fish_id]
			var owned = owns_fish(fish_id)
			grid.add_child(_create_item_card(fish_id, data, "fish", owned))
	else:
		for dec_id in decoration_catalog:
			var data = decoration_catalog[dec_id]
			var owned = owns_decoration(dec_id)
			grid.add_child(_create_item_card(dec_id, data, "decoration", owned))

func _create_item_card(item_id: String, data: Dictionary, category: String, owned: bool) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(200, 150)

	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.08, 0.14, 0.22, 0.9)
	card_style.border_color = Color(0.2, 0.35, 0.55, 0.4) if not owned else Color(0.2, 0.5, 0.3, 0.5)
	card_style.border_width_left = 1
	card_style.border_width_right = 1
	card_style.border_width_top = 1
	card_style.border_width_bottom = 1
	card_style.corner_radius_top_left = 8
	card_style.corner_radius_top_right = 8
	card_style.corner_radius_bottom_left = 8
	card_style.corner_radius_bottom_right = 8
	card_style.content_margin_left = 12.0
	card_style.content_margin_right = 12.0
	card_style.content_margin_top = 10.0
	card_style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", card_style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	# Color swatch (represents the item visually)
	var swatch = ColorRect.new()
	swatch.custom_minimum_size = Vector2(0, 45)
	swatch.color = data["color"]
	swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Round the swatch corners
	vbox.add_child(swatch)

	# Name
	var name_label = Label.new()
	name_label.text = data["name"]
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	vbox.add_child(name_label)

	# Description
	var desc_label = Label.new()
	desc_label.text = data.get("desc", "")
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7))
	vbox.add_child(desc_label)

	# Price / Buy row
	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	vbox.add_child(btn_row)

	if owned and category == "fish":
		# Owned fish: show "Add to Tank" to spawn another
		var add_btn = _create_card_button("+ Add to Tank", Color(0.15, 0.4, 0.25))
		add_btn.pressed.connect(_on_add_to_tank.bind(item_id))
		add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_row.add_child(add_btn)
	elif owned and category == "decoration":
		# Owned decoration: show "Place" to add another instance
		var place_btn = _create_card_button("Place", Color(0.15, 0.4, 0.25))
		place_btn.pressed.connect(_on_place_decoration.bind(item_id))
		place_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_row.add_child(place_btn)
	else:
		# Not owned: show price + Buy button
		var price_label = Label.new()
		price_label.text = str(data["price"])
		price_label.add_theme_font_size_override("font_size", 14)
		var can_afford = get_coins() >= data["price"]
		price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if can_afford else Color(0.6, 0.3, 0.3))
		btn_row.add_child(price_label)

		var buy_btn = _create_card_button("Buy", Color(0.2, 0.35, 0.55) if can_afford else Color(0.2, 0.2, 0.25))
		buy_btn.disabled = not can_afford
		buy_btn.pressed.connect(_on_buy_pressed.bind(category, item_id, data["price"]))
		buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_row.add_child(buy_btn)

	return card

func _create_card_button(text: String, color: Color) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 30)
	btn.add_theme_font_size_override("font_size", 12)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP

	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	btn.add_theme_stylebox_override("normal", style)

	var hover = style.duplicate()
	hover.bg_color = color.lightened(0.2)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed = style.duplicate()
	pressed.bg_color = color.darkened(0.15)
	btn.add_theme_stylebox_override("pressed", pressed)

	btn.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	return btn

# ── Purchase & Placement ──

func _on_buy_pressed(category: String, item_id: String, price: int) -> void:
	if not spend_coins(price):
		return

	if category == "fish":
		var owned: Array = SaveManager.aquarium_data.get("owned_fish", [])
		if item_id not in owned:
			owned.append(item_id)
			SaveManager.aquarium_data["owned_fish"] = owned
		# Auto-spawn one into the tank
		_spawn_purchased_fish(item_id)
	else:
		var owned: Array = SaveManager.aquarium_data.get("owned_decorations", [])
		if item_id not in owned:
			owned.append(item_id)
			SaveManager.aquarium_data["owned_decorations"] = owned
		# Auto-place one in the tank
		_place_purchased_decoration(item_id)

	SaveManager.save_data()
	item_purchased.emit(category, item_id)

	# Refresh UI
	_build_ui()

func _on_add_to_tank(fish_id: String) -> void:
	_spawn_purchased_fish(fish_id)
	close_shop()

func _on_place_decoration(dec_id: String) -> void:
	_place_purchased_decoration(dec_id)
	close_shop()

func _spawn_purchased_fish(fish_id: String) -> void:
	var aquarium = _get_aquarium()
	if aquarium == null:
		return

	var names = ["Bubbles", "Finn", "Coral", "Pearl", "Flash", "Ripple", "Sunny", "Shadow", "Ziggy", "Drift"]
	var fish_name = names[randi() % names.size()]
	aquarium.spawn_fish(fish_id, fish_name)

	# Save to fish list
	var fish_array: Array = SaveManager.aquarium_data.get("fish", [])
	fish_array.append({"type": fish_id, "name": fish_name})
	SaveManager.aquarium_data["fish"] = fish_array
	SaveManager.save_data()

	# Refresh side panel fish list
	var side_panel = get_tree().root.get_node_or_null("Main/SidePanel")
	if side_panel and side_panel.has_method("_refresh_fish_list"):
		side_panel.call_deferred("_refresh_fish_list")

func _place_purchased_decoration(dec_id: String) -> void:
	var aquarium = _get_aquarium()
	if aquarium == null:
		return

	var data = decoration_catalog.get(dec_id, {})
	if data.is_empty():
		return

	var model_path: String = data.get("model", "")
	var scl: float = data.get("scale", 0.5)

	var tank_env = aquarium.get_node_or_null("TankEnvironment")
	if tank_env == null:
		return

	# Place at a random X near center, on the floor
	var pos = Vector3(randf_range(-2.0, 2.0), -1.7, randf_range(-0.8, 0.0))
	var rot = randf_range(0.0, TAU)

	var scene = load(model_path)
	if scene == null:
		return

	tank_env._place_glb_decoration(dec_id.split("_")[0], pos, scene, scl, rot, model_path)

	# Save to placed decorations
	var decorations: Array = SaveManager.aquarium_data.get("placed_decorations", [])
	decorations.append({
		"id": dec_id + "_" + str(randi()),
		"type": dec_id.split("_")[0],
		"x": pos.x, "y": pos.y, "z": pos.z,
		"model": model_path,
		"scale": scl,
		"rot": rot,
	})
	SaveManager.aquarium_data["placed_decorations"] = decorations
	SaveManager.save_data()

	# Update decoration list in aquarium
	aquarium.call_deferred("_collect_decorations")

func _get_aquarium() -> Node:
	var main = get_tree().root.get_node_or_null("Main")
	if main:
		return main.get_node_or_null("Aquarium")
	return null
