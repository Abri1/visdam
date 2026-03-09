extends Node3D

## Wallpaper mode — loads the active tank and runs it fullscreen.

var aquarium_instance: Node = null
var wallpaper_panel: CanvasLayer = null
var fps_label: Label = null

func _ready() -> void:
	_load_active_tank()
	_create_wallpaper_panel()
	_create_fps_counter()
	TrayController.reload_requested.connect(_on_reload)

func _process(_delta: float) -> void:
	if fps_label:
		fps_label.text = str(Engine.get_frames_per_second()) + " FPS"

func _load_active_tank() -> void:
	var tank_id = SaveManager.get_active_wallpaper_tank_id()
	if tank_id == "":
		# Fallback: use first available tank
		var ids = SaveManager.get_all_tank_ids()
		if ids.size() > 0:
			tank_id = ids[0]
		else:
			return

	var tank_data = SaveManager.get_tank(tank_id)
	if tank_data.is_empty():
		return

	var aquarium_scene = load("res://scenes/aquarium_3d.tscn")
	aquarium_instance = aquarium_scene.instantiate()
	add_child(aquarium_instance)

	aquarium_instance.load_tank(tank_id, tank_data)
	aquarium_instance.setup_input()

	# Apply saved light intensity
	var settings: Dictionary = tank_data.get("settings", {})
	var light_mult: float = settings.get("light_intensity", 1.0)
	for light_name in ["SunLight", "TankTopLight", "CausticLight", "FillLight", "RimLight"]:
		var light = aquarium_instance.get_node_or_null(light_name)
		if light:
			var base_energies = {"SunLight": 1.2, "TankTopLight": 2.2, "CausticLight": 0.7, "FillLight": 0.35, "RimLight": 0.25}
			light.light_energy = base_energies[light_name] * light_mult

func _create_wallpaper_panel() -> void:
	var panel_script = load("res://scripts/ui/wallpaper_panel.gd")
	wallpaper_panel = CanvasLayer.new()
	wallpaper_panel.set_script(panel_script)
	wallpaper_panel.name = "WallpaperPanel"
	add_child(wallpaper_panel)

func _create_fps_counter() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fps_label = Label.new()
	fps_label.position = Vector2(10, 10)
	fps_label.add_theme_font_size_override("font_size", 20)
	fps_label.add_theme_color_override("font_color", Color(1, 1, 0))
	layer.add_child(fps_label)

func _on_reload() -> void:
	print("[Wallpaper] Reloading tank from save data")
	SaveManager.load_data()
	reload_tank()

func reload_tank() -> void:
	if aquarium_instance:
		aquarium_instance.queue_free()
		aquarium_instance = null
	_load_active_tank()
