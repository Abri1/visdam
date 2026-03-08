extends Node

## Handles saving and loading enclosure state (owned creatures, decorations, layout).

const SAVE_DIR := "user://saves/"
const SAVE_FILE := "aquarium.json"

var aquarium_data: Dictionary = {}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	load_data()

func save_data() -> void:
	var file := FileAccess.open(SAVE_DIR + SAVE_FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(aquarium_data, "\t"))
		file.close()

func load_data() -> void:
	var path := SAVE_DIR + SAVE_FILE
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file:
			var json := JSON.new()
			var result := json.parse(file.get_as_text())
			if result == OK:
				aquarium_data = json.data
			file.close()
	else:
		_create_default_data()

func _create_default_data() -> void:
	aquarium_data = {
		"tank": {
			"background": "default",
			"decorations": [],
		},
		"fish": [
			{"type": "clownfish", "name": "Nemo", "x": 400, "y": 300},
			{"type": "blue_tang", "name": "Dory", "x": 800, "y": 400},
			{"type": "goldfish", "name": "Goldie", "x": 600, "y": 500},
		],
		"owned_items": {
			"fish": ["clownfish", "blue_tang", "goldfish"],
			"decorations": ["rock_1", "plant_1"],
		},
	}
	save_data()
