class_name GroveFilm extends CanvasLayer
## The three films of the grown wood, painted with the views of the wood itself (GroveView.paint): "first" from the end of the
## tunnel, "wake" when the hollow's sap runs again, and "heart" when the oldest tree opens. ESC skips them.

const LONG := {"first": 16.0, "wake": 11.0, "heart": 41.0}
const LINES := {
	"first": [[1.0, "It goes on and on. I walked past this canyon a dozen times, and all this was behind a waterfall."], [7.6, "They stand in rows. And every one is the same age. Nobody finds a forest like that."]],
	"wake": [[0.8, "The sap's running. I can feel it through my boots."], [6.0, "There's no machine in the tree. The tree is the machine."]],
	"heart": [[1.0, "The water's in, and it's awake. Here it comes."], [9.6, "It's going out to all of them. Every tree in the wood hangs on this one."], [16.4, "And this was ARCADIA. Bare rock. No air, no rain, nothing."], [22.4, "They didn't build here. They planted one wood, and then they waited."],
		[28.4, "All the air on this planet came out of these trees."], [34.0, "So a dead world can be brought to life. They knew how. And it left a piece of its heart for me, still warm."]]}
const SPHERE := preload("res://Decor/planet1/planet_sphere.gdshader")

var id := ""
var then := Callable()
var grove: Grove
var sky: GroveView
var t := 0.0
var over := false
var size := Vector2.ZERO
var art: Node2D
var front: Node2D
var bare: ColorRect
var green: ColorRect
var said := 0

static func play(where: Grove, which: String, after := Callable()) -> GroveFilm:
	var f := GroveFilm.new()
	f.id = which
	f.then = after
	f.grove = where
	where.add_child(f)
	return f

func _ready() -> void:
	layer = 8
	add_to_group("cutscene")
	sky = grove.sky
	grove.film_on = true
	grove.player.freeze_player()
	grove.player.anim.play("idle")
	Letterbox.set_on(self, true)
	var n := get_tree().get_first_node_in_group("narrator") as Narrator
	if n: n.clear()
	art = pane(draw_view)
	if id == "heart":
		bare = world(preload("res://Assets/Planet1/grove/arcadia_bare.png"))
		green = world(preload("res://Assets/Planet1/arcadia_map.png"))
	front = pane(draw_front)
	match id:
		"first": Sfx.play_part(self, "mystery", -14.0, 0.0, 12.0)
		"wake": Sfx.play_part(self, "stones_falling", -20.0, 0.0, 3.0, 0.5)
		"heart": Sfx.play_part(self, "mystery", -14.0, 0.0, 14.0, 0.8)

func pane(how: Callable) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.draw.connect(how)
	add_child(n)
	return n

func world(map: Texture2D) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = SPHERE
	m.set_shader_parameter("surface", map)
	m.set_shader_parameter("clouds", preload("res://Assets/Planet1/arcadia_clouds.png"))
	m.set_shader_parameter("sun", Vector3(-0.5, -0.5, 0.65))
	r.material = m
	r.visible = false
	add_child(r)
	return r

func _process(delta: float) -> void:
	if over: return
	t += delta
	size = get_viewport().get_visible_rect().size
	var lines: Array = LINES[id]
	if said < lines.size() and t >= lines[said][0]:
		MiningState.say(self, lines[said][1])
		said += 1
	match id:
		"wake": sky.awake = smoothstep(1.6, 7.0, t)
		"heart":
			sky.heart = smoothstep(1.5, 8.5, t)
			var on := t > 15.0 and t < 33.0
			for r: ColorRect in [bare, green]:
				r.visible = on
				var d := roundf(size.y * lerpf(0.62, 0.8, clampf((t - 15.0) / 18.0, 0.0, 1.0)) / 2.0) * 2.0
				r.size = Vector2(d, d)
				r.position = ((size - r.size) / 2.0 + Vector2(0, -14)).round()
				var m := r.material as ShaderMaterial
				m.set_shader_parameter("pixels", roundf(d / 3.0))
				m.set_shader_parameter("room", 1.0 + 8.0 / roundf(d / 3.0))
				m.set_shader_parameter("spin", t * 0.09)
				m.set_shader_parameter("air", 3.0 if r == green else 0.0)
			green.modulate.a = smoothstep(23.0, 30.0, t)
	if t > 8.0 and t - delta <= 8.0 and id == "heart": Sfx.play_part(self, "epic_roar", -30.0, 0.0, 0.1)
	art.queue_redraw()
	front.queue_redraw()
	if t >= LONG[id]: finish()

## How much of a shot shows, fading at both ends.
func part(from: float, to: float, soft := 0.8) -> float: return smoothstep(from, from + soft, t) * (1.0 - smoothstep(to - soft, to, t))

func draw_view() -> void:
	art.draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.04))
	var ease := func(a: float, z: float) -> float: return smoothstep(a, z, t)
	match id:
		"first":
			if t < 6.4: sky.paint(art, GroveView.Area.FLOOR, Vector2(t * 130.0, lerpf(-60.0, 0.0, t / 6.0)), size, 1.0)
			if t > 5.6 and t < 11.4: sky.paint(art, GroveView.Area.TRUNKS, Vector2(300.0 + t * 20.0, lerpf(200.0, -1100.0, ease.call(5.6, 11.6))), size, ease.call(5.6, 6.4))
			if t > 10.4:
				var h := sky.hour
				sky.hour = 0.36
				sky.paint(art, GroveView.Area.CANOPY, Vector2(t * 60.0, lerpf(260.0, -160.0, ease.call(10.4, 15.0))), size, ease.call(10.4, 11.4))
				sky.hour = h
		"wake": sky.paint(art, GroveView.Area.HOLLOW, Vector2(400.0 + 30.0 * t, lerpf(900.0, -900.0, ease.call(0.0, 10.0))), size, 1.0)
		"heart":
			if t < 9.6: sky.paint(art, GroveView.Area.HEART, Vector2(sky.tree_x - 60.0 + t * 12.0, lerpf(60.0, -620.0, ease.call(1.5, 8.5))), size, 1.0)
			if t > 8.8 and t < 15.6:
				sky.paint(art, GroveView.Area.FLOOR, Vector2(900.0 + (t - 8.8) * 330.0, 0.0), size, ease.call(8.8, 9.6))
				run_light(ease.call(9.2, 10.0))
			if t > 14.8 and t < 33.2: space(ease.call(14.8, 15.6))
			if t > 32.4: sky.paint(art, GroveView.Area.HEART, Vector2(sky.tree_x, lerpf(-330.0, -90.0, ease.call(32.4, 38.0))), size, ease.call(32.4, 33.2))

## The light running along the wood's floor, root to root, and up into the trunks.
func run_light(a: float) -> void:
	for k in 5:
		var x := fposmod((t - 9.0) * 620.0 + k * 470.0, size.x + 900.0) - 450.0
		for q in 40:
			var y := size.y * 0.8 + 10.0 * sin(q * 0.5 + k)
			art.draw_rect(Rect2(roundf(x - q * 12.0), roundf(y), 12, 4), Color(1.0, 0.86, 0.46, a * (1.0 - q / 40.0)))
		for r: Array in [[120.0, 0.05], [60.0, 0.09]]: art.draw_rect(Rect2(roundf(x - r[0]), 0, r[0] * 2.0, size.y * 0.82), Color(1.0, 0.86, 0.46, a * r[1]))
	art.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.8, 0.4, 0.10 * a))

func space(a: float) -> void:
	art.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.09, a))
	for i in 120: art.draw_rect(Rect2(roundf(sky.r1(i + 0.3) * size.x), roundf(sky.r1(i * 3.7) * size.y), 2, 2), Color(0.86, 0.92, 1.0, a * (0.35 + 0.6 * absf(sin(t * 0.8 + i)))))

func draw_front() -> void:
	if id == "heart" and t > 15.0 and t < 33.0:
		var r := bare.size.x / 2.0
		var mid := bare.position + bare.size / 2.0
		var a := part(15.4, 27.0)
		var ship := mid + Vector2(-r * 1.5 + (t - 15.0) * 44.0, -r * 0.92)           # the builders' ship, and eleven seeds
		for q: Array in [[-34, -4, 68, 8], [-22, -10, 44, 20], [-10, -16, 20, 32], [30, -2, 14, 4]]: front.draw_rect(Rect2((ship + Vector2(q[0], q[1])).round(), Vector2(q[2], q[3])), Color(0.4, 0.44, 0.5, a))
		for k in 5: front.draw_rect(Rect2((ship + Vector2(-24 + k * 11, -2)).round(), Vector2(4, 4)), Color(0.45, 0.98, 0.86, a))
		for k in 11:
			var u := clampf((t - 18.4 - k * 0.22) / 3.0, 0.0, 1.0)
			if u <= 0.0: continue
			var from := mid + Vector2(-r * 1.5 + (3.4 + k * 0.22) * 44.0, -r * 0.92)
			var to := mid + Vector2(-r * 0.46 + (k - 5) * r * 0.085, -r * 0.18 + 10.0 * sin(k * 1.3))
			var p := from.lerp(to, u * u) + Vector2(0, -60.0 * u * (1.0 - u))
			var glow := 1.0 if u < 1.0 else 1.0 - smoothstep(24.0, 26.0, t)
			front.draw_rect(Rect2(p.round() - Vector2(4, 4), Vector2(8, 8)), Color(0.6, 1.0, 0.8, 0.35 * glow))
			front.draw_rect(Rect2(p.round() - Vector2(2, 2), Vector2(4, 4)), Color(0.95, 1.0, 0.9, glow))
	if id == "heart" and t > 34.0:                                                 # the heat core comes down out of the heart
		var u := smoothstep(34.0, 38.0, t)
		draw_core(front, Vector2(size.x / 2.0, lerpf(size.y * 0.36, size.y * 0.56, u)), smoothstep(34.0, 35.0, t), 3.0)
		GroveKit.text(front, "HEAT CORE", Vector2(size.x / 2.0, size.y * 0.7), Color(1.0, 0.86, 0.5, smoothstep(36.4, 37.4, t)), 30)
	if id == "first" and t > 11.6:
		var a := smoothstep(11.6, 12.8, t)
		GroveKit.text(front, "THE GROWN WOOD", Vector2(size.x / 2.0, size.y * 0.3), Color(1.0, 0.96, 0.82, a), 50)
		for k in 11: front.draw_rect(Rect2(roundf(size.x / 2.0) - 108 + k * 20, roundf(size.y * 0.3) + 20, 8, 8), Color(1.0, 0.86, 0.5, smoothstep(12.4 + k * 0.1, 12.6 + k * 0.1, t)))
	var dark := maxf(1.0 - smoothstep(0.0, 0.9, t), smoothstep(LONG[id] - 0.8, LONG[id], t))
	front.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, dark))
	if t > 0.6: GroveKit.FONT.draw_string(front.get_canvas_item(), Vector2(size.x - 100, size.y * 0.1 + 22), "ESC - SKIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.5))

static func draw_core(on: CanvasItem, at: Vector2, a: float, px: float) -> void:
	for r: Array in [[26, 0.08], [18, 0.14], [12, 0.2]]: on.draw_rect(Rect2(at - Vector2(r[0], r[0]) * px, Vector2(r[0], r[0]) * 2.0 * px), Color(1.0, 0.62, 0.22, a * r[1]))
	for y in range(-9, 10):
		var half := roundf(sqrt(maxf(81.0 - y * y, 0.0)) * (0.72 if y < 0 else 0.86) * (1.0 - maxf(-y - 4, 0) * 0.08))
		on.draw_rect(Rect2((at + Vector2(-half - 1, y) * px).round(), Vector2(half * 2.0 + 2.0, 1) * px), Color(0.36, 0.14, 0.08, a))
		on.draw_rect(Rect2((at + Vector2(-half, y) * px).round(), Vector2(half * 2.0, 1) * px), Color(0.94, 0.52, 0.18, a))
		on.draw_rect(Rect2((at + Vector2(-half * 0.7, y) * px).round(), Vector2(half * 1.3, 1) * px), Color(1.0, 0.76, 0.34, a))
		if absi(y) < 5: on.draw_rect(Rect2((at + Vector2(-half * 0.35, y) * px).round(), Vector2(half * 0.7, 1) * px), Color(1.0, 0.98, 0.82, a))
	for k in 3: on.draw_rect(Rect2((at + Vector2(-1 + k * 2 - 1, -13 + k) * px).round(), Vector2(2, 4 - k) * px), Color(0.4, 0.66, 0.4, a))

func _unhandled_input(event: InputEvent) -> void:
	if over or t < 0.4 or not event.is_action_pressed("ui_cancel") or event.is_echo(): return
	get_viewport().set_input_as_handled()
	finish()

func finish() -> void:
	if over: return
	over = true
	visible = false
	if id == "wake": sky.awake = 1.0
	if id == "heart": sky.heart = 1.0
	var n := get_tree().get_first_node_in_group("narrator") as Narrator
	if n and t < LONG[id] - 0.1: n.clear()
	Letterbox.set_on(self, false)
	grove.film_on = false
	grove.player.can_move = not grove.player.is_dead
	if then.is_valid(): then.call()
	queue_free()
