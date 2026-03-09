extends Node

## Central game manager — handles app mode, active tank, performance.

signal performance_mode_changed(mode: int)
signal tank_switched(tank_id: String)
signal mode_changed(app_mode: String)

enum PerformanceMode { FULL, REDUCED, MINIMAL }

var app_mode: String = "app"  # "app" or "wallpaper"
var current_tank_id: String = ""
var performance_mode: PerformanceMode = PerformanceMode.FULL
var is_fullscreen_app_active: bool = false
var is_on_battery: bool = false

# Reference to the active aquarium instance (set by editor or wallpaper view)
var active_aquarium: Node = null

var target_fps: Dictionary = {
	PerformanceMode.FULL: 60,
	PerformanceMode.REDUCED: 30,
	PerformanceMode.MINIMAL: 15,
}

func _ready() -> void:
	_detect_performance_mode()
	_apply_performance_settings()

func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 120 == 0:
		_check_fullscreen_apps()

func is_wallpaper_mode() -> bool:
	return app_mode == "wallpaper"

func set_app_mode(mode: String) -> void:
	app_mode = mode
	mode_changed.emit(mode)

func switch_tank(tank_id: String) -> void:
	current_tank_id = tank_id
	tank_switched.emit(tank_id)

func _detect_performance_mode() -> void:
	performance_mode = PerformanceMode.FULL

func _apply_performance_settings() -> void:
	Engine.max_fps = target_fps[performance_mode]
	performance_mode_changed.emit(performance_mode)

func set_performance_mode(mode: PerformanceMode) -> void:
	performance_mode = mode
	_apply_performance_settings()

func _check_fullscreen_apps() -> void:
	pass
