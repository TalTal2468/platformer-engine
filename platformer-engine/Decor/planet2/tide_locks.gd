class_name TideLocks extends Node2D
## The locks, in the secret place under the drop: four pools like stairs behind glass, a gate between each two, and an
## egg to be floated from the lowest to the highest. Water comes in at the top (F at its wheel) and runs down through
## every gate that is open; pools joined by an open gate come level, and when they are level and deep enough the egg
## goes through. The cistern holds only so much, so each gate has to be shut behind it.
## Heights are in pools' steps: pool i's floor is at i.

signal carried

const FLOOR := 5330.0
const RIGHT := 9720.0              # pool 0 is the one on the right
const WIDE := 230.0
const UNIT := 40.0
const FOOT := 5290.0               # height 0
const TOP := 5112.0
const START := [0.5, 1.0, 2.0, 3.0]
const SUPPLY := 4.6
const AFLOAT := 0.3                # how deep a pool must be to float the egg
const HANDLES := [[9490.0, "gate0"], [9260.0, "gate1"], [9030.0, "gate2"], [8915.0, "feed"], [9640.0, "back"]]

var level: Array[float] = [0.5, 1.0, 2.0, 3.0]
var gates := [false, false, false]
var lift := [0.0, 0.0, 0.0]        # the gates, eased
var feeding := false
var left := SUPPLY
var egg := 0                       # the pool it is in
var egg_x := 0.0                   # where it is drawn: 0 .. 3
var egg_y := 0.5
var done := false
var gone := 0.0                    # it has been carried down (0..1)
var emptying := false
var clock := 0.0
var step := 0.0
var spin := 0.0
var key_was_down := true
var ocean: Ocean
var prompt: WallSign
var glow: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	prompt = MiningState.prompt(self, "F - LET THE WATER IN", NodePath(""), LabArt.GLOW)
	prompt.material = m

static func pool_x(i: float) -> float:          # the middle of pool i
	return RIGHT - (i + 0.5) * WIDE

func _physics_process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null or absf(ocean.player.global_position.y - 5200.0) > 700.0: return
	if emptying:
		for i in 4: level[i] = move_toward(level[i], START[i], delta * 1.6)
		left = move_toward(left, SUPPLY, delta * 2.4)
		egg_x = move_toward(egg_x, 0.0, delta * 2.0)
		egg = 0
		if left >= SUPPLY and egg_x <= 0.0 and level.max() <= 3.0: emptying = false
	else:
		if feeding and left > 0.0:
			var q := minf(0.55 * delta, left)
			left -= q
			level[3] += q
		for n in 3:                                       # (a few small steps, so that it stays quiet)
			for i in 3: if gates[i]:
				var sill := float(i + 1)
				var high: float = maxf(level[i + 1], sill)
				var low: float = maxf(level[i], sill)
				var q := (high - low) * minf(delta * 2.2, 0.4)
				q = clampf(q, -maxf(level[i] - sill, 0.0), maxf(level[i + 1] - sill, 0.0))
				level[i + 1] -= q
				level[i] += q
		if egg < 3 and gates[egg] and absf(egg_x - egg) < 0.05 and absf(level[egg] - level[egg + 1]) < 0.06 and level[egg + 1] - (egg + 1) > AFLOAT:
			egg += 1
			Sfx.play_part(self, "wave", -20.0, 0.0, 1.0, 1.4)
			if egg == 3: finish()
		egg_x = move_toward(egg_x, float(egg), delta * 0.8)
	var i := clampi(roundi(egg_x), 0, 3)
	egg_y = lerpf(egg_y, maxf(level[i], i + 0.12), 1.0 - exp(-6.0 * delta))

func finish() -> void:
	done = true
	feeding = false
	Sfx.play(self, Sfx.alien(), -8.0)
	var t := create_tween()
	t.tween_interval(1.8)
	t.tween_property(self, "gone", 1.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		carried.emit()
		MiningState.say(self, "It's gone down to wherever it's meant to be. I should follow it."))

func words(what: String) -> String:
	match what:
		"feed": return "F - SHUT THE WATER OFF" if feeding else "F - LET THE WATER IN"
		"back": return "F - DRAIN IT AND START AGAIN"
	return "F - SHUT THE GATE" if gates[int(what.right(1))] else "F - OPEN THE GATE"

func use(what: String) -> void:
	Sfx.play(self, TritusSfx.sound("crank"), -10.0)
	if what == "feed": feeding = not feeding
	elif what == "back":
		feeding = false
		gates = [false, false, false]
		emptying = true
	else: gates[int(what.right(1))] = not gates[int(what.right(1))]

func _process(delta: float) -> void:
	if ocean == null or ocean.player == null: return
	var pl := ocean.player
	visible = pl.global_position.y > 4900.0 and pl.global_position.y < 5500.0 and pl.global_position.x > 7600.0 and pl.global_position.x < 11000.0
	if not visible: return
	clock += delta
	if feeding and left > 0.0: spin += delta * 3.0
	for i in 3: lift[i] = move_toward(lift[i], 1.0 if gates[i] else 0.0, delta * 2.2)
	var at := ""
	if not done and not emptying and pl.can_move and not pl.is_dead and pl.is_on_floor() and absf(pl.global_position.y - FLOOR) < 8.0:
		for h: Array in HANDLES: if absf(pl.global_position.x - h[0]) < 36.0:
			at = h[1]
			if prompt.text != words(at): prompt.text = words(at)
			prompt.global_position = Vector2(h[0] - 100.0, FLOOR - 260.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at != "" else 0.0, delta * 8.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at != "": use(at)
	key_was_down = down
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()

func _draw() -> void:                    # the pools' stone: a stair of floors, the handles in front
	var stone := Color8(96, 118, 126)
	draw_rect(Rect2(RIGHT - 4.0 * WIDE - 14.0, TOP - 14.0, 4.0 * WIDE + 28.0, FLOOR - TOP + 14.0), Color8(26, 28, 38))
	draw_rect(Rect2(RIGHT - 4.0 * WIDE - 10.0, TOP - 10.0, 4.0 * WIDE + 20.0, FLOOR - TOP + 10.0), stone)
	draw_rect(Rect2(RIGHT - 4.0 * WIDE - 10.0, TOP - 10.0, 4.0 * WIDE + 20.0, 2), stone.lightened(0.3))
	draw_rect(Rect2(RIGHT - 4.0 * WIDE, TOP, 4.0 * WIDE, FOOT - TOP), Color8(14, 30, 42))
	for k in 17: draw_rect(Rect2(RIGHT - 4.0 * WIDE + 10.0 + k * 54.0, TOP + 6.0, 44, FOOT - TOP - 12.0), Color8(18, 38, 52))
	for i in 4:
		var x := RIGHT - (i + 1) * WIDE
		var y := FOOT - i * UNIT
		draw_rect(Rect2(x, y, WIDE, FOOT - y + 6.0), stone.darkened(0.15))
		draw_rect(Rect2(x, y, WIDE, 2), stone.lightened(0.35))
		for k in 5: draw_rect(Rect2(x + 14.0 + k * 46.0 + (i % 2) * 12.0, y + 8.0, 2, maxf(FOOT - y - 4.0, 2.0)), stone.darkened(0.4))
		LabArt.worn(self, Rect2(x + 4.0, FOOT + 8.0, WIDE - 8.0, FLOOR - FOOT - 8.0), 0.5)
	LabArt.growth(self, RIGHT - 4.0 * WIDE, RIGHT, FLOOR, 0.35)
	draw_rect(Rect2(RIGHT - 4.0 * WIDE - 2.0, TOP - 44.0, 256, 30), Color8(26, 28, 38))             # the cistern, over the highest pool
	draw_rect(Rect2(RIGHT - 4.0 * WIDE, TOP - 42.0, 252, 26), Color8(60, 80, 92))
	draw_rect(Rect2(RIGHT - 4.0 * WIDE + 4.0, TOP - 38.0, 244, 18), Color8(14, 24, 34))
	for h: Array in HANDLES:
		draw_rect(Rect2(h[0] - 12.0, FLOOR - 6.0, 24, 6), Color8(26, 28, 38))
		draw_rect(Rect2(h[0] - 5.0, FLOOR - 36.0, 10, 30), Color8(26, 28, 38))
		draw_rect(Rect2(h[0] - 3.0, FLOOR - 36.0, 6, 30), stone.lightened(0.15))

func draw_glow() -> void:
	var blue := Color(0.16, 0.56, 0.66, 0.5)
	for i in 4:
		var x := RIGHT - (i + 1) * WIDE
		var y := snappedf(FOOT - level[i] * UNIT, 2.0)
		var low := FOOT - i * UNIT
		if low - y < 2.0: continue
		glow.draw_rect(Rect2(x, y, WIDE, low - y), blue)
		var sx := 0.0
		while sx < WIDE:
			glow.draw_rect(Rect2(x + sx, y + roundf(sin(sx * 0.06 + clock * 3.0 + i)) * 2.0 * float(low - y > 6.0), minf(8.0, WIDE - sx), 2), Color(0.7, 0.96, 0.98, 0.9))
			sx += 8.0
	for k in 26:                                            # which way it has to go: up the stair, to the far pool
		var u := fposmod(k / 26.0 + clock * 0.03, 1.0)
		var x := lerpf(pool_x(0.0) - 40.0, pool_x(3.0) + 50.0, u)
		var y := TOP + 26.0 + sin(u * PI * 7.0) * 3.0
		if done: break
		for q: Array in [[0, -4], [-4, 0], [0, 4]]: glow.draw_rect(Rect2(Vector2(x + q[0], y + q[1]).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(1.0, 0.85, 0.5, 0.5 * sin(u * PI) * (0.6 + 0.4 * sin(clock * 3.0 + u * 30.0))))
	if egg < 3 and gone <= 0.0:                             # where it belongs: its outline, waiting
		var o := Vector2(pool_x(3.0), FOOT - 3.0 * UNIT - 26.0)
		for k in 20: glow.draw_rect(Rect2((o + Vector2.from_angle(TAU * k / 20.0) * Vector2(18, 23)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(1.0, 0.85, 0.5, 0.45 + 0.35 * sin(clock * 2.0)))
	for i in 3:                                             # from each wheel, a line up to its own gate, and its number on both
		var x := RIGHT - (i + 1) * WIDE
		var sill := FOOT - (i + 1) * UNIT
		var c := Color(0.4, 1.0, 0.86) if gates[i] else Color(1.0, 0.7, 0.34)
		var y := FLOOR - 62.0
		while y > sill + 4.0:
			glow.draw_rect(Rect2(x - 1.0, y, 2, 4), Color(c, 0.45 + 0.5 * float(fposmod(y * 0.02 + clock * 0.8, 1.0) < 0.25)))
			y -= 8.0
		for k in i + 1: for yy: float in [FLOOR - 24.0, TOP - 9.0]: glow.draw_rect(Rect2(x - i * 5.0 - 3.0 + k * 10.0, yy, 6, 6), c)
		var even := absf(level[i] - level[i + 1]) < 0.06 and level[i + 1] - (i + 1) > AFLOAT      # level on both sides, and deep enough: it can go through
		if gates[i] and even: for k in 12: glow.draw_rect(Rect2(x - 46.0 + k * 8.0, snappedf(FOOT - level[i] * UNIT, 2.0) - 6.0, 4, 2), Color(0.6, 1.0, 0.7))
	for i in 3:                                             # the gates; and the water coming over a sill
		var x := RIGHT - (i + 1) * WIDE
		var up := roundf(lift[i] * 62.0 / 2.0) * 2.0
		var sill := FOOT - (i + 1) * UNIT
		glow.draw_rect(Rect2(x - 6.0, TOP, 12, maxf(sill - TOP - up * 1.9, 4.0)), Color8(38, 32, 30))
		glow.draw_rect(Rect2(x - 4.0, TOP, 8, maxf(sill - TOP - up * 1.9 - 2.0, 2.0)), Color8(214, 160, 84) if not gates[i] else Color8(80, 200, 176))
		glow.draw_rect(Rect2(x - 4.0, TOP, 2, maxf(sill - TOP - up * 1.9 - 2.0, 2.0)), Color8(255, 220, 150) if not gates[i] else Color8(170, 255, 232))
		if gates[i] and level[i + 1] - (i + 1) > 0.02 and level[i] < i + 0.98:
			var fall := FOOT - level[i] * UNIT - sill
			for k in 5: glow.draw_rect(Rect2(x + 2.0 + k * 3.0, sill + fposmod(clock * 160.0 + k * 13.0, maxf(fall, 2.0)), 2, 8), Color(0.7, 0.95, 1.0, 0.8))
			glow.draw_rect(Rect2(x + 1.0, sill, 8, fall), Color(0.4, 0.8, 0.88, 0.45))
	if feeding and left > 0.0:
		var x := pool_x(3.0) - 40.0
		glow.draw_rect(Rect2(x, TOP, 10, FOOT - level[3] * UNIT - TOP), Color(0.5, 0.88, 0.95, 0.6))
		for k in 4: glow.draw_rect(Rect2(x + 2.0 * k, TOP + fposmod(clock * 190.0 + k * 21.0, FOOT - level[3] * UNIT - TOP), 2, 10), Color(0.9, 1.0, 1.0, 0.8))
	# what the cistern still holds
	var n := 23
	for q: Vector2 in [Vector2(0, -8), Vector2(-2, -4), Vector2(2, -4), Vector2(-4, 0), Vector2(0, 0), Vector2(4, 0), Vector2(-2, 4), Vector2(2, 4)]: glow.draw_rect(Rect2(Vector2(RIGHT - 4.0 * WIDE + 268.0, TOP - 30.0) + q, Vector2(4, 4)), Color(0.5, 0.9, 1.0))      # a drop: this is the water
	if feeding and left > 0.0: glow.draw_rect(Rect2(pool_x(3.0) - 42.0, TOP - 16.0, 14, 18), Color(0.4, 0.9, 1.0))
	for k in n: glow.draw_rect(Rect2(RIGHT - 4.0 * WIDE + 8.0 + k * 10.0, TOP - 34.0, 8, 10), Color(0.4, 0.9, 1.0, 0.9) if left / SUPPLY * n > k + 0.02 else Color(0.14, 0.22, 0.28))
	for h: Array in HANDLES:
		var c := Vector2(h[0], FLOOR - 44.0)
		var on: bool = feeding if h[1] == "feed" else (gates[int((h[1] as String).right(1))] if h[1] != "back" else false)
		var turn: float = spin if h[1] == "feed" else (lift[int((h[1] as String).right(1))] * PI if h[1] != "back" else 0.0)
		var col := Color(0.4, 1.0, 0.86) if on else Color(0.72, 0.56, 0.32)
		for k in 8: glow.draw_rect(Rect2((c + Vector2.from_angle(TAU * k / 8.0 + turn) * 11.0).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), col)
		if h[1] == "feed": glow.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), Color(0.4, 0.85, 1.0))
	if gone < 1.0: egg_at(glow, Vector2(lerpf(pool_x(egg_x), pool_x(3.0) - 80.0, gone), FOOT - egg_y * UNIT + sin(clock * 1.6) * 2.0 + gone * 40.0), 1.0 - gone * 0.7, clock)

## The egg: a clouded shell with something small curled up and glowing in it.
static func egg_at(on: Node2D, p: Vector2, a: float, time: float) -> void:
	p = p.snapped(Vector2(2, 2))
	on.draw_texture_rect(LabArt.HALO, Rect2(p - Vector2(70, 70), Vector2(140, 140)), false, Color(0.5, 1.0, 0.85, 0.4 * a))
	for y in range(-10, 11):
		var w := roundf(8.0 * sqrt(1.0 - pow(y / 10.8, 2.0)) * (1.0 + 0.08 * signf(y))) * 2.0
		on.draw_rect(Rect2(p.x - w, p.y + y * 2.0, w * 2.0, 2), Color(0.3, 0.55, 0.56, 0.75 * a))
		on.draw_rect(Rect2(p.x - w, p.y + y * 2.0, 2, 2), Color(0.8, 1.0, 0.95, a))
		on.draw_rect(Rect2(p.x + w - 2.0, p.y + y * 2.0, 2, 2), Color(0.5, 0.8, 0.78, a))
	for k in 13:
		var q := Vector2.from_angle(k * 0.42 + time * 0.5) * (9.0 - k * 0.4)
		on.draw_rect(Rect2((p + q * Vector2(1, 1.3)).snapped(Vector2(2, 2)), Vector2(4, 4) if k > 9 else Vector2(2, 2)), Color(0.75, 1.0, 0.9, a * (0.6 + 0.4 * sin(time * 2.0 - k * 0.5))))
