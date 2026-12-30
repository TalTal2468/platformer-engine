class_name Passers extends Node2D
## People out in Retrania's street: they come out of a door, walk somewhere, stop at a window or to look at the sky, and
## go in at another. Everybody wears the same suit, with an outfit of their own over it. They have nothing to say and never get in the way. The child waves at the cadet.

const SHEET := preload("res://Assets/earth/townspeople.png")
const CELL := 48.0
const PX := 1.5                          # as big as the cadet's own pixels
const EYES: Array[Color] = [Color8(150, 216, 255), Color8(120, 240, 255), Color8(255, 214, 140), Color8(255, 178, 226), Color8(190, 236, 255), Color8(130, 255, 226), Color8(190, 255, 170), Color8(255, 230, 130), Color8(190, 206, 255)]
enum {OUT, WALK, STAND, WAVE, IN}
enum {COMMUTER, STUDENT, OLD, UMBRELLA, COURIER, PHONE, SHOPPER, CHILD, TEA}
const PACE: Array[float] = [62.0, 58.0, 30.0, 46.0, 84.0, 44.0, 42.0, 42.0, 40.0]

## Where there are doors, and places worth stopping at (x here).
@export var doors: Array[float] = []
@export var sights: Array[float] = []

class One:
	var who := 0
	var x := 0.0
	var goal := 0.0
	var stop := INF                       # somewhere on the way to stand for a while
	var left := false
	var state := OUT
	var wait := 0.0
	var clock := 0.0
	var gone := 0.0                       # how far they have walked (px)
	var again := 0.0                      # till the child waves again
	var by: One = null                    # who the child is out with

const NAMES := ["commuter", "student", "old", "umbrella", "courier", "phone", "shopper", "child", "tea"]     # (ParcelOwner)
var held: One = null                      # stands still: the cadet is talking to them
var all: Array[One] = []
var player: Player
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed = 26
	var owner_of := ParcelOwner.new()
	owner_of.name = "Owner"
	owner_of.crowd = self
	add_child(owner_of)
	for who in [COMMUTER, STUDENT, OLD, UMBRELLA, COURIER, PHONE, SHOPPER, TEA, COMMUTER, PHONE]:
		var o := One.new()
		o.who = who
		o.x = rng.randf_range(doors.min(), doors.max())
		o.clock = rng.randf() * 9.0
		o.state = WALK
		all.append(o)
		plan(o)
		if who == SHOPPER:
			var kid := One.new()
			kid.who = CHILD
			kid.by = o
			kid.x = o.x - 34.0
			kid.state = WALK
			all.append(kid)

## Somewhere to go, a fair way off, and perhaps something to look at on the way.
func plan(o: One) -> void:
	for i in 12:
		o.goal = doors[rng.randi() % doors.size()]
		if absf(o.goal - o.x) > 500.0: break
	o.left = o.goal < o.x
	o.stop = INF
	if o.who != COURIER and rng.randf() < 0.6:
		var s := sights[rng.randi() % sights.size()] + rng.randf_range(-24.0, 24.0)
		if s > minf(o.x, o.goal) + 40.0 and s < maxf(o.x, o.goal) - 40.0: o.stop = s

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	for o in all: live(o, delta)
	queue_redraw()

func live(o: One, delta: float) -> void:
	o.clock += delta
	if held and (o == held or held.by == o or o.by == held): return
	o.wait -= delta
	o.again -= delta
	if o.by: return child(o, delta)
	match o.state:
		OUT:
			if o.wait <= 0.0: o.state = WALK
		WALK:
			var aim := o.stop if o.stop != INF else o.goal
			step(o, aim, PACE[o.who], delta)
			if absf(aim - o.x) < 1.0:
				o.state = STAND if o.stop != INF else IN
				o.wait = rng.randf_range(4.0, 11.0) if o.state == STAND else 0.5
				o.stop = INF
		STAND:
			if o.wait <= 0.0:
				o.left = o.goal < o.x
				o.state = WALK
		IN:
			if o.wait <= 0.0:
				if o.wait > -4.0: return                       # indoors for a bit
				plan(o)
				o.state = OUT
				o.wait = 0.5

func step(o: One, aim: float, pace: float, delta: float) -> void:
	var was := o.x
	o.x = move_toward(o.x, aim, pace * delta)
	o.gone += absf(o.x - was)
	if o.x != was: o.left = o.x < was

func child(o: One, delta: float) -> void:
	var mum := o.by
	if o.state == WAVE:
		if o.wait <= 0.0: o.state = WALK
		return
	if mum.state in [IN, OUT]:
		if mum.state == IN: step(o, mum.x, 90.0, delta)
		else: o.x = mum.x
		return
	if player and o.again <= 0.0 and absf(player.global_position.x - global_position.x - o.x) < 110.0 and absf(player.global_position.y - global_position.y) < 120.0:
		o.state = WAVE
		o.wait = 1.8
		o.again = 25.0
		o.left = player.global_position.x - global_position.x < o.x
		return
	var aim := mum.x + (34.0 if mum.left else -34.0)
	if absf(aim - o.x) > 3.0: step(o, aim, 96.0 if absf(aim - o.x) > 30.0 else 44.0, delta)     # it runs to catch up

## 0 behind a door .. 1 out in the street
func shown(o: One) -> float:
	var s := o.by if o.by else o
	if s.state == OUT: return clampf(1.0 - s.wait / 0.5, 0.0, 1.0)
	if s.state == IN: return clampf(s.wait / 0.5, 0.0, 1.0)
	return 1.0

func walks(o: One) -> bool:
	if held and (o == held or held.by == o or o.by == held): return false
	if o.by: return o.state != WAVE and shown(o) == 1.0 and absf(o.by.x + (34.0 if o.by.left else -34.0) - o.x) > 3.0
	return o.state == WALK

func _draw() -> void:
	for o in all:
		var a := shown(o)
		if a <= 0.0: continue
		var on := walks(o)
		var frame := int(o.gone / 5.0) % 8 if on else int(o.clock * 9.0) % 8
		var hop := roundf(absf(sin(o.clock * 9.0)) * 3.0) if o.state == WAVE else 0.0
		draw_set_transform(Vector2(roundf(o.x / PX) * PX, -hop * PX), 0.0, Vector2(-PX if o.left else PX, PX))
		draw_texture_rect_region(SHEET, Rect2(-23, -42, CELL, CELL), Rect2((frame + (8 if on else 0)) * CELL, o.who * CELL, CELL, CELL), Color(1, 1, 1, a))
		eyes(o, on, frame, a)
		if o.who == TEA:
			for i in 3:
				var k := fposmod(o.clock * 0.5 + i / 3.0, 1.0)
				draw_rect(Rect2(13.0 + roundf(sin(o.clock * 1.6 + i * 2.0)), -19.0 - roundf(k * 7.0), 1, 1), Color(1, 1, 1, 0.45 * (1.0 - k) * a))
	draw_set_transform(Vector2.ZERO)

## Two lights behind the visor, like the cadet's: they blink, look down at a screen, and smile.
func eyes(o: One, on: bool, frame: int, a: float) -> void:
	var top := float(Explorer.VISOR["walk" if on else "idle"][frame]) - 37.0
	var small := o.who == CHILD
	var col := Color(EYES[o.who], a)
	var shut := fposmod(o.clock, 3.7) < 0.13
	for i in 2:
		var x := (1.0 if small else 3.0) + i * (4.0 if small else 5.0)
		var y := roundf(top * 0.75) if small else top
		var h := 4.0 if small else 6.0
		if o.state == WAVE:                                     # happy
			draw_rect(Rect2(x, y + 1.0, 2, 1), col)
			draw_rect(Rect2(x - 1.0, y + 2.0, 1, 2), col)
			draw_rect(Rect2(x + 2.0, y + 2.0, 1, 2), col)
			continue
		if o.who == PHONE:
			y += 3.0
			h = 3.0
		elif not on and fposmod(o.clock, 5.0) < 1.8: y -= 1.0   # up at the towers
		draw_rect(Rect2(x, y + (h * 0.5 if shut else 0.0), 2, 1.0 if shut else h), col)
		if not shut: draw_rect(Rect2(x, y, 1, minf(2.0, h)), Color(1, 1, 1, a))

## Who is out here, closest to `x` (here).
func closest(x: float) -> One:
	var best: One = null
	for o in all: if shown(o) >= 1.0 and (best == null or absf(o.x - x) < absf(best.x - x)): best = o
	return best
