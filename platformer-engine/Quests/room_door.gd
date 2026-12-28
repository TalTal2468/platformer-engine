class_name RoomDoor extends TrailDoor
## The way into one of the quests' rooms (SideRoom), or back out. It draws itself. The way in stays shut until its quest has
## been taken on, and open from then on.

enum Look {METRO, STEEL, STONE, SAND, OUT, METRO_UP, STEEL_OUT, SAND_OUT, YARD, YARD_OUT}
const HIGH := {Look.METRO_UP: 120.0, Look.STEEL_OUT: 100.0, Look.SAND_OUT: 100.0, Look.YARD: 142.0, Look.YARD_OUT: 142.0, Look.STONE: 176.0, Look.OUT: 176.0}               # where the prompt goes; in the doorway for the others
@export var look := Look.METRO
@export var quest := ""
## Where it stands among what grows there.
@export var depth := -1

var open_now: bool:
	get: return quest == "" or Quests.active(quest) or Quests.done(quest)
var clock := 0.0
var shut: WallSign
var still: Node2D
var was_open := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = depth
	gate = NodePath(".")
	gate_flag = "open_now"
	if look >= Look.OUT: material = SideRoom.unshaded()
	super()
	prompt.top_level = false
	prompt.position = Vector2(-PixelUI.font().get_string_size(prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, prompt.font_size).x / 2.0 - 10.0, -HIGH.get(look, 100.0)).round()
	shut = WallSign.new()
	shut.text = "SHUT"
	shut.position = Vector2(-32, -HIGH.get(look, 100.0))
	shut.modulate.a = 0.0
	shut.z_index = 7
	shut.z_as_relative = false
	add_child(shut)
	still = Node2D.new()
	still.show_behind_parent = true
	still.draw.connect(draw_still)
	add_child(still)
	was_open = open_now

func _process(delta: float) -> void:
	super(delta)
	prompt.position = Vector2(-PixelUI.font().get_string_size(prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, prompt.font_size).x / 2.0 - 10.0, -HIGH.get(look, 100.0)).round()
	clock += delta
	if was_open != open_now:
		was_open = open_now
		still.queue_redraw()
	var by := player != null and player.can_move and not open_now and player.global_position.distance_to(global_position) < reach
	shut.modulate.a = move_toward(shut.modulate.a, 1.0 if by else 0.0, delta * 6.0)
	if player and absf(player.global_position.x - global_position.x) < 1400.0: queue_redraw()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	var on := open_now
	var beat := 0.7 + 0.3 * sin(clock * 2.0)
	match look:
		Look.METRO:                                              # stairs going down, in the old line's little house
			if on:
				b(-52, -108, 104, 6, Color(1.0, 0.86, 0.5, 0.9 * beat)); for i in 4: b(-52 + i * 6, -102 + i * 16, 104 - i * 12, 16, Color(1.0, 0.8, 0.45, (0.2 - i * 0.045) * beat))
				b(-94, -96, 30, 40, Color(1.0, 0.86, 0.5, 0.75)); b(-94, -96, 30, 4, Color(1, 1, 0.9, 0.9)); b(-84, -78, 10, 22, Color8(120, 70, 50)); b(-94, -76, 30, 2, Color8(60, 84, 76))
			for s: float in [-84.0, 84.0]:                       # lanterns at the eaves
				var x := roundf(s + sin(clock * 1.3 + s) * 1.5)
				b(x - 1, -150, 2, 10, Color8(40, 30, 40)); b(x - 8, -140, 16, 18, Color8(222, 58, 52) if on else Color8(120, 44, 50)); b(x - 4, -140, 6, 18, Color8(255, 150, 90) if on else Color8(140, 60, 60)); b(x - 6, -142, 12, 2, Color8(240, 190, 90)); b(x - 6, -122, 12, 2, Color8(240, 190, 90)); b(x - 1, -120, 2, 8, Color8(240, 190, 90))
				if on: b(x - 18, -150, 36, 38, Color(1.0, 0.4, 0.25, 0.12 * beat))
		Look.STEEL:                                              # the harbour's cold store
			if on: for i in 5: b(-50 + i * 22, -8 - fposmod(clock * 9.0 + i * 7, 26.0), 18, 4, Color(0.85, 0.95, 1.0, 0.3))
			b(62, -78, 8, 14, Color8(24, 34, 62)); b(64, -76, 4, 4, Color8(110, 240, 170) if on else Color8(60, 80, 90)); b(64, -70, 4, 4, Color8(80, 60, 80) if on else Color8(240, 90, 80))
			for x: float in [-78.0, 46.0]:                       # the cooling fans on the roof go round
				for k in 4: draw_line(Vector2(x + 16, -206), (Vector2(x + 16, -206) + Vector2.from_angle(clock * 3.0 + k * PI / 2.0) * 12.0).snapped(Vector2(2, 2)), Color8(170, 200, 236), 4.0)
			for k in 3: b(-112 + k * 10, -124, 4, 8, Color8(140, 236, 255) if fmod(clock + k * 0.3, 1.2) < 0.8 else Color8(50, 84, 120))
		Look.SAND:                                               # the builders' arch in the big dune
			var glow := Color(0.45, 0.95, 0.85, (0.9 * beat) if on else 0.22)
			for q: Array in [[-14, -156, 28, 2], [-14, -132, 28, 2], [-14, -156, 2, 26], [12, -156, 2, 26], [-6, -148, 12, 10]]: b(q[0], q[1], q[2], q[3], glow)
			for x in [-73, 69]: for i in 4: b(x, -96 + i * 22, 4, 10, Color(glow, glow.a * (0.55 + 0.45 * sin(clock * 1.6 - i * 0.8))))
			if on: for i in 7: b(-38, -112 + i * 16, 76, 16, Color(0.3, 0.9, 0.85, 0.035 * (i + 1) * beat))
			for i in 7: b(roundf(-150.0 + fposmod(clock * 34.0 + i * 47.0, 320.0)), -184.0 + absf(fposmod(clock * 34.0 + i * 47.0, 320.0) - 150.0) * 0.45 + i % 3 * 6, 8, 2, Color(1.0, 0.86, 0.62, 0.5))
		Look.STONE:                                              # an arch of the builders
			var dark :=  Color8(52, 50, 64)
			var mid :=  Color8(92, 90, 108)
			var pale :=  Color8(140, 138, 156)
			for s: float in [-1.0, 1.0]:
				var x := -58.0 if s < 0.0 else 34.0
				b(x, -100, 24, 100, dark); b(x + 2, -98, 20, 98, mid); b(x + 2, -98, 4, 98, pale)
				for i in 4: b(x + 2, -76 + i * 25, 20, 2, dark)
			b(-64, -126, 128, 28, dark); b(-62, -124, 124, 24, mid); b(-62, -124, 124, 4, pale); b(-22, -126, 44, 28, dark); b(-20, -124, 40, 24, pale.darkened(0.1))
			b(-34, -98, 68, 98, Color8(14, 14, 24))
			var glow := Color(0.45, 0.95, 0.85, (0.9 * beat) if on else 0.18)
			for q: Array in [[-10, -118, 20, 2], [-10, -106, 20, 2], [-10, -118, 2, 14], [8, -118, 2, 14], [-3, -113, 6, 5]]: b(q[0], q[1], q[2], q[3], glow)
			if on: for i in 6: b(-34, -98 + i * 16, 68, 16, Color(0.3, 0.9, 0.85, 0.03 * (i + 1) * beat))
		Look.METRO_UP:                                           # stairs, and the street's light at the top of them
			b(-66, -150, 132, 150, Color8(24, 32, 40)); b(-62, -146, 124, 146, Color8(48, 82, 80)); b(-62, -146, 124, 4, Color8(98, 146, 134)); b(-54, -138, 108, 138, Color8(18, 20, 32))
			for i in 9: b(-54 + i * 6, -14 - i * 14, 108 - i * 12, 14, Color8(62 + i * 14, 62 + i * 13, 80 + i * 8)); b(-54 + i * 6, -14 - i * 14, 108 - i * 12, 3, Color8(110 + i * 14, 108 + i * 13, 124 + i * 9))
			for i in 6: b(-20 - i * 6, -138 + i * 22, 40 + i * 12, 22, Color(1.0, 0.7, 0.55, (0.34 - i * 0.055) * beat))
			for s: float in [-1.0, 1.0]: for i in 9: b(s * (52.0 - i * 5.6) - 2.0, -40 - i * 11, 4, 14, Color8(214, 168, 88))
			b(-40, -176, 80, 22, Color8(24, 30, 38)); b(-38, -174, 76, 18, Color8(178, 52, 50)); draw_string(PixelUI.font(), Vector2(-20, -158), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(255, 236, 190))
		Look.STEEL_OUT:                                          # the rolling door from inside, the harbour behind it
			b(-62, -132, 124, 132, Color8(24, 32, 62)); b(-58, -128, 116, 128, Color8(98, 124, 180)); b(-50, -118, 100, 118, Color8(34, 58, 110))
			b(-50, -60, 100, 40, Color8(28, 90, 120)); for q: Array in [[-44, 26, 34], [-14, 20, 48], [10, 28, 28]]: b(q[0], -60 - q[2], q[1], q[2], Color8(24, 34, 72)); for k in 6: b(q[0] + 4 + (k % 2) * 10, -54 - q[2] + int(k / 2.0) * 10, 5, 5, Color8(255, 216, 130))
			b(-50, -20, 100, 20, Color8(210, 228, 250)); for i in 2: b(-50, -118 + i * 10, 100, 9, Color8(150, 172, 212)); b(-50, -118 + i * 10, 100, 2, Color8(204, 222, 250))
			for i in 9: b(-62, -128 + i * 14, 4, 7, Color8(248, 200, 76)); b(58, -128 + i * 14, 4, 7, Color8(248, 200, 76))
			for i in 8: b(-46 + fposmod(i * 37.0 + clock * 9.0, 90.0), -96 + fposmod(i * 23.0 + clock * 22.0, 78.0), 2, 2, Color.WHITE)
			b(-30, -158, 60, 20, Color8(24, 32, 62)); b(-28, -156, 56, 16, Color8(40, 150, 110)); draw_string(PixelUI.font(), Vector2(-20, -141), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(220, 255, 236))
		Look.SAND_OUT:                                           # the arch, with the evening in it
			b(-66, -146, 132, 146, Color8(70, 40, 40)); b(-62, -142, 124, 142, Color8(196, 132, 90)); b(-62, -142, 124, 4, Color8(246, 190, 130)); b(-62, -142, 6, 142, Color8(236, 176, 118)); b(52, -142, 10, 142, Color8(130, 82, 66)); b(-46, -124, 92, 124, Color8(70, 40, 40))
			for i in 6: b(-42, -120 + i * 20, 84, 20, [Color8(80, 44, 110), Color8(120, 54, 118), Color8(178, 70, 112), Color8(230, 104, 104), Color8(250, 152, 108), Color8(252, 190, 128)][i])
			for i in 21: b(-42 + i * 4, -roundf((26.0 + sin(i * 0.32 + 1.0) * 14.0) / 2.0) * 2.0, 4, roundf((26.0 + sin(i * 0.32 + 1.0) * 14.0) / 2.0) * 2.0, Color8(214, 132, 92))
			b(-10, -96, 16, 16, Color8(255, 226, 160)); for i in 5: b(42 + i * 26, -8 - i * 2, 30, 4, Color(1.0, 0.75, 0.5, (0.3 - i * 0.05) * beat)); b(-44 + i * 6, -124 + i * 24, 88 + i * 10, 24, Color(1.0, 0.7, 0.45, 0.06))
		Look.YARD, Look.YARD_OUT:                                # a timber gate, rails running in, a lantern on it
			var ink := Color8(22, 15, 22)
			var wood := Color8(126, 80, 56)
			b(-62, -118, 124, 118, ink); b(-44, -98, 88, 98, Color8(12, 9, 16))
			for i in 5: b(-40 + i * 8, -92 + i * 14, 80 - i * 16, 92 - i * 14, Color(1.0, 0.68, 0.36, (0.05 + 0.035 * i) * beat if on else 0.02))
			for s: float in [-1.0, 1.0]: b(-60.0 if s < 0.0 else 44.0, -116, 16, 116, wood); b(-60.0 if s < 0.0 else 44.0, -116, 4, 116, wood.lightened(0.25)); for k in 4: b(-54.0 if s < 0.0 else 50.0, -100 + k * 26, 2, 14, wood.darkened(0.35))
			b(-72, -130, 144, 22, ink); b(-70, -128, 140, 18, wood); b(-70, -128, 140, 4, wood.lightened(0.3)); for k in 6: b(-58 + k * 24, -116, 14, 2, wood.darkened(0.35))
			for k in 6: b(-30 + k * 3, -6 - k * 6, 60 - k * 6, 4, wood.darkened(0.2)); b(-26 + k * 4, -8 - k * 6, 4, 8, Color8(176, 186, 196)); b(22 - k * 4, -8 - k * 6, 4, 8, Color8(176, 186, 196))
			b(-34, -152, 68, 20, ink); b(-32, -150, 64, 16, Color8(214, 150, 60)); draw_string(PixelUI.font(), Vector2(-20 if look == Look.YARD else -16, -138), "YARD" if look == Look.YARD else "OUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
			for s: float in [-78.0, 66.0]: b(s, -104, 12, 4, ink); b(s + 1, -100, 10, 14, Color(1.0, 0.8, 0.44) if on else Color8(96, 70, 56)); b(s, -86, 12, 4, ink); if on: for k in 3: b(s - 8 - k * 8, -106 - k * 8, 28 + k * 16, 26 + k * 16, Color(1.0, 0.7, 0.36, 0.09 * beat))
		Look.OUT:
			b(-36, -112, 72, 112, Color8(24, 24, 36)); b(-32, -108, 64, 108, Color8(84, 96, 116)); b(-26, -102, 52, 102, Color8(20, 26, 40))
			for i in 5: b(-26, -102 + i * 12, 52, 12, Color(1.0, 0.92, 0.7, (0.5 - i * 0.09) * beat))
			for i in 7: b(-14, -96 + i * 14, 28, 3, Color8(180, 190, 206))
			for x in [-16, 13]: b(x, -102, 3, 102, Color8(150, 160, 180))

# ---------------------------------------------------------------- the houses round the doors (drawn once)
func h(x: float, y: float, w: float, t: float, c: Color) -> void: still.draw_rect(Rect2(x, y, w, t), c)

func draw_still() -> void:
	match look:
		Look.METRO: old_house(open_now)
		Look.STEEL: cold_house(open_now)
		Look.SAND: dune()

func old_house(on: bool) -> void:
	h(-110, -8, 220, 8, Color8(72, 70, 98)); h(-110, -8, 220, 2, Color8(146, 144, 176))
	h(-100, -140, 200, 132, Color8(26, 46, 48))
	for row in 15: for i in 11:                                    # green tiles, a few of them gone
		var x := -100.0 + i * 20.0 - (10.0 if row % 2 else 0.0)
		var from := maxf(x + 1.0, -100.0)
		var to := minf(x + 19.0, 100.0)
		if SideRoom.dice(i, row) > 0.05 and to > from: h(from, -138 + row * 8.6, to - from, 7, Color8(58, 112, 98).lerp(Color8(84, 146, 118), SideRoom.dice(row, i)) if row < 11 else Color8(150, 58, 56).lerp(Color8(180, 78, 64), SideRoom.dice(row, i)))
	h(-100, -44, 200, 4, Color8(232, 206, 150))
	for x in [-106, -62, 54, 98]: h(x, -146, 8, 138, Color8(92, 26, 40)); h(x + 2, -146, 4, 138, Color8(184, 52, 52)); h(x + 2, -146, 2, 138, Color8(236, 100, 80)); h(x - 2, -14, 12, 6, Color8(110, 108, 134)); h(x - 2, -146, 12, 6, Color8(238, 186, 86))
	h(-54, -110, 108, 102, Color8(14, 14, 24))                      # the stairs
	for i in 7: h(-52 + i * 6, -92 + i * 12, 104 - i * 12, 12, Color8(84 - i * 9, 84 - i * 9, 106 - i * 11)); h(-52 + i * 6, -92 + i * 12, 104 - i * 12, 2, Color8(140 - i * 15, 140 - i * 15, 164 - i * 17))
	for s: float in [-1.0, 1.0]: for i in 7: h(s * (48.0 - i * 6.0) - 1.0, -104 + i * 12, 2, 14, Color8(214, 168, 88))
	if not on:
		for i in 9: h(-52 + i * 12.5, -108, 4, 100, Color8(116, 116, 146))
		for y in [-104, -60, -16]: h(-54, y, 108, 4, Color8(150, 150, 180))
	h(-96, -98, 34, 44, Color8(70, 26, 36)); h(-94, -96, 30, 40, Color8(28, 34, 50)); h(-98, -54, 38, 4, Color8(238, 186, 86))      # tickets
	h(64, -104, 32, 54, Color8(70, 26, 36)); h(66, -102, 28, 50, Color8(236, 222, 184))                                                # the line's map
	for i in 5: h(70 + [0, 6, 12, 8, 14][i], -98 + i * 9, 4, 4, Color8(190, 50, 50)); h(71 + [0, 6, 12, 8, 14][i], -94 + i * 9, 2, 6, Color8(220, 110, 90)) if i < 4 else null
	for i in 7:                                                    # the roof, with its corners turned up
		var w := 262.0 - i * i * 3.4
		h(-w / 2.0, -152 - i * 6, w, 6, Color8(36, 62, 84).lerp(Color8(66, 124, 134), i / 6.0)); h(-w / 2.0, -152 - i * 6, w, 2, Color8(110, 184, 182).darkened(0.35 - i * 0.05))
		for k in int(w / 16.0): h(-w / 2.0 + 6 + k * 16, -150 - i * 6, 2, 4, Color8(24, 40, 62))
	for s: float in [-1.0, 1.0]: for k in 3: h(s * (128.0 + k * 4.0) - 4.0, -158 - k * 6, 8, 8, Color8(66, 124, 134).lightened(0.1 * k))
	h(-78, -196, 156, 6, Color8(238, 186, 86)); h(-78, -196, 156, 2, Color8(255, 230, 150)); for x in [-84, 74]: h(x, -204, 10, 14, Color8(238, 186, 86))
	h(-76, -148, 152, 32, Color8(60, 20, 34)); h(-74, -146, 148, 28, Color8(160, 40, 48)); h(-74, -146, 148, 2, Color8(240, 120, 90)); h(-68, -140, 16, 16, Color8(255, 230, 170)); h(-64, -136, 8, 8, Color8(160, 40, 48))
	still.draw_string(PixelUI.font(), Vector2(-44, -125), "OLD LINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(255, 236, 180) if on else Color8(206, 160, 130))

func cold_house(on: bool) -> void:
	var wall := Color8(96, 124, 182)
	h(-124, -176, 248, 176, Color8(32, 42, 82))
	for i in 20: h(-122 + i * 12.2, -174, 8, 174, wall); h(-122 + i * 12.2, -174, 2, 174, wall.lightened(0.3)); h(-114 + i * 12.2, -174, 2, 174, wall.darkened(0.35))
	h(-122, -150, 244, 34, Color8(34, 52, 108)); h(-122, -150, 244, 3, Color8(92, 214, 240)); h(-122, -119, 244, 3, Color8(92, 214, 240))
	still.draw_string(PixelUI.font(), Vector2(-56, -127), "COLD STORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(224, 246, 255))
	for q: Array in [[-90, -146, 4, 26], [-101, -135, 26, 4], [-97, -143, 4, 4], [-83, -143, 4, 4], [-97, -127, 4, 4], [-83, -127, 4, 4]]: h(q[0] + 4, q[1], q[2], q[3], Color8(150, 236, 255))
	h(-60, -112, 120, 112, Color8(24, 32, 62)); h(-56, -108, 112, 108, Color8(60, 78, 126)); h(-50, -104, 100, 104, Color8(12, 20, 42))      # its door
	for i in 9: h(-60 if i % 2 else -60, -112 + i * 12.4, 4, 6, Color8(248, 200, 76)); h(56, -112 + i * 12.4, 4, 6, Color8(248, 200, 76))
	if on:                                                             # up: one sees the shelves
		for i in 2: h(-50, -104 + i * 9, 100, 8, Color8(160, 182, 220)); h(-50, -104 + i * 9, 100, 2, Color8(210, 226, 250))
		h(-50, -84, 100, 84, Color8(30, 48, 88)); h(-20, -84, 40, 4, Color8(200, 246, 255)); for k in 4: h(-26 - k * 8, -80 + k * 20, 52 + k * 16, 20, Color(0.6, 0.92, 1.0, 0.16 - k * 0.03))
		for q: Array in [[-48, -34, 30, 34, Color8(150, 74, 62)], [-48, -62, 30, 26, Color8(58, 116, 134)], [20, -30, 28, 30, Color8(164, 132, 70)]]: h(q[0], q[1], q[2], q[3], q[4]); h(q[0], q[1], q[2], 4, Color8(214, 234, 255))
	else: for i in 13: h(-50, -104 + i * 8, 100, 7, Color8(150, 172, 212)); h(-50, -104 + i * 8, 100, 2, Color8(204, 222, 250))
	for x in [-108, 78]:                                             # windows, frosted over
		h(x, -100, 30, 36, Color8(24, 32, 62)); h(x + 2, -98, 26, 32, Color8(255, 222, 140) if on else Color8(70, 100, 150)); h(x + 14, -98, 2, 32, Color8(24, 32, 62)); h(x, -66, 32, 4, Color8(236, 248, 255)); h(x + 2, -72, 10, 6, Color8(214, 236, 255, 200)); h(x + 20, -96, 8, 6, Color8(214, 236, 255, 160))
	h(-114, -44, 46, 44, Color8(90, 46, 60)); h(-112, -42, 42, 42, Color8(196, 92, 68)); for i in 4: h(-108 + i * 10, -38, 4, 34, Color8(146, 62, 58)); h(-114, -48, 46, 6, Color8(236, 248, 255))
	h(76, -28, 40, 28, Color8(30, 60, 80)); h(78, -26, 36, 26, Color8(66, 150, 156)); h(78, -26, 36, 4, Color8(130, 214, 210)); h(76, -32, 40, 6, Color8(236, 248, 255))
	for x in [-86, 38]: h(x, -222, 48, 38, Color8(32, 42, 82)); h(x + 2, -220, 44, 36, Color8(124, 146, 192)); Pix.disc(still, Vector2(x + 24, -206), 15.0, Color8(26, 36, 68), 2.0)
	h(-8, -214, 10, 30, Color8(76, 92, 140)); h(-12, -218, 18, 6, Color8(124, 146, 192))
	h(-130, -186, 260, 12, Color8(236, 246, 255)); h(-130, -178, 260, 4, Color8(176, 206, 244)); for i in 5: h(-120 + i * 54, -190, 34, 4, Color8(236, 246, 255))
	for x in [-86, 38]: h(x - 2, -226, 52, 6, Color8(236, 246, 255))
	for i in 22: h(-128 + i * 12, -174, 4, 4 + (i * 7) % 13, Color8(214, 236, 255)); h(-128 + i * 12, -174, 2, 8 + (i * 7) % 13, Color.WHITE)
	for q: Array in [[-138, 30, 10], [-128, 18, 16], [106, 32, 10], [112, 18, 16]]: h(q[0], -q[2], q[1], q[2], Color8(226, 240, 255))

func dune() -> void:
	var lit := Color8(240, 160, 100)
	var dark := Color8(188, 100, 84)
	var top := func(x: float) -> float:                              # how high the dune is there
		var u := (x + 450.0) / 380.0 if x < -70.0 else (430.0 - x) / 500.0
		return roundf((272.0 * pow(clampf(u, 0.0, 1.0), 1.4) + sin(x * 0.03) * 4.0 * clampf(u * 3.0, 0.0, 1.0)) / 2.0) * 2.0
	for i in 222:
		var x := -450.0 + i * 4.0
		var y: float = top.call(x)
		if y < 2.0: continue
		var c := lit if x < -70.0 else dark
		h(x, -y, 4, y, c); h(x, -y, 4, 4, Color8(255, 206, 140) if x < -70.0 else Color8(232, 146, 100))
		for k in int(y / 18.0): if SideRoom.dice(i / 5, k) > 0.45: h(x, -y + 14 + k * 18 + roundf(sin(x * 0.05 + k) * 2.0) * 2.0, 4, 2, c.darkened(0.12))
	var stone := Color8(172, 118, 84)
	var edge := Color8(84, 54, 54)
	var pale := Color8(236, 180, 122)
	h(-104, -128, 208, 128, edge)                                     # what the wind has uncovered of the front
	for row in 8:
		for i in 6:
			var x := -102.0 + i * 36.0 - (18.0 if row % 2 else 0.0)
			var from := maxf(x, -102.0)
			var to := minf(x + 34.0, 102.0)
			if to > from: h(from, -126 + row * 16, to - from, 14, stone.darkened(0.12 + 0.2 * SideRoom.dice(i, row))); h(from, -126 + row * 16, to - from, 2, stone)
	for s: float in [-1.0, 1.0]:                                      # its two pillars
		var x := -84.0 if s < 0.0 else 58.0
		h(x, -126, 26, 126, edge); h(x + 2, -126, 22, 126, stone.lightened(0.08)); h(x + 2, -126, 4, 126, pale); h(x + 18, -126, 6, 126, stone.darkened(0.2)); h(x + 9, -100, 8, 86, edge); h(x - 4, -8, 34, 8, stone.darkened(0.1))
	h(-112, -164, 224, 38, edge); h(-110, -162, 220, 34, stone); h(-110, -162, 220, 4, pale); h(-110, -132, 220, 4, stone.darkened(0.25))
	for i in 12: h(-106 + i * 18, -150, 10, 4, edge); h(-102 + i * 18, -146, 2, 8, edge)
	h(-26, -170, 52, 48, edge); h(-24, -168, 48, 44, pale.darkened(0.12)); h(-24, -168, 48, 4, pale.lightened(0.2)); h(-18, -160, 36, 32, Color8(40, 34, 48))
	h(-96, -176, 150, 12, edge); h(-94, -174, 146, 10, stone.lightened(0.05)); h(-94, -174, 146, 2, pale); h(54, -170, 14, 6, stone.darkened(0.2))
	h(-40, -114, 80, 114, Color8(14, 14, 24)); h(-46, -114, 6, 114, pale.darkened(0.2)); h(40, -114, 6, 114, stone.darkened(0.3)); h(-46, -120, 92, 6, pale.darkened(0.1))
	h(150, -66, 24, 66, edge); h(152, -64, 20, 64, stone.darkened(0.05)); h(152, -64, 4, 64, pale); h(146, -72, 22, 8, stone); h(182, -16, 44, 16, edge); h(184, -14, 40, 14, stone); h(184, -14, 40, 3, pale)
	for i in 62:                                                       # and the sand that has already blown back against it
		var x := -124.0 + i * 4.0
		var y := 6.0 + 44.0 * pow(absf(x) / 124.0, 3.0) + sin(x * 0.09) * 3.0
		if absf(x) < 40.0: y = 4.0
		y = roundf(y / 2.0) * 2.0
		h(x, -y, 4, y, lit if x < 60.0 else dark.lightened(0.12)); h(x, -y, 4, 2, Color8(255, 206, 140))
	for i in 20: if i % 3: h(-96 + i * 8, -178 - i % 4 * 2, 8, 4 + i % 4 * 2, lit)
