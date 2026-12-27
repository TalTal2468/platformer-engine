class_name Cradle extends Node2D
## The secret under the drop: past the leviathan, stone light to stone light, a throat in the pit's floor leads to a
## place older than the laboratory, where a film holds the whole sea up overhead.
##   The First Shore: four carvings, and a stone under each to say when in the telling it comes (F). In order: the door.
##   The Locks (TideLocks, a child of this node): the egg is floated up to the highest pool; the second door.
##   The Cradle: the egg goes home, and the leviathan stops hunting (Ocean.calm).
## The rock itself is in the scene (Map/Rocks/Cradle...). Names, light and respawns: SeaLab.AREAS.

const SHORE := Rect2(8600, 4440, 1360, 420)
const LOCKS := Rect2(8600, 5000, 1360, 330)
const NEST := Rect2(8600, 5460, 1360, 380)
const FILM_Y := 4400.0
## Each carving: where (its middle), and when in the telling it comes.
const CARVINGS := [[8730.0, 3], [8940.0, 1], [9430.0, 4], [9640.0, 2]]
const NEST_X := 9330.0
const ARCH := Rect2(9470, 5520, 400, 230)

var set_to := [1, 2, 3, 1]                             # what each stone says
var lit := [0.0, 0.0, 0.0, 0.0]
var solved := false
var home := 0.0                                        # the egg, coming to rest in the nest
var sent := -1.0                                       # seconds since it was let go
var clock := 0.0
var step := 0.0
var key_was_down := true
var told := {}
var doors: Array[LabDoor] = []
var locks: TideLocks
var ocean: Ocean
var lab: SeaLab
var pane: LabWindow
var prompt: WallSign
var glow: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	var back := Node2D.new()                               # the rooms' back walls: the same rock, far darker
	back.z_index = 0
	back.z_as_relative = false
	add_child(back)
	for r: Rect2 in [Rect2(9180, 4130, 120, 310), SHORE, Rect2(9840, 4860, 120, 140), LOCKS, Rect2(8600, 5330, 120, 130), NEST]:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		var m := ShaderMaterial.new()
		m.shader = preload("res://Decor/planet2/sea_rock.gdshader")
		m.set_shader_parameter("atlas", preload("res://Assets/Planet1/terrain.png"))
		m.set_shader_parameter("ground", true)
		p.material = m
		back.add_child(p)
	var dim := Node2D.new()
	dim.draw.connect(func() -> void: for r: Rect2 in [Rect2(9180, 4130, 120, 310), SHORE, Rect2(9840, 4860, 120, 140), LOCKS, Rect2(8600, 5330, 120, 130), NEST]: dim.draw_rect(r, Color(0.03, 0.05, 0.09, 0.62)))
	back.add_child(dim)
	back.add_child(Shrine.new())
	pane = LabWindow.new()
	pane.area = ARCH
	pane.towers = false
	pane.ground = 900.0
	pane.holes.append(ARCH)
	add_child(pane)
	var un := CanvasItemMaterial.new()
	un.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = un
	glow.draw.connect(draw_glow)
	add_child(glow)
	for q: Array in [[9790.0, SHORE.end.y], [8770.0, LOCKS.end.y]]:
		var d := LabDoor.new()
		d.position = Vector2(q[0], q[1])
		add_child(d)
		doors.append(d)
	for c in get_children(): if c is TideLocks: locks = c
	if locks: locks.carried.connect(func() -> void:
		doors[1].open()
		create_tween().tween_property(self, "home", 1.0, 3.0).set_trans(Tween.TRANS_SINE))
	prompt = MiningState.prompt(self, "F - TURN THE STONE", NodePath(""), LabArt.GLOW)
	prompt.material = un

func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line)

func _process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null: return
	if lab == null: lab = get_tree().get_first_node_in_group("sea_lab") as SeaLab
	var pl := ocean.player
	var me := pl.global_position + Vector2(0, -25)
	visible = me.y > 3500.0 and me.x > 7600.0 and me.x < 11000.0
	if not visible: return
	clock += delta
	var at := -1
	if SHORE.has_point(me):
		once("shore", "Air. The whole sea's hanging up there, and this place is bone dry. It's older than the lab. Much older.")
		for i in 4:
			var near := absf(me.x - float(CARVINGS[i][0])) < 150.0
			lit[i] = move_toward(lit[i], 1.0 if near or solved else 0.25, delta * 1.2)
			if absf(me.x - float(CARVINGS[i][0])) < 44.0 and pl.is_on_floor() and me.y > SHORE.end.y - 60.0 and pl.can_move and not solved: at = i
	var send := NEST.has_point(me) and home >= 1.0 and sent < 0.0 and absf(me.x - NEST_X) < 70.0 and pl.can_move
	if NEST.has_point(me): once("nest", "A nest. Bigger than my ship. All those marks... she's been coming back here for longer than there have been people.")
	if at >= 0:
		if prompt.text != "F - TURN THE STONE": prompt.text = "F - TURN THE STONE"
		prompt.global_position = Vector2(float(CARVINGS[at][0]) - 86.0, SHORE.end.y - 116.0)
	elif send:
		if prompt.text != "F - LET HER HEAR IT": prompt.text = "F - LET HER HEAR IT"
		prompt.global_position = Vector2(NEST_X - 90.0, NEST.end.y - 190.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at >= 0 or send else 0.0, delta * 8.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down:
		if at >= 0: turn(at)
		elif send: let_go()
	key_was_down = down
	if sent >= 0.0: sent += delta
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()

func turn(i: int) -> void:
	set_to[i] = int(set_to[i]) % 4 + 1
	Sfx.play(self, TritusSfx.sound("crank"), -12.0)
	for k in 4: if int(set_to[k]) != int(CARVINGS[k][1]): return
	solved = true
	Sfx.play(self, Sfx.alien(), -8.0)
	doors[0].open()
	MiningState.say(self, "One pool. Then they poured, and it rose. Then her. Then nothing but her.")

## The end of it: she comes to the arch, and knows.
func let_go() -> void:
	sent = 0.0
	ocean.song = true
	Sfx.play(self, TritusSfx.song(), -6.0)
	var after := func(s: float, f: Callable) -> void: get_tree().create_timer(s, false).timeout.connect(f)
	after.call(3.6, func() -> void: Sfx.play(self, TritusSfx.groan(), -9.0))
	after.call(5.0, func() -> void:
		ocean.calm = true
		if lab and lab.stalker: lab.stalker.come(ARCH.get_center()))
	after.call(9.0, func() -> void: MiningState.say(self, "That's all she wanted. All this time."))
	after.call(14.0, func() -> void: MiningState.say(self, "...I don't think she'll mind me swimming out."))

# ---------------------------------------------------------------- painted once
func _draw() -> void:
	var stone := Color8(104, 124, 130)
	for i in 4:                                             # the carvings' slabs, and the stones under them
		var x: float = CARVINGS[i][0]
		var y := SHORE.end.y
		draw_rect(Rect2(x - 96.0, y - 260.0, 192, 164), Color8(150, 176, 176))
		draw_rect(Rect2(x - 94.0, y - 258.0, 188, 160), Color8(20, 28, 40))
		draw_rect(Rect2(x - 92.0, y - 256.0, 184, 156), Color8(18, 34, 46))
		draw_rect(Rect2(x - 26.0, y - 96.0, 52, 30), Color8(20, 28, 40))
		draw_rect(Rect2(x - 2.0, y - 66.0, 4, 28), Color8(20, 28, 40))
		for q: Array in [[20.0, 40.0], [24.0, 34.0], [28.0, 10.0]]: draw_rect(Rect2(x - q[0], y - q[1], q[0] * 2.0, q[1]), Color8(24, 27, 36))
		for q: Array in [[18.0, 38.0], [22.0, 32.0], [26.0, 8.0]]: draw_rect(Rect2(x - q[0], y - q[1], q[0] * 2.0, q[1]), stone)
		draw_rect(Rect2(x - 18.0, y - 38.0, 36, 2), stone.lightened(0.3))
	for k in 4:                                             # the telling: four places, first to last
		var r := strip(k)
		draw_rect(r.grow(6.0), Color8(150, 176, 176))
		draw_rect(r.grow(4.0), Color8(20, 28, 40))
		draw_rect(r, Color8(14, 26, 36))
	# the nest: a ring of great ribs and weed round a hollow
	var n := Vector2(NEST_X, NEST.end.y)
	for k in range(-15, 16):
		var h := 16.0 + 5.0 * absf(k) * (1.0 if absi(k) > 4 else 0.4) + float((k * 7) & 7)
		var x := n.x + k * 13.0
		draw_rect(Rect2(x - 5.0, n.y - h, 10, h), Color8(24, 27, 36))
		draw_rect(Rect2(x - 3.0, n.y - h + 2.0, 6, h), Color8(146, 150, 138) if k % 2 else Color8(116, 122, 120))
		draw_rect(Rect2(x - 3.0, n.y - h + 2.0, 2, h), Color8(206, 206, 186))
	LabArt.growth(self, n.x - 200.0, n.x + 200.0, n.y, 0.6)
	# the arch's rim
	for k in 60:
		var u := k / 60.0 * TAU
		var p := (ARCH.get_center() + Vector2(cos(u) * ARCH.size.x, sin(u) * ARCH.size.y).clamp(-ARCH.size * 0.5, ARCH.size * 0.5)).snapped(Vector2(4, 4))
		var s := 18.0 + (k * 13) % 14
		draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), Color8(30, 33, 44))
		draw_rect(Rect2(p - Vector2(s, s) / 2.0 + Vector2(2, 2), Vector2(s - 6.0, 2)), Color8(74, 80, 96))
	# years and years of the same marks in the rock
	for g in 6: for k in 4: for j in 22: draw_rect(Rect2(Vector2(8950 + g * 58 + k * 9 + j, 5520 + (g % 3) * 50 + j * 4), Vector2(2, 4)), Color8(20, 23, 32))

# ---------------------------------------------------------------- what glows
func draw_glow() -> void:
	# the film over the throat, holding the sea up
	for i in 30:
		var y := FILM_Y + roundf(sin(clock * 2.4 + i * 0.5) * 1.4) * 2.0
		glow.draw_rect(Rect2(9180.0 + i * 4.0, y - 4.0, 4, 8), Color(LabArt.GLOW, 0.2 + 0.1 * sin(clock * 3.0 - i)))
		glow.draw_rect(Rect2(9180.0 + i * 4.0, y, 4, 2), Color(0.8, 1.0, 0.96, 0.8))
	glow.draw_texture_rect(LabArt.HALO, Rect2(9120, FILM_Y - 80.0, 240, 160), false, Color(LabArt.GLOW, 0.3))
	for i in 4:
		var x: float = CARVINGS[i][0]
		carving(Vector2(x - 88.0, SHORE.end.y - 252.0), CARVINGS[i][1], lit[i])
		var c := Color(LabArt.GLOW if solved else Color(1.0, 0.78, 0.4), 0.65 + 0.35 * lit[i])
		for k in 4: glow.draw_rect(Rect2(x - 21.0 + k * 11.0, SHORE.end.y - 90.0, 8, 18), c if k < int(set_to[i]) else Color(0.3, 0.42, 0.48, 0.5))      # its place in the telling
		glow.draw_rect(Rect2(x - 1.0, SHORE.end.y - 66.0, 2, 28), Color(c, 0.6))
		for k in int(set_to[i]): glow.draw_rect(Rect2(x - 14.0 + k * 8.0, SHORE.end.y - 28.0, 4, 6), c)
	telling()
	if home > 0.0:
		var from := Vector2(8660, 5480)
		var to := Vector2(NEST_X, NEST.end.y - 40.0)
		var p := from.lerp(to, home) + Vector2(0, -sin(home * PI) * 60.0)
		if sent >= 0.0:
			var u := clampf((sent - 7.0) / 5.0, 0.0, 1.0)
			p = p.lerp(ARCH.get_center(), smoothstep(0.0, 1.0, u))
			if u >= 1.0: p = Vector2.INF
		if p != Vector2.INF: TideLocks.egg_at(glow, p + Vector2(0, sin(clock * 1.4) * 2.0), 1.0, clock)
		if sent >= 0.0 and sent < 5.0: for k in 4:
			var r := fposmod(sent * 70.0 + k * 60.0, 240.0)
			for j in 16: glow.draw_rect(Rect2((to + Vector2.from_angle(-PI * j / 15.0) * (30.0 + r)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(LabArt.GLOW, 0.5 * (1.0 - r / 240.0)))
	for k in 16:                                            # motes, thin and slow
		var u := fposmod(clock * 0.03 + k * 0.137, 1.0)
		var p := Vector2(NEST.position.x + fposmod(k * 397.0, NEST.size.x), NEST.end.y - u * NEST.size.y) + Vector2(sin(clock * 0.5 + k) * 14.0, 0)
		glow.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(2, 2)), Color(LabArt.GLOW, 0.5 * sin(u * PI)))

## The four places of the telling, on the wall over the stones.
static func strip(k: int) -> Rect2: return Rect2(9040.0 + k * 106.0, 4478.0, 88, 74)

## What the telling says as the stones stand: each picture in the place its stone gives it; two in one place clash.
func telling() -> void:
	for place in 4:
		var r := strip(place)
		var here: Array = range(4).filter(func(i: int) -> bool: return int(set_to[i]) == place + 1)
		for i: int in here: carving(r.position, CARVINGS[i][1], 1.0 if here.size() == 1 else 0.3, 2.0)
		var c := LabArt.GLOW if solved else (Color(1.0, 0.78, 0.4) if here.size() == 1 else Color(1.0, 0.36, 0.3) if here.size() > 1 else Color(0.35, 0.48, 0.54))
		for q: Rect2 in [Rect2(r.position.x, r.end.y + 1.0, r.size.x, 2)]: glow.draw_rect(q, c)
		for k in place + 1: glow.draw_rect(Rect2(r.get_center().x - place * 5.0 - 3.0 + k * 10.0, r.end.y + 12.0, 6, 10), c)
		if here.is_empty(): for q: Vector2 in [Vector2(-6, -14), Vector2(-2, -18), Vector2(2, -18), Vector2(6, -14), Vector2(6, -10), Vector2(2, -6), Vector2(0, -2), Vector2(0, 8)]: glow.draw_rect(Rect2(r.get_center() + q - Vector2(2, 2), Vector2(4, 4)), Color(c, 0.8))
		if place < 3: for q: Array in [[0, -6], [4, -2], [0, 2]]: glow.draw_rect(Rect2(r.end.x + 7.0 + q[0], r.get_center().y + q[1], 4, 4), Color(0.8, 1.0, 0.96, 0.8))

## A carving, 44 x 37 marks of `u` px: the sea at one time in its story.
func carving(o: Vector2, stage: int, a: float, u := 4.0) -> void:

	var line := Color(LabArt.GLOW, 0.45 + 0.5 * a)
	var faint := Color(LabArt.GLOW, 0.08 + 0.2 * a)
	var dot := func(x: float, y: float, c: Color) -> void: if x >= 0.0 and y >= 0.0 and x < 44.0 and y < 37.0: glow.draw_rect(Rect2(o + Vector2(floorf(x), floorf(y)) * u, Vector2(u, u)), c)
	var top: int = [31, 23, 13, 3][stage - 1]
	for x in 44:                                            # the ground, a hollow in the middle; the sea over it
		var g := 32 + (3 if x > 15 and x < 29 else (1 if x > 12 and x < 32 else 0))
		dot.call(x, g, line)
		if stage > 1 or (x > 13 and x < 31):
			dot.call(x, top + (1 if stage == 1 else 0) + (1 if (x + int(clock * 2.0)) % 8 < 4 else 0), Color(0.5, 0.85, 1.0, 0.3 + 0.6 * a))
	if stage > 1: for y in range(top + 4, 32, 4): for x in range((y * 3) % 7, 44, 7): dot.call(x, y, faint)
	var eel := func(cx: float, cy: float, n: int, wave: float) -> void:
		for k in n: dot.call(cx - k, cy + sin(k * 0.55 + clock * 1.2) * wave, line)
		dot.call(cx + 1.0, cy, Color(1.0, 0.85, 0.5, a))
	match stage:
		1:
			for k in 9: dot.call((k * 17) % 43, (k * 11) % 20 + 1, faint if k % 2 else line)
			eel.call(24.0, 34.0, 5, 0.6)
		2:
			for s: int in [4, 38]:                                # the builders, tall, pouring
				for y in range(14, 32): dot.call(s, y, line)
				for q: Vector2 in [Vector2(-1, 11), Vector2(0, 10), Vector2(1, 11), Vector2(1, 12), Vector2(-1, 12), Vector2(0, 13)]: dot.call(s + q.x, q.y, line)
				var d := 1 if s < 20 else -1
				for k in 5: dot.call(s + d * (k + 1), 16, line)
				for y in range(17, 24): if (y + int(clock * 6.0)) % 3: dot.call(s + d * 6, y, Color(0.5, 0.85, 1.0, 0.3 + 0.6 * a))
			eel.call(25.0, 29.0, 8, 1.0)
		3:
			for s: int in [4, 9, 37]: for y in range(20 + s % 3 * 2, 32):
				dot.call(s, y, line)
				dot.call(s + 2, y + 1, line)
			for x in 7:
				dot.call(30 + x - 4, 24, line)
				dot.call(30 + x - 4, 31, line)
			for y in 8:
				dot.call(26, 24 + y, line)
				dot.call(32, 24 + y, line)
			eel.call(30.0, 28.0, 3, 0.5)
			eel.call(34.0, 18.0, 27, 2.0)
		4:
			for s: int in [5, 38]: for y in range(26, 32): dot.call(s + (y % 2), y, faint)
			for k in 30:                                          # round and round one egg
				var p := Vector2(22, 19) + Vector2.from_angle(k * 0.2 + clock * 0.25) * Vector2(14, 10)
				dot.call(p.x, p.y, line)
			for q: Vector2 in [Vector2(21, 18), Vector2(22, 17), Vector2(23, 18), Vector2(23, 19), Vector2(22, 20), Vector2(21, 19)]: dot.call(q.x, q.y, Color(1.0, 0.85, 0.5, 0.3 + 0.7 * a))
