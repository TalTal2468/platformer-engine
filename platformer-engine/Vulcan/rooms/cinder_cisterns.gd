class_name CinderCisterns extends VulcanRoom
## THE CINDER CISTERNS: three tanks and two valves. Each stroke of a valve moves
## two cups along its pipe — no more than the source holds or the target takes.
## Set the three tanks to two, one and three.

const TANKS := [Vector2(180, -270), Vector2(430, -270), Vector2(680, -270)]
const VALVES := [Vector2(305, -70), Vector2(555, -70)]
const CAP := [6, 4, 3]
const GOAL := [2, 1, 3]
const TITLE := "THE CINDER CISTERNS"
const LEVEL := 40.0

var liquid := [6.0, 0.0, 0.0]

func _init():
	kind = 1

func title() -> String: return TITLE

func status() -> String:
	return "TANKS  %d  %d  %d" % [roundi(liquid[0]), roundi(liquid[1]), roundi(liquid[2])]

func stroke(v: int) -> void:
	var from := v
	var to := v + 1
	var move := minf(2.0, minf(liquid[from], float(CAP[to]) - liquid[to]))
	if move <= 0.0: return
	liquid[from] -= move
	liquid[to] += move
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -14)

func think(dt: float, p: Node) -> void:
	for v in 2:
		if ask("F  /  TURN THE VALVE", VALVES[v], 72.0):
			stroke(v)
			if roundi(liquid[0]) == GOAL[0] and roundi(liquid[1]) == GOAL[1] and roundi(liquid[2]) == GOAL[2]:
				solve("THE TANKS HOLD TWO, ONE, THREE")

func _draw():
	art.c = self
	for i in 3:
		var t = TANKS[i]
		var w := 96.0
		var h := 230.0
		art.block(t + Vector2(-w / 2, -12), Vector2(w, h), ART.INK)
		art.block(t + Vector2(-w / 2 + 6, 0), Vector2(w - 12, h - 24), ART.SLATE)
		art.block(t + Vector2(-w / 2 - 6, -22), Vector2(w + 12, 14), ART.RUST)
		# the marks the tank must hold: a notch for each cup
		for k in CAP[i]:
			var y = -h + 34 + (CAP[i] - k) * LEVEL
			var lit = k <= GOAL[i]
			art.block(t + Vector2(w / 2 + 6, y), Vector2(14 if lit else 8, 4), ART.FOIL if lit else ART.BRASS)
		art.label(t + Vector2(0, 30), ["A", "B", "C"][i], ART.FOIL, 20)
	# the pipes and the two valve wheels
	for v in 2:
		var a = TANKS[v] + Vector2(48, -60)
		var b = TANKS[v + 1] + Vector2(-48, -60)
		art.pipe(a, b, false)
		art.gear(VALVES[v], 16, 0.0, false)

func draw_glow():
	art.c = glow
	for i in 3:
		var t = TANKS[i]
		var h := 230.0
		var fill = clampf(liquid[i] / float(CAP[i]), 0.0, 1.0)
		var top = -h + 24 + (1.0 - fill) * (h - 40)
		if liquid[i] > 0.0:
			art.block(t + Vector2(-42, top), Vector2(84, -top + 14), Color("ff7543"))
			art.block(t + Vector2(-42, top), Vector2(84, 6), Color("ffe09b"))
		art.label(t + Vector2(0, -h - 14), str(roundi(liquid[i])), ART.WHITE, 22)
