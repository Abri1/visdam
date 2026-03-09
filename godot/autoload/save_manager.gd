extends Node

## Handles saving and loading app state — multiple tanks, economy, settings.

const SAVE_DIR := "user://saves/"
const SAVE_FILE := "app_data.json"
const LEGACY_FILE := "aquarium.json"

var app_data: Dictionary = {}

# Convenience accessor for backward compat (points to active editor tank data)
var aquarium_data: Dictionary:
	get:
		return app_data
	set(value):
		app_data = value

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	load_data()

func save_data() -> void:
	var file := FileAccess.open(SAVE_DIR + SAVE_FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(app_data, "\t"))
		file.close()

func load_data() -> void:
	var path := SAVE_DIR + SAVE_FILE
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file:
			var json := JSON.new()
			var result := json.parse(file.get_as_text())
			if result == OK:
				app_data = json.data
			file.close()
	elif FileAccess.file_exists(SAVE_DIR + LEGACY_FILE):
		_migrate_v1()
	else:
		_create_default_data()

func _migrate_v1() -> void:
	# Load old single-tank data
	var file := FileAccess.open(SAVE_DIR + LEGACY_FILE, FileAccess.READ)
	if file == null:
		_create_default_data()
		return
	var json := JSON.new()
	var result := json.parse(file.get_as_text())
	file.close()
	if result != OK:
		_create_default_data()
		return

	var old: Dictionary = json.data
	print("[SaveManager] Migrating v1 save data to v2")

	# Build new structure from old data
	var tank_id := "tank_1"
	app_data = {
		"version": 2,
		"active_wallpaper_tank_id": tank_id,
		"coins": old.get("coins", 200),
		"owned_fish": old.get("owned_fish", ["clownfish", "blue_tang", "goldfish"]),
		"owned_decorations": old.get("owned_decorations", ["rock_single", "kelp"]),
		"tanks": {
			tank_id: {
				"name": "My Aquarium",
				"type": "saltwater",
				"fish": old.get("fish", []),
				"placed_decorations": old.get("placed_decorations", []),
				"settings": {
					"bubble_rate": 0.15,
					"fog_density": 0.025,
					"background": "default",
				}
			}
		},
		"settings": {
			"launch_mode": "app",
		}
	}
	save_data()
	# Backup old file
	DirAccess.rename_absolute(SAVE_DIR + LEGACY_FILE, SAVE_DIR + "aquarium_backup.json")

func _create_default_data() -> void:
	var tank_id := "tank_1"
	app_data = {
		"version": 2,
		"active_wallpaper_tank_id": tank_id,
		"coins": 200,
		"owned_fish": ["clownfish", "blue_tang", "goldfish"],
		"owned_decorations": ["rock_single", "kelp"],
		"tanks": {
			tank_id: {
				"name": "My First Reef",
				"type": "saltwater",
				"fish": [
					{"type": "clownfish", "name": "Nemo"},
					{"type": "blue_tang", "name": "Dory"},
				],
				"placed_decorations": [],
				"settings": {
					"bubble_rate": 0.15,
					"fog_density": 0.025,
					"background": "default",
				}
			}
		},
		"settings": {
			"launch_mode": "app",
		}
	}
	save_data()

# ── Tank CRUD ──

func get_all_tank_ids() -> Array:
	var tanks: Dictionary = app_data.get("tanks", {})
	return tanks.keys()

func get_tank(tank_id: String) -> Dictionary:
	var tanks: Dictionary = app_data.get("tanks", {})
	return tanks.get(tank_id, {})

func create_tank(tank_name: String, tank_type: String) -> String:
	var tank_id := "tank_" + str(Time.get_unix_time_from_system()).replace(".", "_")
	var type_data = TankConfig.get_tank_type_data(tank_type)

	var default_fish: Array = []
	for fish_data in type_data.get("default_fish", []):
		default_fish.append(fish_data.duplicate())

	if not app_data.has("tanks"):
		app_data["tanks"] = {}

	app_data["tanks"][tank_id] = {
		"name": tank_name,
		"type": tank_type,
		"fish": default_fish,
		"placed_decorations": [],
		"settings": {
			"bubble_rate": 0.15,
			"fog_density": 0.025,
			"background": "default",
		}
	}
	save_data()
	return tank_id

func update_tank(tank_id: String, tank_data: Dictionary) -> void:
	if app_data.has("tanks"):
		app_data["tanks"][tank_id] = tank_data
		save_data()

func delete_tank(tank_id: String) -> void:
	if app_data.has("tanks"):
		app_data["tanks"].erase(tank_id)
		# If we deleted the wallpaper tank, clear it
		if app_data.get("active_wallpaper_tank_id", "") == tank_id:
			app_data["active_wallpaper_tank_id"] = ""
		save_data()

func get_active_wallpaper_tank_id() -> String:
	return app_data.get("active_wallpaper_tank_id", "")

func set_active_wallpaper_tank(tank_id: String) -> void:
	app_data["active_wallpaper_tank_id"] = tank_id
	save_data()

# ── Economy ──

func get_coins() -> int:
	return int(app_data.get("coins", 0))

func add_coins(amount: int) -> void:
	app_data["coins"] = get_coins() + amount
	save_data()

func spend_coins(amount: int) -> bool:
	var current = get_coins()
	if current < amount:
		return false
	app_data["coins"] = current - amount
	save_data()
	return true

func owns_fish(fish_id: String) -> bool:
	var owned: Array = app_data.get("owned_fish", [])
	return fish_id in owned

func owns_decoration(dec_id: String) -> bool:
	var owned: Array = app_data.get("owned_decorations", [])
	return dec_id in owned

func unlock_fish(fish_id: String) -> void:
	var owned: Array = app_data.get("owned_fish", [])
	if fish_id not in owned:
		owned.append(fish_id)
		app_data["owned_fish"] = owned
		save_data()

func unlock_decoration(dec_id: String) -> void:
	var owned: Array = app_data.get("owned_decorations", [])
	if dec_id not in owned:
		owned.append(dec_id)
		app_data["owned_decorations"] = owned
		save_data()

# ── Fish count across all tanks (for passive income) ──

func get_total_fish_count() -> int:
	var count := 0
	var tanks: Dictionary = app_data.get("tanks", {})
	for tank_id in tanks:
		count += tanks[tank_id].get("fish", []).size()
	return count
