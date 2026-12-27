class_name CoreValves extends WorksRoom
## The reactor that holds the power core. Three valves let pressure in, and it sinks away again; with all three gauges
## in the green at once for a moment, the core comes up. Too much, and a valve blows off.

const VALVES := [Vector2(23560, 4260), Vector2(23830, 4030), Vector2(24100, 4260)]
const CORE := Vector2(23830, 4200)
const GREEN := Vector2(0.5, 0.82)
const SINKS := 0.052
const HOLD := 2.2

var level := [0.2, 0.0, 0.1]
var spin := [0.0, 0.0, 0.0]
var held := 0.0
var up := 0.0                      # the core: 0 locked down .. 1 free
var solved := false
var taken := false

func _process(delta: float) -> void:
	if not begin(delta): return
	var good := 0
	for i in 3:
		if not solved: level[i] = maxf(level[i] - SINKS * delta, 0.0)
		spin[i] = move_toward(spin[i], 0.0, delta * 3.0)
		if level[i] >= GREEN.x and level[i] <= GREEN.y: good += 1
		if not solved and ask("F - LET IT IN", VALVES[i]):
			level[i] += 0.2
			spin[i] = 1.0
			Sfx.play(self, TritusSfx.sound("crank"), -12.0)
			if level[i] > 1.0:
				level[i] = 0.0
				ocean.hurt(8.0, VALVES[i])
				Sfx.play(self, TritusSfx.sound("wrong"), -14.0)
	if not solved:
		var was := held
		held = held + delta if good == 3 else 0.0
		if held > 0.0 and int(held * 2.0) != int(was * 2.0): Sfx.play(self, TritusSfx.sound("tick"), -8.0)
		if held >= HOLD:
			solved = true
			Sfx.play(self, Sfx.alien(), -10.0)
	else:
		up = move_toward(up, 1.0, delta * 0.7)
		if up >= 1.0 and not taken and me.distance_to(CORE + Vector2(0, -56)) < 48.0:
			taken = true
			works.give("core")
	end(delta)

func _draw() -> void:
	LabArt.box(self, Rect2(CORE.x - 60.0, 4210, 120, 90), LabArt.EDGE)
	LabArt.box(self, Rect2(CORE.x - 56.0, 4214, 112, 86), LabArt.shade_of(LabArt.HULL, 0.6))
	LabArt.box(self, Rect2(CORE.x - 56.0, 4214, 112, 4), LabArt.shade_of(LabArt.PALE, 0.7))
	LabArt.box(self, Rect2(CORE.x - 30.0, 4214, 60, 60), Color8(10, 16, 24))
	for p: Vector2 in VALVES:                                # a pipe from each to the middle
		var y := p.y
		LabArt.box(self, Rect2(minf(p.x, CORE.x), y - 4.0, absf(p.x - CORE.x), 8), LabArt.shade_of(LabArt.SHADE, 0.7))
		LabArt.box(self, Rect2(minf(p.x, CORE.x), y - 4.0, absf(p.x - CORE.x), 2), LabArt.shade_of(LabArt.PALE, 0.6))
	LabArt.box(self, Rect2(CORE.x - 4.0, 4030, 8, 184), LabArt.shade_of(LabArt.SHADE, 0.7))

func draw_glow() -> void:
	for i in 3:
		var p: Vector2 = VALVES[i]
		var ok: bool = level[i] >= GREEN.x and level[i] <= GREEN.y
		glow.draw_texture_rect(LabArt.HALO, Rect2(p - Vector2(60, 60), Vector2(120, 120)), false, Color(0.4, 1.0, 0.8, 0.3) if ok or solved else Color(0.95, 0.62, 0.3, 0.3))
		wheel(p, spin[i] * PI, Color(0.4, 1.0, 0.8) if ok or solved else Color(0.95, 0.62, 0.3))
		var g := Rect2(p.x + 28.0, p.y - 50.0, 20, 92)         # its gauge
		glow.draw_rect(g.grow(3.0), Color(0.04, 0.06, 0.09))
		glow.draw_rect(Rect2(g.position.x, g.end.y - g.size.y * GREEN.y, 20, g.size.y * (GREEN.y - GREEN.x)), Color(0.14, 0.52, 0.38))
		glow.draw_rect(Rect2(g.position.x + 4.0, g.end.y - roundf(g.size.y * minf(level[i], 1.0) / 2.0) * 2.0, 12, roundf(g.size.y * minf(level[i], 1.0) / 2.0) * 2.0), Color(0.4, 1.0, 0.8) if ok else (Color(1.0, 0.35, 0.25) if level[i] > GREEN.y else Color(0.95, 0.65, 0.3)))
	var a := 0.4 + 0.6 * clampf(held / HOLD, 0.0, 1.0) if not solved else 1.0
	for k in 12: glow.draw_rect(Rect2((CORE + Vector2(0, 40) + Vector2.from_angle(TAU * k / 12.0 + clock * (0.4 + held)) * Vector2(24, 24)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(LabArt.GLOW, a if k / 12.0 <= held / HOLD or solved else 0.25))
	if not taken: works.draw_part(glow, "core", CORE + Vector2(0, 40.0 - 96.0 * smoothstep(0.0, 1.0, up) + sin(clock * 1.7) * 2.0 * up), clock)
	works.draw_mark(glow, "RAY", Vector2(23640, 4100), clock)
