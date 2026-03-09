extends Node

## Root controller — builds the app UI or starts wallpaper mode.

var app_ui: Control = null
var fps_label: Label = null

func _ready() -> void:
	var args = OS.get_cmdline_args()
	if args.has("--wallpaper"):
		_start_wallpaper_mode()
	else:
		_start_app_mode()
	_create_fps_counter()

func _process(_delta: float) -> void:
	if fps_label:
		fps_label.text = str(Engine.get_frames_per_second()) + " FPS"

func _create_fps_counter() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fps_label = Label.new()
	fps_label.position = Vector2(10, 10)
	fps_label.add_theme_font_size_override("font_size", 20)
	fps_label.add_theme_color_override("font_color", Color(1, 1, 0))
	layer.add_child(fps_label)

func _start_app_mode() -> void:
	GameManager.set_app_mode("app")
	TrayController.set_process(false)

	app_ui = Control.new()
	app_ui.set_script(load("res://scripts/ui/app_ui.gd"))
	app_ui.name = "AppUI"
	app_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(app_ui)

func _start_wallpaper_mode() -> void:
	GameManager.set_app_mode("wallpaper")

	var wv = Node3D.new()
	wv.set_script(load("res://scripts/wallpaper_view.gd"))
	wv.name = "WallpaperView"
	add_child(wv)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# If we're in app mode (editor), signal wallpaper to reload on close
		if not OS.get_cmdline_args().has("--wallpaper"):
			SaveManager.save_data()
			_signal_wallpaper_reload()
		get_tree().quit()

func _signal_wallpaper_reload() -> void:
	## Write a reload command so the wallpaper process picks it up.
	var cmd_path = OS.get_user_data_dir() + "/tray_commands.txt"
	var file = FileAccess.open(cmd_path, FileAccess.WRITE)
	if file:
		file.store_string("reload\n")
		file.close()

func start_wallpaper(tank_id: String) -> void:
	## Launch the wallpaper as a separate process, then quit the app.
	SaveManager.set_active_wallpaper_tank(tank_id)
	SaveManager.save_data()

	var godot_path = OS.get_executable_path()
	var project_path = ProjectSettings.globalize_path("res://")
	OS.create_process(godot_path, ["--path", project_path, "--wallpaper"])
	get_tree().quit()
