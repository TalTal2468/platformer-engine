class_name PetDrone
extends Sprite2D
## The drone that goes with the cadet: the starter Scout, or one of those from Terra (see Field.CARD). Each does
## something by itself, and one thing more on X, for power. A second one flies along for the support slot (`slot` 1): it only
## does what it does by itself. V swaps the two.

@export var follow_distance := 46.0
@export var follow_height := -62.0
@export var follow_speed := 5.0
@export var bob_amplitude := 3.0
@export var bob_speed := 3.2
@export var snap_distance := 320.0

var slot := 0                      # 0 the main one, 1 the support
var player: Player = null
var anchor := Vector2.ZERO
var clock := 0.0
var scan_wait := 0.0
var target_item: Node2D
var model := ""
var nearest: Array = []            # Iris: what her card is about
var guide: Array = []              # ... and everything she knows of here
var eye := PuzzleEye.new()          # Ojos: what he knows of the puzzles here
var puzzle: Array = []             # ... the nearest one that is not solved: [entry, what it says]
var hinted: Array = []             # ... and the one he is explaining
var hint_left := 0.0
var pointed: Array = []            # the one place he points at (MK 3): [where, words, the step's own words, how far along it was]
var asked := {}                    # puzzle -> when he will point at something there again
var out_for := 0.0
const THINK := 60.0                # ... seconds after he was first asked, and between two times
var built := 0                     # platforms since the cadet last stood on real ground
var lifted := false                # ... and whether they have left it since
var errand := Vector2.ZERO         # Magpie, out fetching
var errand_left := 0.0
var spin := 0.0                    # a turn on the spot, when it does its thing
var view: DroneView
var glow: Node2D
var lamp: PointLight2D
var dims: Array[Node] = []
const STARTER := preload("res://Assets/ui/drone.png")


func _ready() -> void:
	player = get_parent() as Player
	if player and slot == 0:
		var second := (load("res://pet_drone.tscn") as PackedScene).instantiate() as PetDrone
		second.slot = 1
		second.name = "SupportDrone"
		player.add_child.call_deferred(second)
	elif slot == 1: clock = 1.7
	if player:
		anchor = _target()
	global_position = anchor
	view = DroneView.new()
	view.drone = self
	add_child(view)
	glow = Node2D.new()                      # its lights, still bright in the dark
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(func() -> void: if model != "": DroneArt.paint_lit(glow, Vector2.ZERO, model, Upgrades.get_level(model), clock))
	add_child(glow)
	lamp = TimeOfDay.glow_light(Color(1.0, 0.86, 0.6), 230.0)
	lamp.enabled = false
	add_child(lamp)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	clock += delta
	errand_left -= delta
	spin = maxf(spin - delta * 2.4, 0.0)
	var target := errand if errand_left > 0.0 else _target()
	# Each model has a distinct hovering gait; what it does is the same.
	if errand_left <= 0.0 and player.can_move:
		if player.is_on_floor() and absf(player.velocity.x) < 20.0:
			match model:
				"finch": target += Vector2(sin(clock * 2.5) * 14.0, -absf(sin(clock * 2.5)) * 10.0)
				"patch": target += Vector2(sin(clock * 1.3) * 7.0, -10.0)
		elif player.is_dashing and model != "": target.x -= signf(player.last_direction) * 20.0

	# teleported (respawn, dev warp, scene change): catch up at once instead of streaking across the level
	if errand_left <= 0.0 and anchor.distance_to(target) > snap_distance + (700.0 if errand_left > -1.0 else 0.0):
		anchor = target
	else:
		anchor = anchor.lerp(target, clampf(follow_speed * (2.6 if errand_left > -0.5 else 1.0) * delta, 0.0, 1.0))

	var was := global_position
	var rate: float = {"finch": 6.0, "patch": 4.0}.get(model, bob_speed)
	var amplitude: float = {"finch": 4.0, "patch": 5.0}.get(model, bob_amplitude)
	global_position = anchor + Vector2(0.0, sin(clock * rate) * amplitude)

	# face the cadet (out in front of it, the way it is flying)
	var side := 1.0
	if player.global_position.x < global_position.x:
		side = -1.0
	scale.x = side * (1.0 if spin <= 0.0 else cos(spin * TAU))
	if absf(scale.x) < 0.1: scale.x = 0.1
	rotation = lerpf(rotation, clampf((global_position.x - was.x) / maxf(delta, 0.001) / 2600.0, -0.16, 0.16), clampf(8.0 * delta, 0.0, 1.0))

	visible = not player.is_dead and not player.has_flashed_red and player.can_move and player.player_visuals.visible and (slot == 0 or Field.support != "")
	if visible: update_drone(delta)


func _target() -> Vector2:
	var facing := 1.0
	if player:
		facing = signf(player.last_direction)
		if facing == 0.0:
			facing = 1.0
	return player.global_position + Vector2(-facing * (follow_distance + 46.0 * slot), follow_height - 30.0 * slot)

func update_drone(delta: float) -> void:
	var mine := Field.active if slot == 0 else Field.support
	if model != mine:
		model = mine
		texture = STARTER if model.is_empty() else null
		target_item = null
		nearest = []
		puzzle = []
		hinted = []
		scan_wait = 0
		if model == "iris" and guide.is_empty(): guide = FieldGuide.survey(get_tree().current_scene if get_tree().current_scene else get_tree().root)
		if model == "ojos" and eye.tree == null: eye.survey(get_tree().current_scene if get_tree().current_scene else get_tree().root)
		queue_redraw()
		glow.queue_redraw()
	if built > 0:
		if not player.is_on_floor() or HardLight.holding(player): lifted = true
		elif lifted: built = 0
	light()
	if model.is_empty(): return
	queue_redraw()
	glow.queue_redraw()
	hint_left -= delta
	out_for += delta
	scan_wait -= delta
	if scan_wait <= 0:
		scan_wait = 0.22
		var stat := Field.drone_stat(model, Upgrades.get_level(model))
		target_item = scan(stat)
		if model == "iris": nearest = closest([320.0,450.0,600.0][clampi(Upgrades.get_level("iris"),1,3)-1])
		if model == "ojos": watch()

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or slot != 0 or player == null or not visible or get_tree().paused or Letterbox.busy(self): return
	if k.physical_keycode == KEY_X: use_power()
	elif k.physical_keycode == KEY_V: Field.swap_drones()

# ---------------------------------------------------------------- what they find
## (Not typed: what it was after may be gone by now, and a freed thing cannot be handed on as a Node2D.)
func available(item: Variant) -> bool:
	if not is_instance_valid(item) or not item.is_visible_in_tree() or item.is_queued_for_deletion():
		return false
	return item.get("mined") != true

## Coins and ore within reach, nearest first.
func finds(radius: float) -> Array:
	var out := []
	for group: String in ["scout_coins", "scout_ore"]:
		for item in get_tree().get_nodes_in_group(group):
			if available(item) and player.global_position.distance_to(item.global_position) < radius: out.append(item)
	out.sort_custom(func(a: Node2D, b: Node2D) -> bool: return player.global_position.distance_squared_to(a.global_position) < player.global_position.distance_squared_to(b.global_position))
	return out

func scan(radius: int) -> Node2D:
	if model != "finch": return null
	var all := finds(radius)
	return all[0] if not all.is_empty() else null

func closest(radius: float) -> Array:
	var best := []
	var least := radius
	for e: Array in guide:
		if e[2] == FieldGuide.Kind.SECRET or not FieldGuide.current(e): continue       # (secrets only show up in a scan)
		var d := player.global_position.distance_to(FieldGuide.where(e))
		if d < least:
			least = d
			best = e
	return best

## Ojos keeps an eye on the puzzle near the cadet, and on the one he is explaining: it changes as they work on it.
func watch() -> void:
	puzzle = eye.nearest(player.global_position + PuzzleEye.FEET, [420.0,550.0,700.0][clampi(Upgrades.get_level("ojos"),1,3)-1])
	if hinted.is_empty(): return
	var now := eye.read(hinted[0]) if hint_left > 0.0 else {}
	if now.is_empty(): hinted = []
	else: hinted[1] = now
	if pointed.is_empty(): return                              # one place, once: when that is done he says no more
	if now.is_empty() or now.steps.is_empty() or now.done != pointed[3] or now.steps[0][1] != pointed[2] or (now.steps[0][0] as Vector2).distance_to(pointed[0]) > 60.0: pointed = []

# ---------------------------------------------------------------- X
func use_power() -> bool:
	if model.is_empty():
		Field.notice.emit("THE SCOUT ONLY KEEPS YOU COMPANY   /   J  EQUIP A DRONE")
		return false
	var card: Dictionary = Field.CARD[model]
	if Field.power < Field.cost(model):
		Field.notice.emit("%s NEEDS A MOMENT TO CHARGE" % card.title)
		Sfx.play(self, preload("res://Assets/Sounds/drone_low.wav"), -16.0)
		return false
	if not call("do_" + model): return false
	Field.spend(Field.cost(model))
	Field.train(model,1)
	spin = 1.0
	return true

func reach() -> float: return Field.stat(model)

## Seconds until he points at something in the puzzle he explains (0: he would now).
func thinks() -> float: return 0.0 if hinted.is_empty() else maxf(float(asked.get(hinted[0][0].get_instance_id(), 0.0)) - out_for, 0.0)

## MK 1 says what the puzzle wants, MK 2 marks its parts, MK 3 points to one place, after a minute of trying. Never the answer.
func do_ojos() -> bool:
	var level=get_tree().current_scene
	if level and level.has_method("drone_hint") and level.drone_hint(Upgrades.get_level("ojos")):
		Sfx.play(self, preload("res://Assets/Sounds/drone_scan.wav"), -13.0)
		return true
	var found := eye.nearest(player.global_position + PuzzleEye.FEET, reach())
	if found.is_empty():
		Field.notice.emit("OJOS SEES NO PUZZLE AROUND HERE")
		return false
	hinted = found
	pointed = []
	var id: int = found[0][0].get_instance_id()
	var steps: Array = found[1].steps
	if Upgrades.get_level("ojos") >= 3 and not steps.is_empty():
		if asked.has(id) and out_for >= asked[id]: pointed = [steps[0][0], steps[0][1] if found[0][1] == "console" else "LOOK HERE", steps[0][1], found[1].done]
		if not asked.has(id) or not pointed.is_empty(): asked[id] = out_for + THINK
	hint_left = Field.stat("ojos", "time")
	view.show_marks([], 0.0, player.global_position, reach())
	Sfx.play(self, preload("res://Assets/Sounds/drone_scan.wav"), -13.0)
	return true

func do_finch() -> bool:
	var list := []
	for n: Node2D in finds(reach() * 1.6): list.append([n, Vector2.ZERO, FieldGuide.Kind.SECRET, "ORE" if n.is_in_group("scout_ore") else "", ""])
	view.show_marks(list, 7.0, player.global_position, reach() * 1.6)
	if list.is_empty(): Field.notice.emit("NOTHING OF VALUE AROUND HERE")
	Sfx.play(self, preload("res://Assets/Sounds/drone_scan.wav"), -13.0)
	return true

func do_iris() -> bool:
	var list := guide.filter(func(e: Array) -> bool: return FieldGuide.current(e) and player.global_position.distance_to(FieldGuide.where(e)) < reach())
	view.show_marks(list, 7.0, player.global_position, reach())
	if list.is_empty(): Field.notice.emit("NOTHING IRIS KNOWS AROUND HERE")
	Sfx.play(self, preload("res://Assets/Sounds/drone_scan.wav"), -13.0)
	return true

func do_mason() -> bool:
	var seconds := Field.stat("mason", "time")
	if player.in_water:
		var d := HideDome.new()
		d.player = player
		d.left = seconds
		player.get_parent().add_child(d)
	else:
		if built >= (2 if Upgrades.get_level("mason") >= 3 else 1):
			Field.notice.emit("MASON HAS TO TOUCH GROUND FIRST")
			return false
		built += 1
		lifted = false
		var facing := -1.0 if player.last_direction < 0.0 else 1.0
		if player.is_on_floor(): HardLight.build(player, player.global_position + Vector2(facing * 90.0, -74.0), reach(), seconds)
		else:                                                    # caught in mid-air
			HardLight.build(player, player.global_position + Vector2(0, 8.0), reach(), seconds)
			player.velocity.y = minf(player.velocity.y, 0.0)
	Sfx.play(self, preload("res://Assets/Sounds/drone_build.wav"), -12.0)
	return true

func do_lumen() -> bool:
	var f := Flare.new()
	f.player = player
	f.left = Field.stat("lumen", "time")
	f.reach = reach()
	f.way = -1.0 if player.last_direction < 0.0 else 1.0
	f.dark = darkness()
	f.position = global_position
	player.get_parent().add_child(f)
	Sfx.play(self, preload("res://Assets/Sounds/drone_flare.wav"), -14.0)
	return true

func do_patch() -> bool:
	if not Field.suit_refill(reach() / 100.0):
		Field.notice.emit("YOUR SUIT IS FINE HERE")
		return false
	Puff.burst(player.get_parent(), player.global_position + Vector2(0, -25), Vector2(16, 20), 26, Color(0.55, 1.0, 0.8), 1.0, Vector2(20, 90), 60.0, -90.0, Vector2(3, 6), 0.9)
	Sfx.play(self, preload("res://Assets/Sounds/drone_shield.wav"), -15.0)
	return true

func do_magpie() -> bool:
	var got := finds(reach()).filter(func(n: Node2D) -> bool: return n.is_in_group("scout_coins")).slice(0, int(Field.stat("magpie", "count")))
	if got.is_empty():
		Field.notice.emit("NO COINS CLOSE ENOUGH")
		return false
	for n in got: n.set("fetched", true)
	errand = (got[0] as Node2D).global_position
	errand_left = 0.45
	Sfx.play(self, preload("res://Assets/Sounds/drone_fetch.wav"), -13.0)
	return true

# ---------------------------------------------------------------- light
## How dark it is here, 0 .. 1, by whatever is tinting the scene.
func darkness() -> float:
	if dims.is_empty(): dims = get_tree().current_scene.find_children("*", "CanvasModulate", true, false) if get_tree().current_scene else []
	var dark := 0.0
	for d in dims:
		if is_instance_valid(d) and (d as CanvasModulate).is_visible_in_tree(): dark = maxf(dark, 1.0 - (d as CanvasModulate).color.g)
	return smoothstep(0.3, 0.8, dark)

func light() -> void:
	var on := darkness() * 0.95 if model == "lumen" else 0.0
	lamp.enabled = on > 0.02
	if not lamp.enabled: return
	lamp.energy = on * (0.95 + 0.05 * sin(clock * 9.0))
	lamp.scale = Vector2.ONE * (0.85 + 0.2 * Upgrades.get_level("lumen"))

func _draw() -> void:
	if model.is_empty(): return
	DroneArt.paint(self, Vector2.ZERO, model, Upgrades.get_level(model), clock)
