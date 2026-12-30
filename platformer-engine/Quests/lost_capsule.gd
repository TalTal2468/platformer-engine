class_name LostCapsule extends QuestConsole
## LOST CAPSULES: half buried in TRITUS's seabed. The suit's sonar finds them: the closer the nearest one is, the faster it
## pings, and the ring it sends out turns from blue to gold. Each needs its own way up. AIR: a lifting bag, and air
## that swells as it rises. CURRENT: the builders' old fins turn the water; tilt them until it carries the capsule to
## the float. HUNTER: a kelp hunter guards it; leave the sonar pinging somewhere else, and dig while it is away.

enum Kind {AIR, CURRENT, HUNTER}
@export var kind := Kind.AIR
const HEARS := 1300.0
const HOW := ["Let air into the bag to lift it. It swells the higher it gets, so let some *out* again, or it will burst.", "The old fins still turn the water. Tilt them until it carries the capsule to the orange float.", ""]
const DEEP := 45.0
const FAST := 4.6                                # quicker than this, and the bag bursts
var ping := 0.0
var ring := -1.0
var near_by := 0.0
var air: Node2D
var rise := -1.0                                 # on its way up, for all to see (seconds)
# --- AIR
var gas := 0.0
var depth := DEEP
var speed := 0.0
var burst := 0.0
# --- CURRENT: the fins, what is fixed (u: water rising, d: sinking, r: rock), and which way each fin is tilted
const FINS := [Vector2i(2, 3), Vector2i(1, 0), Vector2i(3, 2), Vector2i(4, 1), Vector2i(1, 4), Vector2i(7, 3)]
const FIXED := {Vector2i(3, 1): "u", Vector2i(7, 1): "u", Vector2i(8, 2): "u", Vector2i(5, 2): "d", Vector2i(5, 3): "d",
	Vector2i(6, 0): "r", Vector2i(7, 0): "r", Vector2i(1, 2): "r", Vector2i(4, 2): "r", Vector2i(8, 3): "r", Vector2i(3, 4): "r", Vector2i(8, 4): "r"}
const FROM := 4
const GOAL := 1
var tilts: Array[int] = [1, 1, 1, -1, 1, 1]      # -1 up, 1 down
var chosen := 4
var drift := -1.0                                # how far along the way it is
var path: Array[float] = []
var caught_at := -1                              # the column where it ran into something
var bits: Array[Vector3] = []                    # what floats in the water: column, lane, where it is going
var said := ""
# --- HUNTER
var guard: Snapjaw
var dug := 0.0
var bait := Vector2.INF                          # where the sonar lies
var bait_for := 0.0
var leave: WallSign

func _ready() -> void:
	super()
	title = ["THE LIFTING BAG", "THE OLD FINS", "SOMETHING LIVES HERE"][kind]
	how = HOW[kind].replace("*", "")
	won_line = "UP IT GOES. MARISOL'S PEOPLE WILL PICK IT UP."
	wide = Vector2(860, 560)
	add_to_group("lost_capsule")
	air = Node2D.new()
	air.top_level = true
	air.z_index = 8
	air.material = SideRoom.unshaded()
	air.draw.connect(draw_ring)
	add_child(air)
	if kind == Kind.HUNTER: leave = MiningState.prompt(self, "F - LEAVE THE SONAR HERE", prompt_layer, Color(1.0, 0.85, 0.4))

func shy() -> bool: return true
func about() -> String: return "A kelp hunter sleeps here. It follows whatever it hears." if kind == Kind.HUNTER else HOW[kind].replace("*", "")
func advice() -> String:
	match kind:
		Kind.AIR: return "S AS SOON AS IT GETS QUICK"
		Kind.CURRENT:
			var i := wrong_fin()
			return "LET IT GO" if i < 0 else "TILT THE FIN IN COLUMN %d, ROW %d" % [FINS[i].x + 1, FINS[i].y + 1]
	return "LEAVE THE SONAR FAR OFF, THEN SWIM ROUND AND DIG"

func use() -> void:
	if kind != Kind.HUNTER: super()

func begin() -> void:
	gas = 3.6
	depth = DEEP
	speed = 0.0
	burst = 0.0
	drift = -1.0
	caught_at = -1
	bits.clear()
	for i in 80: bits.append(Vector3(randf() * 10.0, i % 5, i % 5))

func close() -> void:
	super()
	if won: rises()

func rises() -> void:
	rise = 0.0
	Puff.burst(get_parent(), global_position + Vector2(0, -14), Vector2(26, 8), 16, Color8(185, 174, 134), 1.0, Vector2(30, 110), 90.0, 40.0, Vector2(3, 6), 0.8)
	Sfx.play_part(self, "sand", -10.0, 0.0, 0.8)

func nearest() -> bool:
	var mine := player.global_position.distance_to(global_position)
	for c: LostCapsule in get_tree().get_nodes_in_group("lost_capsule"): if c != self and c.wanted() and player.global_position.distance_to(c.global_position) < mine: return false
	return true

func live(delta: float) -> void:
	super(delta)
	air.queue_redraw()
	if rise >= 0.0: rise = rise + delta if rise < 6.0 else -1.0
	if ring >= 0.0: ring = ring + delta * 1.8 if ring < 1.0 else -1.0
	if kind == Kind.HUNTER: watch(delta)
	if not wanted() or not player.in_water or not player.can_move or bait != Vector2.INF: return
	var d := player.global_position.distance_to(global_position)
	if d > HEARS or not nearest(): return
	near_by = 1.0 - d / HEARS
	ping -= delta
	if ping > 0.0: return
	ping = lerpf(2.4, 0.4, near_by)
	ring = 0.0
	Sfx.play(self, ShipSfx.blip(420.0 + 520.0 * near_by), -24.0 + 6.0 * near_by)

# ================================================================ AIR
func run(delta: float) -> void:
	if kind == Kind.AIR: lift(delta, AstraBeacon.pressed(KEY_W, KEY_UP), AstraBeacon.pressed(KEY_S, KEY_DOWN))
	else: flow(delta)

## How big the bag is: the same air takes up more room where the water presses less.
func swell() -> float: return gas / (1.0 + depth / 10.0)

func lift(delta: float, more: float, less: float) -> void:
	if burst > 0.0:
		burst -= delta
		gas = 0.0
	else: gas = clampf(gas + (more * 1.7 - less * 3.2) * delta, 0.0, 9.0)
	speed += ((swell() - 1.0) * 5.0 - speed * absf(speed) * 0.24 - speed * 0.5) * delta
	depth -= speed * delta
	if depth >= DEEP:
		depth = DEEP
		speed = maxf(speed, 0.0)
	if speed > FAST and burst <= 0.0:
		burst = 1.6
		gas = 0.0
		Sfx.play_part(self, "sand", -10.0, 0.0, 0.5)
	if depth <= 0.5: win()

func box_in(r: Rect2, c: Color) -> void:
	var q := r.intersection(Rect2(30, 60, 640, 360))
	if q.has_area(): box(q, c)

func paint_lift() -> void:
	var up := depth / DEEP                                   # 1 deep down .. 0 at the top
	var top := 240.0 - depth * 44.0                      # where the surface is in the picture
	for i in 18:
		var d := clampf((60.0 + i * 20.0 - top) / 44.0 / DEEP, 0.0, 1.0)
		box_in(Rect2(30, 60 + i * 20, 640, 20), Color8(96, 196, 206).lerp(Color8(12, 38, 74), floorf(d * 14.0) / 14.0))
	if top > 60.0:
		box_in(Rect2(30, 60, 640, top - 60.0), Color8(178, 214, 226))
		for i in 40: box_in(Rect2(30 + i * 16, top - 4.0 + roundf(sin(clock * 2.0 + i * 0.6)) * 4.0, 16, 8), Color8(226, 246, 246))
	for i in 5:                                                   # light from above
		var x := 60.0 + i * 130.0 + roundf(sin(clock * 0.4 + i) * 4.0) * 4.0
		for k in 18: box_in(Rect2(x + k * 8.0, 60 + k * 20, 40, 20), Color(1, 1, 1, 0.05 * (1.0 - up)))
	for i in 26:                                                  # what drifts by
		var y := fposmod(i * 71.0 + depth * -44.0 * (0.5 + (i % 3) * 0.25), 380.0) + 50.0
		if y > top + 10.0: box_in(Rect2(40 + fposmod(i * 97.0, 620.0), snappedf(y, 4.0), 4, 4), Color(0.8, 1.0, 0.95, 0.3))
	var sand := 240.0 + (DEEP - depth) * 44.0 + 56.0
	for i in 40:
		var h := roundf(sin(i * 0.5) * 2.0 + sin(i * 0.21) * 3.0) * 4.0
		box_in(Rect2(30 + i * 16, sand + h, 16, 400), Color8(60, 92, 104))
		box_in(Rect2(30 + i * 16, sand + h, 16, 8), Color8(132, 168, 150))
		if i % 7 == 2: for k in 9: box_in(Rect2(34 + i * 16 + roundf(sin(clock * 1.4 + k * 0.6)) * 4.0, sand + h - k * 12.0 - 12.0, 8, 12), Color8(24, 74, 70))
	for m in range(0, 46, 5):                                      # every five metres
		var y := top + m * 44.0
		if y > 70.0 and y < 410.0 and m > 0:
			box_in(Rect2(30, y, 16, 4), Color(1, 1, 1, 0.4))
			write(Vector2(52, y + 9), "%d M" % m, 20, Color(1, 1, 1, 0.5))
	var c := Vector2(350, 240)
	if burst <= 0.0:
		var r := clampf(pow(swell(), 0.4) * 46.0, 14.0, 84.0)            # the bag
		var foot := c.y - 34.0
		for k in range(0, int(r * 2.1), 4):
			var u := k / (r * 2.1)
			var half := snappedf(r * sqrt(maxf(1.0 - pow(1.0 - u, 2.4), 0.0)) * (1.0 - 0.45 * pow(u, 4.0)), 4.0)
			var y := snappedf(foot - 26.0 - r * 2.1 + k, 4.0)
			var hot := speed > FAST * 0.75 and fmod(clock, 0.2) < 0.1
			for s in 5:
				var x0 := lerpf(-half, half, s / 5.0)
				box_in(Rect2(snappedf(c.x + x0, 4.0), y, snappedf(half * 0.4, 4.0) + 4.0, 4), (Color8(255, 120, 84) if hot else Color8(255, 150, 60)) if s % 2 == 0 else Color8(250, 240, 224))
			box_in(Rect2(c.x - half - 4.0, y, 4, 4), Color8(150, 70, 50))
			box_in(Rect2(c.x + half, y, 4, 4), Color8(150, 70, 50))
		for s: float in [-1.0, 1.0]: for k in 6: box_in(Rect2(snappedf(c.x + s * (28.0 - k * 1.0), 4.0), c.y - 34.0 - k * 5.0, 4, 6), Color8(70, 60, 84))
	view.draw_texture_rect_region(ART2, Rect2(c.x - 64, c.y - 34, 128, 80), Rect2(40, 0, 32, 20))
	for i in 7:                                                  # what it lets out, and its wake
		if AstraBeacon.pressed(KEY_S, KEY_DOWN) > 0.0 or burst > 0.0: box_in(Rect2(c.x - 60 + fposmod(i * 37.0, 120.0), c.y - 60 - fposmod(clock * 160.0 + i * 31.0, 150.0), 8, 8), Color(0.9, 1.0, 1.0, 0.7))
	box(Rect2(690, 60, 140, 360), Color(0.05, 0.09, 0.12))
	write(Vector2(704, 88), "SPEED", 20, PixelUI.TEXT_DIM)
	box(Rect2(704, 98, 112, 16), PixelUI.BORDER_DIM)
	box(Rect2(704 + 84, 98, 28, 16), PixelUI.BAD)
	box(Rect2(702 + clampf(speed / FAST, 0.0, 1.3) * 84.0, 94, 4, 24), PixelUI.TEXT)
	write(Vector2(704, 152), "AIR", 20, PixelUI.TEXT_DIM)
	box(Rect2(704, 162, 112, 16), PixelUI.BORDER_DIM)
	box(Rect2(704, 162, roundf(112.0 * gas / 9.0), 16), Color8(160, 226, 240))
	write(Vector2(704, 216), "DEPTH", 20, PixelUI.TEXT_DIM)
	write(Vector2(704, 256), "%d M" % ceili(depth), 40, PixelUI.GOLD)
	if burst > 0.0: write(Vector2(704, 320), "BURST!", 20, PixelUI.BAD)
	elif speed > FAST * 0.75: write(Vector2(704, 320), "TOO FAST", 20, PixelUI.BAD)
	elif speed < -0.2: write(Vector2(704, 320), "SINKING", 20, PixelUI.TEXT_DIM)

# ================================================================ CURRENT
## Where the water in a lane of this column goes on to.
func bend(x: int, lane: int) -> int:
	var i := FINS.find(Vector2i(x, lane))
	if i >= 0: return lane + tilts[i]
	return lane + {"u": -1, "d": 1}.get(FIXED.get(Vector2i(x, lane), ""), 0) as int

func rock(x: int, lane: int) -> bool: return FIXED.get(Vector2i(x, lane), "") == "r"

## The lanes it goes through from here, one for each column; short if it runs into something.
func track(set_to := tilts) -> Array[float]:
	var kept := tilts
	tilts = set_to
	var out: Array[float] = [FROM]
	var lane := FROM
	for x in 10:
		if rock(x, lane): break
		lane = bend(x, lane)
		if lane < 0 or lane > 4:
			out.append(clampf(lane, -0.4, 4.4))
			break
		out.append(lane)
	tilts = kept
	return out

func right(t: Array[float]) -> bool: return t.size() == 11 and int(t[10]) == GOAL

## The first fin on the capsule's way that has to be turned over, or -1.
func wrong_fin() -> int:
	var best := -1
	var few := 99
	for m in 64:
		var s: Array[int] = []
		for i in 6: s.append(-1 if m >> i & 1 else 1)
		if not right(track(s)): continue
		var off := range(6).filter(func(i: int) -> bool: return s[i] != tilts[i])
		if off.size() < few:
			few = off.size()
			off.sort_custom(func(a: int, b: int) -> bool: return FINS[a].x < FINS[b].x)
			best = -1 if off.is_empty() else off[0]
	return best

func key(code: Key) -> void:
	if kind != Kind.CURRENT or drift >= 0.0: return
	var go := way(code)
	if go.x != 0:
		var row := range(6)
		row.sort_custom(func(a: int, b: int) -> bool: return FINS[a].x * 10 + FINS[a].y < FINS[b].x * 10 + FINS[b].y)
		chosen = row[posmod(row.find(chosen) + go.x, 6)]
		blip(520.0)
	elif go.y != 0: tilt(chosen, go.y)
	elif code == KEY_F or code == KEY_ENTER:
		path = track()
		drift = 0.0
		said = ""
		Sfx.play_part(self, "sand", -18.0, 0.0, 0.5)

func tilt(i: int, to: int) -> void:
	chosen = i
	tilts[i] = to
	blip(700.0 if to < 0 else 420.0)

func click(p: Vector2) -> void:
	if kind != Kind.CURRENT or drift >= 0.0: return
	for i in 6: if cell(FINS[i].x, FINS[i].y).has_point(p): tilt(i, -tilts[i])

func flow(delta: float) -> void:
	for i in bits.size():
		var b := bits[i]
		var x := int(b.x)
		b.x += delta * 1.5
		b.y = move_toward(b.y, b.z, delta * 1.9)
		if int(b.x) != x:
			if b.x >= 10.0 or rock(int(b.x), int(b.z)) or b.z < 0.0 or b.z > 4.0: b = Vector3(0.0 if randf() < 0.6 else randf() * 9.0, i % 5, i % 5)
			b.z = bend(int(b.x), int(b.z))
		bits[i] = b
	if drift < 0.0: return
	drift += delta * 1.5
	if drift < path.size() - 1.0: return
	if right(path): win()
	else:
		said = "STUCK. IT DRIFTS BACK."
		blip(240.0)
		drift = -1.0

func cell(x: float, lane: float) -> Rect2: return Rect2(30 + x * 80.0, 60 + lane * 72.0, 80, 72)

func paint_flow() -> void:
	for y in 18: box(Rect2(30, 60 + y * 20, 800, 20), Color8(26, 84, 112).lerp(Color8(10, 34, 66), y / 17.0))
	for i in 50:                                                   # the bottom
		var h := 16.0 + roundf(sin(i * 0.45) * 2.0) * 4.0
		box(Rect2(30 + i * 16, 420 - h, 16, h), Color8(58, 88, 98))
		box(Rect2(30 + i * 16, 420 - h, 16, 4), Color8(116, 150, 140))
	for b in bits:
		var p := Vector2(30 + b.x * 80.0, 96 + b.y * 72.0 + roundf(sin(b.x * 3.0 + b.z * 2.0 + b.y) * 3.0) * 4.0 + fposmod(b.y * 17.0 + b.x * 0.3, 6.0)).snapped(Vector2(4, 4))
		if p.x < 806.0 and p.y > 60.0 and p.y < 414.0: box(Rect2(p, Vector2(20, 4)), Color(0.66, 0.94, 0.96, 0.5))
	for q: Vector2i in FIXED:
		var c := cell(q.x, q.y).get_center()
		match FIXED[q]:
			"r":
				for r: Array in [[-28, -4, 56, 32, 0], [-20, -20, 40, 20, 1], [-8, -28, 20, 12, 2]]:
					box(Rect2(c + Vector2(r[0], r[1]), Vector2(r[2], r[3])), Color8(44, 58, 84))
					box(Rect2(c + Vector2(r[0] + 4, r[1]), Vector2(r[2] - 12, 4)), Color8(96, 120, 144))
				for k in 3: box(Rect2(c + Vector2(-20 + k * 16, 8 - k % 2 * 8), Vector2(8, 4)), Color8(30, 42, 66))
				for k in 4: box(Rect2(c + Vector2(8 + roundf(sin(clock * 1.5 + k)) * 4.0, -32 - k * 4), Vector2(4, 8)), Color8(40, 110, 96))
			_:
				var up: bool = FIXED[q] == "u"
				for k in 6:
					var u := fposmod(clock * 0.7 + k / 6.0, 1.0)
					var y := lerpf(32.0, -40.0, u) if up else lerpf(-32.0, 40.0, u)
					box(Rect2((c + Vector2(-20 + (k * 17) % 40, y)).snapped(Vector2(4, 4)), Vector2(8, 8) if up else Vector2(4, 12)), Color(0.85, 1.0, 1.0, 0.65 * sin(u * PI)) if up else Color(0.5, 0.7, 1.0, 0.7 * sin(u * PI)))
				for k in 3: box(Rect2(c + Vector2(-2 - k * 4, (-8 + k * 4) if up else (8 - k * 4)), Vector2(4 + k * 8, 4)), Color(0.85, 1.0, 1.0, 0.8))
	for i in 6:
		var c := cell(FINS[i].x, FINS[i].y).get_center()
		var on := i == chosen and drift < 0.0 and not won
		if on: view.draw_rect(Rect2(c - Vector2(38, 34), Vector2(76, 68)), PixelUI.GOLD, false, 3.0)
		for k in 14:                                              # a slab of the builders', on its hinge
			var y := roundf((k - 6.5) * tilts[i] * 0.55) * 4.0
			box(Rect2(c + Vector2(-28 + k * 4, y - 6), Vector2(4, 16)), Color8(52, 52, 76))
			box(Rect2(c + Vector2(-28 + k * 4, y - 6), Vector2(4, 4)), Color8(164, 164, 190))
			box(Rect2(c + Vector2(-28 + k * 4, y - 2), Vector2(4, 8)), Color8(104, 104, 134))
			if k % 4 == 2: box(Rect2(c + Vector2(-28 + k * 4, y), Vector2(4, 4)), Color(0.45, 0.95, 0.85))
		box(Rect2(c + Vector2(-6, -4), Vector2(12, 12)), Color8(36, 36, 56))
		box(Rect2(c + Vector2(-2, 0), Vector2(4, 4)), Color(0.45, 0.95, 0.85))
	var g := cell(9, GOAL).get_center() + Vector2(22, roundf(sin(clock * 1.6)) * 4.0)                 # the float, and its net
	for k in 9: box(Rect2(g + Vector2(-16 + absf(k - 4.0) * 2.0, -32 + k * 8), Vector2(4, 4)), Color8(250, 240, 224))
	for k in 5: box(Rect2(g + Vector2(-8 + k * 6, -32 + k * 8), Vector2(4, 40 - k * 8 + 0.0)), Color(0.98, 0.94, 0.88, 0.25))
	box(Rect2(g + Vector2(-20, -44), Vector2(36, 12)), Color8(255, 134, 54))
	box(Rect2(g + Vector2(-16, -48), Vector2(28, 4)), Color8(255, 176, 90))
	box(Rect2(g + Vector2(-20, -36), Vector2(36, 4)), Color8(196, 84, 40))
	var at := Vector2(62, cell(0, FROM).get_center().y + 4.0)
	if drift >= 0.0 or won:
		var d := minf(maxf(drift, 0.0), path.size() - 1.001)
		var i := int(d)
		var y := lerpf(path[i], path[i + 1], smoothstep(0.2, 0.9, d - i))
		at = Vector2(62 + d * 80.0 * 0.95, 96 + y * 72.0)
	view.draw_texture_rect_region(ART2, Rect2((at - Vector2(32, 20)).snapped(Vector2(2, 2)), Vector2(64, 40)), Rect2(40, 0, 32, 20))
	if said != "" and drift < 0.0 and not won: write(Vector2(560, 448), said, 20, PixelUI.BAD)

func paint() -> void:
	if kind == Kind.AIR: paint_lift()
	else: paint_flow()
	view.draw_rect(Rect2(26, 56, 648 if kind == Kind.AIR else 808, 368), Color(0.32, 0.66, 0.6, 0.6), false, 3.0)
	if not won: write(Vector2(210, view.size.y - 16), "W  AIR IN     S  AIR OUT" if kind == Kind.AIR else "A / D  CHOOSE A FIN     W / S  TILT IT     F  LET IT GO", 20, PixelUI.TEAL)

# ================================================================ HUNTER
func watch(delta: float) -> void:
	if wanted() and guard == null:
		guard = Snapjaw.new()
		guard.position = position + Vector2(0, -120)
		guard.roam = 120.0
		guard.sight = 250.0
		get_parent().add_child(guard)
	if guard == null: return
	var from := global_position + Vector2(0, -20)
	var me := player.global_position + Vector2(0, -24)
	if gone():
		if guard.global_position.distance_to(me) > 900.0:
			guard.queue_free()
			guard = null
		return
	# the sonar, left somewhere
	var far := me.distance_to(from)
	var free := bait == Vector2.INF and player.in_water and player.can_move and not player.is_dead and far > 270.0 and far < 800.0
	leave.modulate.a = move_toward(leave.modulate.a, 1.0 if free else 0.0, delta * 5.0)
	leave.global_position = (player.global_position + Vector2(-116, -92)).round()
	var down := Input.is_action_just_pressed("interact")
	if free and down and not get_tree().get_nodes_in_group("quest_things").any(func(q: Node) -> bool: return q != self and q is QuestThing and q.near() and q.wanted()):
		bait = me
		bait_for = 0.0
		guard.lure = bait
		blip(880.0)
	if bait != Vector2.INF:
		ping -= delta
		if ping <= 0.0:
			ping = 0.7
			ring = 0.0
			Sfx.play(self, ShipSfx.blip(700.0), -20.0)
		if guard.global_position.distance_to(bait) < 90.0: bait_for += delta
		if bait_for > 6.0 or player.is_dead:                     # it has had enough of it; the suit calls it back
			bait = Vector2.INF
			guard.lure = Vector2.INF
			Field.notice.emit("THE SONAR IS BACK IN YOUR SUIT")
	# digging
	var alone := guard.global_position.distance_to(from) > 260.0
	var digs := far < reach + 20.0 and player.can_move and not player.is_dead and Input.is_action_pressed("interact")
	if digs and alone:
		dug += delta / 3.0
		if fmod(clock, 0.35) < delta: Puff.burst(get_parent(), global_position + Vector2(0, -10), Vector2(24, 6), 5, Color8(120, 124, 140), 0.8, Vector2(30, 90), 90.0, 40.0, Vector2(2, 5), 0.7)
		if fmod(clock, 0.7) < delta: Sfx.play_part(self, "sand", -16.0, 0.0, 0.5)
	if dug >= 1.0:
		bait = Vector2.INF
		guard.lure = Vector2.INF
		Quests.collect(quest, name)
		rises()

# ================================================================ in the sea
func draw_ring() -> void:
	if player == null: return
	if bait != Vector2.INF:
		air.draw_rect(Rect2(bait.snapped(Vector2(2, 2)) - Vector2(6, 6), Vector2(12, 12)), Color8(60, 74, 104))
		air.draw_rect(Rect2(bait.snapped(Vector2(2, 2)) - Vector2(4, 4), Vector2(8, 8)), Color8(255, 214, 110) if ring >= 0.0 and ring < 0.4 else Color8(150, 120, 70))
	if dug > 0.0 and not gone():
		var b := global_position + Vector2(-40, -90)
		air.draw_rect(Rect2(b, Vector2(80, 10)), PixelUI.BG)
		air.draw_rect(Rect2(b + Vector2(2, 2), Vector2(roundf(76.0 * dug), 6)), PixelUI.GOLD)
	if ring < 0.0: return
	var c := player.global_position + Vector2(0, -24) if bait == Vector2.INF else bait
	var r := 30.0 + ring * 90.0
	var tint := Color(0.4, 0.85, 1.0).lerp(Color(1.0, 0.85, 0.4), near_by * near_by)
	for i in 28: air.draw_rect(Rect2((c + Vector2.from_angle(i * TAU / 28.0) * r).snapped(Vector2(4, 4)), Vector2(4, 4)), Color(tint, 0.85 * (1.0 - ring)))

func _draw() -> void:
	if not gone(): draw_texture_rect_region(ART2, Rect2(-32, -34, 64, 40), Rect2(40, 0, 32, 20))
	else: for i in 6: draw_rect(Rect2(-26 + i * 9, -4 + (i * 5) % 6, 8, 4), Color8(150, 140, 106))
	if rise >= 0.0:                                               # off it goes, under its bag
		var y := snappedf(-20.0 - rise * rise * 26.0, 2.0)
		var a := clampf(6.0 - rise, 0.0, 1.0)
		draw_texture_rect_region(ART2, Rect2(-32, y - 14, 64, 40), Rect2(40, 0, 32, 20), Color(1, 1, 1, a))
		for q: Array in [[-20, -68, 40, 36], [-24, -60, 48, 20], [-14, -74, 28, 6]]: draw_rect(Rect2(q[0], y + q[1], q[2], q[3]), Color(1.0, 0.59, 0.24, a))
		for x: float in [-10.0, 6.0]: draw_rect(Rect2(x, y - 72, 6, 40), Color(0.98, 0.94, 0.88, a))
		for x: float in [-18.0, 16.0]: draw_rect(Rect2(x, y - 32, 2, 20), Color(0.27, 0.24, 0.33, a))
		for i in 6: draw_rect(Rect2(-16 + (i * 13) % 32, y + 20 + fposmod(rise * 60.0 + i * 14.0, 80.0), 4, 4), Color(0.85, 1.0, 1.0, 0.6 * a))
	if wanted() and fmod(clock, 1.6) < 0.2: draw_rect(Rect2(-20, -34, 6, 4), Color(1.0, 0.5, 0.4))
