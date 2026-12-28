class_name SideRoom extends Node2D
## A room of a quest's, far under the level (reached by RoomDoors): makes its own floor and walls, draws itself, and holds
## the camera inside. The node sits on the left end of its floor. What there is to do in it are other nodes.

enum Place {METRO, COLD, TEMPLE, ENGINE}
@export var size := Vector2(1300, 400)
@export var place := Place.METRO
@export var title := ""
## Set in Quests.flags the first time the cadet is in here.
@export var flag := ""
## The quest whose end lights the place up.
@export var quest := ""
## Ledges, from the left end of the floor (one can jump up through them).
@export var ledges: Array[Rect2] = []
## What of the level would show in here (rain ...).
@export var outside: Array[NodePath] = []

const TEMPLE_WALL := preload("res://Assets/Planet1/temple_wall.png")
const TEMPLE_FRIEZE := preload("res://Assets/Planet1/temple_frieze.png")
const TEMPLE_PILLAR := preload("res://Assets/Planet1/temple_pillar.png")
const ROCK := [preload("res://Assets/Planet1/rock_fill.png"), preload("res://Assets/Planet1/ice_fill.png")]
const ROOTS := [preload("res://Assets/Planet1/cave_root_0.png"), preload("res://Assets/Planet1/cave_root_1.png"), preload("res://Assets/Planet1/cave_root_2.png")]
const GEMS := [preload("res://Assets/Planet1/cave_crystal_0.png"), preload("res://Assets/Planet1/cave_crystal_1.png")]
const AROUND := 1500.0
var player: Player
var inside := false
var clock := 0.0
var lit := 0.0
var live: Node2D
var limits := []
var put_away := []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -4
	z_as_relative = false
	material = unshaded()
	player = get_tree().get_first_node_in_group("player") as Player
	var body := StaticBody2D.new()
	body.collision_layer = 255
	add_child(body)
	for w: Rect2 in [Rect2(-300, 0, size.x + 600, 300), Rect2(-300, -size.y - 300, size.x + 600, 300), Rect2(-300, -size.y, 300, size.y), Rect2(size.x, -size.y, 300, size.y)]: solid(body, w, false)
	for l in ledges: solid(body, l, true)
	live = Node2D.new()
	live.material = unshaded()
	live.draw.connect(draw_live)
	add_child(live)

static func unshaded() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m

func solid(body: StaticBody2D, r: Rect2, one_way: bool) -> void:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = one_way
	body.add_child(c)

func _process(delta: float) -> void:
	if player == null: return
	var now := Rect2(global_position + Vector2(-20, -size.y - 20), size + Vector2(40, 40)).has_point(player.global_position + Vector2(0, -20))
	if now != inside: enter(now)
	if not inside: return
	clock += delta
	lit = move_toward(lit, 1.0 if Quests.has(quest, "power") or Quests.ready_to_hand_in(quest) or Quests.done(quest) else 0.0, delta * 0.7)
	live.queue_redraw()

func enter(on: bool) -> void:
	inside = on
	var cam := player.camera as Camera2D
	if on:
		if flag != "": Quests.flag(flag)
		if title != "": Field.notice.emit(title)
		for p in outside:
			var n := get_node_or_null(p) as CanvasItem
			if n and n.visible:
				n.hide()
				put_away.append(n)
		if cam:
			limits = [cam.limit_left, cam.limit_right, cam.limit_top, cam.limit_bottom]
			var side := AROUND - 100.0 if place == Place.TEMPLE else 80.0        # (not much more than the room, where it is wide enough)
			cam.limit_left = int(global_position.x - side)
			cam.limit_right = int(global_position.x + size.x + side)
			cam.limit_top = int(global_position.y - (AROUND if place == Place.TEMPLE else size.y + 90.0))
			cam.limit_bottom = int(global_position.y + 120.0)           # (little of the ground, much of the room)
			cam.reset_smoothing()
	else:
		for n: Variant in put_away: if is_instance_valid(n): n.show()
		put_away.clear()
		if cam and limits.size() == 4:
			cam.limit_left = limits[0]
			cam.limit_right = limits[1]
			cam.limit_top = limits[2]
			cam.limit_bottom = limits[3]
			cam.reset_smoothing()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
static func dice(a: float, c := 0.0) -> float: return fposmod(sin(a * 12.9898 + c * 78.233) * 43758.5453, 1.0)

func _draw() -> void:
	surround()
	match place:
		Place.METRO: metro()
		Place.COLD: cold()
		Place.ENGINE: hall()
		_: temple()
	for l in ledges:
		var c: Color = [Color8(72, 104, 100), Color8(150, 176, 214), Color8(112, 106, 126), Color8(196, 132, 90)][place]
		var r := l
		if place == Place.METRO: for x: float in [r.position.x + 6, r.end.x - 14]:            # iron legs
			b(x, r.end.y, 8, -r.end.y, Color8(24, 32, 40)); b(x + 2, r.end.y, 3, -r.end.y, Color8(98, 146, 134))
		if place == Place.COLD: for x: float in [r.position.x + 4, r.end.x - 10]:             # hung from the roof
			b(x, -size.y + 60, 6, r.position.y + size.y - 60, Color8(28, 38, 74)); b(x + 2, -size.y + 60, 2, r.position.y + size.y - 60, Color8(120, 150, 206))
		if r.size.x > 250.0 and place in [Place.METRO, Place.COLD]:                          # a railing behind the long ones
			b(r.position.x, r.position.y - 42, r.size.x, 4, c.lightened(0.2)); b(r.position.x, r.position.y - 22, r.size.x, 2, c.darkened(0.2))
			for i in int(r.size.x / 36.0) + 1: b(minf(r.position.x + i * 36.0, r.end.x - 4), r.position.y - 42, 4, 42, c.darkened(0.1))
		b(r.position.x, r.position.y, r.size.x, r.size.y, c.darkened(0.5))
		b(r.position.x + 2, r.position.y + 2, r.size.x - 4, r.size.y - 4, c)
		b(r.position.x, r.position.y, r.size.x, 4, c.lightened(0.35))
		for i in int(r.size.x / 32.0): b(r.position.x + i * 32 + 30, r.position.y + 4, 2, r.size.y - 6, c.darkened(0.35))
		if place == Place.COLD: b(r.position.x, r.position.y - 2, r.size.x, 4, Color8(230, 244, 255)); for i in int(r.size.x / 18.0): b(r.position.x + 4 + i * 18, r.end.y, 4, 4 + int(dice(i, 2.0) * 10.0), Color8(214, 236, 255))

## What lies past the walls, as far as the camera sees: rock, darker the further from the room, a rim of rough stones where
## the room was cut into it, and whatever runs or grows through it there.
func surround() -> void:
	var tone: Color = [Color(1.15, 1.35, 1.6), Color(0.62, 0.72, 0.95), Color(1.25, 1.15, 1.45), Color(2.0, 1.25, 0.95)][place]
	var all := Rect2(-AROUND, -AROUND, size.x + AROUND * 2.0, AROUND * 2.0)
	var fill: Texture2D = ROCK[1 if place == Place.COLD else 0]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	draw_texture_rect(fill, Rect2(all.position / 2.0, all.size / 2.0), true, tone)
	draw_set_transform(Vector2.ZERO)
	var dark: Color = [Color8(12, 14, 24), Color8(10, 16, 38), Color8(16, 12, 24), Color8(36, 16, 22)][place]
	for k in 7:                                                                    # darker outwards, in steps
		var r := Rect2(0, -size.y, size.x, size.y).grow(40.0 + k * 46.0)
		for q: Rect2 in [Rect2(all.position, Vector2(all.size.x, r.position.y - all.position.y)), Rect2(all.position.x, r.end.y, all.size.x, all.end.y - r.end.y), Rect2(all.position.x, r.position.y, r.position.x - all.position.x, r.size.y), Rect2(r.end.x, r.position.y, all.end.x - r.end.x, r.size.y)]:
			if q.size.x > 0.0 and q.size.y > 0.0: draw_rect(q, Color(dark, 0.2))
	var stone: Color = [Color8(66, 80, 88), Color8(70, 96, 156), Color8(92, 86, 108), Color8(156, 100, 76)][place]
	for side in 3:                                                                 # left, right, top
		var long := size.y + 30.0 if side < 2 else size.x + 60.0
		var at := 0.0
		var i := 0
		while at < long:
			var w := 22.0 + int(dice(i, 4.0 + side) * 6.0) * 6.0
			var out := 16.0 + int(dice(i, 7.0 + side) * 5.0) * 4.0
			var c := stone.darkened(0.25 + dice(i, 9.0 + side) * 0.28)
			var r := Rect2(-out, -size.y - 30.0 + at, out + 2.0, w) if side == 0 else (Rect2(size.x - 2.0, -size.y - 30.0 + at, out + 2.0, w) if side == 1 else Rect2(-30.0 + at, -size.y - out, w, out + 2.0))
			draw_rect(r, dark); draw_rect(r.grow_individual(-2, -2, -2, -2), c); draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 2)), c.lightened(0.28)); draw_rect(Rect2(r.position.x + 2, r.end.y - 6, r.size.x - 4, 4), c.darkened(0.3))
			if dice(i, 11.0 + side) > 0.6: b(r.position.x + 6, r.position.y + r.size.y * 0.5, 6, 2, c.darkened(0.45))
			at += w
			i += 1
	match place:
		Place.METRO:                                                               # pipes and cables that go on into the ground
			for q: Array in [[-300.0, 10.0, Color8(96, 74, 62)], [-272.0, 6.0, Color8(58, 92, 90)], [-90.0, 14.0, Color8(70, 72, 84)]]:
				for s: float in [-AROUND, size.x + 14.0]:
					b(s, q[0] - 2, AROUND - 14.0, q[1] + 4, dark); b(s, q[0], AROUND - 14.0, q[1], q[2]); b(s, q[0], AROUND - 14.0, 2, (q[2] as Color).lightened(0.35))
					for k in 12: b(s + 30.0 + k * 118.0, q[0] - 4, 10, q[1] + 8, dark); b(s + 32.0 + k * 118.0, q[0] - 2, 6, q[1] + 4, (q[2] as Color).lightened(0.15))
		Place.COLD:                                                                # frost, thick where the cold gets out
			for side: float in [-1.0, 1.0]: for k in 26: b((-46.0 if side < 0.0 else size.x + 10.0) + dice(k, 1.0) * 20.0, -size.y + k * 20.0, 12 + int(dice(k, 2.0) * 5.0) * 4, 2, Color(0.8, 0.92, 1.0, 0.35))
		Place.TEMPLE, Place.ENGINE:
			for k in 34:                                                           # roots from above, and crystal in the rock
				var x := snappedf(-560.0 + k * (size.x + 1120.0) / 34.0 + dice(k, 1.0) * 24.0, 2.0)
				if place == Place.TEMPLE and (x < -40.0 or x > size.x + 10.0) and k % 2: draw_texture_rect(ROOTS[k % 3], Rect2(x, -size.y - 190.0 + dice(k, 5.0) * 560.0, 28, 80), false, Color(0.75, 0.7, 0.85))
				if k % 3 == 0 and (x < -90.0 or x > size.x + 50.0): draw_texture_rect(GEMS[k % 2], Rect2(x, snappedf(-size.y * dice(k, 6.0) * 1.2 + 40.0, 2.0), 48, 44), false, Color(0.7, 0.75, 0.85) if place == Place.TEMPLE else Color(1.0, 0.72, 0.5))

## The old line's station: a tiled vault over the platform, tunnels at both ends, and the last train at its stop.
func metro() -> void:
	b(0, -size.y, size.x, size.y, Color8(34, 44, 50))
	var bays := int(size.x / 250.0)
	var wide := size.x / bays
	for row in int(size.y / 18.0): for i in int(size.x / 36.0) + 1:                # tiles, some gone, darker towards the top
		var x := i * 36.0 - (18.0 if row % 2 else 0.0)
		var y := -size.y + row * 18.0
		var d := dice(i, row)
		if d < 0.05: continue
		var c := Color8(92, 118, 108).lerp(Color8(116, 136, 118), d)
		if y > -196.0 and y < -158.0: c = Color8(168, 66, 58).lerp(Color8(190, 88, 70), d)
		elif y > -158.0: c = Color8(76, 96, 100).lerp(Color8(92, 112, 110), d)
		var r := Rect2(x + 1, y + 1, 34, 16).intersection(Rect2(0, -size.y, size.x, size.y))
		if r.size.x > 0.0: draw_rect(r, c.darkened(0.3 + 0.35 * clampf(-(y + 200.0) / (size.y - 200.0), 0.0, 1.0)))
	b(0, -198, size.x, 4, Color8(206, 176, 116)); b(0, -160, size.x, 4, Color8(206, 176, 116))
	for i in bays:                                                                 # the vault: an arch from column to column
		var mid := (i + 0.5) * wide
		for k in int(wide / 8.0):
			var x := i * wide + k * 8.0
			var up := roundf(130.0 * sqrt(maxf(1.0 - pow((x + 4.0 - mid) / (wide * 0.5), 2.0), 0.0)) / 4.0) * 4.0
			b(x, -size.y, 8, 150.0 - up, Color8(26, 32, 42)); b(x, -size.y + 150.0 - up, 8, 8, Color8(96, 110, 112)); b(x, -size.y + 158.0 - up, 8, 6, Color8(52, 64, 70))
		if i % 2 == 0 and i > 0 and i < bays - 1:                                  # the station's name, over the platform
			b(mid - 74, -330, 148, 44, Color8(24, 30, 38)); b(mid - 70, -326, 140, 36, Color8(226, 214, 180)); b(mid - 70, -314, 140, 12, Color8(178, 52, 50)); b(mid - 14, -326, 28, 36, Color8(178, 52, 50)); b(mid - 8, -320, 16, 24, Color8(226, 214, 180))
		elif i > 0 and i < bays - 1:                                               # posters nobody took down
			for s: float in [-52.0, 8.0]:
				var c: Color = [Color8(206, 96, 74), Color8(92, 142, 150), Color8(214, 170, 90), Color8(130, 102, 150)][(i + int(s > 0.0)) % 4]
				b(mid + s, -330, 48, 70, Color8(24, 30, 38)); b(mid + s + 3, -327, 42, 64, c.darkened(0.2)); b(mid + s + 8, -320, 32, 24, c.lightened(0.3)); b(mid + s + 16, -314, 16, 18, c.darkened(0.5)); for k in 3: b(mid + s + 8, -288 + k * 8, 32 - k * 7, 3, Color8(232, 224, 200, 180))
	train(size.x - 1010.0)
	for s: float in [0.0, 1.0]:                                                    # the tunnels
		for k in 30:
			var y := -8.0 - k * 7.0
			var w := roundf(150.0 * sqrt(1.0 - pow(k / 30.0, 2.0)) / 4.0) * 4.0
			b(size.x - w - 12.0 if s > 0.0 else 0.0, y - 7, w + 12.0, 7, Color8(104, 116, 118)); b(size.x - w if s > 0.0 else 0.0, y - 7, w, 7, Color8(14, 16, 26))
	for i in bays + 1:                                                             # iron columns in front of it all
		var x := i * wide
		b(x - 12, -size.y + 146, 24, size.y - 146, Color8(24, 32, 40)); b(x - 8, -size.y + 146, 16, size.y - 146, Color8(48, 82, 80)); b(x - 8, -size.y + 146, 4, size.y - 146, Color8(98, 146, 134))
		for k in 3: b(x - 28 + k * 5, -size.y + 128 + k * 9, 56 - k * 10, 9, Color8(48, 82, 80)); b(x - 28 + k * 5, -size.y + 128 + k * 9, 56 - k * 10, 2, Color8(98, 146, 134))
		for k in 6: b(x - 2, -size.y + 176 + k * 62, 4, 4, Color8(150, 190, 172))
		b(x - 18, -26, 36, 26, Color8(24, 32, 40)); b(x - 16, -24, 32, 24, Color8(60, 98, 94)); b(x - 16, -24, 32, 4, Color8(112, 160, 146))
	for x: float in [420.0, 660.0]:                                                 # benches
		b(x, -30, 92, 6, Color8(150, 96, 62)); b(x, -30, 92, 2, Color8(206, 144, 92)); b(x, -54, 92, 8, Color8(134, 82, 58)); b(x, -54, 92, 2, Color8(190, 126, 84)); for k: float in [8.0, 78.0]: b(x + k, -54, 6, 54, Color8(34, 42, 50))
	b(0, -10, size.x, 10, Color8(196, 158, 66)); for i in int(size.x / 24.0): if dice(i, 9.0) > 0.2: b(i * 24, -10, 14, 4, Color8(244, 212, 116))
	ground(Color8(150, 154, 156), Color8(74, 78, 92), Color8(46, 48, 62))

func ground(top: Color, face: Color, deep: Color) -> void:
	b(-AROUND, 0, size.x + AROUND * 2.0, 6, top); b(-AROUND, 6, size.x + AROUND * 2.0, 34, face); b(-AROUND, 40, size.x + AROUND * 2.0, 8, deep)
	for i in int(size.x / 50.0) + 1: b(i * 50, 6, 2, 34, deep); if dice(i, 3.0) > 0.6: b(i * 50 + 12, 16 + int(dice(i, 4.0) * 4.0) * 4, 20, 2, face.lightened(0.12))

func train(x: float) -> void:                                                      # the last one, still at its stop
	var red := Color8(168, 56, 52)
	for car in 2:
		var at := x + car * 440.0
		b(at, -190, 430, 182, Color8(24, 22, 32)); b(at + 4, -186, 422, 170, red); b(at + 4, -186, 422, 8, Color8(226, 120, 92)); b(at + 4, -178, 422, 6, red.darkened(0.3))
		b(at + 4, -98, 422, 26, Color8(236, 216, 172)); b(at + 4, -74, 422, 4, Color8(160, 138, 108)); b(at + 4, -40, 422, 24, red.darkened(0.35)); b(at + 4, -16, 422, 8, Color8(36, 34, 46))
		for i in 4: b(at + 20 + i * 104, -164, 62, 58, Color8(24, 22, 32))
		for i in 3: b(at + 86 + i * 104, -170, 34, 154, Color8(24, 22, 32)); b(at + 89 + i * 104, -167, 13, 148, red.darkened(0.12)); b(at + 104 + i * 104, -167, 13, 148, red.darkened(0.12)); b(at + 91 + i * 104, -160, 9, 50, Color8(60, 74, 86)); b(at + 106 + i * 104, -160, 9, 50, Color8(60, 74, 86))
		for i in 3: b(at + 40 + i * 140, -200, 60, 12, Color8(52, 54, 68)); b(at + 40 + i * 140, -200, 60, 3, Color8(102, 106, 122))
		for i in 6: b(at + 14 + i * 70, -30 + (i * 5) % 9, 26, 3, red.darkened(0.55))
	b(x - 14, -160, 14, 150, Color8(24, 22, 32)); b(x - 10, -156, 10, 140, Color8(226, 120, 92)); b(x - 10, -140, 10, 40, Color8(60, 74, 86))
	b(x + 430, -170, 10, 150, Color8(30, 30, 40)); for k in 9: b(x + 430, -168 + k * 16, 10, 3, Color8(70, 72, 88))

## The cold store: container racks up to the roof, a crane over them, catwalks between.
func cold() -> void:
	b(0, -size.y, size.x, size.y, Color8(40, 56, 100))
	for i in int(size.x / 18.0): b(i * 18, -size.y, 8, size.y, Color8(50, 70, 118)); b(i * 18 + 8, -size.y, 2, size.y, Color8(28, 42, 80))
	for i in int(size.x / 380.0):                                                  # windows of ice, high up
		var x := 130.0 + i * 380.0
		b(x, -size.y + 86, 130, 60, Color8(24, 34, 70)); for k in 4: b(x + 4 + k * 31, -size.y + 90, 28, 52, Color8(84, 150, 196)); b(x + 4 + k * 31, -size.y + 90, 28, 10 + (k * 7) % 16, Color8(190, 232, 250)); b(x + 8 + k * 31, -size.y + 118, 12, 3, Color8(170, 222, 246))
	for i in int((size.x - 160.0) / 200.0):                                        # the racks
		var x := 160.0 + i * 200.0
		for post: float in [-6.0, 188.0]: b(x + post, -430, 8, 430, Color8(28, 38, 74)); b(x + post, -430, 3, 430, Color8(250, 150, 70))
		for k in 5:
			var y := -(k + 1) * 84.0 + 6.0
			b(x - 6, y + 72, 202, 6, Color8(250, 150, 70)); b(x - 6, y + 76, 202, 4, Color8(130, 66, 58))
			if dice(i, 20.0 + k) < 0.16: continue
			var c: Color = [Color8(196, 92, 62), Color8(62, 140, 160), Color8(204, 162, 80), Color8(92, 100, 164), Color8(160, 74, 98), Color8(170, 186, 214)][int(dice(i, 10.0 + k) * 6.0) % 6].darkened(0.18 + k * 0.05)
			b(x + 6, y, 178, 72, c.darkened(0.6)); b(x + 8, y + 2, 174, 68, c)
			for q in 11: b(x + 12 + q * 15.5, y + 8, 6, 58, c.darkened(0.22)); b(x + 18 + q * 15.5, y + 8, 2, 58, c.lightened(0.12))
			if dice(i, 30.0 + k) > 0.6: b(x + 60, y + 24, 64, 24, c.darkened(0.45)); draw_string(PixelUI.font(), Vector2(x + 68, y + 43), "ARRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(226, 240, 255))
			b(x + 6, y - 4, 178, 6, Color8(230, 244, 255)); for q in 9: b(x + 10 + q * 20, y + 2, 4, 4 + int(dice(i * 9 + q, k) * 16.0), Color8(214, 236, 255))
	b(0, -size.y, size.x, 40, Color8(26, 36, 74)); b(0, -size.y + 40, size.x, 4, Color8(110, 140, 200)); b(0, -size.y + 52, size.x, 12, Color8(214, 120, 62)); b(0, -size.y + 52, size.x, 3, Color8(255, 186, 110))
	for i in int(size.x / 40.0): b(i * 40, -size.y + 44, 4, 8, Color8(110, 140, 200))
	for i in int(size.x / 22.0): b(i * 22 + 4, -size.y + 64, 6, 6 + int(dice(i, 8.0) * 7.0) * 4, Color8(200, 228, 252)); b(i * 22 + 6, -size.y + 64, 2, 10 + int(dice(i, 8.0) * 7.0) * 4, Color.WHITE)
	ground(Color8(236, 247, 255), Color8(136, 176, 224), Color8(72, 102, 160))
	for i in 40: b(dice(i, 5.0) * size.x, 12 + int(dice(i, 6.0) * 4.0) * 6, 20 + dice(i, 7.0) * 40.0, 2, Color8(206, 230, 252))
	for i in 9:                                                                    # snow blown into the corners
		b(0, -6 * (i + 1), 90 - i * 10, 6, Color8(226, 241, 255)); b(size.x - 90 + i * 10, -6 * (i + 1), 90 - i * 10, 6, Color8(226, 241, 255))

## Under the dune: a hall of the builders, half full of sand, round one great machine.
func hall() -> void:
	var tone := Color(1.0, 0.72, 0.56)
	for ty in ceili(size.y / 128.0): for tx in ceili(size.x / 128.0):
		var r := Rect2(tx * 128.0, -size.y + ty * 128.0, 128, 128).intersection(Rect2(0, -size.y, size.x, size.y))
		draw_texture_rect_region(TEMPLE_WALL, r, Rect2(Vector2.ZERO, r.size / 2.0), tone)
	var stone := Color8(196, 132, 90)
	for i in 8: b(0, -size.y + i * 22, size.x, 22, Color(0.08, 0.03, 0.06, 0.5 - i * 0.06))
	for x: float in [size.x * 0.12, size.x * 0.25, size.x * 0.75, size.x * 0.88]:      # niches, with a builder in each
		for k in 40: b(x - 46 + maxf(0.0, k - 26) * 2.0, -70 - k * 7, 92 - maxf(0.0, k - 26) * 4.0, 7, Color8(48, 28, 34))
		b(x - 54, -74, 108, 10, stone); b(x - 54, -74, 108, 3, stone.lightened(0.4)); b(x - 46, -64, 92, 64, stone.darkened(0.35)); b(x - 46, -64, 92, 4, stone.darkened(0.55))
		var g := Color8(150, 96, 72)
		b(x - 20, -190, 40, 116, g); b(x - 20, -190, 8, 116, g.lightened(0.25)); b(x + 12, -190, 8, 116, g.darkened(0.3)); b(x - 32, -178, 12, 66, g.darkened(0.1)); b(x + 20, -178, 12, 66, g.darkened(0.3)); b(x - 4, -120, 8, 46, g.darkened(0.4))
		b(x - 16, -238, 32, 44, g); b(x - 16, -238, 32, 6, g.lightened(0.3)); b(x - 22, -230, 6, 24, g.darkened(0.15)); b(x + 16, -230, 6, 24, g.darkened(0.3)); b(x - 10, -222, 20, 8, Color8(48, 28, 34)); b(x - 8, -206, 16, 3, g.darkened(0.35))
		b(x - 14, -160, 28, 24, g.darkened(0.45))
	for x: float in [30.0, size.x * 0.185, size.x * 0.32, size.x * 0.68, size.x * 0.815, size.x - 30.0]:     # columns up to the roof
		b(x - 26, -size.y, 52, size.y, Color8(70, 40, 40)); b(x - 22, -size.y, 44, size.y, stone.darkened(0.18)); b(x - 22, -size.y, 8, size.y, stone.lightened(0.15)); b(x + 12, -size.y, 10, size.y, stone.darkened(0.42))
		for k in int(size.y / 56.0): b(x - 22, -k * 56.0 - 50, 44, 4, Color8(70, 40, 40)); if k % 3 == 1: b(x - 6, -k * 56.0 - 34, 12, 4, Color8(70, 40, 40)); b(x - 2, -k * 56.0 - 40, 4, 16, Color8(70, 40, 40))
		for y: float in [-size.y + 34.0, -34.0]: b(x - 34, y, 68, 34, Color8(70, 40, 40)); b(x - 32, y + 2, 64, 30, stone); b(x - 32, y + 2, 64, 4, stone.lightened(0.4))
	for tx in ceili(size.x / 128.0):
		var w := minf(128.0, size.x - tx * 128.0)
		draw_texture_rect_region(TEMPLE_FRIEZE, Rect2(tx * 128.0, -size.y + 6, w, 28), Rect2(0, 0, w / 2.0, 12), tone.lightened(0.2))
	for i in int(size.x / 4.0):                                                    # sand, heaped at the walls
		var x := i * 4.0
		var y := 150.0 * pow(maxf(1.0 - (size.x - x) / 300.0, 0.0), 1.6) + 40.0 * pow(maxf(1.0 - absf(x - size.x * 0.3) / 150.0, 0.0), 1.3) + 34.0 * pow(maxf(1.0 - absf(x - size.x * 0.7) / 130.0, 0.0), 1.3)
		y = roundf(y / 2.0) * 2.0
		if y > 0.0: b(x, -y, 4, y, Color8(206, 130, 88)); b(x, -y, 4, 4, Color8(250, 190, 126)); if y > 24.0 and i % 5 < 3: b(x, -y + 14 + (i / 5) % 3 * 6, 4, 2, Color8(180, 106, 78))
	ground(stone.lightened(0.35), stone.darkened(0.25), stone.darkened(0.6))

func temple() -> void:
	var tone := Color(1.0, 0.72, 0.56) if place == Place.ENGINE else Color(0.92, 0.95, 1.05)
	for ty in ceili(size.y / 128.0): for tx in ceili(size.x / 128.0):
		var r := Rect2(tx * 128.0, -size.y + ty * 128.0, 128, 128).intersection(Rect2(0, -size.y, size.x, size.y))
		draw_texture_rect_region(TEMPLE_WALL, r, Rect2(Vector2.ZERO, r.size / 2.0), tone)
	for tx in ceili(size.x / 128.0):
		var w := minf(128.0, size.x - tx * 128.0)
		draw_texture_rect_region(TEMPLE_FRIEZE, Rect2(tx * 128.0, -size.y + 8, w, 24), Rect2(0, 0, w / 2.0, 12), tone)
	for x: float in [30.0, size.x - 30.0] + ([size.x * 0.24, size.x * 0.76] if place == Place.ENGINE else []): draw_texture_rect_region(TEMPLE_PILLAR, Rect2(x - 18, -176, 36, 176), Rect2(0, 0, 18, 88), tone.lightened(0.1))
	for k in 5: b(0, -size.y + k * 14, size.x, 14, Color(0.04, 0.03, 0.08, 0.4 - k * 0.08)); b(0, -(k + 1) * 9, size.x, 9, Color(0.04, 0.03, 0.08, 0.3 - k * 0.06))
	if place == Place.TEMPLE: sun_temple()
	var c := Color8(196, 132, 90) if place == Place.ENGINE else Color8(118, 114, 134)
	if place == Place.TEMPLE:
		for i in int(size.x / 46.0) + 1:                                           # broken flags, moss between them
			var w := minf(44.0, size.x - i * 46.0)
			if w < 6.0: continue
			var d := c.darkened(0.1 + dice(i, 21.0) * 0.16)
			b(i * 46, 0, w + 2, 34, c.darkened(0.65)); b(i * 46, 0, w, 6, d.lightened(0.25)); b(i * 46, 6, w, 24, d.darkened(0.25)); if dice(i, 22.0) > 0.55: b(i * 46 + 10, 12, 14, 2, d.darkened(0.5)); b(i * 46 + 22, 14, 2, 8, d.darkened(0.5))
			if dice(i, 23.0) > 0.5: b(i * 46 - 4, -2, 14, 4, Color8(44, 120, 96)); b(i * 46, 2, 4, 6 + int(dice(i, 24.0) * 4.0) * 2, Color8(34, 96, 82))
		for i in 30: b(-20 + i * (size.x + 40.0) / 30.0, 34, 24 + dice(i, 25.0) * 18.0, 8, Color8(52, 46, 64).darkened(dice(i, 26.0) * 0.3))
		return
	b(-AROUND, 0, size.x + AROUND * 2.0, 6, c.lightened(0.2)); b(-AROUND, 6, size.x + AROUND * 2.0, 30, c.darkened(0.3)); for i in int(size.x / 64.0): b(i * 64, 6, 3, 30, c.darkened(0.6))
	b(-AROUND, 36, size.x + AROUND * 2.0, 6, c.darkened(0.6))

## The builders' room for the sun: pillars up to the roof, niches with figures that hold a disc, and on the wall the sky they
## saw, cut in stone. The hole in the roof has let in more than light.
func sun_temple() -> void:
	var stone := Color8(112, 108, 130)
	var ink := Color8(30, 26, 40)
	for x: float in [350.0, 905.0]:                                                # niches
		b(x - 40, -250, 80, 180, ink); b(x - 34, -258, 68, 10, ink); b(x - 26, -266, 52, 10, ink); b(x - 36, -246, 72, 172, Color8(48, 42, 60)); b(x - 36, -246, 8, 172, Color8(38, 34, 50))
		b(x - 44, -76, 88, 12, stone); b(x - 44, -76, 88, 4, stone.lightened(0.25)); b(x - 40, -64, 80, 6, stone.darkened(0.4))
		var f := stone.darkened(0.12)
		b(x - 20, -150, 40, 74, f); b(x - 24, -98, 48, 22, f.darkened(0.12)); b(x - 12, -186, 24, 34, f.lightened(0.08)); b(x - 12, -186, 24, 6, f.lightened(0.25)); b(x - 8, -174, 6, 4, ink); b(x + 4, -174, 6, 4, ink)
		b(x - 30, -142, 12, 44, f.darkened(0.2)); b(x + 18, -142, 12, 44, f.darkened(0.2)); for k in 4: b(x - 14, -140 + k * 14, 28, 2, f.darkened(0.35))
		Pix.disc(self, Vector2(x, -112), 14.0, ink, 2.0); Pix.disc(self, Vector2(x, -112), 12.0, Color8(186, 140, 78), 2.0); Pix.disc(self, Vector2(x - 2, -114), 6.0, Color8(236, 196, 120), 2.0)
	var c := Vector2(636, -236)                                                    # the carved sky
	for q: Array in [[118.0, ink], [114.0, stone.darkened(0.12)], [104.0, ink], [102.0, Color8(62, 58, 78)], [78.0, Color8(84, 80, 100)], [76.0, Color8(58, 54, 74)], [50.0, Color8(84, 80, 100)], [48.0, Color8(52, 48, 68)], [20.0, Color8(150, 112, 74)], [16.0, Color8(190, 146, 86)]]: Pix.disc(self, c, q[0], q[1], 2.0)
	for i in 11:
		var way := Vector2.from_angle(i * TAU / 11.0 - PI / 2.0)
		for k in 7: b((c + way * (24.0 + k * 3.0)).snapped(Vector2(2, 2)).x - 2, (c + way * (24.0 + k * 3.0)).snapped(Vector2(2, 2)).y - 2, 4, 4, Color8(150, 112, 74))
		var at := (c + way * 109.0).snapped(Vector2(2, 2))
		b(at.x - 5, at.y - 5, 10, 10, ink); b(at.x - 3, at.y - 3, 6, 6, Color8(70, 130, 128))
	for x: float in [26.0, 196.0, size.x - 26.0]:                                  # pillars, worn at the foot
		b(x - 20, -size.y + 32, 40, size.y - 32, ink); b(x - 16, -size.y + 32, 32, size.y - 32, stone.darkened(0.12)); b(x - 16, -size.y + 32, 6, size.y - 32, stone.lightened(0.16)); b(x + 8, -size.y + 32, 8, size.y - 32, stone.darkened(0.4))
		for k in 3: b(x - 6 + k * 6, -size.y + 60, 2, size.y - 100, stone.darkened(0.34))
		for y: float in [-26.0, -size.y + 32]: b(x - 28, y, 56, 26, ink); b(x - 26, y + 2, 52, 22, stone); b(x - 26, y + 2, 52, 4, stone.lightened(0.3)); b(x - 26, y + 18, 52, 6, stone.darkened(0.35))
		for y: float in [-150.0, -300.0]: b(x - 18, y, 36, 10, ink); b(x - 16, y + 2, 32, 6, Color8(160, 118, 72)); b(x - 16, y + 2, 32, 2, Color8(224, 178, 108))
		for k in 5: b(x - 16 + k * 7, -34 - int(dice(k, x) * 4.0) * 4, 6, 10 + int(dice(k, x) * 4.0) * 4, Color8(40, 104, 88))
	for x: float in [96.0, 146.0, 408.0, 560.0, 716.0, 862.0, 990.0]:              # what hangs in from above
		var n := 3 + int(dice(x, 2.0) * 6.0)
		for k in n: b(x + roundf(sin(k * 0.8 + x) * 3.0) * 2.0, -size.y + 30 + k * 12, 4, 12, Color8(34, 92, 78)); b(x + roundf(sin(k * 0.8 + x) * 3.0) * 2.0 + (4 if k % 2 else -6), -size.y + 34 + k * 12, 6, 4, Color8(56, 148, 112))
	var hole := 260.0                                                              # the hole in the roof: daylight, and grass that came in with it
	b(hole - 48, -size.y - 60, 96, 96, ink); b(hole - 36, -size.y - 60, 72, 90, Color8(150, 206, 220)); b(hole - 36, -size.y - 60, 10, 90, Color8(226, 246, 240)); b(hole + 20, -size.y - 60, 16, 90, Color8(104, 164, 186))
	for k in 6: b(hole - 52 + (k % 3) * 10 + (62 if k > 2 else 0), -size.y + 22, 12, 10 + k * 5 % 17, Color8(50, 142, 108)); b(hole - 50 + (k % 3) * 10 + (62 if k > 2 else 0), -size.y + 18, 8, 6, Color8(92, 190, 128))
	for k in 9: var x := hole - 62 + k * 14; var h := 6 + int(dice(k, 31.0) * 6.0) * 4; b(x, -h, 4, h, Color8(44, 132, 100)); b(x + 4, -h + 4, 4, maxf(h - 8.0, 2.0), Color8(84, 178, 118)); if k % 3 == 1: b(x, -h - 6, 6, 6, Color8(238, 168, 104))
	for q: Array in [[560.0, 40, 18], [598.0, 22, 12], [1010.0, 30, 14]]:          # rubble
		b(q[0], -q[2], q[1], q[2], ink); b(q[0] + 2, -q[2] + 2, q[1] - 4, q[2] - 2, stone.darkened(0.15)); b(q[0] + 2, -q[2] + 2, q[1] - 4, 4, stone.lightened(0.2))

# ---------------------------------------------------------------- what moves and shines

func l(x: float, y: float, w: float, h: float, c: Color) -> void: live.draw_rect(Rect2(x, y, w, h), c)

func draw_live() -> void:
	match place:
		Place.METRO:
			var bays := int(size.x / 250.0)
			var wide := size.x / bays
			for i in bays:                                                         # one tired lamp; all of them once the power is back
				var x := roundf((i + 0.5) * wide)
				var a := lit if i != 1 else maxf(lit, 0.75 if fmod(clock, 5.0) > 0.25 else 0.2)
				l(x - 1, -size.y + 28, 2, 72, Color8(20, 22, 28)); l(x - 10, -size.y + 98, 20, 6, Color8(48, 82, 80)); l(x - 26, -size.y + 104, 52, 8, Color8(48, 82, 80)); l(x - 26, -size.y + 104, 52, 2, Color8(98, 146, 134)); l(x - 20, -size.y + 112, 40, 6, Color8(90, 90, 80).lerp(Color8(255, 236, 170), a))
				if a > 0.0: for k in 8: l(x - 28 - k * 13, -size.y + 118 + k * 56, 56 + k * 26, 56, Color(1.0, 0.86, 0.5, (0.13 - k * 0.014) * a))
			var t := size.x - 1010.0
			for car in 2: for i in 4:                                              # somebody left the lights on, all those years
				var x := t + car * 440.0 + 24.0 + i * 104.0
				l(x, -160, 54, 50, Color8(46, 56, 68).lerp(Color8(255, 222, 136), lit)); l(x, -160, 54, 3, Color(1, 1, 1, 0.25)); l(x + 6, -124, 18, 14, Color8(30, 36, 48).lerp(Color8(150, 90, 60), lit)); l(x + 30, -124, 18, 14, Color8(30, 36, 48).lerp(Color8(150, 90, 60), lit)); l(x + 40, -156, 4, 22, Color(1, 1, 1, 0.12))
			l(t - 12, -58, 10, 14, Color8(80, 76, 70).lerp(Color8(255, 246, 200), lit)); for k in 5: l(t - 60 - k * 40, -56 - k * 4, 48 + k * 1, 12 + k * 8, Color(1, 0.95, 0.7, (0.2 - k * 0.035) * lit))
			for i in 16: l(fposmod(clock * 6.0 + dice(i, 1.0) * size.x, size.x), -40.0 - dice(i, 2.0) * 400.0 + sin(clock * 0.7 + i) * 8.0, 2, 2, Color(1, 0.95, 0.8, 0.35))
		Place.COLD:
			for i in int((size.x - 100.0) / 380.0):
				var x := 365.0 + i * 380.0
				l(x - 60, -size.y + 66, 120, 6, Color8(200, 244, 255)); for k in 7: l(x - 66 - k * 14, -size.y + 72 + k * 70, 132 + k * 28, 70, Color(0.6, 0.9, 1.0, 0.1 - k * 0.013))
			var crane := size.x * 0.5 + roundf(sin(clock * 0.16) * size.x * 0.17) * 2.0            # the crane, up under the roof
			var swing := roundf(sin(clock * 1.1) * 3.0)
			l(crane - 40, -size.y + 46, 80, 26, Color8(32, 38, 70)); l(crane - 38, -size.y + 48, 76, 22, Color8(248, 176, 70)); for k in 4: l(crane - 34 + k * 20, -size.y + 48, 8, 22, Color8(60, 50, 70))
			for s: float in [-24.0, 22.0]: l(crane + s, -size.y + 72, 2, 50, Color8(190, 206, 236))
			l(crane - 46 + swing, -size.y + 120, 92, 44, Color8(60, 28, 46)); l(crane - 44 + swing, -size.y + 122, 88, 40, Color8(206, 82, 72)); for k in 7: l(crane - 38 + swing + k * 12, -size.y + 126, 4, 32, Color8(156, 54, 62)); l(crane - 46 + swing, -size.y + 118, 92, 5, Color8(230, 244, 255))
			for i in 44: l(fposmod(dice(i, 1.0) * size.x - clock * (8.0 + dice(i, 3.0) * 10.0), size.x), fposmod(dice(i, 2.0) * size.y + clock * (12.0 + dice(i, 4.0) * 12.0), size.y) - size.y, 2, 2, Color(1, 1, 1, 0.6))
			for i in 10: l(fposmod(i * 190.0 + clock * 14.0, size.x + 200.0) - 200.0, -14 - i % 3 * 6, 170, 6, Color(0.85, 0.95, 1.0, 0.1))
			if player and fmod(clock, 2.4) < 0.9:                                  # breath
				var at := player.global_position - global_position + Vector2(20.0, -34.0)
				for k in 3: l(roundf(at.x + fmod(clock, 2.4) * 26.0 + k * 6), roundf(at.y - fmod(clock, 2.4) * 10.0 - k * 4), 6, 4, Color(1, 1, 1, 0.4 * (0.9 - fmod(clock, 2.4))))
		Place.TEMPLE:
			for i in 14: l(fposmod(dice(i, 1.0) * size.x + sin(clock * 0.4 + i) * 20.0, size.x), -size.y * dice(i, 2.0) + sin(clock * 0.6 + i * 2.0) * 10.0, 2, 2, Color(1.0, 0.95, 0.75, 0.4))
		Place.ENGINE: engine()

## The machine under the dune: a ring as high as the room, and eleven lamps round it. It wakes, and counts to ten.
func engine() -> void:
	var c := Vector2(size.x * 0.5, -size.y * 0.53).snapped(Vector2(4, 4))
	var teal := Color(0.45, 0.95, 0.85)
	for s: float in [-1.0, 1.0]:                                                   # what holds it
		l(c.x + s * 190.0 - 22.0, c.y - 40, 44, -c.y + 40, Color8(48, 30, 34)); l(c.x + s * 190.0 - 18.0, c.y - 36, 36, -c.y + 36, Color8(120, 78, 62)); l(c.x + s * 190.0 - 18.0, c.y - 36, 8, -c.y + 36, Color8(170, 112, 80))
	for k in 5: Pix.disc(live, c, [240.0, 234.0, 214.0, 206.0, 164.0][k], [Color8(48, 30, 34), Color8(196, 132, 90), Color8(150, 98, 72), Color8(96, 62, 54), Color8(30, 22, 32)][k], 4.0)
	for i in 32:                                                                   # its teeth go round once it is awake
		var p := (c + Vector2.from_angle(i * TAU / 32.0 + clock * 0.3 * lit) * 146.0).snapped(Vector2(4, 4))
		l(p.x - 8, p.y - 8, 16, 16, Color8(204, 144, 98) if i % 2 else Color8(120, 78, 62)); l(p.x - 8, p.y - 8, 16, 4, Color8(244, 190, 130) if i % 2 else Color8(160, 108, 80))
	Pix.disc(live, c, 122.0, Color8(48, 30, 34), 4.0); Pix.disc(live, c, 116.0, Color8(84, 54, 54), 4.0)
	for i in 6:                                                                    # and its spokes the other way
		var way := Vector2.from_angle(i * TAU / 6.0 - clock * 0.2 * lit)
		for k in 6: l(snappedf(c.x + way.x * (60.0 + k * 10.0), 4.0) - 6, snappedf(c.y + way.y * (60.0 + k * 10.0), 4.0) - 6, 12, 12, Color8(150, 98, 72))
	Pix.disc(live, c, 58.0, Color8(48, 30, 34), 4.0)
	Pix.disc(live, c, 50.0, Color8(22, 40, 48).lerp(Color(0.2, 0.75, 0.7), lit * (0.6 + 0.4 * sin(clock * 2.0))), 4.0)
	Pix.disc(live, c, 22.0, Color8(40, 84, 90).lerp(Color(0.8, 1.0, 0.95), lit), 4.0)
	if lit > 0.0: for k in 4: Pix.disc(live, c, 80.0 + k * 34.0, Color(0.4, 0.95, 0.85, 0.05 * lit), 4.0)
	var n := 0 if lit <= 0.0 else mini(int(clock * 1.2) % 18, 10)
	for i in 11:
		var p := (c + Vector2.from_angle(-PI * 0.5 + (i - 5) * TAU / 13.0) * 186.0).snapped(Vector2(4, 4))
		var on := i < n
		l(p.x - 12, p.y - 12, 24, 24, Color8(30, 22, 32)); l(p.x - 8, p.y - 8, 16, 16, teal if on else (Color8(70, 50, 54) if i < 10 or fmod(clock, 1.0) > 0.12 or lit < 1.0 else Color8(250, 120, 90)))
		if on: l(p.x - 20, p.y - 20, 40, 40, Color(teal, 0.16))
	for q: Array in [[0.07, 1.0], [0.44, 0.6], [0.93, 1.4]]:                                      # sand, still running in through the roof
		var x := roundf(size.x * float(q[0]))
		l(x - 14, -size.y, 28, 8, Color8(48, 28, 34)); l(x - 4, -size.y, 8, size.y - 8.0, Color(0.96, 0.72, 0.46, 0.35)); for k in 16: l(x - 6 + (k * 5) % 12, -size.y + fposmod(clock * 330.0 * float(q[1]) + k * 61.0, size.y), 2, 14, Color8(255, 208, 146))
		for k in 5: l(x - 30 + k * 6, -4 - k * 4, 60 - k * 12, 4, Color8(236, 162, 104))
	for i in 20: l(fposmod(dice(i, 1.0) * size.x + clock * 5.0, size.x), -size.y * dice(i, 2.0) + sin(clock * 0.6 + i * 2.0) * 10.0, 2, 2, Color(1.0, 0.86, 0.6, 0.4))
