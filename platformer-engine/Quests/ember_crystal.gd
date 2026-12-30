class_name EmberCrystal extends QuestThing
## SPARE PARTS: a crystal to drill out whole. A needle swings across the drill's gauge: press F while it is in the green,
## three times. Each time it swings faster and the green is smaller; a miss loses one step. ESC puts the drill away.
## EASY is only that. HOT: every stroke heats it, and too hot it flares up and loses a step: give it time to cool.
## HANGS: it hangs from the roof. The drill at the foot shakes it loose, and it goes the way the small stones go that
## come down first; the cart has to stand where it lands.

enum Kind {EASY, HOT, HANGS}
@export var kind := Kind.EASY

const WIDTH := 132.0
const ZONES := [44.0, 34.0, 26.0]
const SPEEDS := [0.95, 1.2, 1.5]          # swings across, a second

var hits := 0
var zone := 0.0                    # where the green starts
var needle := 0.0
var way := 1.0
var shake := 0.0
var flash := 0.0
var bad := false
var gauge: Node2D
var heat := 0.0                    # HOT: 1 is too much
var flare := 0.0
const HIGH := 232.0                # HANGS: how high up, the two ledges it hits, and where it comes down
const WAY_DOWN := [Vector2(0, -HIGH), Vector2(6, -164), Vector2(-74, -96), Vector2(118, 0)]
const TIMES := [0.0, 0.34, 0.72, 1.3]
const RAIL := Vector2(-190, 190)
var cart := -150.0
var falls: Array[Array] = []       # what is on its way down: [seconds, is it the crystal]
var broken := 0.0                  # it shattered: until the next one has grown
var rolling := 0.0

func _ready() -> void:
	super()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	gauge = Node2D.new()
	gauge.draw.connect(draw_gauge)
	gauge.z_index = 8
	var holder := get_node_or_null(prompt_layer) if not prompt_layer.is_empty() else null
	(holder if holder else self).add_child.call_deferred(gauge)

func shy() -> bool: return true
func near() -> bool: return super() and broken <= 0.0 and falls.is_empty()

func use() -> void:
	hold(true)
	heat = 0.0
	hits = 0
	needle = 0.0
	way = 1.0
	aim()
	Sfx.play_part(self, "activate", -14.0)

func aim() -> void: zone = roundf(randf_range(10.0, WIDTH - ZONES[hits] - 10.0))

func live(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * 4.0)
	flash = move_toward(flash, 0.0, delta * 3.0)
	gauge.global_position = global_position + Vector2(-WIDTH / 2.0, -118.0)
	gauge.visible = busy
	match kind:
		Kind.HOT:
			heat = maxf(heat - delta * 0.2, 0.0)
			flare = maxf(flare - delta, 0.0)
		Kind.HANGS: hangs(delta)
	if not busy: return
	needle += way * SPEEDS[hits] * WIDTH * delta
	if needle > WIDTH or needle < 0.0:
		way = -way
		needle = clampf(needle, 0.0, WIDTH)
	gauge.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not busy: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hold(false)
	elif event.is_action_pressed("interact") and not event.is_echo() and clock > 0.0:
		get_viewport().set_input_as_handled()
		strike()

func strike() -> void:
	if flare > 0.0: return
	if kind == Kind.HOT:
		heat += 0.42
		if heat >= 1.0:
			flare = 1.4
			hits = maxi(hits - 1, 0)
			flash = 1.0
			bad = true
			Sfx.play_part(self, "pickaxe", -14.0, 0.0, 0.5, 0.5)
			Puff.burst(get_parent(), global_position + Vector2(0, -26), Vector2(14, 14), 22, Color8(255, 226, 150), 0.9, Vector2(60, 200), 180.0, 60.0, Vector2(2, 5), 0.9)
			aim()
			return
	flash = 1.0
	shake = 1.0
	bad = needle < zone - 2.0 or needle > zone + ZONES[hits] + 2.0
	if bad:
		hits = maxi(hits - 1, 0)
		Sfx.play_part(self, "pickaxe", -14.0, 0.0, 0.5, 0.6)
		aim()
		return
	hits += 1
	if kind == Kind.HANGS: falls.append([0.0, hits == 3])
	Sfx.play_part(self, "pickaxe", -8.0, 0.0, 0.7, 1.0 + 0.15 * hits)
	Puff.burst(get_parent(), global_position + Vector2(0, -20), Vector2(10, 8), 10, Color8(255, 160, 70), 0.6, Vector2(60, 170), 70.0, 400.0, Vector2(2, 4), 0.9)
	if hits < 3:
		aim()
		return
	hold(false)
	if kind != Kind.HANGS: got()

func got() -> void:
	Quests.collect(quest, name)
	MiningState.pop(self, prompt_layer, global_position + Vector2(0, -60), "+1 EMBER CRYSTAL", Color8(255, 190, 110))

## The cart, which the cadet pushes by walking into it, and what comes down.
func hangs(delta: float) -> void:
	broken = maxf(broken - delta, 0.0)
	var x := player.global_position.x - global_position.x
	var side := cart - x
	rolling = 0.0
	if not busy and player.is_on_floor() and absf(player.global_position.y - global_position.y) < 40.0 and absf(side) < 44.0 and player.velocity.x * side > 0.0 and absf(player.velocity.x) > 30.0:
		var was := cart
		player.velocity.x = clampf(player.velocity.x, -95.0, 95.0)      # it's heavy
		cart = clampf(x + signf(side) * 44.0, RAIL.x, RAIL.y)
		rolling = cart - was
		if fmod(clock, 0.3) < delta and rolling != 0.0: Sfx.play_part(self, "pickaxe", -30.0, 0.0, 0.15, 0.5)
	for f in falls: f[0] += delta
	if falls.is_empty() or falls[0][0] < TIMES[3]: return
	var last: Array = falls.pop_front()
	var in_cart: bool = absf(cart - WAY_DOWN[3].x) < 28.0
	var at := global_position + Vector2(WAY_DOWN[3].x, -22.0 if in_cart else -4.0)
	if not last[1]: Puff.burst(get_parent(), at, Vector2(6, 2), 6, Color8(170, 130, 116), 0.8, Vector2(20, 70), 80.0, 200.0, Vector2(2, 4), 0.5)
	elif in_cart: got()
	else:
		broken = 3.0
		Sfx.play_part(self, "pickaxe", -8.0, 0.0, 0.7, 1.7)
		Puff.burst(get_parent(), at, Vector2(10, 4), 26, Color8(255, 160, 70), 1.0, Vector2(60, 200), 120.0, 300.0, Vector2(2, 5), 0.9)
		MiningState.say(self, "It broke. Something has to catch it.")

## Where something is that fell off so long ago.
static func falling(t: float) -> Vector2:
	for i in 3: if t < TIMES[i + 1]:
		var u: float = (t - TIMES[i]) / (TIMES[i + 1] - TIMES[i])
		var a: Vector2 = WAY_DOWN[i]
		var b: Vector2 = WAY_DOWN[i + 1]
		var hop := 0.0 if i == 0 else 22.0
		return Vector2(lerpf(a.x, b.x, u), lerpf(a.y, b.y, u * u if i == 0 else u * (0.4 + 0.6 * u)) - hop * sin(PI * u))
	return WAY_DOWN[3]

func draw_gauge() -> void:
	var box := Rect2(-10, -12, WIDTH + 20.0, 50.0 if kind != Kind.HOT else 68.0)
	if kind == Kind.HOT: gauge.position.y -= 18.0
	gauge.draw_rect(box, PixelUI.BG)
	gauge.draw_rect(box, (PixelUI.BAD if bad else PixelUI.GOOD) if flash > 0.0 else PixelUI.BORDER, false, 2.0)
	gauge.draw_rect(Rect2(0, 0, WIDTH, 12), PixelUI.BORDER_DIM)
	gauge.draw_rect(Rect2(zone, 0, ZONES[mini(hits, 2)], 12), PixelUI.GOOD)
	gauge.draw_rect(Rect2(roundf(needle / 2.0) * 2.0 - 2.0, -4, 4, 20), PixelUI.TEXT)
	for i in 3: gauge.draw_rect(Rect2(i * 14, 22, 10, 8), PixelUI.GOLD if i < hits else PixelUI.BORDER_DIM)
	if kind == Kind.HOT:
		gauge.draw_rect(Rect2(0, 40, WIDTH, 8), PixelUI.BORDER_DIM)
		gauge.draw_rect(Rect2(WIDTH * 0.58, 40, WIDTH * 0.42, 8), Color(PixelUI.BAD, 0.35))
		gauge.draw_rect(Rect2(0, 40, roundf(WIDTH * clampf(heat, 0.0, 1.0)), 8), Color8(255, 190, 90).lerp(Color8(255, 84, 60), heat))
	gauge.draw_string(PixelUI.font(), Vector2(56, 31), "TOO HOT!" if flare > 0.0 else "F  DRILL", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT)

func _draw() -> void:
	if kind == Kind.HANGS:
		draw_hanging()
		return
	if kind == Kind.HOT and heat > 0.05 and not gone():
		for q: Array in [[96, 60], [74, 80], [50, 96]]: draw_rect(Rect2(-q[0] / 2.0, -26 - q[1] / 2.0, q[0], q[1]), Color(1.0, 0.3, 0.1, 0.13 * heat))
	var off := roundf(sin(clock * 70.0) * shake) * 2.0
	if not gone():
		var a := 0.05 + 0.03 * sin(clock * 2.0)
		for q: Array in [[68, 40], [52, 56], [36, 66]]: draw_rect(Rect2(-q[0] / 2.0, -26 - q[1] / 2.0, q[0], q[1]), Color(1.0, 0.5, 0.2, a))
	part(Vector2(-26 + off, -54), Rect2(26 if gone() else 0, 0, 26, 28))
	if kind == Kind.HOT and not gone() and heat > 0.05: part(Vector2(-26 + off, -54), Rect2(0, 0, 26, 28), false, Color(3.0, 2.2, 1.6, minf(heat, 1.0) * 0.6))
	if not gone() and fmod(clock + position.x, 2.6) < 0.22: draw_rect(Rect2(-4 + off, -44, 2, 8), Color(1, 1, 0.9))

func rock(x: float, y: float, w: float, h: float) -> void:
	draw_rect(Rect2(x, y, w, h), Color8(58, 38, 44))
	draw_rect(Rect2(x, y, w, 4), Color8(126, 82, 74))
	draw_rect(Rect2(x + 4, y + h * 0.5, w * 0.35, 2), Color8(40, 26, 34))

## The stone it hangs from, the ledges, the rails and the cart.
func draw_hanging() -> void:
	var off := roundf(sin(clock * 70.0) * shake) * 2.0
	for q: Array in [[-46, -26, 92, 14], [-34, -14, 68, 12], [-22, -4, 44, 10], [-12, 4, 26, 8]]:
		draw_rect(Rect2(q[0], -HIGH - 34 + q[1], q[2], q[3]), Color8(58, 38, 44))
		draw_rect(Rect2(q[0] + 4, -HIGH - 34 + q[1], q[2] * 0.4, 2), Color8(104, 68, 66))
	for q: Array in [[Vector2(-6, -160), -1.0], [Vector2(-86, -92), 1.0]]:                # two ledges that slope
		var at: Vector2 = q[0]
		for k in 7:
			rock(at.x - 18 + k * 8, at.y + roundf(k * q[1]) * 2.0 + (12.0 if q[1] < 0.0 else 0.0), 8, 16 - absi(k - 3) * 2)
	var foot := Rect2(-18, -30, 36, 30)                                  # where the drill goes in, and the crack up from it
	rock(foot.position.x, foot.position.y, foot.size.x, foot.size.y)
	for k in 9: draw_rect(Rect2(-2 + (k * 7) % 5 * 2 - 4 + off, -34 - k * 23, 2, 16), Color(1.0, 0.55, 0.25, 0.2 + 0.2 * hits))
	for x in range(int(RAIL.x) - 30, int(RAIL.y) + 30, 16): draw_rect(Rect2(x, -2, 8, 6), Color8(74, 50, 44))
	draw_rect(Rect2(RAIL.x - 34, -4, RAIL.y - RAIL.x + 68, 2), Color8(150, 128, 126))
	for s: float in [RAIL.x - 36.0, RAIL.y + 30.0]: draw_rect(Rect2(s, -14, 6, 14), Color8(110, 78, 66))
	var c := roundf(cart / 2.0) * 2.0                                    # a cart full of moss
	for q: Array in [[-22, -28, 44, 20, Color8(52, 44, 58)], [-20, -26, 40, 16, Color8(112, 84, 78)], [-20, -26, 40, 2, Color8(170, 130, 112)], [-20, -18, 40, 2, Color8(80, 58, 62)], [-24, -30, 48, 4, Color8(86, 72, 84)], [-18, -34, 36, 6, Color8(70, 150, 104)], [-12, -38, 10, 4, Color8(96, 184, 122)], [4, -38, 8, 4, Color8(96, 184, 122)]]: draw_rect(Rect2(c + q[0], q[1], q[2], q[3]), q[4])
	for x: float in [-14.0, 6.0]:
		draw_rect(Rect2(c + x, -10, 10, 8), Color8(36, 30, 44))
		draw_rect(Rect2(c + x + (2.0 if int(cart / 6.0) % 2 else 6.0), -8, 2, 2), Color8(150, 128, 126))
	for f in falls:
		var p := falling(f[0]).snapped(Vector2(2, 2))
		if f[1]: part(p + Vector2(-14, -26), Rect2(0, 0, 26, 28), false, Color.WHITE, 1.0)
		else: draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 6)), Color8(196, 140, 116))
	if gone(): draw_rect(Rect2(c - 6, -44, 12, 8), Color8(255, 160, 70))
	if gone() or broken > 0.0 or falls.any(func(f: Array) -> bool: return f[1]): return
	for q: Array in [[68, 40], [52, 56], [36, 66]]: draw_rect(Rect2(-q[0] / 2.0, -HIGH + 6 - q[1] / 2.0, q[0], q[1]), Color(1.0, 0.5, 0.2, 0.06 + 0.03 * sin(clock * 2.0)))
	draw_set_transform(Vector2(off, -HIGH - 24), 0.0, Vector2(1, -1))      # it grew upside down
	part(Vector2(-26, -54), Rect2(0, 0, 26, 28))
	draw_set_transform(Vector2.ZERO)
