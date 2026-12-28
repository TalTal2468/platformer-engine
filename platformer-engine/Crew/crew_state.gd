extends Node
## Optional expedition log and ship fittings; same lifetime as GameState.
signal changed
const EVIDENCE := [
	["arrival", "The seed ships", "Look around the falls.", "sanctum_tablet_0.png"],
	["forest", "The first forest", "Look around the falls.", "sanctum_tablet_1.png"],
	["star", "The marked star", "Look around the falls.", "sanctum_tablet_2.png"],
	["keepers", "The keepers", "Explore the old ruins beyond the forest.", "vault_tablet.png"],
	["astra", "ASTRA-4 transmission", "Search the expedition wreckage.", "wreck_comms.png"],
	["v_manifest","Relief flight 06","Read the manifest by the spring.","wreck_comms.png"],
	["v_nursery","Nursery window","Find the slate at the foundry.","../Planet2/lore_slate.png"],
	["v_choir","Glassworker","Visit the choir.","../Planet2/lore_slate.png"],
	["v_lamp","Senn's recorder","Check the heliograph wreck.","wreck_comms.png"],
	["v_route","Migration","Read the flue carving.","../Planet2/lore_slate.png"],
	["v_six","Six returns","Trace the signal on Vulcan.","secret_pod.png"]
]
const PALETTES := [Color("e49c59"), Color("68b7bb"), Color("b0b9d3")]
const FITTINGS := {"garden": 8, "nook": 6}
var archive := {}
var met := {}
var trim := 0
var owned := {}
var installed := {}
var from_deck := false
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

func cycle_trim() -> void:
	trim = (trim + 1) % PALETTES.size()
	changed.emit()

func toggle_fitting(id: String) -> bool:
	if not FITTINGS.has(id): return false
	if not owned.has(id):
		if not GameState.spend_coins(FITTINGS[id]): return false
		owned[id] = true
		installed[id] = true
	else:
		installed[id] = not installed.get(id, false)
	changed.emit()
	return true

func theory() -> String:
	if archive.has("arrival") and archive.has("forest") and archive.has("star"):
		if archive.has("keepers"): return "The builders seeded Arcadia. Some stayed as keepers when the ships departed. Could their marked star be the next destination?"
		return "The forest was grown by the builders. They marked another star. Was Arcadia a stop on a much longer journey?"
	return "The evidence is incomplete. Read carvings and old logs in the field; they will appear here."
