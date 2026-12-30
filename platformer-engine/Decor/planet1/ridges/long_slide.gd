class_name LongSlide extends GrovePuzzle
## THE CORNICE: the edge the cadet walks out on breaks off, and the whole slope comes after them. Bare ice, all the way down: nobody stands
## on it, one slides. D is faster, A brakes, and what lies in the way has to be jumped. The snow behind is never far off.
@export var edge := 700.0                       ## from here on it slides (x, from the node)
@export var end := 11000.0                      ## here the last crevasse begins, and it takes the avalanche
@export var way := PackedVector2Array()         ## the slope's line, for the snow that comes down it
@export var splits := PackedInt32Array()        ## after these points of it there is a crevasse
@export var lumps := PackedVector2Array()       ## blocks of ice to jump over
@export var trips := PackedVector2Array()       ## for Ojos: where to jump
const GLIDE := 640.0
const TOP := 800.0
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
var front := -INF                               # how far the snow has come
var pace := 0.0
var roar: AudioStreamPlayer
var gone := 0.0
var sliding := false
var over: Node2D
var puffs := 0.0

func set_up() -> void:
	for q in lumps:
		var b := StaticBody2D.new()
		var s := CollisionPolygon2D.new()
		s.polygon = PackedVector2Array([Vector2(-34, 14), Vector2(-26, -34), Vector2(-8, -46), Vector2(20, -42), Vector2(36, 24)])
		b.add_child(s)
		b.position = q
		add_child(b)
	over = Node2D.new()
	over.z_index = 5
	over.draw.connect(draw_snow)
	add_child(over)
	roar = AudioStreamPlayer.new()
	roar.stream = Sfx.looped("rocket_rumble")
	roar.volume_db = -60.0
	add_child(roar)

func y_at(x: float) -> float:
	for i in way.size() - 1: if x <= way[i + 1].x: return lerpf(way[i].y, way[i + 1].y, clampf((x - way[i].x) / (way[i + 1].x - way[i].x), 0.0, 1.0))
	return way[-1].y

func running() -> bool: return front > -INF

func work(delta: float) -> void:
	over.queue_redraw()
	var me := to_local(player.global_position)
	var on := inside() and me.x > edge and me.x < end + 200.0 and not player.is_dead
	if on != sliding:
		sliding = on
		player.ice_physics = on
	widen(on, 0.6, delta)
	if on and not solved and not running():
		front = edge - 420.0
		pace = 520.0
		gone = 0.0
		roar.play()
		Sfx.play_part(self, "thunder_loud", -7.0, 0.0, 2.4, 0.8)
		Puff.burst(self, Vector2(edge - 150.0, y_at(edge - 150.0)), Vector2(200, 20), 60, Color8(244, 250, 255), 1.3, Vector2(60, 320), 180.0, 500.0, Vector2(4, 16), 0.95)
		MiningState.say(self, "That was the edge. That was the EDGE!", true)
	if on and player.is_on_floor() and player.can_move:
		if player.velocity.x < GLIDE: player.velocity.x = move_toward(player.velocity.x, GLIDE, delta * 1500.0)
		player.velocity.x = clampf(player.velocity.x, 330.0, TOP)
		puffs -= delta
		if puffs <= 0.0:
			puffs = 0.07
			Puff.burst(self, me + Vector2(-10, -4), Vector2(6, 2), 4, Color8(240, 250, 255), 0.45, Vector2(40, 180), 40.0, 500.0, Vector2(2, 6), 0.9, Vector2(-1, -0.6))
	elif on and not player.is_on_floor() and player.can_move and not Input.is_action_pressed("move_left"): player.velocity.x = maxf(player.velocity.x, minf(GLIDE, absf(player.velocity.x) + 900.0 * delta))
	if running(): run(me, delta)
	if me.x > end + 380.0 and player.is_on_floor() and not solved: finish()

func run(me: Vector2, delta: float) -> void:
	if player.is_dead or me.x < edge - 500.0:                          # caught, or fallen: it is quiet again by the time one is back
		gone += delta
		if gone > 0.5: stop_it()
		return
	pace = move_toward(pace, clampf(590.0 + (me.x - front - 560.0) * 0.55, 470.0, 1000.0), delta * 700.0)
	if me.x > end: pace = maxf(pace, 620.0)
	front += pace * delta
	var near := clampf(1.0 - (me.x - front) / 1300.0, 0.0, 1.0)
	roar.volume_db = lerpf(-34.0, -11.0, near)
	player.camera.offset = Vector2(190.0, 20.0) + Vector2(sin(clock * 61.0), cos(clock * 47.0)) * 7.0 * near
	if front > end + 60.0:                                              # and down the hole it goes
		Sfx.play_part(self, "stones_falling", -8.0, 0.0, 2.6, 0.7)
		stop_it()
		return
	if front > me.x - 26.0 and absf(me.y - y_at(me.x)) < 420.0 and player.can_die:
		failed()
		player.has_flashed_red = true
		player.die()

func stop_it() -> void:
	front = -INF
	roar.stop()
	player.camera.offset = Vector2.ZERO
	gone = 0.0

func r_(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	if player == null: return
	var me := to_local(player.global_position)
	for i in way.size() - 1:                       # bare, wet ice on the slope
		var a := way[i]
		var b := way[i + 1]
		if i in splits or b.x < edge or b.x < me.x - 1800.0 or a.x > me.x + 2200.0: continue
		var band := PackedVector2Array([a + Vector2(0, -7), b + Vector2(0, -7), b + Vector2(0, 30), a + Vector2(0, 30)])
		var u := PackedVector2Array()
		for v in band: u.append(Vector2(v.y, v.x) / 192.0)
		draw_colored_polygon(PackedVector2Array([band[0], band[1], band[2] + Vector2(0, 4), band[3] + Vector2(0, 4)]), Color8(38, 62, 104))
		draw_colored_polygon(band, Color(0.95, 0.98, 1.0), u, ICE)
		draw_colored_polygon(PackedVector2Array([band[0], band[1], band[1] + Vector2(0, 8), band[0] + Vector2(0, 8)]), Color8(246, 252, 255))
		var x := a.x + 40.0 - fposmod(a.x, 64.0)
		while x < b.x - 40.0:
			var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
			var s := (b - a).normalized()
			draw_line(Vector2(x, y + 10.0 + 8.0 * r_(x)), Vector2(x, y + 10.0 + 8.0 * r_(x)) + s * (14.0 + 26.0 * r_(x + 1.0)), Color(1, 1, 1, 0.8), 2.0)
			x += 64.0
	for q in lumps:
		if absf(q.x - me.x) > 1700.0: continue
		var p := PackedVector2Array([q + Vector2(-34, 16), q + Vector2(-26, -34), q + Vector2(-8, -46), q + Vector2(20, -42), q + Vector2(36, 28)])
		var uv := PackedVector2Array()
		for v in p: uv.append(v / 192.0)
		var c := (p[0] + p[2] + p[4]) / 3.0
		var big := PackedVector2Array()
		for v in p: big.append(v + (v - c).sign() * 4.0)
		draw_colored_polygon(big, Color8(38, 62, 104))
		draw_colored_polygon(p, Color(0.9, 0.96, 1.0), uv, ICE)
		draw_colored_polygon(PackedVector2Array([p[0], p[1], p[2], p[2] + Vector2(6, 6), p[1] + Vector2(12, 4), p[0] + Vector2(12, 0)]), Color(0.96, 1.0, 1.0, 0.8))
		draw_rect(Rect2(q + Vector2(-14, -50), Vector2(36, 8)), Color8(248, 252, 255))

## The avalanche: a heap of rolling clouds in four whites, high behind and low in front, with blocks of ice jumping out of it.
func draw_snow() -> void:
	if not running() or player == null: return
	var me := to_local(player.global_position)
	if me.x - front > 1900.0: return
	var tones := [Color8(150, 178, 212), Color8(190, 212, 234), Color8(222, 236, 248), Color8(250, 253, 255)]
	for layer in 4:
		for k in 15:
			var s := k + layer * 20.0
			var back := k * 92.0 + 40.0 * r_(s) - layer * 6.0
			var x := front - back
			var rise := (90.0 + 250.0 * (1.0 - exp(-back / 420.0))) * (1.0 - layer * 0.19)
			var roll := clock * (2.6 + r_(s) * 1.6) + s * 1.7
			var r := (74.0 + 62.0 * r_(s + 3.0)) * (1.0 - layer * 0.1) * minf(0.55 + back / 500.0, 1.0)
			ball(Vector2(x + cos(roll) * 26.0, y_at(x) - rise + sin(roll) * 30.0), r, tones[layer])
			if layer < 2 and k > 1: over.draw_rect(Rect2(x - 60, y_at(x) - rise, 130, rise + 30.0), tones[layer])
	for k in 12:
		var u := fposmod(clock * (0.9 + 0.5 * r_(k)) + r_(k + 9.0), 1.0)
		var p := Vector2(front - 130.0 + u * 230.0, y_at(front) - 60.0 - sin(u * PI) * (110.0 + 90.0 * r_(k + 5.0)) + u * 40.0).snapped(Vector2(2, 2))
		var s := 6.0 + 4.0 * floorf(r_(k + 2.0) * 4.0)
		over.draw_rect(Rect2(p - Vector2(2, 2), Vector2(s + 4, s + 4)), Color8(74, 104, 150))
		over.draw_rect(Rect2(p, Vector2(s, s)), Color8(196, 226, 244))
	for k in 26:
		var u := fposmod(clock * (1.4 + r_(k)) + r_(k * 3.0), 1.0)
		over.draw_rect(Rect2(Vector2(front - 60.0 + u * 260.0, y_at(front + u * 200.0) - 10.0 - r_(k + 7.0) * 190.0 * (1.0 - u * 0.6)).snapped(Vector2(4, 4)), Vector2(4, 4) if k % 3 else Vector2(8, 8)), Color(1, 1, 1, 1.0 - u))

func ball(at: Vector2, r: float, c: Color) -> void:
	r = roundf(r / 8.0) * 8.0
	at = at.snapped(Vector2(4, 4))
	var y := -r
	while y < r:
		var w := roundf(sqrt(maxf(r * r - (y + 4.0) * (y + 4.0), 0.0)) / 8.0) * 8.0
		over.draw_rect(Rect2(at.x - w, at.y + y, w * 2.0, 8), c)
		y += 8.0

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var next := Vector2(end, y_at(end))
	for q in trips: if q.x > me.x + 40.0:
		next = q
		break
	return {"title": title, "goal": goal, "pieces": [], "spots": [[player.global_position if inside() else global_position]], "steps": [[to_global(next) + Vector2(0, -50), "JUMP HERE"]], "done": 0, "of": 0}
