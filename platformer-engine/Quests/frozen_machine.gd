class_name FrozenMachine extends QuestThing
## FROZEN GEARS: ASTRA-4's old heating works on the peaks, one block of ice. The firebox still burns, and with a load of
## coal its steam hose melts the ice off one part. But the water runs down the gutters and freezes the next part, some gutters
## tip over each time, and what runs into the fire goes up as steam and freezes the big gear. With every part free it runs,
## and it is a warm place from then on (PeakRegion.shelters).

const PARTS := ["BIG GEAR", "CRANK", "FAN", "PISTON", "PUMP"]
const FIRE := 5
const DRAIN := 6
const RUNS_TO := [[2, 1], [3, FIRE], [4], [FIRE], [DRAIN]]          # the next in turn, for the tipping gutters
const ICE := [1, 2, 1, 1, 1]
const COAL := 8
const ANSWER := [1, 1, 3, 0, 2, 4]
const AT := [Vector2(450, 118), Vector2(196, 208), Vector2(704, 208), Vector2(196, 372), Vector2(704, 372), Vector2(450, 420), Vector2(846, 466)]
const TIP := {0: Vector2(450, 212), 1: Vector2(300, 292)}
const VIEW := Vector2(920, 520)
const STEAM := [Vector2(496, 392), Vector2(566, 340), Vector2(566, 70), Vector2(506, 84)]
enum {OFF, PICKS, FLOWS, LOST, WORKS}
@export var region: NodePath
## What it warms, from its foot.
@export var warms := Rect2(-140, -170, 280, 290)
var phase := OFF
var ice := []
var side := []
var coal := COAL
var pick := 0
var t := 0.0
var way := []                 # the water's path
var goal := 0
var steamed := false
var grow := [0.0, 0.0, 0.0, 0.0, 0.0]
var film_t := -1.0
var warm := 0.0
var added := false
var layer: CanvasLayer
var view: Control
var title := "FROZEN GEARS"
var hint: String:
	get: return "Look where the water of each part will run before you melt it. Water on ice does no harm."

func _ready() -> void:
	super()
	z_index = -1
	reset()

func gone() -> bool: return Quests.has(quest, name)
func reset() -> void:
	ice = ICE.duplicate()
	side = [0, 0]
	coal = COAL

func plan(from: int) -> int:
	return RUNS_TO[from][side[from]] if from < 2 else RUNS_TO[from][0]

## What to melt next so that it still works out (by trying), or -1.
func best() -> int:
	var queue := [[ice.duplicate(), side.duplicate(), -1]]
	var seen := {}
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		if s[0].max() == 0: return s[2]
		if seen.has([s[0], s[1]]): continue
		seen[[s[0], s[1]]] = true
		for p in 5:
			if s[0][p] == 0: continue
			var a: Array = s[0].duplicate()
			var b: Array = s[1].duplicate()
			a[p] -= 1
			var to: int = RUNS_TO[p][b[p]] if p < 2 else RUNS_TO[p][0]
			if p < 2: b[p] = 1 - b[p]
			if to == FIRE: to = 0
			if to < 5: a[to] = maxi(a[to], 1)
			queue.append([a, b, p if s[2] < 0 else s[2]])
	return -1

func advice() -> String: return "MELT THE " + PARTS[best()] if best() >= 0 else "LET IT RUN"

func home() -> PeakRegion: return get_node_or_null(region) as PeakRegion

# ---------------------------------------------------------------- the film, on the way up to it
func film() -> void:
	Quests.flag("gears_film")
	film_t = 0.0
	if home(): home().calm = true
	var up := global_position + Vector2(-20, -96)
	var zoom := player.camera.zoom.x
	SmallFilm.play(self, [[up + Vector2(-160, -10), zoom * 1.15, 2.6], [up + Vector2(-60, 0), zoom * 1.7, 2.6], [up + Vector2(10, -20), zoom * 2.0, 2.4], [up, zoom * 1.6, 2.2]],
		[[1.7, func() -> void: MiningState.say(self, "Wait. There's something in the ice. Something big.")], [5.0, func() -> void: Sfx.play_part(self, "activate", -16.0, 0.0, 0.7, 0.6)],
		[6.4, func() -> void: for i in 2: Sfx.play(self, Sfx.knock(), -10.0 - i * 6.0)], [7.2, func() -> void: MiningState.say(self, "It still turns! And then the water froze it again. It isn't broken. It's only cold.")]], func() -> void:
			film_t = -1.0
			if home(): home().calm = false)

func use() -> void:
	reset()
	hold(true)
	if home(): home().calm = true
	phase = PICKS
	pick = 0
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.size = VIEW
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	layer.add_child(view)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	phase = OFF
	if home(): home().calm = false

func leave() -> void:
	var done := phase == WORKS
	dropped()
	hold(false)
	if done: Quests.collect(quest, name)

func melt() -> void:
	if ice[pick] == 0:
		Sfx.play(self, ShipSfx.blip(240.0), -22.0)
		return
	coal -= 1
	ice[pick] -= 1
	goal = plan(pick)
	steamed = false
	way = path(pick, goal)
	phase = FLOWS
	t = 0.0
	Sfx.play_part(self, "rocket_rumble", -22.0, 1.0, 0.8, 1.8)

func path(from: int, to: int) -> Array:
	match [from, to]:
		[0, 2]: return [AT[0] + Vector2(0, 62), TIP[0], Vector2(610, 176), AT[2] + Vector2(-46, -30)]
		[0, 1]: return [AT[0] + Vector2(0, 62), TIP[0], Vector2(300, 176), AT[1] + Vector2(46, -30)]
		[1, 3]: return [AT[1] + Vector2(34, 44), TIP[1], Vector2(262, 326), AT[3] + Vector2(28, -40)]
		[1, 5]: return [AT[1] + Vector2(34, 44), TIP[1], Vector2(366, 350), AT[5] + Vector2(-58, -30)]
		[2, 4]: return [AT[2] + Vector2(0, 52), AT[4] + Vector2(0, -52)]
		[3, 5]: return [AT[3] + Vector2(50, 28), Vector2(320, 444), AT[5] + Vector2(-62, 20)]
	return [AT[4] + Vector2(50, 26), Vector2(806, 426), AT[6] + Vector2(-6, -14)]

func live(delta: float) -> void:
	if film_t >= 0.0: film_t += delta
	if gone():
		warm = move_toward(warm, 1.0, delta * 0.5)
		if not added and home():
			added = true
			home().shelters.append(Rect2(global_position + warms.position, warms.size))
	elif wanted() and not busy and film_t < 0.0 and not Quests.flags.has("gears_film") and player.can_move and player.is_on_floor() and absf(player.global_position.x - global_position.x) < 380.0: film()
	if not busy or view == null: return
	t += delta
	for i in 5: grow[i] = move_toward(grow[i], float(ice[i]), delta * 3.0)
	view.position = ((get_viewport_rect().size - VIEW) / 2.0 + Vector2(0, -14)).round()
	view.queue_redraw()
	if phase == FLOWS and t > 0.95:
		t = 0.0
		if pick < 2 and not steamed: side[pick] = 1 - side[pick]            # (the gutter tips once the water is through)
		if goal == FIRE and not steamed:
			steamed = true
			goal = 0
			way = STEAM
			Sfx.play_part(self, "rocket_rumble", -26.0, 1.0, 0.6, 2.4)
			return
		if goal < 5:
			if ice[goal] == 0: Sfx.play(self, Sfx.knock(), -12.0)
			ice[goal] = maxi(ice[goal], 1)
		if ice.max() == 0:
			phase = WORKS
			Sfx.play_part(self, "start_chime", -14.0)
		elif coal == 0: phase = LOST
		else: phase = PICKS

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	var code: Key = event.physical_keycode
	if event.is_action_pressed("ui_cancel") or (phase == WORKS and event.is_action_pressed("interact")):
		if phase != FLOWS: leave()
		return
	if code == KEY_T and phase in [PICKS, LOST] or phase == LOST and code == KEY_F:
		reset()
		phase = PICKS
		return
	if phase != PICKS: return
	var w := QuestConsole.way(code)
	if w != Vector2i.ZERO:                                # the part that lies that way
		var least := INF
		var next := pick
		for i in 5:
			var d: Vector2 = AT[i] - AT[pick]
			var along := d.dot(Vector2(w))
			if along <= 10.0: continue
			var far := along + absf(d.dot(Vector2(w.y, w.x))) * 0.8
			if far < least:
				least = far
				next = i
		pick = next
		Sfx.play(self, ShipSfx.blip(520.0), -26.0)
	elif code in [KEY_F, KEY_SPACE, KEY_ENTER]: melt()

# ---------------------------------------------------------------- what both pictures are made of
const INK := Color8(18, 22, 36)
const STEEL := Color8(112, 124, 144)
const RUST := Color8(176, 100, 66)
const BRASS := Color8(214, 160, 78)
static func rect(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(x, y, w, h), col)

static func gear(c: CanvasItem, at: Vector2, r: float, teeth: int, turned: float, col: Color, k := 4.0) -> void:
	for i in teeth:
		var d := Vector2.from_angle(turned + i * TAU / teeth)
		for q in 2: c.draw_rect(Rect2((at + d * (r + q * k)).snapped(Vector2(2, 2)) - Vector2.ONE * k * 1.6, Vector2.ONE * k * 3.2), INK)
	for i in teeth:
		var d := Vector2.from_angle(turned + i * TAU / teeth)
		for q in 2: c.draw_rect(Rect2((at + d * (r + q * k)).snapped(Vector2(2, 2)) - Vector2.ONE * k, Vector2.ONE * k * 2.0), col.lightened(0.12))
	Pix.disc(c, at, r + 2.0, INK, k); Pix.disc(c, at, r, col, k); Pix.disc(c, at, r * 0.74, col.darkened(0.28), k)
	for i in 5:
		var d := Vector2.from_angle(turned + i * TAU / 5.0)
		for q in int(r * 0.7 / k): c.draw_rect(Rect2((at + d * (q * k + 4.0)).snapped(Vector2(2, 2)) - Vector2.ONE * k * 0.9, Vector2.ONE * k * 1.8), col.lightened(0.05))
	Pix.disc(c, at, r * 0.24, INK, k * 0.5); Pix.disc(c, at, r * 0.17, BRASS, k * 0.5)

static func frost(c: CanvasItem, r: Rect2, thick: float, seed_: float) -> void:
	if thick <= 0.02: return
	var a := clampf(0.5 * thick, 0.0, 0.5) + 0.16 * clampf(thick - 1.0, 0.0, 1.0)
	var n := int(r.size.x / 10.0)
	for i in n:
		var up := 4.0 + floorf(SideRoom.dice(i, seed_) * 4.0) * 4.0
		var low := 6.0 + floorf(SideRoom.dice(i, seed_ + 2.0) * 6.0) * 5.0 * thick
		var x := r.position.x + i * 10.0
		c.draw_rect(Rect2(x, r.position.y - up, 10, r.size.y + up + low), Color(0.62, 0.84, 1.0, a))
		c.draw_rect(Rect2(x, r.position.y - up, 10, 4), Color(0.95, 0.99, 1.0, minf(a * 2.0, 0.95)))
		c.draw_rect(Rect2(x + 3, r.end.y + low - 4, 4, 4), Color(0.95, 0.99, 1.0, a))
		if SideRoom.dice(i, seed_ + 4.0) > 0.45: for k in 4: c.draw_rect(Rect2(x + 2 + k * 2, r.position.y + SideRoom.dice(i, seed_ + 5.0) * r.size.y * 0.7 + k * 5, 2, 6), Color(1, 1, 1, a * 0.9))

# ---------------------------------------------------------------- on the mountain
func _draw() -> void:
	var on := warm
	var turned := clock * 0.9 * on
	if film_t > 5.0: turned = minf((film_t - 5.0) * 0.55, 0.42) + (0.03 * sin(film_t * 60.0) if film_t > 5.8 and film_t < 6.4 else 0.0)
	var cold := 1.0 - on
	if film_t > 5.0: cold = 0.45 if film_t < 6.4 else clampf(0.45 + (film_t - 6.4) * 1.5, 0.0, 1.0)
	for q: Array in [[-104, 0, 108], [-60, 0, 84], [44, 0, 36], [88, 0, 14]]:                       # legs, down to the slope
		rect(self, q[0], -10, 14, 10 + q[2], INK); rect(self, q[0] + 2, -10, 10, 8 + q[2], STEEL.darkened(0.3)); rect(self, q[0] + 2, -10, 3, 8 + q[2], STEEL)
	for k in 14: rect(self, -98 + k * 4, 4 + k * 5, 6, 6, STEEL.darkened(0.45))
	rect(self, -116, -14, 232, 14, INK); rect(self, -114, -12, 228, 10, RUST.darkened(0.2)); rect(self, -114, -12, 228, 3, RUST.lightened(0.2)); for k in 11: rect(self, -106 + k * 21, -6, 4, 3, INK)
	rect(self, 58, -196, 26, 184, INK); rect(self, 60, -194, 22, 182, STEEL.darkened(0.15)); rect(self, 60, -194, 6, 182, STEEL.lightened(0.2)); rect(self, 54, -200, 34, 8, INK); rect(self, 56, -198, 30, 4, RUST)      # the chimney
	rect(self, -108, -120, 170, 108, INK); rect(self, -106, -118, 166, 104, STEEL.darkened(0.2)); rect(self, -106, -118, 166, 4, STEEL.lightened(0.25)); rect(self, -106, -118, 5, 104, STEEL.lightened(0.1))
	for x: int in [-104, -52, 0, 54]: for y: int in [-112, -66, -22]: rect(self, x, y, 3, 3, INK)
	rect(self, -106, -72, 166, 3, STEEL.darkened(0.45))
	rect(self, -100, -110, 56, 22, Color8(214, 214, 202)); rect(self, -100, -92, 56, 4, Color8(70, 104, 178)); draw_string(PixelUI.font(), Vector2(-94, -96), "ASTRA-4", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color8(44, 52, 74)); for k in 5: rect(self, -98 + k * 11, -108 + k % 3 * 4, 5, 3, Color8(170, 120, 92))
	rect(self, -98, -56, 60, 42, INK); rect(self, -95, -53, 54, 36, Color8(66, 28, 30))                 # the firebox
	for k in 9: var h := 6.0 + absf(sin(clock * 5.0 + k * 1.9)) * (12.0 + 12.0 * on); rect(self, -93 + k * 6, -17 - h, 6, h, Color8(244, 128, 54)); rect(self, -92 + k * 6, -17 - h * 0.5, 4, h * 0.5, Color8(255, 220, 120))
	for k in 5: rect(self, -92 + k * 11, -53, 4, 36, INK)
	gear(self, Vector2(16, -92), 36.0, 12, turned, BRASS.darkened(0.12), 4.0)
	gear(self, Vector2(-26, -40), 18.0, 8, -turned * 2.0 + 0.2, STEEL.lightened(0.1), 2.0)
	gear(self, Vector2(40, -38), 14.0, 8, turned * 2.6, RUST, 2.0)
	for k in 14:                                          # a roof of plates against the wind
		rect(self, -132 + k * 19, -146 - (k % 2) * 2, 20, 10, INK); rect(self, -131 + k * 19, -145 - (k % 2) * 2, 18, 7, RUST.darkened(0.1 * (k % 3))); rect(self, -131 + k * 19, -150 - (k % 2) * 2, 18, 5, Color8(222, 232, 250))
	rect(self, -128, -138, 6, 128, INK); rect(self, 104, -138, 6, 128, INK)
	if on > 0.0:                                          # it runs: light, warmth and smoke
		for k in 5: Pix.disc(self, Vector2(-68, -36), 40.0 + k * 30.0, Color(1.0, 0.62, 0.28, 0.075 * on * (0.9 + 0.1 * sin(clock * 6.0))), 6.0)
		for k in 7:
			var u := fposmod(clock * 0.22 + k / 7.0, 1.0)
			rect(self, snappedf(66.0 + u * u * 90.0 + sin(k + clock) * 5.0, 2.0), snappedf(-204.0 - u * 120.0, 2.0), 12 + u * 22, 12 + u * 18, Color(0.86, 0.88, 0.94, 0.4 * (1.0 - u) * on))
		for x: int in [-116, 100]: rect(self, x, -134, 8, 10, Color(1.0, 0.82, 0.48, on)); rect(self, x - 6, -140, 20, 24, Color(1.0, 0.7, 0.35, 0.16 * on))
	if cold > 0.0:
		frost(self, Rect2(-110, -122, 60, 60), cold * 1.2, 1.0); frost(self, Rect2(-44, -134, 108, 92), cold * 1.7, 5.0); frost(self, Rect2(-50, -58, 130, 46), cold * 1.5, 9.0); frost(self, Rect2(-116, -12, 232, 8), cold * 1.4, 13.0); frost(self, Rect2(56, -190, 30, 60), cold, 17.0)
	if film_t >= 0.0:
		var hide := clampf(1.0 - (film_t - 1.4) / 1.6, 0.0, 1.0)      # the storm in front of it
		if hide > 0.0: for k in 60:
			var y := -230.0 + k * 5.4
			var x := fposmod(k * 67.0 + film_t * (420.0 + k % 5 * 60.0), 620.0) - 340.0
			rect(self, x, y, 200 + k % 4 * 50, 7, Color(0.8, 0.87, 0.97, 0.34 * hide))
		if film_t > 2.6 and film_t < 7.0:                             # the lamp goes over it
			var u := clampf((film_t - 2.6) / 2.2, 0.0, 1.0)
			var spot := Vector2(-130, -110).lerp(Vector2(20, -92), smoothstep(0.0, 1.0, u)) + Vector2(0, sin(u * TAU) * 24.0)
			for k in 4: Pix.disc(self, spot, 26.0 + k * 9.0, Color(1.0, 0.96, 0.78, 0.13), 4.0)

# ---------------------------------------------------------------- the works, seen close
func pipe(points: Array, on: bool, tint: Color) -> void:
	for pass_ in 3:
		for i in points.size() - 1:
			var a: Vector2 = points[i]
			var b: Vector2 = points[i + 1]
			var n := maxi(int(a.distance_to(b) / 4.0), 1)
			var w: float = [18.0, 12.0, 4.0][pass_]
			for k in n + 1: view.draw_rect(Rect2(a.lerp(b, k / float(n)).snapped(Vector2(2, 2)) - Vector2(w, w) / 2.0, Vector2(w, w)), [INK, Color8(92, 104, 126) if on else Color8(58, 66, 84), tint if on else Color8(40, 46, 62)][pass_])
	if not on: return
	var all := 0.0
	for i in points.size() - 1: all += (points[i] as Vector2).distance_to(points[i + 1])
	for k in 4:                                           # little arrows run along it
		var p := along(points, fposmod(clock * 0.45 + k / 4.0, 1.0))
		var d := (along(points, minf(fposmod(clock * 0.45 + k / 4.0, 1.0) + 0.03, 1.0)) - p).normalized()
		if d == Vector2.ZERO: continue
		for q in 3: for s: float in [-1.0, 1.0]: view.draw_rect(Rect2((p - d * q * 3.0 + d.orthogonal() * s * q * 3.0).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), tint.lightened(0.4))

static func along(points: Array, u: float) -> Vector2:
	var all := 0.0
	for i in points.size() - 1: all += (points[i] as Vector2).distance_to(points[i + 1])
	var left := u * all
	for i in points.size() - 1:
		var d := (points[i] as Vector2).distance_to(points[i + 1])
		if left <= d: return (points[i] as Vector2).lerp(points[i + 1], left / maxf(d, 0.01))
		left -= d
	return points[-1]

func draw_part(i: int) -> void:
	var c: Vector2 = AT[i]
	var run := clock * (1.0 if ice[i] == 0 else 0.0)
	match i:
		0: gear(view, c, 50.0, 14, run * 0.8, BRASS, 4.0)
		1:
			rect(view, c.x - 52, c.y - 40, 104, 80, INK); rect(view, c.x - 49, c.y - 37, 98, 74, STEEL.darkened(0.3)); rect(view, c.x - 49, c.y - 37, 98, 4, STEEL)
			var d := Vector2.from_angle(run * 2.0 + 0.6)
			gear(view, c + Vector2(-8, 4), 22.0, 10, run * 2.0, STEEL.lightened(0.15), 4.0)
			for k in 10: view.draw_rect(Rect2((c + Vector2(-8, 4) + d * k * 4.0).snapped(Vector2(2, 2)) - Vector2(4, 4), Vector2(8, 8)), RUST)
			view.draw_rect(Rect2((c + Vector2(-8, 4) + d * 40.0).snapped(Vector2(2, 2)) - Vector2(8, 8), Vector2(16, 16)), INK); view.draw_rect(Rect2((c + Vector2(-8, 4) + d * 40.0).snapped(Vector2(2, 2)) - Vector2(6, 6), Vector2(12, 12)), BRASS)
		2:
			rect(view, c.x - 50, c.y - 50, 100, 100, INK); rect(view, c.x - 47, c.y - 47, 94, 94, STEEL.darkened(0.3)); Pix.disc(view, c, 42.0, INK, 4.0); Pix.disc(view, c, 38.0, Color8(34, 42, 62), 4.0)
			for k in 4:
				var d := Vector2.from_angle(run * 5.0 + k * PI / 2.0 + 0.3)
				for q in 8: view.draw_rect(Rect2((c + d * (q * 4.4 + 4.0) + d.orthogonal() * q * 0.9).snapped(Vector2(2, 2)) - Vector2(3.0 + q * 0.7, 3.0 + q * 0.7), Vector2(6.0 + q * 1.4, 6.0 + q * 1.4)), STEEL.lightened(0.25 if q > 5 else 0.05))
			Pix.disc(view, c, 8.0, BRASS, 2.0); for x: float in [-42, 38]: for y: float in [-42, 38]: rect(view, c.x + x, c.y + y, 4, 4, INK)
		3:
			var up := roundf(sin(run * 4.0) * 9.0) * 2.0
			rect(view, c.x - 30, c.y - 6, 60, 50, INK); rect(view, c.x - 27, c.y - 3, 54, 44, STEEL.darkened(0.15)); rect(view, c.x - 27, c.y - 3, 8, 44, STEEL.lightened(0.2)); for k in 3: rect(view, c.x - 27, c.y + 6 + k * 12, 54, 3, STEEL.darkened(0.45))
			rect(view, c.x - 7, c.y - 34 + up, 14, 44 - up, INK); rect(view, c.x - 5, c.y - 34 + up, 10, 42 - up, Color8(200, 208, 218)); rect(view, c.x - 30, c.y - 46 + up, 60, 18, INK); rect(view, c.x - 28, c.y - 44 + up, 56, 14, RUST); rect(view, c.x - 28, c.y - 44 + up, 56, 4, RUST.lightened(0.3))
		4:
			Pix.disc(view, c + Vector2(-8, 4), 38.0, INK, 4.0); Pix.disc(view, c + Vector2(-8, 4), 34.0, Color8(74, 128, 150), 4.0); Pix.disc(view, c + Vector2(-8, 4), 24.0, Color8(34, 42, 62), 4.0); rect(view, c.x + 16, c.y + 10, 36, 24, INK); rect(view, c.x + 16, c.y + 13, 34, 18, Color8(74, 128, 150)); rect(view, c.x - 20, c.y - 50, 26, 22, INK); rect(view, c.x - 17, c.y - 50, 20, 22, Color8(74, 128, 150))
			for k in 6: view.draw_rect(Rect2((c + Vector2(-8, 4) + Vector2.from_angle(run * 3.0 + k * TAU / 6.0) * 15.0).snapped(Vector2(2, 2)) - Vector2(4, 4), Vector2(8, 8)), Color8(150, 214, 226))
			Pix.disc(view, c + Vector2(-8, 4), 6.0, BRASS, 2.0)

func draw_view() -> void:
	var v := view
	rect(v, -2000, -2000, 4000, 4000, Color(0.03, 0.05, 0.1, 0.6))
	rect(v, 0, 0, VIEW.x, VIEW.y, INK); rect(v, 4, 4, VIEW.x - 8, VIEW.y - 8, Color8(48, 56, 78)); rect(v, 4, 4, VIEW.x - 8, 4, Color8(130, 144, 172))
	for y in 5: for x in 6:                               # the plates of its back wall
		var tone := Color8(44, 52, 72).lightened(0.05 * SideRoom.dice(x, y))
		rect(v, 12 + x * 150, 12 + y * 100, 146, 96, tone); rect(v, 12 + x * 150, 12 + y * 100, 146, 2, tone.lightened(0.14)); for q: Vector2 in [Vector2(6, 6), Vector2(136, 6), Vector2(6, 86), Vector2(136, 86)]: rect(v, 12 + x * 150 + q.x, 12 + y * 100 + q.y, 4, 4, tone.darkened(0.4))
	for k in 14: rect(v, 40 + SideRoom.dice(k, 2.0) * 820.0, 30 + SideRoom.dice(k, 3.0) * 440.0, 24 + k % 4 * 14, 5, Color8(120, 74, 62, 90))
	for k in 5: Pix.disc(v, AT[5], 70.0 + k * 40.0, Color(1.0, 0.55, 0.24, 0.05 * (0.9 + 0.1 * sin(clock * 7.0))), 8.0)
	var blue := Color8(96, 190, 236)
	for from in 5:
		var outs: Array = RUNS_TO[from]
		for to: int in outs: if outs.size() == 1 or to != plan(from): pipe(path(from, to), outs.size() == 1, blue)
		if outs.size() > 1: pipe(path(from, plan(from)), true, blue)
	pipe(STEAM, true, Color8(255, 190, 150))
	for key: int in TIP:                                  # the gutters that tip
		var c: Vector2 = TIP[key]
		var to_right := (path(key, plan(key))[2] as Vector2).x > c.x
		for k in 13: var x := (k - 6) * 5.0; var y := x * 0.34 * (1.0 if to_right else -1.0); rect(v, c.x + x - 4, snappedf(c.y + y - 5, 2.0), 8, 12, INK); rect(v, c.x + x - 3, snappedf(c.y + y - 3, 2.0), 6, 7, BRASS if absi(k - 6) < 5 else BRASS.lightened(0.3))
		Pix.disc(v, c + Vector2(0, 8), 7.0, INK, 2.0); Pix.disc(v, c + Vector2(0, 8), 5.0, RUST, 2.0)
	var f: Vector2 = AT[5]                                # the firebox
	rect(v, f.x - 66, f.y - 46, 132, 92, INK); rect(v, f.x - 62, f.y - 42, 124, 84, RUST.darkened(0.35)); rect(v, f.x - 62, f.y - 42, 124, 4, RUST); rect(v, f.x - 46, f.y - 26, 92, 58, INK); rect(v, f.x - 42, f.y - 22, 84, 50, Color8(70, 26, 30))
	for k in 14: var h := 10.0 + absf(sin(clock * 5.0 + k * 1.7) + 0.4 * sin(clock * 11.0 + k)) * 24.0; rect(v, f.x - 42 + k * 6, f.y + 28 - h, 6, h, Color8(240, 116, 50)); rect(v, f.x - 42 + k * 6, f.y + 28 - h * 0.55, 6, h * 0.55, Color8(255, 208, 104))
	for k in 6: rect(v, f.x - 38 + k * 15, f.y - 22, 4, 50, INK)
	var o: Vector2 = AT[6]                                # the drain, out into the snow
	rect(v, o.x - 34, o.y - 16, 72, 34, INK); rect(v, o.x - 30, o.y - 12, 64, 26, Color8(26, 32, 48)); for k in 5: rect(v, o.x - 26 + k * 13, o.y - 12, 5, 26, STEEL)
	for i in 5:
		draw_part(i)
		var r: Rect2 = [Rect2(AT[0] - Vector2(60, 60), Vector2(120, 116)), Rect2(AT[1] - Vector2(56, 44), Vector2(110, 84)), Rect2(AT[2] - Vector2(54, 54), Vector2(110, 104)), Rect2(AT[3] - Vector2(40, 58), Vector2(80, 100)), Rect2(AT[4] - Vector2(50, 54), Vector2(106, 96))][i]
		frost(v, r, grow[i], i * 6.0 + 1.0)
		var label: String = PARTS[i] + ("  X2" if ice[i] > 1 else "")
		var w := TalkBox.wide_of(label, 10)
		var at := Vector2(roundf(AT[i].x - w / 2.0), r.position.y - 10.0 if i else 40.0)
		rect(v, at.x - 6, at.y - 11, w + 12, 15, INK); v.draw_string(PixelUI.font(), at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color8(190, 226, 255) if ice[i] > 0 else Color8(255, 214, 130))
		if i == pick and phase == PICKS:
			for k in 4:
				var d := Vector2.from_angle(k * PI / 2.0 + PI / 4.0).round()
				var p := r.get_center() + d * (r.size / 2.0 + Vector2(8, 8))
				rect(v, p.x - (18.0 if d.x > 0.0 else 0.0), p.y - 2, 18, 4, PixelUI.GOLD); rect(v, p.x - 2, p.y - (18.0 if d.y > 0.0 else 0.0), 4, 18, PixelUI.GOLD)
	if phase == FLOWS:
		var hot := way == STEAM
		if not steamed and t < 0.5: for k in 12: var a := k * 2.4; rect(v, AT[pick].x + cos(a) * (20.0 + t * 90.0), AT[pick].y + sin(a) * (20.0 + t * 90.0) - t * 40.0, 12, 12, Color(1, 1, 1, 0.5 - t))
		for k in 9:
			var u := clampf(t / 0.9 - k * 0.035, 0.0, 1.0)
			var p := along(way, u).snapped(Vector2(2, 2))
			var s := 12.0 - k
			rect(v, p.x - s / 2.0, p.y - s / 2.0, s, s, Color(1.0, 0.95, 0.92, 0.75) if hot else Color(0.7, 0.93, 1.0, 0.95))
	for k in COAL:                                        # the coal that is left
		var p := Vector2(28 + k * 24, VIEW.y - 34)
		rect(v, p.x, p.y, 18, 14, INK); rect(v, p.x + 2, p.y + 2, 14, 10, Color8(70, 74, 96) if k < coal else Color8(36, 40, 56)); if k < coal: rect(v, p.x + 4, p.y + 2, 6, 3, Color8(150, 156, 180)); rect(v, p.x + 10, p.y + 7, 4, 3, Color8(240, 130, 60))
	v.draw_string(PixelUI.font(), Vector2(28, VIEW.y - 40), "COAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT)
	var said := "WASD  CHOOSE A PART      F  MELT ITS ICE      T  START AGAIN      ESC  LEAVE"
	var tone := PixelUI.TEXT
	if phase == LOST:
		said = "THE COAL IS GONE, AND THE STORM FREEZES IT ALL AGAIN      F  ONCE MORE"
		tone = PixelUI.BAD
	if phase == WORKS:
		said = "IT RUNS!      F  GO ON"
		tone = PixelUI.GOOD
	var w := TalkBox.wide_of(said, 20)
	rect(v, roundf((VIEW.x - w) / 2.0) - 12, VIEW.y + 8, w + 24, 30, PixelUI.BG)
	v.draw_string(PixelUI.font(), Vector2(roundf((VIEW.x - w) / 2.0), VIEW.y + 30), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tone)
