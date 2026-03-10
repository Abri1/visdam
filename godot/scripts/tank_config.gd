extends Node

## Tank type definitions — colors, allowed fish, default setups.

const TANK_TYPES := {
	"freshwater": {
		"label": "Freshwater",
		"description": "Classic freshwater aquarium with plants and rocks",
		"allowed_fish": ["goldfish", "trout", "anglerfish"],
		"default_fish": [
			{"type": "goldfish", "name": "Goldie"},
			{"type": "trout", "name": "Splash"},
		],
		"default_decorations": ["rock_single", "rocks_cluster", "kelp"],
		"fog_color": Color(0.06, 0.14, 0.24),
		"fog_density": 0.015,
		"volumetric_fog_density": 0.03,
		"volumetric_fog_albedo": Color(0.08, 0.16, 0.28),
		"caustic_color": Color(0.35, 0.6, 0.85),
		"ambient_color": Color(0.1, 0.18, 0.28),
		"background_color": Color(0.015, 0.045, 0.1),
		"god_ray_color": Color(0.4, 0.65, 0.9),
		"water_surface_color": Color(0.4, 0.6, 0.8, 0.35),
		"card_color": Color(0.1, 0.25, 0.15),
	},
	"saltwater": {
		"label": "Saltwater Reef",
		"description": "Vibrant coral reef with tropical fish",
		"allowed_fish": ["clownfish", "blue_tang", "puffer", "blowfish"],
		"default_fish": [
			{"type": "clownfish", "name": "Nemo"},
			{"type": "blue_tang", "name": "Dory"},
		],
		"default_decorations": ["coral_reef_set", "coral_orange", "anemone"],
		"fog_color": Color(0.04, 0.12, 0.22),
		"fog_density": 0.012,
		"volumetric_fog_density": 0.025,
		"volumetric_fog_albedo": Color(0.06, 0.14, 0.26),
		"caustic_color": Color(0.3, 0.55, 0.9),
		"ambient_color": Color(0.08, 0.15, 0.3),
		"background_color": Color(0.01, 0.04, 0.12),
		"god_ray_color": Color(0.35, 0.6, 0.95),
		"water_surface_color": Color(0.3, 0.55, 0.85, 0.4),
		"card_color": Color(0.1, 0.15, 0.3),
	},
}

# All fish types and their shop data
const FISH_CATALOG := {
	"clownfish": {"name": "Clownfish", "price": 50, "color": Color(1.0, 0.45, 0.15), "desc": "Curious & friendly", "tank_types": ["saltwater"]},
	"goldfish": {"name": "Goldfish", "price": 30, "color": Color(1.0, 0.75, 0.2), "desc": "Classic & calm", "tank_types": ["freshwater"]},
	"blue_tang": {"name": "Blue Tang", "price": 50, "color": Color(0.2, 0.45, 0.9), "desc": "Fast swimmer", "tank_types": ["saltwater"]},
	"puffer": {"name": "Puffer", "price": 75, "color": Color(0.6, 0.8, 0.3), "desc": "Curious & round", "tank_types": ["saltwater"]},
	"trout": {"name": "Trout", "price": 80, "color": Color(0.5, 0.7, 0.6), "desc": "Energetic & quick", "tank_types": ["freshwater"]},
	"blowfish": {"name": "Blowfish", "price": 100, "color": Color(0.8, 0.7, 0.4), "desc": "Slow & steady", "tank_types": ["saltwater"]},
	"anglerfish": {"name": "Anglerfish", "price": 150, "color": Color(0.3, 0.2, 0.4), "desc": "Deep dweller", "tank_types": ["freshwater"]},
	"dory": {"name": "Dory", "price": 65, "color": Color(0.15, 0.35, 0.85), "desc": "Friendly & forgetful", "tank_types": ["saltwater"]},
	"angelfish": {"name": "Angelfish", "price": 70, "color": Color(0.9, 0.85, 0.3), "desc": "Graceful & elegant", "tank_types": ["freshwater", "saltwater"]},
	"seahorse": {"name": "Seahorse", "price": 90, "color": Color(0.95, 0.8, 0.3), "desc": "Gentle & majestic", "tank_types": ["saltwater"]},
}

const DECORATION_CATALOG := {
	"kelp": {"name": "Kelp", "price": 20, "color": Color(0.2, 0.6, 0.25), "model": "res://assets/models/decorations/kelp.glb", "scale": 0.7, "desc": "Sways gently", "tank_types": ["freshwater", "saltwater"]},
	"kelp_tall_single": {"name": "Tall Kelp", "price": 15, "color": Color(0.18, 0.55, 0.22), "model": "res://assets/models/decorations/kelp_tall_single.glb", "scale": 0.7, "desc": "Tall lone stalk", "tank_types": ["freshwater", "saltwater"]},
	"kelp_short_single": {"name": "Short Kelp", "price": 10, "color": Color(0.22, 0.5, 0.2), "model": "res://assets/models/decorations/kelp_short_single.glb", "scale": 0.7, "desc": "Small kelp sprig", "tank_types": ["freshwater", "saltwater"]},
	"kelp_medium_single": {"name": "Medium Kelp", "price": 12, "color": Color(0.2, 0.52, 0.22), "model": "res://assets/models/decorations/kelp_medium_single.glb", "scale": 0.7, "desc": "Mid-height stalk", "tank_types": ["freshwater", "saltwater"]},
	"kelp_duo": {"name": "Kelp Duo", "price": 25, "color": Color(0.2, 0.58, 0.24), "model": "res://assets/models/decorations/kelp_duo.glb", "scale": 0.7, "desc": "Paired stalks", "tank_types": ["freshwater", "saltwater"]},
	"kelp_trio": {"name": "Kelp Trio", "price": 30, "color": Color(0.2, 0.6, 0.25), "model": "res://assets/models/decorations/kelp_trio.glb", "scale": 0.7, "desc": "Three stalks", "tank_types": ["freshwater", "saltwater"]},
	"kelp_cluster_small": {"name": "Small Kelp Cluster", "price": 35, "color": Color(0.2, 0.55, 0.22), "model": "res://assets/models/decorations/kelp_cluster_small.glb", "scale": 0.7, "desc": "Tight kelp bunch", "tank_types": ["freshwater", "saltwater"]},
	"kelp_cluster_large": {"name": "Large Kelp Cluster", "price": 50, "color": Color(0.18, 0.6, 0.2), "model": "res://assets/models/decorations/kelp_cluster_large.glb", "scale": 0.7, "desc": "Dense kelp grove", "tank_types": ["freshwater", "saltwater"]},
	"kelp_bushy": {"name": "Bushy Kelp", "price": 30, "color": Color(0.2, 0.58, 0.2), "model": "res://assets/models/decorations/kelp_bushy.glb", "scale": 0.7, "desc": "Leafy cluster", "tank_types": ["freshwater", "saltwater"]},
	"kelp_wispy": {"name": "Wispy Kelp", "price": 18, "color": Color(0.17, 0.5, 0.2), "model": "res://assets/models/decorations/kelp_wispy.glb", "scale": 0.7, "desc": "Thin & elegant", "tank_types": ["freshwater", "saltwater"]},
	"kelp_dense_patch": {"name": "Kelp Patch", "price": 55, "color": Color(0.2, 0.6, 0.22), "model": "res://assets/models/decorations/kelp_dense_patch.glb", "scale": 0.7, "desc": "Lush kelp bed", "tank_types": ["freshwater", "saltwater"]},
	"rock_single": {"name": "Rock", "price": 25, "color": Color(0.45, 0.4, 0.35), "model": "res://assets/models/decorations/rock_single.glb", "scale": 0.6, "desc": "Natural stone", "tank_types": ["freshwater", "saltwater"]},
	"rocks_cluster": {"name": "Rock Cluster", "price": 40, "color": Color(0.5, 0.45, 0.38), "model": "res://assets/models/decorations/rocks_cluster.glb", "scale": 0.6, "desc": "Grouped rocks", "tank_types": ["freshwater", "saltwater"]},
	"coral_orange": {"name": "Orange Coral", "price": 45, "color": Color(0.9, 0.5, 0.2), "model": "res://assets/models/decorations/coral_orange.glb", "scale": 0.25, "desc": "Vibrant coral", "tank_types": ["saltwater"]},
	"anemone": {"name": "Anemone", "price": 50, "color": Color(0.7, 0.3, 0.6), "model": "res://assets/models/decorations/anemone.glb", "scale": 0.2, "desc": "Soft & flowing", "tank_types": ["saltwater"]},
	"coral_reef_set": {"name": "Coral Reef", "price": 60, "color": Color(0.3, 0.6, 0.7), "model": "res://assets/models/decorations/coral_reef_set.glb", "scale": 0.35, "desc": "Full reef piece", "tank_types": ["saltwater"]},
	"treasure_chest": {"name": "Treasure Chest", "price": 80, "color": Color(0.85, 0.7, 0.2), "model": "res://assets/models/decorations/treasure_chest.glb", "scale": 0.8, "desc": "Sunken pirate loot", "tank_types": ["freshwater", "saltwater"]},
	"mossy_stones": {"name": "Mossy Stones", "price": 35, "color": Color(0.35, 0.5, 0.3), "model": "res://assets/models/decorations/mossy_stones.glb", "scale": 0.7, "desc": "Moss-covered rocks", "tank_types": ["freshwater", "saltwater"]},
	"submarine": {"name": "Submarine", "price": 120, "color": Color(0.6, 0.4, 0.25), "model": "res://assets/models/decorations/submarine.glb", "scale": 0.6, "desc": "Rustic mini sub", "tank_types": ["freshwater", "saltwater"]},
	# ── Aquarium asset pack corals ──
	"coral_red":        {"name": "Red Coral",        "price": 40,  "color": Color(0.9, 0.2, 0.2),  "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_red_1",       "scale": 0.012, "desc": "Vivid red coral",      "tank_types": ["saltwater"]},
	"coral_pink":       {"name": "Pink Coral",       "price": 40,  "color": Color(0.95, 0.5, 0.6), "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_pink_1",      "scale": 0.012, "desc": "Soft pink coral",      "tank_types": ["saltwater"]},
	"coral_purple":     {"name": "Purple Coral",     "price": 45,  "color": Color(0.55, 0.2, 0.8), "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_purple_1",    "scale": 0.012, "desc": "Deep purple coral",    "tank_types": ["saltwater"]},
	"coral_blue":       {"name": "Blue Coral",       "price": 45,  "color": Color(0.2, 0.5, 0.9),  "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_blue",        "scale": 0.012, "desc": "Ocean blue coral",     "tank_types": ["saltwater"]},
	"coral_green":      {"name": "Green Coral",      "price": 40,  "color": Color(0.2, 0.75, 0.3), "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_green_1",     "scale": 0.012, "desc": "Lush green coral",     "tank_types": ["saltwater"]},
	"coral_turquoise":  {"name": "Turquoise Coral",  "price": 50,  "color": Color(0.1, 0.8, 0.7),  "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_turquoise",   "scale": 0.012, "desc": "Teal accent coral",    "tank_types": ["saltwater"]},
	"coral_yellow":     {"name": "Yellow Coral",     "price": 45,  "color": Color(0.95, 0.85, 0.1),"model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_yellow_1",    "scale": 0.012, "desc": "Bright yellow coral",  "tank_types": ["saltwater"]},
	"coral_white":      {"name": "White Coral",      "price": 35,  "color": Color(0.9, 0.9, 0.9),  "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_white_1",     "scale": 0.012, "desc": "Elegant white coral",  "tank_types": ["saltwater"]},
	"coral_light_green":{"name": "Light Green Coral","price": 40,  "color": Color(0.5, 0.9, 0.5),  "model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_light_green", "scale": 0.012, "desc": "Pale green coral",     "tank_types": ["saltwater"]},
	"coral_brown":      {"name": "Brown Coral",      "price": 30,  "color": Color(0.6, 0.38, 0.18),"model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "coral_brown_1",     "scale": 0.012, "desc": "Natural brown coral",  "tank_types": ["saltwater"]},
	"coral_beige":      {"name": "Beige Coral",      "price": 30,  "color": Color(0.85, 0.75, 0.55),"model": "res://assets/models/aquarium_asset/aquarium.fbx","mesh_node": "coral_beige",       "scale": 0.012, "desc": "Sandy beige coral",    "tank_types": ["saltwater"]},
	"aquarium_stone":   {"name": "Aquarium Stone",   "price": 25,  "color": Color(0.5, 0.48, 0.42),"model": "res://assets/models/aquarium_asset/aquarium.fbx", "mesh_node": "aquarium_stone_1",  "scale": 0.012, "desc": "Natural stone",        "tank_types": ["freshwater", "saltwater"]},
}

const FISH_NAMES := ["Bubbles", "Finn", "Coral", "Pearl", "Flash", "Ripple", "Sunny", "Shadow", "Ziggy", "Drift", "Luna", "Neptune", "Splash", "Shimmer", "Azure"]

func get_random_fish_name() -> String:
	return FISH_NAMES[randi() % FISH_NAMES.size()]

func get_tank_type_data(tank_type: String) -> Dictionary:
	return TANK_TYPES.get(tank_type, TANK_TYPES["freshwater"])

func get_fish_for_tank_type(tank_type: String) -> Array:
	var result := []
	for fish_id in FISH_CATALOG:
		var data = FISH_CATALOG[fish_id]
		if tank_type in data["tank_types"]:
			result.append(fish_id)
	return result

func get_decorations_for_tank_type(tank_type: String) -> Array:
	var result := []
	for dec_id in DECORATION_CATALOG:
		var data = DECORATION_CATALOG[dec_id]
		if tank_type in data["tank_types"]:
			result.append(dec_id)
	return result
