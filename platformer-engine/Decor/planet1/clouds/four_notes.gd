class_name FourNotes extends GrovePuzzle
## FOUR NOTES: a cornice with four gaps in it, and over every gap three ledges of snow, high, middle and low. The snow remembers every step and
## only gives way at the end. ASTRA-4 went over it, each of them wrote down one thing, and one of the four is wrong. (Okonjo's and Hale's can't
## both be true, so Vex and Mori are right: down, and down again. Lower than the third is nothing, higher than the first neither.)
## The node is the edge of the first gap.
@export var way := PackedInt32Array([2, 1, 0, 2])     ## 0 low, 1 in the middle, 2 high
const GAP := 560.0
const ROCK := 200.0
const HIGH := 158.0
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
var went := PackedInt32Array()
var prints := {}                                      # Vector2i(gap, ledge) -> x of every step
var black: ColorRect
var help: Node2D
var busy := false
var shake := 0.0
var falls := 0.0
var step := 0.0

func start_of(i: int) -> float: return i * (GAP + ROCK)
func far() -> float: return start_of(way.size() - 1) + GAP
func ledge(i: int, h: int) -> Rect2: return Rect2(start_of(i) + 84.0, (1 - h) * HIGH, GAP - 168.0, 34)

func set_up() -> void:
	went.resize(way.size())
	went.fill(-1)
	for i in way.size(): for h in 3:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		var r := ledge(i, h)
		(s.shape as RectangleShape2D).size = r.size
		s.one_way_collision = true
		b.position = r.get_center()
		b.add_child(s)
		add_child(b)
	var layer := CanvasLayer.new()
	layer.layer = 8
	help = Node2D.new()
	help.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	help.draw.connect(draw_help)
	layer.add_child(help)
	black = ColorRect.new()
	black.color = Color(0.92, 0.96, 1.0, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)

func right() -> bool:
	for i in way.size(): if went[i] != way[i]: return false
	return true

func work(delta: float) -> void:
	help.queue_redraw()
	widen(inside(), 0.62, delta)
	shake = maxf(shake - delta, 0.0)
	if busy:
		falls += delta
		return
	if solved or player.is_dead: return
	var me := to_local(player.global_position)
	if me.x < -20.0 and player.is_on_floor() and went != PackedInt32Array([-1, -1, -1, -1]): fresh()
	step -= delta
	if player.is_on_floor(): for i in way.size(): for h in 3:
		var r := ledge(i, h)
		if absf(me.y - r.position.y) > 14.0 or me.x < r.position.x - 12.0 or me.x > r.end.x + 12.0: continue
		if went[i] != h:
			went[i] = h
			for o in 3: if o != h: prints.erase(Vector2i(i, o))
			Sfx.play_part(self, "sand", -16.0, 0.0, 0.4, 0.7)
			Puff.burst(self, Vector2(me.x, r.position.y), Vector2(20, 4), 8, Color8(240, 250, 255), 0.5, Vector2(20, 90), 60.0, 500.0, Vector2(2, 5), 0.9)
		if step <= 0.0:
			step = 0.16
			prints[Vector2i(i, h)] = prints.get(Vector2i(i, h), []) + [me.x]
	if me.y > 420.0 and me.x > 0.0 and me.x < far():
		over("", false)
		return
	if me.x < far() - 4.0 or me.x > far() + 200.0 or me.y > 40.0: return
	if right(): finish()
	else: over("", true)

func fresh() -> void:
	went.fill(-1)
	prints.clear()

## The whole cornice comes down, and one digs oneself out at the beginning.
func over(_line: String, broke: bool) -> void:
	busy = true
	falls = 0.0
	player.freeze_player()
	if broke:
		shake = 1.0
		Sfx.play_part(self, "thunder_loud", -14.0, 0.0, 1.4, 1.2)
		Sfx.play_part(self, "stones_falling", -8.0, 0.0, 2.0, 0.7)
		for k in 5: Puff.burst(self, Vector2(far() - 100.0 - k * 200.0, 0), Vector2(90, 30), 20, Color8(240, 250, 255), 1.0, Vector2(60, 260), 180.0, 700.0, Vector2(6, 16), 0.93)
	var t := create_tween()
	t.tween_property(black, "color:a", 1.0, 0.6 if broke else 0.3)
	t.tween_callback(func() -> void:
		fresh()
		player.global_position = to_global(Vector2(-90, -2))
		player.velocity = Vector2.ZERO
		player.camera.reset_smoothing())
	t.tween_interval(0.35)
	t.tween_property(black, "color:a", 0.0, 0.5)
	t.tween_callback(func() -> void:
		busy = false
		player.can_move = true
		if broke:
			MiningState.say(self, ["It held right up to the end. Then all of it went. So one of my four was wrong, and it won't tell me which.", "All of it, again. Guessing won't do. One of those four notes is wrong. Which one can't be true?"][mini(fails, 1)], true) if fails < 2 else null
			failed())

func _draw() -> void:
	var off := Vector2(roundf(sin(clock * 60.0) * 3.0) * 2.0 * shake, 900.0 * falls * falls if busy and shake > 0.0 or busy and falls > 0.2 and shake > 0.0 else 0.0)
	for i in way.size(): for h in 3:
		var r := ledge(i, h)
		var p := r.position + off
		var body := PackedVector2Array([p, p + Vector2(r.size.x, 0), p + Vector2(r.size.x - 10, 26), p + Vector2(r.size.x * 0.7, 44), p + Vector2(r.size.x * 0.45, 34), p + Vector2(r.size.x * 0.2, 48), p + Vector2(12, 24)])
		var big := PackedVector2Array()
		var uv := PackedVector2Array()
		for q in body:
			big.append(q + Vector2(4.0 if q.x > p.x + r.size.x / 2.0 else -4.0, 4.0 if q.y > p.y else 0.0))
			uv.append((q + Vector2(i * 70.0 + h * 40.0, 0)) / 192.0)
		draw_colored_polygon(big, Color8(38, 62, 104))
		draw_colored_polygon(body, Color(0.86, 0.93, 1.0), uv, ICE)
		var n := int(r.size.x / 32.0)
		for k in n + 1:
			var w := minf(32.0, r.size.x - k * 32.0)
			if w > 0.0: draw_texture_rect_region(SNOW, Rect2(p.x + k * 32.0, p.y - 16, w, 56), Rect2(fposmod(k * 16.0 + i * 32.0 + h * 48.0, 112.0), 0, w / 2.0, 28))
		for x: float in prints.get(Vector2i(i, h), []): draw_rect(Rect2(Vector2(x - 5, p.y - 4).snapped(Vector2(2, 2)), Vector2(10, 4)), Color8(120, 156, 208))

func draw_help() -> void:
	if player == null or solved or busy or not inside() or Letterbox.cutscene(self) or player.global_position.x > to_global(Vector2(far(), 0)).x: return
	var n := range(4).filter(func(i: int) -> bool: return GameState.grove.get("seen", {}).has("note%d" % i))
	if n.is_empty(): return
	var lines := n.map(func(i: int) -> String: return CloudNote.SHORT[i]) + ["THE LAST LEDGE I TOUCH IN A GAP COUNTS"]                 # what has been read, to look at again
	ShadeKit.list(help, Vector2(help.get_viewport_rect().size.x - ShadeKit.wide(lines) - 16.0, 150), lines, PixelUI.GOLD, PixelUI.GOLD)

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var i := 0
	while i < way.size() - 1 and me.x > start_of(i) + GAP - 20.0: i += 1
	var bad := false
	for k in i: if went[k] != way[k]: bad = true
	var r := ledge(i, way[i])
	return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(Vector2(-200, 0))], [to_global(Vector2(clampf(me.x, 0.0, far()), 0))]], "steps": [[to_global(Vector2(-60, 0)), "GO BACK TO THE BEGINNING"] if bad else [to_global(r.get_center()), "OVER THIS ONE"]], "done": i, "of": way.size()}
