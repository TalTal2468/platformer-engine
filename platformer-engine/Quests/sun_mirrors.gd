class_name SunMirrors extends Node2D
## THE ROOM OF MIRRORS: sunlight falls in through the roof and has to reach the lens on the wall. Each lever turns one or two
## of the five mirrors over. The node sits on the room's floor, at its left end.

const MIRRORS := [Vector2(260, -130), Vector2(470, -130), Vector2(470, -320), Vector2(800, -320), Vector2(800, -220)]
const RIGHT_WAY := [true, false, false, true, true]          # leaning like \ (true) or / (false)
const LEVERS := [[160.0, [4, 0]], [370.0, [0, 2]], [590.0, [1, 4]], [705.0, [2, 3]], [930.0, [3]]]
const START := [1, 2, 3]                                     # the levers that were pulled wrong
const LENS := Vector2(1080, -220)
@export var quest := "sunroom"
@export var roof := -440.0

var lean := []
var show_lean := [0.0, 0.0, 0.0, 0.0, 0.0]
var pulled := [0.0, 0.0, 0.0, 0.0, 0.0]
var path: PackedVector2Array = []
var solved := false
var player: Player
var prompt: WallSign
var down_before := true
var clock := 0.0
var glory := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = SideRoom.unshaded()
	z_index = 1
	player = get_tree().get_first_node_in_group("player") as Player
	prompt = WallSign.new()
	prompt.text = "F - PULL"
	prompt.modulate.a = 0.0
	prompt.z_index = 7
	add_child(prompt)
	lean = RIGHT_WAY.duplicate()
	solved = Quests.has(quest, "lens")
	if not solved: for i: int in START: turn(i)
	for i in 5: show_lean[i] = 1.0 if lean[i] else -1.0
	trace()

func turn(i: int) -> void: for m: int in LEVERS[i][1]: lean[m] = not lean[m]

## Follow the light from the roof, mirror by mirror.
func trace() -> bool:
	path = [Vector2(MIRRORS[0].x, roof)]
	var d := Vector2.DOWN
	for hop in 12:
		var at := path[path.size() - 1]
		var best := -1
		for i in 5:
			var to: Vector2 = MIRRORS[i] - at
			if to.length() > 1.0 and to.normalized().dot(d) > 0.999 and (best < 0 or to.length() < (MIRRORS[best] - at).length()): best = i
		if best < 0:
			var end := at + d * 2000.0
			path.append(Vector2(clampf(end.x, 0.0, LENS.x), clampf(end.y, roof, 0.0)))
			return path[path.size() - 1].distance_to(LENS) < 2.0
		path.append(MIRRORS[best])
		d = Vector2(d.y, d.x) if lean[best] else Vector2(-d.y, -d.x)
	return false

## The levers that still have to be pulled (for Ojos).
func to_pull() -> Array:
	for n in 32:
		var now := lean.duplicate()
		for i in 5: if n >> i & 1: for m: int in LEVERS[i][1]: now[m] = not now[m]
		if now == RIGHT_WAY: return range(5).filter(func(i: int) -> bool: return n >> i & 1)
	return []

func _process(delta: float) -> void:
	if player == null: return
	var me := player.global_position - global_position
	if absf(me.x - 600.0) > 1400.0 or absf(me.y) > 900.0: return
	clock += delta
	glory = move_toward(glory, 1.0 if solved else 0.0, delta * 0.8)
	for i in 5:
		show_lean[i] = move_toward(show_lean[i], 1.0 if lean[i] else -1.0, delta * 7.0)
		pulled[i] = move_toward(pulled[i], 0.0, delta * 3.0)
	var best := -1
	if player.can_move and not solved and Quests.active(quest):
		for i in 5: if absf(me.x - LEVERS[i][0]) < 46.0 and me.y > -40.0: best = i
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if best >= 0 else 0.0, delta * 8.0)
	if best >= 0: prompt.position = Vector2(LEVERS[best][0] - 46.0, -108.0)
	var down := Input.is_action_pressed("interact")
	if down and not down_before and best >= 0:
		turn(best)
		pulled[best] = 1.0
		Sfx.play_part(self, "stones_falling", -18.0, 0.0, 0.5, 1.4)
		if trace():
			solved = true
			Sfx.play(self, Sfx.alien(), -12.0)
			Quests.collect(quest, "lens")
	down_before = down
	queue_redraw()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

const INK := Color8(26, 22, 36)
const BRONZE := Color8(176, 128, 72)
const SKY_AT := Vector2(636, -236)                       # the carved sky on the wall (SideRoom.sun_temple)

func _draw() -> void:
	for i in 5: wires(i)
	for i in 5: arm(i)
	var a := 0.8 + 0.1 * sin(clock * 3.0)
	for k in 6: b(MIRRORS[0].x - 34 - k * 5, roof + 24, 68 + k * 10, -roof - 24 - 8 * k, Color(1.0, 0.95, 0.7, 0.022))       # the day, coming in with the ray
	for i in path.size() - 1:
		var r := Rect2(path[i], Vector2.ZERO).expand(path[i + 1])
		draw_rect(r.grow(14.0), Color(1.0, 0.82, 0.4, 0.1 * a)); draw_rect(r.grow(8.0), Color(1.0, 0.88, 0.5, 0.22 * a))
		draw_rect(r.grow(4.0), Color(1.0, 0.93, 0.62, 0.55 * a)); draw_rect(r.grow(2.0), Color(1.0, 0.99, 0.88, a))
		var long := path[i].distance_to(path[i + 1])
		for k in int(long / 34.0):                       # dust in it
			var u := fposmod(k * 0.618 + clock * 0.03, 1.0)
			var p := path[i].lerp(path[i + 1], u) + Vector2(sin(clock + k * 2.0), cos(clock * 0.8 + k)) * 9.0
			b(snappedf(p.x, 2.0), snappedf(p.y, 2.0), 2, 2, Color(1, 1, 0.9, 0.8))
	for i in 5: mirror(i)
	var last := path[path.size() - 1]
	if not solved:                                       # where it ends for nothing, the stone warms up
		Pix.disc(self, last, 14.0 + 2.0 * sin(clock * 4.0), Color(1.0, 0.8, 0.45, 0.25), 2.0); Pix.disc(self, last, 8.0, Color(1.0, 0.96, 0.8, 0.8), 2.0)
	for i in 5: lever(i)
	lens()
	if glory > 0.0: heaven()

## Copper let into the wall, from a lever to the mirrors it turns. It runs bright when the lever is pulled.
func wires(i: int) -> void:
	var on := pulled[i] as float
	var c := Color8(92, 70, 62).lerp(Color(0.5, 1.0, 0.9), clampf(on * 1.6, 0.0, 1.0))
	var x: float = LEVERS[i][0]
	var y := -62.0 - i * 9.0
	b(x - 1, y, 2, -y, c)
	for m: int in LEVERS[i][1]:
		var to: Vector2 = MIRRORS[m]
		var side := to.x + 14.0 + i * 4.0
		b(minf(x, side), y, absf(side - x) + 2.0, 2, c); b(side, to.y, 2, y - to.y, c); b(to.x, to.y, side - to.x, 2, c)
		b(side - 2, y - 2, 6, 6, c.darkened(0.2))

## What a mirror is held by: a chain from the roof, or a post from the floor.
func arm(i: int) -> void:
	var m: Vector2 = MIRRORS[i]
	if i == 0:
		b(m.x - 5, m.y, 10, -m.y, INK); b(m.x - 3, m.y, 6, -m.y, BRONZE.darkened(0.3)); b(m.x - 3, m.y, 2, -m.y, BRONZE.lightened(0.2))
		for q: Array in [[-14.0, 28.0, 14.0], [-10.0, 20.0, 24.0]]: b(m.x + q[0], -q[2], q[1], 12, INK); b(m.x + q[0] + 2, -q[2] + 2, q[1] - 4, 8, BRONZE.darkened(0.15)); b(m.x + q[0] + 2, -q[2] + 2, q[1] - 4, 2, BRONZE.lightened(0.35))
		b(m.x - 7, m.y * 0.55, 14, 8, INK); b(m.x - 5, m.y * 0.55 + 2, 10, 4, BRONZE)
		return
	var top := roof + 32.0 if i != 4 else (MIRRORS[3] as Vector2).y + 30.0
	var n := int((m.y - top) / 10.0)
	for k in n:
		var y := top + k * 10.0
		if k % 2: b(m.x - 1, y, 2, 12, BRONZE.darkened(0.1))
		else: b(m.x - 4, y, 8, 12, INK); b(m.x - 3, y + 1, 6, 10, BRONZE.darkened(0.25)); b(m.x - 1, y + 3, 2, 6, INK)
	if i != 4: b(m.x - 14, top - 8, 28, 12, INK); b(m.x - 12, top - 6, 24, 8, BRONZE.darkened(0.2)); b(m.x - 12, top - 6, 24, 2, BRONZE.lightened(0.3))

## A disc of polished metal in a bronze ring, seen from the side.
func mirror(i: int) -> void:
	var m: Vector2 = MIRRORS[i]
	var t: float = show_lean[i]
	var gleam := int(fposmod(clock * 9.0 + i * 7.0, 60.0)) - 14
	for part in 4:
		for k in range(-15, 16):
			var p := (m + Vector2(k * 2.0, k * 2.0 * t)).snapped(Vector2(2, 2))
			var end := absi(k) > 12
			match part:
				0: b(p.x - 5, p.y - 7, 10, 14, INK)
				1: b(p.x - 3, p.y - 5, 6, 10, BRONZE.darkened(0.25) if end else BRONZE)
				2: if not end: b(p.x - 3, p.y - 5, 6, 4, Color8(214, 246, 246) if k != gleam and k != gleam + 1 else Color.WHITE); b(p.x - 3, p.y + 3, 6, 2, Color8(120, 176, 190))
				3: if absi(k) == 14: b(p.x - 5, p.y - 5, 10, 10, INK); b(p.x - 3, p.y - 3, 6, 6, BRONZE.lightened(0.45))
	var turn := t * 0.8
	for k in 8: var q := (m + Vector2.from_angle(k * TAU / 8.0 + turn) * 11.0).snapped(Vector2(2, 2)); b(q.x - 3, q.y - 3, 6, 6, INK)
	Pix.disc(self, m, 10.0, INK, 2.0); Pix.disc(self, m, 8.0, BRONZE.darkened(0.1), 2.0); Pix.disc(self, m, 4.0, BRONZE.lightened(0.5), 2.0)

func lever(i: int) -> void:
	var x: float = LEVERS[i][0]
	var stone := Color8(124, 118, 142)
	b(x - 24, -10, 48, 10, INK); b(x - 22, -8, 44, 8, stone.darkened(0.2)); b(x - 22, -8, 44, 2, stone.lightened(0.25))
	b(x - 18, -30, 36, 22, INK); b(x - 16, -28, 32, 20, stone); b(x - 16, -28, 32, 4, stone.lightened(0.3)); b(x + 10, -24, 6, 16, stone.darkened(0.3))
	for k in LEVERS[i][1].size(): b(x - 10 + k * 12, -20, 6, 6, INK); b(x - 9 + k * 12, -19, 4, 4, Color(0.5, 1.0, 0.9) if solved or pulled[i] > 0.0 else BRONZE.lightened(0.3))       # how many mirrors it turns
	var t: float = -12.0 + 24.0 * (pulled[i] as float)
	for k in 14: var p := Vector2(x + t * k / 14.0, -30.0 - k * 3.0).snapped(Vector2(2, 2)); b(p.x - 4, p.y - 2, 8, 6, INK)
	for k in 14: var p := Vector2(x + t * k / 14.0, -30.0 - k * 3.0).snapped(Vector2(2, 2)); b(p.x - 2, p.y - 2, 4, 5, BRONZE if k % 5 else BRONZE.lightened(0.35))
	var knob := Vector2(x + t, -76.0).snapped(Vector2(2, 2))
	Pix.disc(self, knob, 10.0, INK, 2.0); Pix.disc(self, knob, 8.0, Color(0.36, 0.8, 0.74) if solved else Color8(214, 116, 66), 2.0); b(knob.x - 4, knob.y - 5, 4, 4, Color(1, 0.95, 0.85))

## The builders' eye: a ring in the wall round a green glass.
func lens() -> void:
	var c := LENS + Vector2(-22, 0)
	b(c.x - 6, c.y + 40, 34, -c.y - 40, INK); b(c.x - 4, c.y + 40, 30, -c.y - 40, Color8(92, 88, 108)); b(c.x - 4, c.y + 40, 4, -c.y - 40, Color8(140, 134, 156)); for k in 4: b(c.x - 2, c.y + 70 + k * 36, 26, 2, Color8(58, 54, 72))
	Pix.disc(self, c, 48.0, INK, 2.0); Pix.disc(self, c, 46.0, BRONZE.darkened(0.15), 2.0); Pix.disc(self, c, 38.0, BRONZE.lightened(0.25), 2.0); Pix.disc(self, c, 35.0, INK, 2.0)
	for k in 11: var q := (c + Vector2.from_angle(k * TAU / 11.0 + glory * clock * 0.4) * 42.0).snapped(Vector2(2, 2)); b(q.x - 2, q.y - 2, 4, 4, INK if glory < 0.5 else Color(0.8, 1.0, 0.95))
	var glass := Color8(28, 74, 86).lerp(Color(0.62, 1.0, 0.93), glory)
	Pix.disc(self, c, 32.0, glass, 2.0); Pix.disc(self, c, 22.0, glass.lightened(0.14), 2.0); Pix.disc(self, c, 10.0, glass.darkened(0.45 * (1.0 - glory)), 2.0); b(c.x - 20, c.y - 20, 8, 4, Color(1, 1, 1, 0.7)); b(c.x - 22, c.y - 16, 4, 6, Color(1, 1, 1, 0.5))
	if glory > 0.0: for k in 4: Pix.disc(self, c, 50.0 + k * 18.0 + 4.0 * sin(clock * 2.0), Color(0.5, 1.0, 0.9, 0.06 * glory), 2.0)

## The sky the builders saw: the carving on the wall wakes, and its worlds go round.
func heaven() -> void:
	var teal := Color(0.6, 1.0, 0.92)
	Pix.disc(self, SKY_AT, 104.0, Color(0.05, 0.12, 0.2, 0.75 * glory), 2.0)
	for i in 60:
		var p := SKY_AT + Vector2.from_angle(i * 2.4) * sqrt(i / 60.0) * 98.0
		b(snappedf(p.x, 2.0), snappedf(p.y, 2.0), 2, 2, Color(0.8, 1.0, 0.96, glory * (0.4 + 0.4 * sin(clock * 2.0 + i))))
	for i in 11:
		var at := (SKY_AT + Vector2.from_angle(i * TAU / 11.0 - PI / 2.0) * 109.0).snapped(Vector2(2, 2))
		b(at.x - 3, at.y - 3, 6, 6, Color(teal, clampf(glory * 11.0 - i, 0.0, 1.0))); b(at.x - 9, at.y - 9, 18, 18, Color(teal, 0.15 * clampf(glory * 11.0 - i, 0.0, 1.0)))
	Pix.disc(self, SKY_AT, 26.0, Color(1.0, 0.8, 0.4, 0.25 * glory), 2.0); Pix.disc(self, SKY_AT, 16.0, Color(1.0, 0.86, 0.5, glory), 2.0); Pix.disc(self, SKY_AT, 10.0, Color(1.0, 0.97, 0.8, glory), 2.0)
	for i in 8:
		var far := 26.0 + i * 9.5
		for k in 40: if (k + i) % 2: var q := (SKY_AT + Vector2.from_angle(k * TAU / 40.0) * far).snapped(Vector2(2, 2)); b(q.x, q.y, 2, 2, Color(teal, 0.22 * glory))
		var p := (SKY_AT + Vector2.from_angle(clock * (0.6 - i * 0.05) + i * 2.1) * far).snapped(Vector2(2, 2))
		Pix.disc(self, p, 8.0 if i == 2 else 4.0, Color(0.5, 0.78, 1.0, glory) if i == 2 else Color(teal, glory), 2.0)
