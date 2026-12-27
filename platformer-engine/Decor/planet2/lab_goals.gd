class_name LabGoals extends Node2D
## Makes the deep rooms easier to read: one short line at the top of the screen saying what the room wants (gone once
## it is done), and the sea growing in where nobody has been for so long: coral and glowing bulbs, with their light.
## Child of SeaLab; the ocean draws the line.

const STALK := preload("res://Assets/Planet2/bulb_stalk.png")
const BULBS := preload("res://Assets/Planet2/bulb_glow.png")
const CORALS := [preload("res://Assets/Planet2/coral_fan.png"), preload("res://Assets/Planet2/coral_tube.png"), preload("res://Assets/Planet2/anemone.png")]
const FLOOR := 3320.0
## Where things grow: x, how strong the light is.
const GARDENS := [[15300.0, 0.6], [16230.0, 0.5], [17500.0, 0.55], [17760.0, 0.5], [18900.0, 0.5], [19330.0, 0.5], [20020.0, 0.6], [21330.0, 0.6], [23520.0, 0.55], [24400.0, 0.6]]

var lab: SeaLab
var glow: Node2D
var lamp: PointLight2D
var lamp_at := -1
var clock := 0.0
var step := 0.0

func _ready() -> void:
	lab = LabArt.lab_of(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	lamp = TimeOfDay.glow_light(Color(0.4, 0.92, 0.95), 300.0)          # one real light, at whichever patch is nearest; the rest only glow
	lamp.enabled = false
	add_child(lamp)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

func _process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	clock += delta
	step += delta
	if step < 0.1: return
	step = 0.0
	lab.ocean.goal = goal()
	var p := lab.ocean.player.global_position
	var near := p.y > 2700.0 and p.y < 3900.0 and p.x > 14600.0
	var best := -1
	for i in GARDENS.size(): if near and absf(float(GARDENS[i][0]) - p.x) < 620.0 and (best < 0 or absf(float(GARDENS[i][0]) - p.x) < absf(float(GARDENS[best][0]) - p.x)): best = i
	if best != lamp_at:                                     # it fades out where it was before it comes up at the next
		lamp.energy = move_toward(lamp.energy, 0.0, 0.08)
		if lamp.energy <= 0.0:
			lamp_at = best
			if best >= 0: lamp.position = Vector2(GARDENS[best][0], FLOOR - 70.0)
	elif best >= 0: lamp.energy = move_toward(lamp.energy, float(GARDENS[best][1]) * (1.0 + 0.18 * sin(clock * 0.9)), 0.05)
	lamp.enabled = lamp_at >= 0
	if near: glow.queue_redraw()

func _draw() -> void:
	for i in GARDENS.size():
		for k in 3:
			var tex: Texture2D = CORALS[(i + k) % 3]
			var s := tex.get_size() * 2.0 * float([1.0, 0.8, 0.7][k])
			draw_texture_rect(tex, Rect2(Vector2(GARDENS[i][0] + [-62.0, 34.0, 78.0][k] - s.x / 2.0, FLOOR - s.y + 2.0).snapped(Vector2(2, 2)), s), false, Color(0.62, 0.74, 0.8))

func draw_glow() -> void:
	var x := lab.ocean.player.global_position.x if lab and lab.ocean and lab.ocean.player else 0.0
	for i in GARDENS.size():
		if absf(float(GARDENS[i][0]) - x) > 1100.0: continue
		glow.draw_texture_rect(LabArt.HALO, Rect2(float(GARDENS[i][0]) - 130.0, FLOOR - 170.0, 260, 200), false, Color(0.3, 0.9, 0.95, 0.13))
		for k in 3:
			var s := BULBS.get_size() * 2.0 * float([0.9, 0.7, 0.55][k])
			var at := Rect2(Vector2(GARDENS[i][0] + [-20.0, 16.0, -48.0][k], FLOOR - s.y).snapped(Vector2(2, 2)), s)
			glow.draw_texture_rect(STALK, at, false, Color(0.5, 0.76, 0.86))
			glow.draw_texture_rect(BULBS, at, false, Color(1, 1, 1, 0.72 + 0.28 * sin(clock * 1.1 + i + k)))

func part(path: String) -> Node: return lab.get_node_or_null(path)

## What the room the cadet is in wants. "" when it wants nothing (more).
func goal() -> String:
	var works := part("DrownedWorks") as DrownedWorks
	var road := part("DeepRoad") as DeepRoad
	var outer := part("OuterLab") as OuterLab
	if road and road.sub.piloted:
		match road.stage:
			0: return "" if road.first.open else "BURN THE GATE'S EYE WITH THE LAMP"
			1:
				if road.second.open: return "THE GATE IS OPEN: DOWN AND EAST"
				var p := road.sub.global_position
				if not road.eyes[1].lit and p.distance_to(DeepRoad.EAR) < 900.0 and not road.song_door.open: return "A BUOY BY THE STONE EAR OPENS THE ROOF"
				if not road.eyes[2].lit and road.weed < 1.0 and p.distance_to(DeepRoad.WEED.get_center()) < 900.0: return "BURN THE BLACK WEED AWAY"
				if not road.eyes[0].lit and p.distance_to(road.eyes[0].at) < 1500.0 and p.y > 5900.0: return "CREEP PAST THE PINK ONES: SPEED WAKES THEM"
				return "BURN LIGHT INTO ALL THREE EYES  %d/3" % road.eyes.filter(func(e: DeepRoad.Eye) -> bool: return e.lit).size()
			2: return "THE WAY IS OPEN: GO EAST" if road.slab >= 3 else "A BUOY TO THE HORN: IT RAMS THE SLAB  %d/3" % road.slab
			3: return "THE SURFACE: STRAIGHT UP" if road.free else "CLIMB! BURN EVERY GATE'S EYE ON THE WAY"
		return ""
	match lab.ocean.place:
		"THE TIDE CHAMBER": return "" if (part("TideChamber") as TideChamber).solved else "FLOAT EVERY POD TO THE SOCKET WITH ITS SIGN"
		"THE OBSERVATORY": return "" if not lab.shutter_on or (part("SignalLock") as SignalLock).gap > 0.0 else "RING THE CHIMES IN THE ORDER THE TOWERS LIGHT UP"
		"THE LANTERN ROOM": return "" if (part("DeepLab/LanternRoom") as LanternRoom).solved else "SEND THE LIGHT INTO ALL THREE EYES AT ONCE"
		"THE FLOODED WARD": return "" if (part("DeepLab/FloodedWard") as FloodedWard).done else "OPEN THE THREE VALVES TO LET THE WATER OUT"
		"THE PUMP HALL": return "" if outer.pumps.solved else "TURN THE PIPES: WATER TO BOTH ENDS, NO LEAKS"
		"THE FLOATING YARD": return "" if outer.yard.done else "BUILD RAFTS (B) AND BRING THE CELL TO ITS SOCKET"
		"THE LISTENING ROOM": return "" if lab.ocean.song else "SOUND THE GREAT HORN"
		"THE FIRST SHORE": return "" if (part("../Cradle") as Cradle).solved else "TURN THE STONES: PUT THE STORY IN ORDER"
		"THE LOCKS": return "" if (part("../Cradle/TideLocks") as TideLocks).done else "FLOAT HER EGG UP TO THE HIGHEST POOL"
		"THE MOORING", "THE DROWNED WORKS":
			var found := 0
			var fitted := 0
			for k: String in works.parts:
				found += int(works.parts[k] > 0)
				fitted += int(works.parts[k] > 1)
			if fitted == 4: return "LOWER THE BOAT AND CLIMB ABOARD"
			if found == 4: return "FIT THE PARTS TO THE BOAT"
			return "FIND THE BOAT'S PARTS IN THE FLOODED WORKS  %d/4" % found
	return ""
