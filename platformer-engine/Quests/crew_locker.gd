class_name CrewLocker extends QuestThing
## THE LAST DAY: ASTRA-4's crew locker by the wreck. Four doors, four people, and on each door two wheels: where they went on
## the last day, and what they took. Set all eight as the torn notes tell it, and it opens on their last recording.

const CREW := [["HALE", "COMMANDER", Color8(222, 172, 78)], ["OKONJO", "MINER", Color8(216, 110, 74)], ["VEX", "SCOUT", Color8(106, 196, 146)], ["MORI", "MEDIC", Color8(122, 164, 230)]]
const PLACES := ["THE MINE", "THE LAKE", "THE PEAKS", "THE RADIO"]
const THINGS := ["ROPE", "LAMP", "FLARE", "MEDICINE"]
const RIGHT := [[1, 2], [0, 0], [2, 1], [3, 3]]
const SAID := ["Day 31. Evening. This is Mori, at the radio. All four of us can see the light now.", "Hale says it's over the lake. Vex says it stands on the peaks. Okonjo sees it from the bottom of the mine. *From the bottom of the mine.*", "So I asked them all to point at it. And I looked out, and I pointed too.", "We're pointing at each other. All of us. Whatever it is, it isn't in the sky. It's ... hold on. Somebody's knocking."]
enum {OFF, SETS, WRONG, OPENS, TALKS}
var phase := OFF
var wheels := []
var at := Vector2i.ZERO
var turn := 0.0
var t := 0.0
var line := 0
var layer: CanvasLayer
var view: Control
var title := "THE LAST DAY"
var hint: String:
	get: return "Read the four torn notes. Every place has one person, and every thing went to one place."

func _ready() -> void:
	super()
	wheels = [[3, 0], [1, 2], [0, 3], [2, 1]]

func gone() -> bool: return Quests.flags.has("lastday")
func advice() -> String:
	if Quests.step(quest, 0)[0] < 4: return "FIND ALL FOUR NOTES FIRST"
	for i in 4: for k in 2: if wheels[i][k] != RIGHT[i][k]: return "%s: %s" % [CREW[i][0], [PLACES, THINGS][k][RIGHT[i][k]]]
	return "OPEN IT"

func use() -> void:
	hold(true)
	phase = SETS
	t = 0.0
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.draw.connect(draw_view)
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.play(self, Sfx.knock(), -12.0)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	if phase != OFF: phase = OFF

func leave() -> void:
	dropped()
	hold(false)

func live(delta: float) -> void:
	if not busy: return
	t += delta
	turn = move_toward(turn, 0.0, delta * 6.0)
	if view: view.queue_redraw()
	if phase == WRONG and t > 1.4: phase = SETS
	if phase == OPENS and t > 1.6:
		phase = TALKS
		t = 0.0
		line = 0
		Sfx.play(self, ShipSfx.blip(520.0), -18.0)

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	var code: Key = event.physical_keycode
	if phase == TALKS:
		var all := TalkBox.plain(SAID[line]).length() / 34.0
		if code in [KEY_F, KEY_SPACE, KEY_ENTER]:
			if t < all: t = all
			elif line < SAID.size() - 1:
				line += 1
				t = 0.0
				if line == SAID.size() - 1: get_tree().create_timer(3.6).timeout.connect(func() -> void: if phase == TALKS: for i in 3: get_tree().create_timer(i * 0.42).timeout.connect(func() -> void: Sfx.play(self, Sfx.knock(), -6.0)))
			else: end()
		elif event.is_action_pressed("ui_cancel"): end()
		return
	if phase != SETS: return
	if event.is_action_pressed("ui_cancel"): leave()
	elif code in [KEY_F, KEY_SPACE, KEY_ENTER]: pull()
	elif code in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]: at.x = posmod(at.x + (1 if code in [KEY_D, KEY_RIGHT] else -1), 4)
	elif code in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]: at.y = 1 - at.y
	elif code in [KEY_Q, KEY_E]:
		var way := 1 if code == KEY_E else -1
		wheels[at.x][at.y] = posmod(wheels[at.x][at.y] + way, 4)
		turn = float(way)
		Sfx.play(self, ShipSfx.blip(420.0 + wheels[at.x][at.y] * 40.0), -24.0)

func pull() -> void:
	t = 0.0
	if wheels == RIGHT:
		phase = OPENS
		Sfx.play_part(self, "activate", -10.0)
	else:
		phase = WRONG
		Sfx.play(self, Sfx.knock(), -8.0)

func end() -> void:
	leave()
	Quests.flag("lastday")

# ---------------------------------------------------------------- how it looks
func _draw() -> void:
	draw_rect(Rect2(-62, -4, 124, 8), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-58, -88, 116, 90), Color8(28, 32, 44)); draw_rect(Rect2(-56, -86, 112, 86), Color8(122, 132, 146)); draw_rect(Rect2(-56, -86, 112, 4), Color8(188, 198, 206))
	for i in 4:
		var x := -54 + i * 28
		var c: Color = CREW[i][2]
		draw_rect(Rect2(x, -80, 24, 78), Color8(28, 32, 44))
		if gone():
			draw_rect(Rect2(x + 1, -79, 22, 76), Color8(44, 48, 62)); draw_rect(Rect2(x + 3, -50, 18, 2), Color8(90, 98, 112)); draw_rect(Rect2(x + 4 + i, -48, 10, 34 - i * 4), c.darkened(0.35)); draw_rect(Rect2(x - 4, -79, 5, 76), c.darkened(0.1))
			continue
		draw_rect(Rect2(x + 1, -79, 22, 76), Color8(150, 158, 170)); draw_rect(Rect2(x + 1, -79, 3, 76), Color8(196, 204, 212)); draw_rect(Rect2(x + 4, -72, 16, 8), c); for k in 3: draw_rect(Rect2(x + 6, -58 + k * 4, 12, 2), Color8(84, 92, 108))
		for k in 2: draw_rect(Rect2(x + 7, -40 + k * 14, 10, 10), Color8(28, 32, 44)); draw_rect(Rect2(x + 9, -38 + k * 14, 6, 6), Color8(236, 224, 192))
		if i % 2: draw_rect(Rect2(x + 3, -14, 9, 6), Color8(150, 92, 66)); draw_rect(Rect2(x + 14, -22, 6, 4), Color8(150, 92, 66))
	for k in 9: draw_rect(Rect2(-62 + k * 14, -5 + (k % 3), 14, 7), Color8(224, 192, 128))              # sand blown up against it

func icon(c: Vector2, place: bool, i: int) -> void:
	var o := c - Vector2(20, 16)
	var list: Array = ([[[0, 12, 40, 20, 92, 62, 56], [8, 4, 24, 8, 92, 62, 56], [12, 14, 16, 18, 24, 18, 26], [17, 18, 6, 6, 104, 216, 160]], [[0, 16, 40, 16, 74, 164, 186], [4, 20, 14, 2, 190, 236, 240], [20, 26, 16, 2, 190, 236, 240], [0, 10, 40, 6, 46, 104, 110]], [[0, 24, 40, 8, 104, 124, 170], [6, 14, 28, 10, 132, 152, 196], [14, 4, 12, 10, 240, 246, 250], [12, 10, 16, 4, 240, 246, 250]], [[6, 14, 28, 18, 196, 196, 184], [10, 18, 12, 8, 38, 62, 66], [26, 18, 4, 4, 214, 122, 70], [18, 2, 2, 12, 120, 130, 144], [12, 0, 14, 4, 120, 130, 144]]] if place else
		[[[6, 6, 28, 22, 204, 172, 112], [12, 12, 16, 10, 70, 54, 48], [30, 20, 6, 12, 204, 172, 112]], [[14, 6, 12, 4, 90, 80, 84], [12, 10, 16, 18, 255, 206, 120], [17, 13, 6, 12, 255, 246, 214], [10, 28, 20, 4, 90, 80, 84]], [[16, 12, 8, 20, 206, 66, 60], [17, 6, 6, 6, 255, 220, 120], [14, 0, 12, 6, 255, 246, 200], [16, 20, 8, 3, 240, 230, 210]], [[4, 8, 32, 24, 236, 236, 226], [16, 12, 8, 16, 206, 66, 60], [12, 16, 16, 8, 206, 66, 60], [14, 4, 12, 4, 120, 130, 144]]])[i]
	for e: Array in list: view.draw_rect(Rect2(o + Vector2(e[0], e[1]), Vector2(e[2], e[3])), Color8(e[4], e[5], e[6]))

func put(x: float, y: float, s: String, c: Color, fs := 20) -> void: view.draw_string(PixelUI.font(), Vector2(roundf(x - TalkBox.wide_of(s, fs) / 2.0), y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_view() -> void:
	var v := view
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.02, 0.03, 0.06, 0.72))
	var r := Rect2(roundf(v.size.x / 2.0) - 440, 34, 880, 392)
	if phase == WRONG: r.position.x += roundf(sin(t * 40.0) * 4.0 * maxf(1.0 - t * 3.0, 0.0))
	v.draw_rect(r.grow(8), Color8(22, 26, 38)); v.draw_rect(r.grow(5), Color8(116, 126, 140)); v.draw_rect(Rect2(r.position - Vector2(5, 5), Vector2(r.size.x + 10, 4)), Color8(196, 206, 214)); v.draw_rect(r, Color8(40, 46, 60))
	var ajar := clampf(t / 1.2, 0.0, 1.0) if phase == OPENS else (1.0 if phase == TALKS else 0.0)
	for i in 4:
		var x := r.position.x + 6 + i * 219.0
		var d := Rect2(x, r.position.y + 6, 211, r.size.y - 12)
		var c: Color = CREW[i][2]
		v.draw_rect(d, Color8(20, 24, 34))                   # inside: shelves, a suit, their things
		if ajar > 0.0:
			for k in 6: v.draw_rect(Rect2(d.position + Vector2(4, 4 + k * 62), Vector2(d.size.x - 8, 62)), Color8(46, 52, 68).lerp(Color8(30, 34, 48), k / 6.0))
			v.draw_rect(Rect2(d.position + Vector2(4, 96), Vector2(d.size.x - 8, 6)), Color8(120, 130, 144))
			var s := d.position + Vector2(104, 0)
			for q: Array in [[-34, 28, 52, 52, 0], [-26, 38, 42, 26, 3], [-20, 42, 12, 8, 4], [-36, 130, 72, 96, 0], [-48, 136, 14, 74, 1], [36, 136, 14, 74, 1], [-34, 226, 28, 84, 1], [8, 226, 28, 84, 1], [-20, 146, 40, 16, 2], [-36, 206, 72, 8, 3], [-36, 312, 32, 14, 3], [6, 312, 32, 14, 3]]: v.draw_rect(Rect2(s + Vector2(q[0], q[1]), Vector2(q[2], q[3])), [Color8(212, 212, 202), Color8(176, 178, 176), c, Color8(58, 64, 82), Color8(150, 190, 206)][q[4]])
			icon(d.position + Vector2(178, 72), false, RIGHT[i][1])
		var w := d.size.x * (1.0 - ajar * 0.93)
		if w > 40.0:
			v.draw_rect(Rect2(d.position, Vector2(w, d.size.y)), Color8(148, 158, 170)); v.draw_rect(Rect2(d.position, Vector2(4, d.size.y)), Color8(200, 208, 214)); v.draw_rect(Rect2(d.position.x + w - 5, d.position.y, 5, d.size.y), Color8(92, 102, 118)); v.draw_rect(Rect2(d.position, Vector2(w, 4)), Color8(200, 208, 214))
			for q: Array in [[12, 340, 26, 10], [30, 352, 40, 8], [150, 8, 30, 6], [178, 14, 18, 14], [170, 330, 26, 8]]: if q[0] + q[2] < w: v.draw_rect(Rect2(d.position + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(168, 118, 90, 150))
		else: v.draw_rect(Rect2(d.position, Vector2(maxf(w, 12.0), d.size.y)), c.darkened(0.2))
		if ajar > 0.0: continue
		v.draw_rect(Rect2(d.position + Vector2(12, 12), Vector2(187, 84)), Color8(28, 32, 44)); v.draw_rect(Rect2(d.position + Vector2(15, 15), Vector2(181, 78)), c.darkened(0.45))       # who
		var f := d.position + Vector2(50, 56)
		for q: Array in [[-24, -28, 48, 44, 0], [-20, -24, 40, 36, 1], [-14, -16, 34, 22, 2], [-10, -12, 8, 6, 3], [-20, 18, 40, 18, 1], [-20, 18, 40, 5, 4]]: v.draw_rect(Rect2(f + Vector2(q[0], q[1]), Vector2(q[2], q[3])), [Color8(28, 32, 44), Color8(226, 226, 214), Color8(38, 52, 70), Color8(170, 214, 224), c][q[4]])
		v.draw_string(PixelUI.font(), d.position + Vector2(88, 50), CREW[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE); v.draw_string(PixelUI.font(), d.position + Vector2(88, 70), CREW[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c.lightened(0.4))
		for k in 2:                                          # the two wheels
			var b := Rect2(d.position + Vector2(20, 114 + k * 128), Vector2(171, 106))
			var mine := phase == SETS and at == Vector2i(i, k)
			put(b.get_center().x, b.position.y + 2, "WAS AT" if k == 0 else "TOOK THE", Color8(60, 68, 84), 10)
			v.draw_rect(Rect2(b.position + Vector2(0, 8), b.size - Vector2(0, 12)), Color8(28, 32, 44)); v.draw_rect(Rect2(b.position + Vector2(4, 12), b.size - Vector2(8, 20)), Color8(236, 224, 192))
			var roll := roundf(turn * 22.0) if mine else 0.0
			icon(b.get_center() + Vector2(0, -14 + roll), k == 0, wheels[i][k])
			put(b.get_center().x, b.end.y - 14 + roll * 0.5, [PLACES, THINGS][k][wheels[i][k]], Color8(52, 44, 66))
			for g in 3: v.draw_rect(Rect2(b.position + Vector2(4, 12 + g * 4), Vector2(b.size.x - 8, 4)), Color(0, 0, 0, 0.26 - g * 0.08)); v.draw_rect(Rect2(b.position.x + 4, b.end.y - 12 - g * 4, b.size.x - 8, 4), Color(0, 0, 0, 0.26 - g * 0.08))
			if mine:
				v.draw_rect(Rect2(b.position + Vector2(0, 8), b.size - Vector2(0, 12)), PixelUI.GOLD, false, 3.0)
				QuestLook.key(v, b.position + Vector2(-10, 44), "Q"); QuestLook.key(v, Vector2(b.end.x - 14, b.position.y + 44), "E")
	var foot := r.end.y + 18.0
	if phase == TALKS:
		var b := Rect2(r.position.x, foot, r.size.x, 120)
		v.draw_rect(b, PixelUI.BG); v.draw_rect(b, PixelUI.TEAL, false, 2.0)
		for k in 30: var h := 4.0 + absf(sin(clock * 9.0 + k * 1.3) * sin(clock * 3.1 + k)) * (26.0 if t < SAID[line].length() / 34.0 else 3.0); v.draw_rect(Rect2(b.position.x + 16 + k * 5, b.position.y + 34 - h / 2.0, 3, h), PixelUI.TEAL)
		v.draw_string(PixelUI.font(), b.position + Vector2(180, 40), "ASTRA-4 / LAST RECORDING", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)
		v.draw_multiline_string(PixelUI.font(), b.position + Vector2(18, 72), TalkBox.plain(SAID[line]).left(int(t * 34.0)), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 36.0, 20, 3, PixelUI.TEXT)
		return
	for i in 4:                                              # the notes, as far as they are found
		var b := Rect2(r.position.x + i * 222.0, foot, 214, 112)
		var id: String = TornNote.PAGES.keys()[i]
		if Quests.has(quest, id): TornNote.page(v, b, TornNote.PAGES[id][1], TornNote.PAGES[id][0], 10, i + 1.0)
		else: v.draw_rect(b, Color(1, 1, 1, 0.05)); v.draw_rect(b, Color(1, 1, 1, 0.16), false, 2.0); put(b.get_center().x, b.get_center().y + 4, "A NOTE IS MISSING", PixelUI.TEXT_DIM, 10)
	var said := "WASD  CHOOSE A WHEEL      Q E  TURN IT      F  PULL THE HANDLE      ESC  LEAVE"
	if phase == WRONG: said = "IT DOESN'T OPEN.  THAT ISN'T HOW IT WAS"
	put(v.size.x / 2.0, v.size.y - 36.0, said, PixelUI.BAD if phase == WRONG else PixelUI.TEXT)
