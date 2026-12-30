@tool
class_name DockHand extends Node2D
## Someone at work in Nordhavn's harbour, in the same suit as everybody, dressed for the job. They stay where the work is: waving the crane in, welding, lashing boxes down,
## counting them, two on their break with something hot, painting the ship's side from a plank, clearing snow. And two
## elsewhere who also stay with their work: a weaver in Alto Cusco, and somebody painting the sea at Cape Meridian.

enum Job {SIGNAL, WELD, LASH, COUNT, BREAK, BREAK_TOO, PAINT, SHOVEL, WEAVE, DRAW}
## What each is called (ParcelOwner).
const NAMES := ["signal", "weld", "lash", "count", "break", "break", "painter", "shovel", "weaver", "artist"]
const SHEET := preload("res://Assets/earth/townspeople.png")
const CELL := 48.0
const FIRST := 9                           # the dock hands' first row in the picture
const PX := 1.5                            # as big as the cadet's own pixels
## Which picture, and for how long, round and round.
const WORK := [
	[[0, 0.5], [1, 0.22], [2, 0.5], [3, 0.22], [0, 0.5], [1, 0.22], [2, 0.5], [3, 0.22], [0, 3.4]],
	[[0, 0.16], [1, 0.16]],
	[[0, 0.35], [1, 0.3], [2, 0.7], [3, 0.35], [0, 0.35], [1, 0.3], [2, 0.7], [3, 1.8]],
	[[0, 0.8], [1, 0.25], [0, 0.5], [1, 0.25], [2, 1.2], [3, 2.6]],
	[[0, 2.2], [1, 1.6], [0, 1.4], [2, 1.0], [0, 1.0], [3, 1.6]],
	[[1, 1.4], [0, 1.8], [2, 1.0], [0, 1.6], [3, 1.2], [1, 1.2]],
	[[0, 0.3], [1, 0.25], [2, 0.4], [3, 0.25], [0, 0.3], [1, 0.25], [2, 0.4], [3, 0.25], [0, 1.6]],
	[[0, 0.3], [1, 0.5], [3, 0.2], [2, 0.5], [3, 0.35]],
	[[0, 0.5], [1, 0.4], [2, 0.5], [1, 0.4], [0, 0.5], [3, 0.9]],
	[[0, 0.35], [1, 0.35], [0, 0.35], [2, 0.6], [1, 0.3], [0, 0.4], [3, 2.6]]]

@export var job := Job.SIGNAL
@export var left := false
## The plank the painter sits on hangs this far under the rail (px).
@export var rope := 60.0

var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = fposmod(position.x * 0.37, 9.0)
	set_process(not Engine.is_editor_hint())
	if Engine.is_editor_hint(): return
	var o := ParcelOwner.new()                 # (LOST ON THE LINE: something could be theirs)
	o.name = "Owner"
	o.who = NAMES[job]
	if job == Job.PAINT: o.position = Vector2(0, -80)
	add_child(o)

func _process(delta: float) -> void:
	clock += delta
	if job in [Job.BREAK, Job.BREAK_TOO]: visible = Trader.city != "nordhavn"      # (the merchant comes down where they sit)
	queue_redraw()

func picture() -> int:
	var long := 0.0
	for w: Array in WORK[job]: long += w[1]
	var t := fposmod(clock, long)
	for w: Array in WORK[job]:
		t -= w[1]
		if t < 0.0: return w[0]
	return 0

## A pixel (or a few) in the picture's own places: x forward from the feet, y up.
func dot(x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2((-x - w if left else x) * PX, -y * PX, w * PX, h * PX), col)

func _draw() -> void:
	var burns := job == Job.WELD and fposmod(clock, 4.6) < 3.0
	match job:
		Job.PAINT: plank()
		Job.WELD: plate(burns)
		Job.WEAVE: loom()
		Job.DRAW: easel()
		Job.BREAK, Job.BREAK_TOO, Job.WEAVE:                               # a crate to sit on
			dot(-11, 6, 17, 6, Color8(132, 92, 74))
			dot(-11, 6, 17, 1, Color8(176, 128, 96))
			dot(-11, 3, 17, 1, Color8(92, 62, 58))
			for x in [-10, 4]: dot(x, 5, 1, 1, Color8(220, 200, 160))
		Job.SHOVEL:
			for r in 6: dot(16.0 + r, 1.0 + r, 18.0 - r * 2.6, 1, Color8(214, 226, 246) if r > 1 else Color8(160, 180, 220))
	var f := picture()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-PX if left else PX, PX))
	draw_texture_rect_region(SHEET, Rect2(-23, -42, CELL, CELL), Rect2(f * CELL, (FIRST + job) * CELL, CELL, CELL))
	draw_set_transform(Vector2.ZERO)
	if burns: sparks()
	match job:
		Job.BREAK, Job.BREAK_TOO: steam(14, 16 if f != 2 else 23)
		Job.SHOVEL:
			if f == 2: for k in 6: dot(18.0 + k * 1.9, 22.0 + fposmod(k * 2.3 + clock * 11.0, 6.0), 1, 1, Color(0.92, 0.96, 1.0, 0.8))
	if job not in [Job.WELD, Job.WEAVE, Job.DRAW]: breath()

## It is cold out here.
func breath() -> void:
	var k := fposmod(clock, 3.4)
	if k > 1.1: return
	for i in 4: dot(12.0 + k * 6.0 + i, 13.0 + k * 3.0 + i % 2, 2, 1 + i % 2, Color(0.9, 0.95, 1.0, 0.3 * (1.0 - k / 1.1)))

func steam(x: float, y: float) -> void:
	for i in 3:
		var k := fposmod(clock * 0.5 + i / 3.0, 1.0)
		dot(x + roundf(sin(clock * 1.6 + i * 2.0)), y + k * 6.0, 1, 1, Color(1, 1, 1, 0.4 * (1.0 - k)))

## What the welder is mending: a bent plate on two blocks.
func plate(burns: bool) -> void:
	dot(12, 1, 4, 1, Color8(92, 72, 88))
	dot(30, 1, 4, 1, Color8(92, 72, 88))
	dot(10, 3, 26, 2, Color8(92, 104, 140))
	dot(10, 3, 26, 1, Color8(150, 164, 200))
	dot(13, 3, 4, 1, Color8(255, 190, 96) if burns else Color8(214, 96, 60))

func sparks() -> void:
	var on := 0.7 + 0.3 * sin(clock * 47.0) * sin(clock * 31.0)
	var at := Vector2((-15.0 if left else 15.0) * PX, -4.0 * PX)
	Pix.disc(self, at, 34.0, Color(0.5, 0.85, 1.0, 0.07 * on), PX)
	Pix.disc(self, at, 18.0, Color(0.6, 0.9, 1.0, 0.13 * on), PX)
	Pix.disc(self, at, 6.0, Color(0.85, 1.0, 1.0, 0.8 * on), PX)
	for i in 12:
		var k := fposmod(clock * 1.9 + i * 0.377, 1.0)
		var go := Vector2(sin(i * 2.4) * 13.0 * k, 9.0 * k * (0.4 + fposmod(i * 0.61, 1.0)) - 17.0 * k * k)
		dot(15.0 + roundf(go.x), maxf(4.0 + roundf(go.y), 1.0), 1, 1, Color(1.0, 0.95 - k * 0.5, 0.6 - k * 0.5, 1.0 - k * 0.6))

## The painter's plank, its ropes up to the rail, the tin, and the fresh paint.
func plank() -> void:
	for x: float in [-15.0, 13.0]: dot(x, 5.0 + rope / PX, 1, rope / PX, Color8(196, 180, 160))
	dot(-17, 5, 32, 2, Color8(150, 106, 82))
	dot(-17, 5, 32, 1, Color8(196, 146, 108))
	dot(-16, 10, 5, 5, Color8(190, 196, 224))
	dot(-16, 10, 5, 1, Color8(180, 190, 240))

## A standing loom; the cloth grows on it, comes off, and a new one is begun.
func loom() -> void:
	const WOOL := [Color8(216, 62, 92), Color8(250, 206, 96), Color8(44, 158, 152), Color8(250, 240, 226), Color8(120, 78, 176), Color8(236, 112, 64)]
	var wood := Color8(150, 98, 70)
	for x: float in [15.0, 37.0]:
		dot(x, 30, 2, 30, wood)
		dot(x, 30, 1, 30, wood.lightened(0.25))
	dot(13, 31, 28, 2, wood.lightened(0.12))
	dot(14, 4, 26, 2, wood.darkened(0.2))
	for i in 9: dot(18.0 + i * 2.0, 29, 1, 25, Color(0.95, 0.9, 0.82, 0.55))
	var rows := int(fposmod(clock * 0.35, 23.0))
	for r in rows:
		var c: Color = WOOL[int(r / 2.0) % 6]
		dot(17, 5.0 + r, 19, 1, c)
		if r % 4 == 1: for i in 5: dot(18.0 + i * 4.0, 5.0 + r, 2, 1, WOOL[(int(r / 2.0) + 3) % 6])

## The sea, on a small canvas, stroke by stroke.
func easel() -> void:
	var wood := Color8(166, 116, 84)
	for i in 26:
		dot(16.0 - i * 0.22, 26.0 - i, 1, 1, wood)
		dot(32.0 + i * 0.22, 26.0 - i, 1, 1, wood.darkened(0.2))
	dot(14, 8, 21, 1, wood.lightened(0.2))
	dot(15, 28, 19, 19, Color8(250, 246, 236))
	var done := int(fposmod(clock * 0.8, 34.0))
	const SEA := [Color8(255, 196, 130), Color8(246, 150, 130), Color8(196, 120, 160), Color8(84, 150, 206), Color8(60, 120, 190), Color8(48, 98, 170)]
	for k in mini(done, 24):
		var r := int(k / 4.0)
		dot(16.0 + (k % 4) * 4.25, 27.0 - r * 2.8, 4, 3, SEA[r])
	if done > 25: dot(27, 25, 3, 3, Color8(255, 240, 190))
	if done > 27: for i in 3: dot(18.0 + i * 4.0, 13.0 - i, 3, 1, Color8(190, 230, 246))
