class_name SwingingSlabs extends GrovePuzzle
## THE SWINGING SLABS: four slabs of rock on two old cables that run over wheels: what goes down on one end comes up on the other. Whoever stands on a
## slab (or hangs from its ring) sends it down, and it stays where it is when they leave. Walls stand between them, each with one
## gap, so a slab is only any use at the height of the gap before it. From the left: P R Q S; P and Q share a cable, R and S the other.
@export var slabs := PackedFloat32Array()             ## where each hangs (x, from the node)
@export var high := 0.0                               ## the highest a slab goes (y)
@export var low := 600.0
@export var wheel := -560.0                          ## where the cables run
@export var start := PackedFloat32Array([0, 0])      ## how far down P and R are at first, 0 .. 1
@export var gaps := PackedInt32Array()               ## at which of five heights the gap in each wall is (0 the highest)
@export var far := 3000.0
const PAIR := [[0, false], [1, false], [0, true], [1, true]]
const HALF := 118.0
const PACE := 118.0
const ART := preload("res://Assets/Planet1/gorge/slab.png")
var bodies: Array[AnimatableBody2D] = []
var rings: Array[HookRing] = []
var down: Array[float] = [0.0, 0.0]
var speed: Array[float] = [0.0, 0.0]
var on := -1
var over := false
var creak := 0.0

func set_up() -> void:
	for i in slabs.size():
		var b := AnimatableBody2D.new()
		b.sync_to_physics = false
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(HALF * 2.0, 44)
		s.shape = r
		s.position = Vector2(0, 22)
		b.add_child(s)
		add_child(b)
		bodies.append(b)
		var h := HookRing.new()
		h.name = "SlabRing%d" % i
		h.chain = 0.0
		add_child(h)
		rings.append(h)
	home()

func home() -> void:
	down.assign([start[0] * (low - high), start[1] * (low - high)])
	set_down(0.0)

func y_of(i: int) -> float: return high + (down[PAIR[i][0]] if not PAIR[i][1] else low - high - down[PAIR[i][0]])

func set_down(delta: float) -> void:
	for i in slabs.size():
		var to := Vector2(slabs[i], y_of(i))
		var was := bodies[i].position
		bodies[i].position = to
		rings[i].position = to + Vector2(0, -150)
		rings[i].speed = (to - was) / delta if delta > 0.0 else Vector2.ZERO

func standing() -> int:
	var me := to_local(player.global_position)
	var power := player.get_node_or_null("SuitPower")
	for i in slabs.size():
		if power and power.hung == rings[i]: return i
		if player.is_on_floor() and absf(me.x - slabs[i]) < HALF + 10.0 and absf(me.y - y_of(i)) < 16.0: return i
	return -1

func work(delta: float) -> void:
	widen(inside(), 0.6, delta)
	on = standing()
	for k in 2:
		var to := 0.0
		if on >= 0 and PAIR[on][0] == k: to = -PACE if PAIR[on][1] else PACE
		speed[k] = move_toward(speed[k], to, delta * 260.0)
		var was := down[k]
		down[k] = clampf(down[k] + speed[k] * delta, 0.0, low - high)
		if down[k] == was: speed[k] = 0.0
	if speed[0] != 0.0 or speed[1] != 0.0:
		creak -= delta
		if creak < 0.0:
			creak = 1.7
			Sfx.play_part(self, "train_screech", -31.0, 0.3, 0.8, 0.6)
	set_down(delta)
	if solved: return
	var me := to_local(player.global_position)
	if on >= 0: over = true
	if over and player.has_flashed_red:
		over = false
		failed()
		get_tree().create_timer(0.9).timeout.connect(func() -> void: if not solved: home())
	if player.is_on_floor() and me.x > far: finish()

func level(i: int) -> int: return roundi((y_of(i) - high) / ((low - high) / 4.0))

func _draw() -> void:
	for k in 2:                                                      # the cables, from one slab up over both wheels and down to the other
		var i := k
		var j := k + 2
		var y := wheel + k * 46.0
		var a := Vector2(slabs[i], y)
		var b := Vector2(slabs[j], y)
		cable(Vector2(a.x, y_of(i) - 150), Vector2(a.x, y))
		cable(Vector2(b.x, y_of(j) - 150), Vector2(b.x, y))
		draw_rect(Rect2(a.x, y - 26, b.x - a.x, 6), HillsKit.INK)
		draw_rect(Rect2(a.x, y - 24, b.x - a.x, 2), HillsKit.STEEL)
		for p: Vector2 in [a, b]: wheel_at(p, (1.0 if p == a else -1.0) * down[k] / 24.0, k)
	for i in slabs.size():
		var p := Vector2(slabs[i], y_of(i)).round()
		for s: float in [-1.0, 1.0]: for n in 24:                      # the straps, up to the ring
			var q := (p + Vector2(s * 96.0, 0)).lerp(p + Vector2(0, -160), n / 24.0).snapped(Vector2(2, 2))
			draw_rect(Rect2(q - Vector2(3, 0), Vector2(6, 8)), HillsKit.INK)
			draw_rect(Rect2(q - Vector2(1, 0), Vector2(2, 8)), HillsKit.STEEL if n % 4 else HillsKit.STEEL.darkened(0.3))
		draw_texture_rect(ART, Rect2(p + Vector2(-132, -16), Vector2(264, 88)), false)
		var c := [HillsKit.AMBER, Color8(92, 170, 214)][PAIR[i][0]] as Color    # a stripe: which cable it hangs on
		for x: float in [-100.0, 92.0]: draw_rect(Rect2(p + Vector2(x - 2, 20), Vector2(14, 10)), c)
	for w in gaps.size(): if w > 0 and w < 4: pass

func cable(from: Vector2, to: Vector2) -> void:
	draw_rect(Rect2(from.x - 3, to.y, 6, from.y - to.y), HillsKit.INK)
	var y := to.y
	while y < from.y:
		draw_rect(Rect2(from.x - 1, y, 2, minf(8.0, from.y - y)), HillsKit.STEEL if int((y - from.y) / 8.0) % 3 else HillsKit.STEEL.darkened(0.3))
		y += 8.0

func wheel_at(p: Vector2, turn: float, k: int) -> void:
	for q: Array in [[-22, -38, 44, 44], [-28, -30, 56, 28]]: draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), HillsKit.INK)
	for q: Array in [[-20, -36, 40, 40], [-26, -28, 52, 24]]: draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), HillsKit.STEEL.darkened(0.15))
	for n in 4: draw_rect(Rect2((p + Vector2(0, -16) + Vector2.from_angle(turn + n * PI / 2.0) * 12.0).snapped(Vector2(2, 2)) - Vector2(3, 3), Vector2(6, 6)), HillsKit.INK)
	draw_rect(Rect2(p + Vector2(-5, -21), Vector2(10, 10)), [HillsKit.AMBER, Color8(92, 170, 214)][k])

## The fewest hops from here, for Ojos: [slab to go to, or -1 to wait on this one].
func ahead() -> int:
	var from := [on + 1 if on >= 0 else 0, clampi(level(0), 0, 4), clampi(level(1), 0, 4)]
	var queue := [[from, -2]]
	var seen := {}
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		var a: Array = s[0]
		if seen.has(a): continue
		seen[a] = true
		if a[0] == 5: return s[1]
		var lev := func(i: int) -> int: return 99 if i < 1 or i > 4 else (4 - a[1 + PAIR[i - 1][0]] if PAIR[i - 1][1] else a[1 + PAIR[i - 1][0]])
		if a[0] > 0:
			var n := a.duplicate()
			var k: int = 1 + PAIR[a[0] - 1][0]
			n[k] = clampi(n[k] + (-1 if PAIR[a[0] - 1][1] else 1), 0, 4)
			queue.append([n, s[1] if s[1] != -2 else -1])
		for d: int in [1, -1]:
			var to: int = a[0] + d
			if to < 0: continue
			var g: int = gaps[a[0] if d > 0 else to]
			var here: int = g if a[0] == 0 else lev.call(a[0])
			var there: int = g if to == 0 or to == 5 else lev.call(to)
			if here <= g + 1 and there == g: queue.append([[to, a[1], a[2]], s[1] if s[1] != -2 else to])
	return 0

func eye() -> Dictionary:
	var to := ahead()
	var at := Vector2(slabs[on], y_of(on)) if on >= 0 else Vector2(slabs[0], y_of(0))
	var say := "STAY ON THIS ONE FOR NOW"
	if to == 5:
		at = Vector2(far + 60, at.y)
		say = "OVER THERE"
	elif to > 0:
		at = Vector2(slabs[to - 1], y_of(to - 1) - 150)
		say = "HOOK THIS ONE NOW"
	return {"title": title, "goal": goal, "pieces": rings.map(func(r: HookRing) -> Array: return [r.global_position, "RING"]), "steps": [[to_global(at), say]], "done": maxi(on + 1, 0), "of": 5}
