class_name RootScale extends SeedPuzzle
## Branches joined by one root, like the pans of a scale: what lies in a branch's bowl pulls it down, and lifts all the others.
## Bowl and limb belong together in the order they stand in the tree. Solved with every branch at its ring.

@export var unit := 70.0                          ## how far one more weighs a branch down
@export var answer: PackedInt32Array = []        ## what the rings ask for in each bowl
@export var fill_with := []                       ## the seeds (by number) in each bowl for that

var limbs: Array = []
var still := 0.0

func set_up() -> void:
	super()
	limbs = parts(RootLimb)
	for i in limbs.size():
		limbs[i].set_meta("rest", limbs[i].position.y)
		limbs[i].mark = off(answer, i)

func off(w: Array, i: int) -> float:
	var sum := 0
	for v: int in w: sum += v
	return roundf(unit * (w[i] - float(sum) / w.size()))

func now() -> Array: return bowls.map(func(b: RootBowl) -> int: return b.weight())

func restore() -> void:
	fill(fill_with)
	for i in limbs.size(): limbs[i].position.y = limbs[i].get_meta("rest") + limbs[i].mark

func work(delta: float) -> void:
	super(delta)
	var w := now()
	var all := true
	for i in limbs.size():
		var l: RootLimb = limbs[i]
		var to: float = l.get_meta("rest") + off(w, i)
		var ok := absf(off(w, i) - l.mark) < 1.0
		l.position.y = move_toward(l.position.y, to, delta * 110.0)
		l.right = move_toward(l.right, 1.0 if ok and absf(l.position.y - to) < 1.0 else 0.0, delta * 3.0)
		all = all and l.right >= 1.0
	still = still + delta if all else 0.0
	if still > 0.4 and not solved: finish()

func placed() -> void:
	Sfx.play_part(self, "tree_fall", -26.0, 1.0, 1.0, 1.5)
	if held == null and seeds.all(func(s: HeavySeed) -> bool: return s.bowl != null) and range(limbs.size()).any(func(i: int) -> bool: return absf(off(now(), i) - limbs[i].mark) >= 1.0): failed()

func _draw() -> void:
	if limbs.is_empty(): return
	var top := INF
	for l: RootLimb in limbs: top = minf(top, l.get_meta("rest") - 190.0)
	for i in limbs.size():                                    # the root from the bowl, up over the top and down to the branch
		var x: float = limbs[i].position.x + limbs[i].side * -limbs[i].wide * 0.36
		for q: Array in [[8.0, Color8(62, 34, 34)], [4.0, Color8(126, 62, 62)]]:
			draw_rect(Rect2(x - q[0] / 2.0, top, q[0], limbs[i].position.y - top + 4.0), q[1])
			GroveKit.cord(self, bowls[i].position + Vector2(44 * -limbs[i].side, -30), Vector2(x + 26.0 * -limbs[i].side, top), 0.0, q[1], q[0])
	for q: Array in [[14.0, Color8(62, 34, 34)], [8.0, Color8(126, 62, 62)]]: GroveKit.cord(self, Vector2(limbs[0].position.x - 120, top), Vector2(limbs[-1].position.x + 120, top), -8.0, q[1], q[0])

func draw_glow() -> void:
	for l: RootLimb in limbs:                                 # the ring each branch should come to
		var y: float = l.get_meta("rest") + l.mark + 9.0
		var x := l.position.x - l.side * -l.wide * 0.5 - l.side * -46.0
		x = l.position.x + l.side * (l.wide * 0.5 + 34.0)
		var c := GroveKit.GLOW.lerp(GroveKit.SAP, 1.0 - l.right)
		var a := 0.6 + 0.3 * sin(clock * 2.4) + l.right * 0.4
		for k in 12:
			var p := Vector2.from_angle(TAU * k / 12.0) * 20.0
			glow.draw_rect(Rect2((Vector2(x, y) + p - Vector2(3, 3)).snapped(Vector2(2, 2)), Vector2(6, 6)), Color(c, a))
		for k in int(l.wide / 20.0): glow.draw_rect(Rect2(l.position.x - l.wide / 2.0 + k * 20.0 + 4, y, 10, 2), Color(c, a * 0.55))
		glow.draw_rect(Rect2(x - 5, l.position.y + 4, 10, 10), Color(GroveKit.PALE, 0.95))           # ... and where it is
	weights()

func eye() -> Dictionary:
	var steps := []
	for i in bowls.size(): for s: int in fill_with[i]:
		if seeds[s].bowl != bowls[i]: steps.append([seeds[s].global_position, "THE SEED OF %d" % seeds[s].weight, bowls[i].global_position + Vector2(0, -40)])
	if steps.is_empty(): return {}
	return {"title": title, "goal": goal, "pieces": bowls.map(func(b: RootBowl) -> Array: return [b.global_position, "BOWL"]), "steps": steps, "done": seeds.size() - steps.size(), "of": seeds.size()}
