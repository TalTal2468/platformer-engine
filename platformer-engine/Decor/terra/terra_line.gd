class_name TerraLine
## Terra's bullet line and the five cities on it. A city opens when it gets a `scene`.

const CITIES := [
	{"id": "retrania", "name": "RETRANIA", "land": "CHINA", "sells": "DRONES AND COINS", "scene": "res://terra.tscn", "color": Color(1.0, 0.45, 0.75)},
	{"id": "cape", "name": "CAPE MERIDIAN", "land": "FLORIDA", "sells": "SUIT WORKS", "scene": "res://cape.tscn", "color": Color(1.0, 0.62, 0.35)},
	{"id": "solhara", "name": "SOLHARA", "land": "UAE", "sells": "MOVE LAB, DASH TRACK", "scene": "res://solhara.tscn", "color": Color(1.0, 0.85, 0.45)},
	{"id": "cusco", "name": "ALTO CUSCO", "land": "PERU", "sells": "JUMP AND WALL GYMS", "scene": "res://cusco.tscn", "color": Color(0.5, 0.9, 0.6)},
	{"id": "nordhavn", "name": "NORDHAVN", "land": "SWEDEN", "sells": "TOOL HOUSE", "scene": "res://nordhavn.tscn", "color": Color(0.55, 0.85, 1.0)},
]

static var arriving := ""                # the city the cadet is on the train to ("" = came some other way)

static func find(id: String) -> Dictionary:
	for c: Dictionary in CITIES: if c.id == id: return c
	return {}

## True once, in the city the train has just reached.
static func arrived(id: String) -> bool:
	var yes := arriving == id
	arriving = ""
	return yes
