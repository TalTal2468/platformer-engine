class_name Stalker extends Node2D
@warning_ignore_start("shadowed_variable_base_class")
## The leviathan, following the cadet along the outside of the laboratory: never a scene, never an attack. Now and then
## its whole length slides past the windows, or an eye opens in the nearest one and watches. Face the eye with the
## headlamp for a while and it goes. Out in the dark water its shape goes by far behind.
## `lab.dread` (0..1) rises while it is near: the lamps go down with it. Child of SeaLab.

enum { AWAY, PASS, WATCH }
const HEAD := preload("res://Assets/Planet2/deep_head.png")
const RING := preload("res://Assets/Planet2/deep_ring.png")
const HALO := preload("res://Assets/Planet1/cave_halo.png")
const RINGS := 26

var state := AWAY
var t := 0.0
var wait := 14.0                   # until it does something again
var clock := 0.0
var step := 0.0
var way := 1.0
var from := Vector2.ZERO           # a pass: where the head starts
var big := 2.0
var fast := 230.0
var at := Vector2.ZERO             # the eye
var lids := 0.0                    # 0 shut .. 1 open
var stared := 0.0                  # how long the cadet has faced it
var leaving := false
var told := {}
var last := WATCH
var lab: SeaLab
var far: Node2D                    # its shape out in open water

func _ready() -> void:
	lab = get_parent() as SeaLab
	lab.stalker = self
	far = Node2D.new()
	far.z_index = -6
	far.z_as_relative = false
	far.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	far.material = m
	far.draw.connect(func() -> void: draw_pass(far))
	add_child(far)
	hang.call_deferred()

func hang() -> void:                     # behind every window's glass
	for w in get_tree().get_nodes_in_group("lab_window"):
		var on := Node2D.new()
		on.position = -(w as LabWindow).area.position
		on.material = far.material
		on.draw.connect(func() -> void:
			draw_pass(on)
			draw_eye(on))
		w.add_child(on)
		(w as LabWindow).stalked = on

func calm() -> bool:
	return lab.ocean.calm

## Whether this is a place and a time for it.
func room_ok() -> bool:
	var r := lab.at_room
	return r >= 4 and r <= 10 and r != 7 or (r == 7 and lab.deep and lab.deep.stared)

func open_sea() -> bool:
	var p := lab.ocean.player.global_position
	return lab.at_room < 0 and p.y > 1050.0 and p.x > 4600.0 and not (p.x > 8000.0 and p.x < 10350.0 and p.y > 2150.0) and p.y < 3000.0

func _process(delta: float) -> void:
	if lab.ocean == null or lab.ocean.player == null: return
	clock += delta
	t += delta
	var pl := lab.ocean.player
	var me := pl.global_position + Vector2(0, -25)
	var dread := 0.0
	match state:
		AWAY:
			if (room_ok() or open_sea()) and not Letterbox.busy(self): wait -= delta
			if wait <= 0.0:
				if open_sea(): start_pass(me, false)
				elif last == WATCH: start_pass(me, true)
				else: come(me)
		PASS:
			var x := head_at().x
			var tail := x - way * RINGS * 40.0 * big
			var near := minf(absf(x - me.x), absf((x + tail) / 2.0 - me.x))
			if room_ok(): dread = clampf(1.3 - near / 900.0, 0.0, 1.0)
			if (tail - me.x) * way > 900.0: end(randf_range(20.0, 34.0))
		WATCH:
			var facing := signf(pl.player_visuals.scale.x)
			var look := signf(at.x - me.x)
			if lids > 0.6 and (facing == look or absf(at.x - me.x) < 60.0): stared += delta
			if not leaving and (stared > 3.4 or t > 13.0 or absf(at.x - me.x) > 760.0):
				leaving = true
				if stared > 3.4 and not calm(): Sfx.play(self, TritusSfx.groan(), -15.0)
			lids = move_toward(lids, 0.0 if leaving or t < 0.8 else 1.0, delta * (1.1 if not leaving else 2.6))
			dread = lids * 0.85
			if lids > 0.9: once("watch", "It knows I'm in here." if not calm() else "Hello, you.")
			if leaving and lids <= 0.0: end(randf_range(18.0, 30.0))
	lab.dread = move_toward(lab.dread, 0.0 if calm() else dread, delta * 0.8)
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		if state != AWAY or lab.dread > 0.0:
			far.queue_redraw()
			for w in get_tree().get_nodes_in_group("lab_window"): if (w as LabWindow).near and (w as LabWindow).stalked: (w as LabWindow).stalked.queue_redraw()

func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line)

func end(next: float) -> void:
	last = state
	state = AWAY
	wait = next
	(func() -> void:
		far.queue_redraw()
		for w in get_tree().get_nodes_in_group("lab_window"): if (w as LabWindow).stalked: (w as LabWindow).stalked.queue_redraw()).call_deferred()

func start_pass(me: Vector2, indoors: bool) -> void:
	state = PASS
	t = 0.0
	way = 1.0 if randf() < 0.5 else -1.0
	big = 1.9 if indoors else 0.8
	fast = 250.0 if indoors else 120.0
	from = Vector2(me.x - way * (1000.0 if indoors else 820.0), (lab.eye - 100.0) if indoors else me.y - randf_range(20.0, 110.0))
	if indoors: Sfx.play_part(self, "deep_roar", -8.0, 0.4, 0.0, 0.6)      # her voice, through the glass
	else: Sfx.play_part(self, "deep_roar", -20.0, 0.4, 0.0, 0.5)
	get_tree().create_timer(6.0 if indoors else 9.0, false).timeout.connect(func() -> void:
		if calm(): return
		if indoors: once("pass", "...That was all one animal.")
		else: once("far", "Something's out there. It turns when I turn."))

## The eye comes to the window nearest that point.
func come(me: Vector2) -> void:
	var best := INF
	for w in get_tree().get_nodes_in_group("lab_window"):
		if not (w as LabWindow).near: continue
		for h: Rect2 in (w as LabWindow).holes:
			if h.size.x < 200.0 or h.size.y < 100.0: continue
			var want := me.x + 170.0 * (1.0 if randf() < 0.5 else -1.0)
			var x := clampf(want, h.position.x + 90.0, h.end.x - 90.0)
			if absf(x - me.x) < best and absf(h.get_center().y - me.y) < 420.0:
				best = absf(x - me.x)
				at = Vector2(x, h.get_center().y)
	if best > 620.0:
		wait = 6.0
		return
	state = WATCH
	t = 0.0
	lids = 0.0
	stared = 0.0
	leaving = false
	Sfx.play(self, TritusSfx.sound("creak"), -14.0)

func head_at() -> Vector2:
	var x := from.x + way * fast * t
	return Vector2(x, from.y + sin(t * 0.7) * 16.0)

## Its length going by: only a little darker or lighter than the water, the lights along it faint.
func draw_pass(on: Node2D) -> void:
	if state != PASS or (on == far) != (big < 1.0): return
	var h := head_at()
	var mid := lab.ocean.player.global_position.x
	var skin := Color(0.21, 0.33, 0.39) if big > 1.0 else Color(0.14, 0.24, 0.3, 0.55)
	for i in range(RINGS, 0, -1):
		var u := float(i) / RINGS
		var s := lerpf(2.5, 0.5, pow(u, 1.3)) * big
		var p := Vector2(h.x - way * i * 40.0 * big, from.y + sin(t * 0.7 - i * 0.24) * 26.0 * big)
		if absf(p.x - mid) > 980.0: continue
		on.draw_set_transform(p.snapped(Vector2(2, 2)), 0.0, Vector2(way, 1))
		on.draw_texture_rect(RING, Rect2(Vector2(-36, -41) * s, Vector2(72, 72) * s), false, skin)
		var beat := 0.25 + 0.75 * pow(0.5 + 0.5 * sin(clock * 1.8 - i * 0.55), 3.0)
		on.draw_rect(Rect2(Vector2(-3, -3) * s, Vector2(6, 6) * s).abs(), Color(0.3, 0.85, 0.95, beat * (0.4 if big > 1.0 else 0.22)))
	if absf(h.x - mid) < 1100.0:
		on.draw_set_transform(h.snapped(Vector2(2, 2)), 0.0, Vector2(way, 1))
		on.draw_texture_rect_region(HEAD, Rect2(Vector2(-70, -105) * big, Vector2(275, 200) * big), Rect2(0, 0, 110, 80), skin)
	on.draw_set_transform(Vector2.ZERO)

## One eye, as wide as the cadet is tall and more, in a wall of skin.
func draw_eye(on: Node2D) -> void:
	if state != WATCH: return
	var show := clampf(t / 0.8, 0.0, 1.0) if not leaving else clampf(lids * 2.0, 0.0, 1.0)
	var c := at.snapped(Vector2(4, 4))
	for y in range(-20, 21):                                # the skin round it, in scales
		var half := 34.0 * sqrt(1.0 - pow(y / 20.5, 2.0))
		on.draw_rect(Rect2(c.x - half * 6.0, c.y + y * 8.0, half * 12.0, 8), Color(0.035, 0.075, 0.1, 0.92 * show))
		for k in int(half / 3.0):
			var sx := roundf((k * 36.0 - half * 6.0 + (y % 2) * 18.0) / 4.0) * 4.0
			if sx > -half * 6.0 and sx < half * 6.0 - 12.0: on.draw_rect(Rect2(c.x + sx, c.y + y * 8.0, 12, 4), Color(0.075, 0.14, 0.17, 0.8 * show))
	var blink := 0.08 if fposmod(clock, 4.7) < 0.14 else 1.0
	var open := smoothstep(0.0, 1.0, lids) * blink
	var soft := calm()
	for k in range(-18, 19):
		var u := k / 18.5
		var h := roundf(42.0 * sqrt(1.0 - u * u) * open / 2.0) * 2.0
		on.draw_rect(Rect2(c.x + k * 4.0 - 2.0, c.y - h - 6.0, 4, h * 2.0 + 12.0), Color(0.09, 0.17, 0.2, show))
		if h > 0.0: on.draw_rect(Rect2(c.x + k * 4.0 - 2.0, c.y - h, 4, h * 2.0), Color(0.5, 0.62, 0.42) if not soft else Color(0.4, 0.68, 0.66))
	if open < 0.1: return
	var me := lab.ocean.player.global_position + Vector2(0, -25)
	var look := ((me - c) / 260.0).limit_length(1.0) * Vector2(28, 12)
	var q := (c + look).snapped(Vector2(2, 2))
	for y in range(-9, 10):                                 # iris and pupil, cut off by the lids
		var py := y * 4.0
		var hy := roundf(sqrt(1.0 - pow(y / 9.5, 2.0)) * 9.0) * 4.0
		for part: Array in [[hy, Color(0.88, 0.6, 0.2) if not soft else Color(0.36, 0.95, 0.85)], [maxf(hy - 12.0, 0.0), Color(0.62, 0.32, 0.12) if not soft else Color(0.16, 0.6, 0.6)], [8.0 if absi(y) < 8 else 0.0, Color(0.01, 0.02, 0.03)]]:
			var w: float = part[0]
			if w <= 0.0: continue
			var edge := 42.0 * sqrt(maxf(1.0 - pow((q.x - c.x) / 74.0, 2.0), 0.0)) * open
			if absf(q.y + py + 2.0 - c.y) > edge: continue
			on.draw_rect(Rect2(q.x - w, q.y + py, w * 2.0, 4), part[1])
	if open > 0.5: on.draw_rect(Rect2(q + Vector2(-16, -20), Vector2(8, 8)), Color(0.95, 1.0, 0.95, 0.8))
	on.draw_texture_rect(HALO, Rect2(c - Vector2(170, 130), Vector2(340, 260)), false, Color(0.9, 0.7, 0.3, 0.13 * open) if not soft else Color(0.4, 1.0, 0.9, 0.13 * open))
