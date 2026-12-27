class_name RingVault extends WorksRoom
## Where the lens is kept: three rings round it, each with one gap. Each lever turns two of the rings an eighth. With
## all three gaps towards the levers, the way in is open.

const C := Vector2(23610, 3770)
const RADII := [46.0, 72.0, 98.0]                      # inner, middle, outer
const LEVERS := [Vector2(23800, 3866), Vector2(23900, 3866), Vector2(24000, 3866)]
## What each lever does to the inner, middle and outer ring (eighths of a turn).
const TURNS := [[0, 1, 1], [2, 1, 0], [1, 0, -1]]

## Each ring's own colour; a lever carries the colours of the rings it turns.
const TINTS := [Color(1.0, 0.74, 0.34), Color(0.4, 0.95, 0.85), Color(0.72, 0.58, 1.0)]

var at := [0, 0, 0]                                    # where each gap is: 0 to the right, in eighths, clockwise
var shown := [0.0, 0.0, 0.0]
var pulled := [0.0, 0.0, 0.0]
var open := false
var taken := false
var wall: StaticBody2D

func _ready() -> void:
	super()
	for q: Array in [[0, 3], [1, 2], [2, 1]]: for k in q[1]: turn(q[0], -1)       # solved, and then turned back from it
	for i in 3: shown[i] = float(at[i])
	wall = StaticBody2D.new()
	wall.collision_layer = 255
	var s := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 102.0
	s.shape = c
	s.position = C
	wall.add_child(s)
	add_child(wall)

func turn(lever: int, way := 1) -> void:
	for i in 3: at[i] += int(TURNS[lever][i]) * way

func solved() -> bool:
	return at.all(func(a: int) -> bool: return posmod(a, 8) == 0)

func _process(delta: float) -> void:
	if not begin(delta): return
	for i in 3:
		shown[i] = move_toward(shown[i], float(at[i]), delta * 4.0)
		pulled[i] = move_toward(pulled[i], 0.0, delta * 2.0)
		if not open and ask("F - PULL IT", LEVERS[i], 46.0):
			turn(i)
			pulled[i] = 1.0
			Sfx.play(self, TritusSfx.sound("crank"), -11.0)
			if solved():
				open = true
				Sfx.play(self, Sfx.alien(), -10.0)
				get_tree().create_timer(0.8, false).timeout.connect(wall.queue_free)
	if open and not taken and me.distance_to(C) < 44.0:
		taken = true
		works.give("lens")
	end(delta)

func _draw() -> void:
	LabArt.box(self, Rect2(C.x - 14.0, C.y + 96.0, 28, 34), LabArt.EDGE)
	for p: Vector2 in LEVERS:
		LabArt.box(self, Rect2(p.x - 14.0, 3892, 28, 8), LabArt.EDGE)
		LabArt.box(self, Rect2(p.x - 5.0, 3866, 10, 28), LabArt.EDGE)
		LabArt.box(self, Rect2(p.x - 3.0, 3868, 6, 26), LabArt.shade_of(LabArt.HULL, 0.7))

func draw_glow() -> void:
	# the way in: a lane of light from the levers to the middle, that every gap has to be turned to
	for k in 13: glow.draw_rect(Rect2((C + Vector2(34.0 + k * 8.0, -1.0)).snapped(Vector2(2, 2)), Vector2(4, 2)), Color(1, 1, 1, 0.5 if open else 0.16 + 0.12 * sin(clock * 3.0 - k * 0.7)))
	for q: Array in [[0, -10], [4, -6], [8, -2], [4, 2], [0, 6]]: glow.draw_rect(Rect2(C.x + 122.0 - q[0], C.y + q[1], 4, 4), Color(1, 1, 1, 0.75))       # an arrow, pointing in
	for i in 3:
		var gap: float = shown[i] * TAU / 8.0
		var tint: Color = TINTS[i]
		var n := int(RADII[i] * TAU / 4.0)
		for pass_n in 2: for k in n:
			var a := TAU * k / n
			if absf(angle_difference(a, gap)) < 0.42: continue
			var p: Vector2 = (C + Vector2.from_angle(a) * float(RADII[i])).snapped(Vector2(2, 2))
			var s := 9.0 if pass_n == 0 else 6.0
			glow.draw_rect(Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), Color(0.03, 0.05, 0.08) if pass_n == 0 else tint.darkened(0.5 - 0.22 * -sin(a) if not open else 0.15))
		for s: float in [-0.5, 0.5]:                          # the gap's two lit ends
			glow.draw_rect(Rect2((C + Vector2.from_angle(gap + s) * RADII[i]).snapped(Vector2(2, 2)) - Vector2(5, 5), Vector2(10, 10)), tint)
	if not taken: works.draw_part(glow, "lens", C + Vector2(0, sin(clock * 1.6) * 3.0), clock)
	for i in 3:
		var p: Vector2 = LEVERS[i]
		var tip := p + Vector2(-14.0 + 28.0 * pulled[i], -18.0)
		Pix.line(glow, p + Vector2(0, 2), tip, Color(0.5, 0.56, 0.6), 4.0)
		glow.draw_rect(Rect2(tip.snapped(Vector2(2, 2)) - Vector2(5, 5), Vector2(10, 10)), LabArt.GLOW if open else Color(0.9, 0.95, 1.0))
		var x := p.x - 14.0                                  # which rings it turns: a chip of each one's colour, two for two steps
		for ring in 3:
			for k in absi(TURNS[i][ring]): glow.draw_rect(Rect2(x + ring * 11.0, p.y + 12.0 + k * 9.0, 8, 6), TINTS[ring])
	works.draw_mark(glow, "SHELL", Vector2(23770, 3690), clock)
