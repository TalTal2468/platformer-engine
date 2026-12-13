class_name FloatingDebris extends AnimatableBody2D
## Something at the bottom of the storm canyon (StormCanyon, its parent). It lies hidden in the deep until the
## rising water reaches it, then pops up and floats, riding the waves, bobbing and drifting to and fro. It can be
## stood on (one-way: jump up through it).
##   log   - sinks under you if sinks is on: it shudders, then goes down, and comes back once you're off it;
##           a steady log only settles a little.
##   tree  - a whole tree lying in the water: it tips toward the end you stand on and settles the longer you stay.
##   stone - the broken top of an old pillar, standing still above the water: it cracks under you, crumbles
##           into the water a moment later, and rises again after a while.
## Lightning that hits it (struck) sends it under for a few seconds.

@export_enum("log", "tree", "stone") var kind := "log"
@export var texture: Texture2D = preload("res://Assets/Planet1/log.png")
@export var pixel_scale := 2
## How far it drifts each way (px), and how long a drift back and forth takes (s).
@export var drift := 24.0
@export var period := 7.0
## Sinks when stood on (logs).
@export var sinks := true
## Mirror it.
@export var flip := false
## Stones: how high their top stands above the calm water (px).
@export var stand := 40.0

const SPLASH := Color(0.82, 0.96, 0.95)
const STONE_ROWS := 34          # how much of the pillar picture a stone is: its top

var canyon: StormCanyon
var anchor := Vector2.ZERO      # where it lies at the bottom, and drifts around
var length := 0.0                # along the top you can stand on
var thick := 0.0
var clock := 0.0
var afloat := false
var stood := 0.0                 # how long the player has been standing on it
var off := 0.0                   # how long since they were
var sink := 0.0                  # how far under it is pushed
var shake := 0.0
var under_for := 0.0             # held under (struck by lightning, or crumbled)
var tilt := 0.0
var shape: CollisionShape2D
var splash: CPUParticles2D
var trunk_x := 0.0
var fall_v := 0.0                # how fast it is falling, while the canyon drains
var resting := false             # lying still on the dry valley floor, after the drain

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sync_to_physics = true
	collision_layer = 255
	collision_mask = 0
	anchor = global_position
	clock = fmod(anchor.x * 0.013, TAU)
	var s := float(pixel_scale)
	match kind:
		"log":
			length = texture.get_width() * s
			thick = texture.get_height() * s
		"tree":
			length = texture.get_height() * s * 0.86          # the trunk, not the thin top of the crown
			thick = 10.0
			trunk_x = trunk_centre(texture)
		"stone":
			length = texture.get_width() * s
			thick = STONE_ROWS * s
			drift = 0.0
	shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length - 8.0, 8.0)
	shape.shape = rect
	shape.one_way_collision = true
	shape.position = Vector2(0, -thick / 2.0 + 4.0)
	shape.disabled = true
	add_child(shape, false, Node.INTERNAL_MODE_FRONT)
	splash = CPUParticles2D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 30
	splash.lifetime = 0.8
	splash.explosiveness = 1.0
	splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	splash.emission_rect_extents = Vector2(length / 2.0, 2)
	splash.direction = Vector2.UP
	splash.spread = 25.0
	splash.initial_velocity_min = 90.0
	splash.initial_velocity_max = 240.0
	splash.gravity = Vector2(0, 700)
	splash.scale_amount_min = 2.0
	splash.scale_amount_max = 4.0
	splash.color = SPLASH
	splash.z_index = 6
	splash.z_as_relative = false
	add_child(splash, false, Node.INTERNAL_MODE_FRONT)
	z_index = 2                  # under the water's surface
	z_as_relative = false
	visible = false
	canyon = get_parent() as StormCanyon

## The middle of the trunk in a tree picture: the middle of its bottom few rows.
static func trunk_centre(tex: Texture2D) -> float:
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	var lo := img.get_width()
	var hi := 0
	for y in range(img.get_height() - 12, img.get_height() - 6):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	return (lo + hi + 1) / 2.0 if hi >= lo else img.get_width() / 2.0

## The top you stand on, in world space (before tipping).
func top_y() -> float:
	return global_position.y - thick / 2.0

func _physics_process(delta: float) -> void:
	if canyon == null: return
	clock += delta
	var surface := canyon.surface_y if kind == "stone" else canyon.surface_at(global_position.x)
	if not afloat:
		if canyon.surface_y <= anchor.y + 6.0 and canyon.surface_y < canyon.low_surface - 24.0:   # the flood has come up to it (the stream alone leaves it lying)
			afloat = true
			visible = true
			shape.disabled = false
			global_position.y = surface + 30.0
			pop()
		return
	# the flood has gone: it lies where it came down, dead still (no drifting, bobbing, sinking or crumbling)
	if canyon.drained:
		if not resting:
			resting = true
			under_for = 0.0
			sink = 0.0
			shake = 0.0
			tilt = 0.0
			shape.rotation = 0.0
			shape.position = Vector2(0, -thick / 2.0 + 4.0)
			shape.disabled = false
			global_position = Vector2(roundf(global_position.x), roundf(anchor.y + 20.0 - thick * 0.5))
			queue_redraw()
		return
	# is the player standing on it?
	var player := canyon.player
	var on := false
	if player and player.is_on_floor() and not shape.disabled:
		var local := to_local(player.global_position)
		on = absf(local.x) < length / 2.0 + 6.0 and absf(local.y - (-thick / 2.0)) < 10.0
	if on:
		stood += delta
		off = 0.0
	else:
		off += delta
		stood = 0.0
	shake = 0.0
	if under_for > 0.0:
		under_for -= delta
		sink = move_toward(sink, thick + 70.0, 320.0 * delta)
		if under_for <= 0.0 and kind == "stone": pop()
	else:
		match kind:
			"stone":
				shake = 1.0 if on else 0.0
				if on and stood > 0.55:                    # it gives way
					under_for = 3.2
					pop()
				else: sink = move_toward(sink, 0.0, 120.0 * delta)
			"log":
				if sinks:
					if on and stood > 0.45: sink = move_toward(sink, 90.0, 34.0 * delta)
					elif off > 1.4: sink = move_toward(sink, 0.0, 45.0 * delta)
					shake = 1.0 if on and stood < 0.45 else 0.0
				else:
					if on and stood > 1.2: sink = move_toward(sink, 12.0, 12.0 * delta)
					elif off > 1.0: sink = move_toward(sink, 0.0, 20.0 * delta)
			"tree":
				if on and stood > 1.0: sink = move_toward(sink, 30.0, 14.0 * delta)
				elif off > 1.0: sink = move_toward(sink, 0.0, 20.0 * delta)
	shape.disabled = sink > (60.0 if kind == "tree" else thick * 0.5 + 6.0)
	# tip toward where the player stands (trees)
	var tip := 0.0
	if kind == "tree" and on:
		tip = clampf(to_local(player.global_position).x / (length / 2.0), -1.0, 1.0) * 0.09
	tilt = lerp_angle(tilt, tip, 1.0 - exp(-delta * 3.0))    # the shape and the picture tip; the body stays level
	shape.rotation = tilt
	shape.position = Vector2(0, -thick / 2.0 + 4.0).rotated(tilt)
	var x := anchor.x + sin(clock * TAU / period) * drift
	var y: float
	if kind == "stone":
		y = surface - stand + thick / 2.0 + sink
	else:
		var float_y := surface - (thick * 0.1 if kind == "log" else 16.0)   # mostly out of the water
		var bob := sin(clock * 1.9) * 3.0 + sin(clock * 0.7) * 2.0
		if canyon.draining:                                   # the water falling away under it: it drops with it
			fall_v += 1800.0 * delta
			y = minf(global_position.y + fall_v * delta, float_y + sink)
		else:
			fall_v = 0.0
			y = minf(global_position.y + 240.0 * delta, float_y + bob + sink)   # rides up a wave at once, settles smoothly
	y = minf(y, anchor.y + 20.0 - thick * 0.5)   # never below the ground it lay on: drained, it comes to rest on the valley floor
	if shake > 0.0: x += sin(clock * 60.0) * 1.5
	global_position = Vector2(roundf(x), roundf(y))
	queue_redraw()

func pop() -> void:
	splash.position = Vector2(0, -2)
	splash.restart()

## Hit by lightning: it goes under for a while.
func struck() -> void:
	if resting: return
	under_for = 3.0
	pop()

func _draw() -> void:
	var s := float(pixel_scale)
	match kind:
		"log":
			var size := Vector2(texture.get_size()) * s
			if flip: draw_texture_rect(texture, Rect2(Vector2(size.x / 2.0, -size.y / 2.0), Vector2(-size.x, size.y)), false)
			else: draw_texture_rect(texture, Rect2(-size / 2.0, size), false)
		"stone":
			var size := Vector2(texture.get_width(), STONE_ROWS) * s
			draw_texture_rect_region(texture, Rect2(-size / 2.0, size), Rect2(0, 0, texture.get_width(), STONE_ROWS))
			if stood > 0.1:                                  # cracks spreading as it gives way
				var k := clampf(stood / 0.55, 0.0, 1.0)
				for i in int(k * 5) + 1:
					var cx := -size.x / 2.0 + 8.0 + i * (size.x - 16.0) / 4.0
					draw_line(Vector2(cx, -size.y / 2.0 + 4), Vector2(cx + 4, -size.y / 2.0 + 4 + 18 * k), Color8(54, 58, 58), 2.0)
		"tree":
			# the tree on its side: roots at one end, crown at the other, the trunk along the top line
			var dir := -1.0 if flip else 1.0
			var lay := Transform2D(dir * PI / 2.0, Vector2(s, s), 0.0, Vector2(-dir * length / 2.0, -thick / 2.0 + 4.0))
			draw_set_transform_matrix(Transform2D(tilt, Vector2.ZERO) * lay)
			draw_texture(texture, Vector2(-trunk_x, -texture.get_height()))
			draw_set_transform(Vector2.ZERO)
