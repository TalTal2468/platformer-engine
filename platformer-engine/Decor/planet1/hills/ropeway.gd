class_name Ropeway extends GrovePuzzle
## ASTRA-4 brought their crates over here on a cable that runs by itself: the weight at the far end still pulls. Let the brake go, and
## the rings travel. Hang on (C held) and ride; let go in time where a rock stands in the way.
@export var posts := PackedVector2Array()
@export var feet := PackedFloat32Array()
@export var sag := 0.0
@export var far := 3200.0
@export var pace := 165.0
@export var every := 420.0
@export var drop := 58.0                         ## how far below the cable a ring hangs
@export var brake := Vector2.ZERO
var rings: Array[HookRing] = []
var gone := 0.0
var run := 0.0
var ridden := false

func set_up() -> void:
	for i in int(ceilf((posts[-1].x - posts[0].x) / every)):
		var r := HookRing.new()
		r.name = "Car%d" % i
		r.chain = drop - 6.0
		add_child(r)
		rings.append(r)
	move(0.0)

func restore() -> void: run = 1.0
func started() -> bool: return run > 0.0 or solved
func long() -> float: return every * rings.size()

func work(delta: float) -> void:
	if not started():
		var d := player.global_position.distance_to(to_global(brake))
		if d < 74.0 and ask("LET THE BRAKE GO", to_global(brake) + Vector2(0, -130)):
			run = 0.01
			Sfx.play_part(self, "train_screech", -24.0, 0.2, 1.2, 1.3)
	elif run < 1.0: run = minf(run + delta * 0.7, 1.0)
	move(delta)
	if solved: return
	var x := to_local(player.global_position).x
	if x > posts[0].x + 400.0 and not player.is_on_floor(): ridden = true
	if ridden and player.has_flashed_red:
		ridden = false
		failed()
	if player.is_on_floor() and x > far: finish()

func move(delta: float) -> void:
	gone += pace * run * delta
	for i in rings.size():
		var x := posts[0].x + fposmod(gone + i * every, long())
		var was := rings[i].position
		rings[i].position = Vector2(x, HillsKit.cable_y(posts, sag, minf(x, posts[-1].x)) + drop)
		var shut := x > posts[-1].x - 30.0 or x < posts[0].x + 30.0
		rings[i].shut = shut
		rings[i].visible = x < posts[-1].x and x > posts[0].x
		rings[i].speed = (rings[i].position - was) / delta if delta > 0.0 and absf(x - was.x) < 60.0 else Vector2.ZERO

func _draw() -> void:
	for i in posts.size(): HillsKit.post(self, posts[i], feet[i])
	HillsKit.cable(self, posts, sag)
	for r in rings: if r.visible:                                       # the wheel each one runs on
		var p := (r.position - Vector2(0, drop)).snapped(Vector2(2, 2))
		draw_rect(Rect2(p + Vector2(-12, -10), Vector2(24, 14)), HillsKit.INK)
		draw_rect(Rect2(p + Vector2(-10, -8), Vector2(20, 10)), HillsKit.AMBER.darkened(0.15))
		draw_rect(Rect2(p + Vector2(-10, -8), Vector2(20, 2)), HillsKit.AMBER.lightened(0.3))
		draw_rect(Rect2(p + Vector2(-2 if int(gone / 12.0) % 2 == 0 else 2, -4), Vector2(4, 4)), HillsKit.INK)
	var on := started()                                                 # the brake: a box, a lever
	for q: Array in [[-18, -40, 36, 40, HillsKit.INK], [-16, -38, 32, 36, HillsKit.STEEL.darkened(0.3)], [-16, -38, 32, 4, HillsKit.STEEL], [-10, -28, 20, 6, HillsKit.AMBER]]:
		draw_rect(Rect2(brake + Vector2(q[0], q[1]), Vector2(q[2], q[3])), q[4])
	for i in 9:
		var p := (brake + Vector2((1.0 if on else -1.0) * i * 3.0, -40 - i * 5)).snapped(Vector2(2, 2))
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), HillsKit.INK)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), HillsKit.STEEL if i < 7 else HillsKit.AMBER)

func eye() -> Dictionary:
	if not started(): return {"title": title, "goal": goal, "pieces": [[to_global(brake), "BRAKE"]], "steps": [[to_global(brake) + Vector2(0, -50), "LET IT GO"]], "done": 0, "of": 2}
	var best: HookRing = null
	for r in rings: if r.open() and r.global_position.x > player.global_position.x - 40.0 and (best == null or r.position.x < best.position.x): best = r
	if best == null: return {}
	return {"title": title, "goal": goal, "pieces": [], "steps": [[best.global_position, "HANG ON TO THIS ONE. HOLD C"]], "done": 1, "of": 2}
