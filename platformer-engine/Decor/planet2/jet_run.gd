class_name JetRun extends WorksRoom
## The outflow, at whose end the screw lies: jets come on and off across the way, one after the other. Between them the
## water is still.

const TOP := 4220.0
const LOW := 4440.0
const JETS := [24600.0, 24770.0, 24940.0, 25090.0]
const WIDE := 64.0
const ROUND := 2.7
const ON := 1.55
const SCREW := Vector2(25196, 4386)

var taken := false
var wait := 0.0

func on(i: int, t: float) -> bool: return fposmod(t - i * 0.95, ROUND) < ON
## About to come on.
func warns(i: int, t: float) -> bool: return not on(i, t) and on(i, t + 0.45)

func _process(delta: float) -> void:
	if not begin(delta): return
	wait -= delta
	for i in JETS.size(): if wait <= 0.0 and on(i, clock) and me.y > TOP - 10.0 and me.y < LOW + 10.0 and absf(me.x - JETS[i]) < WIDE / 2.0 + 12.0:
		wait = 0.7
		ocean.hurt(7.0, Vector2(JETS[i] + 40.0, me.y + 30.0), 620.0)
	if not taken and me.distance_to(SCREW) < 46.0:
		taken = true
		works.give("screw")
	end(delta)

func _draw() -> void:
	for x: float in JETS: for y: float in [TOP, LOW - 10.0]:
		LabArt.box(self, Rect2(x - WIDE / 2.0, y, WIDE, 10), LabArt.EDGE)
		for k in 6: LabArt.box(self, Rect2(x - WIDE / 2.0 + 4.0 + k * 10.0, y + 2.0, 6, 6), LabArt.shade_of(LabArt.PALE, 0.6))

func draw_glow() -> void:
	for i in JETS.size():
		var x: float = JETS[i]
		if on(i, clock):
			for k in 34:
				var u := fposmod(k * 0.271 + clock * (1.9 + 0.4 * (k % 3)), 1.0)
				glow.draw_rect(Rect2(Vector2(x - WIDE / 2.0 + fposmod(k * 23.0, WIDE - 4.0), LOW - 10.0 - u * (LOW - TOP - 20.0)).snapped(Vector2(2, 2)), Vector2(4, 16)), Color(0.8, 0.97, 1.0, 0.75 * sin(u * PI) + 0.15))
		elif warns(i, clock):
			for k in 8: glow.draw_rect(Rect2(Vector2(x - WIDE / 2.0 + 4.0 + k * 7.0, LOW - 16.0 - fposmod(clock * 60.0 + k * 9.0, 22.0)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.8, 0.97, 1.0, 0.8))
	if not taken: works.draw_part(glow, "screw", SCREW + Vector2(0, sin(clock * 1.5) * 3.0), clock)
	works.draw_mark(glow, "EYE", Vector2(25020, 4256), clock)
