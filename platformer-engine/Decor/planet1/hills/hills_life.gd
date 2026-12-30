class_name HillsLife extends Node2D
## The animals of the foothills. WHISTLERS sit up by their burrows; one sees the cadet, whistles, and they are all under the ground until
## it is quiet again. GOATS stand on ledges where nothing should be able to stand; come close and they go up, one jump to a ledge.
## Neither can be touched, and neither does any harm.
enum Kind {WHISTLERS, GOATS}
@export var kind := Kind.WHISTLERS
@export var many := 4
@export var ledges := PackedVector2Array()        ## goats: the places they jump between, from the lowest up
const GOAT := preload("res://Assets/Planet1/hills/goat.png")
const WHISTLER := preload("res://Assets/Planet1/hills/whistler.png")
const BIG := 1.5
var player: Player
var beasts: Array = []
var clock := 0.0
var hush := 0.0
var met := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r := RandomNumberGenerator.new()
	r.seed = hash(String(name))
	for i in many:
		var b := {"k": r.randf(), "home": (i - (many - 1) / 2.0) * 120.0 + r.randf_range(-24.0, 24.0), "up": 1.0, "t": r.randf() * 5.0, "left": r.randf() < 0.5, "run": 0.0, "at": i, "from": Vector2.ZERO, "hop": 1.0}
		b.x = b.home
		beasts.append(b)

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var me := to_local(player.global_position)
	if absf(me.x) > 2200.0: return
	clock += delta
	if not met and me.length() < 520.0 and player.can_move:
		met = true
		Wildlife.meet(["whistler", "craggoat"][kind])
	if kind == Kind.WHISTLERS: whistlers(me, delta)
	else: goats(me, delta)
	queue_redraw()

func whistlers(me: Vector2, delta: float) -> void:
	var near := beasts.any(func(b: Dictionary) -> bool: return Vector2(b.x, 0).distance_to(me) < (330.0 if player.velocity.length() > 60.0 else 190.0))
	if near and hush <= 0.0: Sfx.play(self, call_of(), -21.0)
	if near: hush = 4.5
	hush -= delta
	for b: Dictionary in beasts:
		b.t -= delta
		if hush > 0.0:                                               # home, and down
			if absf(b.home - b.x) > 6.0:
				b.left = b.home < b.x
				b.x = move_toward(b.x, b.home, 260.0 * delta)
				b.run = 0.1
			elif b.t < 0.0 or b.up < 1.0 or b.k * 0.5 + 4.0 > hush: b.up = move_toward(b.up, 0.0, delta * 5.0)
			continue
		b.up = move_toward(b.up, 1.0, delta * 1.4) if hush < -b.k * 2.0 else b.up
		b.run -= delta
		if b.up < 1.0: continue
		if b.t < 0.0:
			b.t = 2.0 + b.k * 3.0 + fposmod(clock * 1.7, 2.0)
			b.go = b.home + sin(clock * 3.0 + b.k * 20.0) * 58.0
			b.left = b.go < b.x
		if b.has("go") and absf(b.go - b.x) > 4.0 and b.t < 2.2:
			b.x = move_toward(b.x, b.go, 60.0 * delta)
			b.run = 0.1

static func call_of() -> AudioStreamWAV:
	return ShipSfx.tone("whistler", 0.42, func(s: float) -> float: return sin(TAU * (2150.0 - 500.0 * s) * s) * minf(s * 60.0, 1.0) * exp(-s * 6.0) * 0.6)

func goats(me: Vector2, delta: float) -> void:
	for i in beasts.size():
		var b: Dictionary = beasts[i]
		b.t -= delta
		var here := ledges[b.at % ledges.size()]
		if b.hop < 1.0: b.hop = minf(b.hop + delta / 0.62, 1.0)
		elif here.distance_to(me) < 270.0 and b.t < 4.6 or b.t < 0.0:
			var free := []
			for k in ledges.size(): if not beasts.any(func(o: Dictionary) -> bool: return o.at == k) and ledges[k].distance_to(here) < 420.0 and ledges[k].distance_to(me) > 330.0: free.append(k)
			b.t = 5.0 + b.k * 7.0
			if free.is_empty(): continue
			b.from = here
			b.at = free[int(clock * 7.0) % free.size()]
			b.left = ledges[b.at].x < here.x
			b.hop = 0.0

func _draw() -> void:
	if kind == Kind.WHISTLERS:
		for b: Dictionary in beasts: burrow(self, Vector2(b.home, 2))
		for b: Dictionary in beasts:
			if b.up <= 0.0: continue
			var there: bool = absf(b.x - b.home) < 24.0
			if b.run > 0.0: runs(self, Vector2(b.x, 2), b.left, clock + b.k)
			else: sits(self, Vector2(b.x, -8 if there else 2), b.left, b.up, clock + b.k * 7.0, hush > 4.1)
		return
	for b: Dictionary in beasts:
		var to := ledges[b.at % ledges.size()]
		var u: float = b.hop
		var p: Vector2 = to if u >= 1.0 else (b.from as Vector2).lerp(to, u) - Vector2(0, 110.0 * 4.0 * u * (1.0 - u))
		goat(self, p, b.left, u if u < 1.0 else -1.0, clock + b.k * 9.0)

## A goat with its feet on `at`. hop: how far through a jump it is (0 .. 1), below 0 it stands. still: it has frozen where it is.
static func goat(on: CanvasItem, at: Vector2, left: bool, hop: float, time: float, still := false) -> void:
	var f := 0
	if hop >= 0.0: f = 9 if hop < 0.12 or hop > 0.92 else 10 if hop < 0.6 else 11
	elif still: f = 2
	else:
		var u := fposmod(time, 11.0)
		if u > 7.0 and u < 9.4: f = int(time * 4.0) % 2
		elif u > 9.6: f = 2
	cell(on, GOAT, Rect2(f * 56, 0, 56, 48), at + Vector2(0, 4), left, BIG)

static func sits(on: CanvasItem, at: Vector2, left: bool, up: float, time: float, calls := false) -> void:
	var f := 3 if calls else (2 if fposmod(time, 6.0) > 4.8 else int(time * 1.6) % 2)
	var h := roundf(31.0 * clampf(up, 0.0, 1.0))
	if h > 1.0: cell(on, WHISTLER, Rect2(f * 32, 0, 32, h), at, left, BIG)

static func runs(on: CanvasItem, at: Vector2, left: bool, time: float) -> void: cell(on, WHISTLER, Rect2(128 + int(time * 16.0) % 6 * 32, 0, 32, 31), at, left, BIG)
static func burrow(on: CanvasItem, at: Vector2) -> void: HillsKit.picture(on, Rect2(152, 20, 40, 20), at)

static func cell(on: CanvasItem, t: Texture2D, from: Rect2, at: Vector2, left: bool, k: float, c := Color.WHITE) -> void:
	var s := from.size * k
	on.draw_texture_rect_region(t, Rect2((at - Vector2(s.x / 2.0, s.y)).round(), Vector2(-s.x if left else s.x, s.y)), from, c)

## For the wildlife pages. (Those know how big the old, smaller pictures were: k is for them.)
static func paint(c: CanvasItem, id: String, at: Vector2, k: float, time: float, tint: Color) -> void:
	var goat_ := id == "craggoat"
	var f := Rect2((1 if goat_ and fmod(time, 5.0) > 3.4 and int(time * 4.0) % 2 else 0) * 56, 0, 56, 48) if goat_ else Rect2((2 if fmod(time, 6.0) > 4.8 else int(time * 1.6) % 2) * 32, 0, 32, 32)
	var s := f.size * maxf(0.75, k * 0.5)
	c.draw_texture_rect_region(GOAT if goat_ else WHISTLER, Rect2((at - s / 2.0).round(), s), f, tint)
