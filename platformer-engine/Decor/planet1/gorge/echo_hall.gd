class_name EchoHall extends GrovePuzzle
## THE ECHO: a hall so full of fog that nobody sees the ledges in it. Call (F), and whatever the sound comes to answers and can be seen for a
## moment. Stone answers low and holds. Ice answers high, and breaks a moment after somebody lands on it. Every call shakes the
## icicles under the roof: call too often, and they come down. Under a ledge one is safe from them. They calm down by themselves.
@export var ledges := PackedVector3Array()           ## x, y (from the node), and 0 stone, 1 ice
@export var top := Rect2()                           ## standing in here is up
@export var way := PackedInt32Array()                ## a way up, for Ojos
const HALF := 62.0
const FAR := 900.0
const SOUND := 780.0                              # how fast a call goes
const SEEN := 3.4
const CALM := 0.17                                # shaking lost a second
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
const ROCK := preload("res://Assets/Planet1/gorge/stone.png")
const CICLES := preload("res://Assets/Planet1/gorge/icicles.png")
var bodies: Array[CollisionShape2D] = []
var lit: Array[float] = []
var broken: Array[float] = []                     # seconds since it was landed on (ice), or -1
var calls: Array = []                             # {at, r, done: {}}
var shake := 0.0
var falling: Array = []                           # {x, y, t, v}
var quiet := 0.0
var moths: Array = []

func set_up() -> void:
	glow.z_index = 6                              # an answer comes right through the fog
	for l in ledges:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(HALF * 2.0, 16)
		s.shape = r
		s.position = Vector2(0, 8)
		s.one_way_collision = true
		b.add_child(s)
		b.position = Vector2(l.x, l.y)
		add_child(b)
		bodies.append(s)
		lit.append(0.0)
		broken.append(-1.0)
	for i in 9: moths.append({"p": Vector2(i * 150 - 500, -300), "k": i * 0.7, "to": -1})

func place(i: int) -> Vector2: return Vector2(ledges[i].x, ledges[i].y)
func chest() -> Vector2: return to_local(player.global_position) + Vector2(0, -26)

func call_out() -> void:
	calls.append({"at": chest(), "r": 0.0, "done": {}})
	quiet = 0.0
	shake += 1.0
	Sfx.play(self, ShipSfx.tone("gorge_call", 0.7, func(s: float) -> float: return (sin(TAU * (430.0 + 90.0 * minf(s * 9.0, 1.0)) * s) + 0.35 * sin(TAU * 860.0 * s)) * minf(s * 30.0, 1.0) * exp(-s * 4.0) * 0.5), -12.0)
	GroveKit.keep("seen", "echo_called")
	if shake > 3.0: come_down()
	elif shake > 2.0:
		Sfx.play_part(self, "stones_falling", -20.0, 0.3, 0.9, 1.5)
		for k in 8: Puff.burst(self, Vector2(chest().x + (k - 4) * 90.0, chest().y - 330.0), Vector2(20, 4), 4, Color8(226, 242, 252), 1.2, Vector2(10, 60), 90.0, 300.0, Vector2(2, 4), 0.8, Vector2(0, 1))
		if not GameState.grove.get("seen", {}).has("echo_shake"):
			GroveKit.keep("seen", "echo_shake")
			MiningState.say(self, "That shook something loose up there. I'd better be quiet for a bit.", true)

func come_down() -> void:
	shake = 1.0
	Sfx.play_part(self, "stones_falling", -8.0, 0.0, 2.6, 1.2)
	MiningState.say(self, "Too loud! It's all coming down!", true)
	failed()
	for k in 11: falling.append({"x": chest().x + (k - 5) * 76.0 + randf_range(-14, 14), "y": chest().y - 620.0 - absf(k - 5) * 60.0 - randf_range(0, 80), "t": 0.55, "v": 0.0, "f": k % 8})

func work(delta: float) -> void:
	shake = maxf(shake - CALM * delta, 0.0)
	quiet += delta
	for i in lit.size():
		lit[i] = maxf(lit[i] - delta, 0.0)
		if broken[i] >= 0.0:
			broken[i] += delta
			if broken[i] > 0.75 and not bodies[i].disabled:
				bodies[i].set_deferred("disabled", true)
				Sfx.play_part(self, "stones_falling", -14.0, 1.0, 0.7, 2.0)
				Puff.burst(self, place(i) + Vector2(0, 8), Vector2(HALF, 8), 18, Color8(190, 230, 246), 0.8, Vector2(30, 130), 180.0, 800.0, Vector2(4, 8), 0.95)
	for c: Dictionary in calls:
		c.r += SOUND * delta
		for i in ledges.size():
			var d := place(i).distance_to(c.at)
			if c.done.has(i) or d > c.r or broken[i] > 0.75: continue
			c.done[i] = true
			lit[i] = SEEN
			if d < 700.0: Sfx.play(self, ShipSfx.blip((300.0 if ledges[i].z < 0.5 else 940.0) - d * 0.06), -22.0 - d * 0.014)
	calls = calls.filter(func(c: Dictionary) -> bool: return c.r < FAR)
	for f: Dictionary in falling: drop(f, delta)
	falling = falling.filter(func(f: Dictionary) -> bool: return f.t > -3.0)
	for m: Dictionary in moths: flit(m, delta)
	if not inside(): return
	if player.can_move and not player.is_dead and quiet > 0.35 and Input.is_action_pressed("interact") and not down_before: call_out()
	if not solved and not GameState.grove.get("seen", {}).has("echo_called"):
		prompt_on = true
		prompt_at = player.global_position + Vector2(0, -130)
		if prompt.text != "F - CALL OUT": prompt.text = "F - CALL OUT"
	if not player.is_on_floor(): return
	var me := to_local(player.global_position)
	if top.has_point(me):
		finish()
		return
	for i in ledges.size():
		if absf(me.x - ledges[i].x) < HALF + 12.0 and absf(me.y - ledges[i].y) < 12.0:
			lit[i] = maxf(lit[i], 1.0)
			if ledges[i].z > 0.5 and broken[i] < 0.0:
				broken[i] = 0.0
				Sfx.play_part(self, "stones_falling", -26.0, 0.8, 0.3, 2.4)
			return
	if me.y > -20.0 and broken.any(func(b: float) -> bool: return b > 2.5):          # down on the floor of the hall: it freezes over again
		if not solved: failed()
		for i in broken.size(): if broken[i] > 0.75:
			broken[i] = -1.0
			bodies[i].set_deferred("disabled", false)

func drop(f: Dictionary, delta: float) -> void:
	f.t -= delta
	if f.t > 0.0 or f.has("hit"): return
	f.v += 1500.0 * delta
	var from := to_global(Vector2(f.x, f.y))
	var to := from + Vector2(0, f.v * delta + 20.0)
	f.y += f.v * delta
	var me := player.global_position + Vector2(0, -26)
	if absf(from.x - me.x) < 26.0 and absf(from.y - me.y) < 40.0 and not player.is_dead and player.can_die:
		f.hit = true
		player.has_flashed_red = true
		player.die()
	elif f.y > -30.0 or ledges_at(Vector2(f.x, f.y)): f.hit = true
	if f.has("hit"):
		f.t = -9.0
		Puff.burst(self, to_local(to), Vector2(10, 6), 10, Color8(214, 240, 252), 0.6, Vector2(40, 190), 160.0, 900.0, Vector2(2, 6), 0.95, Vector2(0, -1))

func ledges_at(p: Vector2) -> bool:
	for i in ledges.size(): if broken[i] < 0.75 and absf(p.x - ledges[i].x) < HALF and absf(p.y - ledges[i].y - 6.0) < 26.0: return true
	return false

## Moths that live in the fog. Sound wakes them, and they sit down on whatever answered it. Only on stone: ice is too cold for them.
func flit(m: Dictionary, delta: float) -> void:
	if m.to < 0 or lit[m.to] <= 0.0 and randf() < delta * 0.4: m.to = posmod(int(clock * 3.0 + m.k * 9.0), maxi(ledges.size(), 1))
	for tries in 6: if ledges[m.to].z > 0.5: m.to = (m.to + 1) % ledges.size()
	var goal_ := place(m.to) + Vector2(sin(clock * 1.7 + m.k * 5.0) * 60.0, -34.0 + sin(clock * 2.9 + m.k * 3.0) * 26.0)
	m.p = (m.p as Vector2).lerp(goal_, minf(delta * 0.9, 1.0)) + Vector2(sin(clock * 7.0 + m.k * 11.0), cos(clock * 6.0 + m.k * 7.0)) * 0.9

func _draw() -> void:
	for i in ledges.size():
		if broken[i] > 0.75: continue
		var p := place(i)
		var near := clampf(1.35 - p.distance_to(chest()) / 210.0, 0.0, 0.75)
		var a := maxf(clampf(lit[i] / 1.4, 0.0, 1.0), near)
		if solved: a = maxf(a, 0.55)
		if a <= 0.02: continue
		var shiver := Vector2(2.0 if int(clock * 30.0) % 2 else -2.0, 0) if broken[i] >= 0.0 else Vector2.ZERO
		ledge(p + shiver, ledges[i].z > 0.5, a)
	for f: Dictionary in falling: if f.t <= 0.55 and not f.has("hit"):
		var s := Vector2(2.0 if int(clock * 30.0) % 2 else -2.0, 0) if f.t > 0.0 else Vector2.ZERO
		draw_texture_rect_region(CICLES, Rect2(Vector2(f.x - 24, f.y - 100) + s, Vector2(48, 128)), Rect2(f.f * 24, 0, 24, 64))

func ledge(p: Vector2, ice: bool, a: float, on: CanvasItem = self) -> void:
	var c := Color(1, 1, 1, a)
	var ink := Color(0.13, 0.17, 0.25, a)
	for k in 5:                                                      # a wedge, in steps
		var w := HALF * 2.0 - k * k * 6.0
		var r := Rect2(p.x - w / 2.0, p.y + k * 10.0, w, 10)
		on.draw_rect(r.grow_individual(2, 0, 2, 2), ink)
		on.draw_texture_rect_region(ICE if ice else ROCK, r, Rect2(fposmod(p.x / 2.0, 30.0) + k * 3.0, k * 5.0 + 4.0, w / 2.0, 5), c)
	if ice:
		for q: Array in [[-30, 6, 4, 12], [-26, 16, 14, 4], [-14, 18, 4, 12], [18, 4, 4, 16], [22, 18, 12, 4]]: on.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color(0.3, 0.5, 0.7, a))
		on.draw_rect(Rect2(p + Vector2(-HALF, 0), Vector2(HALF * 2.0, 4)), Color(0.93, 1.0, 1.0, a))
	else: on.draw_texture_rect_region(SNOW, Rect2(p.x - HALF, p.y - 18, HALF * 2.0, 52), Rect2(fposmod(p.x, 60.0), 0, HALF, 26), c)

func draw_glow() -> void:
	for c: Dictionary in calls:                                       # the call itself, going out in broken rings
		for ring in 3:
			var r: float = c.r - ring * 26.0
			if r < 10.0: continue
			var n := int(clampf(r / 7.0, 16.0, 90.0))
			for k in n: if (k + ring) % 3: glow.draw_rect(Rect2((c.at + Vector2.from_angle(TAU * k / n) * r).snapped(Vector2(4, 4)) - Vector2(2, 2), Vector2(6, 6)), Color(0.8, 0.97, 1.0, (0.75 - ring * 0.2) * (1.0 - c.r / FAR)))
	for i in ledges.size(): if lit[i] > 0.0 and broken[i] < 0.75 and lit[i] > 0.0:
		var a := clampf(lit[i] / 1.2, 0.0, 1.0)
		var shiver := Vector2(2.0 if int(clock * 30.0) % 2 else -2.0, 0) if broken[i] >= 0.0 else Vector2.ZERO
		ledge(place(i) + shiver, ledges[i].z > 0.5, a, glow)
		glow.draw_rect(Rect2(place(i) + shiver - Vector2(HALF, 2), Vector2(HALF * 2.0, 4)), Color(1.0, 0.86, 0.52, a) if ledges[i].z < 0.5 else Color(0.62, 0.95, 1.0, a))
	for i in ledges.size(): if lit[i] > SEEN - 0.5 and broken[i] < 0.75:
		var u := (SEEN - lit[i]) * 2.0
		glow.draw_rect(Rect2(place(i) - Vector2(HALF + 8 + u * 20.0, 10 + u * 10.0), Vector2(HALF * 2 + 16 + u * 40.0, 60 + u * 20.0)), Color(1.0, 0.85, 0.5, 0.3 * (1.0 - u)) if ledges[i].z < 0.5 else Color(0.5, 0.9, 1.0, 0.3 * (1.0 - u)))
	for m: Dictionary in moths:
		var f := int(clock * 12.0 + m.k * 5.0) % 3
		var p := (m.p as Vector2).snapped(Vector2(2, 2))
		for s: float in [14.0, 8.0]: glow.draw_rect(Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), Color(0.6, 1.0, 0.9, 0.07))
		glow.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(2, 6)), Color8(240, 255, 250))
		for s: float in [-1.0, 1.0]: glow.draw_rect(Rect2(p + Vector2(s * 4.0 - 3.0, -4 + f * 2), Vector2(6, [6, 4, 2][f])), Color8(140, 240, 220))
	if solved or not inside(): return
	var at := chest() + Vector2(-26, -76)                             # over the cadet: how loud it has been
	if shake > 0.05: for i in 3:
		var full := clampf(shake - i, 0.0, 1.0)
		glow.draw_rect(Rect2(at + Vector2(i * 18, 0), Vector2(16, 8)), HillsKit.INK)
		glow.draw_rect(Rect2(at + Vector2(i * 18 + 2, 2), Vector2(12.0 * full, 4)), Color(0.6, 0.95, 1.0) if shake < 2.0 else Color8(255, 130, 90))

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var next := way[0]
	for i in way.size(): if me.y < ledges[way[i]].y + 14.0 and absf(me.x - ledges[way[i]].x) < 90.0: next = way[i + 1] if i + 1 < way.size() else -1
	return {"title": title, "goal": goal, "pieces": [], "spots": Array(ledges).map(func(l: Vector3) -> Array: return [to_global(Vector2(l.x, l.y))]), "steps": [[to_global(place(next)) if next >= 0 else to_global(top.get_center()), "STONE. IT HOLDS" if next >= 0 and ledges[next].z < 0.5 else ("QUICK. IT BREAKS" if next >= 0 else "UP THERE")]], "done": maxi(way.find(next), 0), "of": way.size()}
