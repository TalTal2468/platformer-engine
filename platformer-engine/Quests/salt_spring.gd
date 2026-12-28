class_name SaltSpring extends QuestThing
## THE SALT IN ITS BONES, on TRITUS: an old spring in a builders' basin, breathing salt water in beats, long and short. The
## cadet keeps time with it (F held as long as it blows); the suit lays that beside the fish's plates. One of the three is
## its spring, with the empty cradles beside it. Air comes up with the water.

@export var beats: Array[int] = [1, 0, 0, 1, 1, 0]
const LONG := 1.1
const SHORT := 0.4
const GAP := 0.55
const REST := 2.2
enum {IDLE, WAITS, KEEPS, SHOWS}
var phase := IDLE
var t := 0.0                                            # in the round it is on
var held := 0.0
var got: Array[int] = []
var bars := []                                          # when it blew or F was held: [0 or 1, from, to]
var said := ""
var right := false
var was_blowing := false
var ocean: Ocean
var layer: CanvasLayer
var view: Control
var glow: Node2D                                        # what shines, down where it is dark
var drops := []                                         # [where, speed, age, big]
var title := "THE SALT SPRING"
var hint := "Hold F for as long as it blows. Then see whether it is the beat of the plates."

func advice() -> String: return "HOLD F WHILE IT BLOWS" if busy else "KEEP TIME WITH IT"
func gone() -> bool: return Quests.flags.has("salt_spring")
func wanted() -> bool: return Quests.active(quest) and Quests.flags.has("salt_read") and not gone()
func own() -> bool: return beats == Array(Saltplate.PATTERN)
func length() -> float: return beats.reduce(func(sum: float, b: int) -> float: return sum + (LONG if b == 1 else SHORT) + GAP, 0.0)
## Which beat it is blowing now, or -1.
func blowing() -> int:
	var at := 0.0
	for i in beats.size():
		var l := LONG if beats[i] == 1 else SHORT
		if t >= at and t < at + l: return i
		at += l + GAP
	return -1

static func note(long: bool) -> AudioStreamWAV:
	var last := LONG if long else SHORT
	return ShipSfx.tone("spring_long" if long else "spring_short", last + 0.25, func(s: float) -> float:
		var f := 196.0 if long else 262.0
		return (sin(TAU * f * s) + 0.4 * sin(TAU * f * 2.01 * s) + 0.12 * sin(TAU * f * 3.0 * s)) * minf(s * 14.0, 1.0) * clampf((last + 0.25 - s) * 5.0, 0.0, 1.0) * 0.7)

func _ready() -> void:
	super()
	glow = Node2D.new()
	glow.material = SideRoom.unshaded()
	glow.draw.connect(draw_glow)
	add_child(glow)
	for i in name.length(): t += i * 0.7

func live(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	t += delta
	glow.queue_redraw()
	var b := blowing()
	var near_by := player.global_position.distance_to(global_position) < 620.0
	if b >= 0 and not was_blowing and near_by and phase != SHOWS: Sfx.play(self, note(beats[b] == 1), -15.0 if busy else -21.0)
	was_blowing = b >= 0
	if b >= 0 and randf() < delta * 60.0:
		drops.append([Vector2(randf_range(-10, 10), -40), Vector2(randf_range(-14, 14), randf_range(-190, -120)), 0.0, [2, 4, 4, 6].pick_random()])
	for d: Array in drops:
		d[0] += d[1] * delta
		d[1] = d[1] * (1.0 - 0.7 * delta) + Vector2(sin(clock * 3.0 + d[0].y * 0.05) * 30.0 * delta, 0)
		d[2] += delta
	drops = drops.filter(func(d: Array) -> bool: return d[2] < 2.2)
	if ocean and (busy or (absf(player.global_position.x - global_position.x) < 46.0 and absf(player.global_position.y - global_position.y) < 190.0)):
		ocean.sheltered = 1.5
		ocean.breathe(Ocean.AIR * 0.4 * delta)
	if busy: keep(delta, b)
	elif t > length() + REST: t = 0.0

func use() -> void:
	hold(true)
	phase = WAITS
	t = length() + REST - 1.6
	said = "GET READY"
	bars = []
	got = []
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.size = Vector2(820, 214)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	layer.add_child(view)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	phase = IDLE

func leave() -> void:
	dropped()
	hold(false)
	key_was_down = true                                 # (the same press must not begin it again)

func keep(delta: float, b: int) -> void:
	player.velocity = Vector2.ZERO
	var size := get_viewport_rect().size
	view.position = Vector2((size.x - view.size.x) / 2.0, size.y - view.size.y - 10.0).round()
	view.queue_redraw()
	var down := Input.is_action_pressed("interact")
	match phase:
		WAITS:
			if t < length() + REST: return
			t = 0.0
			phase = KEEPS
			bars = []
			got = []
			held = 0.0
			said = "HOLD F WHILE IT BLOWS"
		KEEPS:
			if b >= 0:
				if bars.is_empty() or not bars.any(func(q: Array) -> bool: return q[0] == 0 and q[3] == b): bars.append([0, t, t, b])
				for q: Array in bars: if q[0] == 0 and q[3] == b: q[2] = t
			if down:
				if held == 0.0: bars.append([1, t, t, got.size()])
				held += delta
				for q: Array in bars: if q[0] == 1 and q[3] == got.size(): q[2] = t
			elif held > 0.0:
				got.append(1 if held > (LONG + SHORT) / 2.0 else 0)
				held = 0.0
			if t < length() + 0.5 or down: return
			if got != beats:
				phase = WAITS
				t = length() + REST - 1.8
				said = "NOT QUITE ITS BEAT. ONCE MORE"
				Sfx.play(self, ShipSfx.blip(240.0), -18.0)
				return
			phase = SHOWS
			right = own()
			said = "THE SAME, BEAT FOR BEAT" if right else "NOT THE BEAT OF THE PLATES"
			if right: Sfx.play_part(self, "start_chime", -14.0)
			else: Sfx.play(self, ShipSfx.blip(300.0), -18.0)

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	if event.is_action_pressed("ui_cancel") or (phase == SHOWS and event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		var found := phase == SHOWS and right
		var other := phase == SHOWS and not right
		leave()
		if found:
			Quests.flag("salt_spring")
			MiningState.say(self, "This is it. And those hollows... they're cradles. Three of them, just the size of an egg. Somebody carried them away, very carefully.")
		elif other: MiningState.say(self, "It beats, but not like the plates do. There must be another spring. Deeper, maybe.")

func draw_view() -> void:
	var v := view
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.02, 0.06, 0.09, 0.94))
	v.draw_rect(Rect2(Vector2.ZERO, v.size), QuestConsole.EDGE if phase != SHOWS else (PixelUI.GOOD if right else PixelUI.BAD), false, 2.0)
	var words := func(at: Vector2, text: String, tint: Color) -> void: v.draw_string(PixelUI.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint)
	words.call(Vector2(22, 34), said, PixelUI.GOLD if phase != SHOWS else (PixelUI.GOOD if right else PixelUI.BAD))
	words.call(Vector2(22, 72), "ITS PLATES", PixelUI.TEXT_DIM)
	Saltplate.row(v, Vector2(190, 54), Saltplate.PATTERN, Color8(120, 206, 226))
	words.call(Vector2(22, 112), "SPRING", PixelUI.TEXT_DIM)
	if phase != SHOWS: words.call(Vector2(22, 148), "YOU", PixelUI.TEXT_DIM)
	else:
		Saltplate.row(v, Vector2(190, 94), beats, Color8(150, 230, 200))
		var x := 190.0
		for i in beats.size():
			var w := 52.0 if beats[i] == 1 else 18.0
			if beats[i] != Saltplate.PATTERN[i]: v.draw_rect(Rect2(x, 122, w, 4), PixelUI.BAD)
			x += w + 12.0
		words.call(Vector2(22, 198), "F  DONE", PixelUI.TEAL)
		return
	var long := 600.0 / (length() + 0.5)
	v.draw_rect(Rect2(190, 94, 600, 22), Color(1, 1, 1, 0.05))
	v.draw_rect(Rect2(190, 130, 600, 22), Color(1, 1, 1, 0.05))
	for q: Array in bars: v.draw_rect(Rect2(190 + q[1] * long, 94 if q[0] == 0 else 130, maxf((q[2] - q[1]) * long, 4.0), 22), Color8(150, 230, 200) if q[0] == 0 else PixelUI.GOLD)
	if phase == KEEPS: v.draw_rect(Rect2(190 + t * long, 90, 2, 66), Color.WHITE)
	words.call(Vector2(22, 198), "HOLD F  AS LONG AS IT BLOWS      ESC  LEAVE", PixelUI.TEAL)

# ---------------------------------------------------------------- how it looks
const STONE := [Color8(70, 96, 108), Color8(96, 126, 134), Color8(134, 164, 164)]
const SALT := [Color8(226, 240, 240), Color8(180, 214, 222), Color8(140, 184, 200)]
func _draw() -> void:
	if own():                                            # three cradles, and what is left of the shells
		for i in 3:
			var x := 74 + i * 38
			draw_rect(Rect2(x - 2, -14, 32, 26), Color8(26, 36, 46))
			for q: Rect2 in [Rect2(0, -12, 28, 24), Rect2(2, -16, 4, 6), Rect2(22, -16, 4, 6)]: draw_rect(Rect2(q.position + Vector2(x, 0), q.size), STONE[1])
			draw_rect(Rect2(x, -12, 28, 2), STONE[2])
			draw_rect(Rect2(x + 6, -12, 16, 8), Color8(22, 32, 44))
			draw_rect(Rect2(x + 8, -6, 12, 2), Color8(120, 206, 226, 160))
			if i != 1: for q: Vector2 in [Vector2(8, -10), Vector2(16, -8)]: draw_rect(Rect2(q + Vector2(x, 0), Vector2(4, 4)), SALT[0])
	for r: Array in [[-46, -10, 92, 34, 0], [-42, -12, 84, 20, 1], [-34, -26, 68, 16, 0], [-32, -28, 64, 14, 1]]:
		draw_rect(Rect2(r[0], r[1], r[2], r[3]), STONE[r[4]])
		if r[4] == 1: draw_rect(Rect2(r[0], r[1], r[2], 2), STONE[2])
	for x: int in [-30, -14, 2, 18]: draw_rect(Rect2(x, -26, 2, 12), STONE[0])
	draw_rect(Rect2(-14, -34, 28, 8), Color8(20, 34, 46))
	for q: Array in [[-38, -34, 8, 10, 1], [-34, -42, 6, 14, 0], [-26, -36, 8, 10, 1], [16, -36, 8, 10, 1], [22, -46, 6, 18, 0], [28, -38, 8, 12, 1], [36, -20, 6, 8, 2], [-46, -18, 6, 8, 2]]:      # what the salt has built
		draw_rect(Rect2(q[0], q[1], q[2], q[3]), SALT[q[4]])
		draw_rect(Rect2(q[0], q[1], 2, q[3]), SALT[0])
		draw_rect(Rect2(q[0] + q[2] - 2, q[1] + 4, 2, q[3] - 4), SALT[2])

func draw_glow() -> void:
	var b := blowing()
	var lit := 1.0 if b >= 0 else 0.25
	for i in 3: glow.draw_rect(Rect2(-22 + i * 16, -8, 12 if i != 1 else 6, 4), Color(0.45, 0.95, 0.95, 0.35 + 0.6 * lit))      # signs that light with it
	glow.draw_rect(Rect2(-10, -32, 20, 4), Color(0.6, 0.95, 1.0, 0.3 + 0.6 * lit))
	for q: Array in [[-34, -42], [22, -46], [-26, -36], [28, -38]]: glow.draw_rect(Rect2(q[0], q[1], 4, 4), Color(0.8, 1.0, 1.0, 0.25 + 0.3 * lit))
	if own(): for i in 3:                                # what is left in the cradles
		var x := 74 + i * 38
		glow.draw_rect(Rect2(x, -12, 28, 2), Color8(134, 176, 180, 190))
		glow.draw_rect(Rect2(x + 8, -6, 12, 2), Color(0.5, 0.9, 1.0, 0.5 + 0.2 * sin(clock * 1.4 + i)))
		if i != 1: for q: Vector2 in [Vector2(6, -8), Vector2(18, -10)]: glow.draw_rect(Rect2(q + Vector2(x, 0), Vector2(4, 4)), Color(0.9, 1.0, 1.0, 0.8))
	if b >= 0:
		var high := 96.0
		for i in 12:
			var w := 18.0 + i * 1.6 + 4.0 * sin(clock * 9.0 + i)
			glow.draw_rect(Rect2(roundf((-w / 2.0 + 3.0 * sin(clock * 5.0 + i * 0.7)) / 2.0) * 2.0, -40.0 - i * high / 12.0, roundf(w / 2.0) * 2.0, high / 12.0 + 1.0), Color(0.76, 0.96, 1.0, 0.5 * (1.0 - i / 12.0)))
	for d: Array in drops: glow.draw_rect(Rect2(((d[0] as Vector2) / 2.0).floor() * 2.0, Vector2(d[3], d[3])), Color(0.88, 0.98, 1.0, 0.85 * (1.0 - d[2] / 2.2)))
