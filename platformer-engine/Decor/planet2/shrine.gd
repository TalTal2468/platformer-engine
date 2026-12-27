class_name Shrine extends Node2D
## How the builders' oldest place looks, the three rooms under the drop (Cradle): walls of great dressed slabs with
## channels of light cut in them, fluted pillars, bowls that still burn blue-green, coral that got in long ago, and the
## sea's light moving over all of it. Only looks; Cradle adds it behind itself.

const PALE := Color8(132, 158, 160)
const FACE := Color8(74, 98, 108)
const LOW := Color8(48, 66, 80)
const EDGE := Color8(20, 28, 40)
const LIGHT := Color(0.42, 1.0, 0.88)
const WARM := Color(1.0, 0.78, 0.46)
const CORALS := [preload("res://Assets/Planet2/coral_fan.png"), preload("res://Assets/Planet2/coral_tube.png"), preload("res://Assets/Planet2/anemone.png"), preload("res://Assets/Planet2/coral_brain.png")]
const WATCHER := preload("res://Assets/Planet1/watcher_open.png")

## Each room: its rect, its pillars (x), its bowls (x), its corals [x, which, flipped].
var rooms := [
	[Cradle.SHORE, [8614.0, 8835.0, 9535.0, 9742.0, 9946.0], [8835.0, 9128.0, 9360.0, 9535.0], [[8640.0, 0, 0], [9100.0, 2, 0], [9395.0, 1, 1], [9900.0, 0, 1], [9860.0, 2, 0]]],
	[Cradle.LOCKS, [8614.0, 9946.0], [8720.0, 9800.0], [[8680.0, 1, 0], [9840.0, 0, 1], [9890.0, 2, 0]]],
	[Cradle.NEST, [8614.0, 8900.0, 9440.0, 9900.0], [8900.0, 9130.0, 9900.0], [[8960.0, 0, 0], [9060.0, 1, 0], [9150.0, 2, 0], [9560.0, 3, 0], [9650.0, 0, 1], [9850.0, 1, 1], [9800.0, 2, 0]]]]
var clock := 0.0
var step := 0.0
var glow: Node2D
var lamps: Array[PointLight2D] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 0
	z_as_relative = false
	for r: Array in rooms:
		LabArt.piece(self, draw_wall.bind(r), 0)
		for x: float in r[2]:
			var l := TimeOfDay.glow_light(Color(0.45, 0.95, 0.9), 300.0)
			l.position = Vector2(x, (r[0] as Rect2).end.y - 92.0)
			l.energy = 0.55
			add_child(l)
			lamps.append(l)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	clock += delta
	step += delta
	for i in lamps.size(): lamps[i].energy = 0.52 + 0.06 * sin(clock * 5.0 + i * 2.0) + 0.04 * sin(clock * 11.0 + i)
	if step > 1.0 / 20.0:
		step = 0.0
		glow.queue_redraw()

func rnd(x: float, y: float) -> float: return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.547, 1.0)

func draw_wall(on: Node2D, room: Array) -> void:
	var r: Rect2 = room[0]
	LabArt.box(on, r, EDGE)
	var y := r.position.y + 26.0
	var row := 0
	while y < r.end.y:                                     # the slabs, each course set half a slab along
		var h := minf(98.0, r.end.y - y)
		var x := r.position.x - (0.0 if row % 2 == 0 else 72.0)
		while x < r.end.x:
			var s := Rect2(x, y, 144, h).intersection(r)
			if s.size.x > 6.0:
				var t := 0.62 + 0.14 * rnd(x, y)
				var f := Rect2(s.position + Vector2(2, 2), s.size - Vector2(4, 4))
				LabArt.box(on, f, LabArt.shade_of(FACE, t))
				LabArt.box(on, Rect2(f.position, Vector2(f.size.x, 4)), LabArt.shade_of(PALE, t))
				LabArt.box(on, Rect2(f.position, Vector2(4, f.size.y)), LabArt.shade_of(PALE, t * 0.86))
				LabArt.box(on, Rect2(f.position.x, f.end.y - 6.0, f.size.x, 6), LabArt.shade_of(LOW, t))
				LabArt.box(on, Rect2(f.end.x - 4.0, f.position.y, 4, f.size.y), LabArt.shade_of(LOW, t))
				if f.size.x > 40.0 and f.size.y > 24.0: LabArt.worn(on, f.grow(-6.0), 0.55)
				if rnd(y, x) > 0.72 and f.size.x > 100.0 and f.size.y > 70.0:              # a panel sunk in it, with waves cut into it
					var p := Rect2(f.get_center() - Vector2(38, 22), Vector2(76, 44))
					LabArt.box(on, p, LabArt.shade_of(LOW, t * 0.8))
					LabArt.box(on, Rect2(p.position, Vector2(76, 2)), EDGE)
					for k in 3: for j in 17: LabArt.box(on, Rect2(p.position.x + 4.0 + j * 4.0, p.position.y + 10.0 + k * 12.0 + (4.0 if j % 4 < 2 else 0.0), 4, 2), LabArt.shade_of(PALE, t * 0.9))
			x += 144.0
		y += h
		row += 1
	# under the roof: a band of carved wave
	LabArt.box(on, Rect2(r.position, Vector2(r.size.x, 26)), LabArt.shade_of(LOW, 0.8))
	LabArt.box(on, Rect2(r.position.x, r.position.y + 22.0, r.size.x, 4), LabArt.shade_of(PALE, 0.8))
	for k in int(r.size.x / 40.0):
		var o := Vector2(r.position.x + k * 40.0 + 6.0, r.position.y + 6.0)
		for q: Vector2 in [Vector2(0, 10), Vector2(4, 6), Vector2(8, 2), Vector2(12, 2), Vector2(16, 6), Vector2(16, 10), Vector2(12, 10)]: LabArt.box(on, Rect2(o + q, Vector2(4, 4)), LabArt.shade_of(PALE, 0.7))
	for x: float in room[1]: pillar(on, x, r)
	for x: float in room[2]:                               # the bowls' stands
		var b := r.end.y
		for q: Array in [[14.0, 6.0, EDGE], [4.0, 60.0, EDGE], [2.0, 58.0, FACE], [22.0, 66.0, EDGE]]: if q[0] < 20.0: LabArt.box(on, Rect2(x - q[0], b - q[1], q[0] * 2.0, q[1]), q[2])
		LabArt.box(on, Rect2(x - 24.0, b - 74.0, 48, 18), EDGE)
		LabArt.box(on, Rect2(x - 22.0, b - 72.0, 44, 6), PALE)
		LabArt.box(on, Rect2(x - 18.0, b - 66.0, 36, 6), FACE)
		LabArt.box(on, Rect2(x - 10.0, b - 60.0, 20, 4), LOW)
	if r == Cradle.NEST: for x: float in [9170.0]: on.draw_texture_rect(WATCHER, Rect2(x - 56.0, r.position.y + 60.0, 112, 120), false, Color(0.62, 0.86, 0.88))
	LabArt.growth(on, r.position.x, r.end.x, r.end.y, 0.7)
	for c: Array in room[3]:
		var tex: Texture2D = CORALS[c[1]]
		var s := tex.get_size() * 2.0
		on.draw_texture_rect(tex, Rect2(float(c[0]) - s.x / 2.0, r.end.y - s.y + 4.0, s.x * (-1.0 if c[2] else 1.0), s.y), false, Color(0.8, 0.88, 0.92))

func pillar(on: Node2D, x: float, r: Rect2) -> void:
	var top := r.position.y
	LabArt.box(on, Rect2(x - 26.0, top, 52, r.size.y), EDGE)
	for k in 5: LabArt.box(on, Rect2(x - 23.0 + k * 10.0, top, 6, r.size.y), LabArt.shade_of([PALE, PALE, FACE, FACE, LOW][k], 0.92))
	for q: Array in [[0.0, 34.0, 14.0], [14.0, 30.0, 10.0], [r.size.y - 12.0, 36.0, 12.0], [r.size.y - 22.0, 31.0, 10.0], [r.size.y * 0.5, 28.0, 8.0]]:
		LabArt.box(on, Rect2(x - q[1], top + q[0], q[1] * 2.0, q[2]), EDGE)
		LabArt.box(on, Rect2(x - q[1] + 2.0, top + q[0] + 2.0, q[1] * 2.0 - 4.0, q[2] - 4.0), FACE)
		LabArt.box(on, Rect2(x - q[1] + 2.0, top + q[0] + 2.0, q[1] * 2.0 - 4.0, 2), PALE)

func draw_glow() -> void:
	for room: Array in rooms:
		var r: Rect2 = room[0]
		for x: float in room[2]:                          # the flame: water that burns
			var o := Vector2(x, r.end.y - 74.0)
			glow.draw_texture_rect(LabArt.HALO, Rect2(o - Vector2(80, 96), Vector2(160, 160)), false, Color(LIGHT, 0.34))
			for k in 9:
				var w := k - 4
				var h := roundf((22.0 - absf(w) * 4.0) * (0.75 + 0.25 * sin(clock * 7.0 + w * 1.7 + x)) / 2.0) * 2.0
				glow.draw_rect(Rect2(x + w * 4.0 - 2.0, o.y - h, 4, h), LIGHT if absf(w) > 1 else Color(0.86, 1.0, 0.96))
		for x: float in room[1]:                          # a line of light down each pillar, running
			for k in int((r.size.y - 60.0) / 12.0):
				var a := 0.16 + 0.5 * pow(0.5 + 0.5 * sin(clock * 1.6 - k * 0.32 + x), 6.0)
				glow.draw_rect(Rect2(x - 1.0, r.position.y + 32.0 + k * 12.0, 2, 8), Color(LIGHT, a))
		for k in 26:                                      # the sea's light, moving on the wall
			var x := r.position.x + fposmod(k * 211.0 + clock * (6.0 + k % 5), r.size.x - 70.0)
			var y := r.position.y + 40.0 + fposmod(k * 97.0, r.size.y * 0.55)
			for j in 7: glow.draw_rect(Rect2(Vector2(x + j * 8.0, y + sin(clock * 1.3 + j * 0.9 + k) * 5.0).snapped(Vector2(2, 2)), Vector2(8, 2)), Color(0.6, 1.0, 0.95, 0.07 + 0.05 * sin(clock + k)))
