class_name Hillback extends QuestThing
## THE HILL THAT BREATHES. Asleep it is a hill on the shelf past the drop, with stone grown over it in three places: hold F
## to scrape that off (it blows the cadet away now and then: it breathes out). Then little fish come and clean it, it wakes,
## gets up, and swims round above the shelf for good, five of its eleven plates glowing: the pattern for the stone below
## (PlateStone). hillback.png: shell, three heads, two flippers, two crusts. hillback_plates.png: a mask for each plate.

@export var door: NodePath
const PICTURE := preload("res://Assets/Planet2/hillback.png")
const PLATES := preload("res://Assets/Planet2/hillback_plates.png")
const PATTERN := [1, 4, 6, 7, 9]
const CRUSTS := [Vector2(-176, -96), Vector2(-8, -214), Vector2(170, -112)]
const HOLD_FOR := 2.0
const BREATH := 7.0
const ROUND := Vector2(400, 110)     # how wide it swims
const UP := -560.0
enum {HILL, WAKING, SWIMS}
var phase := HILL
var left := [1.0, 1.0, 1.0]           # of each crust
var t := 0.0
var spot := Vector2.ZERO              # its middle, from the node
var turn := 0.0
var facing := 1.0
var lift := 0.0                       # 0 lying .. 1 its flippers out
var eye := 0
var scraping := -1
var light: Node2D
var body: StaticBody2D
var was := Vector2.ZERO

func _ready() -> void:
	super()
	z_index = 0
	z_as_relative = true
	light = Node2D.new()
	light.material = SideRoom.unshaded()
	light.draw.connect(draw_light)
	add_child(light)
	if gone():
		phase = SWIMS
		lift = 1.0
		eye = 2
		left = [0.0, 0.0, 0.0]
		return
	body = StaticBody2D.new()
	body.collision_layer = 255
	var c := CollisionPolygon2D.new()
	var pts := PackedVector2Array()
	for i in 17:
		var u := -1.0 + i / 8.0
		pts.append(Vector2(u * 250.0, -206.0 * pow(maxf(1.0 - pow(absf(u), 2.5), 0.0), 0.62)))
	pts.append(Vector2(250, 40))
	pts.append(Vector2(-250, 40))
	c.polygon = pts
	body.add_child(c)
	add_child(body)

func gone() -> bool: return Quests.flags.has("hillback")
func near() -> bool: return false                                     # (it has its own way of asking)
func awake() -> float: return 2400.0
static func hum() -> AudioStreamWAV:
	return ShipSfx.tone("hillback", 4.5, func(s: float) -> float:
		var f := 58.0 + 26.0 * sin(s * 0.9) + 1.5 * sin(TAU * 4.0 * s)
		return (sin(TAU * f * s * 0.5) + 0.7 * sin(TAU * f * s) + 0.35 * sin(TAU * f * 1.5 * s + sin(s * 3.0)) + 0.12 * sin(TAU * f * 4.0 * s)) * sin(clampf(s / 4.5, 0.0, 1.0) * PI))

func live(delta: float) -> void:
	t += delta
	var me := player.global_position + Vector2(0, -25) - global_position
	if absf(me.x) < 520.0 and absf(me.y) < 560.0 and Quests.active(quest): Wildlife.meet("hillback")
	match phase:
		HILL: lie(delta, me)
		WAKING: get_up(delta)
		SWIMS:
			turn += delta * TAU / 56.0
			var to := Vector2(sin(turn) * ROUND.x, UP + sin(turn * 2.0) * ROUND.y)
			if t < 3.0 and was != Vector2.ZERO: to = was.lerp(to, smoothstep(0.0, 3.0, t))
			if absf(to.x - spot.x) > 0.02: facing = move_toward(facing, signf(to.x - spot.x), delta * 1.2)
			spot = to
	light.position = Vector2.ZERO
	light.queue_redraw()

func blowing() -> bool: return fmod(clock, BREATH) > BREATH - 1.4
func lie(delta: float, me: Vector2) -> void:
	scraping = -1
	if blowing():
		if randf() < delta * 40.0: Puff.burst(get_parent(), global_position + Vector2(randf_range(200, 262), -30), Vector2(10, 8), 3, Color8(200, 232, 255), 1.6, Vector2(20, 90), 60.0, -140.0, Vector2(2, 6), 0.8)
		if fmod(clock, BREATH) - delta <= BREATH - 1.4 and me.length() < 700.0: Sfx.play_part(self, "wind", -22.0, 1.0, 1.6, 0.5)
		if me.y < 0.0 and me.length() < 360.0 and player.can_move: player.velocity += Vector2(signf(me.x) * 260.0, -760.0) * delta
	var best := -1
	for i in 3: if left[i] > 0.0 and me.distance_to(CRUSTS[i]) < 104.0 and (best < 0 or me.distance_to(CRUSTS[i]) < me.distance_to(CRUSTS[best])): best = i
	var here := best >= 0 and wanted() and player.can_move
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if here else 0.0, delta * 12.0)
	if best >= 0: prompt.global_position = (global_position + CRUSTS[best] + Vector2(-96, -92)).round()
	if not here or not Input.is_action_pressed("interact"): return
	scraping = best
	left[best] = maxf(left[best] - delta / HOLD_FOR, 0.0)
	if int(clock * 7.0) != int((clock - delta) * 7.0):
		Sfx.play_part(self, "stones_falling", -20.0, randf_range(0.0, 1.0), 0.25, 1.5)
		Puff.burst(get_parent(), global_position + CRUSTS[best], Vector2(30, 14), 5, Color8(150, 138, 128), 0.9, Vector2(20, 90), 120.0, 120.0, Vector2(2, 5), 0.9)
	if left[best] > 0.0: return
	Puff.burst(get_parent(), global_position + CRUSTS[best], Vector2(40, 18), 26, Color8(120, 110, 112), 1.4, Vector2(30, 140), 150.0, 160.0, Vector2(3, 8), 0.9)
	Sfx.play_part(self, "stones_falling", -10.0, 0.4, 1.2, 1.1)
	if left.max() <= 0.0: wake()

func wake() -> void:
	phase = WAKING
	t = 0.0
	hold(true)
	Letterbox.set_on(self, true)

func dropped() -> void: Letterbox.set_on(self, false)

func _input(event: InputEvent) -> void:
	if phase != WAKING or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	t = maxf(t, 12.4)

func get_up(delta: float) -> void:
	player.velocity = Vector2.ZERO
	var me := player.global_position - global_position                # round it, not through it
	var goal := Vector2(330, -150) if me.x > 268.0 or phase == SWIMS else (Vector2(me.x, -330) if me.y > -270.0 else Vector2(330, -330))
	player.global_position += ((goal - me) * minf(delta * 2.0, 1.0)).limit_length(520.0 * delta)
	player.player_visuals.scale.x = -absf(player.player_visuals.scale.x)
	for q: Array in [[4.0, 0.0], [8.2, 1.0]]:
		if t >= q[0] and t - delta < q[0]:
			if q[1] > 0.0:                                                 # off the ground, with all that lay on it
				body.queue_free()
				Sfx.play_part(self, "stones_falling", -4.0, 0.0, 3.0, 0.6)
				if player.camera and player.camera.has_method("shake"): player.camera.shake(0.5)
				for k in 5: Puff.burst(get_parent(), global_position + Vector2(-200 + k * 100, -20), Vector2(60, 10), 26, Color8(150, 140, 120), 2.4, Vector2(30, 170), 100.0, 60.0, Vector2(3, 8), 0.8)
			else: Sfx.play(self, hum(), -5.0)
	eye = 0 if t < 4.4 else (1 if t < 5.4 or (t > 6.6 and t < 6.8) else 2)
	lift = smoothstep(7.4, 9.0, t)
	spot = Vector2(0, UP * 0.55 * smoothstep(8.2, 12.6, t) + roundf(sin(t * 40.0)) * (2.0 if t > 7.2 and t < 8.4 else 0.0))
	if t < 12.6: return
	phase = SWIMS
	t = 0.0
	was = spot
	turn = 0.0
	Letterbox.set_on(self, false)
	hold(false)
	Quests.flag("hillback")
	Wildlife.befriend("hillback")
	var gate := get_node_or_null(door)
	if gate: gate.rise()
	MiningState.say(self, "The hill got up. It just... got up. And look what it was lying on.")

# ---------------------------------------------------------------- drawing
## The whole animal, its belly's middle at `at`, k px to an art pixel.
static func whole(c: CanvasItem, at: Vector2, k: float, way: float, clock: float, eye_now: int, out: float, tint := Color.WHITE) -> void:
	var s := Vector2(k * (way if absf(way) > 0.12 else 0.12), k)
	var stroke := sin(clock * 0.9) * 0.42 * out
	for side in 2:                                                   # the far side's flippers first, darker
		var dim := tint.darkened(0.38) if side == 0 else tint
		if side == 1:
			c.draw_set_transform(at, 0.0, s)
			var peep := 26.0 * (1.0 - out) if eye_now > 0 else 74.0
			c.draw_texture_rect_region(PICTURE, Rect2(104.0 - peep * (1.0 if out < 1.0 else 0.0), -58.0 + sin(clock * 0.9 + 0.6) * 1.5, 72, 52), Rect2(eye_now * 76, 124, 72, 52), tint)
			c.draw_texture_rect_region(PICTURE, Rect2(-130, -114, 260, 114), Rect2(0, 0, 260, 114), tint)
		if out <= 0.0: continue
		var x := 8.0 if side == 0 else 0.0
		limb(c, at, s, Vector2(74 + x, -14), 2.35 - stroke - (1.0 - out) * 0.9, Rect2(232, 124, 96, 40), Vector2(5, 13), dim)
		limb(c, at, s, Vector2(-82 + x, -12), 2.75 + stroke * 0.6, Rect2(332, 124, 60, 26), Vector2(4, 9), dim)
	c.draw_set_transform(Vector2.ZERO)

static func limb(c: CanvasItem, at: Vector2, s: Vector2, from: Vector2, angle: float, art: Rect2, root: Vector2, tint: Color) -> void:
	c.draw_set_transform_matrix(Transform2D(0.0, s, 0.0, at) * Transform2D(angle, Vector2(1, -1), 0.0, from))
	c.draw_texture_rect_region(PICTURE, Rect2(-root, art.size), art, tint)

static func portrait(c: CanvasItem, at: Vector2, k: float, clock: float, tint: Color) -> void:
	whole(c, at + Vector2(-18.0, 52.0) * k, k, 1.0, clock, 2 if fmod(clock, 6.0) > 0.2 else 1, 1.0, tint)
	if tint == Color.WHITE: glow_on(c, at + Vector2(-18.0, 52.0) * k, k, 1.0, clock, 1.0)

static func glow_on(c: CanvasItem, at: Vector2, k: float, way: float, clock: float, how: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2(k * (way if absf(way) > 0.12 else 0.12), k))
	for i: int in PATTERN: c.draw_texture_rect_region(PLATES, Rect2(-130, -114, 260, 120), Rect2(0, i * 120, 260, 120), Color(0.4, 1.0, 0.86, how * (0.34 + 0.16 * sin(clock * 1.2 - i * 0.5))))
	c.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var breath := 0.0
	if phase == HILL: breath = roundf(sin(fmod(clock, BREATH) / BREATH * TAU - 1.0) * 2.0)
	if phase == SWIMS and Quests.has("eggs", "WarmEgg1") and Quests.progress("eggs")[0] >= 3:            # its three
		for i in 3:
			var p := spot + Vector2(-facing * (250.0 + i * 74.0), 40.0 + sin(clock * 1.1 + i * 1.9) * 26.0)
			whole(self, p, 0.42, facing, clock * 2.6 + i, 2, 1.0)
	whole(self, spot + Vector2(0, breath), 2.0, facing, clock, eye, lift)
	if phase == SWIMS: return
	for i in 3: if left[i] > 0.0:
		var shake := Vector2(roundf(sin(clock * 60.0)) * 2.0, 0) if scraping == i else Vector2.ZERO
		var big: Vector2 = Vector2(108, 72) * (0.55 + 0.45 * left[i])
		draw_set_transform(CRUSTS[i] + Vector2(0, breath) + shake, [-0.75, 0.04, 0.8][i])
		draw_texture_rect_region(PICTURE, Rect2(-big.x / 2.0, -big.y * 0.62, big.x, big.y), Rect2(400 + (i % 2) * 58, 124, 54, 36))
		draw_set_transform(Vector2.ZERO)
	var down := clampf((t - 8.2) / 1.0, 0.0, 1.0) if phase == WAKING else 0.0
	for i in 66:                                             # sand and weed lying against it
		var x := -264.0 + i * 8.0
		var h := (10.0 + 34.0 * pow(absf(x) / 264.0, 3.0) + SideRoom.dice(i, 2.0) * 8.0) * (1.0 - down)
		draw_rect(Rect2(x, -roundf(h / 2.0) * 2.0 + 6.0, 8, h + 60.0), Color8(62, 76, 84))
		draw_rect(Rect2(x, -roundf(h / 2.0) * 2.0 + 6.0, 8, 4), Color8(84, 122, 108))
	if phase == HILL: for i in 9:
		var root := Vector2(-150.0 + i * 38.0, 0)
		root.y = -206.0 * pow(maxf(1.0 - pow(absf(root.x / 256.0), 2.5), 0.0), 0.62) + breath
		if i in [3, 4]: continue
		for k in 9 + (i * 5) % 7: draw_rect(Rect2((root + Vector2(sin(clock * 1.2 + i + k * 0.4) * k * 0.7, -k * 5.0)).snapped(Vector2(2, 2)), Vector2(4, 6)), Color8(58, 132, 98).lightened(k * 0.015))

func draw_light() -> void:
	if phase == SWIMS: glow_on(light, spot, 2.0, facing, clock, 1.0)
	elif phase == WAKING:
		glow_on(light, spot, 2.0, facing, clock, smoothstep(5.0, 7.0, t))
		if t < 8.0:                                          # the cleaners
			for i in 30:
				var goal := Vector2(cos(i * 2.1 + t * 1.5) * (90.0 + i * 5.0), -120.0 + sin(i * 1.3 + t * 2.0) * 86.0)
				var p := (Vector2(620 + i * 9, -420 - i % 7 * 22)).lerp(goal, smoothstep(0.0, 2.4 + i * 0.04, t)) + Vector2(-700, -200) * pow(maxf(t - 6.4, 0.0) / 1.6, 2.0)
				Shoal.fish(light, p, 2.0, Color8(180, 214, 232), sin(i * 2.1 + t * 1.5) < 0.0)
	if phase == HILL and wanted() and player and player.global_position.distance_to(global_position) < 620.0:
		for i in 3: if left[i] > 0.0:
			var r := Rect2(CRUSTS[i] + Vector2(-32, -62), Vector2(64, 8))
			if scraping == i:
				light.draw_rect(r.grow(2.0), PixelUI.BG)
				light.draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * (1.0 - left[i]) / 2.0) * 2.0, 8)), PixelUI.GOLD)
			else: mark(light, CRUSTS[i] + Vector2(0, -52), clock)

## The gold pointer over something a quest wants.
static func mark(c: CanvasItem, at: Vector2, clock: float) -> void:
	at = (at + Vector2(0, sin(clock * 3.0) * 3.0)).snapped(Vector2(2, 2))
	for i in 5: c.draw_rect(Rect2(at + Vector2(-10 + i * 2, i * 2), Vector2(20 - i * 4, 2)), PixelUI.GOLD)
func pointed() -> bool: return false
