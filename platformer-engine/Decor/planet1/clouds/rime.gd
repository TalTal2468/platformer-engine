class_name Rime extends GrovePuzzle
## THE RIME: the builders' stone lifts the sea of clouds between two cliffs, and lowers it. Wherever the cloud is left to rest, every pole that
## stands in its surface gets a ledge of ice. Under the cloud ledges melt, so one works from the top down; and a pole bears only so many
## (the notches on its head): one more, and all of them break off. (Found with a search: of the 242 states only one leads over.)
## With sails it is the door in the mountain: then the ledges have to last a day in the sun as well, and only its last light opens the door.
## The node is the edge of the near cliff; that is level 1.
@export var poles := PackedVector3Array()              ## lowest level, highest level, how many ledges it bears
@export var levels := 7                                ## the cloud goes up to here
@export var goal_level := 7                            ## the far cliff
@export var way := PackedInt32Array()                  ## where it has to rest, one after the other, for Ojos
@export var sails := PackedVector2Array()              ## first column, how many columns wide
@export var sail_way := PackedInt32Array()
@export var board := Vector2(-150, 0)                  ## where the stone stands
@export var cellar := false                            ## there is something below the lowest cloud
const STEP := 230.0
const HIGH := 150.0
const HALF := 62.0
const SAIL_TOP := 8
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
var led := PackedInt32Array()                          # a bit for each level with a ledge, for each pole
var hung := {}                                         # Vector2i(pole, level) -> [body, how far it has grown]
var falling: Array = []                                # [where, speed, spin, wide]
var level := 0                                         # the cloud's
var drawn := 0.0
var rests: Array[int] = []
var working := false
var sailing := false                                   # the keys move the sails now
var highs := PackedInt32Array()
var shown := []                                        # where the sails are drawn
var pick := 0
var morning := true
var day := -1.0                                        # it goes by
var lasted := false                                    # what hangs there has been through a day
var air := ColdAir.new()
var help: Node2D
var front: Node2D
var black: ColorRect
var busy := false
var still := 0.0                                       # the cloud settles: no new ice for this long
var shut_at := 0.0                                        # not before this does the door say again that it is shut
var was := {}
var low := false                                       # left all the way down

func mid(p: int) -> float: return 180.0 + STEP * p
func at_level(l: float) -> float: return -(l - 1.0) * HIGH
func far() -> float: return mid(poles.size() - 1) + 170.0

func set_up() -> void:
	add_to_group("own_sun")
	led.resize(poles.size())
	for q in sails:
		highs.append(0)
		shown.append(0.0)
	front = Node2D.new()
	front.z_index = 4
	front.draw.connect(draw_cloud)
	add_child(front)
	var layer := CanvasLayer.new()
	layer.layer = 8
	help = Node2D.new()
	help.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	help.draw.connect(draw_help)
	layer.add_child(help)
	black = ColorRect.new()
	black.color = Color(0.9, 0.95, 1.0, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)

func restore() -> void:
	for l: int in way: rest_at(l)
	level = 0
	drawn = 0.0
	for i in sails.size():
		highs[i] = sail_way[i]
		shown[i] = float(sail_way[i])
	if not sails.is_empty(): burn()
	lasted = true

# ---------------------------------------------------------------- the rule
static func count(m: int) -> int:
	var n := 0
	while m > 0:
		n += m & 1
		m >>= 1
	return n

## The cloud rests at `l`: a ledge on every pole that reaches it, and what is too much breaks off.
func rest_at(l: int) -> int:
	var broke := 0
	rests.append(l)
	for p in poles.size():
		if l < int(poles[p].x) or l > int(poles[p].y) or led[p] >> l & 1: continue
		led[p] |= 1 << l
		grow(p, l)
		if count(led[p]) <= int(poles[p].z): continue
		broke += 1
		for k in range(1, 12): if led[p] >> k & 1: drop(p, k)
		led[p] = 0
	return broke

## It rises to `l`: whatever hangs below its surface melts.
func melt_under(l: int) -> void:
	for p in poles.size(): for k in range(1, l): if led[p] >> k & 1:
		led[p] &= ~(1 << k)
		drop(p, k, true)

func grow(p: int, l: int) -> void:
	var b := StaticBody2D.new()
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	(s.shape as RectangleShape2D).size = Vector2(HALF * 2.0, 26)
	s.position.y = 13.0
	s.one_way_collision = true
	b.add_child(s)
	b.position = Vector2(mid(p), at_level(l))
	add_child(b)
	hung[Vector2i(p, l)] = [b, 0.0]

func drop(p: int, l: int, melts := false) -> void:
	var key := Vector2i(p, l)
	if not hung.has(key): return
	(hung[key][0] as Node).queue_free()
	hung.erase(key)
	var at := Vector2(mid(p), at_level(l))
	if melts: Puff.burst(self, at + Vector2(0, 12), Vector2(HALF, 6), 14, Color8(150, 206, 240), 0.8, Vector2(10, 50), 40.0, 700.0, Vector2(2, 6), 0.9, Vector2(0, 1))
	else:
		falling.append([at, -40.0, 0.0])
		Puff.burst(self, at, Vector2(HALF, 10), 20, Color8(236, 248, 255), 0.8, Vector2(40, 180), 180.0, 600.0, Vector2(2, 8), 0.9)

func sunny(p: int, l: int) -> bool: return not ShadeKit.safe(sails, highs, p, l, true) or not ShadeKit.safe(sails, highs, p, l, false)

func burn() -> void:
	for p in poles.size(): for k in range(1, 12): if led[p] >> k & 1 and sunny(p, k):
		led[p] &= ~(1 << k)
		drop(p, k, true)

# ---------------------------------------------------------------- playing it
func work(delta: float) -> void:
	help.queue_redraw()
	front.queue_redraw()
	drawn = move_toward(drawn, float(level), delta * 2.6)
	for i in shown.size(): shown[i] = move_toward(shown[i], float(highs[i]), delta * 6.0)
	for k: Vector2i in hung: hung[k][1] = minf(hung[k][1] + delta * 2.5, 1.0)
	for f: Array in falling:
		f[1] += 1500.0 * delta
		f[0].y += f[1] * delta
	falling = falling.filter(func(f: Array) -> bool: return f[0].y < 900.0)
	still = maxf(still - delta, 0.0)
	if working:
		player.camera.zoom = player.camera.zoom.lerp(Vector2.ONE * player.base_zoom, minf(delta * 6.0, 1.0))
		keys(delta)
		return
	if busy or player.is_dead: return
	var me := to_local(player.global_position)
	if inside(): air.hold(self, me)
	if me.x > far() + 20.0 and me.x < far() + 400.0 and player.is_on_floor() and absf(me.y - at_level(goal_level)) < 30.0 and not solved: arrived()
	if me.x > -6.0 and me.x < far() + 6.0 and (me.y > at_level(0.0) + 60.0 and not (low and cellar) or me.y > 640.0):
		over(func() -> void: player.global_position = to_global(board + Vector2(-70, -2)))
		return
	if me.distance_to(board) < 80.0 and player.is_on_floor() and ask("TURN THE STONE", to_global(board) + Vector2(0, -170)): start()

func arrived() -> void:
	if sails.is_empty() or lasted: finish()
	elif clock > shut_at:
		shut_at = clock + 8.0
		MiningState.say(self, "Shut. There's a sun going down cut into it. It wants the last light of a day. So the ledges have to last that long.", true)

func start() -> void:
	working = true
	was = {}
	low = false
	player.can_move = false
	player.velocity = Vector2.ZERO
	Letterbox.set_on(self, true)
	view_to(true)

func stop() -> void:
	working = false
	player.can_move = true
	low = level == -3
	if not low: level = 0
	Letterbox.set_on(self, false)
	view_to(false)

func view_to(on: bool) -> void:
	var c := player.camera as Camera2D
	if near_zoom == 0.0: near_zoom = player.base_zoom
	var tall := (goal_level + (4.4 if not sails.is_empty() else 2.6)) * HIGH
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "base_zoom", get_viewport_rect().size.y / tall if on else near_zoom, 0.8)
	tw.tween_property(c, "offset", Vector2(far() / 2.0 - board.x, -tall / 2.0 + 420.0) if on else Vector2.ZERO, 0.8)
	if not on: tw.chain().tween_callback(func() -> void: near_zoom = 0.0)

func pressed(code: Key, other: Key = KEY_NONE) -> bool:
	var now := Input.is_physical_key_pressed(code) or other != KEY_NONE and Input.is_physical_key_pressed(other)
	var fresh: bool = now and not was.get(code, true)
	was[code] = now
	return fresh

func keys(delta: float) -> void:
	if player.is_dead:
		stop()
		return
	if day >= 0.0:
		pass_day(delta)
		return
	var up := pressed(KEY_W, KEY_UP)
	var down := pressed(KEY_S, KEY_DOWN)
	var left := pressed(KEY_A, KEY_LEFT)
	var right := pressed(KEY_D, KEY_RIGHT)
	var space := pressed(KEY_SPACE)
	var other := pressed(KEY_F)
	if pressed(KEY_T):
		clear()
		return
	if other and not sails.is_empty():
		sailing = not sailing
		Sfx.play(self, ShipSfx.blip(420.0), -24.0)
	if sailing:
		if left or right:
			pick = posmod(pick + (1 if right else -1), sails.size())
			Sfx.play(self, ShipSfx.blip(480.0), -26.0)
		if up or down:
			highs[pick] = clampi(highs[pick] + (1 if up else -1), 0, SAIL_TOP)
			lasted = false
			Sfx.play_part(self, "train_screech", -32.0, 0.4, 0.2, 1.7)
		if pressed(KEY_Q): morning = not morning
		if space:
			day = 0.0
			morning = true
		return
	if absf(drawn - level) > 0.4: return                          # it takes its time
	if up and level < levels:
		level += 1
		lasted = false
		melt_under(level)
		Sfx.play_part(self, "wind", -22.0, randf_range(0.0, 2.0), 0.8, 0.8)
	elif down and level > (-3 if cellar else 0):
		level -= 1
		Sfx.play_part(self, "wind", -24.0, randf_range(0.0, 2.0), 0.7, 0.65)
	elif space and level > 0 and still == 0.0:
		still = 0.5
		lasted = false
		Sfx.play_part(self, "sand", -14.0, 0.0, 0.5, 1.9)
		if rest_at(level) > 0:
			Sfx.play_part(self, "stones_falling", -8.0, 0.0, 1.2, 1.1)
			if not GameState.grove.get("seen", {}).has("rime_broke"):
				GroveKit.keep("seen", "rime_broke")
				MiningState.say(self, "Too heavy! One ledge too many, and the pole drops them all. The notches on top. That's how many it bears.", true)

func clear() -> void:
	for p in poles.size():
		for k in range(1, 12): if led[p] >> k & 1: drop(p, k)
		led[p] = 0
	rests.clear()
	level = 0
	lasted = false
	sailing = false                                        # back to the cloud: without ice there is nothing to shade
	failed()

## The sun goes over: first the shadows fall to the right, then to the left. What is not in one melts.
func pass_day(delta: float) -> void:
	var before := day
	day += delta
	for q: Array in [[1.2, true], [3.4, false]]: if before < q[0] and day >= q[0]:
		morning = q[1]
		for p in poles.size(): for k in range(1, 12): if led[p] >> k & 1 and not ShadeKit.safe(sails, highs, p, k, morning):
			led[p] &= ~(1 << k)
			drop(p, k, true)
		Sfx.play_part(self, "drip" if ResourceLoader.exists(Sfx.SOUNDS % "drip") else "sand", -14.0, 0.0, 0.8)
	if day > 2.3 and before <= 2.3: morning = false
	if day < 4.6: return
	day = -1.0
	lasted = true
	MiningState.say(self, "That's what's left of it. Is it enough?" if hung.size() > 0 else "All of it gone. Nothing up there was in the shade, morning and evening.", true)
	if hung.is_empty():
		rests.clear()
		sailing = false
		failed()

func _unhandled_input(event: InputEvent) -> void:
	if working and day < 0.0 and (event.is_action_pressed("ui_cancel") or event is InputEventKey and event.pressed and event.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		stop()

## It gets white, and one is back at the stone.
func over(what: Callable) -> void:
	busy = true
	player.freeze_player()
	Sfx.play_part(self, "sand", -12.0, 0.0, 0.6, 0.8)
	var t := create_tween()
	t.tween_property(black, "color:a", 1.0, 0.3)
	t.tween_callback(func() -> void:
		what.call()
		player.velocity = Vector2.ZERO
		player.camera.reset_smoothing())
	t.tween_interval(0.25)
	t.tween_property(black, "color:a", 0.0, 0.45)
	t.tween_callback(func() -> void:
		busy = false
		player.can_move = true)

# ---------------------------------------------------------------- the picture
func r_(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	var on := working or not sails.is_empty() and inside()
	for i in sails.size():
		var at := Vector2(mid(int(sails[i].x)) - STEP / 2.0, at_level(shown[i]))
		ShadeKit.sail(self, at, sails[i].y * STEP, 700.0 - at.y, clock + i, working and sailing and pick == i and day < 0.0)
	for p in poles.size(): pole(p)
	for k: Vector2i in hung: ledge(Vector2(mid(k.x), at_level(k.y)), hung[k][1], k.x * 3.0 + k.y)
	for f: Array in falling: ledge(f[0], 1.0, 1.0)
	if on and working and (sailing or day >= 0.0): for i in sails.size():
		var at := Vector2(mid(int(sails[i].x)) - STEP / 2.0, at_level(shown[i]))
		ShadeKit.shadow(self, at, sails[i].y * STEP, 160.0 - at.y, STEP, HIGH, morning, 0.26)
	stone(board)

func pole(p: int) -> void:
	var x := mid(p)
	var top := at_level(poles[p].y) - 74.0
	var foot := at_level(poles[p].x) + 60.0
	draw_rect(Rect2(x - 7, top, 14, 760.0 - top), Color8(44, 40, 52))
	draw_rect(Rect2(x - 5, top + 2, 10, 760.0 - top), Color8(104, 82, 92))
	draw_rect(Rect2(x - 5, top + 2, 10, foot - top), Color8(150, 104, 80))            # rusty where the ice takes hold, black with grease below
	draw_rect(Rect2(x - 5, top + 2, 4, foot - top), Color8(196, 144, 104))
	for l in range(int(poles[p].x), int(poles[p].y) + 1):                              # a collar at every level it reaches
		draw_rect(Rect2(x - 13, at_level(l) - 2, 26, 12), Color8(44, 40, 52))
		draw_rect(Rect2(x - 11, at_level(l), 22, 8), Color8(196, 206, 222))
		draw_rect(Rect2(x - 11, at_level(l) + 5, 22, 3), Color8(124, 136, 160))
	var n := int(poles[p].z)                                                           # how many it bears: cut into a plate on its head
	draw_rect(Rect2(x - 8 - n * 9, top - 34, 16 + n * 18, 34), Color8(44, 40, 52))
	draw_rect(Rect2(x - 5 - n * 9, top - 31, 10 + n * 18, 28), Color8(244, 236, 220))
	for k in n:
		var used := count(led[p]) > k
		draw_rect(Rect2(x - n * 9 + k * 18 + 3, top - 26, 12, 18), Color8(44, 40, 52))
		draw_rect(Rect2(x - n * 9 + k * 18 + 5, top - 24, 8, 14), Color8(110, 200, 255) if used else Color8(214, 200, 184))

func ledge(at: Vector2, g: float, k: float) -> void:
	var w := roundf(HALF * g / 2.0) * 2.0
	if w < 6.0: return
	var uv := PackedVector2Array()
	var p := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.72, 22 * g), Vector2(w * 0.3, 30 * g), Vector2(6 * g, 54 * g), Vector2(-w * 0.4, 30 * g), Vector2(-w * 0.8, 20 * g)])
	var body := PackedVector2Array()
	var big := PackedVector2Array()
	for q in p:
		body.append(at + q)
		big.append(at + q + Vector2(signf(q.x) * 4.0, 4.0 if q.y > 0.0 else 0.0))
		uv.append((q + Vector2(k * 41.0, 0)) / 192.0)
	draw_colored_polygon(big, Color8(38, 62, 104))
	draw_colored_polygon(body, Color(0.92, 0.97, 1.0), uv, ICE)
	draw_rect(Rect2(at.x - w + 4, at.y + 4, w * 0.5, 8), Color(1, 1, 1, 0.55))
	var n := int(w / 16.0)
	for i in n: draw_texture_rect_region(SNOW, Rect2(at.x - n * 16.0 + i * 32.0, at.y - 16, 32, 44), Rect2(fposmod(i * 16.0 + k * 24.0, 112.0), 0, 16, 22))

## A disc of stone as high as the cadet, with the sea and its levels cut into it.
func stone(at: Vector2) -> void:
	var ink := Color8(40, 48, 72)
	for q: Array in [[-30, -12, 60, 12, 0], [-24, -20, 48, 8, 1]]:
		draw_rect(Rect2(at + Vector2(q[0] - 2, q[1] - 2), Vector2(q[2] + 4, q[3] + 2)), ink)
		draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), [Color8(104, 122, 156), Color8(134, 152, 184)][q[4]])
	var c := at + Vector2(0, -62)
	for pass_ in 2: for k in range(-22, 23):
		var w := roundf(sqrt(22.5 * 22.5 - k * k)) * 2.0
		if pass_ == 0: draw_rect(Rect2(c.x - w - 3, c.y + k * 2 - 3, w * 2 + 6, 8), ink)
		else: draw_rect(Rect2(c.x - w, c.y + k * 2, w * 2, 2), Color8(150, 168, 198) if k < 2 else Color8(120, 138, 172))
	var u := clampf(drawn / levels, 0.0, 1.0)
	for i in 5: draw_rect(Rect2(c.x - 26 + i * 11, c.y + 20 - u * 44.0 + 2.0 * roundf(sin(clock * 2.0 + i)), 9, 4), Color(0.45, 1.0, 0.86, 0.95 if working else 0.55))
	for i in 3: draw_rect(Rect2(c.x - 30 + i * 3, c.y + 26 - i * 24, 6, 2), ink)

## The cloud itself, between the cliffs: in front of poles and ledges.
func draw_cloud() -> void:
	if player == null: return
	var a := -14.0
	var b := far() + 14.0
	var y := at_level(drawn)
	var tones := [Color8(255, 255, 255), Color8(238, 245, 252), Color8(216, 230, 246), Color8(200, 217, 240), Color8(212, 226, 245), Color8(192, 210, 236), Color8(206, 221, 243), Color8(186, 205, 233)]
	for layer in 8:                                                 # one bank behind the other, all the way down
		var x := a
		while x < b:
			var id := floorf(x / 16.0) + layer * 37.0
			var bump := roundf((sin(id * 0.55 + clock * (0.5 + layer * 0.06)) * (9.0 + layer * 2.0) + sin(id * 0.21 - clock * 0.3 + layer) * (13.0 + layer * 3.0)) / 4.0) * 4.0
			var top := y + 10.0 + layer * (46.0 + layer * 10.0) + bump
			var foot := 760.0
			if foot > top: front.draw_rect(Rect2(x, top, minf(16.0, b - x), foot - top), Color(tones[layer], 0.8 if layer == 0 else 0.93))
			x += 16.0
	for layer in 3:                                                 # where it stands over the near cliff it bulges out, in puffs
		var from := y + 26.0 + layer * 14.0
		while from < -2.0:
			var k := roundf(from / 14.0)
			var out := 44.0 - layer * 15.0 + 16.0 * absf(sin(k * 0.42 + layer * 1.3 + clock * 0.25)) + 8.0 * sin(k * 0.17 - clock * 0.2)
			out *= minf((from - y) / 70.0, 1.0)
			front.draw_rect(Rect2(a - roundf(out / 4.0) * 4.0, from, roundf(out / 4.0) * 4.0, minf(14.0, -2.0 - from)), [Color8(250, 253, 255), Color8(228, 238, 250), Color8(210, 224, 244)][layer])
			from += 14.0
	if not working: return
	for l in range(1, levels + 1):                                 # a scale at the near cliff
		var on := l == level
		front.draw_rect(Rect2(-96, at_level(l) - 4, 56 if on else 36, 8), PixelUI.GOLD if on else Color(1, 1, 1, 0.6))
	if day >= 0.0 or sailing:
		var u := clampf(day / 4.6, 0.0, 1.0) if day >= 0.0 else (0.12 if morning else 0.88)
		var high := goal_level + 3.0
		ShadeKit.sun(front, Vector2(lerpf(-120.0, far() + 120.0, u), at_level(high) - sin(u * PI) * 60.0).snapped(Vector2(2, 2)))

func draw_glow() -> void:
	if solved or working: return
	for k: float in [44.0, 30.0]: glow.draw_rect(Rect2(board + Vector2(-k, -62 - k), Vector2(k, k) * 2.0), Color(GroveKit.GLOW, 0.05))

func draw_help() -> void:
	if not working or day >= 0.0: return
	var acts := [["W S", "LIFT AND LOWER"], ["SPACE", "LET IT REST"]] if not sailing else [["A D", "WHICH SAIL"], ["W S", "HOIST AND LOWER"], ["Q", "MORNING, EVENING"], ["SPACE", "LET THE DAY PASS"]]
	if not sails.is_empty(): acts.append(["F", "THE SAILS" if not sailing else "THE CLOUD"])
	acts.append(["T", "START AGAIN"])
	acts.append(["E", "DONE"])
	ShadeKit.keys(help, acts)
	var lines := ["ICE GROWS WHERE THE CLOUD RESTS", "UNDER THE CLOUD IT MELTS", "TOO MANY ON A POLE: ALL OF THEM FALL"]
	if not sails.is_empty(): lines.append_array(["A DAY MELTS WHAT ISN'T IN THE SHADE TWICE", "THE DOOR WAITS FOR THE EVENING"])
	ShadeKit.rules(help, lines)

func eye() -> Dictionary:
	var n := 0
	while n < rests.size() and n < way.size() and rests[n] == way[n]: n += 1
	var all := way.size() + sails.size()
	var step := [to_global(board) + Vector2(0, -60), "TURN THE STONE"]
	if n < rests.size(): step[1] = "START AGAIN: T"
	elif n < way.size(): step[1] = "LET THE CLOUD REST ON LEVEL %d" % way[n]
	else:
		for i in sails.size(): if highs[i] == sail_way[i]: n += 1
		for i in range(sails.size() - 1, -1, -1): if highs[i] != sail_way[i]: step[1] = "HOIST SAIL %d TO %d" % [i + 1, sail_way[i]]
		if n == all: step = [to_global(Vector2(far() + 60.0, at_level(goal_level))), "UP THE LEDGES"] if sails.is_empty() or lasted else [step[0], "LET THE DAY PASS"]
	return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(board)], [to_global(Vector2(far() / 2.0, -300))]], "steps": [step], "done": n, "of": all}
