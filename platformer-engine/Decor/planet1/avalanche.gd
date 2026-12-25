class_name Avalanche extends Node2D
## A wall of snow that breaks loose above and pours down the slope. Walk into `trigger` and the mountain rumbles; a
## couple of seconds later it comes, faster than you can run. Get into one of the alcoves (`safe`) and it pours over
## the overhang; caught in the open, it takes you. Die and it's waiting for you again; once you're past `done_x` it
## has spent itself.

@export var path: PackedVector2Array = []    # its bed, from the top of the slope down (world)
@export var trigger := Rect2()
@export var safe: Array[Rect2] = []
@export var speed := 620.0
@export var warning := 2.0
@export var done_x := 0.0
@export var depth := 150.0                    # how high the flow stands at its front

const SNOW := Color(0.93, 0.96, 1.0)
const SHADE := Color(0.72, 0.8, 0.92)
const DARK := Color(0.66, 0.73, 0.86)

var state := 0                                # 0 waiting, 1 rumbling, 2 pouring, 3 spent
var player: Player
var lengths := PackedFloat32Array()
var total := 0.0
var front := 0.0
var clock := 0.0
var fade := 1.0
var roar: AudioStreamPlayer
var spray: CPUParticles2D
var told := false

func _ready() -> void:
	z_index = 6
	z_as_relative = false
	player = get_tree().get_first_node_in_group("player") as Player
	lengths.append(0.0)
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
		lengths.append(total)
	roar = AudioStreamPlayer.new()
	roar.stream = Sfx.roar()
	roar.pitch_scale = 0.35
	roar.volume_db = -60.0
	add_child(roar)
	spray = CPUParticles2D.new()
	spray.amount = 90
	spray.lifetime = 1.2
	spray.direction = Vector2(-1, -1.2)
	spray.spread = 40.0
	spray.initial_velocity_min = 150.0
	spray.initial_velocity_max = 420.0
	spray.gravity = Vector2(-120, 300)
	spray.scale_amount_min = 3.0
	spray.scale_amount_max = 8.0
	spray.color = Color(1, 1, 1, 0.8)
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(30, 60)
	spray.emitting = false
	add_child(spray)
	if player: player.player_respawned.connect(func() -> void:
		if state != 3:
			state = 0
			front = 0.0
			fade = 1.0
			roar.stop()
			spray.emitting = false)

## The point `d` pixels down the bed.
func at(d: float) -> Vector2:
	d = clampf(d, 0.0, total)
	for i in range(1, path.size()):
		if lengths[i] >= d:
			return path[i - 1].lerp(path[i], (d - lengths[i - 1]) / maxf(lengths[i] - lengths[i - 1], 0.001))
	return path[path.size() - 1]

## The bed's height under world x (the path runs right to left as it goes down).
func bed_y(x: float) -> float:
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		if (x <= a.x and x >= b.x) or (x >= a.x and x <= b.x):
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)) if absf(b.x - a.x) > 0.01 else minf(a.y, b.y)
	return INF

func _process(delta: float) -> void:
	clock += delta
	if player == null or path.size() < 2: return
	if state != 3 and player.global_position.x > done_x and done_x != 0.0 and state != 2: state = 3
	match state:
		0:
			if trigger.has_point(player.global_position) and player.can_move:
				state = 1
				clock = 0.0
				roar.play()
				if not told:
					told = true
					MiningState.say(self, "That rumble... AVALANCHE! Get under the rocks!")
		1:
			roar.volume_db = lerpf(-30.0, -6.0, clock / warning)
			if player.camera: player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 4.0 * clock / warning
			if clock >= warning:
				state = 2
				front = 0.0
				spray.emitting = true
		2:
			front += speed * delta * clampf(0.5 + front / 500.0, 0.5, 1.25)
			spray.global_position = at(front) + Vector2(0, -depth * 0.5)
			if player.camera: player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0
			roar.volume_db = -2.0
			catch()
			if front >= total:
				fade = maxf(fade - delta * 0.8, 0.0)
				spray.emitting = false
				roar.volume_db = lerpf(-40.0, -2.0, fade)
				if fade <= 0.0:
					roar.stop()
					state = 0 if player.global_position.x <= done_x else 3
					front = 0.0
					fade = 1.0
	queue_redraw()

## Caught: standing in the flow (between its bed and its top), anywhere it has reached, and not tucked in an alcove.
func catch() -> void:
	if player.is_dead or not player.can_move: return
	var p := player.global_position
	for r in safe:
		if r.has_point(p + Vector2(0, -20)): return
	var head := at(front)
	var tail := at(maxf(front - 900.0, 0.0))
	if p.x > tail.x + 40.0 or p.x < head.x - 30.0: return
	var y := bed_y(p.x)
	if y == INF: return
	if p.y > y - depth - 30.0 and p.y < y + 60.0:
		player.die()

func _draw() -> void:
	if state != 2: return
	var a := fade
	var start := maxf(front - 1100.0, 0.0)
	var d := front
	# the churning mass: puffs along the bed, tallest at the front, each rolling and boiling
	while d > start:
		var p := to_local(at(d))
		var behind := front - d
		var h := depth * clampf(0.45 + 0.55 * (1.0 - behind / 700.0), 0.3, 1.0)
		for k in 3:
			var wob := sin(clock * 9.0 + d * 0.05 + k * 2.1)
			var r := h * (0.32 + 0.1 * k) + 8.0 * wob
			var c := DARK if k == 0 else (SHADE if k == 1 else SNOW)
			Pix.disc(self, p + Vector2(wob * 10.0 - k * 6.0, -r * 0.8 - k * h * 0.18), r, Color(c, a))
		d -= 26.0
	# spray thrown ahead of it
	var head := to_local(at(front))
	for i in 10:
		var o := Vector2(-fposmod(clock * 380.0 + i * 37.0, 120.0), -depth * 0.4 - fposmod(i * 53.0, depth))
		Pix.disc(self, head + o, 5.0 + (i % 3) * 3.0, Color(SNOW, 0.7 * a))
