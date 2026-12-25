class_name Tide extends Node2D
## Waves on a beach: a crest rolls in across the lake, breaks, and its water runs up the sand in a thin foamy sheet,
## then slides back down, leaving the sand dark and wet for a while. Drawn in world space (the node sits at the origin).

## The sand's surface, left to right (world points), around the shore.
@export var ground := PackedVector2Array()
## The lake's surface (world y) and where it meets the sand (world x).
@export var level := 0.0
@export var shore := 0.0
@export var period := 6.0
## How far up the sand the biggest waves run (pixels).
@export var reach := 280.0

const WATER := Color(0.45, 0.76, 0.78, 0.88)
const LIP := Color(0.7, 0.9, 0.9, 0.95)
const FOAM := Color(0.93, 0.98, 0.97)
const WET := Color(0.28, 0.2, 0.1, 0.42)

var clock := 0.0
var wet := 0.0          # how far up the sand is still wet (pixels from the shore)
var sizes := [1.0, 0.7]

func height(x: float) -> float:
	if ground.is_empty(): return level
	if x <= ground[0].x: return ground[0].y
	for i in range(1, ground.size()):
		if ground[i].x >= x:
			var a := ground[i - 1]
			var b := ground[i]
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return ground[ground.size() - 1].y

func _process(delta: float) -> void:
	clock += delta
	wet = maxf(wet - delta * 9.0, 0.0)
	queue_redraw()

## One wave: 0..0.35 the crest rolls in, 0.35..0.6 it runs up the sand, 0.6..1 it slides back.
func run_of(u: float, big: float) -> float:
	if u < 0.35: return 0.0
	if u < 0.6: return reach * big * (1.0 - pow(1.0 - (u - 0.35) / 0.25, 3.0))
	return reach * big * (1.0 - smoothstep(0.0, 1.0, (u - 0.6) / 0.4))

func _draw() -> void:
	# wet sand, darkest near the water
	if wet > 2.0:
		for i in int(wet / 2.0):
			var x := shore - i * 2.0
			draw_rect(Rect2(x - 2.0, height(x), 2.0, 10.0), Color(WET, WET.a * (1.0 - i * 2.0 / wet * 0.7)))
	for k in 2:
		var p := period * (1.0 + k * 0.37)
		var t := clock + k * 2.3
		var u := fposmod(t, p) / p
		var n := int(t / p)
		var big: float = 0.65 + 0.35 * fposmod(sin(n * 12.9 + k * 4.1) * 437.5, 1.0)
		big *= sizes[k]
		# the crest coming in across the lake
		if u < 0.35:
			var cx := shore + 300.0 * (1.0 - u / 0.35)
			var tall := (4.0 + 10.0 * u / 0.35) * big
			for i in 24:
				var wx := cx + i * 4.0
				var bump := tall * (1.0 - pow(i / 24.0, 0.7))
				draw_rect(Rect2(snappedf(wx, 2.0), snappedf(level - bump, 2.0), 4.0, bump + 2.0), WATER)
				if i < 5 or (i < 9 and (i + n) % 2 == 0): draw_rect(Rect2(snappedf(wx, 2.0), snappedf(level - bump, 2.0), 4.0, 2.0 if i > 1 else 4.0), FOAM)
			continue
		# the sheet of water running up the sand and back
		var run := run_of(u, big)
		if run < 2.0: continue
		var tip := shore - run
		if u < 0.6: wet = maxf(wet, run)
		var x := snappedf(tip, 2.0)
		while x < shore + 6.0:
			var g := height(x)
			var deep := clampf((x - tip) * 0.08, 0.0, 9.0)
			var top := minf(g - deep, level - 1.0) if x > shore else g - deep
			draw_rect(Rect2(x, snappedf(top, 2.0), 2.0, g - top + 3.0), WATER)
			draw_rect(Rect2(x, snappedf(top, 2.0), 2.0, 2.0), LIP)
			x += 2.0
		# foam on its leading edge, breaking up as it slides back
		var froth := 16.0 if u < 0.6 else 10.0 * (1.0 - (u - 0.6) / 0.4)
		for i in int(froth):
			var fx := snappedf(tip + i * 3.0, 2.0)
			if u >= 0.6 and int(fx * 0.5 + i) % 3 == 0: continue
			draw_rect(Rect2(fx, snappedf(height(fx) - clampf((fx - tip) * 0.08, 0.0, 9.0) - 2.0, 2.0), 2.0 if i > 2 else 4.0, 2.0 if i > 2 else 4.0), FOAM)
