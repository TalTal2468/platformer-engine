class_name FieldGuide extends RefCounted
## What Iris knows. A thing in a level is known by its script's class: what it is, and what to do about it.
## New things are one more line here.

enum Kind { DANGER, HELP, SECRET, THING }
const TINT := [Color(1.0, 0.42, 0.4), Color(0.4, 0.95, 0.75), Color(1.0, 0.82, 0.42), Color(0.55, 0.88, 1.0)]

const KNOWN := {
	# the sea
	"Snapjaw": [Kind.DANGER, "SNAPJAW", "Draws back before it lunges. Move then."],
	"Stingray": [Kind.DANGER, "GREAT RAY", "Lies in the sand. Its tail holes your tank."],
	"Jelly": [Kind.DANGER, "JELLYFISH", "Only the arms sting. Pass above it."],
	"DeepOne": [Kind.DANGER, "SOMETHING HUGE", "It will not come into the light."],
	"SeaCurrent": [Kind.DANGER, "STRONG CURRENT", "A long dash gets through. Swimming won't."],
	"AirVent": [Kind.HELP, "AIR VENT", "Fills your tank. Hunters stay away."],
	"SeaCrust": [Kind.THING, "BRITTLE CRUST", "A hard enough dash breaks it."],
	"SeaSecret": [Kind.SECRET, "HOLLOW BEHIND THIS", "There is a way in close by."],
	"SaltSpring": [Kind.HELP, "SALT SPRING", "Air comes up with the water. It keeps a beat."],
	# the forest and the mountains
	"Saltplate": [Kind.THING, "SOMETHING VERY OLD", "Harmless. Slowly, or it swims off."],
	"SaltGate": [Kind.THING, "STONE GATE", "Six stones over it. It listens."],
	"Thicket": [Kind.THING, "THICK BRUSH", "A Power Dash goes straight through."],
	"CrackedIce": [Kind.DANGER, "CRACKED ICE", "It won't hold you for long."],
	"OreDeposit": [Kind.THING, "RARE EARTH ORE", "Dig it out with a pickaxe."],
	"PickaxePickup": [Kind.HELP, "PICKAXE", "For ore. It wears out."],
	"SecretRoom": [Kind.SECRET, "HIDDEN CHAMBER", "The wall here isn't what it seems."],
	"SunkenVault": [Kind.SECRET, "SUNKEN VAULT", "Deep. You need Deep Fins to reach it."],
	"PhasePlatform": [Kind.THING, "PHASING STONE", "It comes and goes. Watch it once first."],
	# anywhere
	"LoreTerminal": [Kind.THING, "RECORD", "Someone left a log here."],
	"Spike": [Kind.DANGER, "SPIKES", "One touch is enough."],
	"Pushable": [Kind.THING, "CRATE", "Push it. Strong Arms helps with big ones."],
}

## Everything known in this scene: [node, where on it, kind, name, tip].
static func survey(from: Node) -> Array:
	var out := []
	var todo: Array[Node] = [from]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if not n is Node2D: continue
		if n is PeakRegion:
			for r in (n as PeakRegion).shelters: out.append([n, (r as Rect2).get_center(), Kind.HELP, "SHELTER", "Out of the wind. It warms your suit."])
		var s := n.get_script() as Script
		while s != null and not KNOWN.has(s.get_global_name()): s = s.get_base_script()      # (a kind of something known will do)
		if s == null: continue
		var k: Array = KNOWN[s.get_global_name()]
		var at := Vector2.ZERO
		if n.get("glint") is Vector2: at = n.get("glint")
		elif n.get("rooms") is Array and not (n.get("rooms") as Array).is_empty(): at = n.get("rooms")[0].get_center()
		elif n.get("room") is Rect2: at = (n.get("room") as Rect2).get_center()
		elif n.get("area") is Rect2: at = (n.get("area") as Rect2).get_center()
		out.append([n, at, k[0], k[1], k[2]])
	return out

static func where(e: Array) -> Vector2: return (e[0] as Node2D).to_global(e[1])

## Still there, and still worth telling.
static func current(e: Array) -> bool:
	if not is_instance_valid(e[0]): return false
	var n := e[0] as Node2D
	if n.is_queued_for_deletion() or n.get("mined") == true or n.get("found") == true: return false
	return e[2] == Kind.SECRET or n.is_visible_in_tree()
