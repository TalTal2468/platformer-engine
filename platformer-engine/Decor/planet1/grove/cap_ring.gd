class_name CapRing extends GrovePuzzle
## Caps (GlowCap children): each throws the cadet up once and goes dark. All of them have to be dark at the same time, without
## touching the ground on the way: that wakes them again. A cap tied to another switches that one too, on or off.

var caps: Array = []
var going := false                    # some have been bounced on
var rest := 0.0
var path: Array[int] = []

func set_up() -> void:
	caps = parts(GlowCap)

func restore() -> void:
	for c: GlowCap in caps: c.lit = true

func tie(i: int) -> int:
	var c: GlowCap = caps[i]
	return caps.find(c.get_node_or_null(c.tied)) if not c.tied.is_empty() else -1

func lit_now() -> int:
	var s := 0
	for i in caps.size(): if caps[i].lit: s |= 1 << i
	return s

func work(delta: float) -> void:
	rest -= delta
	for i in caps.size():
		var c: GlowCap = caps[i]
		var d := player.global_position - c.global_position
		if c.lit and rest <= 0.0 and absf(d.x) < GlowCap.HALF + 8.0 and d.y > -8.0 and d.y < 26.0 and player.velocity.y >= 0.0 and not player.is_on_floor() and not player.is_dead: bounce(i)
	if going and not solved and (player.is_on_floor() or player.is_dead): again()

func bounce(i: int) -> void:
	var c: GlowCap = caps[i]
	rest = 0.12
	c.press = 1.0
	player.is_dashing = false
	player.dash_bursts = 0
	player.velocity.y = -c.power()
	player.jumps = player.max_jumps - 1
	player.can_dash_internal = true
	player.coyote_timer = 0.0
	player.just_wall_jumped = false
	Sfx.play_part(self, "start_chime", -17.0, 0.0, 0.7, 0.8 + 0.12 * path.size() if not solved else 1.0)
	Puff.burst(self, c.position, Vector2(40, 4), 14, GroveKit.SAP if c.gold else GroveKit.GLOW, 0.6, Vector2(40, 130), 70.0, 60.0, Vector2(2, 4), 0.8)
	if solved: return
	going = true
	path.append(i)
	c.lit = false
	var t := tie(i)
	if t >= 0:
		caps[t].lit = not caps[t].lit
		Puff.burst(self, caps[t].position, Vector2(40, 4), 8, GroveKit.PALE, 0.5, Vector2(20, 80), 90.0, 0.0, Vector2(2, 3), 0.8)
	if lit_now() == 0:
		finish()
		for q: GlowCap in caps: q.lit = true

func again() -> void:
	going = false
	path.clear()
	for c: GlowCap in caps: c.lit = c.starts_lit
	Sfx.play_part(self, "stones_falling", -24.0, 0.0, 0.6, 0.8)
	failed()

func _draw() -> void:
	for i in caps.size():
		var t := tie(i)
		if t < 0: continue
		var a := foot(caps[i])
		var z := foot(caps[t])
		GroveKit.cord(self, a, z, -34.0, Color8(76, 42, 42), 10.0)
		GroveKit.cord(self, a - Vector2(0, 2), z - Vector2(0, 2), -34.0, Color8(148, 78, 78), 4.0)

func foot(c: GlowCap) -> Vector2: return c.position + (Vector2(0, minf(c.stalk - 14.0, 58.0)) if c.arm == 0.0 else Vector2(0, 26))

func draw_glow() -> void:
	for i in caps.size():
		var c: GlowCap = caps[i]
		var t := tie(i)
		if t >= 0:                                          # light runs along the root, from the cap that pulls to the one that is pulled
			var u := fposmod(clock * 0.45 + i * 0.3, 1.0)
			GroveKit.cord(glow, foot(c) - Vector2(0, 2), foot(caps[t]) - Vector2(0, 2), -34.0, Color(GroveKit.GLOW, 0.9), 4.0, maxf(u - 0.16, 0.0), u)
			var tip := foot(caps[t])
			var s := signf(foot(c).x - tip.x)
			for k in 3: glow.draw_rect(Rect2(tip + Vector2(s * (20 + k * 6) - 2, -10 - k * 4), Vector2(4, 8 + k * 8)), Color(GroveKit.GLOW, 0.75))
	var left := caps.filter(func(c: GlowCap) -> bool: return c.lit).size()
	if inside() and going and not solved: GroveKit.text(glow, "%d STILL LIT" % left, to_local(player.global_position) + Vector2(0, -78), GroveKit.PALE)

## The shortest way to the dark from here: the caps still to take, in order.
func answer() -> Array:
	var from := lit_now()
	var q := [[from, path[-1] if not path.is_empty() else -1, []]]
	var seen := {}
	while not q.is_empty():
		var e: Array = q.pop_front()
		if e[0] == 0: return e[2]
		for i in caps.size():
			if not (e[0] >> i) & 1 or i == e[1] or not in_reach(e[1], i): continue
			var s: int = e[0] & ~(1 << i)
			var t := tie(i)
			if t >= 0: s ^= 1 << t
			if seen.has([s, i]): continue
			seen[[s, i]] = true
			q.append([s, i, e[2] + [i]])
	return []

## From one cap to the next with nothing but one jump in the air.
func in_reach(a: int, z: int) -> bool:
	var to: GlowCap = caps[z]
	if a < 0: return to.arm == 0.0
	var from: GlowCap = caps[a]
	var up := from.position.y - to.position.y
	var top := from.power() * from.power() / 3600.0 + 160.0
	if up > top - 14.0: return false
	return absf(from.position.x - to.position.x) < 400.0 * (from.power() / 1800.0 + 0.42 + sqrt(2.0 * (top - up) / 1800.0)) - 20.0

func eye() -> Dictionary:
	var a := answer()
	if a.is_empty(): return {}
	return {"title": title, "goal": goal, "pieces": caps.map(func(c: GlowCap) -> Array: return [c.global_position, "CAP" if not c.gold else "HIGH CAP"]),
		"steps": a.map(func(i: int) -> Array: return [caps[i].global_position + Vector2(0, -20), "BOUNCE HERE"]), "done": path.size(), "of": path.size() + a.size()}
