extends Node
## Optional expedition log and ship fittings; same lifetime as GameState.
signal changed
## What the archive can hold: id, name, where to look, and its picture (a file, or a place in deck_items.png), by planet.
const EVIDENCE := [
	["arrival", "THE SEED SHIPS", "UP BY THE FALLS", "res://Assets/Planet1/sanctum_tablet_0.png", "arcadia"],
	["forest", "THE FIRST FOREST", "UP BY THE FALLS", "res://Assets/Planet1/sanctum_tablet_1.png", "arcadia"],
	["star", "THE MARKED STAR", "UP BY THE FALLS", "res://Assets/Planet1/sanctum_tablet_2.png", "arcadia"],
	["astra", "ASTRA-4'S RELAY", "IN THE OLD WRECK", Rect2(0, 100, 28, 27), "arcadia"],
	["pod", "DROP POD 07", "ON A GREEN HILL", Rect2(30, 100, 28, 27), "arcadia"],
	["keepers", "THE KEEPERS", "IN A SUNKEN VAULT", "res://Assets/Planet1/vault_tablet.png", "arcadia"],
	["hill", "THE HILL IN THE HILL", "BELOW AN OLD CABLE", "res://Assets/Planet1/hills/niche.png", "arcadia"],
	["echo", "THE LISTENING BOWL", "HIGH IN A HALL OF FOG", "res://Assets/Planet1/gorge/bowl.png", "arcadia"],
	["cloud", "THE SEVENTH RING", "UNDER A SEA OF CLOUDS", "res://Assets/Planet1/clouds/rings.png", "arcadia"],
	["sea", "A WORLD OF WATER", "IN THE FIRST LAB", Rect2(127, 70, 28, 28), "tritus"],
	["flag", "ASTRA-4, DAY 31", "WHERE A FLAG FLIES", Rect2(265, 70, 28, 28), "tritus"],
	["eggs", "THE TWO EGGS", "WHERE THEY LISTENED", Rect2(183, 70, 28, 28), "tritus"],
	["her", "THE LAST OF THEM", "FAR DOWN THE DROP", Rect2(155, 70, 28, 28), "tritus"],
	["stayed", "THE ONE WHO STAYED", "PAST THE LAST LOCK", Rect2(237, 70, 28, 28), "tritus"],
	["throat", "THE VOICELESS", "UNDER THE THROAT", Rect2(210, 70, 28, 28), "tritus"],
	["v_manifest", "RELIEF FLIGHT 06", "BY THE SPRING", "res://Assets/Planet1/wreck_comms.png", "vulcan"],
	["v_nursery", "NURSERY WINDOW", "AT THE FOUNDRY", "res://Assets/Planet2/lore_slate.png", "vulcan"],
	["v_choir", "THE GLASSWORKER", "AT THE CHOIR", "res://Assets/Planet2/lore_slate.png", "vulcan"],
	["v_lamp", "SENN'S RECORDER", "IN THE WRECK", "res://Assets/Planet1/wreck_comms.png", "vulcan"],
	["v_route", "THE MIGRATION", "BESIDE THE FLUE", "res://Assets/Planet2/lore_slate.png", "vulcan"],
	["v_six", "SIX RETURNS", "FOLLOW THE SIGNAL", "res://Assets/Planet1/secret_pod.png", "vulcan"],
]
const PALETTES := [Color("e07a3e"), Color("46b8c8"), Color("a4aed0")]
# What they cost, in style coins (GameState.style_coins, from quests).
const FITTINGS := {"garden": 8, "nook": 6, "tank": 12}
const NEEDS := {"tank": "tritus"}                  # a planet to have landed on first
var archive := {}
var met := {}
var calls := {}                                    # how often each was called from ARCADIA, this sitting: what they say goes round
var cities := {}                                   # TERRA's cities the cadet has been to (CityDay.City): each leaves something on the shelf
var trim := 0
var owned := {}
var installed := {}
var from_deck := false
var from_map := false
var map_inside := false
var map_pick := "system"

func record(id: String, body: String) -> bool:
	if archive.has(id) or not EVIDENCE.any(func(row): return row[0] == id): return false
	archive[id] = body
	changed.emit()
	return true

func meet(id: String) -> bool:
	if met.has(id): return false
	met[id] = true
	changed.emit()
	return true

func visit(city: int) -> void:
	if cities.has(city): return
	cities[city] = true
	changed.emit()

func cycle_trim() -> void:
	trim = (trim + 1) % PALETTES.size()
	changed.emit()

func can_fit(id: String) -> bool:
	return not NEEDS.has(id) or GameState.planets_reached.has(NEEDS[id])

func toggle_fitting(id: String) -> bool:
	if not FITTINGS.has(id): return false
	if not owned.has(id):
		if not can_fit(id) or not GameState.spend_style(FITTINGS[id]): return false
		owned[id] = true
		installed[id] = true
	else:
		installed[id] = not installed.get(id, false)
	changed.emit()
	return true

func on_planet(planet: String) -> Array:
	return EVIDENCE.filter(func(row): return row[4] == planet)

func found(planet: String) -> int:
	return on_planet(planet).filter(func(row): return archive.has(row[0])).size()

func picture(row: Array) -> Texture2D:
	if row[3] is String: return load(row[3])
	var part := AtlasTexture.new()
	part.atlas = load("res://Ship/deck_items.png")
	part.region = row[3]
	return part

## What Ivo makes of it so far.
func theory(planet := "arcadia") -> String:
	if planet == "vulcan":
		if archive.has("v_six"): return "Six flashes, and never a crew. The brood had learned Senn's lamp by heart."
		if found(planet) > 0: return "Six returns, one pilot. So who is answering us?"
		return "Nothing from VULCAN yet. Follow the signal."
	if planet == "tritus":
		if archive.has("her") and archive.has("eggs") and archive.has("throat"): return "They made a sea for the last of her kind, then took her eggs. She only wants them back. The thing that guards the road out, they made themselves."
		if archive.has("her") or archive.has("eggs"): return "The whole sea was a gift for one animal. So why did they shut every door against her?"
		if found(planet) > 0: return "The same builders as ARCADIA. They gave that world weather, and this one water."
		return "Nothing from TRITUS yet. Look for slates that light up."
	if archive.has("arrival") and archive.has("forest") and archive.has("star"):
		if archive.has("keepers"): return "The builders gave ARCADIA its rain and its forest. Most of them left for the marked star. A few stayed behind to keep the garden."
		return "The builders made it rain, and the forest grew. Then they marked another star. I don't think ARCADIA was their last stop."
	if found(planet) > 0: return "Pieces of something much older than us. Read every carving and old log you find."
	return "Nothing from ARCADIA yet. Read the carvings and old logs out there, and they will turn up here."
