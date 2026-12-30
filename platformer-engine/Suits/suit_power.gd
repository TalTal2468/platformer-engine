extends Node2D
## The worn suit at work: sits on the cadet (Player adds it), dresses them, and does what C does. Draws in the world.
const HOOK_REACH := 330.0
const HOOK_PULL := 760.0
## Iron rings (HookRing): from how far, and how fast one leaves them, across and up.
const RING_REACH := 400.0
const FLING := Vector2(480, 620)
const GLIDE_TIME := 1.2
const GLIDE_FALL := 150.0
const ECHO_TIME := 12.0
const ECHO_FAR := 900.0
const CELL_WAIT := 60.0
const TOW_REACH := 280.0
var player: Player
var look := Node2D.new()             # the suit's parts on the cadet: behind and in front of the pictures
var back := Node2D.new()
var spent := false                   # used in the air: back on the ground
var wait := 0.0                      # seconds until C does something again
var cell := 0.0                      # ... the spare cell
var bursting := 0.0
var way := Vector2.ZERO
var pulling := 0.0
var hooked := Vector2.ZERO           # where the hook sits
var aim := Vector2.INF               # where it would
var ring: HookRing = null            # the one C would catch
var catching: HookRing = null        # on the way to it
var hung: HookRing = null            # hanging on it
var last_ring: HookRing = null
var flying := 0.0
var ring_wait := 0.0
var air := GLIDE_TIME
var gliding := false
var towing: Pushable = null
var tow := 0.0
var ghost := Vector2.INF             # the echo
var ghost_left := 0.0
var clock := 0.0
var swap_wait := 0.0
var held := {}
var spread := 0.0                    # how far a skin's wings are open
var flash := 0.0                     # wide open for a moment, whatever the cadet does

func _ready() -> void:
	player = get_parent() as Player
	name = "SuitPower"
	top_level = true
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n: Node2D in [back, look]:
		n.name = "SuitBack" if n == back else "SuitParts"
		player.anim.add_child(n)
		n.draw.connect(draw_parts.bind(n))
	back.show_behind_parent = true
	Suits.changed.connect(dress)
	dress()

var had := ""                        # the skin before this one
func dress() -> void:
	var now := Suits.shown(Suits.worn)
	if now == "starbound" and had != "" and had != now: SkinArt.boot = 0.0
	had = now
	SuitArt.dress(player.anim, Suits.shown(Suits.worn), Suits.look)
	let_go()
	ghost = Vector2.INF
	gliding = false
	look.queue_redraw()
	back.queue_redraw()

func draw_parts(n: Node2D) -> void:
	var anim: AnimatedSprite2D = player.anim
	var t := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	var top := SuitArt.top_of(t)
	var o := Vector2(-24, -24 + top)
	if n == look: StyleArt.visor(n, t, top, Suits.look, Vector2(-24, -24), clock, Color.WHITE, Suits.shown(Suits.worn))
	SuitArt.parts(n, Suits.shown(Suits.worn), colours(), o, clock, spread, n == back, Color.WHITE, Suits.look.hat == "")
	if n == look: StyleArt.hat(n, Suits.look.hat, o, clock)

func colours() -> Array: return SuitArt.palette(Suits.shown(Suits.worn), Suits.look.paint)

## A skin's wings: along the back while the cadet stands, half open at a run, wide in the air. A suit's own only open to glide.
func unfold(delta: float) -> void:
	flash -= delta
	if SkinArt.boot < 1.0:                                   # it starts up like a machine
		SkinArt.boot = minf(SkinArt.boot + delta / 1.7, 1.0)
		if SkinArt.boot > 0.25: flash = maxf(flash, 0.1)
	SkinArt.flare = 1.0 if player.is_dashing or bursting > 0.0 else maxf(SkinArt.flare - delta * 2.5, 0.0)
	if not SkinArt.has(Suits.shown(Suits.worn)):
		spread = 1.0 if gliding else 0.0
		return
	var to := 0.06 + 0.05 * sin(clock * 1.6)
	if flash > 0.0 or gliding or bursting > 0.0: to = 1.0
	elif player.in_water: to = 0.45 + 0.25 * sin(clock * 3.0)
	elif not player.is_on_floor(): to = 0.85
	elif absf(player.velocity.x) > 30.0: to = 0.36 + 0.07 * sin(clock * 9.0)
	spread = move_toward(spread, to, delta * (5.0 if to > spread else 2.6))

func let_go() -> void:
	bursting = 0.0
	pulling = 0.0
	catching = null
	hung = null
	tow = 0.0
	towing = null

## Not in the tutorial or on the ship (no dashing there either), nor in films and at puzzles.
func can_use() -> bool: return player.can_dash and player.can_move and not player.is_dead and not player.has_flashed_red and not Letterbox.busy(self)

## Pressed this moment (plain letters; with CTRL they are the playtesting keys).
func pressed(k: Key) -> bool:
	var down := Input.is_physical_key_pressed(k) and not Input.is_key_pressed(KEY_CTRL)
	var was: bool = held.get(k, true)
	held[k] = down
	return down and not was

func ready_now() -> bool:
	match Suits.power():
		"": return false
		"cell": return cell <= 0.0
		"glide": return air > 0.0
		"echo": return ghost != Vector2.INF or wait <= 0.0
		_: return wait <= 0.0 and not spent

func _physics_process(delta: float) -> void:
	clock += delta
	wait -= delta
	cell -= delta
	swap_wait -= delta
	ghost_left -= delta
	ring_wait -= delta
	ring = null
	if ghost != Vector2.INF and (ghost_left <= 0.0 or ghost.distance_to(player.global_position) > ECHO_FAR or player.is_dead): ghost = Vector2.INF
	var c := pressed(KEY_C)
	var z := pressed(KEY_Z)
	unfold(delta)
	look.queue_redraw()
	back.queue_redraw()
	queue_redraw()
	if not can_use():
		let_go()
		gliding = false
		aim = Vector2.INF
		return
	if player.is_on_floor() or player.in_water:
		if player.is_on_floor(): wait = minf(wait, 0.25)
		spent = false
		air = GLIDE_TIME
	if z: change()
	var power := Suits.power()
	if power == "hook" and catching == null and hung == null and wait <= 0.0: ring = find_ring()
	aim = ring.global_position if ring else (find_hold() if power == "hook" and pulling <= 0.0 and catching == null and hung == null and ready_now() else Vector2.INF)
	if ring: ring.aimed = 1.0
	if c and power != "":
		if ring: catch_ring()
		elif ready_now(): use(power)
		elif power == "cell": Field.notice.emit("SPARE CELL   /   BACK IN %d SECONDS" % ceili(cell))
	carry(delta)
	glide(delta, power)

func change() -> void:
	if swap_wait > 0.0: return
	if Suits.packed == "":
		if Quests.rank() > 0: Field.notice.emit("NO SECOND SUIT WITH YOU   /   PACK ONE AT A WARDROBE")
		return
	if not (player.is_on_floor() or player.in_water): return
	swap_wait = 0.8
	Suits.change()
	Sfx.play(player, preload("res://Assets/Sounds/drone_low.wav"), -14.0)
	puff(colours()[0], 22)
	Field.notice.emit(Suits.name_of(Suits.worn) + "   /   " + ("C  " + Suits.POWER_NAMES[Suits.power()] if Suits.power() != "" else "NO POWER OF ITS OWN"))

func puff(col: Color, n: int) -> void:
	Puff.burst(player.get_parent(), player.global_position + Vector2(0, -25 * player.scale.y), Vector2(14, 20), n, col, 0.45, Vector2(50, 160), 180.0, 0.0, Vector2(2, 5), 0.85)

func facing() -> float: return -1.0 if player.player_visuals.scale.x * player.gravity_direction < 0.0 else 1.0
## Where the held keys point (zero: none).
func pointing() -> Vector2:
	var up := Input.is_action_pressed("jump") or Input.is_action_pressed("ui_up")
	var down := Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)
	return Vector2(signf(Input.get_axis("left", "right")), (float(down) - float(up)) * player.gravity_direction)

func use(power: String) -> void:
	match power:
		"burst", "burst+glide":
			way = pointing()
			if way == Vector2.ZERO: way = Vector2(facing(), 0)
			way = way.normalized()
			bursting = 0.17
			spent = true
			wait = 3.0 if player.in_water else 0.5
			player.is_dashing = false
			Sfx.play(player, preload("res://Assets/Sounds/drone_low.wav"), -12.0)
			puff(colours()[2], 18)
		"hook":
			if aim == Vector2.INF: return
			hooked = aim
			pulling = 1.0
			spent = true
			wait = 3.0 if player.in_water else 0.4
			Sfx.play(player, preload("res://Assets/Sounds/dock_clamp.wav"), -16.0)
			Puff.burst(player.get_parent(), hooked, Vector2(3, 3), 10, Color("ffe9b0"), 0.3, Vector2(60, 170), 180.0, 300.0, Vector2(2, 4), 1.0)
		"cell":
			if Field.suit_refill(0.5): Field.notice.emit("SPARE CELL   /   YOUR SUIT IS FILLED UP")
			elif Field.power < Field.max_power():
				Field.power = minf(Field.power + 50.0, Field.max_power())
				Field.notice.emit("SPARE CELL   /   YOUR DRONE IS CHARGED")
			else:
				Field.notice.emit("NOTHING TO FILL UP HERE")
				return
			cell = CELL_WAIT
			Sfx.play(player, preload("res://Assets/Sounds/drone_shield.wav"), -14.0)
			puff(Color("62e8f0"), 20)
		"tow":
			towing = nearest_crate()
			if towing == null:
				Field.notice.emit("NO CRATE NEAR ENOUGH")
				return
			tow = 1.4
			wait = 0.4
			Sfx.play(player, preload("res://Assets/Sounds/dock_clamp.wav"), -16.0)
		"echo":
			if ghost == Vector2.INF:
				ghost = player.global_position
				ghost_left = ECHO_TIME
				Sfx.play(player, ShipSfx.blip(520.0), -16.0)
				return
			var from := player.global_transform
			from.origin = ghost
			if player.test_move(from, Vector2.ZERO):                     # (something has moved in there since)
				Field.notice.emit("SOMETHING IS IN THE WAY OF YOUR ECHO")
				return
			puff(colours()[2], 24)
			player.global_position = ghost
			player.velocity = Vector2.ZERO
			puff(colours()[2], 24)
			ghost = Vector2.INF
			wait = 4.0
			flash = 0.9
			Sfx.play(player, ShipSfx.blip(780.0), -14.0)

## The powers that take a moment. (The cadet has moved already this frame: what is set here is how they go on.)
func carry(delta: float) -> void:
	if bursting > 0.0:
		bursting -= delta
		player.velocity = way * (760.0 if not player.in_water else 520.0)
		if bursting <= 0.0: player.velocity *= 0.55
	on_ring(delta)
	if pulling > 0.0:
		pulling -= delta
		var to := hooked - (player.global_position - Vector2(0, 25 * player.scale.y * player.gravity_direction))
		var stuck := pulling < 0.85 and player.get_real_velocity().length() < 60.0
		if to.length() < 44.0 or stuck or pulling <= 0.0 or not Input.is_physical_key_pressed(KEY_C) and pulling < 0.8:
			pulling = 0.0
			player.velocity = Vector2(player.velocity.x * 0.6, -430.0 * player.gravity_direction if to.length() < 60.0 or stuck else player.velocity.y * 0.6)
			player.jumps = maxi(player.jumps, 1)
		else: player.velocity = to.normalized() * (HOOK_PULL if not player.in_water else HOOK_PULL * 0.6)
	if tow > 0.0:
		tow -= delta
		if not is_instance_valid(towing):
			tow = 0.0
			return
		var gap := player.global_position.x - towing.global_position.x
		if absf(gap) < 34.0 + 32.0 * absf(towing.scale.x) or towing.global_position.distance_to(player.global_position) > TOW_REACH + 60.0: tow = 0.0
		else: towing.push(signf(gap) * 240.0, delta)

func glide(delta: float, power: String) -> void:
	var g := player.gravity_direction
	gliding = power.ends_with("glide") and Input.is_physical_key_pressed(KEY_C) and air > 0.0 and bursting <= 0.0 and not player.is_on_floor() and not player.in_water \
		and not player.pushing_against_wall and player.velocity.y * g > 0.0
	if not gliding: return
	air -= delta
	player.velocity.y = minf(player.velocity.y * g, GLIDE_FALL) * g

## Something to hold on to, the way the keys point: up ahead, or straight up.
func find_hold() -> Vector2:
	var p := pointing()
	var g := player.gravity_direction
	var to := Vector2(facing(), -g)
	if p.y * g < 0.0 and p.x == 0.0: to = Vector2(0, -g)
	elif p.x != 0.0: to = Vector2(p.x, -g)
	var from := player.global_position - Vector2(0, 25 * player.scale.y * g)
	var space := get_world_2d().direct_space_state
	for turn: float in [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6]:
		var q := PhysicsRayQueryParameters2D.create(from, from + to.normalized().rotated(turn) * HOOK_REACH, player.collision_mask, [player.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider is Pushable or hit.position.distance_to(from) < 70.0: continue
		return hit.position
	return Vector2.INF

# ---------------------------------------------------------------- iron rings
func chest_at() -> Vector2: return player.global_position - Vector2(0, 25 * player.scale.y * player.gravity_direction)

## The ring the keys point at: up ahead when none is held.
func find_ring() -> HookRing:
	var p := pointing()
	var g := player.gravity_direction
	var to := Vector2(facing(), -g)
	if p.x != 0.0: to = Vector2(p.x, p.y if p.y != 0.0 else -0.55 * g)
	elif p.y != 0.0: to = Vector2(0, p.y)
	var from := chest_at()
	var best: HookRing = null
	var least := INF
	for r: HookRing in get_tree().get_nodes_in_group("hook_rings"):
		if not r.open() or r == last_ring and ring_wait > 0.0: continue
		var d := r.global_position - from
		if d.length() > RING_REACH or d.length() < 36.0: continue
		var off := absf(d.angle_to(to))
		if off > 1.0: continue
		var cost := off + d.length() / 900.0
		if cost >= least: continue
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, r.global_position, player.collision_mask, [player.get_rid()]))
		if hit and hit.position.distance_to(r.global_position) > 26.0: continue
		least = cost
		best = r
	return best

func catch_ring() -> void:
	catching = ring
	pulling = 0.0
	flying = 0.0
	player.is_dashing = false
	Sfx.play(player, preload("res://Assets/Sounds/dock_clamp.wav"), -18.0)

func on_ring(delta: float) -> void:
	var held_c := Input.is_physical_key_pressed(KEY_C)
	if catching:
		flying += delta
		var to := catching.global_position - chest_at() if is_instance_valid(catching) else Vector2.ZERO
		if not is_instance_valid(catching) or not catching.open() or flying > 1.1 or flying > 0.16 and player.get_real_velocity().length() < 60.0:
			catching = null                                           # it came off, or something is in the way
			player.velocity *= 0.4
			wait = 0.15
		elif to.length() < 36.0:
			hung = catching
			catching = null
			spent = false
			hung.on_catch()
			if not held_c or not hung.open(): fling()
		else: player.velocity = to.normalized() * HOOK_PULL + catching.speed
	if hung == null: return
	if not is_instance_valid(hung) or not held_c or not hung.bear(delta):
		fling()
		return
	if hung.has_method("swing"):                                     # a spool: its line lets one down
		hung.swing(player, chest_at(), delta)
		player.jumps = maxi(player.jumps, 1)
		return
	var way_to := hung.global_position + Vector2(0, 32 * player.gravity_direction) - chest_at()
	player.velocity = (way_to * 14.0).limit_length(700.0) + hung.speed - Vector2(0, player.gravity * delta * player.gravity_direction)
	player.jumps = maxi(player.jumps, 1)

## Off the ring, the way the keys point (none: straight down). One jump is left for the way.
func fling() -> void:
	var p := pointing()
	var g := player.gravity_direction
	var v := Vector2(p.x * FLING.x, 0)
	if p.y * g < 0.0: v.y = -FLING.y * (1.0 if p.x != 0.0 else 1.2) * g
	elif p.y == 0.0 and p.x != 0.0: v.y = -FLING.y * 0.8 * g
	elif p.y != 0.0: v.y = 160.0 * g
	if is_instance_valid(hung):
		if hung.has_method("swing"): v = hung.thrown(p)
		if hung.torn or hung.tired: v *= 0.35
		v += hung.speed
		hung.let_go()
	last_ring = hung
	ring_wait = 0.4
	hung = null
	wait = 0.06
	spent = false
	player.velocity = v
	player.jumps = maxi(player.jumps, 1)
	Sfx.play_part(player, "wind", -26.0, 1.2, 0.35, 1.8)

func nearest_crate() -> Pushable:
	var best: Pushable = null
	var q := PhysicsShapeQueryParameters2D.new()
	var ring := CircleShape2D.new()
	ring.radius = TOW_REACH
	q.shape = ring
	q.transform = Transform2D(0.0, player.global_position + Vector2(0, -25))
	q.collision_mask = 0xFFFFFFFF
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 64):
		var b := hit.collider as Pushable
		if b and (best == null or b.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)): best = b
	return best

func _draw() -> void:
	var trim: Color = colours()[2]
	var chest := player.global_position - Vector2(0, 28 * player.scale.y * player.gravity_direction)
	if aim != Vector2.INF:                                           # four corners round the spot the hook would hold
		var s := 8.0 + 2.0 * roundf(0.5 + 0.5 * sin(clock * 5.0))
		for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]:
			var q := (aim + Vector2(sx, sy) * s).snapped(Vector2(2, 2))
			draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(trim, 0.9))
			draw_rect(Rect2(q - Vector2(1.0 + maxf(sx, 0.0) * 4.0, 1), Vector2(6, 2)), Color(trim, 0.9))
			draw_rect(Rect2(q - Vector2(1, 1.0 + maxf(sy, 0.0) * 4.0), Vector2(2, 6)), Color(trim, 0.9))
	if pulling > 0.0:
		line(chest, hooked, Color("2a2c3c"), 4.0)
		line(chest, hooked, Color("dfe6ee"), 2.0)
		var h := hooked.snapped(Vector2(2, 2))
		draw_rect(Rect2(h - Vector2(4, 4), Vector2(8, 8)), Color("2a2c3c"))
		draw_rect(Rect2(h - Vector2(2, 2), Vector2(4, 4)), Color("dfe6ee"))
	var on := hung if hung else catching
	if is_instance_valid(on):
		line(chest, on.global_position, Color("2a2c3c"), 4.0)
		line(chest, on.global_position, Color("dfe6ee"), 2.0)
	if tow > 0.0 and is_instance_valid(towing):
		for i in 7:
			var at := towing.global_position.lerp(chest, fposmod(i / 7.0 + clock * 1.6, 1.0)).snapped(Vector2(2, 2))
			draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(trim, 0.75))
	if ghost != Vector2.INF:                                         # the echo, thinner as its time runs out, blinking at the end
		if ghost_left > 3.0 or fmod(clock, 0.3) < 0.18:
			var at := ghost.snapped(Vector2(2, 2))
			var skin := SkinArt.has(Suits.shown("echo"))
			SuitArt.paint(self, at + Vector2(0, 2), Suits.shown("echo"), {"eyes": "" if skin else "cyan"}, 0.0, 1.5, false, Color(1.0, 0.85, 0.5, 0.45) if skin else Color(0.4, 1.0, 0.92, 0.45), 0.7)
			for i in 12: if float(i) / 12.0 < ghost_left / ECHO_TIME: draw_rect(Rect2(at + Vector2(-24 + i * 4, 6), Vector2(2, 2)), trim)
	if gliding: for i in 3: draw_rect(Rect2((chest + Vector2(-60 + i * 56, -34 - i % 2 * 6 + fmod(clock * 90.0 + i * 13.0, 26.0) * -1.0)).snapped(Vector2(2, 2)), Vector2(2, 8)), Color(1, 1, 1, 0.35))

func line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var n := maxi(int(a.distance_to(b) / 2.0), 1)
	for i in n: draw_rect(Rect2(a.lerp(b, float(i) / n).snapped(Vector2(2, 2)) - Vector2(w, w) / 2.0, Vector2(w, w)), col)

## Under the drones on the screen: what C does and whether it is ready, and what is packed.
func draw_strip(on: Control, y: float) -> void:
	if Quests.rank() == 0 or not player.can_dash: return
	var font := PixelUI.font()
	var power := Suits.power()
	var col: Color = colours()[0]
	on.draw_rect(Rect2(0, y, 190, 30), PixelUI.BG)
	on.draw_rect(Rect2(0, y, 3, 30), col)
	var up := ready_now()
	if power == "": on.draw_string(font, Vector2(14, y + 22), "FIELD SUIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEXT_DIM)
	else:
		on.draw_string(font, Vector2(14, y + 22), "C", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEAL if up else PixelUI.TEXT_DIM)
		on.draw_string(font, Vector2(34, y + 22), Suits.POWER_NAMES[power], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEXT if up else PixelUI.TEXT_DIM)
		var share := 1.0
		if power == "cell": share = 1.0 - clampf(cell / CELL_WAIT, 0.0, 1.0)
		elif power.ends_with("glide"): share = air / GLIDE_TIME
		elif power == "echo" and ghost != Vector2.INF: share = ghost_left / ECHO_TIME
		if share < 1.0: on.draw_rect(Rect2(14, y + 25, roundf(120.0 * share), 2), PixelUI.TEAL)
	if Suits.packed != "":
		SuitArt.paint(on, Vector2(152, y + 28), Suits.shown(Suits.packed), Suits.look, 0.0, 1.0)
		on.draw_string(font, Vector2(172, y + 22), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEAL)
