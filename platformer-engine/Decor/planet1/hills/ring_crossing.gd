class_name RingCrossing extends GrovePuzzle
## ASTRA-4's old cable over a ravine far too wide to jump. Rings hang from it, some of them close together and some not at all.
## Across once is solved.
@export var posts := PackedVector2Array()      ## where the cable is held (from the node)
@export var feet := PackedFloat32Array()       ## how high each post is
@export var sag := 60.0
@export var far := 5000.0                       ## the other side starts here (from the node)
var rings: Array = []
var over := false

func set_up() -> void:
	rings = parts(HookRing)
	for r: HookRing in rings: r.chain = maxf(r.position.y - HillsKit.cable_y(posts, sag, r.position.x) - 10.0, 10.0)

func work(_delta: float) -> void:
	if solved: return
	var x := to_local(player.global_position).x
	if player.is_on_floor():
		if over and x < posts[0].x + 260.0: failed()
		over = false
		if x > far: finish()
	elif x > posts[0].x + 320.0: over = true
	if over and player.has_flashed_red:
		over = false
		failed()

func _draw() -> void:
	for i in posts.size(): HillsKit.post(self, posts[i], feet[i])
	HillsKit.cable(self, posts, sag)

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var next: HookRing = null
	for r: HookRing in rings: if r.position.y < 0.0 and r.position.x > me.x + 30.0 and (next == null or r.position.x < next.position.x): next = r
	if next == null: next = rings[6]
	return {"title": title, "goal": goal, "pieces": rings.map(func(r: HookRing) -> Array: return [r.global_position, "RING"]), "steps": [[next.global_position, "HOOK THIS ONE NEXT"]], "done": rings.find(next), "of": rings.size()}
