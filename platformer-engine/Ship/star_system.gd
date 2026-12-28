class_name StarSystem
## The planets on the ship's star map, in story order. To open a planet, give it a `scene`; `needs` is the planet
## whose story has to be finished first ("" = open from the start).
## at: where it hangs on the map (share of the screen), size: how wide it really is next to the others, big: how wide it
## gets under the pointer (both a share of the screen's height), orbit: its orbit's half width (same, 0 = none).

const PLANETS := [
	{"id": "earth", "name": "TERRA", "kind": "HOME", "about": "ARRO's home port, in Retrania, China. The bullet line runs on to Cape Meridian, Solhara, Alto Cusco and Nordhavn.",
		"scene": "res://terra.tscn", "needs": "", "soon": "", "map": "res://Ship/earth_map.png", "clouds": true,
		"air": Color(0.5, 0.78, 1.0), "size": 0.075, "big": 0.15, "orbit": 0.0, "at": Vector2(0.1, 0.8)},
	{"id": "arcadia", "name": "ARCADIA", "kind": "THE FOREST PLANET", "about": "Forests, deep caves and storm peaks. There is rare earth in its mountains.",
		"scene": "res://planet_1.tscn", "needs": "", "soon": "", "map": "res://Assets/Planet1/arcadia_map.png", "clouds": true,
		"air": Color(0.55, 0.92, 0.95), "size": 0.07, "big": 0.17, "orbit": 0.36, "angle": 125.0},
	{"id": "tritus", "name": "TRITUS", "kind": "THE OCEAN PLANET", "about": "One endless ocean, and almost no land.",
		"scene": "res://tritus.tscn", "needs": "arcadia", "soon": "", "map": "res://Ship/tritus_map.png", "clouds": true,
		"air": Color(0.45, 0.8, 1.0), "size": 0.09, "big": 0.19, "orbit": 0.53, "angle": 28.0},
	{"id": "world_4", "name": "UNCHARTED", "kind": "RINGED GIANT", "about": "Too far out for our scanners.",
		"scene": "", "needs": "vulcan", "soon": "NO LANDING SITE YET", "map": "res://Ship/ringed_map.png", "clouds": false,
		"air": Color(0.95, 0.85, 0.65), "size": 0.135, "big": 0.2, "orbit": 0.76, "angle": 300.0, "ring": true},
	{"id": "vulcan", "name": "VULCAN", "kind": "THE LAVA PLANET", "about": "An ASTRA-4 distress signal moves through the glass city. Six returns. One pilot.",
		"scene": "res://vulcan.tscn", "needs": "tritus", "soon": "", "map": "res://Ship/ember_map.png", "clouds": false,
		"air": Color(1.0, 0.55, 0.35), "size": 0.045, "big": 0.13, "orbit": 0.24, "angle": -30.0},
]

static func find(id: String) -> Dictionary:
	for p: Dictionary in PLANETS:
		if p.id == id: return p
	push_error("No planet called %s" % id)
	return PLANETS[0]
