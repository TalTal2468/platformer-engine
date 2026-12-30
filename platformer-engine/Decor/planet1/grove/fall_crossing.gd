class_name FallCrossing extends SeedPuzzle
## Waterfalls (MistFall children) over the way, and bowls that hold them up. Solved once the cadet stands past the last one.

@export var past := 0.0            ## how far along (from the node) that is

func restore() -> void:
	for f: MistFall in parts(MistFall): f.open_for_good = true

func work(delta: float) -> void:
	super(delta)
	if not solved and to_local(player.global_position).x > past and player.is_on_floor() and inside():
		finish()
		restore()

func _draw() -> void:
	for f: MistFall in parts(MistFall): for b in f.bowls:
		var at: Vector2 = (f.get_node(b) as RootBowl).position
		GroveKit.cord(self, at + Vector2(0, -4), f.position + Vector2(0, 0), 26.0, Color8(62, 34, 34), 10.0)
		GroveKit.cord(self, at + Vector2(0, -4), f.position + Vector2(0, 0), 26.0, Color8(126, 62, 62), 4.0)

func draw_glow() -> void:
	for f: MistFall in parts(MistFall):                          # what it takes: as many lights as it needs
		for k in f.need:
			var full := f.bowls.any(func(b: NodePath) -> bool: return (f.get_node(b) as RootBowl).weight() > k) or f.open_for_good
			var at := f.position + Vector2(-f.wide / 2.0 - 40.0, -120.0 - k * 22.0)
			glow.draw_rect(Rect2(at - Vector2(9, 9), Vector2(18, 18)), Color(GroveKit.SAP, 0.3 if full else 0.12))
			glow.draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), Color(0.08, 0.12, 0.14))
			glow.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.9, 0.6) if full else Color(0.3, 0.36, 0.34))
		for b in f.bowls:
			var u := fposmod(clock * 0.5, 1.0)
			GroveKit.cord(glow, (f.get_node(b) as RootBowl).position + Vector2(0, -4), f.position, 26.0, Color(GroveKit.SAP, 0.8 if (f.get_node(b) as RootBowl).weight() >= f.need else 0.3), 4.0, maxf(u - 0.2, 0.0), u)
	weights()

func eye() -> Dictionary:
	return {"title": title, "goal": goal, "pieces": bowls.map(func(b: RootBowl) -> Array: return [b.global_position, "BOWL"]) + parts(MistFall).map(func(f: MistFall) -> Array: return [f.global_position + Vector2(0, -60), "NEEDS %d" % f.need]),
		"steps": [[bowls[0].global_position + Vector2(0, -40), "A BOWL HOLDS ITS FALL FROM EITHER SIDE"]], "done": 0, "of": 1}
