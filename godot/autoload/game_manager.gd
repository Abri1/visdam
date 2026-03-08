extends Node

## Central game manager — handles enclosure state, performance, and global settings.

signal enclosure_changed(enclosure_name: String)
signal performance_mode_changed(mode: int)

enum PerformanceMode { FULL, REDUCED, MINIMAL }

var current_enclosure: String = "aquarium"
var performance_mode: PerformanceMode = PerformanceMode.FULL
var is_fullscreen_app_active: bool = false
var is_on_battery: bool = false

# Performance settings per mode
var target_fps: Dictionary = {
	PerformanceMode.FULL: 60,
	PerformanceMode.REDUCED: 30,
	PerformanceMode.MINIMAL: 15,
}

func _ready() -> void:
	_detect_performance_mode()
	_apply_performance_settings()

func _process(_delta: float) -> void:
	# Periodically check if a fullscreen app is running
	# Reduced frequency check — every 2 seconds
	if Engine.get_process_frames() % 120 == 0:
		_check_fullscreen_apps()

func _detect_performance_mode() -> void:
	# Check battery status on laptops
	# For now default to full — we'll add OS-level checks later
	performance_mode = PerformanceMode.FULL

func _apply_performance_settings() -> void:
	Engine.max_fps = target_fps[performance_mode]
	performance_mode_changed.emit(performance_mode)

func set_performance_mode(mode: PerformanceMode) -> void:
	performance_mode = mode
	_apply_performance_settings()

func _check_fullscreen_apps() -> void:
	# TODO: Use Windows API to detect fullscreen apps
	# When detected, switch to MINIMAL or pause rendering
	pass

func switch_enclosure(enclosure_name: String) -> void:
	current_enclosure = enclosure_name
	enclosure_changed.emit(enclosure_name)
