class_name EmberLamps extends VulcanRoom
## THE EMBER LAMPS: one ember, three lamps, and a carving that says which first.
## Take an ember from the brazier and light the three lamps in the carved order;
## a lamp lit out of turn puts them all out.

const LAMPS := [Vector2(150, -96), Vector2(430, -96), Vector2(710, -96)]
const BRAZIER := Vector2(560, -66)
const ORDER := [0, 2, 1]                    # west, east, middle: the marks cut into the wall
const TITLE := "THE EMBER LAMPS"
const NAMES := ["W", "E", "M"]

var lit := [false, false, false]
var carrying := false
var next := 0

func _init():
	kind = 0

func title() -> String: return TITLE

func status() -> String:
	var s = "LAMPS  %d OF 3" % next
	if carrying: s += "   /   EMBER IN HAND"
	return s

func think(dt: float, p: Node) -> void:
	if ask("F  /  TAKE AN EMBER", BRAZIER, 80.0):
		carrying = true
		world.tell("EMBER IN HAND   /   LIGHT THEM IN THE CARVED ORDER", 2.4)
	for i in 3:
		if lit[i]: continue
		if ask("F  /  LIGHT THIS LAMP", LAMPS[i], 80.0):
			if not carrying:
				world.tell("THE LAMP IS COLD   /   TAKE AN EMBER FROM THE BRAZIER", 2.4)
			elif i != ORDER[next]:
				lit = [false, false, false]
				next = 0
				carrying = false
				world.tell("THE EMBERS DIE   /   START AGAIN AT THE WEST LAMP", 2.6)
			else:
				lit[i] = true
				carrying = false
				next += 1
				if next == 3: solve("THE THREE LAMPS ARE BURNING")

func _draw():
	art.c = self
	# the carved order: three plates with a lamp's initial, in the order they must burn
	art.block(Vector2(300, -470), Vector2(360, 84), ART.INK)
	art.block(Vector2(306, -464), Vector2(348, 72), ART.SLATE)
	for k in 3:
		var at = Vector2(360 + k * 100, -424)
		art.block(at + Vector2(-24, -30), Vector2(48, 56), ART.INK)
		art.label(at + Vector2(0, 18), NAMES[ORDER[k]], ART.FOIL, 26)
		art.label(at + Vector2(0, -32), str(k + 1), ART.BRASS, 18)
	# the lamps: a post and a bowl
	for i in 3:
		var p = LAMPS[i]
		art.line(p, Vector2(p.x, 0), ART.INK, 12)
		art.line(p, Vector2(p.x, 0), ART.RUST, 7)
		art.block(p + Vector2(-26, -22), Vector2(52, 24), ART.INK)
		art.block(p + Vector2(-20, -18), Vector2(40, 14), ART.BRASS)
		art.block(p + Vector2(-30, -34), Vector2(60, 14), ART.RUST)
	# the brazier: a wide bowl on three legs
	art.block(BRAZIER + Vector2(-40, -8), Vector2(80, 22), ART.INK)
	art.block(BRAZIER + Vector2(-34, -4), Vector2(68, 12), ART.RUST)
	for side in [-1, 1]:
		art.line(BRAZIER + Vector2(side * 26, 10), BRAZIER + Vector2(side * 34, 66), ART.INK, 10)
	art.line(BRAZIER + Vector2(0, 10), BRAZIER + Vector2(0, 66), ART.INK, 10)

func draw_glow():
	art.c = glow
	for i in 3:
		if not lit[i]: continue
		var p = LAMPS[i] + Vector2(0, -40)
		var flick = sin(clock * 6.0 + i * 1.7)
		art.disk(p + Vector2(0, -8 + flick * 3.0), 14, ART.HEAT)
		art.disk(p + Vector2(0, -14 + flick * 3.0), 8, ART.FOIL)
		art.bloom(p + Vector2(0, -10), 46, Color("ffb34755"))
	# the coals in the brazier
	for k in 5:
		var q = BRAZIER + Vector2(-26 + k * 13, -8 + sin(clock * 3.0 + k) * 2.0)
		art.block(q, Vector2(8, 6), ART.HEAT if k % 2 == 0 else ART.FOIL)
	art.bloom(BRAZIER + Vector2(0, -10), 52, Color("ff9a4a44"))
	if carrying:
		var hand = me + Vector2(18, -18 + sin(clock * 7.0) * 2.0)
		art.disk(hand, 9, ART.HEAT)
		art.disk(hand + Vector2(0, -5), 5, ART.FOIL)
		art.bloom(hand, 34, Color("ffb34755"))
