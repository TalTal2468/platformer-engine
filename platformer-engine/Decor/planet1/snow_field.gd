class_name SnowField extends Node2D
## The pad the old builders left on the summit, buried under heavy snow. Dig it out (F, a few shovels a block; hold
## down or S to dig under your feet). Snow left hanging drops into the holes, and until the wind shields are up the storm
## keeps drifting fresh snow back in from the windward end. Under the snow: the shields' lever (right), the console
## (left) whose heaters melt the ice crust over the deck. Clear every block off the deck and the console calls the ship.

signal call_ship

@export var cols := 16
@export var rows := 3
## Top row first: "s" packed snow, "i" ice, "." nothing.
@export var layout: PackedStringArray = []
@export var console_col := 0          # two columns wide
@export var lever_col := 14           # two columns wide
@export var deck := Vector2i(2, 13)   # the columns that must be clear to land
@export var drift_every := 2.6
@export var hits := 3
@export var region: NodePath
@export var prompt_layer: NodePath
@export var glow_layer: NodePath
@export var snow_texture: Texture2D
@export var ice_texture: Texture2D
@export var pad_texture: Texture2D
@export var console_texture: Texture2D
@export var lever_texture: Texture2D
@export var shield_texture: Texture2D
## Top of the stone mast the deck's cables run to (world).
@export var mast := Vector2.ZERO

const CELL := 32.0
const AMBER := Color(1.0, 0.72, 0.3)

var grid: Array[int] = []             # 0 empty, 1 snow, 2 ice
var dents: Array[int] = []            # shovels taken out of each block
var drop: Array[float] = []           # each block's fall still to show (pixels above where it is)
var melt: Array[float] = []           # 1 solid .. 0 melted
var shapes: Array[CollisionShape2D] = []
var player: Player
var prompt: WallSign
var key_was_down := true
var shields_up := false
var shield_rise := 0.0
var heaters := false
var called := false
var drift_timer := 0.0
var settle_timer := 0.0
var clock := 0.0
var told := {}
var glow: Node2D
var panels: Node2D
var rail: Node2D
var fx: Node2D
var clumps: Array[Dictionary] = []   # snow thrown off the deck: p, v, r, t, trail
var swing := 0.0
var swing_face := 1

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	var body := StaticBody2D.new()
	add_child(body)
	for r in rows:
		for c in cols:
			var ch := layout[r][c] if r < layout.size() and c < layout[r].length() else "s"
			grid.append(1 if ch == "s" else (2 if ch == "i" else 0))
			dents.append(0)
			drop.append(0.0)
			melt.append(1.0)
			var s := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(CELL, CELL)
			s.shape = rect
			s.position = Vector2(c + 0.5, r + 0.5) * CELL
			s.disabled = grid[grid.size() - 1] == 0
			body.add_child(s)
			shapes.append(s)
	z_index = 2
	z_as_relative = false
	panels = Node2D.new()
	panels.z_index = 0
	panels.z_as_relative = false
	panels.draw.connect(draw_panels)
	add_child(panels)
	rail = Node2D.new()
	rail.z_index = 4
	rail.z_as_relative = false
	rail.draw.connect(draw_rail)
	add_child(rail)
	fx = Node2D.new()
	fx.z_index = 5
	fx.z_as_relative = false
	fx.draw.connect(draw_fx)
	add_child(fx)
	prompt = MiningState.prompt(self, "F - DIG", prompt_layer, Color(0.8, 0.9, 1.0))
	glow = Node2D.new()
	glow.draw.connect(draw_glow)
	var holder := get_node_or_null(glow_layer)
	if holder: holder.add_child.call_deferred(glow)
	else: add_child(glow)

func idx(c: int, r: int) -> int: return r * cols + c
func cell(c: int, r: int) -> int:
	if c < 0 or c >= cols or r < 0 or r >= rows: return -1
	return grid[idx(c, r)]

func set_cell(c: int, r: int, v: int) -> void:
	var i := idx(c, r)
	grid[i] = v
	dents[i] = 0
	shapes[i].set_deferred("disabled", v == 0)

func player_box() -> Rect2:
	return Rect2(to_local(player.global_position) + Vector2(-24, -50), Vector2(43, 49))

func cell_box(c: int, r: int) -> Rect2:
	return Rect2(Vector2(c, r) * CELL, Vector2(CELL, CELL))

func uncovered(col: int) -> bool:
	return cell(col, rows - 1) == 0 and cell(col + 1, rows - 1) == 0 and cell(col, rows - 2) == 0 and cell(col + 1, rows - 2) == 0

## Standing at it: down in the dug-out space in front of it.
func at_spot(col: int) -> bool:
	var p := to_local(player.global_position)
	return p.x > col * CELL - 16.0 and p.x < (col + 2) * CELL + 16.0 and p.y > (rows - 1) * CELL and p.y < rows * CELL + 8.0

func deck_blocks() -> int:
	var n := 0
	for r in rows:
		for c in range(deck.x, deck.y + 1):
			if grid[idx(c, r)] != 0: n += 1
	return n

## The block a shovel would hit: under the feet (holding down), else the one in front at body height, else underfoot.
func target() -> Vector2i:
	var p := to_local(player.global_position)
	var face := 1 if player.player_visuals == null or player.player_visuals.scale.x >= 0.0 else -1
	var under := Vector2i(floori(p.x / CELL), floori((p.y + 6.0) / CELL))
	var body_row := floori((p.y - 10.0) / CELL)
	var front_col := floori((p.x + face * 30.0) / CELL)
	var tries: Array[Vector2i] = []
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		tries.append(under)
		tries.append(Vector2i(floori((p.x + face * 16.0) / CELL), under.y))
	tries.append(Vector2i(front_col, body_row))
	tries.append(Vector2i(front_col, body_row - 1))
	tries.append(under)
	for t in tries:
		var k := cell(t.x, t.y)
		if k == 1 or k == 2: return t
	return Vector2i(-1, -1)

func _process(delta: float) -> void:
	clock += delta
	# redraw only with the cadet anywhere near the summit (far off, the last frame stays: it costs nothing)
	if player == null or Rect2(global_position, Vector2(cols, rows) * CELL).grow(1400.0).has_point(player.global_position):
		glow.queue_redraw()
		queue_redraw()
		panels.queue_redraw()
		rail.queue_redraw()
		fx.queue_redraw()
	fly(delta)
	swing = maxf(swing - delta, 0.0)
	for i in drop.size(): drop[i] = maxf(drop[i] - delta * 520.0, 0.0)
	if heaters:
		for i in melt.size():
			if grid[i] == 2:
				melt[i] -= delta * 0.4
				if melt[i] <= 0.0:
					@warning_ignore("integer_division")
					set_cell(i % cols, i / cols, 0)
	settle_timer -= delta
	if settle_timer <= 0.0:
		settle_timer = 0.12
		settle()
	if not shields_up and not called:
		drift_timer -= delta
		if drift_timer <= 0.0:
			drift_timer = drift_every
			drift()
	if shields_up: shield_rise = move_toward(shield_rise, 1.0, delta * 0.7)
	if player == null: return
	var down := Input.is_action_pressed("interact")
	var pressed := down and not key_was_down
	key_was_down = down
	var near := absf(to_local(player.global_position).x - cols * CELL / 2.0) < cols * CELL / 2.0 + 60.0 and absf(to_local(player.global_position).y - rows * CELL / 2.0) < 160.0
	var text := ""
	if near and player.can_move and not called:
		if uncovered(console_col) and at_spot(console_col):
			text = "F - " + ("WAKE THE CONSOLE" if not heaters else ("CALL THE SHIP" if deck_blocks() == 0 else "CHECK THE PAD"))
			if pressed: use_console()
		elif uncovered(lever_col) and at_spot(lever_col) and not shields_up:
			text = "F - PULL THE LEVER"
			if pressed: pull_lever()
		else:
			var t := target()
			if t.x >= 0:
				text = "F - DIG" if cell(t.x, t.y) == 1 else "FROZEN CRUST"
				if pressed: dig(t)
	prompt.text = text if text != "" else prompt.text
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if text != "" else 0.0, delta * 6.0)
	prompt.global_position = player.global_position + Vector2(-90, -140)

func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line)

func dig(t: Vector2i) -> void:
	if cell(t.x, t.y) == 2:
		once("ice", "Wind crust, frozen hard as rock. A shovel won't touch it - it needs heat.")
		return
	once("dig", "Heavy, packed snow... this is going to take a while.")
	var i := idx(t.x, t.y)
	dents[i] += 1
	swing = 0.3
	swing_face = 1 if player.player_visuals == null or player.player_visuals.scale.x >= 0.0 else -1
	var top := cell_box(t.x, t.y).get_center() + Vector2(0, -10)
	burst(top, 6 if dents[i] < hits else 16)
	throw(top, 8.0 if dents[i] < hits else 14.0)
	if dents[i] >= hits:
		set_cell(t.x, t.y, 0)
		throw(top + Vector2(-8, 4), 10.0)

func burst(at: Vector2, n: int) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = n
	p.lifetime = 0.8
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(-200, 700)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 4.0
	p.color = Color(0.95, 0.97, 1.0)
	p.z_index = 6
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

## Snow with nothing under it drops (unless the cadet is standing there: it waits).
func settle() -> void:
	var box := player_box() if player else Rect2()
	for r in range(rows - 2, -1, -1):
		for c in cols:
			if grid[idx(c, r)] == 1 and grid[idx(c, r + 1)] == 0 and not box.intersects(cell_box(c, r + 1).grow(-2)):
				var d := drop[idx(c, r)]
				set_cell(c, r, 0)
				set_cell(c, r + 1, 1)
				drop[idx(c, r + 1)] = d + CELL

## The storm blows snow back in, starting at the windward (right) end.
func drift() -> void:
	var box := player_box() if player else Rect2()
	for c in range(cols - 1, -1, -1):
		if grid[idx(c, 0)] == 0:
			if box.intersects(cell_box(c, 0).grow(4)): continue
			var below := 0
			for r in rows:
				if grid[idx(c, r)] == 0: below += 1
			if below == 0: continue
			set_cell(c, 0, 1)
			drop[idx(c, 0)] = 40.0
			burst(cell_box(c, 0).get_center() + Vector2(0, -20), 6)
			gale(cell_box(c, 0).get_center() + Vector2(0, -24))
			once("drift", "The wind's filling it back in as fast as I dig! There has to be a way to block it...")
			return

## Dev only (DevWarp Ctrl+P): wipe every block off the pad, melt the crust and call the ship in one go.
func clear_for_dev() -> void:
	if called: return
	heaters = true
	shields_up = true
	for r in rows:
		for c in cols:
			if grid[idx(c, r)] != 0:
				set_cell(c, r, 0)
	queue_redraw()
	use_console()


func pull_lever() -> void:
	Sfx.play_part(self, "activate", -10.0, 0.0, 0.0, 0.7)
	shields_up = true
	MiningState.say(self, "Shields! Big stone panels, rising out of the rock... the wind's breaking on them.")
	var r := get_node_or_null(region) as PeakRegion
	if r: r.lees.append(Rect2(global_position + Vector2(-160, -260), Vector2(cols * CELL + 320, rows * CELL + 300)))

func use_console() -> void:
	Sfx.play_part(self, "activate", -8.0)
	if not heaters:
		heaters = true
		MiningState.say(self, "It's waking up... heat coming up through the deck! The crust is softening.")
		var r := get_node_or_null(region) as PeakRegion
		if r: r.shelters.append(Rect2(global_position + Vector2(-40, -120), Vector2(cols * CELL + 80, rows * CELL + 130)))
		return
	var left := deck_blocks()
	if left > 0:
		MiningState.pop(self, prompt_layer, player.global_position + Vector2(0, -90), "PAD OBSTRUCTED: %d BLOCKS" % left, Color(1.0, 0.5, 0.4))
		once("blocked", "The ship can't land on this. Every block has to come off the deck.")
		return
	called = true
	prompt.modulate.a = 0.0
	call_ship.emit()

const STONE := Color8(124, 118, 136)
const STONE_DARK := Color8(70, 66, 82)
const SNOW := Color8(232, 238, 248)
const SNOW_DEEP := Color8(196, 208, 230)

func deck_top() -> float: return rows * CELL

func _draw() -> void:
	var y0 := deck_top()
	var w := cols * CELL
	# struts under the deck, braced back into the cliff; cables from the deck up to the mast
	for s in [[Vector2(5 * CELL, y0 + 24), Vector2(14, y0 + 6 * CELL)], [Vector2(11 * CELL, y0 + 24), Vector2(22, y0 + 10 * CELL)], [Vector2(15 * CELL, y0 + 24), Vector2(30, y0 + 13 * CELL)]]:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var n := (b - a).normalized().orthogonal() * 7.0
		Pix.poly(self, PackedVector2Array([a + n, a - n, b - n, b + n]), STONE_DARK)
		Pix.line(self, a + n, b + n, STONE, 2.0)
		for k in range(1, 4): Pix.disc(self, a.lerp(b, k / 4.0), 3.0, AMBER.darkened(0.3))
	var m := to_local(mast) if mast != Vector2.ZERO else Vector2(-4 * CELL, y0)
	draw_rect(Rect2(m + Vector2(-10, -7 * CELL), Vector2(20, 7 * CELL)), STONE_DARK)
	draw_rect(Rect2(m + Vector2(-10, -7 * CELL), Vector2(6, 7 * CELL)), STONE)
	Pix.poly(self, PackedVector2Array([m + Vector2(-14, -7 * CELL), m + Vector2(14, -7 * CELL), m + Vector2(0, -7 * CELL - 22)]), STONE)
	for k in 5: draw_rect(Rect2(m + Vector2(-4, -6.5 * CELL + k * 40.0), Vector2(8, 4)), AMBER)
	for end in [Vector2(9 * CELL, y0 + 2), Vector2(w - 6, y0 + 2)]:
		Pix.line(self, m + Vector2(0, -7 * CELL + 6), end, Color(0.22, 0.22, 0.28), 2.0)
	# the shields' housing at the outer end
	draw_rect(Rect2(Vector2(w + 12, y0 - 10), Vector2(2 * CELL + 14, 50)), STONE_DARK)
	draw_rect(Rect2(Vector2(w + 12, y0 - 10), Vector2(2 * CELL + 14, 6)), STONE)
	# the deck: its top seen just from above (a landing ring and an H, only showing once it's dug out), its face
	# striped like a helipad's edge, lamps along it
	draw_rect(Rect2(Vector2(-6, y0 - 8), Vector2(w + 18, 8)), Color8(150, 146, 164))
	var mid := Vector2(w / 2.0, y0 - 4)
	var ring := PackedVector2Array()
	for k in 33: ring.append(mid + Vector2(cos(k * TAU / 32.0) * 150.0, sin(k * TAU / 32.0) * 3.2))
	Pix.path(self, ring, AMBER.darkened(0.15), 2.0)
	Pix.line(self, mid + Vector2(-26, -3), mid + Vector2(-26, 3), AMBER, 3.0)
	Pix.line(self, mid + Vector2(26, -3), mid + Vector2(26, 3), AMBER, 3.0)
	Pix.line(self, mid + Vector2(-26, 0), mid + Vector2(26, 0), AMBER, 2.0)
	if pad_texture: draw_texture_rect(pad_texture, Rect2(Vector2(-6, y0), Vector2(w + 18, pad_texture.get_height() * 2.0)), false)
	var x := -6.0
	var k2 := 0
	while x < w + 12:
		Pix.poly(self, PackedVector2Array([Vector2(x, y0 + 26), Vector2(x + 12, y0 + 26), Vector2(x + 20, y0 + 32), Vector2(x + 8, y0 + 32)]), AMBER.darkened(0.2) if k2 % 2 == 0 else STONE_DARK)
		x += 12.0
		k2 += 1
	draw_rect(Rect2(Vector2(-6, y0 + 32), Vector2(w + 18, 3)), STONE_DARK)
	# the console and the lever, where they stand on the deck
	if console_texture: draw_texture_rect(console_texture, Rect2(Vector2(console_col * CELL + CELL - 16.0, y0 - 52.0), Vector2(32, 52)), false)
	if lever_texture:
		var base := Vector2(lever_col * CELL + CELL, y0)
		draw_texture_rect(lever_texture, Rect2(base + Vector2(-14, -36), Vector2(28, 36)), false)
		var a2 := -0.5 if not shields_up else 0.6
		Pix.line(self, base + Vector2(0, -28), base + Vector2(0, -28) + Vector2(0, -26).rotated(a2), Color(0.3, 0.28, 0.36), 4.0)
		Pix.disc(self, base + Vector2(0, -28) + Vector2(0, -26).rotated(a2), 4.0, AMBER)
	# the snow: one heavy mass, packed hard at the bottom, soft heaped tops, rounded where it's been dug
	for r in rows:
		for c in cols:
			var i := idx(c, r)
			if grid[i] == 0: continue
			var box := cell_box(c, r)
			box.position.y -= drop[i]
			if grid[i] == 2:
				draw_texture_rect(ice_texture, box, true, Color(1, 1, 1, clampf(melt[i] * 1.6, 0.0, 1.0)), false)
				continue
			var shade := 1.0 - 0.07 * r
			draw_texture_rect(snow_texture, box, true, Color(shade, shade, shade + 0.03))
	for r in rows:
		for c in cols:
			var i := idx(c, r)
			if grid[i] != 1: continue
			var box := cell_box(c, r)
			box.position.y -= drop[i]
			var open_up := r == 0 or grid[idx(c, r - 1)] == 0
			if open_up:
				Pix.disc(self, box.position + Vector2(9, 3), 10.0, SNOW)
				Pix.disc(self, box.position + Vector2(23, 2), 11.0, SNOW)
				Pix.arc(self, box.position + Vector2(16, 6), 12.0, PI * 1.15, PI * 1.85, 6, Color.WHITE, 2.0)
			for side in [-1, 1]:
				var cc: int = c + side
				if cc < 0 or cc >= cols or grid[idx(cc, r)] == 0:
					Pix.disc(self, box.position + Vector2(16 + side * 14, 16), 9.0, SNOW_DEEP)
			if dents[i] > 0:
				Pix.disc(self, box.position + Vector2(16, 6), 5.0 + dents[i] * 3.5, Color(0.6, 0.68, 0.84))
				Pix.disc(self, box.position + Vector2(16, 4), 3.0 + dents[i] * 3.0, Color(0.72, 0.8, 0.94))

## The deck's inlaid lines lit amber once the heaters run, and landing lights when the ship's called.
func draw_glow() -> void:
	glow.global_position = global_position
	if heaters:
		for c in range(deck.x, deck.y + 1):
			var on := not called or fmod(clock * 3.0 - c * 0.2, 1.0) < 0.5
			glow.draw_rect(Rect2(Vector2(c * CELL + 12.0, rows * CELL + 12.0), Vector2(8, 5)), Color(AMBER, 0.9 if on else 0.3))
			Pix.disc(glow, Vector2(c * CELL + 16.0, rows * CELL + 14.0), 14.0, Color(AMBER, 0.12))
		Pix.path(glow, ring_points(), Color(AMBER, 0.55 if not called else (0.9 if fmod(clock, 0.8) < 0.4 else 0.3)), 2.0)
		var scr := Vector2(console_col * CELL + CELL, rows * CELL - 46.0)
		glow.draw_rect(Rect2(scr - Vector2(8, 2), Vector2(16, 6)), Color(1.0, 0.8, 0.4, 0.6 + 0.3 * sin(clock * 4.0)))
	if shields_up:
		for k in 3:
			var h := shield_texture.get_height() * 2.0 if shield_texture else 128.0
			var y := deck_top() - 10.0 - h * shield_rise * (0.75 + 0.12 * k)
			if shield_rise > 0.2: glow.draw_rect(Rect2(Vector2(cols * CELL + 28.0 + k * 22.0, y + 22.0), Vector2(12, 4)), Color(AMBER, 0.8 * shield_rise))

## The wind shields, slid up out of their housing at the outer end.
func draw_panels() -> void:
	if shield_texture == null: return
	var y0 := deck_top() - 10.0
	for k in 3:
		var h := shield_texture.get_height() * 2.0 * shield_rise * (0.75 + 0.12 * k)
		if h < 1.0: continue
		var src := Rect2(0, 0, shield_texture.get_width(), h / 2.0)
		panels.draw_texture_rect_region(shield_texture, Rect2(Vector2(cols * CELL + 20.0 + k * 22.0, y0 - h), Vector2(28, h)), src)
	# the railing behind the deck
	var y := deck_top()
	var x := 0.0
	while x <= cols * CELL:
		panels.draw_rect(Rect2(Vector2(x - 2, y - 38), Vector2(4, 38)), STONE_DARK)
		x += 64.0
	Pix.line(panels, Vector2(-4, y - 38), Vector2(cols * CELL + 6, y - 38), STONE, 3.0)
	Pix.line(panels, Vector2(-4, y - 20), Vector2(cols * CELL + 6, y - 20), STONE_DARK, 2.0)

## The railing along the near edge (in front of everything) and the solid end post.
func draw_rail() -> void:
	var y := deck_top() + 6.0
	var x := 64.0
	while x < cols * CELL:
		rail.draw_rect(Rect2(Vector2(x - 2, y - 30), Vector2(4, 30)), Color(STONE_DARK, 0.85))
		x += 128.0
	Pix.line(rail, Vector2(0, y - 30), Vector2(cols * CELL + 10, y - 30), Color(STONE, 0.75), 3.0)
	rail.draw_rect(Rect2(Vector2(cols * CELL, deck_top() - 84), Vector2(12, 90)), STONE_DARK)
	rail.draw_rect(Rect2(Vector2(cols * CELL, deck_top() - 84), Vector2(4, 90)), STONE)
	Pix.disc(rail, Vector2(cols * CELL + 6, deck_top() - 88), 5.0, Color(1.0, 0.3, 0.2) if fmod(clock, 1.2) < 0.6 else Color(0.5, 0.15, 0.1))

func ring_points() -> PackedVector2Array:
	var mid := Vector2(cols * CELL / 2.0, deck_top() - 4)
	var ring := PackedVector2Array()
	if deck_blocks() > 0: return PackedVector2Array([mid, mid])
	for k in 33: ring.append(mid + Vector2(cos(k * TAU / 32.0) * 150.0, sin(k * TAU / 32.0) * 3.2))
	return ring

# ---------------------------------------------------------------- shovelling: snow scooped up and flung off the edge
## A clump of snow flung up and out over the railing: it arcs, falls away past the deck into the drop, trailing
## powder, and comes apart in the wind.
func throw(from: Vector2, r: float) -> void:
	var trail := CPUParticles2D.new()
	trail.local_coords = false
	trail.amount = 28
	trail.lifetime = 1.1
	trail.direction = Vector2(0, -1)
	trail.spread = 180.0
	trail.initial_velocity_min = 8.0
	trail.initial_velocity_max = 40.0
	trail.gravity = Vector2(-180, 30)
	trail.scale_amount_min = 4.0
	trail.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(0.85, 0.9, 1.0, 0.0))
	trail.color_ramp = g
	trail.z_index = 5
	trail.z_as_relative = false
	trail.position = from
	add_child(trail)
	trail.emitting = true
	var v := Vector2(swing_face * randf_range(40.0, 150.0), randf_range(-430.0, -330.0))
	clumps.append({"p": from, "v": v, "r": r, "t": 0.0, "trail": trail, "spin": randf_range(-6.0, 6.0)})

func fly(delta: float) -> void:
	for k in range(clumps.size() - 1, -1, -1):
		var c: Dictionary = clumps[k]
		var v: Vector2 = c.v
		v.y += 950.0 * delta
		v.x -= 160.0 * delta                         # the wind takes it
		c.v = v
		c.p = (c.p as Vector2) + v * delta
		c.t = (c.t as float) + delta
		var trail: CPUParticles2D = c.trail
		trail.position = c.p
		if (c.p as Vector2).y > deck_top() + 30.0:     # past the deck and falling away: breaking up
			c.r = (c.r as float) - delta * 9.0
			trail.amount = 28
		if (c.r as float) <= 2.0 or (c.t as float) > 3.0:
			trail.emitting = false
			get_tree().create_timer(1.3).timeout.connect(trail.queue_free)
			clumps.remove_at(k)

## A gust laying fresh snow back in: powder streaming in from the open end.
func gale(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = at + Vector2(140, -10)
	p.one_shot = true
	p.explosiveness = 0.3
	p.amount = 30
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(40, 20)
	p.direction = Vector2(-1, 0.15)
	p.spread = 10.0
	p.initial_velocity_min = 240.0
	p.initial_velocity_max = 420.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 4.0
	p.color = Color(0.95, 0.97, 1.0, 0.8)
	p.z_index = 5
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)

## The clumps in flight, and the cadet's shovel mid-swing.
func draw_fx() -> void:
	for c in clumps:
		var p: Vector2 = c.p
		var r: float = c.r
		Pix.disc(fx, p, r, Color(0.9, 0.93, 1.0))
		Pix.disc(fx, p + Vector2(-r * 0.3, -r * 0.3), r * 0.55, Color(1, 1, 1))
		Pix.disc(fx, p + Vector2(r * 0.5, r * 0.4), r * 0.35, Color(0.72, 0.78, 0.92))
	if swing > 0.0 and player:
		var u := 1.0 - swing / 0.3
		var hand := to_local(player.global_position) + Vector2(swing_face * 8.0, -22.0)
		var a := lerpf(-2.2, 0.5, u)
		var dir := Vector2(swing_face * cos(a), sin(a))
		var tip := hand + dir * 30.0
		Pix.line(fx, hand, tip, Color(0.55, 0.36, 0.2), 4.0)
		var n := dir.orthogonal()
		Pix.poly(fx, PackedVector2Array([tip - n * 8.0, tip + n * 8.0, tip + dir * 12.0 + n * 6.0, tip + dir * 12.0 - n * 6.0]), Color(0.62, 0.64, 0.7))
		if u < 0.6: Pix.disc(fx, tip + dir * 6.0, 6.0, Color(0.95, 0.97, 1.0))
