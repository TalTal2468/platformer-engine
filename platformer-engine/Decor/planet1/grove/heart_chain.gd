class_name HeartChain extends SapWorks
## The Heart's one machine. Sap sets in a bowl, the bowl weighs down a branch, the branch pulls the plug out of a fall, and the fall's
## water has to be turned to the tree, from a ledge only the other branch can lift the cadet to. There is sap for one bowl at a time,
## and one heavy seed. In the scene: Tap, Fork1, Fork2, the basins Step, A and B, RootBowls BowlA and BowlB, a Seed, limbs LimbA, LimbB.

const SAP_WEIGHT := 3
@export var unit := 60.0
@export var ring := 5                              ## the pull on branch A that takes the plug out
@export var plug := Vector2(330, -1200)            ## where the fall comes out of the roots
@export var turner := Vector2(-1010, -1030)       ## the fork in the water
@export var tree := Vector2(-1330, -140)           ## where the water goes in

var a: SapPart
var b: SapPart
var step: SapPart
var bowls: Array = []
var limbs: Array = []
var seed: HeavySeed
var held := false
var open := false                                   # the fall
var pour := 0.0                                    # how far the water has come (px)
var turned := false
var swing := 1.0
var stage := 0                                     # how many of the four lights are on
var still := 0.0
var sound: AudioStreamPlayer2D
var water: Node2D

func set_up() -> void:
	super()
	a = $A
	b = $B
	step = $Step
	bowls = [$BowlA, $BowlB]
	limbs = [$LimbA, $LimbB]
	seed = $Seed
	for l: RootLimb in limbs: l.set_meta("rest", l.position.y)
	limbs[0].mark = unit * ring
	water = Node2D.new()
	water.z_index = -1
	water.draw.connect(draw_water)
	add_child(water)
	sound = AudioStreamPlayer2D.new()
	sound.stream = Sfx.looped("waterfall")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -60.0
	sound.max_distance = 1500.0
	sound.position = plug
	add_child(sound)
	sound.play()
	if GameState.grove.get("seen", {}).has("HeartFall"):       # the plug is out for good
		open = true
		pour = 9999.0
		stage = 3

func restore() -> void:
	open = true
	turned = true
	swing = -1.0
	pour = 9999.0
	stage = 4

func weight(i: int) -> int: return (bowls[i] as RootBowl).weight() + (SAP_WEIGHT if [a, b][i].full else 0)
func pull(i: int) -> int: return weight(i) - weight(1 - i)

func work(delta: float) -> void:
	var held_before := held
	carry()
	if not held and not held_before: super(delta)
	else:
		for q: SapPart in basins: q.set_solid(player, delta)
		run_on(delta)
	for i in 2:
		var l: RootLimb = limbs[i]
		var to: float = l.get_meta("rest") + unit * pull(i)
		l.position.y = move_toward(l.position.y, to, delta * 110.0)
		l.right = move_toward(l.right, 1.0 if i == 0 and (open or pull(0) == ring and absf(l.position.y - to) < 1.0) else 0.0, delta * 3.0)
	if not open:
		if stage == 0 and (a.full or b.full): stage = 1
		still = still + delta if limbs[0].right >= 1.0 else 0.0
		if still > 0.3: pull_plug()
	else:
		pour += 620.0 * delta
	swing = move_toward(swing, -1.0 if turned else 1.0, delta * 3.0)
	sound.volume_db = lerpf(sound.volume_db, -15.0 if open else -60.0, 1.0 - exp(-delta * 2.0))
	if solved or not open or held: return
	if to_local(player.global_position).distance_to(turner + Vector2(0, 92)) < 80.0 and ask("TURN THE WATER", to_global(turner) + Vector2(0, -60)):
		turned = true
		Sfx.play(self, Sfx.knock(), -10.0)
		pour = long(trough_in())
		finish()
		stage = 4
		MiningState.say(self, "It's running down to the tree. All of it.")

func pull_plug() -> void:
	open = true
	pour = 0.0
	stage = 3
	GroveKit.keep("seen", "HeartFall")
	GroveKit.chime(self, -12.0, 1.1)
	Sfx.play_part(self, "stones_falling", -10.0, 0.0, 2.0, 0.9)
	Puff.burst(self, plug, Vector2(30, 20), 26, Color8(126, 62, 62), 0.9, Vector2(60, 180), 180.0, 300.0, Vector2(4, 6), 1.0)
	MiningState.say(self, "The branch pulled the plug out! There's water coming... but it runs right past the tree.")

## Nothing is won by a full basin alone here.
func fill(q: SapPart) -> void:
	q.full = true
	filled.append(q)
	GroveKit.chime(self, -20.0, 0.7)
	if filled.size() > limit: (filled.pop_front() as SapPart).full = false
	if not open and q == a and pull(0) != ring: failed()
	if open and q == b and pull(1) < 3: failed()

func run_on(delta: float) -> void:
	if ran < 0.0: return
	ran += pace * delta
	if ran >= long(run):
		ran = -1.0
		if run_to: fill(run_to)

func carry() -> void:
	if held and player.is_dead:
		held = false
		seed.position = seed.home
	if held: seed.position = to_local(player.global_position + Vector2(0, -58.0 * player.scale.y + 2.0 * sin(clock * 9.0) * (1.0 if absf(player.velocity.x) > 40.0 else 0.2)))
	elif seed.bowl: seed.position = seed.position.move_toward(seed.bowl.place(0), get_physics_process_delta_time() * 420.0)
	if not held and not inside(): return
	var me := to_local(player.global_position)
	if held:
		for q: RootBowl in bowls:
			if absf(q.position.x - me.x) < 70.0 and absf(me.y - q.position.y) < 60.0:
				if ask("PUT IT IN", to_global(q.position) + Vector2(0, -150)):
					held = false
					seed.bowl = q
					q.seeds.append(seed)
					q.shake = 1.0
					Sfx.play(self, Sfx.knock(), -12.0)
				return
		if player.is_on_floor() and Input.is_action_pressed("interact") and not down_before and player.can_move:
			held = false
			seed.position = me
			Sfx.play(self, Sfx.knock(), -18.0)
			if me.y > -20.0: seed.home = me
		return
	if seed.position.distance_to(me) < 72.0 and ask("PICK UP   2", to_global(seed.position) + Vector2(0, -110)):
		if seed.bowl:
			seed.bowl.seeds.erase(seed)
			seed.bowl.shake = 1.0
			seed.bowl = null
		held = true
		Sfx.play(self, Sfx.knock(), -20.0)

# ---------------------------------------------------------------- pictures
func trough_in() -> PackedVector2Array: return PackedVector2Array([plug + Vector2(0, 40), plug + Vector2(-30, 44), turner + Vector2(0, -16)])
func trough_out() -> PackedVector2Array: return PackedVector2Array([turner + Vector2(-36, 18), Vector2(tree.x, turner.y + 60), tree]) if turned else PackedVector2Array([turner + Vector2(30, 18), turner + Vector2(48, 40), Vector2(turner.x + 48, 0)])

func _draw() -> void:
	super()
	for i in 2:                                                # the root from each bowl to its branch
		var l: RootLimb = limbs[i]
		var x: float = l.position.x
		var top: float = l.get_meta("rest") - 330.0
		for q: Array in [[8.0, Color8(62, 34, 34)], [4.0, Color8(126, 62, 62)]]:
			for s: float in [-0.36, 0.36]: draw_rect(Rect2(x + s * l.wide - q[0] / 2.0, top, q[0], l.position.y - top + 4.0), q[1])
			GroveKit.cord(self, Vector2([a, b][i].position.x, -6), Vector2(bowls[i].position.x, -6), 0.0, q[1], q[0])
			GroveKit.cord(self, Vector2(bowls[i].position.x + (40 if i == 0 else -40), -30), Vector2(x - 0.36 * l.wide * (1.0 if i == 0 else -1.0), top), 0.0, q[1], q[0])
	for q: Array in [[14.0, Color8(62, 34, 34)], [8.0, Color8(126, 62, 62)]]:
		GroveKit.cord(self, Vector2(limbs[1].position.x - 90, limbs[1].get_meta("rest") - 330.0), Vector2(limbs[0].position.x + 90, limbs[0].get_meta("rest") - 330.0), -6.0, q[1], q[0])
		for x: float in [limbs[1].position.x - 60, limbs[0].position.x + 60]: GroveKit.cord(self, Vector2(x, -2300), Vector2(x, limbs[0].get_meta("rest") - 330.0), 0.0, q[1], q[0])
	for x: float in [-1090.0, -930.0]: for q: Array in [[10.0, Color8(62, 34, 34)], [6.0, Color8(126, 62, 62)]]: GroveKit.cord(self, Vector2(x, -2300), Vector2(x, -930), 0.0, q[1], q[0])      # what the ledge hangs from
	var slack := 0.0 if limbs[0].right > 0.0 and not open else 26.0       # ... and the one from branch A to the plug
	for q: Array in [[8.0, Color8(62, 34, 34)], [4.0, Color8(168, 90, 84)]]: GroveKit.cord(self, limbs[0].position + Vector2(limbs[0].wide * 0.4, 6), plug + Vector2(0, 14) if not open else limbs[0].position + Vector2(limbs[0].wide * 0.4 + 10, 190), slack, q[1], q[0])
	var way := trough_in()
	for p: Array in [[way[1], way[2]], [turner + Vector2(-36, 18), Vector2(tree.x, turner.y + 60)]]: trough(p[0], p[1])
	for i in 9:                                               # the mouth of the fall, and its plug
		var y := plug.y - 60.0 + i * 12.0
		var w := 60.0 - absf(i - 4) * 5.0
		draw_rect(Rect2(plug.x - w, y, w * 2.0, 12), Color8(62, 34, 34))
		draw_rect(Rect2(plug.x - w + 6, y, w * 2.0 - 12, 12), Color8(126, 62, 62) if i % 3 else Color8(148, 78, 78))
	for x: float in [-34.0, 0.0, 34.0]: GroveKit.cord(self, plug + Vector2(x, -56), plug + Vector2(x * 1.4, -1100), 0.0, Color8(103, 55, 55), 10.0)
	draw_rect(Rect2(plug.x - 24, plug.y - 22, 48, 54), Color8(30, 16, 14))
	if not open:
		draw_rect(Rect2(plug.x - 20, plug.y - 20, 40, 50), Color8(112, 98, 90))
		draw_rect(Rect2(plug.x - 20, plug.y - 20, 40, 6), Color8(172, 156, 142))
	for i in 9:                                               # the tongue that turns the water
		var u := i / 8.0
		var p := turner + Vector2(swing * (u - 0.5) * 72.0, (u - 0.5) * 34.0)
		draw_rect(Rect2((p - Vector2(7, 7)).snapped(Vector2(2, 2)), Vector2(14, 14)), Color8(52, 28, 26))
		draw_rect(Rect2((p - Vector2(5, 5)).snapped(Vector2(2, 2)), Vector2(10, 8)), Color8(148, 206, 196))
	for y in range(0, 60, 8): draw_rect(Rect2(turner.x - 2 + snappedf(3.0 * sin(y * 0.1), 2.0), turner.y + y, 6, 8), Color8(178, 118, 66))

func draw_water() -> void:
	if not open: return
	var left := pour
	for way: PackedVector2Array in [trough_in(), trough_out()]:
		for i in range(1, way.size()):
			var l := way[i].distance_to(way[i - 1])
			stream(way[i - 1], way[i], clampf(left / l, 0.0, 1.0))
			left -= l
			if left <= 0.0: return

func stream(from: Vector2, to: Vector2, u: float) -> void:
	var down := absf(to.y - from.y) > absf(to.x - from.x)
	var l := from.distance_to(to)
	for k in int(l * u / 6.0):
		var p := from.lerp(to, k * 6.0 / l).snapped(Vector2(2, 2))
		var w := 16.0 + 2.0 * floorf(2.0 + 2.0 * sin(k * 0.9 - clock * 14.0))
		if down:
			water.draw_rect(Rect2(p.x - w / 2.0, p.y, w, 8), Color8(112, 190, 196))
			water.draw_rect(Rect2(p.x - 4 + 4.0 * roundf(sin(k * 0.4 - clock * 9.0)), p.y, 6, 8), Color8(214, 244, 240))
		else:
			water.draw_rect(Rect2(p.x - 4, p.y - 6, 8, 12), Color8(112, 190, 196))
			if int(k - clock * 20.0) % 4 == 0: water.draw_rect(Rect2(p.x - 4, p.y - 6, 8, 4), Color8(214, 244, 240))
	if u >= 1.0 and down and to.y > -20.0:
		for k in 7: water.draw_rect(Rect2(to.x - 30 + k * 9, -4 - 4.0 * absf(roundf(2.0 * sin(clock * 9.0 + k * 1.7))), 6, 6), Color8(214, 244, 240, 200))

func draw_glow() -> void:
	super()
	var la: RootLimb = limbs[0]
	if not open:                                              # the ring branch A has to come down to
		var y: float = la.get_meta("rest") + la.mark + 9.0
		var x := la.position.x + la.wide * 0.5 + 34.0
		var c := GroveKit.GLOW.lerp(GroveKit.SAP, 1.0 - la.right)
		for k in 12: glow.draw_rect(Rect2((Vector2(x, y) + Vector2.from_angle(TAU * k / 12.0) * 20.0 - Vector2(3, 3)).snapped(Vector2(2, 2)), Vector2(6, 6)), Color(c, 0.6 + 0.3 * sin(clock * 2.4)))
		for k in int(la.wide / 20.0): glow.draw_rect(Rect2(la.position.x - la.wide / 2.0 + k * 20.0 + 4, y, 10, 2), Color(c, 0.4))
		glow.draw_rect(Rect2(x - 5, la.position.y + 4, 10, 10), Color(GroveKit.PALE, 0.95))
	elif not solved:
		for k in 8: glow.draw_rect(Rect2((turner + Vector2.from_angle(TAU * k / 8.0 + clock * 0.6) * 34.0 - Vector2(3, 3)).snapped(Vector2(2, 2)), Vector2(6, 6)), Color(GroveKit.GLOW, 0.8))
	for i in 2: GroveKit.text(glow, str(weight(i)), bowls[i].position + Vector2(0, 26), Color(1.0, 0.9, 0.66, 0.95), 20)

# ---------------------------------------------------------------- what comes next (for Ojos)
func send(to: SapPart) -> Array:
	var f1: SapPart = $Fork1
	var f2: SapPart = $Fork2
	if to == step: return ["turn", f1] if not f1.to_right else ["pour", tap]
	if f1.to_right: return ["turn", f1]
	if f2.to_right != (to == a): return ["turn", f2]
	return ["pour", tap]

func next() -> Array:
	if solved: return []
	if not open:
		if held: return ["put", bowls[0]]
		if seed.bowl == bowls[1]: return ["take", seed]
		if seed.bowl == null: return ["take", seed] if seed.position.y > -300.0 or step.full else send(step)
		return send(a)
	if held: return ["drop", null]
	if seed.bowl: return ["take", seed]
	if pull(1) <= -2 and to_local(player.global_position).y < -300.0: return ["water", null]
	if not b.full: return send(b)
	return send(a)

func eye() -> Dictionary:
	var n := next()
	if n.is_empty(): return {}
	var at := Vector2.ZERO
	var words := ""
	match n[0]:
		"turn", "pour":
			at = n[1].position + Vector2(0, n[1].handle)
			words = "TURN IT" if n[0] == "turn" else "POUR" if not (open and b.full) else "POUR, THEN RUN AND STAND ON THE LOW BRANCH"
		"put": at = n[1].position; words = "PUT IT IN HERE"
		"take": at = seed.position; words = "TAKE THE SEED"
		"drop": at = to_local(player.global_position); words = "PUT IT DOWN ANYWHERE"
		"water": at = turner; words = "TURN THE WATER"
	return {"title": title, "goal": goal, "pieces": [[to_global(limbs[0].position), "PULLS THE PLUG"], [to_global(limbs[1].position), "GOES UP TO THE LEDGE"]], "steps": [[to_global(at), words]], "done": stage, "of": 4}
