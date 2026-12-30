class_name ChainRoom extends GrovePuzzle
## Rings on chains, hanging from an arch of rock. The clips are worn: each takes one pull, and then its chain runs up and stays
## there until the cadet stands on the ground again. Three of them carry a marker. All three in one go, and the grate opens.
@export var way := PackedInt32Array()           ## an order that works, for Ojos
var rings: Array = []
var got := {}
var stood := 0.0
var lifted := 0.0

func set_up() -> void:
	rings = parts(HookRing)
	for r: HookRing in rings:
		r.loose = true
		r.caught.connect(func() -> void: touch(r))

func markers() -> Array: return rings.filter(func(r: HookRing) -> bool: return r.tag)

func touch(r: HookRing) -> void:
	if not r.tag or got.has(r) or solved: return
	got[r] = true
	Sfx.play(self, ShipSfx.blip(520.0 + 160.0 * got.size()), -14.0)
	if got.size() == markers().size(): finish()

func work(delta: float) -> void:
	widen(inside(), 0.5, delta)
	if inside() or lifted > 0.0:                                     # and up, to the highest rings
		lifted = move_toward(lifted, 1.0 if inside() else 0.0, delta)
		player.camera.offset.y = -120.0 * smoothstep(0.0, 1.0, lifted)
	stood = stood + delta if player.is_on_floor() else 0.0
	if stood < 0.12 or not rings.any(func(r: HookRing) -> bool: return r.torn): return
	if not solved and got.size() > 0: failed()
	got.clear()
	for r: HookRing in rings: if r.fall > 0.5 or stood > 0.6: r.mend()

func draw_glow() -> void:
	for r: HookRing in markers():
		var c := GroveKit.GLOW if got.has(r) or solved else HillsKit.AMBER
		for k: float in [26.0, 18.0]: glow.draw_rect(Rect2(r.position - Vector2(k, k), Vector2(k, k) * 2.0), Color(c, 0.07))
	if solved or not inside() or player.is_on_floor(): return
	var at := to_local(player.global_position) + Vector2(-20, -96)       # over the cadet: how many markers so far
	for i in markers().size():
		glow.draw_rect(Rect2(at + Vector2(i * 14, 0), Vector2(10, 10)), HillsKit.INK)
		glow.draw_rect(Rect2(at + Vector2(i * 14 + 2, 2), Vector2(6, 6)), GroveKit.GLOW if i < got.size() else Color(HillsKit.AMBER, 0.35))

func eye() -> Dictionary:
	var next := 0
	for i in way.size(): if (rings[way[i]] as HookRing).torn: next = i + 1
	var r: HookRing = rings[way[mini(next, way.size() - 1)]]
	return {"title": title, "goal": goal, "pieces": rings.map(func(q: HookRing) -> Array: return [q.global_position, "MARKED" if q.tag else "RING"]), "steps": [[r.global_position, "HOOK THIS ONE NEXT"]], "done": next, "of": way.size()}
