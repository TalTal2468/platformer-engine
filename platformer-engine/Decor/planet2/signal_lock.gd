class_name SignalLock extends Node2D
@warning_ignore_start("int_as_enum_without_cast")
## The lower door in the observatory's floor, and its lock. Out on the seabed three of the builders' towers still
## signal: their lamps light one after another, over and over. Ring the three chimes in the same order (F). Three
## rounds, each a note longer; a wrong note starts the round again. Then the hatch opens.
## Child of SeaLab; starts once the shutters are open.

signal unlocked

const FLOOR := SeaLab.FLOOR
const CHIMES := [14560.0, 14680.0, 14800.0]
const TOWERS := [14594.0, 14776.0, 14958.0]
const LAMP_Y := 2128.0
const HATCH := Rect2(14900, FLOOR, 120, 20)
const COLORS := TideChamber.SIGNS
const LENGTHS := [3, 4, 5]
enum { WAIT, SHOW, LISTEN, WRONG, OPEN }

var state := WAIT
var t := 0.0
var clock := 0.0
var step := 0.0
var phase_round := 0
var song: Array[int] = []
var answered := 0
var lamps := [0.0, 0.0, 0.0]       # the towers' light
var bells := [0.0, 0.0, 0.0]       # the chimes'
var gap := 0.0                     # the hatch: 0 shut .. 1 open
var key_was_down := true
var told := false
var lab: SeaLab
var out: Node2D                    # what is outside, in the window
var glow: Node2D
var front: Node2D
var plug: CollisionShape2D
var prompt: WallSign

func _ready() -> void:
	lab = get_parent() as SeaLab
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	out = Node2D.new()
	out.material = m
	out.draw.connect(draw_out)
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	front = Node2D.new()
	front.z_index = 2
	front.z_as_relative = false
	front.draw.connect(draw_hatch)
	add_child(front)
	var body := StaticBody2D.new()
	body.collision_layer = 255
	plug = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = HATCH.size
	plug.shape = s
	plug.position = HATCH.get_center()
	body.add_child(plug)
	add_child(body)
	prompt = MiningState.prompt(self, "F - RING IT", NodePath(""), SeaLab.GLOW)
	prompt.material = m
	new_song()
	(func() -> void:                                  # (the window is made after this)
		out.position = -lab.pane.position
		lab.pane.add_child(out)).call_deferred()

func new_song() -> void:
	song.clear()
	for i in int(LENGTHS[phase_round]):
		var n := randi() % 3
		while i > 1 and song[i - 1] == n and song[i - 2] == n: n = randi() % 3       # never three alike in a row
		song.append(n)

func go(s: int) -> void:
	state = s
	t = 0.0

func light(i: int) -> void:
	lamps[i] = 1.0
	Sfx.play(self, TritusSfx.sound("bell%d" % i), -15.0)

func ring(i: int) -> void:
	bells[i] = 1.0
	Sfx.play(self, TritusSfx.sound("bell%d" % i), -9.0)
	Puff.burst(self, Vector2(CHIMES[i], FLOOR - 62.0), Vector2(8, 8), 8, COLORS[i], 0.5, Vector2(20, 70), 180.0, -30.0, Vector2(2, 4), 0.8)
	if state == SHOW: answered = 0
	if state == WRONG or state == OPEN: return
	go(LISTEN)
	if song[answered] != i:
		answered = 0
		go(WRONG)
		Sfx.play(self, TritusSfx.sound("wrong"), -12.0)
		return
	answered += 1
	if answered < song.size(): return
	answered = 0
	phase_round += 1
	if phase_round == LENGTHS.size(): open()
	else:
		new_song()
		go(WAIT)
		t = -0.6

func open() -> void:
	go(OPEN)
	unlocked.emit()
	Sfx.play(self, Sfx.alien(), -8.0)
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void:
		Sfx.play(self, TritusSfx.sound("creak"), -4.0)
		Puff.burst(self, HATCH.get_center() + Vector2(0, -10), Vector2(60, 4), 40, Color(0.7, 0.9, 0.95), 1.4, Vector2(20, 120), 70.0, -30.0, Vector2(2, 7), 0.5))
	tw.tween_property(self, "gap", 0.1, 0.5)
	tw.tween_interval(0.4)
	tw.tween_property(self, "gap", 1.0, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: plug.set_deferred("disabled", true))
	tw.tween_callback(func() -> void: MiningState.say(self, "Open. And flooded. ...Of course it is."))

func _process(delta: float) -> void:
	if lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	var here := lab.at_room == 2
	visible = absf(pl.global_position.x - 14760.0) < 1500.0 and pl.global_position.y < 3000.0
	if not visible: return
	clock += delta
	for i in 3:
		lamps[i] = move_toward(lamps[i], 0.0, delta * 1.9)
		bells[i] = move_toward(bells[i], 0.0, delta * 1.6)
	if state != OPEN and here and lab.shutter >= 1.0:
		t += delta
		match state:
			WAIT: if t > 0.8: go(SHOW)
			SHOW:
				var k := int(t / 0.72)
				if k < song.size() and int((t - delta) / 0.72) != k or t <= delta: light(song[mini(k, song.size() - 1)])
				if t > song.size() * 0.72 + 0.2: go(LISTEN)
				if not told and k >= song.size() - 1:
					told = true
					MiningState.say(self, "Those towers... they're signalling. The same thing, over and over. And these three are the same colours.")
			LISTEN: if t > 5.0:
				answered = 0
				go(SHOW)
			WRONG: if t > 1.3: go(WAIT)
	var at := -1
	if state != OPEN and here and pl.can_move and not pl.is_dead and pl.is_on_floor(): for i in 3: if absf(pl.global_position.x - CHIMES[i]) < 40.0: at = i
	if at >= 0: prompt.global_position = Vector2(CHIMES[at] - 56.0, FLOOR - 128.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at >= 0 and lab.shutter >= 1.0 else 0.0, delta * 7.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at >= 0 and lab.shutter >= 1.0: ring(at)
	key_was_down = down
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		out.queue_redraw()
		glow.queue_redraw()
		front.queue_redraw()

## The three towers, nearer than the rest of the drowned city.
func draw_out() -> void:
	for i in 3:
		var x: float = TOWERS[i]
		var body := Color(0.026, 0.078, 0.118)
		var edge := Color(0.05, 0.14, 0.19)
		for q: Array in [[4.0, 0.0, 26.0], [14.0, 26.0, 8.0], [10.0, 34.0, 60.0], [14.0, 94.0, 6.0], [12.0, 100.0, 70.0], [18.0, 170.0, 40.0]]:       # half width, from, height
			out.draw_rect(Rect2(x - q[0], LAMP_Y + 10.0 + q[1], q[0] * 2.0, q[2]), body)
			out.draw_rect(Rect2(x - q[0], LAMP_Y + 10.0 + q[1], 2, q[2]), edge)
			out.draw_rect(Rect2(x - q[0], LAMP_Y + 10.0 + q[1], q[0] * 2.0, 2), edge)
		for k in 5: out.draw_rect(Rect2(x - 2.0, LAMP_Y + 56.0 + k * 26.0, 4, 8), Color(0.02, 0.05, 0.08))
		var a: float = maxf(lamps[i], 0.12 + 0.04 * sin(clock * 1.3 + i))
		if state == WRONG and t < 0.5: a = 0.5 * (1.0 - t * 2.0)
		if state == OPEN: a = 0.8
		var c: Color = COLORS[i]
		for q: Array in [[5, 2], [6, 6], [5, 10]]: out.draw_rect(Rect2(x - q[0] * 2 + 2, LAMP_Y - 6.0 + q[1] * 1.0, q[0] * 4 - 4, 4), Color(c.r * a, c.g * a, c.b * a).lerp(body, 1.0 - clampf(a * 2.0, 0.0, 1.0)))
		if a > 0.15:                                      # pixel rays, and the light in the water round it
			out.draw_rect(Rect2(x - 30.0, LAMP_Y, 60, 2), Color(c, 0.5 * a))
			out.draw_rect(Rect2(x - 1.0, LAMP_Y - 30.0, 2, 60), Color(c, 0.5 * a))
			out.draw_texture_rect(SeaLab.HALO, Rect2(x - 90.0, LAMP_Y - 90.0, 180, 180), false, Color(c, 0.5 * a))

func _draw() -> void:                    # the chimes' stands
	for x: float in CHIMES:
		draw_rect(Rect2(x - 16.0, FLOOR - 6.0, 32, 6), SeaLab.EDGE)
		draw_rect(Rect2(x - 14.0, FLOOR - 6.0, 28, 2), SeaLab.PALE)
		draw_rect(Rect2(x - 6.0, FLOOR - 48.0, 12, 42), SeaLab.EDGE)
		draw_rect(Rect2(x - 4.0, FLOOR - 48.0, 8, 42), SeaLab.HULL)
		draw_rect(Rect2(x - 4.0, FLOOR - 48.0, 2, 42), SeaLab.PALE)
		draw_rect(Rect2(x - 16.0, FLOOR - 54.0, 32, 8), SeaLab.EDGE)
		draw_rect(Rect2(x - 14.0, FLOOR - 52.0, 28, 4), SeaLab.HULL)
		for s: float in [-16.0, 12.0]: draw_rect(Rect2(x + s, FLOOR - 78.0, 4, 26), SeaLab.SHADE)

func draw_glow() -> void:
	for i in 3:
		var x: float = CHIMES[i]
		var c: Color = COLORS[i]
		var a: float = maxf(bells[i], 0.42 + 0.08 * sin(clock * 2.0 + i))
		for q: Array in [[4.0, 0.0], [8.0, 4.0], [10.0, 8.0], [10.0, 12.0], [8.0, 16.0], [4.0, 20.0]]: glow.draw_rect(Rect2(x - q[0], FLOOR - 78.0 + q[1], q[0] * 2.0, 4), Color(c.r * a, c.g * a, c.b * a))
		glow.draw_rect(Rect2(x - 4.0, FLOOR - 74.0, 4, 4), Color(1, 1, 1, 0.4 + 0.5 * a))
		glow.draw_texture_rect(SeaLab.HALO, Rect2(x - 50.0, FLOOR - 116.0, 100, 100), false, Color(c, 0.35 * a))
		if bells[i] > 0.0:                                # rings going out from it
			var r: float = roundf((1.0 - bells[i]) * 22.0) * 2.0
			for k in 12: glow.draw_rect(Rect2((Vector2(x, FLOOR - 66.0) + Vector2.from_angle(TAU * k / 12.0) * (14.0 + r)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(c, bells[i] * 0.8))

func draw_hatch() -> void:
	var w := roundf(60.0 * (1.0 - gap) / 2.0) * 2.0
	for left: bool in [true, false]:
		var r := Rect2(HATCH.position.x if left else HATCH.end.x - w, FLOOR, w, 20)
		if w > 0.0:
			front.draw_rect(r, SeaLab.EDGE)
			front.draw_rect(Rect2(r.position + Vector2(0, 2), r.size - Vector2(0, 6)), SeaLab.HULL)
			front.draw_rect(Rect2(r.position, Vector2(w, 2)), SeaLab.PALE)
			for k in int(w / 14.0): front.draw_rect(Rect2((r.end.x - 10.0 - k * 14.0) if left else (r.position.x + 2.0 + k * 14.0), FLOOR + 6.0, 8, 6), Color8(150, 104, 48) if k % 2 == 0 else SeaLab.DARK)
	for x: float in [HATCH.position.x - 10.0, HATCH.end.x - 2.0]:       # its rim, and a light for each round done
		front.draw_rect(Rect2(x, FLOOR - 8.0, 12, 10), SeaLab.EDGE)
		front.draw_rect(Rect2(x + 2.0, FLOOR - 8.0, 8, 2), SeaLab.PALE)
	for i in 3: front.draw_rect(Rect2(HATCH.position.x + 36.0 + i * 20.0, FLOOR + 22.0, 8, 4), SeaLab.GLOW if phase_round > i else Color(0.5, 0.3, 0.14))
