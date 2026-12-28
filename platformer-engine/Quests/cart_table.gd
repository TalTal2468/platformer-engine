class_name CartTable extends QuestThing
## OFF THE TIMETABLE: the old yard's carts drive themselves, but all of them need the tunnel, the bridge and the hoist, and
## only one fits into each at a time. The cadet moves each cart's row on the timetable, then rings the bell, and the carts
## really run. Two shifts: three carts, then four. (Each shift has exactly one timetable that works.)

## A row: "-" on its own track, "T" in the tunnel, "B" on the bridge, "L" in the hoist. A beat each.
const SHIFTS := [["-TT-BB--LL-", "-L-BBB--T-", "-T-BB-L--"], ["-TT--BBB--LL-", "-L---BBB---TT--", "-TT--B--L---", "-L-B--T-"]]
const CLOSING := [14, 17]
const FIRST := [[0, 0, 5], [0, 0, 0, 0]]
const BEAT := 0.62
const PLACES := {"T": ["TUNNEL", Color8(168, 124, 232)], "B": ["BRIDGE", Color8(250, 190, 84)], "L": ["HOIST", Color8(84, 214, 190)]}
const ORE := [Color8(226, 128, 74), Color8(96, 206, 142), Color8(172, 136, 238), Color8(104, 176, 236)]
enum {REST, PLANS, RUNS, CRASH, IN}
var phase := REST
var shift := 0
var starts: Array[int] = []
var pick := 0
var t := 0.0
var clash := []                 # [cart, cart, where, beat]
var layer: CanvasLayer
var view: Control
var carts: Node2D
var title := "OFF THE TIMETABLE"
var hint: String:
	get: return "The same colour must never stand twice in one column: only one cart fits into each place."

func _ready() -> void:
	super()
	material = SideRoom.unshaded()
	add_to_group("cart_tables")
	carts = Node2D.new()
	carts.material = SideRoom.unshaded()
	carts.z_index = 1
	carts.draw.connect(draw_carts)
	add_child(carts)
	begin()

func begin() -> void:
	shift = mini(Quests.found.get(quest, []).size(), 1)
	starts.assign(FIRST[shift])
	pick = 0

func gone() -> bool: return Quests.has(quest, "Shift2")
func rows() -> Array: return SHIFTS[shift]
func forward(i: int) -> bool: return (rows()[i] as String).find("T") < (rows()[i] as String).find("L")

## The first two carts in one place at one time, or nothing.
func trouble() -> Array:
	for beat in CLOSING[shift]:
		var there := {}
		for i in rows().size():
			var k: int = beat - starts[i]
			var row: String = rows()[i]
			if k < 0 or k >= row.length() or row[k] == "-": continue
			if there.has(row[k]): return [there[row[k]], i, row[k], beat]
			there[row[k]] = i
	return []

func answer() -> Array: return [[1, 4, 0], [4, 1, 0, 9]][shift]
func advice() -> String:
	for i in rows().size(): if starts[i] != answer()[i]: return "CART %d: %s" % [i + 1, "LATER" if starts[i] < answer()[i] else "EARLIER"]
	return "RING THE BELL"

func use() -> void:
	begin()
	hold(true)
	phase = PLANS
	Sfx.play_part(self, "activate", -16.0)
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.size = Vector2(1040, 238)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	layer.add_child(view)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	phase = REST

func leave() -> void:
	dropped()
	hold(false)

func live(delta: float) -> void:
	carts.queue_redraw()
	if not busy: return
	view.position = Vector2(roundf((get_viewport_rect().size.x - view.size.x) / 2.0), get_viewport_rect().size.y - view.size.y - 10)
	view.queue_redraw()
	if phase in [RUNS, CRASH, IN]: t += delta
	match phase:
		RUNS:
			var beat := t / BEAT
			if int(beat) != int((t - delta) / BEAT): Sfx.play(self, ShipSfx.blip(300.0 if int(beat) % 2 else 360.0), -30.0)
			if not clash.is_empty() and beat >= clash[3] + 0.55: crash()
			elif beat >= CLOSING[shift]:
				phase = IN
				t = 0.0
				Sfx.play_part(self, "start_chime", -14.0)
		CRASH: if t > 2.0: phase = PLANS
		IN: if t > 2.6:
			Quests.collect(quest, "Shift%d" % (shift + 1))
			if gone(): leave()
			else:
				begin()
				phase = PLANS

func crash() -> void:
	phase = CRASH
	t = 0.0
	var r: Rect2 = SortingYard.BLOCKS["TBL".find(clash[2])]
	var at := global_position - position + (get_node(room) as Node2D).position + Vector2(r.get_center().x, SortingYard.LINE - 20.0)
	Puff.burst(get_parent(), at, Vector2(20, 10), 22, Color8(255, 206, 110), 0.6, Vector2(90, 260), 300.0, 0.0, Vector2(2, 6), 0.8)
	for i in 3: get_tree().create_timer(i * 0.09).timeout.connect(func() -> void: Sfx.play(self, Sfx.knock(), -4.0 - i * 3.0))

@export var room: NodePath

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed: return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		if phase == PLANS: leave()
		return
	if phase != PLANS: return
	var w := QuestConsole.way(event.physical_keycode)
	if w.y != 0: pick = posmod(pick + w.y, rows().size())
	elif w.x != 0:
		var now := clampi(starts[pick] + w.x, 0, CLOSING[shift] - (rows()[pick] as String).length())
		Sfx.play(self, ShipSfx.blip(520.0 if now != starts[pick] else 240.0), -24.0)
		starts[pick] = now
	elif event.physical_keycode in [KEY_F, KEY_SPACE, KEY_ENTER] and not event.echo:
		clash = trouble()
		phase = RUNS
		t = 0.0
		for i in 2: Sfx.play_part(self, "diesel_horn", -22.0 - i * 6.0, 0.0, 0.0, 1.5 + i * 0.3)

# ---------------------------------------------------------------- the carts
## Where a cart is `beat` beats after the bell (in the room), and whether it is in a place.
func where(i: int, beat: float) -> Vector2:
	var row: String = rows()[i]
	var k := clampf(beat - starts[i], 0.0, row.length() - 0.001)
	var on := forward(i)
	var x := 40.0 if on else 1200.0                       # (rolls through one stretch after the other)
	var a := 0
	while a < row.length():
		var b := a
		while b < row.length() and row[b] == row[a]: b += 1
		var to := x
		if row[a] == "-":
			var next := row.substr(b, 1)
			to = (1200.0 if on else 40.0) if next == "" else (SortingYard.BLOCKS["TBL".find(next)].position.x if on else SortingYard.BLOCKS["TBL".find(next)].end.x)
		else: to = SortingYard.BLOCKS["TBL".find(row[a])].end.x if on else SortingYard.BLOCKS["TBL".find(row[a])].position.x
		if k < b:
			x = lerpf(x, to, (k - a) / float(b - a))
			break
		x = to
		a = b
	return Vector2(x, SortingYard.rail(x, i))

func draw_carts() -> void:
	var from: Vector2 = (get_node(room) as Node2D).position - position
	var beat := t / BEAT if phase == RUNS else (0.0 if phase in [REST, PLANS] else float(CLOSING[shift]))
	if gone(): beat = 99.0
	if phase == CRASH: beat = clash[3] + 0.55
	for i in rows().size():
		var p := where(i, beat)
		var moving := phase == RUNS and beat > starts[i] and beat < starts[i] + (rows()[i] as String).length()
		var tilt := 0.0
		if phase == CRASH and i in clash.slice(0, 2):
			tilt = (0.3 if forward(i) else -0.3) * minf(t * 6.0, 1.0)
			p += Vector2(0, -absf(sin(minf(t * 5.0, PI))) * 24.0)
		cart(from + p + (Vector2(0, roundf(absf(sin(clock * 16.0)))) if moving else Vector2.ZERO), i, tilt, p.x if moving else 0.0)
	tunnel(from)
	for k in 3:                                          # a signal at each place: red while there is one in it
		var r: Rect2 = SortingYard.BLOCKS[k]
		var taken := false
		if phase == RUNS: for i in rows().size():
			var at := int(beat) - starts[i]
			if at >= 0 and at < (rows()[i] as String).length() and rows()[i][at] == "TBL"[k]: taken = true
		if phase == CRASH: taken = clash[2] == "TBL"[k]
		for x: float in [r.position.x - 22.0, r.end.x + 14.0]:
			var at := from + Vector2(x, SortingYard.LINE - 62.0)
			carts.draw_rect(Rect2(at, Vector2(10, 24)), SortingYard.INK)
			carts.draw_rect(Rect2(at + Vector2(2, 2), Vector2(6, 8)), Color8(255, 84, 70) if taken else Color8(74, 34, 38)); carts.draw_rect(Rect2(at + Vector2(2, 13), Vector2(6, 8)), Color8(48, 70, 52) if taken else Color8(100, 240, 150))
			if taken: carts.draw_rect(Rect2(at + Vector2(-6, -6), Vector2(22, 22)), Color(1.0, 0.3, 0.2, 0.2))
		var plate: Array = PLACES["TBL"[k]]
		var w := TalkBox.wide_of(plate[0], 10)
		var s := from + Vector2(r.get_center().x - w / 2.0, SortingYard.LINE - (108.0 if k == 0 else 92.0))
		carts.draw_rect(Rect2(s - Vector2(8, 12), Vector2(w + 16, 18)), SortingYard.INK); carts.draw_rect(Rect2(s - Vector2(6, 10), Vector2(w + 12, 14)), (plate[1] as Color).darkened(0.45))
		carts.draw_string(PixelUI.font(), s, plate[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, (plate[1] as Color).lightened(0.4))

func cart(at: Vector2, i: int, tilt: float, rolled: float) -> void:
	carts.draw_set_transform(at.round(), tilt, Vector2.ONE)
	var c: Color = ORE[i]
	for k in 7: carts.draw_rect(Rect2(-22 + k * 6, -34 - [2, 6, 10, 12, 8, 8, 2][k], 8, 14), c.darkened(0.35 - 0.1 * (k % 3))); if k % 2: carts.draw_rect(Rect2(-20 + k * 6, -34 - [2, 6, 10, 12, 8, 8, 2][k], 4, 4), c.lightened(0.45))
	for q: Array in [[-27, -32, 54, 24, SortingYard.INK], [-25, -30, 50, 20, Color8(104, 112, 126)], [-25, -30, 50, 4, Color8(172, 182, 192)], [-23, -12, 46, 4, Color8(70, 76, 92)], [-15, -26, 3, 14, Color8(70, 76, 92)], [13, -26, 3, 14, Color8(70, 76, 92)], [-9, -27, 18, 15, SortingYard.INK], [-8, -26, 16, 13, c]]: carts.draw_rect(Rect2(q[0], q[1], q[2], q[3]), q[4])
	carts.draw_string(PixelUI.font(), Vector2(-3, -16), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, SortingYard.INK)
	for x: float in [-15.0, 15.0]:
		carts.draw_rect(Rect2(x - 7, -11, 14, 10), SortingYard.INK); carts.draw_rect(Rect2(x - 5, -12, 10, 12), SortingYard.INK); carts.draw_rect(Rect2(x - 4, -9, 8, 7), Color8(142, 150, 162))
		var turn := Vector2.from_angle(rolled * 0.16) * 2.0
		carts.draw_rect(Rect2(Vector2(x - 1, -7) + turn.round(), Vector2(2, 2)), SortingYard.INK)
	var front := 27.0 if forward(i) else -31.0
	carts.draw_rect(Rect2(front, -26, 4, 8), Color8(255, 236, 160) if phase == RUNS else Color8(150, 120, 80))
	carts.draw_set_transform(Vector2.ZERO)

## The rock the tunnel goes through, in front of the carts in it.
func tunnel(from: Vector2) -> void:
	var r: Rect2 = SortingYard.BLOCKS[0]
	for row in 14: for k in 6:
		var x := r.position.x + 12.0 + k * 18.0 + (SideRoom.dice(row, k) * 4.0)
		var y := -330.0 + row * 24.0
		var stone := Color8(104, 70, 62).darkened(0.35 * SideRoom.dice(row * 7 + k, 3.0))
		carts.draw_rect(Rect2(from + Vector2(x, y), Vector2(20, 26)), stone.darkened(0.45)); carts.draw_rect(Rect2(from + Vector2(x, y), Vector2(18, 23)), stone); carts.draw_rect(Rect2(from + Vector2(x, y), Vector2(18, 3)), stone.lightened(0.2))
	for x: float in [r.position.x, r.end.x - 16.0]:        # its two mouths, in timber
		carts.draw_rect(Rect2(from + Vector2(x, -262), Vector2(16, 92)), SortingYard.INK); carts.draw_rect(Rect2(from + Vector2(x + 2, -260), Vector2(12, 88)), SortingYard.WOOD.lightened(0.1)); carts.draw_rect(Rect2(from + Vector2(x + 2, -260), Vector2(3, 88)), SortingYard.WOOD.lightened(0.35))
	for i in 5: carts.draw_rect(Rect2(from + Vector2(r.position.x + 22.0 + i * 20.0, -338.0 - (i % 2) * 8.0), Vector2(18, 16)), Color8(84, 56, 54))

# ---------------------------------------------------------------- the board, and the timetable on it
func _draw() -> void:
	for q: Array in [[-6, -44, 12, 44, SortingYard.INK], [-4, -42, 8, 42, SortingYard.WOOD], [-46, -96, 92, 56, SortingYard.INK], [-44, -94, 88, 52, Color8(46, 62, 70)], [-44, -94, 88, 8, Color8(214, 150, 60)]]: draw_rect(Rect2(q[0], q[1], q[2], q[3]), q[4])
	for i in 3: for k in 4: draw_rect(Rect2(-40 + k * 18 + i * 6, -80 + i * 12, 14, 7), [Color8(70, 90, 98), PLACES.T[1], PLACES.B[1], PLACES.L[1]][(k + i) % 4].darkened(0.0 if wanted() or gone() else 0.5))
	draw_rect(Rect2(50, -78, 14, 12), Color8(250, 200, 90)); draw_rect(Rect2(53, -82, 8, 4), Color8(250, 200, 90)); draw_rect(Rect2(48, -66, 18, 3), Color8(180, 120, 50)); draw_rect(Rect2(55, -63, 4, 4), SortingYard.INK); draw_rect(Rect2(46, -88, 22, 3), SortingYard.INK)
	if gone(): draw_rect(Rect2(-14, -108, 28, 6), PixelUI.GOOD)

func draw_view() -> void:
	var n := rows().size()
	view.draw_rect(Rect2(6, 6, view.size.x, view.size.y), Color(0, 0, 0, 0.45))
	view.draw_rect(Rect2(Vector2.ZERO, view.size), SortingYard.INK); view.draw_rect(Rect2(3, 3, view.size.x - 6, view.size.y - 6), Color8(116, 72, 52)); view.draw_rect(Rect2(3, 3, view.size.x - 6, 3), Color8(176, 118, 80))
	view.draw_rect(Rect2(10, 40, view.size.x - 20, view.size.y - 68), Color8(30, 38, 46))
	view.draw_string(PixelUI.font(), Vector2(18, 30), "TIMETABLE   SHIFT %d OF 2" % (shift + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(255, 236, 190))
	var x := 470.0
	for key: String in PLACES:
		view.draw_rect(Rect2(x, 14, 18, 18), PLACES[key][1]); view.draw_string(PixelUI.font(), Vector2(x + 26, 30), "ONE IN THE " + PLACES[key][0] if key != "B" else "ONE ON THE BRIDGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color8(255, 236, 190))
		x += 180.0
	var columns: int = CLOSING[shift]
	var left := 118.0
	var wide := floorf((view.size.x - left - 26.0) / columns)
	var top := 62.0
	var tall := 34.0 if n == 4 else 42.0
	for k in columns + 1:
		view.draw_rect(Rect2(left + k * wide, 46, 2, view.size.y - 80), Color(1, 1, 1, 0.09 if k < columns else 0.5))
		if k < columns: view.draw_string(PixelUI.font(), Vector2(left + k * wide + wide / 2.0 - 6, 57), "%02d" % k, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.45))
	for i in n:
		var y := top + i * tall
		var mine := phase == PLANS and i == pick
		view.draw_rect(Rect2(14, y, view.size.x - 32, tall - 4), Color(1, 1, 1, 0.1 if mine else 0.035))
		view.draw_rect(Rect2(18, y + 3, 22, tall - 10), ORE[i]); view.draw_string(PixelUI.font(), Vector2(25, y + tall / 2.0 + 5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, SortingYard.INK)
		view.draw_string(PixelUI.font(), Vector2(48, y + tall / 2.0 + 2), "FROM LEFT" if forward(i) else "FROM RIGHT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT)
		var row: String = rows()[i]
		var from := left + starts[i] * wide
		view.draw_rect(Rect2(from, y + tall / 2.0 - 6, row.length() * wide, 8), Color8(120, 134, 148)); view.draw_rect(Rect2(from, y + tall / 2.0 - 6, row.length() * wide, 2), Color8(190, 202, 212))
		for k in row.length(): if row[k] != "-":
			var c: Color = PLACES[row[k]][1]
			var r := Rect2(from + k * wide + 1, y + 2, wide - 2 + (2 if k + 1 < row.length() and row[k + 1] == row[k] else 0), tall - 8)
			var bad: bool = phase == CRASH and i in clash.slice(0, 2) and starts[i] + k == clash[3]
			view.draw_rect(r, c if not bad else PixelUI.BAD); view.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), c.lightened(0.4)); view.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), c.darkened(0.35))
			view.draw_string(PixelUI.font(), Vector2(r.position.x + wide / 2.0 - 5, y + tall / 2.0 + 5), row[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c.darkened(0.65))
		if mine:
			view.draw_rect(Rect2(from - 2, y, row.length() * wide + 4, tall - 4), PixelUI.GOLD, false, 2.0)
			for s in 2: for k in 4: view.draw_rect(Rect2(from - 8 - k * 2 if s == 0 else from + row.length() * wide + 6 + k * 2, y + 6 + (k if s == 0 else k), 2, tall - 16 - k * 2), Color(PixelUI.GOLD, 0.5 + 0.5 * sin(clock * 6.0)))
	if phase == RUNS or phase == CRASH: view.draw_rect(Rect2(left + (t / BEAT if phase == RUNS else clash[3] + 0.55) * wide, 44, 3, view.size.y - 76), Color8(255, 246, 200))
	var said := "W S  CART      A D  EARLIER, LATER      F  RING THE BELL      ESC  LEAVE"
	if phase == CRASH: said = "%02d:  CARTS %d AND %d, BOTH %s THE %s" % [clash[3], clash[0] + 1, clash[1] + 1, "ON" if clash[2] == "B" else "IN", PLACES[clash[2]][0]]
	if phase == RUNS: said = "THE CARTS ARE RUNNING ..."
	if phase == IN: said = "ALL IN, AND ON TIME" + ("      THE NIGHT SHIFT HAS FOUR" if shift == 0 else "")
	view.draw_string(PixelUI.font(), Vector2(18, view.size.y - 9), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20 if phase != PLANS else 10, Color8(255, 170, 120) if phase == CRASH else Color8(255, 236, 190))
