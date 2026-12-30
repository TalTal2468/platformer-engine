class_name StillPond extends GrovePuzzle
## THE STILL POND. ASTRA-4's raft lies in the middle, and its mast has to push up the plate that lets the grate go. Stones hang over the
## water. One ripple only rocks the raft; enough of them on the same beat lift it. So the cadet works out when each stone has to
## fall: every stake is one beat for a small ripple, big stones' ripples run two, and the rock on the right throws them back.
## Three rounds, and nothing in it is about being quick. The node stands on the near shore, level with the grass.
const STEP := 105.0                       # from stake to stake
const FIRST := 440.0                      # where stake 0 stands
const RAFT := 11
const WALL := 16
const WATER := 30.0
const BEAT := 0.5
const SLOTS := 9
const BUMP := 24.0                        # how high one ripple is
const BENCH := Vector2(200, 0)
const LINE := -330.0                      # the cable over the water
## need: how many at once. stones: [stake, big, which row of the plan lets it go]. way: an answer, for Ojos.
const ROUNDS := [
	{"need": 2, "stones": [[6, false, 0], [13, false, 1]], "way": [0, 3]},
	{"need": 3, "stones": [[1, true, 0], [4, false, 1], [9, false, 2]], "way": [2, 0, 5]},
	{"need": 4, "stones": [[3, false, 0], [13, false, 0], [1, true, 1], [7, false, 2]], "way": [0, 3, 4]}]
enum {AWAY, PLAN, RUNS, LIFTS}
var stage := 0
var phase := AWAY
var plan: Array[int] = [0, 0, 0]
var row := 0
var t := 0.0                              # beats since the first could fall
var came := {}                            # beat -> how many reached the raft (kept until the next run)
var roll: Array[float] = []               # where the stones hang (stakes, they roll to their places)
var up: Array[float] = []                 # 0 on the cable .. 1 in the water
var lift := 0.0
var plate := 0.0                          # how far the grate's rope is wound: a third for each round
var move_was := Vector2.ZERO
var help: Node2D
var water: Node2D
var fresh := true

func set_up() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	help = Node2D.new()
	help.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	help.draw.connect(draw_help)
	layer.add_child(help)
	water = Node2D.new()
	water.z_index = 4                      # (in front of the cadet: they wade in it)
	water.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	water.draw.connect(draw_water)
	add_child(water)
	for i in 4:
		roll.append(0.0)
		up.append(0.0)
	stage = clampi(int(GameState.grove.get("pond", 0)), 0, 2)
	plate = stage / 3.0
	hang()

func restore() -> void:
	stage = 2
	plate = 1.0

func now() -> Dictionary: return ROUNDS[stage]
func stones() -> Array: return now().stones
func rows() -> int: return stones().reduce(func(a: int, s: Array) -> int: return maxi(a, s[2] + 1), 0)
func hang() -> void: for i in 4: roll[i] = float(stones()[i][0]) if i < stones().size() else -9.0
func at_stake(k: float) -> float: return FIRST + k * STEP

## When the ripples of a stone dropped on beat `d` reach the raft: straight, and off the rock.
static func beats(stone: Array, d: int) -> Array:
	var fast := 2.0 if stone[1] else 1.0
	return [d + absf(RAFT - stone[0]) / fast, d + (WALL * 2.0 - RAFT - stone[0]) / fast]

## How many reach the raft on each beat of a plan.
static func meets(round_: Dictionary, p: Array) -> Dictionary:
	var out := {}
	for s: Array in round_.stones: for b: float in beats(s, p[s[2]]): out[b] = out.get(b, 0) + 1
	return out

## The beat on which enough of them meet, or -1.
static func meeting(round_: Dictionary, p: Array) -> float:
	var all := meets(round_, p)
	var keys := all.keys()
	keys.sort()
	for b: float in keys: if all[b] >= round_.need: return b
	return -1.0

func at_bench() -> bool: return player.is_on_floor() and player.global_position.distance_to(to_global(BENCH)) < 84.0

func work(delta: float) -> void:
	var want := 0.0
	if phase == RUNS or phase == LIFTS: want = surface(at_stake(RAFT))
	lift = lerpf(lift, want, minf(delta * 16.0, 1.0))
	plate = move_toward(plate, 1.0 if solved else stage / 3.0, delta * 0.5)
	for i in stones().size():
		roll[i] = move_toward(roll[i], float(stones()[i][0]), delta * 5.0)
		if phase == RUNS or phase == LIFTS:
			var due: int = plan[stones()[i][2]]
			var was := up[i]
			up[i] = clampf((t - due + 0.7) / 0.7, 0.0, 1.0)           # (it touches the water on its beat)
			if up[i] >= 1.0 and was < 1.0: splash(i)
		else: up[i] = move_toward(up[i], 0.0, delta * 1.6)
	if solved and phase == AWAY: return
	match phase:
		AWAY: if not solved and at_bench() and ask("PLAN THE STONES", to_global(BENCH) + Vector2(0, -130)): start()
		PLAN: planning()
		RUNS: running(delta)
		LIFTS: lifting(delta)
	if phase != AWAY:
		player.camera.zoom = player.camera.zoom.lerp(Vector2.ONE * player.base_zoom, minf(delta * 6.0, 1.0))
		if player.is_dead: stop()

func splash(i: int) -> void:
	var big: bool = stones()[i][1]
	Sfx.play_part(self, "water_splash", -15.0 if big else -20.0, 0.0, 0.7, 0.8 if big else 1.25)
	Puff.burst(self, Vector2(at_stake(stones()[i][0]), WATER), Vector2(16, 4), 18 if big else 10, Color8(206, 240, 244), 0.6, Vector2(80, 260 if big else 180), 50.0, 600.0, Vector2(2, 6), 0.9)

# ---------------------------------------------------------------- the plan
func start() -> void:
	phase = PLAN
	player.can_move = false
	player.velocity = Vector2.ZERO
	Letterbox.set_on(self, true)
	view_to(true)

func stop() -> void:
	phase = AWAY
	player.can_move = true
	Letterbox.set_on(self, false)
	view_to(false)
	Progress.touch()

func view_to(on: bool) -> void:
	if near_zoom == 0.0: near_zoom = player.base_zoom
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var want := get_viewport_rect().size.x / 2130.0
	tw.tween_property(player, "base_zoom", want if on else near_zoom, 0.9)
	tw.tween_property(player.camera, "offset", Vector2(1060.0 - BENCH.x, 330.0) if on else Vector2.ZERO, 0.9)
	if not on: tw.chain().tween_callback(func() -> void: near_zoom = 0.0)

func planning() -> void:
	var m := Vector2(AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT), AstraBeacon.pressed(KEY_S, KEY_DOWN) - AstraBeacon.pressed(KEY_W, KEY_UP))
	if m != Vector2.ZERO and m != move_was:
		row = posmod(row + int(m.y), rows())
		plan[row] = clampi(plan[row] + int(m.x), 0, SLOTS - 1)
		Sfx.play(self, ShipSfx.blip(420.0 + 30.0 * plan[row]), -26.0)
	move_was = m
	if Input.is_action_pressed("interact") and not down_before:
		phase = RUNS
		t = -0.7
		came.clear()

func running(delta: float) -> void:
	var was := t
	t += delta / BEAT
	var all := meets(now(), plan)
	for b: float in all:
		if b <= was or b > t: continue
		came[b] = all[b]
		Sfx.play(self, ShipSfx.blip(300.0 + 120.0 * all[b]), -20.0)
		if all[b] >= now().need:
			phase = LIFTS
			t = b
			Sfx.play_part(self, "dock_clamp", -10.0, 0.0, 0.6, 0.9)
			return
	var last := 0.0
	for b: float in all: last = maxf(last, b)
	if t > minf(last, 18.0) + 1.0 or t > 1.0 and Input.is_action_pressed("interact") and not down_before:
		phase = PLAN
		failed()

## Enough of them met: the mast is up against the plate, and the rope runs a third.
func lifting(delta: float) -> void:
	t += delta / BEAT
	if t < meeting(now(), plan) + 4.0: return
	plan = [0, 0, 0]
	row = 0
	came.clear()
	if stage == 2:
		stop()
		finish()
		return
	stage += 1
	GameState.grove["pond"] = stage
	GroveKit.chime(self, -14.0, 1.0 + 0.15 * stage)
	for i in 4: if i < stones().size() and roll[i] < 0.0: roll[i] = -2.0
	phase = PLAN
	MiningState.say(self, ["Two at once, and it lifts. That's how it works. Now it wants three, and one of the stones is a big one.", "The last one takes four. And two of the stones hang on the same rope."][stage - 1], true)

func _unhandled_input(event: InputEvent) -> void:
	if phase == PLAN and (event.is_action_pressed("ui_cancel") or event is InputEventKey and event.pressed and event.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		stop()

# ---------------------------------------------------------------- the water
## How far the water stands up at x: every ripple is a bump that runs along.
func surface(x: float) -> float:
	var y := 0.0
	for b: Array in bumps(): y += b[1] * maxf(0.0, 1.0 - pow((x - b[0]) / 46.0, 2.0))
	return y

## [where, how high], in both directions, and back off the rock.
func bumps() -> Array:
	var out := []
	if phase != RUNS and phase != LIFTS: return out
	for s: Array in stones():
		var age: float = t - plan[s[2]]
		if age <= 0.0: continue
		var far := age * (2.0 if s[1] else 1.0)
		if s[0] - far > -2.0: out.append([at_stake(s[0] - far), BUMP])
		var r: float = s[0] + far
		if r > WALL: r = WALL * 2.0 - r
		if r > -2.0: out.append([at_stake(r), BUMP])
	return out

const DEEP := Color8(38, 104, 124, 214)
const MIDDLE := Color8(58, 140, 154, 190)
const LIGHT := Color8(150, 220, 222, 235)
func draw_water() -> void:
	var c := water
	var x0 := 170.0
	var x1 := at_stake(WALL) + 4.0
	var all := bumps()
	var n := int((x1 - x0) / 4.0)
	var tall := PackedFloat32Array()
	tall.resize(n)
	for b: Array in all:
		for k in range(maxi(int((b[0] - 46.0 - x0) / 4.0), 0), mini(int((b[0] + 46.0 - x0) / 4.0) + 1, n)):
			tall[k] += b[1] * maxf(0.0, 1.0 - pow((x0 + k * 4.0 - b[0]) / 46.0, 2.0))
	var px := player.global_position.x - global_position.x if player else -999.0
	var wading := player != null and player.global_position.y - global_position.y > WATER + 6.0 and absf(player.velocity.x) > 40.0
	for k in n:
		var x := x0 + k * 4.0
		var foot := bed(x)
		var y := WATER - tall[k] - (1.0 + sin(x * 0.02 + clock * 1.3)) * 1.0
		if wading and absf(x - px) < 60.0: y -= 5.0 * absf(sin((x - px) * 0.12 - clock * 9.0)) * (1.0 - absf(x - px) / 60.0)
		y = snappedf(y, 2.0)
		if y >= foot: continue
		c.draw_rect(Rect2(x, y, 4, minf(26.0 + tall[k], foot - y)), MIDDLE)
		if foot - y > 26.0 + tall[k]: c.draw_rect(Rect2(x, y + 26.0 + tall[k], 4, foot - y - 26.0 - tall[k]), DEEP)
		c.draw_rect(Rect2(x, y, 4, 4), Color(1, 1, 1, 0.95) if tall[k] > BUMP * 0.7 else LIGHT)
		if tall[k] < 2.0 and int(x / 4.0 + floorf(clock * 1.5) * 7.0) % 41 < 5: c.draw_rect(Rect2(x, y + 12, 4, 2), Color(LIGHT, 0.55))
		if int(x / 4.0) % 67 < 9 and foot - y > 40.0: c.draw_rect(Rect2(x, y + 30 + int(x) % 3 * 6, 4, 2), Color(LIGHT, 0.22))

## The ground under the water (as mk_hills lays it).
static func bed(x: float) -> float:
	const B := [[160, 0], [240, 30], [370, 58], [520, 76], [2080, 76], [2130, 70]]
	for i in B.size() - 1: if x <= B[i + 1][0]: return lerpf(B[i][1], B[i + 1][1], clampf((x - B[i][0]) / (B[i + 1][0] - B[i][0]), 0.0, 1.0))
	return 100.0

# ---------------------------------------------------------------- what ASTRA-4 built
const POSTS: PackedVector2Array = [Vector2(330, LINE), Vector2(2200, LINE)]
func _draw() -> void:
	for k in WALL:                                                       # stakes, every fifth painted
		var x := at_stake(k)
		var five := k % 5 == 0
		draw_rect(Rect2(x - 5, WATER - (46 if five else 30), 10, 116), HillsKit.INK)
		draw_rect(Rect2(x - 3, WATER - (44 if five else 28), 6, 112), HillsKit.WOOD)
		draw_rect(Rect2(x - 3, WATER - (44 if five else 28), 6, 12 if five else 6), HillsKit.AMBER if five else Color8(232, 226, 210))
	for i in 2: HillsKit.post(self, POSTS[i], -LINE + (40.0 if i == 0 else 0.0))
	HillsKit.cable(self, POSTS, 18.0)
	draw_raft()
	var tied := {}
	for i in stones().size():
		var s: Array = stones()[i]
		var x := roundf(at_stake(roll[i]) / 2.0) * 2.0
		if x < POSTS[0].x: x = POSTS[0].x + 20.0
		var top := HillsKit.cable_y(POSTS, 18.0, x)
		var rest := top + 96.0
		var y := lerpf(rest, WATER + 26.0, up[i] * up[i])
		if tied.has(s[2]): GroveKit.cord(self, Vector2(tied[s[2]], top + 30.0), Vector2(x, top + 30.0), 26.0, HillsKit.AMBER, 6.0)
		tied[s[2]] = x
		var yy := top
		while yy < minf(y, rest) - 14.0:
			draw_rect(Rect2(x - 3, yy, 6, 8), HillsKit.INK)
			draw_rect(Rect2(x - 1, yy, 2, 8), Color8(206, 190, 150))
			yy += 8.0
		draw_rect(Rect2(x - 14, top - 12, 28, 18), HillsKit.INK)
		draw_rect(Rect2(x - 12, top - 10, 24, 14), HillsKit.STEEL.darkened(0.2))
		stone(self, Vector2(x, y), s[1], 1.0 - clampf((y - WATER) / 34.0, 0.0, 1.0) * 0.6)
		if phase == PLAN and s[2] == row: marks(self, Vector2(x, rest), 34.0 if s[1] else 26.0)
	bench()

static func stone(on: CanvasItem, at: Vector2, big: bool, a := 1.0) -> void:
	var k := 1.5 if big else 1.0
	at = at.snapped(Vector2(2, 2))
	for q: Array in [[-18, -10, 36, 22, HillsKit.INK], [-14, -16, 28, 32, HillsKit.INK], [-16, -8, 32, 18, Color8(140, 128, 116)], [-12, -14, 24, 28, Color8(140, 128, 116)], [-12, -14, 18, 10, Color8(196, 184, 166)], [-16, -8, 14, 8, Color8(196, 184, 166)], [2, 6, 12, 6, Color8(110, 98, 90)]]:
		on.draw_rect(Rect2(at + Vector2(q[0], q[1]) * k, Vector2(q[2], q[3]) * k), Color(q[4], a))
	on.draw_rect(Rect2(at + Vector2(-16, -2) * k, Vector2(32, 5) * k), Color(HillsKit.AMBER if big else Color8(206, 190, 150), a))

func marks(on: CanvasItem, at: Vector2, s: float) -> void:
	s += 3.0 * roundf(sin(clock * 6.0))
	for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]:
		var q := at + Vector2(sx, sy) * s
		on.draw_rect(Rect2(q - Vector2(maxf(sx, 0.0) * 16.0, 3), Vector2(16, 6)), PixelUI.GOLD)
		on.draw_rect(Rect2(q - Vector2(3, maxf(sy, 0.0) * 16.0), Vector2(6, 16)), PixelUI.GOLD)

func draw_raft() -> void:
	var at := Vector2(at_stake(RAFT), roundf((WATER - lift + sin(clock * 1.3)) / 2.0) * 2.0)
	var need: int = now().need
	# the plate over its mast: as many ripples up as this round wants
	var high := WATER - 150.0 - need * BUMP + 8.0
	if solved: high -= 40.0
	var pushed := maxf(0.0, high - (at.y - 150.0) + 8.0)
	var py := high - pushed
	draw_rect(Rect2(at.x - 3, LINE + 10, 6, py - LINE - 10), HillsKit.INK)
	draw_rect(Rect2(at.x - 1, LINE + 10, 2, py - LINE - 10), Color8(206, 190, 150))
	draw_rect(Rect2(at.x - 36, py - 12, 72, 14), HillsKit.INK)
	draw_rect(Rect2(at.x - 34, py - 10, 68, 10), HillsKit.AMBER)
	draw_rect(Rect2(at.x - 34, py - 10, 68, 3), HillsKit.AMBER.lightened(0.35))
	for k in need:                                                       # a rung for each ripple it takes
		var y := high + 8.0 + k * BUMP
		draw_rect(Rect2(at.x - 26, y + 6, 52, 2), Color(1, 1, 1, 0.35 if lift < (need - k) * BUMP - 8.0 else 0.95))
	for q: Array in [[-4, -150, 8, 150, HillsKit.INK], [-2, -148, 4, 146, HillsKit.WOOD.lightened(0.1)], [-10, -152, 20, 10, HillsKit.INK], [-8, -150, 16, 6, HillsKit.STEEL]]: draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), q[4])
	draw_colored_polygon(PackedVector2Array([at + Vector2(4, -136), at + Vector2(34, -126), at + Vector2(4, -114)]), HillsKit.AMBER)
	for k in 5:
		draw_rect(Rect2(at.x - 62 + k * 25, at.y - 14, 24, 22), HillsKit.INK)
		draw_rect(Rect2(at.x - 60 + k * 25, at.y - 12, 20, 18), HillsKit.WOOD.lightened(0.06 * (k % 2)))
		draw_rect(Rect2(at.x - 60 + k * 25, at.y - 12, 20, 4), HillsKit.WOOD.lightened(0.28))
	for x: float in [-46, 38]: draw_rect(Rect2(at.x + x, at.y - 16, 8, 26), Color8(206, 190, 150))
	draw_rect(Rect2(at.x + 20, at.y - 34, 26, 20), HillsKit.INK)
	draw_rect(Rect2(at.x + 22, at.y - 32, 22, 16), HillsKit.STEEL.darkened(0.1))
	draw_rect(Rect2(at.x + 22, at.y - 26, 22, 4), HillsKit.AMBER)

## A board on two legs with a row of pegs, and the levers of the stones.
func bench() -> void:
	var b := BENCH + Vector2(0, 0)
	for q: Array in [[-44, -58, 10, 60, 0], [34, -58, 10, 60, 0], [-56, -76, 112, 34, 0], [-42, -56, 6, 58, 1], [36, -56, 6, 58, 1], [-54, -74, 108, 30, 2], [-54, -74, 108, 4, 3]]:
		draw_rect(Rect2(b + Vector2(q[0], q[1]), Vector2(q[2], q[3])), [HillsKit.INK, HillsKit.WOOD, HillsKit.WOOD.lightened(0.05), HillsKit.WOOD.lightened(0.3)][q[4]])
	for y in 2: for k in 9: draw_rect(Rect2(b + Vector2(-46 + k * 11, -64 + y * 10), Vector2(4, 4)), HillsKit.INK if (k * 5 + y * 3) % 7 != 2 else HillsKit.AMBER)
	for k in 3:
		draw_rect(Rect2(b + Vector2(-36 + k * 30, -100), Vector2(8, 26)), HillsKit.INK)
		draw_rect(Rect2(b + Vector2(-34 + k * 30, -98), Vector2(4, 24)), HillsKit.STEEL)
		draw_rect(Rect2(b + Vector2(-38 + k * 30, -106), Vector2(12, 10)), HillsKit.AMBER)

func draw_glow() -> void:
	water.queue_redraw()
	help.queue_redraw()
	if phase == AWAY: return
	var at := Vector2(at_stake(RAFT), WATER - 190.0 - now().need * BUMP)
	GroveKit.text(glow, "RAFT", at + Vector2(110, 60), PixelUI.GOLD, 40)
	for i in stones().size(): if phase == PLAN and stones()[i][1]: GroveKit.text(glow, "BIG", Vector2(at_stake(stones()[i][0]), LINE - 26), PixelUI.GOLD, 40)
	GroveKit.text(glow, "ROCK", Vector2(at_stake(WALL) + 70, -30), Color.WHITE, 40)

## The plan: a row for each rope, a box for each beat, and below what reached the raft last time.
func draw_help() -> void:
	if phase == AWAY: return
	var size := help.get_viewport_rect().size
	var low := roundf(size.y * (1.0 - Letterbox.SHARE)) - 10.0
	var n := rows()
	var h := 74.0 + n * 34.0 + 34.0
	var x := roundf(size.x / 2.0) - 400.0
	var y := low - h
	help.draw_rect(Rect2(x, y, 800, h), Color(0.05, 0.08, 0.12, 0.86))
	help.draw_rect(Rect2(x, y, 800, 2), PixelUI.BORDER)
	const BOX := 32.0
	var x0 := x + 168.0
	GroveKit.text(help, "BEAT", Vector2(x + 84, y + 22), PixelUI.TEXT_DIM, 20)
	for k in 19: GroveKit.text(help, str(k), Vector2(x0 + k * BOX + 14, y + 22), PixelUI.TEXT_DIM if k % 5 else Color.WHITE, 20)
	for r in n:
		var yy := y + 32.0 + r * 34.0
		var mine := stones().filter(func(s: Array) -> bool: return s[2] == r)
		if r == row and phase == PLAN: help.draw_rect(Rect2(x + 6, yy - 2, 788, 32), Color(PixelUI.GOLD, 0.16))
		for i in mine.size(): stone_icon(Vector2(x + 84 + (i - (mine.size() - 1) / 2.0) * 46.0, yy + 14), mine[i][1])
		if mine.size() > 1: help.draw_rect(Rect2(x + 74, yy + 12, 20, 4), HillsKit.AMBER)
		for k in SLOTS:
			var on := plan[r] == k
			help.draw_rect(Rect2(x0 + k * BOX, yy, 28, 28), Color8(74, 86, 108))
			help.draw_rect(Rect2(x0 + k * BOX + 2, yy + 2, 24, 24), Color8(26, 34, 48))
			if on:
				help.draw_rect(Rect2(x0 + k * BOX + 4, yy + 4, 20, 20), PixelUI.GOLD if r == row else HillsKit.AMBER)
				for q in 3: help.draw_rect(Rect2(x0 + k * BOX + 8 + q * 2, yy + 11 + q * 3, 12 - q * 4, 3), HillsKit.INK)
		if r == 0: GroveKit.text(help, "WHEN EACH STONE FALLS", Vector2(x0 + 14.0 * BOX, yy + 20), PixelUI.TEXT_DIM, 10)
	var ry := y + 34.0 + n * 34.0
	GroveKit.text(help, "RAFT  X%d" % now().need, Vector2(x + 84, ry + 20), PixelUI.GOLD, 20)
	for k in 19:
		help.draw_rect(Rect2(x0 + k * BOX, ry + 24, 28, 2), Color(1, 1, 1, 0.2))
		var got: int = came.get(float(k), 0)
		for q in got: help.draw_rect(Rect2(x0 + k * BOX + 4, ry + 18 - q * 6, 20, 4), PixelUI.GOOD if got >= now().need else Color8(150, 220, 222))
	if phase == RUNS or phase == LIFTS: help.draw_rect(Rect2(x0 + clampf(t, 0.0, 18.5) * BOX + 13, y + 30, 2, n * 34.0 + 30), Color.WHITE)
	GroveKit.text(help, "WS  STONE      AD  BEAT      F  LET THEM FALL      E  DONE" if phase == PLAN else "F  STOP" if phase == RUNS else "IT LIFTS!", Vector2(size.x / 2.0, low - 8), Color.WHITE if phase != LIFTS else PixelUI.GOOD, 20)

func stone_icon(at: Vector2, big: bool) -> void:
	var s := 13.0 if big else 8.0
	help.draw_rect(Rect2(at - Vector2(s, s * 0.8), Vector2(s, s * 0.8) * 2.0), HillsKit.INK)
	help.draw_rect(Rect2(at - Vector2(s - 2, s * 0.8 - 2), Vector2(s - 2, s * 0.8 - 2) * 2.0), Color8(170, 158, 144))
	help.draw_rect(Rect2(at + Vector2(-s + 2, -2), Vector2(s * 2 - 4, 3)), HillsKit.AMBER if big else Color8(206, 190, 150))

func eye() -> Dictionary:
	if phase == AWAY: return {"title": title, "goal": goal, "pieces": [[to_global(Vector2(at_stake(RAFT), -60)), "RAFT"]], "steps": [[to_global(BENCH + Vector2(0, -60)), "PLAN IT HERE"]], "done": stage, "of": 3}
	for i in stones().size():
		var r: int = stones()[i][2]
		if plan[r] != now().way[r]: return {"title": title, "goal": goal, "pieces": [], "steps": [[to_global(Vector2(at_stake(stones()[i][0]), LINE + 96)), "THIS ONE FALLS ON BEAT %d" % now().way[r]]], "done": stage, "of": 3}
	return {"title": title, "goal": goal, "pieces": [], "steps": [[to_global(Vector2(at_stake(RAFT), -60)), "LET THEM FALL"]], "done": stage, "of": 3}
