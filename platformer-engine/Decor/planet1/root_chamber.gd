class_name RootChamber extends SecretRoom
## Under the cliff where the giant tree stands, reached only through the gorge pool (deadly without the aquatics
## upgrade: with it, the pool is swimmable). Bubbles leak out of the cliff face underwater; behind it a tunnel comes up
## into an air pocket: a cave the giant tree's roots grow down into, wrapped round a builder core that pulses light
## up them like sap. Root ledges climb back to the cliff top (the last one is a trapdoor of roots, solid from above).

## The gorge's pool (its picture, drawn in front of the cadet unless they can swim in it) and its drowning trigger.
@export var gorge_pool: NodePath
@export var gorge_kill: NodePath
## Where the cave's water stands (world y), and the tunnel mouth in the cliff face (world), for the bubbles.
@export var water_y := 0.0
@export var mouth := Vector2.ZERO
## The core (world), and the root ledges (world rects; one-way).
@export var core := Vector2.ZERO
@export var ledges: Array[Rect2] = []
@export_multiline var air_line := "Air...! A cave, right under the cliff. Under the giant tree."

var pool: Node2D
var kill: Area2D
var said := false
var leak: Array[Vector3] = []
var roots: Array[PackedVector2Array] = []

func setup() -> void:
	pool = get_node_or_null(gorge_pool) as Node2D
	kill = get_node_or_null(gorge_kill) as Area2D
	var r := RandomNumberGenerator.new()
	r.seed = 159
	for i in 10: leak.append(Vector3(r.randf_range(-10, 10), r.randf(), r.randf_range(0.6, 1.0)))
	# roots: down from the ceiling, most of them bending in towards the core
	var top := rooms[1].position.y
	for i in 14:
		var x0 := rooms[1].position.x + r.randf() * rooms[1].size.x
		var pts := PackedVector2Array()
		var to_core := i < 9
		for k in 12:
			var t := k / 11.0
			var p := Vector2(x0, top - 4).lerp(core if to_core else Vector2(x0 + r.randf_range(-40, 40), water_y + 40), t)
			p.x += sin(t * 5.0 + i) * 10.0 * (1.0 - t)
			pts.append(p)
		roots.append(pts)
	# the ledges' bodies: roots that hold from above, let you jump up through from below
	var body := StaticBody2D.new()
	add_child(body)
	for l in ledges:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = l.size
		shape.shape = rect
		shape.position = l.get_center()
		shape.one_way_collision = true
		body.add_child(shape)

func tick(_delta: float) -> void:
	if player == null: return
	# with the upgrade, the gorge pool is water to swim in: no drowning, and it's drawn behind the cadet
	if kill and kill.monitoring == player.aquatic: kill.set_deferred("monitoring", not player.aquatic)
	if pool: pool.z_index = 2 if player.aquatic else 5
	if not said and inside and mid().y < water_y:
		said = true
		MiningState.say(self, air_line)

const CORE_TEX := preload("res://Assets/Planet1/root_core.png")

## A chunky pixel line (the art's 2 px grid), w art pixels thick.
func pix_line(pts: PackedVector2Array, w: float, col: Color) -> void:
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := int(a.distance_to(b) / 2.0) + 1
		for k in n:
			var p := a.lerp(b, float(k) / n).snapped(Vector2(2, 2))
			draw_rect(Rect2(p - Vector2(w, w), Vector2(w * 2.0, w * 2.0)), col)

func draw_inside() -> void:
	# roots broken through the temple's stonework, light pulsing up them from the core
	for i in roots.size():
		var pts := roots[i]
		pix_line(pts, 3.0 - (i % 3) * 0.5, Color8(56, 38, 30))
		pix_line(pts, 1.0, Color8(92, 62, 44))
		var t := fposmod(clock * 0.35 + i * 0.13, 1.0)
		var k := int((1.0 - t) * (pts.size() - 1))
		draw_rect(Rect2(pts[k].snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(GLOW, 0.8 * sin(t * PI)))
	# the core: a ring of carved stone held in the roots, light alive in the middle
	var pulse := 0.5 + 0.5 * sin(clock * 1.6)
	var c := core.snapped(Vector2(2, 2))
	for k in 4:
		var rad := 36.0 + k * 14.0
		draw_rect(Rect2(c - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0)), Color(GLOW, (0.035 - k * 0.007) * (0.6 + pulse)))
	draw_rect(Rect2(c - Vector2(14, 14), Vector2(28, 28)), Color(GLOW, 0.5 + 0.3 * pulse))
	draw_rect(Rect2(c - Vector2(8, 8), Vector2(16, 16)), Color(0.75, 1.0, 0.95))
	draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), Color(1, 1, 1))
	draw_texture_rect(CORE_TEX, Rect2(c - Vector2(32, 32), Vector2(64, 64)), false)
	# the root ledges
	for l in ledges:
		draw_rect(l, Color8(70, 46, 36))
		draw_rect(Rect2(l.position, Vector2(l.size.x, 4)), Color8(98, 68, 50))
		for x in range(int(l.position.x), int(l.end.x), 10): draw_rect(Rect2(x, l.end.y, 4, 6), Color8(56, 38, 30))

func draw_front() -> void:
	# the water in the cave and its tunnel, in front of the cadet
	var pool_r := rooms[1]
	var a := 1.0 - cover.modulate.a      # from outside it's solid cliff: no water showing through the dirt
	front.draw_rect(Rect2(pool_r.position.x, water_y, pool_r.size.x, pool_r.end.y - water_y), Color(0.2, 0.47, 0.52, 0.35 * a))
	front.draw_rect(Rect2(pool_r.end.x, rooms[0].position.y, rooms[0].end.x - pool_r.end.x, rooms[0].size.y), Color(0.2, 0.47, 0.52, 0.35 * a))
	front.draw_rect(Rect2(rooms[1].position.x, water_y, rooms[1].size.x, 2), Color(0.78, 0.94, 0.92, 0.8 * a))
	# bubbles leaking out of the cliff face (the only hint from outside)
	for b in leak:
		var y := mouth.y - fposmod(clock * 50.0 * b.z + b.y * 190.0, 190.0)
		front.draw_rect(Rect2(mouth.x + b.x + sin(clock * 3.0 + b.y * 9.0) * 3.0, y, 3, 3), Color(0.85, 1.0, 1.0, 0.7))
