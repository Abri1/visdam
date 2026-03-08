extends Area2D

## Food particle that sinks slowly and gets eaten by fish.

@export var sink_speed: float = 30.0
@export var lifetime: float = 15.0

var time_alive: float = 0.0

func _process(delta: float) -> void:
	# Slowly sink with slight horizontal drift
	position.y += sink_speed * delta
	position.x += sin(Time.get_ticks_msec() * 0.003 + position.y) * 0.3

	time_alive += delta
	if time_alive >= lifetime:
		queue_free()

	# Fade out near end of life
	if time_alive > lifetime * 0.7:
		modulate.a = lerp(1.0, 0.0, (time_alive - lifetime * 0.7) / (lifetime * 0.3))

func eat() -> void:
	# Called when a fish eats this food
	queue_free()
