extends Node

## Minimal audio manager — synthesized interaction sounds for the aquarium.
## Kept quiet and sparse since this runs as a desktop wallpaper.

var tap_player: AudioStreamPlayer
var plop_player: AudioStreamPlayer
var eat_player: AudioStreamPlayer

# Master volume (0.0 to 1.0) — low by default for wallpaper use
var master_volume: float = 0.4

func _ready() -> void:
	tap_player = _create_player(_generate_tap_sound(), -14.0)
	plop_player = _create_player(_generate_plop_sound(), -12.0)
	eat_player = _create_player(_generate_eat_sound(), -9.0)

func play_tap() -> void:
	if tap_player and not tap_player.playing:
		tap_player.play()

func play_plop() -> void:
	if plop_player and not plop_player.playing:
		plop_player.play()

func play_eat() -> void:
	if eat_player and not eat_player.playing:
		eat_player.play()

func _create_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = "Master"
	add_child(player)
	return player

# ─────────────────── Sound synthesis ───────────────────

func _generate_tap_sound() -> AudioStreamWAV:
	# Glass tap — short, muted ding with haptic feel
	# Shorter duration, faster decay, lower frequencies for that "thunk through glass"
	var sample_rate := 44100
	var duration := 0.12
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	for i in samples:
		var t := float(i) / sample_rate
		# Very fast exponential decay — felt more than heard
		var envelope := exp(-t * 35.0)
		# Soft transient thump
		var click := 0.0
		if t < 0.002:
			click = (randf() * 2.0 - 1.0) * 0.25 * (1.0 - t / 0.002)
		# Lower glass resonance — more muted, like tapping thick aquarium glass
		var wave := sin(t * 1800.0 * TAU) * 0.3
		wave += sin(t * 2600.0 * TAU) * 0.15
		# Low thud component for the haptic weight
		wave += sin(t * 400.0 * TAU) * 0.2 * exp(-t * 50.0)
		wave = (wave + click) * envelope
		var sample := int(clamp(wave * 12000.0, -32768, 32767))
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = data
	return stream

func _generate_plop_sound() -> AudioStreamWAV:
	# Water droplet "plip" — clean descending sine, pure and round
	var sample_rate := 44100
	var duration := 0.15
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	for i in samples:
		var t := float(i) / sample_rate
		# Smooth envelope — quick attack, gentle rounded decay
		var envelope := exp(-t * 25.0) * sin(min(t * 800.0, PI * 0.5))
		# Descending pure tone — the classic water droplet "plip"
		var freq := 800.0 * exp(-t * 12.0) + 180.0
		var wave := sin(t * freq * TAU) * 0.5
		# Soft second harmonic for a little roundness
		wave += sin(t * freq * 2.0 * TAU) * 0.08 * exp(-t * 40.0)
		wave *= envelope
		var sample := int(clamp(wave * 16000.0, -32768, 32767))
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = data
	return stream

func _generate_eat_sound() -> AudioStreamWAV:
	# Cute little bite/pop — short ascending blip
	var sample_rate := 22050
	var duration := 0.06
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	for i in samples:
		var t := float(i) / sample_rate
		var progress := t / duration
		# Snappy envelope — pops in and out
		var envelope := sin(progress * PI) * (1.0 - progress * 0.5)
		# Rising pitch — cheerful pop
		var freq: float = lerp(400.0, 900.0, progress)
		var wave := sin(t * freq * TAU) * 0.5
		# Second harmonic for brightness
		wave += sin(t * freq * 1.5 * TAU) * 0.2
		var sample := int(clamp(wave * envelope * 14000.0, -32768, 32767))
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = data
	return stream
