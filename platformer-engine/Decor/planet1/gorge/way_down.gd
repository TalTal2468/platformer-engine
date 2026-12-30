class_name WayDown extends GrovePuzzle
## THE WAY DOWN: a shaft with overhangs, too deep to jump and too deep to climb, and the wind blows up it. ASTRA-4 hung winches in it.
## Let the line out, swing in under the overhang, let go. Every shelf one has stood on is where one starts again.
@export var shelves := PackedVector2Array()        ## the middle of each, from the top (from the node); the last is the bottom
@export var half := 130.0
var spools: Array = []
var deepest := 0

func set_up() -> void: spools = parts(SpoolRing)

func shelf() -> int:
	var me := to_local(player.global_position)
	for i in shelves.size(): if absf(me.x - shelves[i].x) < half * 2.0 and absf(me.y - shelves[i].y) < 40.0: return i
	return -1

func work(_delta: float) -> void:
	if player.has_flashed_red and not down:
		down = true
		if not solved: failed()
	elif not player.has_flashed_red: down = false
	if not inside() or not player.is_on_floor() or player.is_dead: return
	var i := shelf()
	if i < 0: return
	if i > 0 and i < shelves.size() - 1: player.get_node("PlayerSpawnPoint").global_position = to_global(shelves[i]) + Vector2(0, -2)
	deepest = maxi(deepest, i)
	if i == shelves.size() - 1: finish()
var down := false

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var next: SpoolRing = null
	for s: SpoolRing in spools: if s.position.y > me.y - 420.0 and (next == null or s.position.y < next.position.y): next = s
	if next == null: next = spools[-1]
	var i := mini(spools.find(next) + 1, shelves.size() - 1)
	return {"title": title, "goal": goal, "pieces": spools.map(func(s: SpoolRing) -> Array: return [s.global_position, "WINCH"]), "steps": [[to_global(shelves[i]) + Vector2(0, -40), "COME DOWN HERE NEXT"]], "done": i - 1, "of": spools.size()}
