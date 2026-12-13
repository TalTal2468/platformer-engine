class_name RiverFalls extends Node2D
## The river on top of the mesa, held back by the builders' dam. Its three sockets light as the totems below are
## lit (TimePuzzle); when the puzzle is solved the camera goes up to the dam, it shakes and bursts, the river
## rushes along its dry bed to the stone spout at the lip and pours off it: a waterfall down the cliff face onto
## the ledge at its foot. The water fills the dried-up pond below (LifePond), and wears away the rock behind the
## falls until the cliff opens: a cave, behind the waterfall. Then the camera comes back to the player.

@export var terrain: NodePath
@export var puzzle: NodePath
@export var pond: NodePath
## The face of the mesa (world x), its top (world y), where the dam stands and where the river goes off the level.
@export var lip_x := 0.0
@export var top_y := 0.0
@export var dam_x := 0.0
@export var river_end := 0.0
## How far the spout reaches out from the face (px), the ledge the falls land on (world y).
@export var spout_reach := 72.0
@export var ledge_y := 0.0
## The cave worn into the cliff behind the falls: its far end (world x) and its roof (world y); its floor is the ledge.
@export var cave_end := 0.0
@export var cave_top := 0.0
## Starts with the river already flowing (for testing).
@export var flowing := false
@export_multiline var cave_line := "The water's worn right through the rock... There's a way in, behind the falls."

const WATER := preload("res://Decor/planet1/water.gdshader")
const FALL := preload("res://Decor/planet1/waterfall.gdshader")
const FOAM := Color(0.86, 0.97, 0.96)
const CHANNEL := 16.0             # how deep the river runs in its bed
const ROCK := [Color8(64, 41, 34), Color8(48, 30, 25), Color8(96, 70, 56)]
const CAVE := Color8(30, 24, 26)
const CAVE_ROCK := Color8(44, 36, 38)

var front := 0.0                  # how far the river has come (world x of its leading edge)
var fall_len := 0.0               # how far down the falls have come (px)
var upstream: ColorRect
var downstream: ColorRect
var fall: ColorRect
var fall_mat: ShaderMaterial
var dam: Sprite2D
var sockets: Array[bool] = [false, false, false]
var socket_layer: Node2D
var bed: Node2D
var foam_layer: Node2D
var fall_splash: CPUParticles2D
var mist: CPUParticles2D
var burst: CPUParticles2D
var rocks: CPUParticles2D
var cave_back: Node2D
var door_light: PointLight2D
var clock := 0.0
var released := false
var player: Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	front = dam_x
	# the river behind the dam, always full
	upstream = water_rect()
	upstream.position = Vector2(dam_x + 40.0, top_y - 4.0)
	upstream.size = Vector2(river_end - dam_x - 40.0, CHANNEL + 4.0)
	# the river let loose: from the dam to wherever its front has got to
	downstream = water_rect()
	downstream.visible = false
	# its dry bed meanwhile, on top of the mesa and along the spout
	bed = Node2D.new()
	bed.z_index = 5
	bed.z_as_relative = false
	bed.draw.connect(draw_bed)
	add_child(bed, false, Node.INTERNAL_MODE_FRONT)
	# the dam and its sockets
	dam = Sprite2D.new()
	dam.texture = load("res://Assets/Planet1/dam.png")
	dam.scale = Vector2(2, 2)
	dam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dam.centered = false
	dam.offset = Vector2(-25, -46)
	dam.position = Vector2(dam_x, top_y + 10.0)
	dam.z_index = 6
	dam.z_as_relative = false
	add_child(dam, false, Node.INTERNAL_MODE_FRONT)
	socket_layer = Node2D.new()
	socket_layer.z_index = 6
	socket_layer.z_as_relative = false
	socket_layer.draw.connect(draw_sockets)
	add_child(socket_layer, false, Node.INTERNAL_MODE_FRONT)
	# the falls (down from the spout's mouth), in front of the player: you walk in behind them
	fall = ColorRect.new()
	fall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fall_mat = ShaderMaterial.new()
	fall_mat.shader = FALL
	fall.material = fall_mat
	fall.z_index = 6
	fall.z_as_relative = false
	fall.modulate = Color(1, 1, 1, 0.9)
	fall.visible = false
	add_child(fall, false, Node.INTERNAL_MODE_FRONT)
	foam_layer = Node2D.new()
	foam_layer.z_index = 6
	foam_layer.z_as_relative = false
	foam_layer.draw.connect(draw_foam)
	add_child(foam_layer, false, Node.INTERNAL_MODE_FRONT)
	fall_splash = particles(FOAM, 40, 0.8, Vector2(0, -1), 40.0, Vector2(90, 260), 700.0, Vector2(2, 4))
	fall_splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fall_splash.emission_rect_extents = Vector2(56, 3)
	fall_splash.emitting = false
	fall_splash.one_shot = false
	fall_splash.explosiveness = 0.0
	mist = particles(Color(FOAM, 0.35), 24, 2.2, Vector2(0, -1), 60.0, Vector2(10, 50), -6.0, Vector2(3, 6))
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(80, 6)
	mist.emitting = false
	mist.one_shot = false
	mist.explosiveness = 0.0
	burst = particles(Color8(121, 133, 133), 40, 1.4, Vector2(-0.4, -1), 50.0, Vector2(160, 460), 900.0, Vector2(3, 7))
	rocks = particles(ROCK[0], 30, 1.2, Vector2(0, 1), 40.0, Vector2(20, 120), 900.0, Vector2(3, 6))
	crest = particles(FOAM, 50, 0.7, Vector2(-0.6, -1), 30.0, Vector2(120, 300), 800.0, Vector2(2, 5))
	crest.one_shot = false
	crest.explosiveness = 0.0
	crest.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	crest.emission_rect_extents = Vector2(8, 4)
	head_spray = particles(FOAM, 90, 0.9, Vector2(0, -1), 75.0, Vector2(120, 340), 500.0, Vector2(3, 6))
	head_spray.one_shot = false
	head_spray.explosiveness = 0.0
	head_spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	head_spray.emission_rect_extents = Vector2(80, 6)
	# the cave behind the cliff: dark, with a sealed door of the builders at its end. Hidden by the rock until the
	# water wears it open.
	cave_back = Node2D.new()
	cave_back.z_index = 0                         # behind the terrain (1)
	cave_back.z_as_relative = false
	cave_back.draw.connect(draw_cave)
	add_child(cave_back, false, Node.INTERNAL_MODE_FRONT)
	var door := Sprite2D.new()
	door.texture = load("res://Assets/Planet1/cave_door.png")
	door.scale = Vector2(2, 2)
	door.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	door.centered = false
	door.offset = Vector2(-22, -62)
	door.position = Vector2(cave_end - 40.0, ledge_y)
	door.z_index = 0
	door.z_as_relative = false
	add_child(door, false, Node.INTERNAL_MODE_FRONT)
	door_light = TimeOfDay.glow_light(Color(0.62, 1.0, 1.0), 160.0)
	door_light.position = Vector2(cave_end - 40.0, ledge_y - 64.0)
	door_light.energy = 0.0
	add_child(door_light, false, Node.INTERNAL_MODE_FRONT)
	var p := get_node_or_null(puzzle) as TimePuzzle
	if p:
		p.lit_one.connect(func(i: int) -> void: sockets[[2, 1, 0].find(i)] = true)
		p.put_out_all.connect(func() -> void: sockets = [false, false, false])
		p.puzzle_solved.connect(release)
	if flowing: release(true)

func water_rect() -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	r.material = mat
	r.z_index = 5
	r.z_as_relative = false
	add_child(r, false, Node.INTERNAL_MODE_FRONT)
	return r

func particles(col: Color, amount: int, life: float, dir: Vector2, spread: float, speed: Vector2, grav: float, size: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = life
	p.direction = dir.normalized()
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector2(0, grav)
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	p.color = col
	p.z_index = 6
	p.z_as_relative = false
	add_child(p, false, Node.INTERNAL_MODE_FRONT)
	return p

func spout_end() -> float:
	return lip_x - spout_reach

## The falls: off the spout and down the face of the cliff, hanging over the foot of it (where the cave opens).
func fall_rect() -> Rect2:
	return Rect2(spout_end() + 8.0, top_y + 10.0, 136.0, ledge_y - top_y - 4.0)

func _process(delta: float) -> void:
	clock += delta
	if released:
		downstream.visible = true
		downstream.position = Vector2(front, top_y - 4.0)
		downstream.size = Vector2(maxf(dam_x + 40.0 - front, 0.0), CHANNEL + 4.0)
		(downstream.material as ShaderMaterial).set_shader_parameter("size", downstream.size)
		var fr := fall_rect()
		fall.visible = fall_len > 0.0
		var wide := fr.size.x * (1.0 + 0.7 * flare)
		fall.position = Vector2(roundf(fr.get_center().x - wide / 2.0), fr.position.y)
		fall.size = Vector2(roundf(wide), minf(fall_len, fr.size.y))
		head_spray.global_position = Vector2(fr.get_center().x, fr.position.y + minf(fall_len, fr.size.y))
		crest.global_position = Vector2(front, top_y - 10.0)
		fall_mat.set_shader_parameter("size", fall.size)
	(upstream.material as ShaderMaterial).set_shader_parameter("size", upstream.size)
	quake = move_toward(quake, 0.0, delta * maxf(6.0, quake * 2.2))
	if directing:
		var cam := get_viewport().get_camera_2d()
		if cam: cam.offset = (look + Vector2(randf_range(-quake, quake), randf_range(-quake, quake) * 0.8)).round()
	door_light.energy = (0.5 + 0.2 * sin(clock * 2.0)) if released and fall_len > 0.0 else 0.0
	bed.queue_redraw()
	foam_layer.queue_redraw()
	socket_layer.queue_redraw()

## The puzzle is solved: let the river go (at_once: already flowing, the cave open, no show).
func release(at_once := false) -> void:
	if released: return
	released = true
	sockets = [true, true, true]
	var lp := get_node_or_null(pond) as LifePond
	if at_once:
		dam.visible = false
		front = spout_end()
		fall_len = 99999.0
		run_x = (lp.x1 - 20.0) if lp else 0.0
		start_falls_fx()
		start_roar(true)
		if lp: lp.full = true; lp.water_y = lp.surface; lp.life = 1.0
		open_cave(3)
		return
	var cam := get_viewport().get_camera_2d()
	if player:
		player.can_move = false
		player.velocity.x = 0.0
	var from := player.global_position if player else global_position
	look = cam.offset if cam else Vector2.ZERO
	directing = true
	var drop := fall_rect().size.y
	var t := create_tween()
	t.tween_interval(0.8)
	# up to the dam
	t.tween_property(self, "look", Vector2(dam_x, top_y - 60.0) - from, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void: shake_dam(0.9); quake = 2.0)
	t.tween_interval(1.0)
	t.tween_callback(burst_dam)
	# the river rushing along to the lip, a crest of spray on it, the camera with it
	var run := (dam_x - spout_end()) / 420.0
	t.tween_callback(func() -> void: crest.emitting = true)
	t.tween_property(self, "front", spout_end() + 30.0, run).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "look", Vector2(lip_x - 40.0, top_y + 60.0) - from, run).set_trans(Tween.TRANS_SINE)
	# it piles up at the lip for a moment, the spout shaking...
	t.tween_callback(func() -> void: crest.emitting = false; quake = 3.0)
	t.tween_property(self, "bulge", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "front", spout_end(), 0.45)
	# ...then bursts over and plunges down the cliff, a churning head of white water leading it
	t.tween_callback(func() -> void:
		flare = 1.0
		head_spray.emitting = true
		Sfx.play(self, Sfx.rush(1.4), -2.0))
	t.tween_property(self, "fall_len", drop, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "bulge", 0.0, 0.6)
	t.parallel().tween_property(self, "look", Vector2(lip_x - 120.0, ledge_y - 120.0) - from, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# and slams into the ledge
	t.tween_callback(impact)
	# the water running off into the dry pond, the camera following it
	t.tween_property(self, "run_x", lp.x1 - 20.0 if lp else lip_x, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(0.4)
	t.parallel().tween_property(self, "look", Vector2((lp.x0 + lp.x1) / 2.0 + 120.0 if lp else lip_x, ledge_y - 110.0) - from, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.4)
	t.tween_callback(func() -> void: if lp: lp.fill(5.0))
	t.tween_interval(2.6)
	# back to the falls: the water wears the rock away behind them
	t.tween_property(self, "look", Vector2(lip_x - 40.0, ledge_y - 110.0) - from, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void: open_cave(1))
	t.tween_interval(1.2)
	t.tween_callback(func() -> void: open_cave(2))
	t.tween_interval(1.2)
	t.tween_callback(func() -> void: open_cave(3))
	t.tween_interval(1.6)
	# back to the player
	t.tween_property(self, "look", Vector2.ZERO, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		directing = false
		if cam: cam.offset = Vector2.ZERO
		if player: player.can_move = true
		say(cave_line))

var directing := false           # the camera is ours, for the show
var look := Vector2.ZERO         # where it looks then (an offset from the player)
var quake := 0.0                 # how hard it shakes (px); dies away by itself
var bulge := 0.0                 # the water piling up at the lip before it goes over
var flare := 0.0                 # the falls wide and wild when they first come down, settling
var run_x := INF                 # how far the water running off the ledge toward the pond has got (it runs left)
var crest: CPUParticles2D
var head_spray: CPUParticles2D
var roar_player: AudioStreamPlayer2D

## The falls hit the ledge: a great burst of spray, mist rolling out along the ground both ways, stones knocked
## flying, a boom, and the roar of the falls from then on.
func impact() -> void:
	head_spray.emitting = false
	var fr := fall_rect()
	run_x = fr.position.x
	var foot := Vector2(fr.get_center().x, ledge_y)
	quake = 14.0
	Sfx.play(self, Sfx.boom(), -3.0)
	start_falls_fx()
	start_roar(false)
	create_tween().tween_property(self, "flare", 0.0, 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Puff.burst(self, foot, Vector2(80, 4), 170, FOAM, 1.6, Vector2(420, 980), 30.0, 900.0, Vector2(4, 9), 0.95)
	Puff.burst(self, foot + Vector2(0, -10), Vector2(50, 6), 80, FOAM, 1.2, Vector2(260, 560), 75.0, 700.0, Vector2(5, 10), 0.9)
	Puff.burst(self, foot + Vector2(0, -30), Vector2(50, 20), 50, Color(0.9, 0.97, 0.97), 2.2, Vector2(200, 520), 20.0, -20.0, Vector2(20, 40), 0.7)     # a column of spray-smoke going up
	for side: float in [-1.0, 1.0]:
		Puff.burst(self, foot + Vector2(side * 40.0, -16.0), Vector2(30, 10), 60, Color(0.86, 0.94, 0.95), 2.8, Vector2(120, 360), 18.0, -14.0, Vector2(16, 34), 0.75, Vector2(side, -0.25))
	Puff.burst(self, foot + Vector2(0, -60.0), Vector2(90, 40), 70, Color(0.8, 0.9, 0.92), 3.6, Vector2(30, 140), 80.0, -8.0, Vector2(24, 44), 0.5)
	Puff.burst(self, foot + Vector2(0, -6.0), Vector2(50, 4), 18, ROCK[0], 1.4, Vector2(180, 420), 50.0, 1300.0, Vector2(3, 6), 1.0)

## The looping roar of the falls, at their foot (fading in, unless at_once).
func start_roar(at_once: bool) -> void:
	if roar_player: return
	roar_player = AudioStreamPlayer2D.new()
	roar_player.stream = Sfx.looped("waterfall")
	roar_player.bus = Sfx.nature_bus()
	roar_player.max_distance = 1800.0
	roar_player.attenuation = 1.6
	roar_player.volume_db = -8.0 if at_once else -30.0
	add_child(roar_player, false, Node.INTERNAL_MODE_FRONT)
	roar_player.global_position = Vector2(fall_rect().get_center().x, ledge_y - 60.0)
	roar_player.play()
	if not at_once: create_tween().tween_property(roar_player, "volume_db", -8.0, 2.0)

func shake_dam(seconds: float) -> void:
	var t := create_tween()
	var base := dam.position
	for i in int(seconds / 0.05):
		t.tween_property(dam, "position", base + Vector2(randf_range(-3, 3), randf_range(-1, 1)), 0.05)
	t.tween_property(dam, "position", base, 0.05)

func burst_dam() -> void:
	burst.global_position = Vector2(dam_x, top_y - 40.0)
	burst.restart()
	var flash := create_tween()
	dam.modulate = Color(3, 3, 3)
	flash.tween_property(dam, "modulate", Color(1, 1, 1, 0), 0.5)
	flash.tween_callback(func() -> void: dam.visible = false)
	quake = 8.0
	Sfx.play(self, Sfx.boom(), -8.0)
	Puff.burst(self, Vector2(dam_x, top_y - 30.0), Vector2(30, 30), 40, FOAM, 1.6, Vector2(150, 420), 50.0, 600.0, Vector2(4, 8), 0.9, Vector2(-0.5, -1))
	Puff.burst(self, Vector2(dam_x, top_y - 40.0), Vector2(40, 30), 30, Color8(150, 140, 130), 2.4, Vector2(40, 160), 90.0, -6.0, Vector2(16, 32), 0.6)

func start_falls_fx() -> void:
	var fr := fall_rect()
	fall_splash.global_position = Vector2(fr.get_center().x, ledge_y - 4.0)
	fall_splash.emitting = true
	mist.global_position = Vector2(fr.get_center().x, ledge_y - 10.0)
	mist.emitting = true

## The rock behind the falls giving way, a bit more each stage, until a cave is open (stage 3).
func open_cave(stage: int) -> void:
	var ground := get_node_or_null(terrain) as SmoothTerrain
	if ground == null: return
	var o := ground.global_position
	var depth: float = [0.0, 70.0, 150.0, cave_end - lip_x][stage]
	var height: float = [0.0, 70.0, 100.0, ledge_y - cave_top][stage]
	var outline := PackedVector2Array()
	var steps := 22
	for i in steps + 1:                                  # along the roof, ragged, from the face inwards
		var t := float(i) / steps
		var x := lip_x - 8.0 + depth * t
		var y := ledge_y - height * (1.0 if stage == 3 else sin(PI * (0.5 + 0.5 * t)) * 0.7 + 0.3) + sin(i * 2.7 + stage) * 5.0
		if stage == 3 and t > 0.85: y = ledge_y - height * (1.0 - (t - 0.85) * 1.5)
		outline.append(Vector2(x, y) - o)
	outline.append(Vector2(lip_x - 8.0 + depth, ledge_y + 2.0) - o)
	outline.append(Vector2(lip_x - 8.0, ledge_y + 2.0) - o)
	var rect := Rect2()
	if stage == 3:
		rect = Rect2(lip_x / 32.0, cave_top / 32.0, (cave_end - lip_x) / 32.0, (ledge_y - cave_top) / 32.0)
	ground.carve(outline, rect)
	rocks.global_position = Vector2(lip_x + depth * 0.4, ledge_y - height * 0.8)
	rocks.restart()
	shake_cam(3.0 + stage, 0.35)

func shake_cam(amount: float, _seconds: float) -> void:
	quake = maxf(quake, amount)

func say(text: String) -> void:
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null or text == "": return
	var line := VoiceLine.new()
	line.speaker = "CADET"
	line.text = text
	narrator.say(line)

## The river's bed while it is dry (cracked mud down a shallow channel) from the dam to the lip and along the spout.
func draw_bed() -> void:
	var from := spout_end() + 6.0
	var to := front if released else dam_x
	if to <= from: return
	bed.draw_rect(Rect2(from, top_y + 2.0, to - from, 6.0), Color8(104, 80, 58))
	var x := floorf(from / 12.0) * 12.0
	while x < to:
		bed.draw_rect(Rect2(x, top_y + 2.0, 2, 4 + int(fposmod(x * 0.37, 3.0))), Color8(70, 52, 40))
		x += 12.0

## The foam where the river runs: at its leading edge, at the spout's lip, along the bottom of the falls, and the
## sheet of water running off the ledge into the pond.
func draw_foam() -> void:
	if not released: return
	var l := foam_layer
	if front > spout_end() + 2.0 or bulge > 0.0:           # the rushing front: a tall crest of white water
		for i in 12:
			var k := sin(clock * 20.0 + i * 1.3)
			var hh := 10.0 + (i % 4) * 4.0 + absf(k) * 6.0
			l.draw_rect(Rect2(front - 6.0 + (i % 6) * 4.0, top_y - 2.0 - hh, 6, hh), Color(FOAM, 0.95 if i % 2 == 0 else 0.7))
	if bulge > 0.0:                                         # piling up at the lip: a swelling dome of water and foam
		var c := Vector2(spout_end() + 10.0, top_y - 4.0)
		for yy in range(0, int(26.0 * bulge), 2):
			var span := roundf(40.0 * bulge * sqrt(1.0 - float(yy) / (26.0 * bulge + 0.01)))
			var col := FOAM if yy > 26.0 * bulge - 6.0 else Color(0.6, 0.86, 0.88)
			l.draw_rect(Rect2(c.x - span, c.y - yy, span * 2.0, 2), col)
		for i in 6:
			l.draw_rect(Rect2(c.x - 30.0 + i * 12.0 + sin(clock * 30.0 + i) * 3.0, c.y - 26.0 * bulge - 6.0 - absf(sin(clock * 17.0 + i)) * 8.0, 4, 4), FOAM)
	if fall_len <= 0.0: return
	var fr := fall_rect()
	var wide := fr.size.x * (1.0 + 0.7 * flare)
	var left := fr.get_center().x - wide / 2.0
	l.draw_rect(Rect2(left - 4.0, top_y - 4.0, wide + 12.0, 6), Color(FOAM, 0.9))   # the lip
	if fall_len < fr.size.y:                                # the head of the falls coming down: churning white water
		var hy := fr.position.y + fall_len
		for i in int(wide / 6.0) + 4:
			var hx := left - 10.0 + i * 6.0
			var bob := absf(sin(clock * 18.0 + i * 2.3)) * 14.0
			l.draw_rect(Rect2(hx, hy - 22.0 - bob, 6, 30.0 + bob), Color(FOAM, 0.95 if i % 3 else 0.75))
		return
	if flare > 0.0:                                         # white water all down the falls while they are new
		for i in 40:
			var fx := left + fposmod(i * 37.0, wide)
			var fy := fr.position.y + fposmod(i * 91.0 + clock * 420.0, fr.size.y)
			l.draw_rect(Rect2(fx, fy, 4, 10), Color(FOAM, 0.8 * flare))
	for i in int(wide / 6.0) + 2:                           # churning at the foot
		var fx := left - 6.0 + i * 6.0
		var fh := (8.0 + absf(sin(clock * 9.0 + i * 1.7)) * 10.0) * (1.0 + flare)
		l.draw_rect(Rect2(fx, ledge_y - fh, 6, fh), Color(FOAM, 0.85))
	# water running off the ledge, down the bank toward the pond, as far as it has got
	if run_x == INF: return
	var lp := get_node_or_null(pond) as LifePond
	var to_x := left
	var x := floorf(run_x / 4.0) * 4.0
	while x < to_x:
		var g := lp.h(x) if lp else ledge_y
		l.draw_rect(Rect2(x, g - 4.0, 4, 4), Color(0.6, 0.86, 0.88, 0.9))
		if fposmod(x + clock * 60.0, 16.0) < 4.0: l.draw_rect(Rect2(x, g - 5.0, 4, 2), FOAM)
		x += 4.0
	if lp == null or run_x > lp.x1:                         # its foaming front
		var g2 := lp.h(run_x) if lp else ledge_y
		for i in 5: l.draw_rect(Rect2(run_x - 2.0 + i * 3.0, g2 - 8.0 - absf(sin(clock * 20.0 + i)) * 6.0, 4, 4), FOAM)

func draw_sockets() -> void:
	if not dam.visible: return
	var cols := [Totem.COLORS[2], Totem.COLORS[1], Totem.COLORS[0]]     # in the order they are lit
	for i in 3:
		if not sockets[i]: continue
		var c := dam.position + Vector2(-50.0 + (13 + i * 12) * 2.0, -92.0 + 18.0 * 2.0)
		var pulse := 0.75 + 0.25 * sin(clock * 4.0 + i)
		socket_layer.draw_circle(c, 12.0, Color(cols[i], 0.25 * pulse))
		socket_layer.draw_circle(c, 6.0, cols[i])
		socket_layer.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)

## The inside of the cave: dark rock, darker further in, lumps of rock on its back wall, drips.
func draw_cave() -> void:
	var r := Rect2(lip_x + 4.0, cave_top - 12.0, cave_end - lip_x - 4.0, ledge_y - cave_top + 14.0)
	cave_back.draw_rect(r, CAVE)
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var k := fposmod(sin(i * 3.1) * 77.0, 1.0)
		cave_back.draw_rect(Rect2(x, r.position.y + 8.0 + k * 40.0, 14 + k * 10.0, 8 + k * 6.0), CAVE_ROCK)
		if k > 0.6: cave_back.draw_rect(Rect2(x + 4, r.position.y + 12, 2, 6 + k * 10.0), CAVE_ROCK)   # a stalactite
		x += 18.0 + k * 10.0
		i += 1
