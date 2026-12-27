class_name PumpHall extends Node2D
@warning_ignore_start("standalone_ternary")
## The pump hall: a wall of old pipes between a pump that still runs and two places that need its water, the press that
## holds the far door and the dock beyond it. Each joint turns a quarter when the cadet works it (F, standing at it; there
## are two shelves to get at the upper ones). Water runs as far as the pipes let it. No leaks, both ends fed: solved.

signal running

const FLOOR := 3320.0
const X0 := 20440.0
const Y0 := 3056.0
const S := 88.0
const COLS := 7
const ROWS := 3
const N := 1
const E := 2
const SO := 4
const W := 8
## The joints as they have to end up (which sides are open), row by row; 0: a rusted-out hole.
const ANSWER := [[SO|E, SO|E, E|W, E|W, E|W, W|SO, SO|E], [N|SO, N|SO, 0, SO|E, W|SO, N|E, W|N], [E|W, W|N|E, E|W, W|N, N|E, E|W, E|W]]
## How many quarter turns off each one starts.
const OFF := [[1, 1, 1, 0, 1, 2, 3], [1, 1, 0, 2, 1, 3, 1], [1, 2, 1, 1, 0, 1, 1]]
## These are seized: they don't turn.
const SEIZED := [Vector2i(3, 0), Vector2i(4, 2)]
const PUMP_ROW := 2
const OUT_ROWS := [0, 2]           # the press, the dock
const SHELVES := [Rect2(X0, 3232, S * COLS, 8), Rect2(X0, 3144, S * COLS, 8)]

var open: Array = []               # [row][col] -> sides
var spin: Array = []               # how far a joint still has to swing round, in quarters
var wet := {}                      # Vector2i -> how many joints from the pump
var fill := {}                     # eased 0..1
var leaks: Array[Vector3i] = []    # col, row, side
var fed := [false, false]
var solved := false
var hold := 0.0
var clock := 0.0
var step := 0.0
var spray := 0.0
var key_was_down := true
var told := false
var at := Vector2i(-1, -1)
var lab: SeaLab
var prompt: WallSign
var glow: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lab = LabArt.lab_of(self)
	for r in ROWS:
		open.append([])
		spin.append([])
		for c in COLS:
			var m: int = ANSWER[r][c]
			for k in int(OFF[r][c]): m = turned(m)
			open[r].append(m)
			spin[r].append(0.0)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = mat
	glow.draw.connect(draw_glow)
	add_child(glow)
	LabArt.solid(self, SHELVES)
	prompt = MiningState.prompt(self, "F - TURN IT", NodePath(""), SeaLab.GLOW)
	prompt.material = mat
	flow()

static func turned(m: int) -> int:           # a quarter turn, clockwise
	return ((m << 1) & 15) | (m >> 3)

static func side(d: int) -> Vector2i:
	return {N: Vector2i(0, -1), E: Vector2i(1, 0), SO: Vector2i(0, 1), W: Vector2i(-1, 0)}[d]

static func across(d: int) -> int:
	return {N: SO, SO: N, E: W, W: E}[d]

## Where the water gets to, and where it gets out.
func flow() -> void:
	wet.clear()
	leaks.clear()
	fed = [false, false]
	if not (int(open[PUMP_ROW][0]) & W): return
	var todo: Array[Vector2i] = [Vector2i(0, PUMP_ROW)]
	wet[todo[0]] = 0
	while not todo.is_empty():
		var q: Vector2i = todo.pop_front()
		for d: int in [N, E, SO, W]:
			if not (int(open[q.y][q.x]) & d): continue
			var to := q + side(d)
			if q == Vector2i(0, PUMP_ROW) and d == W: continue
			if to.x == COLS and to.y in OUT_ROWS:
				fed[OUT_ROWS.find(to.y)] = true
				continue
			if to.x < 0 or to.y < 0 or to.x >= COLS or to.y >= ROWS or not (int(open[to.y][to.x]) & across(d)):
				leaks.append(Vector3i(q.x, q.y, d))
				continue
			if not wet.has(to):
				wet[to] = int(wet[q]) + 1
				todo.append(to)

func turn(q: Vector2i) -> void:
	if solved: return
	if q in SEIZED:
		Sfx.play(self, TritusSfx.sound("wrong"), -18.0)
		MiningState.say(self, "Seized solid. This one's staying as it is.") if not told else null
		told = true
		return
	open[q.y][q.x] = turned(open[q.y][q.x])
	spin[q.y][q.x] = 1.0
	Sfx.play(self, TritusSfx.sound("crank"), -11.0)
	flow()

func centre(q: Vector2i) -> Vector2:
	return Vector2(X0 + (q.x + 0.5) * S, Y0 + (q.y + 0.5) * S)

func _process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	visible = absf(pl.global_position.x - 20790.0) < 1500.0 and pl.global_position.y > 2900.0
	if not visible: return
	clock += delta
	var here := lab.at_room == 8
	at = Vector2i(-1, -1)
	if here and pl.can_move and not pl.is_dead and pl.is_on_floor() and not solved:
		var c := floori((pl.global_position.x - X0) / S)
		var r := roundi((pl.global_position.y - Y0) / S) - 1
		if c >= 0 and c < COLS and r >= 0 and r < ROWS and absf(pl.global_position.y - (Y0 + (r + 1) * S)) < 10.0 and int(ANSWER[r][c]) != 0: at = Vector2i(c, r)
	if at.x >= 0: prompt.global_position = centre(at) + Vector2(-56, -78)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at.x >= 0 else 0.0, delta * 8.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at.x >= 0: turn(at)
	key_was_down = down
	for r in ROWS: for c in COLS:
		spin[r][c] = move_toward(spin[r][c], 0.0, delta * 6.0)
		var q := Vector2i(c, r)
		fill[q] = move_toward(fill.get(q, 0.0), 1.0 if wet.has(q) else 0.0, delta * (3.5 if not wet.has(q) else 4.0 / (1.0 + int(wet[q]) * 0.25)))
	spray -= delta
	if spray <= 0.0 and here:
		spray = 0.12
		for k: Vector3i in leaks:
			var q := Vector2i(k.x, k.y)
			if fill.get(q, 0.0) < 0.9: continue
			var d := Vector2(side(k.z))
			Puff.burst(self, centre(q) + d * 40.0, Vector2(4, 4), 4, Color(0.6, 0.9, 1.0), 0.5, Vector2(60, 170), 24.0, 500.0, Vector2(2, 5), 0.75, d)
	hold = hold + delta if fed[0] and fed[1] and leaks.is_empty() else 0.0
	if hold > 1.4 and not solved: solve()
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()

func solve() -> void:
	solved = true
	Sfx.play(self, Sfx.alien(), -10.0)
	Sfx.play_part(self, "wave", -8.0, 0.0, 4.0, 0.5)
	MiningState.say(self, "That's it holding. Hear that? It's filling something, next door. Something big.")
	running.emit()

# ---------------------------------------------------------------- painted once
func _draw() -> void:
	var tone := 0.72
	for r: Rect2 in SHELVES: LabArt.deck(self, r, tone)
	for x: float in [X0 - 2.0, X0 + S * COLS - 4.0]: LabArt.box(self, Rect2(x, 3144, 6, 176), LabArt.shade_of(SeaLab.SHADE, tone))
	# the pump: a drum on feet
	LabArt.box(self, Rect2(20262, FLOOR - 8.0, 150, 8), SeaLab.EDGE)
	for q: Array in [[86.0, 18.0], [78.0, 30.0], [64.0, 42.0], [44.0, 50.0]]: LabArt.box(self, Rect2(20336.0 - q[0] * 0.75, 3264.0 - q[1], q[0] * 1.5, q[1] * 2.0), SeaLab.EDGE)
	for q: Array in [[82.0, 16.0], [74.0, 28.0], [60.0, 40.0], [40.0, 47.0]]: LabArt.box(self, Rect2(20336.0 - q[0] * 0.75, 3264.0 - q[1], q[0] * 1.5, q[1] * 2.0), LabArt.shade_of(SeaLab.HULL, tone * (0.8 + 0.004 * q[0])))
	LabArt.worn(self, Rect2(20292, 3226, 88, 74))
	pipe(Vector2(20392, 3276), Vector2(X0 + 2.0, 3276), tone)
	# to the press over the door, and down to the dock
	pipe(Vector2(X0 + S * COLS, 3100), Vector2(21388, 3100), tone)
	pipe(Vector2(X0 + S * COLS, 3276), Vector2(21130, 3276), tone)
	pipe(Vector2(21120, 3276), Vector2(21120, FLOOR), tone)
	for r in ROWS: for c in COLS:                          # each joint's plate
		var o := Vector2(X0 + c * S, Y0 + r * S)
		LabArt.box(self, Rect2(o + Vector2(2, 2), Vector2(S - 4.0, S - 12.0)), LabArt.shade_of(SeaLab.DARK, 1.0))
		LabArt.box(self, Rect2(o + Vector2(4, 4), Vector2(S - 8.0, S - 16.0)), LabArt.shade_of(SeaLab.SHADE, 0.42))
		if int(ANSWER[r][c]) == 0: LabArt.growth(self, o.x + 6.0, o.x + S - 6.0, o.y + S - 12.0, 0.7)

func pipe(a: Vector2, b: Vector2, tone: float) -> void:
	var r := Rect2(a.min(b), (b - a).abs())
	if a.y == b.y:
		LabArt.box(self, r.grow_individual(0, 12, 0, 12), SeaLab.EDGE)
		LabArt.box(self, r.grow_individual(0, 10, 0, 10), LabArt.shade_of(SeaLab.HULL, tone))
		LabArt.box(self, Rect2(r.position.x, a.y - 10.0, r.size.x, 4), LabArt.shade_of(SeaLab.PALE, tone))
		LabArt.box(self, Rect2(r.position.x, a.y + 4.0, r.size.x, 6), LabArt.shade_of(SeaLab.SHADE, tone))
	else:
		LabArt.box(self, r.grow_individual(12, 0, 12, 0), SeaLab.EDGE)
		LabArt.box(self, r.grow_individual(10, 0, 10, 0), LabArt.shade_of(SeaLab.HULL, tone))
		LabArt.box(self, Rect2(a.x - 10.0, r.position.y, 4, r.size.y), LabArt.shade_of(SeaLab.PALE, tone))

# ---------------------------------------------------------------- the joints and what runs in them
func draw_glow() -> void:
	var blue := Color(0.3, 0.85, 0.95)
	var run := 6.0 * clock
	for r in ROWS: for c in COLS:
		var q := Vector2i(c, r)
		var m: int = open[r][c]
		if m == 0: continue
		var o := centre(q) + Vector2(0, -4)
		var f: float = fill.get(q, 0.0)
		var stuck := q in SEIZED
		var body := Color(0.3, 0.24, 0.22) if stuck else Color(0.34, 0.43, 0.48)
		var lit := at == q
		if lit: glow.draw_rect(Rect2(o - Vector2(41, 37), Vector2(82, 74)), Color(SeaLab.GLOW, 0.5), false, 2.0)
		glow.draw_set_transform(o, -float(spin[r][c]) * PI / 2.0)
		for d: int in [N, E, SO, W]:
			if not (m & d): continue
			var v := Vector2(side(d))
			var p := v.orthogonal().abs()
			var from := (v * 40.0).min(Vector2.ZERO)
			var long := v.abs() * 40.0
			glow.draw_rect(Rect2(from - p * 14.0, long + p * 28.0), Color(0.05, 0.07, 0.1))
			glow.draw_rect(Rect2(from - p * 12.0, long + p * 24.0), body)
			glow.draw_rect(Rect2(from - p * 12.0, long + p * 4.0), body.lightened(0.28))
			glow.draw_rect(Rect2(from + p * 6.0, long + p * 6.0), body.darkened(0.35))
			glow.draw_rect(Rect2(from - p * 4.0, long + p * 8.0), Color(0.04, 0.08, 0.11).lerp(blue, f * 0.85))
			if f > 0.5: for k in 2:
				var u := fposmod(run + k * 20.0, 40.0)
				glow.draw_rect(Rect2((v * u).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(0.85, 1.0, 1.0, 0.7))
			glow.draw_rect(Rect2((v * 36.0 - p * 16.0).min(v * 42.0 - p * 16.0), v.abs() * 6.0 + p * 32.0), body.darkened(0.2))
		glow.draw_rect(Rect2(-16, -16, 32, 32), Color(0.05, 0.07, 0.1))
		glow.draw_rect(Rect2(-14, -14, 28, 28), body.lightened(0.1))
		glow.draw_rect(Rect2(-8, -8, 16, 16), Color(0.04, 0.08, 0.11).lerp(blue, f))
		if not stuck: for k in 4: glow.draw_rect(Rect2((Vector2.from_angle(TAU * k / 4.0 + PI / 4.0) * 16.0).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(0.8, 0.55, 0.28))
		glow.draw_set_transform(Vector2.ZERO)
	# the pump's wheel, and its pipe
	var c := Vector2(20336, 3264)
	for k in 6: for j in 4: glow.draw_rect(Rect2((c + Vector2.from_angle(TAU * k / 6.0 + clock * (2.4 if solved else 1.1)) * (8.0 + j * 6.0)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(0.4, 0.62, 0.64))
	glow.draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), blue)
	glow.draw_texture_rect(SeaLab.HALO, Rect2(c - Vector2(90, 90), Vector2(180, 180)), false, Color(blue, 0.2))
	glow.draw_rect(Rect2(20392, 3272, 48, 8), Color(blue, 0.8))
	# the two ends
	for i in 2:
		var a := 0.9 if fed[i] else 0.0
		if i == 0: glow.draw_rect(Rect2(X0 + S * COLS, 3096, 21388.0 - X0 - S * COLS, 8), Color(blue, a))
		else:
			glow.draw_rect(Rect2(X0 + S * COLS, 3272, 68, 8), Color(blue, a))
			glow.draw_rect(Rect2(21116, 3272, 8, 48), Color(blue, a))
		var p: Vector2 = [Vector2(21300, 3100), Vector2(21120, 3240)][i]
		glow.draw_rect(Rect2(p - Vector2(10, 10), Vector2(20, 20)), Color(0.05, 0.07, 0.1))
		glow.draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), SeaLab.GLOW if fed[i] else Color(0.45, 0.2, 0.12))
		if fed[i]: glow.draw_texture_rect(SeaLab.HALO, Rect2(p - Vector2(40, 40), Vector2(80, 80)), false, Color(SeaLab.GLOW, 0.4))
