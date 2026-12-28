class_name StarBowl extends QuestThing
## THE WORLD THAT BLINKS: a stone bowl of water by the builders' sundial. By night the sky lies in it. Most stars only
## twinkle; eleven go out completely, one after the other, as if something walked past them. Touch them in that order, and a
## line joins them.

const SIGN := [Vector2(-0.44, 0.60), Vector2(-0.46, 0.22), Vector2(-0.40, -0.18), Vector2(-0.24, -0.50), Vector2(0.02, -0.62), Vector2(0.27, -0.48), Vector2(0.41, -0.16), Vector2(0.45, 0.24), Vector2(0.43, 0.62), Vector2(0.10, 0.76), Vector2(0.13, -0.3)]
const STEP := 0.42             # from one star going out to the next
const REST := 1.5
const DARK := 0.55
const SIZE := Vector2(900, 500)
const HALF := Vector2(396, 200)
enum {OFF, LOOKS, SHOWN}
var phase := OFF
var round_ := 0.0              # where the darkness is on its round
var at := Vector2.ZERO
var found := 0
var others := []               # [where, how bright, its own beat, tint]
var ripples := []
var miss := 0.0
var t := 0.0
var layer: CanvasLayer
var view: Control
var title := "THE WORLD THAT BLINKS"
var hint: String:
	get: return "Turn the dial to night first. A star that only gets dim is just a star. Wait for the ones that go out."

func _ready() -> void:
	super()
	var r := RandomNumberGenerator.new()
	r.seed = 11
	while others.size() < 62:
		var p := Vector2(r.randf_range(-0.93, 0.93), r.randf_range(-0.92, 0.92))
		if p.length() > 0.93 or SIGN.any(func(s: Vector2) -> bool: return ((s - p) * HALF).length() < 34.0) or others.any(func(o: Array) -> bool: return ((o[0] - p) * HALF).length() < 24.0): continue
		others.append([p, r.randf_range(0.35, 1.0), r.randf_range(1.2, 3.6), [Color8(255, 240, 214), Color8(190, 224, 255), Color8(255, 206, 178)][r.randi() % 3]])

func sky() -> TimeOfDay: return get_tree().get_first_node_in_group("time_of_day") as TimeOfDay
func dark_now() -> float: return sky().amount(TimeOfDay.NIGHT) if sky() else 1.0
func place(p: Vector2) -> Vector2: return SIZE / 2.0 + Vector2(0, 6) + p * HALF
func whole() -> float: return SIGN.size() * STEP + REST
func out(i: int) -> bool: return round_ >= i * STEP and round_ < i * STEP + DARK

func advice() -> String:
	if dark_now() < 0.9: return "TURN THE DIAL UNTIL IT IS NIGHT"
	return "LOOK INTO THE WATER" if phase == OFF else ("STAR %d OF THE SIGN IS %s" % [found + 1, "LEFT" if SIGN[mini(found, 10)].x < at.x else "RIGHT"])

func use() -> void:
	if dark_now() < 0.9:
		MiningState.say(self, "Water, and the sky in it. Illari said to come *by night*. The dial could help with that.".replace("*", ""))
		return
	hold(true)
	phase = LOOKS
	found = 0
	at = Vector2(0, 0.3)
	round_ = -0.8
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.06, 0.72)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = Control.new()
	view.size = SIZE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	view.gui_input.connect(func(e: InputEvent) -> void:
		if phase != LOOKS: return
		if e is InputEventMouseMotion or e is InputEventMouseButton: at = ((e.position - place(Vector2.ZERO)) / HALF).limit_length(0.95)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: touch())
	layer.add_child(view)
	Sfx.play_part(self, "drip" if ResourceLoader.exists(Sfx.SOUNDS % "drip") else "activate", -18.0, 0.0, 1.0)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	phase = OFF

func leave() -> void:
	var done := phase == SHOWN
	dropped()
	hold(false)
	if done: Quests.collect(quest, name)

static func chime(i: int) -> AudioStreamWAV:
	var f: float = 440.0 * pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24][i] / 12.0)
	return ShipSfx.tone("star%d" % i, 1.1, func(s: float) -> float: return (sin(TAU * f * s) + 0.35 * sin(TAU * f * 2.76 * s) * exp(-s * 9.0)) * minf(s * 200.0, 1.0) * exp(-s * 4.0))

func touch() -> void:
	ripples.append([at, 0.0])
	if ((SIGN[found] - at) * HALF).length() < 26.0:
		Sfx.play(self, chime(found), -14.0)
		at = SIGN[found]
		found += 1
		if found == SIGN.size():
			phase = SHOWN
			t = 0.0
	else:
		miss = 0.6
		Sfx.play(self, ShipSfx.blip(220.0), -24.0)

func live(delta: float) -> void:
	miss = maxf(miss - delta, 0.0)
	for r: Array in ripples: r[1] += delta
	ripples = ripples.filter(func(r: Array) -> bool: return r[1] < 1.4)
	if not busy or layer == null: return
	view.position = ((get_viewport_rect().size - SIZE) / 2.0).round()
	view.queue_redraw()
	t += delta
	round_ += delta
	if round_ > whole(): round_ = 0.0
	if phase == LOOKS:
		var push := Vector2(AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT), AstraBeacon.pressed(KEY_S, KEY_DOWN) - AstraBeacon.pressed(KEY_W, KEY_UP))
		at = (at + push * 300.0 * delta / HALF).limit_length(0.95)

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or (phase == SHOWN and t > 1.5 and event.is_action_pressed("interact")): leave()
	elif phase == LOOKS and event.physical_keycode in [KEY_F, KEY_SPACE, KEY_ENTER]: touch()
	elif phase == LOOKS and event.physical_keycode == KEY_T: found = 0

# ---------------------------------------------------------------- the bowl
func _draw() -> void:
	var night := dark_now()
	for q: Array in [[-14, -30, 28, 30, 1], [-22, -6, 44, 6, 1], [-52, -48, 104, 10, 2], [-46, -38, 92, 8, 1], [-36, -30, 72, 6, 0], [-24, -24, 48, 4, 0]]:
		var c: Color = [Color8(74, 80, 92), Color8(104, 110, 122), Color8(136, 142, 150)][q[4]]
		draw_rect(Rect2(q[0] - 2, q[1] - 2, q[2] + 4, q[3] + 4), Color8(30, 34, 46)); draw_rect(Rect2(q[0], q[1], q[2], q[3]), c); draw_rect(Rect2(q[0], q[1], q[2], 2), c.lightened(0.25))
	for q: Array in [[-10, -26, 20, 2], [-10, -14, 20, 2], [-10, -26, 2, 14], [8, -26, 2, 14], [-2, -21, 4, 4]]: draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color(0.5, 1.0, 0.92, 0.25 + 0.7 * night))
	for q: Array in [[-48, -30, 6, 4], [30, -44, 10, 4], [-30, -36, 14, 2], [16, -8, 8, 4]]: draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color8(64, 134, 96))
	draw_rect(Rect2(-46, -50, 92, 4), Color8(110, 196, 214).lerp(Color8(22, 34, 78), night))
	for i in 7: if night > 0.4 and fposmod(clock * 0.7 + i * 0.37, 1.0) > 0.25: draw_rect(Rect2(-40 + i * 13, -50 + i % 2 * 2, 2, 2), Color8(255, 244, 214))
	if night > 0.4: for k in 4: draw_rect(Rect2(-40 + k * 8, -58 - k * 12, 80 - k * 16, 12), Color(0.5, 0.8, 1.0, 0.1 - k * 0.022))
	if gone(): draw_rect(Rect2(-14, -70, 28, 4), PixelUI.GOOD)

# ---------------------------------------------------------------- the sky in the water
func star(p: Vector2, big: float, c: Color) -> void:
	p = p.snapped(Vector2(2, 2))
	view.draw_rect(Rect2(p - Vector2(1, 1) * big, Vector2(2, 2) * big), c)
	if big > 1.4:
		var a := roundf(big * 2.6)
		view.draw_rect(Rect2(p - Vector2(a, 1), Vector2(a * 2, 2)), Color(c, c.a * 0.6)); view.draw_rect(Rect2(p - Vector2(1, a), Vector2(2, a * 2)), Color(c, c.a * 0.6))

func draw_view() -> void:
	var v := view
	var mid := place(Vector2.ZERO)
	var rows := int((HALF.y + 44.0) * 2.0 / 8.0)
	for k in rows:                                        # the stone rim, then the water, in steps
		var y := -HALF.y - 44.0 + k * 8.0 + 4.0
		var w := snappedf((HALF.x + 46.0) * sqrt(maxf(1.0 - pow(y / (HALF.y + 46.0), 2.0), 0.0)), 8.0)
		v.draw_rect(Rect2(mid.x - w, mid.y + y - 4, w * 2.0, 8), Color8(34, 38, 52)); v.draw_rect(Rect2(mid.x - w + 6, mid.y + y - 4, w * 2.0 - 12, 8), Color8(96, 104, 120).lerp(Color8(62, 68, 86), k / float(rows)))
		if k == 1: v.draw_rect(Rect2(mid.x - w + 6, mid.y + y - 4, w * 2.0 - 12, 4), Color8(150, 160, 172))
	for k in 40:                                          # blocks of the rim, moss, small signs
		var a := k * TAU / 40.0
		var p := (mid + Vector2(cos(a) * (HALF.x + 24.0), sin(a) * (HALF.y + 24.0))).snapped(Vector2(2, 2))
		v.draw_rect(Rect2(p - Vector2(2, 14), Vector2(4, 28)), Color8(50, 56, 72))
		if k % 5 == 2: v.draw_rect(Rect2(p + Vector2(8, -6), Vector2(12, 12)), Color(0.45, 0.95, 0.88, 0.35 + 0.65 * float(phase == SHOWN or found * 8 > k * 2.2) * (0.6 + 0.4 * sin(clock * 3.0 + k)))); v.draw_rect(Rect2(p + Vector2(12, -2), Vector2(4, 4)), Color8(50, 56, 72))
		if k % 7 == 3: v.draw_rect(Rect2(p + Vector2(-16, 6), Vector2(22, 6)), Color8(58, 118, 92)); v.draw_rect(Rect2(p + Vector2(-10, 12), Vector2(10, 4)), Color8(40, 90, 78))
	for k in int(HALF.y * 2.0 / 8.0):
		var y := -HALF.y + k * 8.0 + 4.0
		var w := snappedf(HALF.x * sqrt(maxf(1.0 - pow(y / HALF.y, 2.0), 0.0)), 8.0)
		var u := k / (HALF.y / 4.0)
		v.draw_rect(Rect2(mid.x - w - 6, mid.y + y - 4, w * 2.0 + 12, 8), Color8(18, 22, 38))
		v.draw_rect(Rect2(mid.x - w, mid.y + y - 4, w * 2.0, 8), Color8(12, 16, 46).lerp(Color8(26, 52, 96), u))
		var peak := maxf(0.0, 1.0 - k / 9.0)              # hills upside down at the far rim, trees at the near one
		for i in int(w * 2.0 / 12.0):
			var x := -w + i * 12.0
			var h := 30.0 + 26.0 * absf(sin(x * 0.013 + 0.6)) + 12.0 * sin(x * 0.041)
			if peak > 0.0 and (y + HALF.y) < h * 0.95: v.draw_rect(Rect2(mid.x + x, mid.y + y - 4, 12, 8), Color8(8, 24, 48))
			if HALF.y - y < 18.0 + 26.0 * SideRoom.dice(floorf(x / 24.0), 2.0) * (1.0 - absf(fposmod(x, 24.0) - 12.0) / 24.0): v.draw_rect(Rect2(mid.x + x, mid.y + y - 4, 12, 8), Color8(8, 34, 50))
	for i in 46:                                          # the milky band across it
		var p := Vector2(-0.8 + i * 0.036, 0.34 - i * 0.016 + 0.07 * sin(i * 0.9))
		if p.length() < 0.86: v.draw_rect(Rect2((mid + p * HALF).snapped(Vector2(4, 4)), Vector2(28, 12)), Color(0.55, 0.6, 1.0, 0.045 + 0.02 * sin(clock + i)))
	var wave := func(p: Vector2) -> Vector2: return Vector2(sin(clock * 1.4 + p.y * 9.0) * 1.6, 0)
	for o: Array in others:
		var glow: float = o[1] * (0.72 + 0.28 * sin(clock * TAU / o[2] + o[0].x * 20.0))
		star(place(o[0]) + wave.call(o[0]), 1.0 if o[1] < 0.75 else 2.0, Color(o[3], glow))
	for i in SIGN.size():
		var p: Vector2 = place(SIGN[i]) + wave.call(SIGN[i])
		if i < found:
			if i > 0:
				var from: Vector2 = place(SIGN[i - 1])
				var n := int(from.distance_to(p) / 8.0)
				for k in n: v.draw_rect(Rect2(from.lerp(p, k / float(n)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(0.55, 1.0, 0.92, 0.5 + 0.35 * sin(clock * 4.0 - (i * 6 + k) * 0.35)))
			star(p, 3.0, Color8(180, 255, 238))
		elif not out(i): star(p, 2.0, Color(1.0, 0.95, 0.84, 0.82 + 0.18 * sin(clock * 2.2 + i * 2.0)))
	for r: Array in ripples: for k in 28:
		var a := k * TAU / 28.0
		for ring in 2: v.draw_rect(Rect2((place(r[0]) + Vector2(cos(a), sin(a) * 0.6) * (r[1] * 70.0 - ring * 14.0)).snapped(Vector2(2, 2)), Vector2(4, 2)), Color(0.8, 0.95, 1.0, maxf(0.55 - r[1] * 0.4, 0.0) if r[1] * 70.0 > ring * 14.0 else 0.0))
	for i in 5: v.draw_rect(Rect2(mid + Vector2(-260 + i * 120 + sin(clock * 0.5 + i) * 20.0, -90 + i * 57 % 210), Vector2(46, 2)), Color(0.8, 0.92, 1.0, 0.07))
	if phase == LOOKS:
		var p := place(at).round()
		var c := PixelUI.BAD if miss > 0.0 else PixelUI.GOLD
		for k in 4:
			var d := Vector2.from_angle(k * PI / 2.0 + PI / 4.0).round()
			v.draw_rect(Rect2(p + d * 16.0 - Vector2(1, 1) + Vector2(minf(-d.x * 8.0, 0.0), 0), Vector2(9, 2)), c); v.draw_rect(Rect2(p + d * 16.0 - Vector2(1, 1) + Vector2(0, minf(-d.y * 8.0, 0.0)), Vector2(2, 9)), c)
	for i in SIGN.size(): v.draw_rect(Rect2(SIZE.x / 2.0 - 88 + i * 16, -16, 10, 10), PixelUI.GOLD if i < found else Color(1, 1, 1, 0.18))
	var said := "WASD  MOVE      F  TOUCH A STAR      T  START AGAIN      ESC  LEAVE" if phase == LOOKS else "ELEVEN STARS, ONE LINE.  LOOK AT IT WELL      F  GO ON"
	var w := TalkBox.wide_of(said, 20)
	v.draw_rect(Rect2(roundf((SIZE.x - w) / 2.0) - 12, SIZE.y - 2, w + 24, 30), PixelUI.BG)
	v.draw_string(PixelUI.font(), Vector2(roundf((SIZE.x - w) / 2.0), SIZE.y + 20), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEXT if phase == LOOKS else PixelUI.GOLD)
