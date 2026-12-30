class_name SapPan extends QuestThing
## KEEP IT WARM: an open pan of hot sap, carried from the Hollow back to ASTRA-4's core drill in the Trunks (CoreDrill). It cools
## as it goes, twice as fast out in the wind of the Break; two old roots on the way still run hot and warm it up again. A hard
## landing spills some, and what is left cools sooner; with both hands on the pan there is no dashing. Water puts an end to it.

const FULL := 11
const NEEDS := 6                       ## what the drill wants
const LASTS := 27.0                    ## seconds from hot to cold, out of the wind
const DROP := 240.0                    ## coming down further than this below where one last stood, or held on to a wall, spills
const WINDY := Vector2(11560, 15480)
const HOT := Color8(255, 196, 84)
const COLD := Color8(150, 84, 52)
## Where the old roots come up (world), on the ground.
@export var warm: PackedVector2Array = []

var carrying := false
var drops := 0
var heat := 0.0
var falling := 0.0
var from := 0.0                       # the height one last stood at
var dash := true
var warming := false
var warned := false
var told := false
var slop := 0.0
var pan: Node2D
var roots: Node2D

func _ready() -> void:
	super()
	add_to_group("sap_pan")
	for n: String in ["pan", "roots"]:
		var c := Node2D.new()
		c.top_level = true
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.z_as_relative = false
		c.z_index = 5 if n == "pan" else 2
		add_child(c)
		set(n, c)
	pan.draw.connect(draw_pan)
	roots.draw.connect(draw_roots)

func awake() -> float: return 90000.0 if Quests.active(quest) else 1400.0
func gone() -> bool: return Quests.flags.has("coredrill")
func pointed() -> bool: return not carrying

func use() -> void:
	carrying = true
	dash = player.can_dash
	player.can_dash = false
	drops = FULL
	heat = 1.0
	falling = 0.0
	from = player.global_position.y
	warned = false
	Sfx.play_part(self, "sand", -18.0, 0.0, 0.8, 0.7)
	Puff.burst(self, Vector2(26, -20), Vector2(14, 6), 12, HOT, 0.8, Vector2(20, 80), 60.0, 120.0, Vector2(2, 4), 0.9, Vector2.UP)
	if not told:
		told = true
		MiningState.say(self, "Right. Both hands on it. No big drops, and no standing about in the wind.")

func live(_delta: float) -> void:
	pan.queue_redraw()
	roots.queue_redraw()

func _physics_process(delta: float) -> void:
	if not carrying: return
	if player.is_dead:
		lose("")
		return
	if player.in_water:
		lose("Water got in. That's a pan of toffee now.")
		return
	slop = move_toward(slop, 0.0, delta * 3.0)
	if player.is_on_floor():
		if player.global_position.y - from > DROP and falling > 500.0: spill(4)
		falling = 0.0
		from = player.global_position.y
	else:
		falling = maxf(player.velocity.y, 0.0)
		if player.is_on_wall() and falling < 260.0: from = player.global_position.y                 # sliding down a wall
	warming = false
	for w in warm: if player.is_on_floor() and player.global_position.distance_to(w) < 74.0: warming = true
	var x := player.global_position.x
	var rate := (1.9 if x > WINDY.x and x < WINDY.y else 1.0) * lerpf(1.7, 1.0, drops / float(FULL)) / LASTS
	heat = minf(heat + delta * 0.65, 1.0) if warming else heat - delta * rate
	if heat < 0.3 and not warned:
		warned = true
		MiningState.say(self, "It's going dark. It needs something warm, and soon.")
	if heat > 0.6: warned = false
	if heat <= 0.0: lose("Stone cold. Back to the tap.")
	elif drops <= 0: lose("That was the last of it. Back to the tap.")

func spill(n: int) -> void:
	drops -= n
	slop = 1.0
	Sfx.play_part(self, "sand", -20.0, 0.0, 0.3, 1.4)
	Puff.burst(get_parent(), player.global_position + Vector2(18 * side(), -4), Vector2(12, 4), 5 * n, HOT.lerp(COLD, 1.0 - heat), 0.7, Vector2(60, 190), 70.0, 620.0, Vector2(4, 6), 1.0, Vector2.UP)
	if drops > 0 and drops < NEEDS: MiningState.say(self, "Too much of it's gone. The drill needs six drops at least.", true)

func lose(why: String) -> void:
	pour()
	if why != "": MiningState.say(self, why, true)

## Into the drill with it.
func pour() -> void:
	carrying = false
	player.can_dash = dash
func enough() -> bool: return carrying and drops >= NEEDS

func side() -> float: return -1.0 if player.player_visuals.scale.x < 0.0 else 1.0

static func r(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(x, y, w, h), col)
const INK := Color8(40, 26, 26)

## The pan, its near edge towards the cadet. level: 0 empty .. 1 full
static func dish(c: CanvasItem, at: Vector2, way: float, level: float, sap: Color, tilt := 0.0) -> void:
	r(c, at.x - 17, at.y - 2, 34, 5, INK)
	r(c, at.x - 14, at.y + 2, 28, 4, INK)
	r(c, at.x - 15, at.y - 1, 30, 3, Color8(142, 150, 164))
	r(c, at.x - 12, at.y + 2, 24, 2, Color8(98, 106, 122))
	r(c, at.x + (-17 - 12 if way > 0.0 else 17), at.y - 2, 12, 4, INK)
	r(c, at.x + (-17 - 11 if way > 0.0 else 18), at.y - 1, 10, 2, Color8(176, 100, 66))
	if level <= 0.0: return
	var high := 2.0 + roundf(level * 4.0)
	for i in 7:
		var u := (i - 3) / 3.0
		var h := maxf(high + roundf(u * tilt * 3.0) - absf(u) * 2.0, 0.0)
		if h > 0.0:
			r(c, at.x - 14 + i * 4, at.y - 2 - h, 4, h + 1, sap)
			r(c, at.x - 14 + i * 4, at.y - 2 - h, 4, 2, sap.lightened(0.4))

func draw_pan() -> void:
	if not carrying or player.is_dead: return
	var w := side()
	var at := (player.global_position + Vector2(29.0 * w, -3)).round()
	var sap := COLD.lerp(HOT, clampf(heat * 1.3, 0.0, 1.0))
	dish(pan, at, w, drops / float(FULL), sap, sin(clock * 9.0) * clampf(absf(player.velocity.x) / 500.0 + slop, 0.0, 1.0))
	if heat > 0.25: for k in 3:                                    # it steams while it's hot
		var u := fposmod(clock * 0.8 + k / 3.0, 1.0)
		r(pan, at.x - 10 + k * 8 + roundf(sin(clock * 3.0 + k)) * 2.0, at.y - 12 - roundf(u * 14.0) * 2.0, 2, 6, Color(1.0, 0.95, 0.82, 0.55 * (1.0 - u) * heat))
	# how much there is, and how hot
	var o := (player.global_position + Vector2(-45, -92)).round()
	r(pan, o.x - 4, o.y - 4, 98, 24, Color(0.05, 0.07, 0.1, 0.72))
	for i in FULL:
		r(pan, o.x + i * 8 + 1, o.y, 6, 8, sap if i < drops else Color(1, 1, 1, 0.14))
		if i == NEEDS - 1: r(pan, o.x + i * 8 + 8, o.y - 2, 1, 12, Color(1, 1, 1, 0.8))
	r(pan, o.x, o.y + 12, 90, 4, Color(1, 1, 1, 0.14))
	if heat > 0.3 or fmod(clock, 0.4) < 0.25: r(pan, o.x, o.y + 12, roundf(90.0 * heat), 4, sap)

func draw_roots() -> void:
	if player == null or not visible or not (Quests.active(quest) or Quests.done(quest)): return
	for w in warm:
		if absf(w.x - player.global_position.x) > 1300.0: continue
		var on := 0.6 + 0.4 * sin(clock * 2.2 + w.x)
		for i in 15:                                              # a root, up out of the moss and down again
			var u := i / 14.0
			var y := w.y + 8.0 - roundf(sin(u * PI) * 13.0) * 2.0
			r(roots, w.x - 60 + i * 8, y - 2, 8, 14, INK)
			r(roots, w.x - 60 + i * 8, y, 8, 10, Color8(126, 62, 62))
			r(roots, w.x - 60 + i * 8, y, 8, 3, Color8(168, 90, 84))
			if i > 1 and i < 13: r(roots, w.x - 60 + i * 8, y + 4, 8 if i % 3 else 4, 3, HOT.darkened(0.35 * (1.0 - on)))
		for k in 5:
			var u := fposmod(clock * 0.5 + k / 5.0, 1.0)
			r(roots, w.x - 34 + k * 17 + roundf(sin(clock * 2.0 + k)) * 2.0, w.y - 22 - roundf(u * 24.0) * 2.0, 2, 8, Color(1.0, 0.86, 0.6, 0.6 * (1.0 - u)))
		if warming and absf(player.global_position.x - w.x) < 80.0: for k in 4: r(roots, w.x - 30 + k * 18, w.y - 60 - fposmod(clock * 60.0 + k * 13.0, 40.0), 4, 4, HOT)

## The tap: a root broken open in the wall of the hollow tree, and a stone to stand the pan on.
func _draw() -> void:
	for i in 14:                                                  # a root out of the great trunk, bent down to its broken end
		var u := i / 13.0
		var x := 62.0 - i * 4.0
		var y := roundf((-96.0 + 20.0 * u * u) / 2.0) * 2.0
		r(self, x - 2, y - 2, 8, 24, INK)
		r(self, x - 2, y, 8, 20, Color8(126, 62, 62))
		r(self, x - 2, y, 8, 4, Color8(168, 90, 84))
		r(self, x - 2, y + 14, 8, 6, Color8(103, 55, 55))
		if i % 4 == 1: r(self, x, y + 7, 6, 2, Color8(90, 46, 46))
	r(self, 6, -80, 22, 26, INK); r(self, 8, -78, 18, 22, Color8(148, 78, 78)); r(self, 10, -72, 14, 16, Color8(60, 30, 26)); r(self, 12, -68, 10, 12, HOT); r(self, 12, -68, 10, 3, HOT.lightened(0.4))
	var u := fposmod(clock * 0.7, 1.0)
	r(self, 14, -56, 6, 6 + roundf(u * 5.0) * 2.0, HOT)                                    # it still runs
	r(self, 14, -40 + roundf(u * 11.0) * 2.0, 4, 6, HOT.lightened(0.3))
	r(self, -10, -12, 54, 14, INK); r(self, -8, -10, 50, 12, Color8(168, 154, 138)); r(self, -8, -10, 50, 3, Color8(196, 184, 166)); r(self, 30, -7, 12, 9, Color8(140, 126, 114))
	if not carrying and not gone(): dish(self, Vector2(17, -17), -1.0, 0.45 if wanted() else 0.0, HOT)
	else: r(self, 4, -14, 26, 4, HOT)
