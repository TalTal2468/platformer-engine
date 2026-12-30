class_name AnchorWall extends GrovePuzzle
## THE FIRST WALL. Four anchors, and a face of rock with a dozen places that would take one. The cadet looks at it from below, picks
## the places, and then climbs what they picked. Solid rock holds. Cracked rock breaks as soon as there is weight on it, and so does
## ice the sun shines on. Ice in the shade holds.
enum Rock {SOLID, CRACKED, ICE}
@export var spots := PackedVector2Array()       ## from the node, which stands at the foot
@export var kinds := PackedInt32Array()
@export var board := Vector2(-520, 0)            ## where one stands to look at it
@export var beam := PackedVector2Array()         ## where the sun falls on the face (a shape)
@export var top := Rect2()                       ## standing in here is up
@export var way := PackedInt32Array()            ## the way up, for Ojos
const HAVE := 4
const SPAN := 400.0
var rings: Array[HookRing] = []
var put: Array[int] = []
var looking := false
var cursor := 0
var from_floor := false
var broke := ""
var move_was := Vector2.ZERO
var face: Node2D
var help: Node2D

func set_up() -> void:
	face = Node2D.new()
	face.z_index = -1
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.draw.connect(draw_face)
	add_child(face)
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	help = Node2D.new()
	help.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	help.draw.connect(draw_help)
	layer.add_child(help)
	for i in spots.size():
		var r := HookRing.new()
		r.name = "Anchor%d" % i
		r.chain = 0.0
		r.position = spots[i]
		r.visible = false
		add_child(r)
		r.weak = not holds(i)
		r.torn_off.connect(func() -> void: broken(i))
		rings.append(r)
	var old: Array = GameState.grove.get("anchors", [])
	for i: Variant in old: if int(i) < spots.size(): set_anchor(int(i), true)

func restore() -> void: if put.is_empty(): for i in way: set_anchor(i, true)
func night() -> float: return HillsKit.in_scene(self).night() if HillsKit.in_scene(self) else 0.0
## (At night there is no sun, and all the ice holds.)
func in_sun(p: Vector2) -> bool: return night() < 0.5 and Geometry2D.is_point_in_polygon(p, beam)
func holds(i: int) -> bool: return kinds[i] == Rock.SOLID or kinds[i] == Rock.ICE and not in_sun(spots[i])

func set_anchor(i: int, on: bool) -> void:
	if on and i not in put: put.append(i)
	elif not on: put.erase(i)
	rings[i].visible = on
	rings[i].mend()
	GameState.grove["anchors"] = put.duplicate()

func broken(i: int) -> void:
	broke = "That rock was cracked." if kinds[i] == Rock.CRACKED else "The sun's on that ice. It let go."
	put.erase(i)
	GameState.grove["anchors"] = put.duplicate()
	get_tree().create_timer(1.2).timeout.connect(func() -> void: if i not in put: rings[i].visible = false)
	MiningState.say(self, broke, true)
	failed()

func at_board() -> bool: return player.is_on_floor() and player.global_position.distance_to(to_global(board)) < 90.0

func work(delta: float) -> void:
	for i in rings.size(): rings[i].weak = not solved and not holds(i)
	if solved: return
	if looking:
		look(delta)
		return
	widen(inside() and to_local(player.global_position).y < -120.0, 0.62, delta)
	if at_board():
		if not Quests.flags.has("gear_got"):
			if ask("LOOK AT THE WALL", to_global(board) + Vector2(0, -130)): MiningState.say(self, "Nothing on it to hold on to. I'd need anchors for that, and a hammer. Astrid has a set, in Nordhavn.", true)
		elif ask("LOOK AT THE WALL", to_global(board) + Vector2(0, -130)): start()
	if player.is_on_floor() and Rect2(top.position + global_position, top.size).has_point(player.global_position):
		finish()
		Quests.flag("climb_wall")

func start() -> void:
	looking = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	Letterbox.set_on(self, true)
	cursor = put[-1] if not put.is_empty() else 0
	view_to(true)

func stop() -> void:
	looking = false
	player.can_move = true
	Letterbox.set_on(self, false)
	view_to(false)
	Progress.touch()

## The whole face on the screen, and back to the cadet.
func view_to(on: bool) -> void:
	var c := player.camera as Camera2D
	if near_zoom == 0.0: near_zoom = player.base_zoom
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var mid := Vector2(0, spots[0].y)
	for s in spots: mid = Vector2(0, minf(mid.y, s.y))
	var want := get_viewport_rect().size.y / (absf(mid.y) + 620.0)
	tw.tween_property(player, "base_zoom", want if on else near_zoom, 0.9)
	tw.tween_property(c, "offset", Vector2(-board.x - 400.0, mid.y / 2.0 + 110.0) if on else Vector2.ZERO, 0.9)
	if not on: tw.chain().tween_callback(func() -> void: near_zoom = 0.0)

func look(delta: float) -> void:
	player.camera.zoom = player.camera.zoom.lerp(Vector2.ONE * player.base_zoom, minf(delta * 6.0, 1.0))      # (the cadet's own camera stands still while they do)
	if player.is_dead:
		stop()
		return
	var m := Vector2(AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT), AstraBeacon.pressed(KEY_S, KEY_DOWN) - AstraBeacon.pressed(KEY_W, KEY_UP))
	if m != Vector2.ZERO and m != move_was:
		var best := -1
		var least := INF
		for i in spots.size():
			var d := spots[i] - spots[cursor]
			if i == cursor or d.normalized().dot(m.normalized()) < 0.45: continue
			var cost := d.length() * (2.2 - d.normalized().dot(m.normalized()))
			if cost < least:
				least = cost
				best = i
		if best >= 0:
			cursor = best
			Sfx.play(self, ShipSfx.blip(480.0), -26.0)
	move_was = m
	if Input.is_action_pressed("interact") and not down_before: toggle(cursor)

func toggle(i: int) -> void:
	if i in put: set_anchor(i, false)
	elif put.size() < HAVE:
		set_anchor(i, true)
		Sfx.play_part(self, "pickaxe", -14.0, 0.0, 0.5, 1.4)
	else: Sfx.play(self, ShipSfx.blip(200.0), -20.0)

func _unhandled_input(event: InputEvent) -> void:
	if looking and (event.is_action_pressed("ui_cancel") or event is InputEventKey and event.pressed and event.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		stop()

# ---------------------------------------------------------------- what is on the rock
func draw_face() -> void:
	var c := face
	if beam.size() > 2: c.draw_colored_polygon(beam, Color(1.0, 0.94, 0.66, 0.26 * (1.0 - night())))
	for i in spots.size():
		var p := spots[i].snapped(Vector2(2, 2))
		if kinds[i] == Rock.ICE:                                        # a frozen seep, with icicles; in the sun it drips
			for q: Array in [[-34, -30, 68, 50], [-26, -40, 52, 70], [-42, -18, 84, 28]]: c.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(150, 206, 226))
			for q: Array in [[-26, -30, 30, 8], [-34, -14, 14, 18], [8, -36, 14, 6], [-10, -6, 34, 6]]: c.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(222, 244, 250))
			for k in 6: c.draw_rect(Rect2(p + Vector2(-34 + k * 12, 18), Vector2(6, 14 + (k * 7) % 5 * 6)), Color8(186, 226, 240))
			if in_sun(spots[i]): for k in 3:
				var u := fposmod(clock * 0.8 + k * 0.37, 1.0)
				c.draw_rect(Rect2(p + Vector2(-24 + k * 22, 34 + 190.0 * u * u), Vector2(4, 8)), Color(0.75, 0.93, 1.0, 1.0 - u))
		else:                                                            # a boss of paler rock
			for q: Array in [[-36, -22, 72, 40], [-28, -32, 56, 60]]: c.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(122, 108, 96))
			for q: Array in [[-32, -20, 64, 34], [-24, -28, 48, 50]]: c.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(196, 184, 166))
			c.draw_rect(Rect2(p + Vector2(-24, -28), Vector2(48, 6)), Color8(224, 214, 196))
			if kinds[i] == Rock.CRACKED: for q: Array in [[-6, -28, 4, 14], [-2, -16, 4, 10], [-8, -8, 8, 4], [-14, -6, 8, 4], [-18, -4, 4, 14], [2, -8, 10, 4], [10, -6, 4, 12], [12, 4, 10, 4], [-4, -6, 4, 18], [0, 10, 4, 12], [-24, 8, 8, 4]]:
				c.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(74, 62, 60))

func _draw() -> void:                                                    # the box the gear lies in
	var on := Quests.flags.has("gear_got")
	HillsKit.picture(self, Rect2(0, 64, 40, 32), board + Vector2(70, 2), false, Color.WHITE if on else Color(0.8, 0.8, 0.86))

func draw_glow() -> void:
	face.queue_redraw()
	help.queue_redraw()
	if not looking: return
	var chain := put.duplicate()                                         # the ones in place, from the lowest up
	chain.sort_custom(func(a: int, b: int) -> bool: return spots[a].y > spots[b].y)
	var at := spots[cursor]
	for k in 64:                                                         # how far a rope goes from here
		var q := at + Vector2.from_angle(k * TAU / 64.0) * SPAN
		glow.draw_rect(Rect2(q.snapped(Vector2(4, 4)) - Vector2(6, 6), Vector2(12, 12)), Color(HillsKit.AMBER, 0.85))
	for i in chain.size() - 1: GroveKit.cord(glow, spots[chain[i]], spots[chain[i + 1]], 14.0, Color(PixelUI.GOOD if spots[chain[i]].distance_to(spots[chain[i + 1]]) <= SPAN else PixelUI.BAD, 0.9), 8.0)
	var s := 46.0 + 4.0 * roundf(sin(clock * 6.0))
	for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]:
		var q := at + Vector2(sx, sy) * s
		glow.draw_rect(Rect2(q - Vector2(maxf(sx, 0.0) * 24.0, 4), Vector2(24, 8)), PixelUI.GOLD)
		glow.draw_rect(Rect2(q - Vector2(4, maxf(sy, 0.0) * 24.0), Vector2(8, 24)), PixelUI.GOLD)
	GroveKit.text(glow, ["ROCK", "CRACKED ROCK", "ICE, IN THE SUN" if in_sun(at) else "ICE, IN THE SHADE"][kinds[cursor]], at + Vector2(0, -80), PixelUI.GOLD, 60)

## The keys, on the screen and not on the rock.
func draw_help() -> void:
	if not looking: return
	var size := help.get_viewport_rect().size
	var y := roundf(size.y * (1.0 - Letterbox.SHARE)) - 18.0
	help.draw_rect(Rect2(size.x / 2.0 - 330, y - 70, 660, 84), Color(0.05, 0.08, 0.12, 0.78))
	help.draw_rect(Rect2(size.x / 2.0 - 330, y - 70, 660, 2), PixelUI.BORDER)
	GroveKit.text(help, "WASD  LOOK        F  ANCHOR, OR TAKE IT BACK        E  DONE", Vector2(size.x / 2.0, y), Color.WHITE, 20)
	for i in HAVE:
		var at := Vector2(roundf(size.x / 2.0) - 74 + i * 40, y - 58)
		var c := PixelUI.GOLD if i < HAVE - put.size() else Color(1, 1, 1, 0.2)
		for q: Array in [[0, 0, 28, 8], [0, 8, 8, 14], [20, 8, 8, 14], [0, 22, 28, 8]]:
			help.draw_rect(Rect2(at + Vector2(q[0], q[1]) - Vector2(2, 2), Vector2(q[2] + 4, q[3] + 4)), Color(HillsKit.INK, c.a))
		for q: Array in [[0, 0, 28, 8], [0, 8, 8, 14], [20, 8, 8, 14], [0, 22, 28, 8]]: help.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), c)

func eye() -> Dictionary:
	for i in way.size(): if way[i] not in put: return {"title": title, "goal": goal, "pieces": [[to_global(board), "LOOK FROM HERE"]], "steps": [[to_global(spots[way[i]]), "THIS ONE HOLDS"]], "done": i, "of": way.size()}
	return {"title": title, "goal": goal, "pieces": [], "steps": [[to_global(spots[way[0]]), "START HERE"]], "done": way.size(), "of": way.size()}
