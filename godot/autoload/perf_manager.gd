extends Node

## Performance manager — detects fullscreen apps and throttles the aquarium.
## Only active in wallpaper mode.
##
## Fullscreen detection runs inside the tray PowerShell process (no extra process).
## This script just reads the result file every 3 seconds.
##
## States:
##   normal    — 60 FPS, full effects
##   throttled — 10 FPS, effects off, fish still drift (fullscreen app running)
##   low_power — 30 FPS, reduced particles (manual toggle)

signal performance_changed(mode: String)

enum PerfMode { NORMAL, THROTTLED, LOW_POWER }

var current_mode: int = PerfMode.NORMAL
var check_timer: float = 0.0
const CHECK_INTERVAL: float = 3.0

var is_wallpaper: bool = false
var low_power_enabled: bool = false
var detector_result_path: String = ""

func _ready() -> void:
	is_wallpaper = OS.get_cmdline_args().has("--wallpaper")
	if not is_wallpaper:
		set_process(false)
		return

	detector_result_path = OS.get_user_data_dir() + "/fullscreen_result.txt"
	# Clear stale state from previous sessions
	var f = FileAccess.open(detector_result_path, FileAccess.WRITE)
	if f:
		f.store_string("normal")
		f.close()
	print("[Perf] Performance manager started")

func _process(delta: float) -> void:
	check_timer += delta
	if check_timer < CHECK_INTERVAL:
		return
	check_timer = 0.0

	if low_power_enabled:
		return

	_read_detector_result()

func toggle_low_power() -> void:
	low_power_enabled = not low_power_enabled
	if low_power_enabled:
		_apply_mode(PerfMode.LOW_POWER)
		print("[Perf] Low power mode enabled")
	else:
		_apply_mode(PerfMode.NORMAL)
		print("[Perf] Low power mode disabled")

func _read_detector_result() -> void:
	if not FileAccess.file_exists(detector_result_path):
		return
	var file = FileAccess.open(detector_result_path, FileAccess.READ)
	if file == null:
		return
	var result = file.get_as_text().strip_edges()
	file.close()

	if result == "fullscreen":
		if current_mode != PerfMode.THROTTLED:
			_apply_mode(PerfMode.THROTTLED)
			print("[Perf] Fullscreen app detected — throttling")
	elif result == "normal":
		if current_mode == PerfMode.THROTTLED:
			_apply_mode(PerfMode.NORMAL)
			print("[Perf] Fullscreen app gone — resuming")
			# Re-embed wallpaper since fullscreen apps can disrupt window Z-order
			WallpaperIntegration.re_embed()

func _apply_mode(mode: int) -> void:
	if mode == current_mode:
		return
	current_mode = mode

	match mode:
		PerfMode.NORMAL:
			Engine.max_fps = 60

			_set_particles_visible(true)
			_set_effects_visible(true)
			_set_bubble_rate(1.0)
			RenderingServer.render_loop_enabled = true
		PerfMode.THROTTLED:
			Engine.max_fps = 10

			_set_particles_visible(false)
			_set_effects_visible(false)
			_set_bubble_rate(0.0)
			RenderingServer.render_loop_enabled = true
		PerfMode.LOW_POWER:
			Engine.max_fps = 30

			_set_particles_visible(true)
			_set_bubble_rate(0.5)
			RenderingServer.render_loop_enabled = true

	var mode_name = ["normal", "throttled", "low_power"][mode]
	performance_changed.emit(mode_name)

func _set_effects_visible(visible: bool) -> void:
	var aquarium = GameManager.active_aquarium
	if aquarium == null:
		return
	var tank_env = aquarium.get_node_or_null("TankEnvironment")
	if tank_env == null:
		return
	var rays = tank_env.get_node_or_null("GodRays")
	if rays:
		rays.visible = visible
	var surface = tank_env.get_node_or_null("WaterSurface")
	if surface:
		surface.visible = visible

func _set_particles_visible(visible: bool) -> void:
	var aquarium = GameManager.active_aquarium
	if aquarium == null:
		return
	var tank_env = aquarium.get_node_or_null("TankEnvironment")
	if tank_env == null:
		return
	var dust = tank_env.get_node_or_null("FloatingDust")
	if dust:
		dust.emitting = visible
	var caustics = tank_env.get_node_or_null("Caustics")
	if caustics:
		caustics.visible = visible

func _set_bubble_rate(scale: float) -> void:
	var aquarium = GameManager.active_aquarium
	if aquarium == null:
		return
	var bubbles = aquarium.get_node_or_null("BubbleSpawner")
	if bubbles and bubbles.has_method("set_rate_scale"):
		bubbles.set_rate_scale(scale)

func get_mode_name() -> String:
	return ["normal", "throttled", "low_power"][current_mode]
