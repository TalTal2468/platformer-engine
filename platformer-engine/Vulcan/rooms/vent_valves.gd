class_name VentValves extends VulcanRoom
## THE VENT VALVES: three vents in the wall and three valves under them. Turning
## a valve opens its own vent and the one beside it. Light all three.

const VENTS := [Vector2(160, -220), Vector2(420, -220), Vector2(680, -220)]
const VALVES := [Vector2(290, -70), Vector2(550, -70), Vector2(810, -70)]
const TITLE := "THE VENT VALVES"

var hot := [false, true, false]

func _init():
	kind = 4

func title() -> String: return TITLE

func status() -> String:
	var n := 0
	for h in hot: if h: n += 1
	return "VENTS  %d OF 3" % n

func turn(v: int) -> void:
	hot[v] = not hot[v]
	hot[(v + 1) % 3] = not hot[(v + 1) % 3]

func think(dt: float, p: Node) -> void:
	for v in 3:
		if ask("F  /  TURN THIS VALVE", VALVES[v], 74.0):
			turn(v)
			Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -14)
			if hot[0] and hot[1] and hot[2]: solve("THE THREE VENTS ARE HOT")

func _draw():
	art.c = self
	# the wall the vents are cut into
	art.block(Vector2(60, -340), Vector2(800, 240), ART.INK)
	art.block(Vector2(66, -334), Vector2(788, 228), ART.SLATE)
	for i in 3:
		var v = VENTS[i]
		art.block(v + Vector2(-46, -50), Vector2(92, 100), ART.INK)
		for k in 5:
			art.block(v + Vector2(-38, -42 + k * 18), Vector2(76, 10), ART.RUST)
		art.label(v + Vector2(0, 72), ["W", "M", "E"][i], ART.BRASS, 16)
	# the three valves, and which vents each one turns
	for v in 3:
		var p = VALVES[v]
		art.line(p + Vector2(0, 16), p + Vector2(0, 70), ART.INK, 10)
		art.gear(p, 18, 0.0, false)
		for k in 2:
			art.block(p + Vector2(-30 + k * 40, 24), Vector2(20, 8), ART.BRASS)
		art.label(p + Vector2(0, 96), "%s+%s" % [["W", "M", "E"][v], ["M", "E", "W"][v]], ART.BRASS, 14)

func draw_glow():
	art.c = glow
	for i in 3:
		var v = VENTS[i]
		if hot[i]:
			for k in 5:
				art.block(v + Vector2(-38, -42 + k * 18), Vector2(76, 10), ART.HEAT)
			art.block(v + Vector2(-30, -50), Vector2(60, 8), ART.FOIL)
			art.bloom(v, 60, Color("ff754355"))
		else:
			for k in 5:
				art.block(v + Vector2(-38, -42 + k * 18), Vector2(76, 10), Color("3a3444"))
