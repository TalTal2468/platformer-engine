class_name BellFoundry extends VulcanRoom
## THE BELL FOUNDRY: three bells, each with its own mark. Ring a bell and its
## mark joins the sum; two marks that meet cancel out. Ring the bells so the
## sum left over is the mark cut into the wall.

const BELLS := [Vector2(170, -150), Vector2(420, -150), Vector2(670, -150)]
const RUNES := [1, 4, 8]
const TARGET := 9                            # 1 ^ 8: the west and the east bell, not the middle
const TITLE := "THE BELL FOUNDRY"

var on := [false, false, false]

func _init():
	kind = 2

func title() -> String: return TITLE

func sum() -> int:
	var s := 0
	for i in 3:
		if on[i]: s ^= RUNES[i]
	return s

func status() -> String:
	return "MARK  %s   /   THE WALL WANTS %s" % [mark(sum()), mark(TARGET)]

func mark(bits: int) -> String:
	var s := ""
	for i in 4:
		s += "1" if bits & (1 << i) else "0"
	return s

func think(dt: float, p: Node) -> void:
	for i in 3:
		if ask("F  /  RING THIS BELL", BELLS[i] + Vector2(0, 70), 80.0):
			on[i] = not on[i]
			Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -13)
			if sum() == TARGET: solve("THE BELLS ANSWER THE WALL")

func _draw():
	art.c = self
	# the beam the bells hang from
	art.block(Vector2(60, -300), Vector2(800, 16), ART.INK)
	art.block(Vector2(60, -296), Vector2(800, 8), ART.RUST)
	for i in 3:
		var p = BELLS[i]
		art.line(Vector2(p.x, -290), p + Vector2(0, -40), ART.BRASS, 6)
		art.block(p + Vector2(-30, -40), Vector2(60, 16), ART.RUST)
		art.block(p + Vector2(-40, -24), Vector2(80, 26), ART.BRASS)
		art.block(p + Vector2(-46, 2), Vector2(92, 14), ART.INK)
		art.block(p + Vector2(-30, 16), Vector2(60, 12), ART.RUST)
		# its own mark, cut under the bell
		art.block(p + Vector2(-30, 44), Vector2(60, 44), ART.INK)
		art.rune(p + Vector2(0, 66), RUNES[i], 2)
	# the wall: the mark the sum has to leave
	art.block(Vector2(330, -520), Vector2(340, 120), ART.INK)
	art.block(Vector2(336, -514), Vector2(328, 108), ART.SLATE)
	art.label(Vector2(500, -470), "THE WALL WANTS", ART.BRASS, 18)
	art.rune(Vector2(500, -410), TARGET, 3)

func draw_glow():
	art.c = glow
	for i in 3:
		var p = BELLS[i]
		if on[i]:
			art.bloom(p + Vector2(0, -6), 70, Color("54ffe644"))
			art.rune(p + Vector2(0, 66), RUNES[i], 2)
			art.block(p + Vector2(-40, -24), Vector2(80, 6), ART.MINT)
		else:
			art.block(p + Vector2(-40, -24), Vector2(80, 4), Color("6a5a4a"))
	# the sum so far, drawn over the wall
	art.block(Vector2(430, -360), Vector2(140, 60), ART.INK)
	art.rune(Vector2(500, -330), sum(), 2)
