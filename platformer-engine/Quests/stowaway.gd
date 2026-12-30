class_name Stowaway extends QuestThing
## THE STOWAWAY: a lantern crab from TRITUS in each of three cities. Chasing it never works; each has something it cannot
## resist. LAMPS: it sits under the warmest light, and the lanterns hang on one cable, so a switch turns its neighbours
## over too; with all of them out, the cadet's own light is the warmest. HORN: every time the ship blows its horn it leaps to
## another box, always in the same order; be at the next one, but not too early. SHADE: it won't walk in the sun, and the parasols only
## reach to one side of their pole.

enum Kind {LAMPS, HORN, SHADE}
@export var kind := Kind.LAMPS
const SEES := 420.0
# --- LAMPS
const LAMPS := [-170.0, -85.0, 85.0, 170.0]
const WARM := [0.55, 1.0, 0.4, 0.8]
var lit: Array[bool] = [false, true, false, true]
# --- HORN
const BOXES := 5
const STEP := 88.0
const ORDER := [0, 3, 1, 4, 2]
const PAUSE := 4.6
var at_box := 0                     # where in ORDER
var horn := PAUSE
var leap := -1.0                    # 0 .. 1 in the air
var from_x := 0.0
var stood := -1                      # the box the cadet was at when the horn blew last
# --- SHADE
const PART := 96.0
var turned: Array[int] = [1, 1, 1, 1]      # each parasol: 0 shades the part on its left, 1 the one on its right
var part_now := -1                  # how far it has come; -1: still in its hole
var fright := 0.0

var still := 0.0                    # how long the cadet has stood still
var home := Vector2.ZERO
var way := 1.0
var walks := false
var hand: WallSign                  # what F would do here
var closest := -1
var f_down := true

func _ready() -> void:
	super()
	home = global_position
	z_index = 3
	hand = MiningState.prompt(self, "F - SWITCH" if kind == Kind.LAMPS else "F - TURN IT", prompt_layer, Color(1.0, 0.85, 0.4))
	if kind == Kind.HORN: global_position.x = box_x(0)

func near() -> bool: return false                         # (it has its own things to press)
func pointed() -> bool: return false
func box_x(i: int) -> float: return home.x + (ORDER[i] - 2) * STEP
func pole_x(i: int) -> float: return home.x + 60.0 + (i + 1) * PART
func shaded(k: int) -> bool: return (k < 4 and turned[k] == 0) or (k > 0 and turned[k - 1] == 1)

func live(delta: float) -> void:
	if not wanted():
		hand.modulate.a = 0.0
		return
	var off := player.global_position - home
	var by := absf(off.x) < SEES + 160.0 and absf(off.y) < 110.0
	var calm := player.velocity.length() < 8.0 and player.can_move
	still = still + delta if by and calm else 0.0
	walks = false
	match kind:
		Kind.LAMPS: lamps(delta, by)
		Kind.HORN: boxes(delta, by)
		Kind.SHADE: shade(delta, by)
	reach_for(by, delta)

## The nearest thing F works on.
func reach_for(by: bool, delta: float) -> void:
	closest = -1
	if by and kind != Kind.HORN and player.can_move and player.is_on_floor() and wanted():
		for i in 4: if absf(spot(i) - player.global_position.x) < 38.0 and (closest < 0 or absf(spot(i) - player.global_position.x) < absf(spot(closest) - player.global_position.x)): closest = i
	hand.modulate.a = move_toward(hand.modulate.a, 1.0 if closest >= 0 else 0.0, delta * 7.0)
	if closest >= 0: hand.global_position = Vector2(spot(closest) - 60.0, home.y - 150.0).round()
	var down := Input.is_action_pressed("interact")
	if down and not f_down and closest >= 0: press(closest)
	f_down = down

func spot(i: int) -> float: return home.x + LAMPS[i] if kind == Kind.LAMPS else pole_x(i)

func press(i: int) -> void:
	if kind == Kind.LAMPS:
		for k in [i - 1, i, i + 1]: if k >= 0 and k < 4: lit[k] = not lit[k]
		Sfx.play(self, ShipSfx.blip(520.0 if lit[i] else 360.0), -20.0)
	else:
		turned[i] = 1 - turned[i]
		Sfx.play_part(self, "sand", -20.0, 0.0, 0.3)

func lamps(delta: float, by: bool) -> void:
	var best := -1
	for i in 4: if lit[i] and (best < 0 or WARM[i] > WARM[best]): best = i
	if best >= 0:
		scuttle(Vector2(home.x + LAMPS[best] + 14.0, 0), 210.0, delta)
		return
	if by and still > 0.5:
		scuttle(player.global_position, 90.0, delta)
		if absf(player.global_position.x - global_position.x) < 20.0: caught()

func boxes(delta: float, by: bool) -> void:
	if leap >= 0.0:
		leap += delta * 1.7
		walks = true
		var to := box_x(at_box)
		way = signf(to - from_x)
		global_position = Vector2(lerpf(from_x, to, clampf(leap, 0.0, 1.0)), home.y - 34.0 - sin(PI * clampf(leap, 0.0, 1.0)) * 74.0)
		if leap >= 1.0:
			leap = -1.0
			global_position = Vector2(to, home.y)
			if by and still > 0.6 and absf(player.global_position.x - to) < 40.0: caught()
			else: Sfx.play_part(self, "sand", -26.0, 0.0, 0.2)
		return
	if not by: return
	horn -= delta
	if horn > 0.0: return
	horn = PAUSE
	leap = 0.0
	from_x = box_x(at_box)
	at_box = (at_box + 1) % BOXES
	var here := -1                                          # no use waiting: it sees who stood there the last time, too
	for i in BOXES: if absf(player.global_position.x - box_x(i)) < 44.0: here = i
	if here == at_box and here == stood: at_box = (at_box + 1) % BOXES
	stood = here
	Sfx.play_part(self, "ship_horn", -22.0, 0.0, 2.2, 1.0, Sfx.nature_bus())

func shade(delta: float, by: bool) -> void:
	fright = maxf(fright - delta, 0.0)
	if part_now >= 0 and not shaded(part_now):                 # the sun! back into its hole
		part_now = -1
		fright = 1.0
		Sfx.play(self, ShipSfx.blip(300.0), -22.0)
	var to := home.x if part_now < 0 else home.x + 60.0 + (part_now + 0.5) * PART
	scuttle(Vector2(to, 0), 420.0 if part_now < 0 else 90.0, delta)
	if absf(global_position.x - to) > 2.0 or fright > 0.0: return
	if part_now == 4:
		if by: caught()
	elif shaded(part_now + 1): part_now += 1

func scuttle(to: Vector2, fast: float, delta: float) -> void:
	var was := global_position.x
	global_position.x = move_toward(global_position.x, to.x, fast * delta)
	walks = absf(global_position.x - was) > 0.01
	if walks: way = signf(global_position.x - was)

func caught() -> void:
	Sfx.play(self, ShipSfx.blip(990.0), -14.0)
	Puff.burst(get_parent(), global_position + Vector2(0, -12), Vector2(12, 8), 14, Color(1.0, 0.85, 0.5), 0.8, Vector2(30, 90), 180.0, 60.0, Vector2(2, 4), 0.9)
	Quests.collect(quest, name)
	Wildlife.meet("crab")
	if Quests.ready_to_hand_in(quest): Wildlife.befriend("crab")

## Its feet's middle at `at`, k px to an art pixel.
static func crab(c: CanvasItem, at: Vector2, k: float, clock: float, way: float, tint := Color.WHITE, dark := false, moving := false) -> void:
	at = at.snapped(Vector2(k, k))
	var shell := Color8(214, 92, 84) if not dark else tint
	var edge := Color8(110, 40, 58) if not dark else tint
	var glow := Color8(255, 214, 120) if not dark else tint
	var r := func(x: float, y: float, w: float, h: float, t: Color) -> void: c.draw_rect(Rect2(at + Vector2(x if way > 0.0 else -x - w, y) * k, Vector2(w, h) * k), t)
	if not dark: c.draw_texture_rect(preload("res://Assets/Planet1/cave_halo.png"), Rect2(at + Vector2(-16, -22) * k, Vector2(32, 32) * k), false, Color(1.0, 0.78, 0.4, 0.3 + 0.08 * sin(clock * 3.0)))
	for i in 3:                                                    # legs, in turn
		var up := 1.0 if moving and int(clock * 14.0 + i) % 2 else 0.0
		r.call(-8.0 + i * 2.0, -3.0 - up, 1.0, 3.0, edge)
		r.call(7.0 - i * 2.0, -3.0 - (1.0 - up if moving else 0.0), 1.0, 3.0, edge)
	r.call(-6.0, -8.0, 12.0, 6.0, edge)
	r.call(-5.0, -9.0, 10.0, 6.0, shell)
	r.call(-4.0, -9.0, 8.0, 1.0, shell.lightened(0.35) if not dark else tint)
	r.call(-3.0, -13.0, 6.0, 4.0, edge)                            # the lantern on its back
	r.call(-2.0, -12.0, 4.0, 3.0, glow)
	r.call(-1.0, -12.0, 1.0, 1.0, Color.WHITE if not dark else tint)
	var snip := 1.0 if fmod(clock, 1.7) < 0.2 else 0.0
	r.call(6.0, -9.0, 4.0, 3.0, shell); r.call(8.0, -11.0 - snip, 3.0, 2.0, shell); r.call(9.0, -9.0, 1.0, 1.0, edge)
	r.call(-9.0, -8.0, 3.0, 3.0, shell.darkened(0.15) if not dark else tint)
	if dark: return
	for x: float in [1.0, 4.0]:
		r.call(x, -11.0, 1.0, 2.0, edge)
		r.call(x - 0.5, -12.0, 2.0, 2.0, Color(0.98, 0.98, 1.0) if fmod(clock, 3.3) > 0.14 else shell)
		if fmod(clock, 3.3) > 0.14: r.call(x + 0.5, -12.0, 1.0, 1.0, Color(0.1, 0.08, 0.16))

func box(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
func halo(at: Vector2, r: float, a: float) -> void: draw_texture_rect(preload("res://Assets/Planet1/cave_halo.png"), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.78, 0.4, a))

func _draw() -> void:
	if not wanted(): return
	var h := home - global_position                              # (everything stands still, only the crab moves)
	match kind:
		Kind.LAMPS: draw_lamps(h)
		Kind.HORN:
			draw_boxes(h)
			if leap >= 0.0: crab(self, Vector2.ZERO, 2.0, clock, way, Color.WHITE, false, true)
			return
		Kind.SHADE: draw_shade(h)
	if kind == Kind.SHADE and part_now < 0 and absf(h.x) < 4.0:       # only its eyes and its light
		halo(h + Vector2(2, -8), 34.0, 0.3)
		if fmod(clock, 3.3) > 0.16: for x: float in [-3.0, 5.0]: box(h.x + x, h.y - 12, 4, 4, Color(1.0, 0.94, 0.75))
		return
	crab(self, Vector2.ZERO, 2.0, clock, way, Color.WHITE, false, walks)
	if kind == Kind.LAMPS and not lit.any(func(l: bool) -> bool: return l) and not walks: draw_string(PixelUI.font(), Vector2(-4, -34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)

## Four paper lanterns on poles, one cable from foot to foot.
func draw_lamps(h: Vector2) -> void:
	for i in 3:
		var a: float = h.x + LAMPS[i]
		var n := int((LAMPS[i + 1] - LAMPS[i]) / 8.0)
		for k in n: box(a + k * 8.0, h.y - 4.0 + (2.0 if (k / 3) % 2 else 0.0), 8, 2, Color8(24, 18, 38))
	for i in 4:
		var x: float = h.x + LAMPS[i]
		var big: float = WARM[i]
		var r := roundf((10.0 + big * 10.0) / 2.0) * 2.0
		var c := Vector2(x + 14.0, h.y - 92.0 + r * 0.6 + roundf(sin(clock * 1.3 + i) * 1.4))
		if lit[i]:
			halo(c, 50.0 + big * 60.0, 0.5 + 0.06 * sin(clock * 5.0 + i))
			halo(Vector2(x + 14.0, h.y - 4.0), 30.0 + big * 30.0, 0.22)
		box(x - 10, h.y - 4, 20, 4, Color8(48, 34, 58)); box(x - 6, h.y - 8, 12, 4, Color8(78, 56, 84))
		box(x - 2, h.y - 108, 4, 102, Color8(92, 48, 60)); box(x - 2, h.y - 108, 2, 102, Color8(150, 78, 80))
		box(x - 2, h.y - 108, 20, 4, Color8(92, 48, 60)); box(x + 13, h.y - 104, 2, c.y - r * 0.7 - h.y + 104.0, Color8(40, 28, 48))
		box(x - 4, h.y - 44, 8, 12, Color8(50, 58, 88)); box(x - 2, h.y - 42, 4, 4, Color8(255, 210, 110) if lit[i] else Color8(96, 104, 140))
		var paper := (Color8(255, 116, 70) if lit[i] else Color8(104, 46, 62))
		for y in range(-int(r * 0.7), int(r * 0.7) + 1, 2):
			var w := roundf(r * sqrt(1.0 - pow(y / (r * 0.95), 2.0)) / 2.0) * 2.0
			box(c.x - w, c.y + y, w * 2.0, 2, paper.darkened(0.16) if (y / 2) % 3 == 0 else paper)
			if lit[i]: box(c.x - roundf(w * 0.25) * 2.0, c.y + y, roundf(w * 0.25) * 4.0, 2, Color8(255, 214, 128) if (y / 2) % 3 else Color8(255, 176, 96))
		for s: float in [-1.0, 1.0]: box(c.x - 6, c.y + s * roundf(r * 0.7) - (2.0 if s < 0.0 else 0.0), 12, 4, Color8(60, 36, 50))
		box(c.x - 1, c.y + r * 0.7 + 4, 2, 8, Color8(232, 180, 90) if lit[i] else Color8(110, 80, 76))

## Five fish boxes in a row; light comes through the slats of one.
func draw_boxes(h: Vector2) -> void:
	var shaking := leap >= 0.0 and leap < 0.7
	for b in BOXES:
		var x := h.x + (b - 2) * STEP + (roundf(sin(clock * 50.0 + b * 2.0)) * 2.0 if shaking else 0.0)
		var y := h.y
		var inside: bool = leap < 0.0 and b == ORDER[at_box]
		var tone: Color = [Color8(70, 116, 150), Color8(196, 92, 70), Color8(210, 158, 76), Color8(84, 138, 118), Color8(134, 104, 160)][b]
		box(x - 28, y - 36, 56, 36, Color8(28, 30, 52))
		for k in 3:
			box(x - 26, y - 34 + k * 11, 52, 8, tone if k != 1 else tone.darkened(0.1))
			box(x - 26, y - 34 + k * 11, 52, 2, tone.lightened(0.3))
			box(x - 26, y - 26 + k * 11, 52, 3, Color(1.0, 0.82, 0.46, 0.75 + 0.2 * sin(clock * 4.0)) if inside else Color8(24, 26, 46))
		for s: float in [-26.0, 20.0]: box(x + s, y - 34, 6, 32, tone.darkened(0.3)); box(x + s + 2, y - 30, 2, 2, Color8(220, 226, 240)); box(x + s + 2, y - 8, 2, 2, Color8(220, 226, 240))
		box(x - 28, y - 38, 20, 3, Color8(240, 246, 255)); box(x + 4, y - 38, 22, 3, Color8(240, 246, 255)); box(x - 22, y - 40, 10, 2, Color8(240, 246, 255))
		for k in b + 1: box(x - 10 + k * 5, y - 20, 3, 4, Color8(244, 240, 226))                    # its number, in strokes
		if inside:
			halo(Vector2(x, y - 18), 46.0, 0.28)
			if fmod(clock, 3.3) > 0.16 and fmod(clock, 5.0) > 2.0: for e: float in [-4.0, 4.0]: box(x + e, y - 27, 4, 3, Color.WHITE)
	if horn < 0.7 and leap < 0.0: for s: float in [-1.0, 1.0]: for k in 3: box(h.x + s * (252.0 + k * 9.0) - 1.0, h.y - 50.0 - k * 5.0, 3, 20 + k * 10, Color(1, 1, 1, 0.5))

## The sun on the sand, four parasols, and a bowl of dates at the end.
func draw_shade(h: Vector2) -> void:
	var x0 := h.x + 60.0
	for k in 5:
		var x := x0 + k * PART
		if shaded(k): for i in 3: box(x + i * 4, h.y - 2 + i * 4, PART - i * 8, 4, Color(0.2, 0.1, 0.34, 0.5))
		else:
			box(x, h.y - 2, PART, 6, Color(1.0, 0.95, 0.7, 0.6))
			for i in 5: box(x + 8 + i * 18.0, h.y - 10.0 - fposmod(clock * 16.0 + i * 13.0 + k * 7.0, 34.0), 2, 8, Color(1.0, 0.95, 0.75, 0.32))
	for q: Array in [[-26, -40, 52, 40, Color8(62, 44, 50)], [-24, -38, 48, 36, Color8(150, 108, 78)], [-24, -38, 48, 4, Color8(198, 152, 108)], [-24, -22, 48, 2, Color8(100, 70, 60)], [-10, -18, 24, 18, Color8(30, 22, 34)], [-6, -22, 14, 6, Color8(30, 22, 34)]]: box(h.x + q[0], h.y + q[1], q[2], q[3], q[4])
	for i in 4:
		var x := x0 + (i + 1) * PART
		var s := 1.0 if turned[i] == 1 else -1.0
		box(x - 10, h.y - 6, 20, 6, Color8(110, 74, 92)); box(x - 10, h.y - 6, 20, 2, Color8(176, 126, 126))
		box(x - 2, h.y - 118, 4, 112, Color8(128, 82, 66)); box(x - 2, h.y - 118, 2, 112, Color8(190, 134, 92))
		box(x - 5, h.y - 52, 10, 6, Color8(232, 190, 96))
		for k in 24:                                                # the cloth, out over one side
			var u := k / 23.0
			var y := h.y - 128.0 + roundf(u * u * 11.0) * 2.0
			var tone := Color8(232, 96, 82) if (k / 4) % 2 == 0 else Color8(250, 236, 212)
			var xx := x + s * (k * 4.0 - 4.0) - (0.0 if s > 0.0 else 4.0)
			box(xx, y, 4, 12, tone); box(xx, y, 4, 2, tone.lightened(0.35)); box(xx, y + 10, 4, 4 if k % 4 in [1, 2] else 2, tone.darkened(0.22))
		for k in 9: box(x + s * k * 5.0 - 1.0, h.y - 96.0 - k * 2.0, 5, 2, Color8(128, 82, 66))
	var d := x0 + 4.5 * PART + 22.0                          # dates
	box(d - 16, h.y - 10, 32, 6, Color8(44, 140, 150)); box(d - 12, h.y - 4, 24, 4, Color8(32, 104, 122)); box(d - 16, h.y - 10, 32, 2, Color8(120, 214, 214))
	for q: Array in [[-12, -14], [-4, -16], [4, -14], [-8, -18], [0, -20]]: box(d + q[0], h.y + q[1], 8, 6, Color8(124, 60, 48)); box(d + q[0] + 2, h.y + q[1], 2, 2, Color8(190, 110, 80))
