class_name QuestCorner extends Node2D
## What a quest giver of TERRA has around them, so one sees from afar who stands there and why. Stands on the ground,
## behind the person.

enum Spot {FALCONS, SKY, DIVE, HARBOUR}
@export var spot := Spot.FALCONS
var clock := 0.0
var player: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -2
	player = get_tree().get_first_node_in_group("player")

func _process(delta: float) -> void:
	clock += delta
	if player and absf(player.global_position.x - global_position.x) < 1100.0: queue_redraw()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	match spot:
		Spot.FALCONS: falcons()
		Spot.SKY: sky()
		Spot.DIVE: dive()
		Spot.HARBOUR: harbour()

## A carpet, a striped sail on two poles, and the perches with two young falcons.
func falcons() -> void:
	var red := Color8(172, 58, 66)
	var cream := Color8(244, 218, 176)
	b(-96, -4, 192, 4, red.darkened(0.2)); for i in 12: b(-94 + i * 16, -4, 8, 2, Color8(240, 176, 88))
	for x in [-92, 86]: b(x, -164, 6, 164, Color8(104, 66, 52)); b(x, -164, 2, 164, Color8(168, 112, 76)); b(x - 2, -170, 10, 6, Color8(240, 176, 88))
	for i in 14:                                                       # the sail hangs through, and moves a little
		var sag := roundf((sin((i + 0.5) / 14.0 * PI) * 16.0 + sin(clock * 1.4 + i * 0.5) * 1.5) / 2.0) * 2.0
		var c := red if i % 2 else cream
		b(-98 + i * 14, -164 + sag, 14, 18, c); b(-98 + i * 14, -164 + sag, 14, 4, c.lightened(0.25)); b(-98 + i * 14, -146 + sag, 14, 4, c.darkened(0.3)); b(-96 + i * 14, -142 + sag, 10, 4, c.darkened(0.15))
	for q: Array in [[-62.0, 62.0], [58.0, 74.0]]:
		var x: float = q[0]
		var h: float = q[1]
		b(x - 14, -4, 28, 4, Color8(70, 44, 42)); b(x - 2, -h, 4, h, Color8(134, 88, 62)); b(x - 16, -h - 6, 32, 6, Color8(196, 140, 88)); b(x - 16, -h - 6, 32, 2, Color8(240, 190, 124)); b(x - 6, -h, 12, 4, Color8(60, 140, 146))
		var side := -1.0 if int(clock * 0.5 + x) % 3 == 0 else 1.0
		for p: Array in [[-6, -22, 12, 16, Color8(150, 104, 72)], [-4, -18, 8, 10, Color8(240, 224, 196)], [-4, -28, 8, 8, Color8(92, 66, 60)], [4, -24, 4, 2, Color8(250, 200, 80)], [0, -26, 2, 2, Color8(250, 240, 210)], [-8, -14, 4, 12, Color8(92, 66, 60)]]:
			b(x + (p[0] if side > 0.0 else -p[0] - p[2]), -h - 6 + p[1] + 6, p[2], p[3], p[4])
	b(-34, -16, 24, 16, Color8(120, 74, 52)); b(-34, -16, 24, 4, Color8(186, 126, 80)); b(-28, -10, 12, 2, Color8(240, 190, 124))

## A telescope on a stone table, a star chart on a frame, and a blanket.
func sky() -> void:
	var stone := Color8(104, 96, 128)
	b(-84, -4, 80, 4, Color8(186, 60, 88)); for i in 10: b(-84 + i * 8, -4, 4, 4, [Color8(250, 184, 70), Color8(48, 150, 160)][i % 2])
	for x in [-80, -22]: b(x, -104, 4, 104, Color8(96, 62, 58))                 # the chart
	b(-84, -106, 70, 66, Color8(150, 98, 70)); b(-80, -102, 62, 58, Color8(24, 32, 76))
	for i in 18: b(-78 + floorf(SideRoom.dice(i, 1.0) * 28.0) * 2.0, -100 + floorf(SideRoom.dice(i, 2.0) * 26.0) * 2.0, 2, 2, Color(1, 0.95, 0.8, 0.5 + 0.4 * sin(clock * 2.0 + i * 1.7)))
	for q: Array in [[-70, -90], [-60, -84], [-54, -72], [-42, -76], [-32, -64]]: b(q[0], q[1], 4, 4, Color8(255, 216, 120))
	b(24, -34, 52, 34, stone.darkened(0.45)); b(26, -32, 48, 32, stone); b(20, -40, 60, 8, stone.lightened(0.25)); b(20, -34, 60, 2, stone.darkened(0.3))
	for q: Array in [[28, -24, 20], [52, -24, 20], [36, -12, 28]]: b(q[0], q[1], q[2], 2, stone.darkened(0.3))
	b(48, -58, 4, 18, Color8(70, 60, 84)); b(42, -44, 16, 4, Color8(70, 60, 84))
	for i in 9: b(28 + i * 6, -56 - i * 4, 10, 12, Color8(214, 154, 72)); b(28 + i * 6, -56 - i * 4, 10, 4, Color8(255, 214, 128))
	b(78, -98, 10, 20, Color8(140, 90, 60)); b(86, -98, 4, 18, Color8(150, 230, 250)); b(22, -54, 8, 8, Color8(90, 62, 66))

## A rack with suits and air tanks, a board of flags, and a diver's bell.
func dive() -> void:
	var steel := Color8(98, 116, 158)
	b(-70, -116, 140, 6, steel); b(-70, -116, 140, 2, steel.lightened(0.4))
	for x in [-70, 64]: b(x, -116, 6, 116, steel.darkened(0.2)); b(x, -116, 2, 116, steel.lightened(0.25)); b(x - 6, -4, 18, 4, steel.darkened(0.4))
	for i in 3:                                                        # wetsuits on their hooks, dripping
		var c: Color = [Color8(250, 146, 66), Color8(52, 176, 180), Color8(238, 208, 96)][i]
		var x := -56 + i * 26
		b(x + 8, -110, 2, 6, Color.WHITE); b(x, -104, 20, 8, c.darkened(0.15)); b(x + 2, -98, 16, 28, c); b(x - 2, -100, 4, 24, c.darkened(0.25)); b(x + 18, -100, 4, 24, c.darkened(0.25)); b(x + 2, -70, 6, 24, c.darkened(0.15)); b(x + 12, -70, 6, 24, c.darkened(0.15)); b(x + 8, -98, 4, 28, Color8(36, 40, 66))
		var drop := fposmod(clock * 0.7 + i * 0.37, 1.0)
		b(x + 4, roundf((-46.0 + drop * drop * 44.0) / 2.0) * 2.0, 2, 4, Color(0.6, 0.95, 1.0, 1.0 - drop * 0.4))
	for i in 3:                                                        # air
		var x := 24 + i * 14
		b(x, -44, 12, 40, Color8(36, 40, 66)); b(x + 2, -42, 8, 38, Color8(240, 200, 80)); b(x + 2, -42, 2, 38, Color8(255, 236, 160)); b(x + 2, -28, 8, 6, Color8(60, 60, 84)); b(x + 4, -50, 4, 6, Color8(190, 200, 224))
	b(26, -106, 32, 22, Color8(222, 60, 66)); for i in 8: b(28 + i * 4, -104 + i * 2, 6, 4, Color.WHITE)      # the divers' flag

## A lookout's desk under a small snow roof: charts, a radio, a thermos and a lamp.
func harbour() -> void:
	var wood := Color8(122, 56, 58)
	for x in [-68, 62]: b(x, -146, 6, 146, Color8(70, 40, 58)); b(x, -146, 2, 146, Color8(150, 86, 84))
	b(-66, -112, 132, 66, Color8(34, 48, 92)); b(-62, -108, 124, 58, Color8(28, 66, 104))          # the harbour's chart
	for q: Array in [[-60, -86, 40, 8], [-32, -94, 30, 6], [10, -76, 46, 8], [30, -100, 24, 6]]: b(q[0], q[1], q[2], q[3], Color8(96, 134, 150))
	for i in 9: b(-52 + i * 12, -70 + roundf(sin(i * 0.9) * 4.0) * 2.0, 6, 2, Color8(250, 214, 120))
	var ship := fposmod(clock * 5.0, 100.0)
	b(-54 + floorf(ship / 2.0) * 2.0, -62, 10, 4, Color8(250, 120, 90)); b(46, -88, 6, 6, Color(1, 0.9, 0.5) if fmod(clock, 2.0) < 1.0 else Color8(140, 110, 90))
	b(-60, -40, 120, 6, wood.lightened(0.35)); b(-60, -34, 120, 34, wood); b(-60, -34, 120, 4, wood.darkened(0.4)); for i in 5: b(-36 + i * 24, -30, 2, 30, wood.darkened(0.3))
	b(28, -58, 24, 18, Color8(60, 70, 100)); b(32, -54, 8, 8, Color8(130, 250, 190)); b(44, -54, 4, 4, Color8(250, 110, 90) if fmod(clock, 1.2) < 0.6 else Color8(110, 60, 70)); b(48, -76, 2, 18, Color8(190, 200, 224))
	b(-50, -56, 8, 16, Color8(70, 170, 160)); b(-50, -60, 8, 4, Color8(220, 230, 240)); for k in 2: b(-48 + roundf(sin(clock * 2.0 + k)) * 2.0, -68 - k * 6 - fmod(clock * 6.0, 6.0), 4, 4, Color(1, 1, 1, 0.3 - k * 0.1))
	for i in 5: b(-80 + i * 8, -152 - i * 6, 160 - i * 16, 6, Color8(58, 66, 118).lightened(0.05 * i))
	b(-80, -156, 160, 4, Color8(226, 240, 255)); b(-48, -182, 96, 6, Color8(240, 250, 255)); b(-64, -170, 26, 4, Color8(226, 240, 255)); b(30, -166, 34, 4, Color8(226, 240, 255))
	for i in 9: b(-76 + i * 18, -146, 4, 4 + (i * 7) % 10, Color8(210, 234, 255))
	b(-4, -146, 8, 8, Color8(50, 50, 80)); b(-6, -138, 12, 8, Color8(255, 226, 150)); for k in 3: b(-12 - k * 12, -132 + k * 14, 24 + k * 24, 14, Color(1, 0.86, 0.5, 0.09 - k * 0.025))
