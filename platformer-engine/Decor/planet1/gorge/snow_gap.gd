class_name SnowGap extends GrovePuzzle
## THE GAP: too wide for any rope, with a mountainside full of snow over it. Astrid comes up with three charges. Each goes under one snowfield, and
## they go off in order. A slide fills the hollow under its field first. What is left runs on to the next field: if it is smaller than the
## snow that lies there, it stops and lies down on it; if not, it takes all of it along, down into the gap at last.
## (Found with a search: of the 120 ways to set three charges only one fills the gap.) The node is the middle of the gap, at the height of its edges.
@export var spots := PackedVector2Array()             ## the six fields, from the node
@export var next := PackedInt32Array()                ## which field lies below each, -1: the gap
@export var snow := PackedInt32Array()                ## how much lies on each
@export var hollows := PackedInt32Array()             ## how much the hollow below each takes
@export var need := 13
@export var way := PackedInt32Array()                 ## the way that does it, for Ojos
@export var board := Vector2(-890, 0)                 ## where one stands to look at it
@export var half := 700.0                             ## half as wide as the gap is
@export var floor_y := 780.0
const HAVE := 3
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
var now := PackedInt32Array()
var room_left := PackedInt32Array()
var fallen := 0
var level := 0.0                                    # how full the gap is drawn
var set_ := []                                      # the fields with charges, in order
var looking := false
var firing := false
var sliding: Array = []                             # {from, to, t, n, on}
var cursor := 4
var move_was := Vector2.ZERO
var space_was := true
var shown := 0.0
var bridge: CollisionShape2D
var here := false                                   # Astrid
var arriving := -1.0
var said := 0
var help: Node2D
var black: ColorRect
var shake := 0.0
var front: Node2D

func set_up() -> void:
	now = snow.duplicate()
	room_left = hollows.duplicate()
	var b := StaticBody2D.new()
	bridge = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(half * 2.0 + 40.0, 60)
	bridge.shape = r
	bridge.position = Vector2(0, 30)
	bridge.disabled = true
	b.add_child(bridge)
	add_child(b)
	front = Node2D.new()
	front.z_index = 3
	front.draw.connect(draw_front)
	add_child(front)
	var layer := CanvasLayer.new()
	layer.layer = 8
	help = Node2D.new()
	help.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	help.draw.connect(draw_help)
	layer.add_child(help)
	black = ColorRect.new()
	black.color = Color(0.02, 0.03, 0.06, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)
	here = Quests.flags.has("gap_astrid") and not GroveKit.solved(name)

func restore() -> void:
	fallen = need
	level = 1.0
	bridge.disabled = false
	now = PackedInt32Array([1, 0, 0, 0, 0, 3])
	room_left = PackedInt32Array([0, 0, 0, 0, 0, 3])

func voice(text: String, cut := true) -> void:
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null: return
	if cut: narrator.clear()
	var line := VoiceLine.new()
	line.speaker = "ASTRID"
	line.text = text
	narrator.say(line)

## What a charge under `i` does. Changes `s`, `h`; gives the way of it: [[from, to (-1 the gap), how much runs on, whether it lies down there]].
static func slide(i: int, s: PackedInt32Array, h: PackedInt32Array, below: PackedInt32Array) -> Dictionary:
	var out := {"legs": [], "gap": 0, "s": s.duplicate(), "h": h.duplicate()}
	var a: int = out.s[i]
	out.s[i] = 0
	var at := i
	while a > 0:
		var gone := mini(out.h[at], a)
		out.h[at] -= gone
		a -= gone
		if a == 0:
			out.legs.append([at, -2, 0, gone])                        # all of it in the hollow
			break
		var n := below[at]
		if n < 0:
			out.legs.append([at, -1, a, gone])
			out.gap = a
			break
		out.legs.append([at, n, a, gone])
		if a < out.s[n]:
			out.s[n] += a
			break
		a += out.s[n]
		out.s[n] = 0
		at = n
	return out

func work(delta: float) -> void:
	help.queue_redraw()
	front.queue_redraw()
	level = move_toward(level, minf(float(fallen) / need, 1.0), delta * 0.35)
	shake = move_toward(shake, 0.0, delta * 1.6)
	shown += delta
	if arriving >= 0.0: arrive(delta)
	if not here and arriving < 0.0 and not solved and Quests.flags.has("gap_astrid") and player.can_move: arriving = 0.0
	if firing or looking:
		player.camera.zoom = player.camera.zoom.lerp(Vector2.ONE * player.base_zoom, minf(delta * 6.0, 1.0))
	if firing: return
	if looking:
		look()
		return
	var me := to_local(player.global_position)
	if not Quests.flags.has("climb_gap") and me.x > board.x - 500.0 and absf(me.y) < 60.0 and player.is_on_floor():
		Quests.flag("climb_gap")
		MiningState.say(self, "That's no ravine, that's half a planet missing. No ring, no cable. But I know somebody who isn't afraid of holes. There's a radio.")
	if me.distance_to(board) > 80.0 or not player.is_on_floor(): return
	if solved:
		if here and ask("TALK", to_global(board) + Vector2(0, -130)):
			voice(["Go on. I'll walk home over my own bridge first. Twice.", "My mother would have used *four* charges.".replace("*", ""), "If you find ASTRA-4 up there, tell them the harbour is still holding a berth for them."][said % 3])
			said += 1
		return
	if here:
		if ask("LOOK AT THE SNOW WITH ASTRID", to_global(board) + Vector2(0, -130)): start()
	elif ask("LOOK AT THE GAP", to_global(board) + Vector2(0, -130)): MiningState.say(self, stage(), true)

func stage() -> String:
	if not Quests.flags.has("gap_called"): return "Snow over it, nothing in it. Astrid clears ice for a living. I should call her. The field radio's back there."
	if not Quests.flags.has("gap_charges"): return "Astrid keeps the charges in Nordhavn. She won't post them. I have to go and get them."
	if not Quests.flags.has("gap_snow"): return "She wants to know how deep the snow lies. There are measuring stakes around here: on the edge, up the wall, and down in the gap."
	return "Charges, and the depth of the snow. I've got both. Time to call Astrid again."

func arrive(delta: float) -> void:
	arriving += delta
	if arriving < 1.0: black.color.a = arriving
	elif arriving < 1.8:
		black.color.a = 1.0
		if not here:
			here = true
			Sfx.play_part(self, "rocket_rumble", -24.0, 0.5, 2.0, 1.2)
	elif arriving < 2.8: black.color.a = 2.8 - arriving
	else:
		black.color.a = 0.0
		arriving = -1.0
		voice("There you are. So that's your hole. Your ARRO people flew me up, and I kept my eyes shut the whole way.")
		voice("Now. Snow is like people on a jetty. One pushes, and it takes along everybody who's lighter. Come here and look at it with me.", false)

func start() -> void:
	looking = true
	space_was = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	Letterbox.set_on(self, true)
	view_to(true)
	if said == 0:
		said = 1
		voice("Three charges, one after the other. A slide fills the hollow under it first. Then, if it's smaller than what lies below, it stops there. If not, it takes everything along.")

func stop() -> void:
	looking = false
	player.can_move = true
	Letterbox.set_on(self, false)
	view_to(false)

func view_to(on: bool) -> void:
	var c := player.camera as Camera2D
	if near_zoom == 0.0: near_zoom = player.base_zoom
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "base_zoom", get_viewport_rect().size.y / 2050.0 if on else near_zoom, 1.0)
	tw.tween_property(c, "offset", Vector2(-board.x - 60.0, -330.0) if on else Vector2.ZERO, 1.0)
	if not on: tw.chain().tween_callback(func() -> void: near_zoom = 0.0)

func look() -> void:
	if player.is_dead:
		stop()
		return
	var m := Vector2(AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT), AstraBeacon.pressed(KEY_S, KEY_DOWN) - AstraBeacon.pressed(KEY_W, KEY_UP))
	if m != Vector2.ZERO and m != move_was:
		var best := -1
		var least := INF
		for i in spots.size():
			var d := spots[i] - spots[cursor]
			if i == cursor or d.normalized().dot(m.normalized()) < 0.4: continue
			var cost := d.length() * (4.0 - 3.0 * d.normalized().dot(m.normalized()))
			if cost < least:
				least = cost
				best = i
		if best >= 0:
			cursor = best
			Sfx.play(self, ShipSfx.blip(480.0), -26.0)
	move_was = m
	if Input.is_action_pressed("interact") and not down_before: toggle(cursor)
	var space := Input.is_physical_key_pressed(KEY_SPACE)
	if space and not space_was: fire()
	space_was = space

func toggle(i: int) -> void:
	if i in set_: set_.erase(i)
	elif set_.size() < HAVE:
		set_.append(i)
		Sfx.play_part(self, "pickaxe", -14.0, 0.0, 0.4, 1.3)
		return
	Sfx.play(self, ShipSfx.blip(260.0), -20.0)

func _unhandled_input(event: InputEvent) -> void:
	if looking and not firing and (event.is_action_pressed("ui_cancel") or event is InputEventKey and event.pressed and event.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		stop()

func fire() -> void:
	if set_.size() < HAVE:
		voice("%s first. I didn't carry three up here to bring one home." % ("All three of them" if set_.is_empty() else "The other%s" % ("" if set_.size() == 2 else " two")))
		return
	firing = true
	var c := player.camera as Camera2D
	for i: int in set_.duplicate():
		var p := spots[i]
		shake = 1.0
		Sfx.play_part(self, "thunder_loud", -12.0, 0.0, 1.6, 1.25)
		Puff.burst(self, p, Vector2(60, 16), 40, Color8(244, 250, 255), 1.0, Vector2(80, 340), 180.0, 500.0, Vector2(8, 20), 0.95, Vector2(0, -1))
		var r := slide(i, now, room_left, next)
		if now[i] == 0: voice("There was nothing left on that one. That was a loud noise, and that's all it was.")
		now[i] = 0
		await get_tree().create_timer(0.5).timeout
		Sfx.play_part(self, "stones_falling", -10.0, 0.0, 2.8, 0.7)
		for leg: Array in r.legs:
			room_left[leg[0]] -= leg[3]
			var to: Vector2 = Vector2(spots[leg[0]].x * 0.35, 80) if leg[1] == -1 else (spots[leg[0]] + Vector2(0, 120) if leg[1] == -2 else spots[leg[1]])
			var s := {"from": spots[leg[0]], "to": to, "t": 0.0, "n": maxi(leg[2], leg[3])}
			sliding.append(s)
			var long: float = 0.35 + s.from.distance_to(s.to) / 800.0
			while s.t < 1.0:
				await get_tree().physics_frame
				s.t += get_physics_process_delta_time() / long
				shake = maxf(shake, 0.35)
				Puff.burst(self, (s.from as Vector2).lerp(s.to, minf(s.t, 1.0)) + Vector2(randf_range(-60, 60), 0), Vector2(50, 20), 2, Color8(232, 243, 252), 0.9, Vector2(20, 120), 180.0, -40.0, Vector2(8, 22), 0.95)
			sliding.erase(s)
			if leg[1] >= 0: now[leg[1]] = r.s[leg[1]] if leg == r.legs[-1] else 0
		now = r.s
		room_left = r.h
		fallen += r.gap
		await get_tree().create_timer(0.7).timeout
	set_.clear()
	c.offset = c.offset.round()
	await get_tree().create_timer(1.2).timeout
	firing = false
	if fallen >= need:
		stop()
		bridge.set_deferred("disabled", false)
		finish()
		voice("HA! Look at that! That's a road! I'm going to talk about this for *years*.".replace("*", ""))
		return
	voice(["Not enough. It's %d, and the gap takes %d. It'll have blown out again by the time you've blinked. Look, it's snowing already.", "%d out of %d. Shame. Never mind, up here it snows faster than I can blow it up.", "%d, and we need %d. Think of what I said: who's smaller, stops."][fails % 3] % [fallen, need])
	failed()
	await get_tree().create_timer(1.4).timeout
	fallen = 0
	now = snow.duplicate()
	room_left = hollows.duplicate()

# ---------------------------------------------------------------- pictures
func pile(p: Vector2, wide: float, high: float, c := Color.WHITE) -> void:
	var n := int(wide / 8.0)
	for k in n:
		var u := (k + 0.5) / n * 2.0 - 1.0
		var h := roundf(high * sqrt(maxf(1.0 - u * u, 0.0)) * (0.92 + 0.08 * sin(k * 1.7 + p.x)) / 4.0) * 4.0
		var x := p.x - wide / 2.0 + k * 8.0
		draw_rect(Rect2(x, p.y - h - 4, 8, h + 14), Color8(92, 118, 158) * c)
		draw_rect(Rect2(x, p.y - h, 8, h + 6), Color8(196, 216, 236) * c)
		draw_rect(Rect2(x, p.y - h, 8, maxf(h * 0.62, 4.0)), Color8(234, 244, 252) * c)
		draw_rect(Rect2(x, p.y - h, 8, 6), Color.WHITE * c)

func _draw() -> void:
	for i in spots.size():                                             # the ways down: worn into the rock
		var to: Vector2 = spots[next[i]] if next[i] >= 0 else Vector2(spots[i].x * 0.35, 0)
		var n := int(spots[i].distance_to(to) / 8.0)
		for k in n:
			var u := float(k) / n
			var p := (spots[i].lerp(to, u) + Vector2(sin(u * 9.0 + i) * 16.0 * sin(u * PI), 0)).snapped(Vector2(4, 4))
			var w := 64.0 + 14.0 * sin(u * 13.0 + i * 2.0)
			draw_rect(Rect2(p - Vector2(w / 2.0 + 6, 0), Vector2(w + 12, 12)), Color8(66, 86, 120))
			draw_rect(Rect2(p - Vector2(w / 2.0, 0), Vector2(w, 12)), Color8(126, 150, 186))
			draw_rect(Rect2(p - Vector2(w / 2.0, 0), Vector2(14, 12)), Color8(158, 180, 210))
	for i in spots.size():
		if hollows[i] > 0:                                              # the hollow, on the way
			var to: Vector2 = spots[next[i]] if next[i] >= 0 else Vector2(spots[i].x * 0.35, 0)
			var p := spots[i].lerp(to, 0.45).snapped(Vector2(4, 4))
			var w := 100.0 + hollows[i] * 26.0
			for k in 5: draw_rect(Rect2(p.x - w / 2.0 + k * 9, p.y - 14 + k * 11, w - k * 18, 12), Color8(38, 54, 88))
			var full := float(hollows[i] - room_left[i]) / hollows[i]
			for k in 5: if 1.0 - k / 5.0 <= full + 0.01: draw_rect(Rect2(p.x - w / 2.0 + k * 9 + 4, p.y - 14 + k * 11, w - k * 18 - 8, 12), Color8(226, 239, 250))
	for i in spots.size():
		var p := spots[i]
		draw_rect(Rect2(p + Vector2(-134, 0), Vector2(268, 18)), Color8(66, 86, 120))      # its shelf
		draw_rect(Rect2(p + Vector2(-130, 2), Vector2(260, 12)), Color8(150, 172, 204))
		if now[i] > 0: pile(p + Vector2(0, 4), 236.0, 12.0 + now[i] * 19.0)
		var at := p + Vector2(112, 0)                                   # a stake with a mark for every bit of depth
		draw_rect(Rect2(at + Vector2(-5, -150), Vector2(12, 152)), HillsKit.INK)
		for k in 7: draw_rect(Rect2(at + Vector2(-3, -148 + k * 21), Vector2(8, 21)), Color8(222, 82, 66) if k % 2 else Color8(244, 240, 230))
	for s: Dictionary in sliding: pile((s.from as Vector2).lerp(s.to, minf(s.t, 1.0)) + Vector2(0, 30), 120.0 + s.n * 16.0, 40.0 + s.n * 8.0)
	if level > 0.0:                                                      # what lies in the gap
		var top := roundf(lerpf(floor_y, 0.0, level) / 2.0) * 2.0
		draw_rect(Rect2(-half - 14, top, half * 2.0 + 28, floor_y - top + 500.0), Color8(206, 224, 240))
		for k in 9: draw_rect(Rect2(-half - 14, top + 60 + k * 70, half * 2.0 + 28, 10), Color8(186, 208, 230))
		var x := -half - 14.0
		while x < half + 14.0:
			draw_texture_rect_region(SNOW, Rect2(x, top - 18, minf(256.0, half + 14.0 - x), 68), Rect2(0, 0, minf(128.0, (half + 14.0 - x) / 2.0), 34))
			x += 256.0

## Astrid, and the case with the charges.
func draw_front() -> void:
	if not here: return
	var at := board + Vector2(54, 0)
	var left := player != null and player.global_position.x < to_global(at).x
	Explorer.paint(front, at, "astrid", "idle", clock, 1.5, left)
	Explorer.eyes(front, at, "astrid", "idle", clock, 1.5, left, 0, "happy" if solved else ("up" if looking else ""), clock)
	for q: Array in [[86, -26, 44, 26], [94, -34, 28, 10]]: front.draw_rect(Rect2(board + Vector2(q[0] - 2, q[1] - 2), Vector2(q[2] + 4, q[3] + 4)), HillsKit.INK)
	front.draw_rect(Rect2(board + Vector2(86, -26), Vector2(44, 26)), Color8(206, 74, 60))
	front.draw_rect(Rect2(board + Vector2(86, -26), Vector2(44, 6)), Color8(240, 122, 96))
	front.draw_rect(Rect2(board + Vector2(102, -18), Vector2(12, 10)), Color8(250, 226, 120))

func pips(at: Vector2, n: int, of: int, c: Color, k := 1.0) -> void:
	for i in of:
		var p := at + Vector2((i - of / 2.0) * 26.0, 0) * k
		glow.draw_rect(Rect2(p, Vector2(22, 22) * k), HillsKit.INK)
		glow.draw_rect(Rect2(p + Vector2(4, 4) * k, Vector2(14, 14) * k), c if i < n else Color(c, 0.18))

func draw_glow() -> void:
	if shake > 0.0 and player: player.camera.offset += Vector2(randf_range(-7, 7), randf_range(-7, 7)) * shake * (1.0 if firing else 0.0)
	if not looking and not firing: return
	for i in spots.size():
		var p := spots[i]
		if now[i] > 0: pips(p + Vector2(0, 26), now[i], now[i], Color8(255, 255, 255), 1.15)
		if hollows[i] > 0:
			var to: Vector2 = spots[next[i]] if next[i] >= 0 else Vector2(spots[i].x * 0.35, 0)
			pips(p.lerp(to, 0.45) + Vector2(0, 4), room_left[i], hollows[i], Color8(110, 190, 255))
		var k := set_.find(i)
		if k >= 0:
			var at := p + Vector2(-96, -40)
			glow.draw_rect(Rect2(at - Vector2(28, 40), Vector2(56, 60)), HillsKit.INK)
			glow.draw_rect(Rect2(at - Vector2(24, 36), Vector2(48, 52)), Color8(206, 74, 60) if fmod(clock, 0.8) < 0.5 else Color8(250, 130, 90))
			GroveKit.text(glow, str(k + 1), at + Vector2(0, 10), Color.WHITE, 50)
	var c := PixelUI.GOOD if fallen >= need else PixelUI.GOLD            # how much the gap has, and wants
	for i in need: glow.draw_rect(Rect2((i - need / 2.0) * 44.0, 40, 38, 38), HillsKit.INK)
	for i in need: glow.draw_rect(Rect2((i - need / 2.0) * 44.0 + 6, 46, 26, 26), c if i < fallen else c.darkened(0.55))
	if firing: return
	var s := 1.0 + 0.04 * roundf(sin(clock * 6.0))
	for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]:
		var q := spots[cursor] + Vector2(0, -40) + Vector2(sx * 158, sy * 104) * s
		glow.draw_rect(Rect2(q - Vector2(maxf(sx, 0.0) * 40.0, 6), Vector2(40, 12)), PixelUI.GOLD)
		glow.draw_rect(Rect2(q - Vector2(6, maxf(sy, 0.0) * 40.0), Vector2(12, 40)), PixelUI.GOLD)

func draw_help() -> void:
	if not looking or firing: return
	var size := help.get_viewport_rect().size
	var keys := Rect2(size.x - 316, roundf(size.y * Letterbox.SHARE) + 14.0, 300, 104)
	help.draw_rect(keys, Color(0.05, 0.08, 0.12, 0.8))
	help.draw_rect(Rect2(keys.position, Vector2(3, 104)), PixelUI.GOLD)
	var acts := [["WASD", "LOOK"], ["F", "CHARGE %d OF 3" % mini(set_.size() + 1, 3)], ["SPACE", "FIRE"], ["E", "DONE"]]
	for i in 4:
		help.draw_string(GroveKit.FONT, keys.position + Vector2(14, 26 + i * 23), acts[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)
		help.draw_string(GroveKit.FONT, keys.position + Vector2(98, 26 + i * 23), acts[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var at := Vector2(16, roundf(size.y * Letterbox.SHARE) + 14.0)      # what Astrid said, to look at again
	help.draw_rect(Rect2(at, Vector2(352, 84)), Color(0.05, 0.08, 0.12, 0.8))
	help.draw_rect(Rect2(at, Vector2(3, 84)), PixelUI.TEAL)
	var lines := ["A SLIDE FILLS THE HOLLOW BELOW IT FIRST", "SMALLER THAN THE SNOW BELOW: IT STOPS", "AS BIG OR BIGGER: IT TAKES IT ALONG", "THE GAP TAKES %d" % need]
	for i in 4: help.draw_string(GroveKit.FONT, at + Vector2(12, 20 + i * 19), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.GOLD if i == 3 else PixelUI.TEXT)

func eye() -> Dictionary:
	if not here: return {"title": title, "goal": stage().to_upper(), "pieces": [], "spots": [[to_global(board)], [to_global(Vector2(0, 40))]], "steps": [[to_global(board) + Vector2(0, -60), "LOOK FROM HERE"]], "done": 0, "of": 3}
	var k := 0
	while k < set_.size() and k < way.size() and set_[k] == way[k]: k += 1
	if k < set_.size(): return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(board)], [to_global(Vector2(0, 40))]], "steps": [[to_global(spots[set_[k]]), "TAKE THIS ONE BACK"]], "done": k, "of": HAVE}
	if k == HAVE: return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(board)], [to_global(Vector2(0, 40))]], "steps": [[to_global(Vector2(0, 40)), "FIRE"]], "done": k, "of": HAVE}
	return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(board)], [to_global(Vector2(0, 40))]], "steps": [[to_global(spots[way[k]]), "CHARGE %d GOES HERE" % (k + 1)]], "done": k, "of": HAVE}
