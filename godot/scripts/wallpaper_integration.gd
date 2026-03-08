extends Node

## Windows desktop wallpaper integration.
## Embeds the Godot window behind desktop icons using the WorkerW method.

var hwnd: int = 0
var worker_w: int = 0
var is_wallpaper_mode: bool = false

func _ready() -> void:
	# Only enable wallpaper mode if launched with --wallpaper flag
	if OS.get_cmdline_args().has("--wallpaper"):
		call_deferred("_setup_wallpaper")

func _setup_wallpaper() -> void:
	# This requires calling Windows API via GDExtension or a helper exe.
	# The process:
	# 1. Find "Progman" window
	# 2. Send 0x052C message to spawn WorkerW
	# 3. Find the WorkerW window behind desktop icons
	# 4. Set our window as child of WorkerW
	#
	# For now, we use borderless fullscreen as a starting point.
	# Full WorkerW integration will be done via a GDExtension plugin.

	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	# Make window transparent where there's no content
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, true)

	print("[WallpaperIntegration] Running in wallpaper mode (borderless fullscreen)")
	print("[WallpaperIntegration] Full WorkerW integration requires native plugin")
	is_wallpaper_mode = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Save state before closing
		SaveManager.save_data()
		get_tree().quit()
