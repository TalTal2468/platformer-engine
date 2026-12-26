class_name StormCanyon extends Node2D
## The canyon past the high cliff. Before the storm a stream covers its wooded floor (falling in drowns you). When
## the alien token is thrown into it, the token sinks in a burst of light, lightning strikes, the rain turns into
## a storm that never ends, and the water rises up the canyon. What lay at the bottom comes up with it: logs, whole
## trees, broken pillar tops and old stone pillars with checkpoints on them. Then the canyon fights back:
##   - waves roll down it: swells lift everything that floats; breakers curl over with foam and knock you off
##     whatever you stand on (jump them);
##   - logs sweep down the current (DriftRam) and knock you back;
##   - lightning strikes all the time, with no warning: what it hits goes under, and it throws you if you're close;
##   - logs sink under you, trees tip and settle, stones crumble (FloatingDebris).
## Its children: the FloatingDebris, the pillars (any node in the group "rises_with_water", with rest_y and
## travel meta), and the carved glyphs on the walls (CanyonGlyph).

## The canyon, wall to wall, from the rim down to the bottom (world pixels).
@export var area := Rect2()
## The water surface before (the stream) and after the flood (world y).
@export var low_surface := 0.0
@export var high_surface := 0.0
@export var rise_seconds := 14.0
@export var rain: NodePath
@export var lightning: NodePath
## Starts flooded (for testing).
@export var flooded := false
## Seconds between waves, logs down the current, and lightning strikes in the canyon.
@export var wave_gap := Vector2(1.6, 3.4)
@export var ram_gap := Vector2(2.4, 4.4)
@export var strike_gap := Vector2(0.7, 1.8)
## How many waves are breakers (they knock you off).
@export var breaker_chance := 0.4

signal flood_started
signal flood_done

const WATER := preload("res://Decor/planet1/water.gdshader")
const TOP := Color(0.376, 0.694, 0.71, 0.92)     # the water's surface colour (as water.gdshader's shallow band)
const FOAM := Color(0.86, 0.97, 0.96)
const DEEP_TOP := 22.0                 # where the flat water starts under rough water
const SHEET_TIME := 1.0                # how long the water thrown up a wall takes to rise and fall back
const WALL_FILL := 48.0                # how far the water carries on behind the rock of the walls

var surface_y := 0.0
var rising := false
var raging := false
var player: Player
var water: ColorRect
var water_mat: ShaderMaterial
var wave_layer: Node2D
var back_water: ColorRect               # the same water behind the rock, so it fills the ragged edges of the walls
var back_layer: Node2D                  # and the rough surface behind the rock
var splash: CPUParticles2D
var rng := RandomNumberGenerator.new()
var wave_timer := 1.0
var ram_timer := 3.0
var strike_timer := 1.0
var waves: Array[Dictionary] = []   # {x, h, w, speed, breaker}
var pending: Variant = null          # what the canyon's own next bolt is for: a FloatingDebris, or a Vector2 on the water
var knocked_for := 0.0
var clock := 0.0
var chop := 0.0                      # how rough the water is (0 calm .. 1 storm)
var calmed := false                  # the storm has been turned off
var crash_timer := [0.5, 1.2]         # until the next wave slams into the left and right walls
var sheets: Array[Dictionary] = []   # water thrown up a wall by a crash: {x, away, h, age}

func _ready() -> void:
	rng.randomize()
	player = get_tree().get_first_node_in_group("player") as Player
	surface_y = high_surface if flooded else low_surface
	water = ColorRect.new()
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water_mat = ShaderMaterial.new()
	water_mat.shader = WATER
	water.material = water_mat
	water.z_index = 5                 # over the lower half of what floats, and over the player once under
	water.z_as_relative = false
	add_child(water, false, Node.INTERNAL_MODE_FRONT)
	back_water = ColorRect.new()
	back_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_water.material = water_mat.duplicate()
	back_water.z_index = 0             # behind the terrain (1): only seen through the gaps in the wall's ragged face
	back_water.z_as_relative = false
	add_child(back_water, false, Node.INTERNAL_MODE_FRONT)
	back_layer = Node2D.new()
	back_layer.z_index = 0
	back_layer.z_as_relative = false
	back_layer.draw.connect(draw_back)
	add_child(back_layer, false, Node.INTERNAL_MODE_FRONT)
	wave_layer = Node2D.new()
	wave_layer.z_index = 5
	wave_layer.z_as_relative = false
	wave_layer.draw.connect(draw_waves)
	add_child(wave_layer, false, Node.INTERNAL_MODE_FRONT)
	splash = CPUParticles2D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 28
	splash.lifetime = 0.8
	splash.explosiveness = 1.0
	splash.direction = Vector2.UP
	splash.spread = 30.0
	splash.initial_velocity_min = 110.0
	splash.initial_velocity_max = 280.0
	splash.gravity = Vector2(0, 650)
	splash.scale_amount_min = 2.0
	splash.scale_amount_max = 4.0
	splash.color = FloatingDebris.SPLASH
	splash.z_index = 6
	splash.z_as_relative = false
	add_child(splash, false, Node.INTERNAL_MODE_FRONT)
	var bolt := get_node_or_null(lightning) as Lightning
	if bolt: bolt.struck.connect(_on_struck)
	# the builders' steps up the walls only come out of the rock once the flood has drained away
	for s in get_tree().get_nodes_in_group("canyon_steps"): show_step(s as CollisionObject2D, false)
	make_drips()
	if flooded: start_storm(true)
	place_water()

## The water's surface at x, waves and chop and all.
func surface_at(x: float) -> float:
	var y := surface_y
	if chop > 0.0:
		var c := clock
		y += chop * (sin(x * 0.047 - c * 5.3) * 7.0 + sin(x * 0.113 + c * 7.9) * 4.0 + sin(x * 0.019 - c * 2.3) * 6.0)
	for w in waves:
		var d: float = (x - w.x) / w.w
		if absf(d) < 3.0: y -= w.h * exp(-d * d)
	return y

func place_water() -> void:
	# drained: nothing left at all
	var dry := surface_y > area.end.y + 8.0
	for n: CanvasItem in [water, back_water, back_layer, wave_layer]: n.visible = not dry
	if dry: return
	var top := surface_y + (DEEP_TOP if chop > 0.0 or not waves.is_empty() else -6.0)   # under the troughs: the chop is drawn over it
	water.position = Vector2(area.position.x, top)
	water.size = Vector2(area.size.x, maxf(0.0, area.end.y - top))
	water_mat.set_shader_parameter("size", water.size)
	back_water.position = Vector2(area.position.x - WALL_FILL, surface_y + 4.0)
	back_water.size = Vector2(area.size.x + WALL_FILL * 2.0, maxf(0.0, area.end.y - surface_y - 4.0))

func _physics_process(delta: float) -> void:
	clock += delta
	knocked_for -= delta
	chop = move_toward(chop, 1.0 if raging else 0.0, delta * (0.5 if raging else (2.0 if calmed else 0.25)))
	place_water()
	if player == null: return
	# into the water: a splash, and drowned
	var p := player.global_position
	if p.x > area.position.x and p.x < area.end.x and p.y > surface_at(p.x) + 28.0 and p.y < area.end.y + 200.0:
		splash_at(Vector2(p.x, surface_at(p.x)))
		player.die()
	if not rising and not raging: watch_for_token()
	for g in get_children():
		if g is CanyonGlyph: (g as CanyonGlyph).wake = 1.0 if (rising or raging) else token_nearness()
	for n in get_tree().get_nodes_in_group("rises_with_water"):
		var b := n as Node2D
		var rest: float = b.get_meta("rest_y")
		var travel: float = b.get_meta("travel")
		var k := clampf((low_surface - surface_y) / (low_surface - high_surface), 0.0, 1.0)
		b.global_position.y = roundf(rest + travel * (1.0 - k))
		b.visible = k > 0.0          # all the way down, it is sunk in the valley floor
	if raging: rage(delta)
	wave_layer.queue_redraw()
	back_layer.queue_redraw()

## The token, thrown (not carried) into the canyon, sets it all off.
func watch_for_token() -> void:
	for t in get_tree().get_nodes_in_group("alien_token"):
		var tok := t as AlienToken
		if tok.state == "carried" or tok.state == "gone": continue
		var at := tok.global_position
		if at.x > area.position.x + 8.0 and at.x < area.end.x - 8.0 and at.y > area.position.y + 12.0:
			tok.consume(surface_y)
			start_storm(false)
			return

## How close the player is to the rim carrying the token (0..1), so the wall glyphs can glow as a hint.
func token_nearness() -> float:
	for t in get_tree().get_nodes_in_group("alien_token"):
		var tok := t as AlienToken
		if tok.state == "gone": continue
		var d := minf(absf(tok.global_position.x - area.position.x), absf(tok.global_position.x - area.end.x))
		var k := clampf(1.0 - d / 360.0, 0.0, 1.0)
		return k * (1.0 if tok.state == "carried" else 0.5)
	return 0.0

func start_storm(at_once: bool) -> void:
	var r := get_node_or_null(rain) as Rain
	if r: r.hold(1.35, 0.5 if at_once else 3.0)
	var bolt := get_node_or_null(lightning) as Lightning
	if bolt:
		bolt.gap_seconds = Vector2(1.5, 4.0)
		bolt.min_intensity = 0.3
	if at_once:
		surface_y = high_surface
		raging = true
		if r: r.intensity = 1.35
		return
	rising = true
	flood_started.emit()
	if bolt: bolt.strike_next(Vector2(area.get_center().x, surface_y), null, true)
	rumble(rise_seconds)
	var t := create_tween()
	t.tween_interval(1.5)
	t.tween_property(self, "surface_y", high_surface, rise_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		rising = false
		raging = true
		flood_done.emit())

## Where waves come from: just past the right edge of the view, inside the canyon.
func spawn_x() -> float:
	return minf(area.end.x + 40.0, player.global_position.x + 760.0)

## The flooded canyon at work while the player is in it.
func rage(delta: float) -> void:
	var px := player.global_position.x
	var in_canyon := px > area.position.x - 300.0 and px < area.end.x + 300.0
	# the waves move on regardless, and break on the near wall
	for w in waves:
		w.x -= w.speed * delta
		if not w.get("crashed", false) and w.x < area.position.x + 20.0:
			w.crashed = true
			crash(false, clampf(w.h / 40.0, 0.8, 1.6))
	waves = waves.filter(func(w: Dictionary) -> bool: return w.x > area.position.x - 260.0)
	for s in sheets: s.age += delta
	sheets = sheets.filter(func(s: Dictionary) -> bool: return s.age < SHEET_TIME)
	if not in_canyon: return
	# the chop slams into both walls now and then
	for side in 2:
		crash_timer[side] -= delta
		if crash_timer[side] <= 0.0:
			crash_timer[side] = rng.randf_range(0.9, 2.2)
			crash(side == 1, rng.randf_range(0.6, 1.1))
	wave_timer -= delta
	if wave_timer <= 0.0:
		wave_timer = rng.randf_range(wave_gap.x, wave_gap.y)
		var breaker := rng.randf() < breaker_chance
		waves.append({x = spawn_x() + 200.0, h = rng.randf_range(34.0, 58.0) if breaker else rng.randf_range(16.0, 34.0),
			w = rng.randf_range(70.0, 120.0), speed = rng.randf_range(190.0, 270.0), breaker = breaker})
	ram_timer -= delta
	if ram_timer <= 0.0:
		ram_timer = rng.randf_range(ram_gap.x, ram_gap.y)
		# it surfaces somewhere ahead of the player, in view, and is swept toward them
		var x := minf(px + rng.randf_range(380.0, 640.0), area.end.x - 70.0)
		if x > px + 220.0:
			var ram := DriftRam.new()
			ram.canyon = self
			ram.dir = -1.0
			ram.speed = rng.randf_range(250.0, 340.0)
			ram.end_x = area.position.x + 110.0
			add_child(ram)
			ram.global_position = Vector2(x, surface_y + 40.0)
	strike_timer -= delta
	if strike_timer <= 0.0:
		strike_timer = rng.randf_range(strike_gap.x, strike_gap.y)
		strike_somewhere()
	knock_by_breakers()

## A wave slamming into a canyon wall: a tall burst of water up the rock, falling back as spray and mist.
func crash(right: bool, power: float) -> void:
	var wall_x := area.end.x if right else area.position.x
	var at := Vector2(wall_x + (-6.0 if right else 6.0), surface_at(wall_x + (-20.0 if right else 20.0)))
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not view.grow(200.0).has_point(at): return
	var away := -1.0 if right else 1.0
	# a few big, crisp drops thrown off the top of the plume as it peaks
	var drops := CPUParticles2D.new()
	drops.one_shot = true
	drops.explosiveness = 0.7
	drops.amount = int(18 * power)
	drops.lifetime = 1.0
	drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drops.emission_rect_extents = Vector2(6, 2)
	drops.direction = Vector2(away * 0.45, -1.0).normalized()
	drops.spread = 14.0
	drops.initial_velocity_min = 220.0 * power
	drops.initial_velocity_max = 380.0 * power
	drops.gravity = Vector2(0, 900)
	drops.scale_amount_min = 4.0
	drops.scale_amount_max = 4.0
	drops.color = FOAM
	drops.z_index = 6
	drops.z_as_relative = false
	add_child(drops, false, Node.INTERNAL_MODE_FRONT)
	drops.global_position = at + Vector2(away * 10.0, -100.0 * power)
	get_tree().create_timer(0.22, false).timeout.connect(func() -> void: drops.emitting = true)   # as the plume tops out
	get_tree().create_timer(1.6, false).timeout.connect(drops.queue_free)
	sheets.append({x = wall_x, away = away, h = 120.0 * power, w = 22.0 + 10.0 * power, age = 0.0})
	if power > 1.0: shake(4.0 * power)

func shake(amount: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null: return
	var t := create_tween()
	for i in 5:
		var k := 1.0 - i / 5.0
		t.tween_property(cam, "offset", Vector2(rng.randf_range(-amount, amount), rng.randf_range(-amount, amount)) * k, 0.04)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)

## The storm turned off (the totem on the far side): the rain eases and the lightning stops, and the flood drains
## away at once. The camera goes down into the canyon to watch: the water plunges, faster and faster, everything
## afloat riding it down, and it all slams into the bed of the stream with a thud that shakes the canyon. Spray and
## mist billow up, dust and stones come off the walls.
func calm() -> void:
	if calmed: return
	calmed = true
	raging = false
	rising = false
	waves.clear()
	var r := get_node_or_null(rain) as Rain
	if r: r.release(2.5)
	var bolt := get_node_or_null(lightning) as Lightning
	if bolt:
		bolt.gap_seconds = Vector2(5.0, 14.0)
		bolt.min_intensity = 0.5
	for c in get_children():
		if c is DriftRam: (c as DriftRam).sink_now()
	drain()

const DRAIN_SECONDS := 1.7
var draining := false
var drained := false
var directing := false               # the camera is ours, for the drain
var look := Vector2.ZERO             # where the camera looks then (an offset from the player)
var quake := 0.0                     # how hard it shakes (px)
var drips: Array[CPUParticles2D] = []

func drain() -> void:
	var cam := get_viewport().get_camera_2d()
	if player:
		player.can_move = false
		player.velocity.x = 0.0
	var from := player.global_position if player else area.get_center()
	var target := Vector2(clampf(from.x, area.position.x + 520.0, area.end.x - 520.0), surface_y + 150.0)   # the water near the top of the view
	var bottom := Vector2(target.x, low_surface - 80.0)                                                         # then down with it, to the bed
	look = cam.offset if cam else Vector2.ZERO
	directing = true
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_property(self, "look", target - from, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		draining = true
		Sfx.play(self, Sfx.rush(DRAIN_SECONDS + 0.2), -4.0)
		for d in drips: d.emitting = true)
	t.parallel().tween_property(self, "quake", 3.5, DRAIN_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "surface_y", area.end.y + 96.0, DRAIN_SECONDS)   # all of it: right down past the valley floor.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "look", bottom - from, DRAIN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(thud)
	t.tween_interval(2.8)
	t.tween_property(self, "look", Vector2.ZERO, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		directing = false
		if cam: cam.offset = Vector2.ZERO
		if player: player.can_move = true)

## A step up the canyon wall: hidden in the rock (no collision) or out.
func show_step(s: CollisionObject2D, on: bool) -> void:
	s.visible = on
	for c in s.get_children(true):
		if c is CollisionShape2D: (c as CollisionShape2D).set_deferred("disabled", not on)

## Once the water has gone: the steps slide out of the walls one after another, bottom first, in a puff of dust.
func raise_steps() -> void:
	var steps := get_tree().get_nodes_in_group("canyon_steps")
	steps.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.y > b.global_position.y)
	var t := create_tween()
	t.tween_interval(1.6)
	for s: Node2D in steps:
		t.tween_callback(func() -> void:
			show_step(s as CollisionObject2D, true)
			var out := 1.0 if s.global_position.x < area.get_center().x else -1.0
			var home := s.position
			s.position.x -= out * 60.0
			create_tween().tween_property(s, "position", home, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			burst(s.global_position + Vector2(-out * 50.0, 0), Vector2(8, 18), 14, Color8(150, 128, 106), 1.4, Vector2(30, 110), 50.0, 40.0, Vector2(6, 12), 0.7, Vector2(out, -0.4))
			Sfx.play(self, Sfx.boom(), -26.0))
		t.tween_interval(0.18)

## Everything hits the bottom.
func thud() -> void:
	draining = false
	drained = true
	raise_steps()
	quake = 18.0
	create_tween().tween_property(self, "quake", 0.0, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	Sfx.play(self, Sfx.boom(), 2.0)
	for d in drips: d.emitting = false
	var bed := area.end.y - 4.0
	var left := area.position.x
	var right := area.end.x
	# a wall of spray thrown up all along the stream
	var x := left + 30.0
	while x < right - 20.0:
		burst(Vector2(x, bed), Vector2(50, 4), 22, FOAM, 1.1, Vector2(220, 560), 18.0, 900.0, Vector2(3, 6), 0.9)
		x += 110.0
	# mist and spray-smoke rolling up and spreading out
	burst(Vector2((left + right) / 2.0, bed - 10.0), Vector2((right - left) / 2.0, 16), 260, Color(0.86, 0.94, 0.95), 3.4, Vector2(80, 300), 40.0, -10.0, Vector2(18, 36), 0.8)
	burst(Vector2((left + right) / 2.0, bed - 40.0), Vector2((right - left) / 2.0, 30), 140, Color(0.7, 0.78, 0.8), 4.5, Vector2(30, 160), 70.0, -4.0, Vector2(26, 48), 0.55)
	# dust off the foot of each wall, and off the rims, and stones shaken loose
	for wall: float in [left, right]:
		var out := 1.0 if wall == left else -1.0
		burst(Vector2(wall + out * 20.0, bed - 30.0), Vector2(16, 60), 40, Color8(150, 128, 106), 2.6, Vector2(40, 130), 50.0, -10.0, Vector2(10, 20), 0.7, Vector2(out, -0.6))
		burst(Vector2(wall - out * 30.0, area.position.y + 6.0), Vector2(70, 6), 30, Color8(140, 120, 100), 2.4, Vector2(20, 90), 60.0, 20.0, Vector2(8, 16), 0.6, Vector2(out, -1.0))
		burst(Vector2(wall + out * 8.0, area.position.y + 20.0), Vector2(14, 10), 16, Color8(92, 66, 54), 1.6, Vector2(20, 80), 30.0, 1400.0, Vector2(3, 6), 1.0, Vector2(out, 0.2))
	# everything that rode the water down hits the bed with it
	for c in get_children():
		if c is FloatingDebris and (c as FloatingDebris).afloat:
			var d := c as FloatingDebris
			d.pop()
			burst(Vector2(d.global_position.x, bed - 6.0), Vector2(d.length * 0.4, 4), 18, Color(0.8, 0.88, 0.88), 2.4, Vector2(20, 90), 60.0, -8.0, Vector2(8, 16), 0.5)
	for n in get_tree().get_nodes_in_group("rises_with_water"):
		var p := n as Node2D
		burst(Vector2(p.global_position.x, bed), Vector2(30, 4), 30, FOAM, 1.2, Vector2(260, 620), 14.0, 900.0, Vector2(3, 6), 0.9)

func burst(at: Vector2, extents: Vector2, amount: int, color: Color, life: float, speed: Vector2, spread: float, gravity: float, size: Vector2, alpha: float, dir := Vector2.UP) -> void:
	Puff.burst(self, at, extents, amount, color, life, speed, spread, gravity, size, alpha, dir)

## Water pouring off the wet walls as the level drops.
func make_drips() -> void:
	for wall: float in [area.position.x, area.end.x]:
		var out := 1.0 if wall == area.position.x else -1.0
		var p := CPUParticles2D.new()
		p.emitting = false
		p.amount = 60
		p.lifetime = 0.9
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(4, (low_surface - high_surface) / 2.0)
		p.position = Vector2(wall + out * 4.0, (low_surface + high_surface) / 2.0)
		p.direction = Vector2(out, 0.3)
		p.spread = 20.0
		p.initial_velocity_min = 10.0
		p.initial_velocity_max = 50.0
		p.gravity = Vector2(0, 900)
		p.scale_amount_min = 2.0
		p.scale_amount_max = 3.0
		p.color = Color(FOAM, 0.85)
		p.z_index = 6
		p.z_as_relative = false
		add_child(p, false, Node.INTERNAL_MODE_FRONT)
		drips.append(p)

func _process(_delta: float) -> void:
	if not directing: return
	var cam := get_viewport().get_camera_2d()
	if cam: cam.offset = (look + Vector2(rng.randf_range(-quake, quake), rng.randf_range(-quake, quake) * 0.8)).round()

## A bolt somewhere in view, no warning: mostly on something afloat (rarely the one under the player), else the water.
func strike_somewhere() -> void:
	var bolt := get_node_or_null(lightning) as Lightning
	if bolt == null or pending != null: return
	var px := player.global_position.x
	var ahead := []
	var under: FloatingDebris = null
	for c in get_children():
		var d := c as FloatingDebris
		if d == null or not d.afloat or d.under_for > 0.0: continue
		var dx := d.global_position.x - px
		if absf(dx) < d.length / 2.0 + 20.0: under = d
		elif dx > -300.0 and dx < 560.0: ahead.append(d)
	var roll := rng.randf()
	if under and roll < 0.1: pending = under
	elif not ahead.is_empty() and roll < 0.65: pending = ahead[rng.randi() % ahead.size()]
	else:
		var x := clampf(px + rng.randf_range(-350.0, 560.0), area.position.x + 20.0, area.end.x - 20.0)
		pending = Vector2(x, surface_at(x))
	var at: Vector2 = pending if pending is Vector2 else Vector2((pending as FloatingDebris).global_position.x, (pending as FloatingDebris).top_y())
	bolt.strike_next(at, null, true)

func _on_struck(at: Vector2, _tree: Node2D) -> void:
	if pending == null: return
	if pending is FloatingDebris: (pending as FloatingDebris).struck()
	else: splash_at(at)
	pending = null
	if player.global_position.distance_to(at) < 70.0:          # caught in it: thrown up and away
		if player.expedition: player.expedition.hurt()
		player.velocity = Vector2(signf(player.global_position.x - at.x + 0.1) * 420.0, -520.0)

## A breaker's curl knocks the player back if it reaches their feet.
func knock_by_breakers() -> void:
	if knocked_for > 0.0: return
	var p := player.global_position
	for w in waves:
		if not w.breaker: continue
		var d: float = p.x - w.x
		if d > -w.w * 0.9 and d < w.w * 0.3 and p.y > surface_at(p.x) - 30.0 and p.y < surface_at(p.x) + 30.0:
			knocked_for = 0.7
			player.velocity = Vector2(-480.0, -300.0)
			if player.expedition: player.expedition.hurt()
			splash_at(Vector2(p.x, surface_at(p.x)))
			return

func splash_at(at: Vector2) -> void:
	splash.global_position = at
	splash.restart()

func rumble(seconds: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null: return
	var t := create_tween()
	var steps := int(seconds / 0.06)
	for i in steps:
		var k := 0.35 + 0.65 * sin(PI * float(i) / steps)
		t.tween_property(cam, "offset", Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3)) * k, 0.06)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.06)

## The rough surface across the view: the water up to its choppy top, a light line along it, white caps on the
## crests, and on breakers a curl of foam spilling forward with spray off the crest.
func draw_waves() -> void:
	if chop <= 0.0 and waves.is_empty(): return
	var l := wave_layer
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var x0 := maxf(area.position.x, floorf(view.position.x / 4.0) * 4.0 - 8.0)
	var x1 := minf(area.end.x, view.end.x + 8.0)
	if x1 <= x0: return
	var pts := PackedVector2Array()
	var x := x0
	while x < x1:
		pts.append(Vector2(x, roundf(surface_at(x) / 2.0) * 2.0))
		x += 4.0
	pts.append(Vector2(x1, roundf(surface_at(x1) / 2.0) * 2.0))
	if pts.size() < 2: return
	var poly := pts.duplicate()
	poly.append(Vector2(x1, surface_y + DEEP_TOP + 10.0))       # over the flat water's own top line
	poly.append(Vector2(x0, surface_y + DEEP_TOP + 10.0))
	safe_poly(l, poly, TOP)
	for i in pts.size() - 1:
		var p := pts[i]
		var high := surface_y - p.y                       # how far above the calm level this bit is
		l.draw_rect(Rect2(p + Vector2(0, -2), Vector2(4, 2)), Color(FOAM, 0.55 + clampf(high / 30.0, 0.0, 0.4)))
		if high > 9.0 and pts[i + 1].y >= p.y and (i == 0 or pts[i - 1].y >= p.y):   # a crest: a white cap
			l.draw_rect(Rect2(p + Vector2(-4, -4), Vector2(10, 4)), FOAM)
			l.draw_rect(Rect2(p + Vector2(-2 + sin(clock * 11.0 + p.x) * 3.0, -8), Vector2(4, 3)), Color(FOAM, 0.8))
	# water thrown up the walls: one plume of white water up the rock, rounded at the top, rising and falling back
	for s in sheets:
		var k: float = s.age / SHEET_TIME
		var h: float = s.h * sin(PI * minf(k * 1.25, 1.0))                  # up fast, back down
		if h < 4.0: continue
		var base := surface_y + 6.0
		var a: float = 1.0 - k * k
		var w: float = s.w * (0.7 + 0.3 * sin(PI * minf(k * 1.25, 1.0)))
		var d: float = s.away
		var snap := func(v: Vector2) -> Vector2: return Vector2(roundf(v.x / 2.0) * 2.0, roundf(v.y / 2.0) * 2.0)
		# the outline: up the rock, over a rounded crest that leans out, and down the outside to the water
		var outer := PackedVector2Array()
		var crest := Vector2(s.x + d * w * 0.42, base - h)
		for i in 9:                                                           # the crest: half a circle
			var t := PI * i / 8.0
			outer.append(snap.call(crest + Vector2(-d * cos(t) * w * 0.42, -sin(t) * w * 0.42)))
		for i in range(1, 9):                                                 # the outside, flaring to the water
			var t := i / 8.0
			outer.append(snap.call(Vector2(s.x + d * w * (0.84 + 0.36 * t * t), base - h * (1.0 - t))))
		var body := outer.duplicate()
		body.append(Vector2(s.x, base))
		safe_poly(l, body, Color(FOAM, a))
		# a band of clear water down its middle, so it reads as a sheet with some depth
		var core := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			core.append(snap.call(Vector2(s.x + d * w * (0.3 + 0.2 * t), base - h * 0.82 * (1.0 - t) - 2.0)))
		for i in range(8, -1, -1):
			var t := i / 8.0
			core.append(snap.call(Vector2(s.x + d * w * (0.52 + 0.3 * t * t), base - h * 0.82 * (1.0 - t) - 2.0)))
		safe_poly(l, core, Color(0.5, 0.8, 0.84, a))
		l.draw_polyline(outer, Color(1, 1, 1, a), 2.0)
		# foam boiling at its foot
		for i in 5:
			var fx: float = s.x + d * (6.0 + i * w * 0.3)
			l.draw_rect(Rect2(snap.call(Vector2(fx - 4.0, base - 8.0 - (i % 2) * 2.0)), Vector2(8, 6)), Color(FOAM, a))
	for w in waves:
		if not w.breaker: continue
		var crest := Vector2(w.x - w.w * 0.35, surface_at(w.x - w.w * 0.35))
		for i in 7:
			var fx: float = crest.x - i * 5.0
			var fy := surface_at(fx) - 4.0 - (6 - absi(i - 2) * 2) * 1.5 + sin(clock * 16.0 + i) * 1.5
			l.draw_rect(Rect2(Vector2(fx, fy), Vector2(5, 4)), FOAM)
		for i in 5:
			var sx := crest.x + rng.randf_range(-10, 30)
			l.draw_rect(Rect2(Vector2(sx, crest.y - rng.randf_range(8, 26)), Vector2(2, 2)), Color(FOAM, 0.8))

## Behind the rock at both walls: the water up to its rough top, so no gap shows between the water and the ragged
## cliff faces.
func draw_back() -> void:
	(back_water.material as ShaderMaterial).set_shader_parameter("size", back_water.size)
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	for side in 2:
		var x0 := area.position.x - WALL_FILL if side == 0 else area.end.x - 24.0
		var x1 := area.position.x + 24.0 if side == 0 else area.end.x + WALL_FILL
		if x1 < view.position.x or x0 > view.end.x: continue
		var poly := PackedVector2Array()
		var x := x0
		while x < x1:
			poly.append(Vector2(x, roundf(surface_at(x) / 2.0) * 2.0))
			x += 4.0
		poly.append(Vector2(x1, roundf(surface_at(x1) / 2.0) * 2.0))
		poly.append(Vector2(x1, surface_y + DEEP_TOP + 12.0))
		poly.append(Vector2(x0, surface_y + DEEP_TOP + 12.0))
		safe_poly(back_layer, poly, TOP)

## Fills a polygon, or quietly skips it when it has folded up (a tiny splash snapped to the pixel grid can collapse
## to a line or cross itself, and then it can't be triangulated).
func safe_poly(l: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var clean := PackedVector2Array()
	for p in pts:
		if clean.is_empty() or not p.is_equal_approx(clean[clean.size() - 1]): clean.append(p)
	if clean.size() > 2 and clean[0].is_equal_approx(clean[clean.size() - 1]): clean.remove_at(clean.size() - 1)
	if clean.size() < 3 or Geometry2D.triangulate_polygon(clean).is_empty(): return
	l.draw_colored_polygon(clean, col)
