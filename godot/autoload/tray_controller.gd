extends Node

## System tray icon and global hotkey controller.
## Only active in wallpaper mode.

signal feed_requested
signal tap_requested
signal quit_requested
signal reload_requested

var command_file_path: String = ""
var poll_timer: float = 0.0
const POLL_INTERVAL: float = 0.3
var tray_active: bool = false

func _ready() -> void:
	command_file_path = OS.get_user_data_dir() + "/tray_commands.txt"
	_clear_command_file()

	# Only auto-launch tray in wallpaper mode
	if OS.get_cmdline_args().has("--wallpaper"):
		call_deferred("_launch_tray")
	else:
		# In app mode, don't process tray polling
		set_process(false)

func start() -> void:
	## Start the tray icon (for dynamic wallpaper mode activation).
	set_process(true)
	if not tray_active:
		_launch_tray()

func stop() -> void:
	## Stop polling the tray (tray process keeps running until app closes).
	set_process(false)
	tray_active = false

func _launch_tray() -> void:
	var script_path = ProjectSettings.globalize_path("res://scripts/tray_icon.ps1")
	var cmd_path = command_file_path.replace("/", "\\")
	var fs_result_path = (OS.get_user_data_dir() + "/fullscreen_result.txt").replace("/", "\\")

	var pid = OS.create_process("powershell.exe", [
		"-ExecutionPolicy", "Bypass",
		"-NoProfile",
		"-WindowStyle", "Hidden",
		"-File", script_path,
		"-CmdFile", cmd_path,
		"-FsResultFile", fs_result_path
	])
	if pid > 0:
		print("[Tray] Launched tray icon, PID: ", pid)
		tray_active = true
	else:
		print("[Tray] Failed to launch tray icon")

func _process(delta: float) -> void:
	poll_timer += delta
	if poll_timer < POLL_INTERVAL:
		return
	poll_timer = 0.0
	_poll_commands()

func _poll_commands() -> void:
	if not FileAccess.file_exists(command_file_path):
		return

	var file = FileAccess.open(command_file_path, FileAccess.READ)
	if file == null:
		return

	var content = file.get_as_text().strip_edges()
	file.close()

	if content.is_empty():
		return

	_clear_command_file()

	for line in content.split("\n"):
		var cmd = line.strip_edges()
		match cmd:
			"feed":
				print("[Tray] Feed command received")
				feed_requested.emit()
			"tap":
				print("[Tray] Tap command received")
				tap_requested.emit()
			"edit":
				print("[Tray] Edit command received — launching app")
				_launch_app()
			"reload":
				print("[Tray] Reload command received — reloading tank")
				reload_requested.emit()
			"low_power":
				print("[Tray] Low power toggle received")
				PerfManager.toggle_low_power()
			"quit":
				print("[Tray] Quit command received")
				quit_requested.emit()
				SaveManager.save_data()
				get_tree().quit()

func _launch_app() -> void:
	var godot_path = OS.get_executable_path()
	var project_path = ProjectSettings.globalize_path("res://")
	OS.create_process(godot_path, ["--path", project_path])

func _clear_command_file() -> void:
	var file = FileAccess.open(command_file_path, FileAccess.WRITE)
	if file:
		file.store_string("")
		file.close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		var file = FileAccess.open(command_file_path, FileAccess.WRITE)
		if file:
			file.store_string("quit\n")
			file.close()
