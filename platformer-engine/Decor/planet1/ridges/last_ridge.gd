class_name LastRidge extends GrovePuzzle
## THE LAST RIDGE: towers of ice on a crest as narrow as a wall. Each carries the cadet for a moment, and then it goes. So nobody stops:
## tower, ring, ring, tower, and the ones behind come down one after the other.
@export var towers := PackedVector2Array()        ## the middle of their tops (from the node)
@export var rests := PackedVector2Array()         ## solid ground in between: from x to x
@export var far := 5000.0
const HALF := 74.0
const LASTS := 1.15
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
var stands: Array = []                            # {t, y, v, shape, body}
var rings: Array = []
var quiet := 0.0
var under := false

func set_up() -> void:
	rings = parts(HookRing)
	for q in towers:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		(s.shape as RectangleShape2D).size = Vector2(HALF * 2.0, 1400)
		s.position.y = 700.0
		b.add_child(s)
		b.position = q
		add_child(b)
		stands.append({"t": -1.0, "y": 0.0, "v": 0.0, "shape": s, "body": b})

func work(delta: float) -> void:
	var me := to_local(player.global_position)
	widen(inside(), 0.62, delta)
	var ground := player.is_on_floor()
	var safe := false
	for q in rests: safe = safe or ground and me.x > q.x and me.x < q.y
	quiet = quiet + delta if safe else 0.0
	for i in stands.size():
		var s: Dictionary = stands[i]
		if ground and s.t < 0.0 and absf(me.x - towers[i].x) < HALF + 14.0 and absf(me.y - towers[i].y) < 16.0:
			s.t = 0.0
			under = true
			Sfx.play_part(self, "stones_falling", -19.0, 0.0, 0.7, 1.6)
		if s.t < 0.0: continue
		s.t += delta
		if s.t > LASTS:
			if s.v == 0.0:
				(s.shape as CollisionShape2D).set_deferred("disabled", true)
				Sfx.play_part(self, "stones_falling", -10.0, 0.3, 1.4, 0.7)
				Puff.burst(self, towers[i] + Vector2(0, 40), Vector2(HALF, 60), 26, Color8(236, 248, 255), 0.9, Vector2(40, 200), 180.0, 600.0, Vector2(4, 10), 0.9)
			s.v += 1500.0 * delta
			s.y += s.v * delta
		if quiet > 0.35 and s.t > LASTS + 0.6 or player.is_dead and s.t > LASTS + 0.6:       # from firm ground one finds them standing again
			s.t = -1.0
			s.y = 0.0
			s.v = 0.0
			(s.shape as CollisionShape2D).set_deferred("disabled", false)
	if under and player.has_flashed_red:
		under = false
		failed()
	if me.x > far and ground and not solved: finish()

func r_(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	if player == null: return
	var mx := to_local(player.global_position).x
	for i in rings.size():                                   # ASTRA-4 set a pole on every needle that had room for one
		var r: Vector2 = rings[i].position
		if absf(r.x - mx) > 2000.0: continue
		var foot := r + Vector2(64, 190.0 + 40.0 * r_(i))
		var n := PackedVector2Array([foot + Vector2(-26, 0), foot + Vector2(24, 0), foot + Vector2(34, 260), foot + Vector2(52, 1500), foot + Vector2(-60, 1500), foot + Vector2(-38, 300)])
		var u := PackedVector2Array()
		for v in n: u.append(v / 192.0)
		var line := PackedVector2Array()
		for v in n: line.append(v + Vector2(signf(v.x - foot.x) * 4.0, 0))
		draw_colored_polygon(line, Color8(52, 78, 120))
		draw_colored_polygon(n, Color(0.62, 0.72, 0.84), u, ICE)
		for k in 2: draw_texture_rect_region(SNOW, Rect2(foot.x - 30 + k * 28, foot.y - 16, 28, 68), Rect2(20 + k * 14 + i * 9 % 60, 0, 14, 34))
		var ink := Color8(44, 40, 52)
		draw_rect(Rect2(foot.x - 5, r.y - 60, 10, foot.y - r.y + 60), ink)
		draw_rect(Rect2(foot.x - 3, r.y - 58, 6, foot.y - r.y + 56), Color8(128, 92, 70))
		draw_rect(Rect2(foot.x - 3, r.y - 58, 2, foot.y - r.y + 56), Color8(170, 126, 92))
		draw_rect(Rect2(r.x - 8, r.y - 62, 74, 10), ink)
		draw_rect(Rect2(r.x - 6, r.y - 60, 70, 6), Color8(150, 108, 80))
	for i in towers.size():
		if absf(towers[i].x - mx) > 2000.0: continue
		var s: Dictionary = stands[i]
		if s.y > 1800.0: continue
		var shake := (2.0 if int(clock * 30.0) % 2 else -2.0) if s.t >= 0.0 and s.t < LASTS else 0.0
		var at := towers[i] + Vector2(shake, s.y)
		var p := PackedVector2Array([Vector2(-HALF, 0), Vector2(HALF, 0), Vector2(HALF - 6, 120), Vector2(HALF + 4, 300), Vector2(HALF - 12, 620), Vector2(HALF + 10, 1400), Vector2(-HALF - 10, 1400), Vector2(-HALF + 14, 700), Vector2(-HALF - 2, 380), Vector2(-HALF + 6, 160)])
		var body := PackedVector2Array()
		var big := PackedVector2Array()
		var uv := PackedVector2Array()
		for v in p:
			body.append(at + v)
			big.append(at + v + Vector2(signf(v.x) * 4.0, 0))
			uv.append((v + Vector2(i * 83.0, 0)) / 192.0)
		draw_colored_polygon(big, Color8(38, 62, 104))
		draw_colored_polygon(body, Color(0.9, 0.96, 1.0), uv, ICE)
		draw_colored_polygon(PackedVector2Array([body[0], body[9], body[8], body[7], body[7] + Vector2(16, 0), body[8] + Vector2(18, 0), body[9] + Vector2(14, 0), body[0] + Vector2(20, 0)]), Color(0.95, 1.0, 1.0, 0.7))
		draw_colored_polygon(PackedVector2Array([body[1] - Vector2(24, 0), body[1], body[2], body[3], body[4], body[4] - Vector2(26, 0), body[3] - Vector2(30, 0), body[2] - Vector2(20, 0)]), Color(0.2, 0.38, 0.64, 0.42))
		if s.t >= 0.0:                                    # cracks run down it while it still stands
			var n := int(clampf(s.t / LASTS, 0.0, 1.0) * 14.0)
			for k in n: draw_rect(Rect2((at + Vector2(-30.0 + 60.0 * r_(k + i * 5.0) , 20 + k * 22)).snapped(Vector2(2, 2)), Vector2(4 + 10 * (k % 2), 24 if k % 2 == 0 else 4)), Color8(44, 74, 122))
		for k in 5: draw_texture_rect_region(SNOW, Rect2(at.x - HALF - 4 + k * 31.2, at.y - 18, 31.2, 68), Rect2(fposmod(i * 41.0 + k * 15.6, 112.0), 0, 15.6, 34))

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var next: HookRing = null
	for r: HookRing in rings: if r.position.x > me.x + 50.0 and (next == null or r.position.x < next.position.x): next = r
	return {"title": title, "goal": goal, "pieces": [], "spots": [[player.global_position if inside() else global_position]], "steps": [[next.global_position if next else to_global(Vector2(far, 0)), "HOOK THIS ONE NEXT" if next else "NEARLY THERE"]], "done": rings.find(next) if next else rings.size(), "of": rings.size()}
