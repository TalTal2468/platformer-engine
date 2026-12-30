class_name GroveLife extends Node2D
## The animals of the grown wood. None of them can be touched or tamed, and none does any harm.
## HERD: mossbacks, grazing. One looks up, all look up; come nearer and they bolt, together. FLOCK: birds that sit still until you
## are nearly on top of them, and then all go up at once. RUNNER: goes up its trunk, and round to the other side of it.

enum Kind {HERD, FLOCK, RUNNER}
@export var kind := Kind.HERD
@export var many := 4
@export var span := 800.0             ## how far from here a herd goes; a runner's trunk is that wide
@export var hides := false            ## a herd that runs off into the trees when it comes to the end of that
@export var coat := 0                 ## a flock's colours
@export var tall := 620.0             ## how high a runner's trunk is good for

var player: Player
var beasts: Array = []
var clock := 0.0
var wary := 0.0                       # how long they stay on their guard
var calm := 0.0
var met := false
const MOSSBACK := preload("res://Assets/Planet1/grove/mossback.png")
const LEAFWING := preload("res://Assets/Planet1/grove/leafwing.png")
const BARKRUNNER := preload("res://Assets/Planet1/grove/barkrunner.png")
const BIG := 1.5

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r := RandomNumberGenerator.new()
	r.seed = hash(String(name))
	for i in many:
		var b := {"i": i, "k": r.randf(), "x": 0.0, "y": 0.0, "vx": 0.0, "vy": 0.0, "left": r.randf() < 0.5, "t": r.randf() * 4.0, "a": 1.0, "do": 0, "gait": 0.0, "go": 0.0}
		match kind:
			Kind.HERD: b.x = (r.randf() - 0.5) * 420.0 + (i - many / 2.0) * 60.0
			Kind.FLOCK: b.x = (i - (many - 1) / 2.0) * 34.0 + r.randf_range(-8.0, 8.0)
			Kind.RUNNER: b.y = -130.0 - r.randf() * 60.0
		b.home = b.x
		beasts.append(b)
	if kind != Kind.RUNNER: (func() -> void: for b: Dictionary in beasts: b.y = ground(b.x, 0.0)).call_deferred()

func ground(x: float, y: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(to_global(Vector2(x, y - 90)), to_global(Vector2(x, y + 160)), 1)
	if player: q.exclude = [player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return to_local(hit.position).y if hit and hit.collider is GroveGround else y

func _physics_process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var me := to_local(player.global_position)
	if absf(me.x) > span + 2200.0: return
	clock += delta
	if not met and me.length() < 420.0 and beasts.any(func(b: Dictionary) -> bool: return b.a > 0.5):
		met = true
		Wildlife.meet(["mossback", "leafwing", "barkrunner"][kind])
	match kind:
		Kind.HERD: herd(me, delta)
		Kind.FLOCK: flock(me, delta)
		Kind.RUNNER: runner(me, delta)
	queue_redraw()

func herd(me: Vector2, delta: float) -> void:
	var near := INF
	for b: Dictionary in beasts: if b.a > 0.5: near = minf(near, Vector2(b.x, b.y).distance_to(me))
	var hurry := player.velocity.length() > 480.0
	wary = maxf(wary - delta, 0.0)
	if near < 500.0: wary = 2.4
	if near < (360.0 if hurry else 250.0) and calm <= 0.0:              # one bolts, all bolt
		calm = 1.2
		if near > 120.0: Sfx.play_part(self, "walk_grass", -15.0, 0.0, 0.8, 1.5)
		for b: Dictionary in beasts:
			b.do = 2
			b.go = 1.1 + b.k * 0.8
			b.t = -b.k * 0.25                                              # not quite at the same moment
			b.left = b.x < me.x
	calm = maxf(calm - delta, 0.0)
	for b: Dictionary in beasts:
		b.t += delta
		var want := 0.0
		if b.do == 2:
			if b.t > 0.0: want = -470.0 if b.left else 470.0
			b.go -= delta
			var out: bool = absf(b.x) > span and (b.x < 0.0) == b.left
			if out and not hides:                                          # the end of the meadow: back, past the cadet if need be
				b.left = not b.left
				b.go = 1.6
			if out and hides: b.a = move_toward(b.a, 0.0, delta * 2.4)
			elif b.go <= 0.0 and absf(b.x - me.x) > 420.0: b.do = 0
		elif wary > 0.0: b.do = 1
		else:
			b.do = 0
			if b.t > 3.0 + b.k * 4.0:
				b.t = 0.0
				b.left = b.x > b.home if absf(b.x - b.home) > 60.0 else not b.left
				b.rest = false if b.get("rest", false) else fposmod(b.k * 31.0 + clock * 0.37, 1.0) > 0.6           # some lie down for a while
				if b.rest: b.t = -6.0 - b.k * 8.0
			if b.t < 0.9 and b.t >= 0.0 and not b.get("rest", false): want = -46.0 if b.left else 46.0
		if b.do != 0: b.rest = false
		if b.do == 1: b.left = me.x < b.x
		b.vx = move_toward(b.vx, want, delta * 1500.0)
		b.x += b.vx * delta
		b.gait += absf(b.vx) * delta
		if absf(b.vx) > 1.0: b.y = move_toward(b.y, ground(b.x, b.y), delta * 500.0)
		if b.a <= 0.0 and absf(me.x) > span + 900.0:                     # quiet again: they come back out
			b.x = b.home
			b.y = ground(b.x, 0.0)
			b.a = 1.0
			b.do = 0
			b.vx = 0.0

func flock(me: Vector2, delta: float) -> void:
	if wary <= 0.0 and (me.length() < 190.0 or me.length() < 280.0 and player.velocity.length() > 480.0):
		wary = 1.0
		calm = 0.0
		Sfx.play_part(self, "leaves", -9.0, 0.0, 1.6, 1.5)
		Puff.burst(self, Vector2(0, -20), Vector2(many * 16.0, 14), 18, Color8(58, 176, 130), 1.1, Vector2(30, 130), 180.0, 160.0, Vector2(2, 6), 1.0)
		for b: Dictionary in beasts:
			b.go = b.k * 0.22
			b.do = 1
			b.left = b.x < me.x if b.k < 0.8 else b.x > me.x
			b.vx = (-1.0 if b.left else 1.0) * (150.0 + 260.0 * fposmod(b.k * 7.3, 1.0))
			b.vy = -330.0 - 240.0 * fposmod(b.k * 3.7, 1.0)
	if wary <= 0.0:
		for b: Dictionary in beasts:                                       # a hop, now and then
			b.t += delta
			if b.t > 2.0 + b.k * 5.0:
				b.t = 0.0
				b.left = not b.left
		return
	calm += delta
	for b: Dictionary in beasts:
		b.go -= delta
		if b.go > 0.0: continue
		b.gait += delta
		b.vy = lerpf(b.vy, -120.0 + 40.0 * sin(clock * 2.0 + b.k * 9.0), delta * 0.8)
		b.x += b.vx * delta
		b.y += b.vy * delta
		if calm > 4.0: b.a = maxf(b.a - delta, 0.0)
	if calm > 25.0 and me.length() > 1100.0:
		wary = 0.0
		for b: Dictionary in beasts:
			b.x = b.home
			b.y = ground(b.x, 0.0)
			b.a = 1.0
			b.do = 0

func runner(me: Vector2, delta: float) -> void:
	for b: Dictionary in beasts:
		var d := Vector2(b.x, b.y).distance_to(me)
		if d < 250.0 and b.do != 1:
			b.do = 1
			b.t = 0.0
			Sfx.play_part(self, "wheel_gravel", -24.0, 0.0, 0.7, 1.9)
		if b.do == 1:
			b.t += delta
			if b.t > 5.0 and absf(me.x) > 520.0: b.do = 0
		var to: float = -tall + b.k * 60.0 if b.do == 1 else -130.0 - b.k * 60.0
		var was: float = b.y
		b.y = move_toward(b.y, to, delta * (340.0 if b.do == 1 else 44.0))
		b.vy = (b.y - was) / delta
		b.gait += absf(b.y - was)

func _draw() -> void:
	for b: Dictionary in beasts:
		var c := Color(1, 1, 1, b.a)
		if b.a <= 0.0: continue
		match kind:
			Kind.HERD:
				var small: float = 0.72 if b.i == many - 1 and many > 3 else 1.0                # a young one
				var u := fposmod(clock + b.k * 9.0, 9.0)
				var f := 0
				if absf(b.vx) > 200.0: f = 4 + int(b.gait / (19.0 * small)) % 8
				elif absf(b.vx) > 8.0: f = 12 + int(b.gait / (8.0 * small)) % 6
				elif b.do == 1: f = 3 if fposmod(clock * 1.3 + b.k * 5.0, 1.6) < 0.16 else 2
				elif b.get("rest", false): f = 18 + (int(clock * 2.4 + b.k * 4.0) % 2 if u < 6.0 else 0)
				else: f = 2 + int(u * 5.0) % 2 * int(u < 7.6) if u > 7.0 else int(clock * 2.8 + b.k * 3.0) % 2
				cell(self, MOSSBACK, Rect2(f * 76, 0, 76, 72), Vector2(b.x + (-5.0 if b.left else 5.0) * BIG * small, b.y + 5.0), b.left, BIG * small, c)
			Kind.FLOCK:
				var f := 6 + int((b.gait + b.k) * 15.0) % 6
				if b.go > 0.0 and b.do == 1: f = 5
				elif b.do == 0: f = sits(clock + b.k * 11.0, player != null and to_local(player.global_position).length() < 330.0)
				var hop := absf(sin(b.t * 9.0)) * 7.0 if b.do == 0 and b.t < 0.7 else 0.0
				cell(self, LEAFWING, Rect2(f * 36, (coat + int(b.k * 1.3)) % 3 * 32, 36, 32), Vector2(b.x, b.y + 5.0 - hop), b.left, BIG, c)
			Kind.RUNNER:
				var round_it := sin(b.gait * 0.016 + b.k * 3.0)
				var behind := cos(b.gait * 0.016 + b.k * 3.0) < -0.1 and absf(b.vy) > 60.0
				if behind: continue
				squirrel(self, Vector2(round_it * (span / 2.0 - 12.0), b.y), b.vy > 4.0, b.gait / 7.0 if absf(b.vy) > 4.0 else -1.0, c, clock + b.k * 5.0)

## What a bird does while nothing happens. watched: somebody is near, and one of them calls.
static func sits(t: float, watched := false) -> int:
	var u := fposmod(t, 8.0)
	if watched and fposmod(t, 1.4) < 0.4: return 1
	if u < 1.2: return 3 if int(u * 5.0) % 2 else 0                         # it pecks
	if u > 3.0 and u < 3.9: return 2                                        # looks behind it
	if u > 5.2 and u < 6.6: return 4 if fposmod(u, 0.5) < 0.38 else 0       # puts its wing in order
	return 0

static func cell(on: CanvasItem, t: Texture2D, from: Rect2, at: Vector2, left: bool, k: float, c := Color.WHITE) -> void: HillsLife.cell(on, t, from, at, left, k, c)

## Flat on the bark, head up. step: how far through its climb it is, below 0 it clings there and looks about.
static func squirrel(on: CanvasItem, at: Vector2, down: bool, step: float, c: Color, clock: float, k := 1.0) -> void:
	var f := int(step) % 6 if step >= 0.0 else (7 if fposmod(clock, 3.4) > 2.5 else 6)
	on.draw_set_transform(at.round(), PI if down else 0.0, Vector2(k, k) * BIG)
	on.draw_texture_rect_region(BARKRUNNER, Rect2(-18, -24, 36, 60), Rect2(f * 36, 0, 36, 60), c)
	on.draw_set_transform(Vector2.ZERO)

## pose: 0 grazing, 1 head up, 2-5 at a run, 6-9 walking, 10 lying. `at`: its feet.
static func paint(on: CanvasItem, pose: int, at: Vector2, left := false, c := Color.WHITE, k := 2.0) -> void:
	var f: int = 18 if pose == 10 else [0, 2][pose] if pose < 2 else 4 + (pose - 2) * 2 if pose < 6 else 12 + int((pose - 6) * 1.5)
	cell(on, MOSSBACK, Rect2(f * 76, 0, 76, 72), at + Vector2(-3.75 * k if left else 3.75 * k, 1.5 * k), left, k * 0.75, c)
