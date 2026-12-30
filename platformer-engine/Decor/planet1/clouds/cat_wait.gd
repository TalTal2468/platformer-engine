class_name CatWait extends GrovePuzzle
## THE CAT'S PATIENCE: a cliff with nothing to stand on, and the cat on top of it. Nothing can be done here, that is the point of it: sit down
## on the flat stone and keep still, and after a while the cat comes down, has a look, and goes home the way it always goes. Where it
## steps the loose snow falls off, and there are ledges. The node is the foot of the cliff.
const LEDGES := [Vector2(-262, -150), Vector2(-96, -300), Vector2(-262, -450), Vector2(-96, -600)]
const TALL := 750.0
const HALF := 66.0
const SEAT := Vector2(-620, 0)
const NEAR := Vector2(-470, 0)                         # it comes this close, no closer
const ICE := preload("res://Assets/Planet1/gorge/stone.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
const COMES := 5.0
const HOP := 0.62
const SITS := 4.5
var bodies: Array = []
var bare := [0.0, 0.0, 0.0, 0.0]                       # how much of the snow has come off
var sat := -1.0
var fled := -1.0
var from := Vector2.ZERO
var air := ColdAir.new()

func set_up() -> void:
	for q: Vector2 in LEDGES:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		(s.shape as RectangleShape2D).size = Vector2(HALF * 2.0, 24)
		s.position.y = 12.0
		s.one_way_collision = true
		s.disabled = true
		b.add_child(s)
		b.position = q
		add_child(b)
		bodies.append(s)

func restore() -> void: for i in 4: show_ledge(i, true)

func show_ledge(i: int, at_once := false) -> void:
	if bare[i] > 0.0: return
	bare[i] = 1.0 if at_once else 0.01
	(bodies[i] as CollisionShape2D).set_deferred("disabled", false)
	if at_once: return
	Sfx.play_part(self, "sand", -12.0, 0.0, 0.6, 0.9)
	Puff.burst(self, LEDGES[i] + Vector2(0, -10), Vector2(HALF, 10), 30, Color8(246, 252, 255), 1.0, Vector2(10, 90), 60.0, 700.0, Vector2(4, 12), 0.92, Vector2(0, 1))

## Its way: down over all of it, to the cadet, and up again. [when, where]
func stops() -> Array:
	var out := [[COMES, Vector2(60, -TALL)]]
	for i in range(3, -1, -1): out.append([out[-1][0] + HOP, LEDGES[i]])
	out.append([out[-1][0] + HOP, Vector2(-210, 0)])
	out.append([out[-1][0] + 2.4, NEAR])
	out.append([out[-1][0] + SITS, NEAR])
	out.append([out[-1][0] + 2.4, Vector2(-210, 0)])
	for q: Vector2 in LEDGES: out.append([out[-1][0] + HOP + 0.25, q])
	out.append([out[-1][0] + HOP, Vector2(60, -TALL)])
	out.append([out[-1][0] + 2.0, Vector2(320, -TALL)])
	return out

func work(delta: float) -> void:
	var me := to_local(player.global_position)
	widen(inside(), 0.66, delta)
	for i in 4: if bare[i] > 0.0: bare[i] = minf(bare[i] + delta * 2.0, 1.0)
	if inside() and not player.is_dead: air.hold(self, me)
	if me.x > 20.0 and me.y < -TALL + 20.0 and player.is_on_floor() and not solved: finish()
	if fled >= 0.0: fled += delta
	if fled > 6.0: fled = -1.0
	if solved or bare[3] > 0.0 and sat < 0.0: return
	if sat < 0.0:
		if fled < 0.0 and me.distance_to(SEAT) < 70.0 and player.is_on_floor() and ask("SIT DOWN", to_global(SEAT) + Vector2(0, -130)):
			sat = 0.0
			player.velocity = Vector2.ZERO
			MiningState.say(self, "All right. Five minutes. I haven't sat down since the ridge.", true)
		return
	sat += delta
	var all := stops()
	var restless := player.velocity.length() > 30.0 or absf(me.x - SEAT.x) > 90.0
	if restless and sat < all[8][0]:
		if sat > COMES:
			fled = 0.0
			from = place(sat)[0]
			MiningState.say(self, "And off it goes. It was coming down to have a look, and I had to fidget.", true)
			failed()
		sat = -1.0
		return
	for i in 4: if sat >= all[9 + i][0]: show_ledge(i)
	if sat > all[-1][0]: sat = -1.0
	elif sat > all[-2][0] and sat - delta <= all[-2][0]: MiningState.say(self, "So that's how it gets up there. It just had to be asked nicely. Or not at all.", true)

## [where it is, whether it walks, whether to the left] at `t`.
func place(t: float) -> Array:
	var all := stops()
	if t <= all[0][0]: return [all[0][1], 0, true]
	for i in all.size() - 1:
		var a: Array = all[i]
		var b: Array = all[i + 1]
		if t > b[0]: continue
		if a[1] == b[1]: return [a[1], 0, true]
		var u: float = (t - a[0]) / (b[0] - a[0])
		var hop: bool = absf((b[1] as Vector2).y - (a[1] as Vector2).y) > 20.0
		if hop: u = clampf((t - (b[0] - HOP)) / HOP, 0.0, 1.0)
		if hop and u == 0.0: return [a[1], 0, true]
		return [(a[1] as Vector2).lerp(b[1], u) - Vector2(0, sin(u * PI) * 74.0 if hop else 0.0), 2 if hop else 1, (b[1] as Vector2).x < (a[1] as Vector2).x]
	return [all[-1][1], 0, false]

func _draw() -> void:
	for i in 4:
		var q: Vector2 = LEDGES[i]
		var u: float = bare[i]
		if u > 0.0:
			var p := PackedVector2Array([q + Vector2(-HALF, 0), q + Vector2(HALF, 0), q + Vector2(HALF - 10, 26), q + Vector2(20, 38), q + Vector2(-HALF + 14, 24)])
			var big := PackedVector2Array()
			var uv := PackedVector2Array()
			for v in p:
				big.append(v + Vector2(signf(v.x - q.x) * 4.0, 4.0 if v.y > q.y else -4.0))
				uv.append(v / 256.0)
			draw_colored_polygon(big, Color8(44, 52, 74))
			draw_colored_polygon(p, Color.WHITE, uv, ICE)
			draw_rect(Rect2(q + Vector2(-HALF, 0), Vector2(HALF * 2.0, 4)), Color8(196, 212, 232))
		if u < 1.0:                                              # a heap of snow against the wall, like all the others
			for k in 9:
				var x := -HALF + k * HALF * 2.0 / 9.0
				var h := roundf((16.0 + 14.0 * sin(PI * (k + 0.5) / 9.0) + 5.0 * sin(k * 2.3 + i)) * (1.0 - u) / 2.0) * 2.0
				draw_rect(Rect2(q.x + x, q.y - h * 0.5 - 2, HALF * 2.0 / 9.0 + 1, h + 4), Color8(150, 178, 212, int(255 * (1.0 - u))))
				draw_rect(Rect2(q.x + x, q.y - h * 0.5, HALF * 2.0 / 9.0 + 1, h), Color(0.93, 0.97, 1.0, 1.0 - u))
	for q: Array in [[-54, -16, 108, 16, 0], [-46, -24, 92, 8, 1]]:                                     # the stone to sit on
		draw_rect(Rect2(SEAT + Vector2(q[0] - 2, q[1] - 2), Vector2(q[2] + 4, q[3] + 2)), Color8(44, 52, 74))
		draw_rect(Rect2(SEAT + Vector2(q[0], q[1]), Vector2(q[2], q[3])), [Color8(110, 130, 164), Color8(150, 170, 202)][q[4]])
	if solved: return
	if fled >= 0.0:
		if fled < 3.0: GorgeCat.cell(self, 2 + int(fled * 12.0) % 6, from + Vector2(fled * 330.0, 0), false, GorgeCat.BIG, Color(1, 1, 1, clampf(2.0 - fled, 0.0, 1.0)))
		return
	if bare[3] > 0.0 and sat < 0.0: return
	var c := place(maxf(sat, 0.0))
	var f := 2 + int(clock * 8.0) % 6 if c[1] == 1 else (4 if c[1] == 2 else (8 if sat < COMES - 1.4 else (1 if fposmod(clock, 3.0) > 2.7 else 0)))
	GorgeCat.cell(self, f, c[0], c[2], GorgeCat.BIG, Color.WHITE)

func eye() -> Dictionary: return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(SEAT)], [global_position]], "steps": [[to_global(SEAT) + Vector2(0, -40), "SIT DOWN, AND KEEP STILL"] if bare[3] == 0.0 else [to_global(LEDGES[0]), "UP THE WAY THE CAT WENT"]], "done": int(bare[3] > 0.0), "of": 2}
