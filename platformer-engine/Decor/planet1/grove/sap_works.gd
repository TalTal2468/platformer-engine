class_name SapWorks extends GrovePuzzle
## The tree's sap: pulled at the tap, it runs down the gutters past the forks and sets in the first basin that isn't full. A full
## basin with a way on lets it past. There is only so much of it: once more than `limit` basins are full, the oldest melts.

@export var limit := 2
@export var hangs := false                 ## out in the open: it all hangs from roots

var pieces: Array = []
var tap: SapPart
var forks: Array = []
var basins: Array = []
var filled: Array = []                # oldest first
var run: PackedVector2Array = []
var run_to: SapPart = null
var ran := -1.0                       # how far the sap has come down (px), -1: none running
@export var pace := 760.0

func set_up() -> void:
	pieces = parts(SapPart)
	tap = pieces.filter(func(p: SapPart) -> bool: return p.kind == SapPart.Kind.TAP)[0]
	forks = pieces.filter(func(p: SapPart) -> bool: return p.kind == SapPart.Kind.FORK)
	basins = pieces.filter(func(p: SapPart) -> bool: return p.kind == SapPart.Kind.BASIN)

func restore() -> void:
	for b: SapPart in basins:
		if not b.needed: continue
		b.full = true
		b.level = 1.0
		filled.append(b)

func at(p: SapPart, path: NodePath) -> SapPart: return p.get_node_or_null(path) as SapPart if not path.is_empty() else null

## A gutter: down a slope to over the next piece, then a drop.
func gutter(a: Vector2, z: Vector2) -> PackedVector2Array:
	var elbow := Vector2(z.x, minf(a.y + 14.0 + absf(z.x - a.x) * 0.12, z.y))
	return PackedVector2Array([a, elbow, z])

func leaves(p: SapPart, right: bool) -> Vector2: return p.position + Vector2(36 if right else -36, 18) if p.kind == SapPart.Kind.FORK else p.position + (Vector2(0, 6) if p.kind == SapPart.Kind.TAP else Vector2((p.wide / 2.0 + 8.0) * (1.0 if right else -1.0), -6))

func lands(p: SapPart) -> Vector2: return p.position + Vector2(0, -12 if p.kind == SapPart.Kind.FORK else -8)

## Where a pour would end up now, and the way there.
func trace() -> Array:
	var way := PackedVector2Array()
	var p := tap
	for i in 20:
		var right := false
		var next: SapPart = null
		match p.kind:
			SapPart.Kind.TAP: next = at(p, p.left)
			SapPart.Kind.FORK:
				right = p.to_right
				next = at(p, p.right if right else p.left)
			SapPart.Kind.BASIN:
				if not p.full: return [p, way]
				next = at(p, p.over)
		if next == null: return [null, way]
		if p.kind == SapPart.Kind.BASIN: right = next.position.x > p.position.x
		way.append_array(gutter(leaves(p, right), lands(next)))
		p = next
	return [null, way]

func work(delta: float) -> void:
	for b: SapPart in basins: b.set_solid(player, delta)
	if ran >= 0.0:
		ran += pace * delta
		if ran >= long(run):
			ran = -1.0
			if run_to: fill(run_to)
			else: failed()
	if solved or not inside(): return
	var me := to_local(player.global_position + Vector2(0, -25))
	var grip := tap.position + Vector2(0, tap.handle)
	if me.distance_to(grip) < 74.0 and ran < 0.0:
		if ask("POUR SAP", to_global(grip) + Vector2(0, -80)):
			var t := trace()
			run_to = t[0]
			run = t[1]
			ran = 0.0
			Sfx.play_part(self, "stones_falling", -24.0, 0.0, 0.8, 0.6)
			Sfx.play_part(self, "water_splash", -22.0, 0.0, 1.4, 0.5)
		return
	for f: SapPart in forks:
		var g := f.position + Vector2(0, f.handle)
		if me.distance_to(g) < 74.0 and ran < 0.0:
			if ask("TURN THE FORK", to_global(g) + Vector2(0, -80)):
				f.to_right = not f.to_right
				Sfx.play(self, Sfx.knock(), -13.0)
			return

func fill(b: SapPart) -> void:
	b.full = true
	filled.append(b)
	GroveKit.chime(self, -20.0, 0.7)
	if filled.size() > limit: (filled.pop_front() as SapPart).full = false
	if basins.all(func(q: SapPart) -> bool: return q.full or not q.needed): finish()
	elif filled.size() >= limit and basins.filter(func(q: SapPart) -> bool: return q.full and q.needed).size() < limit: failed()

func long(w: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, w.size()): l += w[i].distance_to(w[i - 1])
	return l

func _draw() -> void:
	if hangs: for p: SapPart in [tap] + forks: for s: float in [-16.0, 16.0]: GroveKit.cord(self, p.position + Vector2(s, -1400), p.position + Vector2(s * 0.5, -10), 0.0, Color8(126, 62, 62), 6.0)
	for p: SapPart in pieces:
		for q: Array in [[p.left, false], [p.right, true], [p.over, null]]:
			var to := at(p, q[0])
			if to == null: continue
			var right: bool = q[1] if q[1] != null else to.position.x > p.position.x
			var g := gutter(leaves(p, right), lands(to))
			trough(g[0], g[1])

func trough(a: Vector2, z: Vector2) -> void:
	var n := maxi(int(absf(z.x - a.x) / 8.0), 1)
	for i in n + 1:
		var p := a.lerp(z, float(i) / n).snapped(Vector2(2, 2))
		draw_rect(Rect2(p.x - 6, p.y - 2, 12, 16), Color8(26, 12, 10))
		draw_rect(Rect2(p.x - 4, p.y + 4, 8, 8), Color8(140, 84, 44))
		draw_rect(Rect2(p.x - 4, p.y + 4, 8, 2), Color8(206, 140, 78))

func draw_glow() -> void:
	if ran >= 0.0:                                           # the sap on its way
		var left := ran
		for i in range(1, run.size()):
			var l := run[i].distance_to(run[i - 1])
			var u := clampf(left / maxf(l, 1.0), 0.0, 1.0)
			var n := int(l * u / 5.0)
			for k in n:
				var p := run[i - 1].lerp(run[i], k * 5.0 / l).snapped(Vector2(2, 2))
				var fat := 6.0 + 2.0 * floorf(1.6 + 1.5 * sin(k * 0.7 - clock * 22.0))
				glow.draw_rect(Rect2(p.x - fat / 2.0, p.y - 3, fat, 8), Color(1.0, 0.76, 0.32))
				glow.draw_rect(Rect2(p.x - 2, p.y - 3, 4, 4), Color(1.0, 0.97, 0.75))
			left -= l
			if left <= 0.0: break
	for b: SapPart in basins:                                    # a ring under those that have to be full; a warmth in any that is
		if b.needed:
			var c := GroveKit.SAP if not b.full else GroveKit.PALE
			for k in 5: glow.draw_rect(Rect2(b.position + Vector2(-46 + k * 20, 14), Vector2(12, 6)), Color(c, 0.5 + 0.3 * sin(clock * 2.6 + k * 0.6) + (0.3 if b.full else 0.0)))
		if b.level > 0.0: glow.draw_rect(Rect2(b.position + Vector2(-b.wide / 2.0 - 10, -b.high * b.level - 10), Vector2(b.wide + 20, b.high * b.level + 20)), Color(1.0, 0.7, 0.25, 0.10 + 0.03 * sin(clock * 2.0)))
		if b.full and filled.size() >= limit and filled[0] == b and not solved: GroveKit.text(glow, "MELTS NEXT", b.position + Vector2(0, -b.high - 14), Color(1.0, 0.8, 0.5, 0.9))
	for k in limit:                                            # how much sap there is: a drop for every basin it can fill
		var at0 := tap.position + Vector2((k - (limit - 1) / 2.0) * 20.0, -58)
		var full := k >= filled.size()
		glow.draw_rect(Rect2(at0 - Vector2(6, 6), Vector2(12, 14)), Color(0.12, 0.06, 0.05))
		glow.draw_rect(Rect2(at0 - Vector2(4, 4), Vector2(8, 10)), Color(1.0, 0.8, 0.36) if full else Color(0.36, 0.22, 0.14))

## The fewest pours and turns to the end, from here: [["pour"] or ["turn", fork], ...].
func answer() -> Array:
	var start := [forks.map(func(f: SapPart) -> bool: return f.to_right), filled.duplicate()]
	var q := [[start, []]]
	var seen := {}
	var keep := [forks.map(func(f: SapPart) -> bool: return f.to_right), basins.map(func(b: SapPart) -> bool: return b.full)]
	var out := []
	while not q.is_empty():
		var e: Array = q.pop_front()
		var key := str(e[0][0]) + str(e[0][1].map(func(b: SapPart) -> String: return b.name))
		if seen.has(key): continue
		seen[key] = true
		if basins.all(func(b: SapPart) -> bool: return not b.needed or e[0][1].has(b)):
			out = e[1]
			break
		for i in forks.size(): forks[i].to_right = e[0][0][i]
		for b: SapPart in basins: b.full = e[0][1].has(b)
		var t: SapPart = trace()[0]
		if t:
			var f: Array = e[0][1] + [t]
			if f.size() > limit: f = f.slice(1)
			q.append([[e[0][0], f], e[1] + [["pour"]]])
		for i in forks.size():
			var w: Array = e[0][0].duplicate()
			w[i] = not w[i]
			q.append([[w, e[0][1]], e[1] + [["turn", forks[i]]]])
	for i in forks.size(): forks[i].to_right = keep[0][i]
	for i in basins.size(): basins[i].full = keep[1][i]
	return out

func eye() -> Dictionary:
	var a := answer()
	if a.is_empty(): return {}
	return {"title": title, "goal": goal, "pieces": basins.filter(func(b: SapPart) -> bool: return b.needed).map(func(b: SapPart) -> Array: return [b.global_position + Vector2(0, -20), "HAS TO BE FULL"]) + [[to_global(tap.position + Vector2(0, tap.handle)), "THE TAP"]],
		"steps": a.map(func(s: Array) -> Array: return [to_global(tap.position + Vector2(0, tap.handle)), "POUR"] if s[0] == "pour" else [to_global(s[1].position + Vector2(0, s[1].handle)), "TURN IT"]), "done": 0, "of": a.size()}
