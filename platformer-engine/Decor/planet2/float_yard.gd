class_name FloatYard extends Node2D
@warning_ignore_start("integer_division", "shadowed_global_identifier")
## The floating yard: two docks with water in them (once the pump hall sends it), and a power cell that has to get to
## its socket on the far side. It can't be carried and it can't swim, so the cadet builds with floats: B, then click
## (FloatBuilder, the bridge builder with floats for planks).
## How the water works: floats side by side hold together as one raft. A raft sinks until the water it pushes aside
## weighs what it does: its own floats, the cadet and the cell on it. Stacked, it stands higher; wide, it sinks less.
## The first dock wants a raft two deep (the quay after it is high), the second a wide one, and is crossed on the
## current: its wheels (F) turn that round.

signal powered

const CELL := 48.0
const H := 32.0
const WATER := 3366.0
const BED := 3490.0
## Each dock: where it starts, and how many floats long it is.
const DOCKS := [[21690.0, 5], [22190.0, 17]]
const Q1 := 3320.0                                     # the quays, going down
const Q2 := 3341.0
const Q3 := 3358.0
## Where the quays begin and end, how high they are, and which way one goes to step onto them.
const EDGES := [[21690.0, Q1, -1.0], [21930.0, Q2, 1.0], [22190.0, Q2, -1.0], [23006.0, Q3, 1.0]]
const SOCKET_X := 23130.0
const STOCK := 10
const HEAVY := {"float": 8.0, "cadet": 25.0, "cell": 75.0}         # weights, in px of water a float's length displaces
const CONSOLES := [[21476.0, Q1, "back"], [21964.0, Q2, "floats"], [22140.0, Q2, "current"], [23060.0, Q3, "current"]]
const WORDS := {"back": "F - CALL IT ALL BACK", "floats": "F - CALL THE FLOATS BACK", "current": "F - TURN THE CURRENT"}
const ART := preload("res://Assets/Planet2/float_cell.png")

class Raft extends AnimatableBody2D:
	var dock := 0
	var left := 0.0                # where its left end is
	var rows: Array[int] = []      # how many floats deep, for each length of it
	var draught := 0.0
	var sink := 0.0                # how fast it is going down
	var drift := 0.0
	var firm: AnimatableBody2D     # the same shape, for the cell: solid from the sides too
	func right() -> float: return left + rows.size() * CELL
	func top(c: int, water: float) -> float: return water + draught - rows[c] * H

var rafts: Array[Raft] = []
var stock := STOCK
var water := BED + 6.0
var filling := false
var full := false
var flow := -1.0                   # which way the second dock runs
var turn_in := 0.0
var wheel := 0.0
var done := false
var clock := 0.0
var step := 0.0
var key_was_down := true
var pools: Array[SwimWater] = []
var cell: YardCell
var lab: SeaLab
var builder: FloatBuilder
var prompt: WallSign
var how: WallSign
var glow: Node2D
var veil: Node2D
var skin: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_physics_priority = -12
	lab = LabArt.lab_of(self)
	for c in get_children(): if c is YardCell: cell = c
	if cell:
		cell.marks = PackedFloat32Array([SOCKET_X])
		cell.rail = Vector2(21455.0, SOCKET_X)
	for r: Rect2 in [Rect2(DOCKS[0][0], 0, 240, 0), Rect2(DOCKS[1][0], 0, 816, 0), Rect2(21960, 0, 230, 0)]:       # (the last: a hollow under the middle quay)
		var p := SwimWater.new()
		p.size = Vector2(r.size.x, 0)
		add_child(p)
		p.global_position = Vector2(r.position.x, water)
		pools.append(p)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	skin = Node2D.new()
	skin.z_index = 2
	skin.z_as_relative = false
	skin.draw.connect(draw_rafts)
	add_child(skin)
	glow = Node2D.new()
	glow.material = m
	glow.z_index = 2
	glow.z_as_relative = false
	glow.draw.connect(draw_glow)
	add_child(glow)
	veil = Node2D.new()
	veil.material = m
	veil.z_index = 5
	veil.z_as_relative = false
	veil.draw.connect(draw_veil)
	add_child(veil)
	prompt = MiningState.prompt(self, WORDS["back"], NodePath(""), SeaLab.GLOW)
	prompt.material = m
	how = MiningState.prompt(self, "B - BUILD WITH FLOATS\nCLICK - PUT ONE DOWN\nRIGHT CLICK - TAKE ONE", NodePath(""), PixelUI.GOOD)
	how.material = m
	how.global_position = Vector2(21556, 3176)
	setup.call_deferred()

func setup() -> void:
	builder = FloatBuilder.new()
	builder.yard = self
	builder.block_scene = preload("res://Decor/planet2/float_cell.tscn")
	builder.building_range = 420.0
	var pl := get_tree().get_first_node_in_group("player")
	if pl: builder.player_path = pl.get_path()
	add_child(builder)

func fill() -> void:
	filling = true
	Sfx.play_part(self, "wave", -10.0, 0.0, 6.0, 0.4)

func ready_to_build() -> bool:
	return full and lab != null and lab.at_room == 9 and not done

# ---------------------------------------------------------------- putting them down and taking them up
func raft_at(x: float) -> Raft:
	for r in rafts: if x >= r.left and x < r.right(): return r
	return null

## Where a float put down at `p` would come to lie (its middle), or INF.
func landing(p: Vector2) -> Vector2:
	if p.y < 3000.0 or p.y > BED + 40.0: return Vector2.INF
	var r := raft_at(p.x)
	if r:
		var c := int((p.x - r.left) / CELL)
		if r.rows[c] >= 3 or blocked(r.left + c * CELL, r.top(c, water) - H, r.top(c, water)): return Vector2.INF
		return Vector2(r.left + (c + 0.5) * CELL, r.top(c, water) - H / 2.0)
	for d: Array in DOCKS:
		if p.x < d[0] or p.x >= d[0] + d[1] * CELL: continue
		var x: float = d[0] + floorf((p.x - d[0]) / CELL) * CELL
		for q in rafts:                                   # beside a raft it goes right up against it
			if p.x < q.left and q.left - p.x < CELL and q.left - CELL >= d[0] - 0.5: x = q.left - CELL
			elif p.x >= q.right() and p.x - q.right() < CELL and q.right() + CELL <= d[0] + d[1] * CELL + 0.5: x = q.right()
		for q in rafts: if x < q.right() - 0.5 and x + CELL > q.left + 0.5: return Vector2.INF
		if blocked(x, water - 24.0, water + 8.0): return Vector2.INF
		return Vector2(x + CELL / 2.0, water - H / 2.0 + 8.0)
	return Vector2.INF

## Whether the cadet or the cell is in the way there.
func blocked(x: float, top: float, low: float) -> bool:
	var box := Rect2(x, top, CELL, low - top)
	var pl := lab.ocean.player
	if box.intersects(Rect2(pl.global_position + Vector2(-23, -50), Vector2(46, 48))): return true
	return cell != null and box.intersects(Rect2(cell.global_position - Vector2(25, 25), Vector2(50, 48)))

func place(p: Vector2) -> bool:
	var spot := landing(p)
	if spot == Vector2.INF or stock <= 0: return false
	stock -= 1
	var r := raft_at(spot.x)
	if r:
		r.rows[int((spot.x - r.left) / CELL)] += 1
		r.draught += HEAVY.float / r.rows.size() * 0.3
		r.sink += 26.0
	else:
		r = Raft.new()
		r.dock = 0 if spot.x < DOCKS[1][0] else 1
		r.left = spot.x - CELL / 2.0
		r.rows = [1]
		r.draught = 4.0
		r.sink = 90.0
		rafts.append(r)
		add_child(r)
	shape(r)
	join()
	Sfx.play_part(self, "wave", -18.0, 0.0, 0.6, 1.7)
	Puff.burst(self, Vector2(spot.x, water), Vector2(22, 2), 9, Color(0.75, 0.95, 1.0), 0.5, Vector2(40, 130), 50.0, 420.0, Vector2(2, 4), 0.8)
	return true

## Takes the top float up from under the mouse.
func take(p: Vector2) -> void:
	var r := raft_at(p.x)
	if r == null or p.distance_to(lab.ocean.player.global_position) > builder.building_range: return
	var c := int((p.x - r.left) / CELL)
	if absf(p.y - (r.top(c, water) + 8.0)) > 60.0: return
	stock += 1
	r.rows[c] -= 1
	Sfx.play(self, TritusSfx.sound("tick"), -10.0)
	if r.rows[c] == 0:                                   # it may come apart there
		var tail: Array[int] = []
		tail.assign(r.rows.slice(c + 1))
		var head: Array[int] = []
		head.assign(r.rows.slice(0, c))
		if not tail.is_empty():
			var q := Raft.new()
			q.dock = r.dock
			q.left = r.left + (c + 1) * CELL
			q.rows = tail
			q.draught = r.draught
			q.sink = r.sink
			rafts.append(q)
			add_child(q)
			shape(q)
		if head.is_empty(): drop(r)
		else: r.rows = head
	if rafts.has(r): shape(r)

func drop(r: Raft) -> void:
	rafts.erase(r)
	r.queue_free()

func call_back() -> void:
	for r: Raft in rafts.duplicate():
		for c in r.rows.size(): Puff.burst(self, Vector2(r.left + (c + 0.5) * CELL, water), Vector2(20, 6), 6, SeaLab.GLOW, 0.5, Vector2(20, 80), 180.0, -40.0, Vector2(2, 4), 0.7)
		drop(r)
	stock = STOCK

## Rafts that touch become one.
func join() -> void:
	var again := true
	while again:
		again = false
		for a in rafts:
			for b in rafts:
				if a == b or a.dock != b.dock or absf(a.right() - b.left) > 1.0: continue
				var n := a.rows.size() + b.rows.size()
				a.draught = (a.draught * a.rows.size() + b.draught * b.rows.size()) / n
				a.sink = (a.sink * a.rows.size() + b.sink * b.rows.size()) / n
				a.rows.append_array(b.rows)
				drop(b)
				shape(a)
				again = true
				break
			if again: break

## Gives a raft its solid shape: to the cadet only from above (so it never crushes a swimmer), to the cell from all sides.
func shape(r: Raft) -> void:
	if r.firm == null:
		r.collision_layer = 255
		r.collision_mask = 0
		r.sync_to_physics = false
		r.firm = AnimatableBody2D.new()
		r.firm.collision_layer = 255
		r.firm.collision_mask = 0
		r.firm.sync_to_physics = false
		r.add_child(r.firm)
		if cell: r.add_collision_exception_with(cell)
		r.firm.add_collision_exception_with(lab.ocean.player)
	for body: Node in [r, r.firm]:
		for k in body.get_children(): if k is CollisionShape2D: k.free()
		for c in r.rows.size():
			var s := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(CELL, r.rows[c] * H)
			s.shape = box
			s.position = Vector2((c + 0.5) * CELL, -r.rows[c] * H / 2.0)
			s.one_way_collision = body == r
			body.add_child(s)
	r.global_position = Vector2(r.left, water + r.draught)

# ---------------------------------------------------------------- the water
func on_raft(r: Raft, x: float, foot: float) -> bool:
	if x < r.left - 14.0 or x > r.right() + 14.0: return false
	var c := clampi(int((x - r.left) / CELL), 0, r.rows.size() - 1)
	return absf(foot - r.top(c, water)) < 9.0

## The cadet's small steps: up onto a raft that lies a little higher than the quay, or off it onto the quay.
func help_up(pl: Player) -> void:
	if pl.in_water or pl.velocity.y < 0.0 or pl.is_dead: return
	var foot := pl.global_position.y
	var x := pl.global_position.x
	var to := foot
	for r in rafts: for c in r.rows.size():
		if x + 20.0 > r.left + c * CELL and x - 20.0 < r.left + (c + 1) * CELL and foot - r.top(c, water) < 10.0: to = minf(to, r.top(c, water))
	var way := signf(pl.velocity.x)
	for q: Array in EDGES: if way == q[2] and (q[0] - x) * way > 0.0 and (q[0] - x) * way < 30.0 and foot - float(q[1]) < 20.0: to = minf(to, q[1])
	if foot - to > 0.4: pl.move_and_collide(Vector2(0, to - foot - 0.1))

## How deep a raft with that weight on it lies, once it is still.
static func depth_for(rows: Array[int], load: float) -> float:
	var total := load
	for n in rows: total += n * HEAVY.float
	var d := 0.0
	for n in 3:                                           # fill it layer by layer: fewer lengths reach the higher ones
		var wide := 0
		for h in rows: if h > n: wide += 1
		if wide == 0: return d + 60.0                       # more than it can carry
		if total <= wide * H: return d + total / wide
		total -= wide * H
		d += H
	return d + 60.0

func _physics_process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	if filling:
		water = maxf(water - 26.0 * delta, WATER)
		if water <= WATER:
			filling = false
			full = true
	for p in pools:
		p.global_position.y = water
		p.size.y = maxf(BED - water, 0.0)
		if p.inside: lab.ocean.player.water_top = water
	if cell: cell.surface = water
	if turn_in > 0.0:
		turn_in -= delta
		if turn_in <= 0.0: flow = -flow
	if rafts.is_empty(): return
	var pl := lab.ocean.player
	help_up(pl)
	for r: Raft in rafts.duplicate():
		if not rafts.has(r): continue
		var load := 0.0
		if pl.is_on_floor() and not pl.in_water and on_raft(r, pl.global_position.x, pl.global_position.y): load += HEAVY.cadet
		if cell and not cell.locked and on_raft(r, cell.global_position.x, cell.global_position.y + 25.0): load += HEAVY.cell
		var want := depth_for(r.rows, load) + sin(clock * 1.7 + r.left * 0.01) * 0.6
		r.sink += ((want - r.draught) * 34.0 - r.sink * 6.5) * delta
		r.sink = clampf(r.sink, -120.0, 120.0)
		r.draught += r.sink * delta
		if r.dock == 1:                                     # the current takes it
			r.drift = move_toward(r.drift, flow * 82.0, 60.0 * delta)
			var low: float = DOCKS[1][0]
			var high: float = DOCKS[1][0] + DOCKS[1][1] * CELL
			for q in rafts: if q != r and q.dock == 1:
				if q.left > r.left: high = minf(high, q.left)
				else: low = maxf(low, q.right())
			var x := clampf(r.left + r.drift * delta, low, high - r.rows.size() * CELL)
			if x == low or x == high - r.rows.size() * CELL: r.drift = 0.0
			r.left = x
		r.global_position = Vector2(r.left, water + r.draught)
	join()

func _process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	visible = absf(pl.global_position.x - 22410.0) < 1900.0 and pl.global_position.y > 2900.0
	if not visible: return
	clock += delta
	wheel += flow * delta * (3.0 if turn_in <= 0.0 else -6.0)
	var here := lab.at_room == 9
	var at := ""
	if here and pl.can_move and not pl.is_dead and pl.is_on_floor() and not builder.build_mode: for q: Array in CONSOLES:
		if absf(pl.global_position.x - q[0]) < 40.0 and absf(pl.global_position.y - q[1]) < 8.0:
			at = q[2]
			if prompt.text != WORDS[at]: prompt.text = WORDS[at]
			prompt.global_position = Vector2(q[0] - 96.0, q[1] - 132.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at != "" else 0.0, delta * 8.0)
	how.modulate.a = move_toward(how.modulate.a, 1.0 if here and full and not done and me_near(pl) else 0.0, delta * 4.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at != "":
		Sfx.play(self, TritusSfx.sound("crank"), -10.0)
		if at == "current" and turn_in <= 0.0: turn_in = 1.6
		if at == "back" or at == "floats": call_back()
		if at == "back" and cell: cell.reset_box()
	key_was_down = down
	if cell and not done and absf(cell.global_position.x - SOCKET_X) < 3.0 and absf(cell.global_position.y + 25.0 - Q3) < 4.0: finish()
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()
		veil.queue_redraw()
	skin.queue_redraw()

func me_near(pl: Player) -> bool:
	return pl.global_position.x < 21700.0 and builder.blocks_placed < 3

func finish() -> void:
	done = true
	cell.locked = true
	lab.ocean.player.add_collision_exception_with(cell)            # it is part of the wall now: one walks past it
	cell.add_collision_exception_with(lab.ocean.player)
	cell.lit = true
	builder.set_build_mode(false)
	Sfx.play(self, Sfx.alien(), -8.0)
	MiningState.say(self, "It's in. And something just looked up, out there. I felt the floor move.")
	powered.emit()

# ---------------------------------------------------------------- painted once
func _draw() -> void:
	var tone := 0.72
	for d: Array in DOCKS:                                 # the docks' back walls, tide marks on them
		var rng := RandomNumberGenerator.new()
		rng.seed = int(d[0])
		LabArt.plates(self, Rect2(d[0], 3320, d[1] * CELL, 90), rng, 0.6)
		LabArt.plates(self, Rect2(d[0], 3410, d[1] * CELL, BED - 3410.0), rng, 0.46)
		for k in 4: LabArt.box(self, Rect2(d[0], WATER - 12.0 + k * 8.0, d[1] * CELL, 2), Color(0.1, 0.2, 0.2, 0.6 - k * 0.12))
		LabArt.growth(self, d[0], d[0] + d[1] * CELL, BED, 0.8)
	for q: Array in CONSOLES:
		LabArt.box(self, Rect2(q[0] - 14.0, q[1] - 6.0, 28, 6), SeaLab.EDGE)
		LabArt.box(self, Rect2(q[0] - 6.0, q[1] - 42.0, 12, 36), SeaLab.EDGE)
		LabArt.box(self, Rect2(q[0] - 4.0, q[1] - 42.0, 8, 36), LabArt.shade_of(SeaLab.HULL, tone))
		LabArt.box(self, Rect2(q[0] - 4.0, q[1] - 42.0, 2, 36), LabArt.shade_of(SeaLab.PALE, tone))
	# the socket: a cradle, and a cable up to the door
	LabArt.box(self, Rect2(SOCKET_X - 34.0, Q3 - 66.0, 68, 66), SeaLab.EDGE)
	LabArt.box(self, Rect2(SOCKET_X - 30.0, Q3 - 62.0, 60, 62), LabArt.shade_of(SeaLab.SHADE, 0.5))
	LabArt.box(self, Rect2(SOCKET_X - 30.0, Q3 - 62.0, 60, 2), LabArt.shade_of(SeaLab.PALE, tone))
	LabArt.box(self, Rect2(SOCKET_X - 3.0, 3170, 6, Q3 - 236.0), SeaLab.DARK)
	LabArt.box(self, Rect2(SOCKET_X, 3170, 23390.0 - SOCKET_X, 6), SeaLab.DARK)
	# the rack the floats come from
	LabArt.box(self, Rect2(21560, 3160, 100, 8), SeaLab.EDGE)
	for x: float in [21562.0, 21654.0]: LabArt.box(self, Rect2(x, 2984, 4, 180), SeaLab.DARK)

func draw_rafts() -> void:
	for r in rafts:
		for c in r.rows.size(): for n in r.rows[c]:
			skin.draw_texture_rect(ART, Rect2(r.left + c * CELL, water + r.draught - (n + 1) * H, CELL, H).abs(), false, Color.WHITE if n == r.rows[c] - 1 else Color(0.78, 0.82, 0.86))
	for i in stock: skin.draw_texture_rect(ART, Rect2(21564 + i % 5 * 18, 3142 - i / 5 * 14, 18, 14), false)

func draw_glow() -> void:
	for q: Array in CONSOLES:
		var c := Vector2(q[0], q[1] - 50.0)
		if q[2] == "current":
			for k in 8: glow.draw_rect(Rect2((c + Vector2.from_angle(TAU * k / 8.0 + wheel) * 12.0 - Vector2(2, 2)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.34, 0.62, 0.6))
			var f := flow if turn_in <= 0.0 else -flow
			for k in 3: glow.draw_rect(Rect2(c + Vector2(f * (k * 4.0) - 2.0, -30.0 - (2 - k) * 4.0), Vector2(4, 4 + (2 - k) * 8)), Color(SeaLab.GLOW, 0.5 + 0.4 * sin(clock * 5.0)))
		else: glow.draw_rect(Rect2(c + Vector2(-10, 4), Vector2(20, 4)), Color(0.9, 0.6, 0.28))
	var a := 0.9 if done else 0.35 + 0.2 * sin(clock * 2.4)
	var col := SeaLab.GLOW if done else Color(1.0, 0.68, 0.3)
	for s: float in [-28.0, 24.0]: glow.draw_rect(Rect2(SOCKET_X + s, Q3 - 56.0, 4, 50), Color(col, a))
	glow.draw_texture_rect(SeaLab.HALO, Rect2(SOCKET_X - 70.0, Q3 - 100.0, 140, 140), false, Color(col, 0.3 * a))
	if done: for k in 8: glow.draw_rect(Rect2(SOCKET_X + fposmod(clock * 90.0 + k * 32.0, 256.0), 3172, 8, 2), Color(SeaLab.GLOW, 0.9))

func draw_veil() -> void:
	if water >= BED: return
	for d: Array in DOCKS + [[21960.0, 230.0 / CELL]]:
		var wide: float = d[1] * CELL
		var y := snappedf(water, 2.0)
		var top := y if d[0] != 21960.0 else maxf(y, 3400.0)
		veil.draw_rect(Rect2(d[0], top, wide, BED - top), Color(0.02, 0.16, 0.22, 0.4))
		if d[0] == 21960.0: continue
		var x: float = d[0]
		while x < d[0] + wide:
			var hid := raft_at(x + 4.0) != null
			if not hid: veil.draw_rect(Rect2(x, y + roundf(sin(x * 0.05 + clock * 2.4) * 1.0) * 2.0, minf(8.0, d[0] + wide - x), 2), Color(0.6, 0.88, 0.9, 0.85))
			x += 8.0
		if d[0] == DOCKS[1][0]: for k in 12:                 # which way it runs
			var sx := fposmod(clock * flow * 60.0 + k * 71.0, wide - 24.0)
			veil.draw_rect(Rect2((Vector2(d[0] + sx, y + 14.0 + (k * 37) % 90)).snapped(Vector2(2, 2)), Vector2(14, 2)), Color(0.6, 0.9, 0.95, 0.35))
