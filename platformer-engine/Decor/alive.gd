class_name Alive
## Pausing for a talk, a shop, the quest log or a map: the cadet stands still, and so does everything that could hurt them,
## that they stand on, or that runs against the clock. But a city goes on behind it: trains, traffic, sky, people.
## Alive.pause(tree) and Alive.resume(tree) in place of tree.paused. (The pause menu, ESC, stops everything, as it should.)

## What goes on, by class name; or by script, for those without one.
const GOES_ON := ["BulletRail", "BeachTrain", "SkyRoad", "SkyDrone", "AeroPort", "RocketLaunch", "HoloDragon", "Condor", "CityDay",
	"RetraniaSky", "CapeSky", "AndesSky", "NorthSky", "DesertSky", "LitProp", "CapeProp", "CuscoProp", "NordProp", "SolProp",
	"Passers", "DockHand", "StreetShop", "SpeedBooth", "GymBooth", "ToolHouse", "PetDrone"]
const SCRIPTS := ["res://Crew/crew_station.gd", "res://Crew/crew_deck.gd", "res://Field/suit_bay.gd", "res://Decor/terra/solhara/camel.gd"]
## These too, unless the cadet is standing on them.
const RIDES := ["BasketLine", "SkyGondola", "PortCrane", "HarbourIce", "HoverPallet"]

static var kept := []                 # [node, how it was]

static func pause(tree: SceneTree) -> void:
	tree.paused = true
	if tree.current_scene == null or not kept.is_empty(): return
	var player := tree.get_first_node_in_group("player") as Player
	walk(tree.current_scene, player, false)
	if player and player.is_on_floor() and absf(player.velocity.x) < 20.0: put(player.anim, Node.PROCESS_MODE_ALWAYS)      # still breathing

static func resume(tree: SceneTree) -> void:
	tree.paused = false
	for c: Array in kept: if is_instance_valid(c[0]): c[0].process_mode = c[1]
	kept.clear()

static func walk(n: Node, player: Player, inside: bool) -> void:
	if n.process_mode != Node.PROCESS_MODE_INHERIT: return
	var script := n.get_script() as Script
	if script:
		var called := String(script.get_global_name())
		var on := called in GOES_ON or script.resource_path in SCRIPTS or (called in RIDES and not rides(player, n))
		if on != inside: put(n, Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_PAUSABLE)
		inside = on
	for c in n.get_children(): walk(c, player, inside)

static func put(n: Node, mode: Node.ProcessMode) -> void:
	kept.append([n, n.process_mode])
	n.process_mode = mode

static func rides(player: Player, on: Node) -> bool:
	if player == null: return false
	for i in player.get_slide_collision_count():
		var under := player.get_slide_collision(i).get_collider() as Node
		if under and (under == on or on.is_ancestor_of(under)): return true
	return false
