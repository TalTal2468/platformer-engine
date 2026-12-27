class_name Warden extends Node2D
@warning_ignore_start("int_as_enum_without_cast")
## The keeper of the deep road: 250 m of it, a skull with four sickles round the mouth and a body like a river. It hunts
## in one of several FORMS, and each is met with something else the boat can do:
##   LISTENING  it goes for whatever makes a sound          creep; send a buoy
##   WATCHING   it goes for the boat's lamp                 creep (that dims it); its eye is wide open to the burning light
##   CALLING    its call rings out and comes back off you   stand behind stone; a buoy singing nearby answers instead
##   RAGING     its eye is plated, it charges on sight      a buoy in its jaws chokes it; stone stuns it
##   HUNTING    up the throat, after the boat               dodge its rush; light in its eye; a buoy behind you
## The burning lamp held on its eye drives it off (not while RAGING). DeepRoad says where it may go (`bounds`), which form
## it has, and calls hunt() / climb() / sleep(). lead() moves it by hand (the ending).

signal struck(at: Vector2, hit_buoy: bool)

enum { ASLEEP, DRIFT, SEEK, WINDUP, LUNGE, RECOVER, GRAB, FLINCH, CLIMB, GONE, ROAR, CALL, DAZED, LED }
enum { LISTENING, WATCHING, CALLING, RAGING, HUNTING }
const NAMES := ["LISTENING", "WATCHING", "CALLING", "RAGING", "HUNTING"]
const TIPS := [["IT GOES FOR ANY SOUND.", "CREEP, OR SEND A BUOY AWAY"], ["IT GOES FOR YOUR LAMP.", "CREEP TO DIM IT"], ["ITS CALL FINDS YOU.", "HIDE BEHIND STONE, OR SEND A BUOY"], ["LIGHT CAN'T HURT IT NOW.", "FEED IT A BUOY, OR LET IT HIT STONE"], ["DODGE WHEN IT RUSHES.", "BURN ITS EYE, DROP BUOYS"]]
const COLORS := [Color(1.0, 0.72, 0.32), Color(0.8, 0.86, 1.0), Color(0.3, 0.95, 1.0), Color(1.0, 0.24, 0.16), Color(1.0, 0.45, 0.2)]
const FIRST := ["It's listening. Creep, and it doesn't know I'm here.", "It's stopped listening. It's looking. For the lamp. Creeping keeps it low.", "It's calling out, and it hears it come back off me. Stone. Get behind stone.", "It's shut something down over its eye. Light's no good now. ...Let's see it swallow a buoy.", "Here it comes!"]
const HEAD := preload("res://Assets/Planet2/lev_head.png")
const JAW := preload("res://Assets/Planet2/lev_jaw.png")
const CLAW := preload("res://Assets/Planet2/lev_claw.png")
const FIN := preload("res://Assets/Planet2/lev_fin.png")
const HIDE := preload("res://Assets/Planet2/lev_body.png")
const SPOTS := preload("res://Assets/Planet2/lev_body_glow.png")
const SC := 4.0
const JOINT := Vector2(8, 42)      # of the head's picture, on its neck
const EYE := Vector2(49, -11)      # from the neck, in art px, facing right
const MOUTH := Vector2(94, 6)
const GRIP := Vector2(122, 5)      # where the sickles hold what they catch
const LINKS := 33
const LINK := 80.0
const GRIT := 1.05                 # seconds of burning light it takes at first
const CRUSH := 3.0                 # seconds it holds the boat before it closes
const HUNGER := 11.0               # seconds without a strike before it comes for the boat, heard or not
const CALL_EVERY := 3.4
const CALL_FAST := 1250.0

var state := ASLEEP
var form := LISTENING
var t := 0.0
var head := PI                     # the way it swims
var roll := -1.0                   # 1 its back up when it faces right, -1 when it faces left; eased
var spd := 0.0
var vel := Vector2.ZERO
var bounds := Rect2()
var sub: SeaSub
var road: DeepRoad
var goal := Vector2.ZERO           # what it goes for
var sure := false                  # it has the boat now, and doesn't only remember where it was
var goal_kind := ""                # "sub", "buoy" (or anything that calls as loud), "hum"
var post := Vector2.ZERO           # where it drifts to when it finds nothing
var burn := 0.0                    # how much light its eye has had (0..1)
var grit := GRIT
var lid := 0.0                     # how far its eye is open
var glare := 0.0                   # about to strike
var gape := 0.2                    # its jaws and sickles: 0 shut .. 1 wide
var wait := 0.0
var clock := 0.0
var speed_up := 165.0
var rush := 0.0                    # HUNTING: a burst of speed, for this long
var rush_in := 6.0
var ring := -1.0                   # its call, how far out it has got
var ring_at := Vector2.ZERO
var call_in := 2.5
var temper := 0                    # RAGING: charges into stone it has left in it
var choke := 0.0                   # a buoy singing inside it
var clear := false                 # (in a lunge) its mouth has been in open water
var voice: AudioStreamPlayer        # its one throat: a roar is never laid over another (see cry)
var voice_db := -60.0
var voice_rank := 0
var voice_left := 0.0
var growl_in := 0.0
var far_in := 8.0
var hunger := HUNGER
var hum_rest := 0.0                # it has had enough of the lit eyes for now
var strikes := 0                   # how many more times it strikes before it has to draw breath
var told := {}
var pts := PackedVector2Array()
var rolls := PackedFloat32Array()
var body: Node2D
var glow: Node2D
var front: Node2D
var lamp: PointLight2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 0
	z_as_relative = false
	body = Node2D.new()
	body.draw.connect(draw_body)
	add_child(body)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	front = Node2D.new()
	front.z_index = 3
	front.z_as_relative = false
	front.draw.connect(draw_front)
	add_child(front)
	lamp = TimeOfDay.glow_light(Color.WHITE, 900.0)
	lamp.enabled = false
	add_child(lamp)
	voice = AudioStreamPlayer.new()
	add_child(voice)
	lay(Vector2.ZERO, PI)
	visible = false

## Straightens it out behind p.
func lay(p: Vector2, way: float) -> void:
	global_position = p
	head = way
	roll = 1.0 if cos(way) >= 0.0 else -1.0
	pts.resize(LINKS)
	rolls.resize(LINKS)
	for i in LINKS:
		pts[i] = p - Vector2.from_angle(way) * LINK * i
		rolls[i] = roll

func local(p: Vector2) -> Vector2:                    # from art px round its neck to the world
	return global_position + (Vector2(p.x, p.y * roll) * SC).rotated(head)

func eye() -> Vector2: return local(EYE)
func mouth() -> Vector2: return local(MOUTH)
func grip() -> Vector2: return local(GRIP)

func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line, true)

## It gives voice, with a recorded sound: from `from` seconds, for `length`. What matters less than what it is already
## roaring is let go. Quieter with distance, and under the narrator.
func cry(n: String, db: float, rank: int, from := 0.0, length := 0.0, pitch := 1.0) -> void:
	if voice.playing and rank < voice_rank: return
	voice.stream = Sfx.file(n)
	voice.pitch_scale = pitch * randf_range(0.95, 1.05)
	voice_db = db
	voice_rank = rank
	voice_left = length if length > 0.0 else 99.0
	voice_step(0.0)
	voice.play(from)

func voice_step(delta: float) -> void:
	voice_left -= delta
	growl_in -= delta
	if voice_left <= -0.4: voice.stop()
	var far := 0.0 if state == LED or sub == null else clampf((mouth().distance_to(sub.global_position) - 500.0) / 3000.0, 0.0, 1.0)
	var n := get_tree().get_first_node_in_group("narrator") as AudioStreamPlayer
	voice.volume_db = voice_db - 16.0 * far - (7.0 if n and n.playing else 0.0) + minf(voice_left, 0.0) * 100.0

func _process(delta: float) -> void:
	if voice.playing or growl_in > 0.0: voice_step(delta)

func to(s: int) -> void:
	state = s
	t = 0.0

## Lets it loose at p.
func hunt(p: Vector2, where: Rect2, how := LISTENING) -> void:
	lay(p, 0.0 if sub and sub.global_position.x > p.x else PI)
	bounds = where
	vel = Vector2.ZERO
	spd = 0.0
	burn = 0.0
	grit = GRIT
	gape = 0.2
	glare = 0.0
	ring = -1.0
	choke = 0.0
	post = where.get_center()
	visible = true
	wait = 1.0
	hunger = HUNGER
	hum_rest = 0.0
	become(how)

## Changes its form: it stops, and screams.
func become(how: int) -> void:
	form = how
	temper = 3
	burn = 0.0
	call_in = 1.2
	goal_kind = ""
	to(ROAR)
	if how == RAGING: cry("epic_roar", -7.0, 4, 0.0, 0.0, 0.92)
	else: cry("dragon_roar", -3.0, 3, 0.3, 4.6, 0.8)
	if sub: sub.shake = maxf(sub.shake, 0.5)
	if not told.has("form%d" % how) and how != HUNTING:
		told["form%d" % how] = true
		get_tree().create_timer(1.4, false).timeout.connect(func() -> void: if form == how and state != ASLEEP: MiningState.say(self, FIRST[how], true))

## After the boat, up the throat.
func climb(p: Vector2) -> void:
	hunt(p, Rect2(p.x - 100.0, -9999, 200, 99999), HUNTING)
	lay(p, -PI / 2.0)
	rush_in = 2.6
	wait = 0.0
	to(CLIMB)
	cry("epic_roar", -6.0, 4, 0.0, 0.0, 0.85)

func sleep() -> void:
	to(ASLEEP)
	visible = false
	lamp.enabled = false

## Whether there is nothing but water between it and p.
func sees(p: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(p, eye(), 1, [sub.get_rid(), sub.player.get_rid()] if sub.player else [sub.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func loudest(far: float) -> Array:
	var best := far
	var out := []
	for b: Node2D in get_tree().get_nodes_in_group("buoys"):
		var d := b.global_position.distance_to(global_position)
		if d < best and bounds.grow(900.0).has_point(b.global_position):
			best = d
			out = [b.global_position, "buoy"]
	return out

## What it finds, in the form it is in: [where, what], or nothing.
func listen() -> Array:
	var calls := road.calling()                         # a horn, or something that has been woken: over everything
	if not calls.is_empty(): return [calls[0], "buoy"]
	var here := sub.global_position
	var ds := here.distance_to(mouth())
	var hid := road.hidden(here)
	match form:
		LISTENING:
			var b := loudest(3400.0)
			if not b.is_empty(): return b
			if sub.piloted and ds < sub.noise * (0.35 if hid else 1.4): return [here, "sub"]
		WATCHING:
			if sub.piloted and not hid and ds < (2900.0 if sub.burning and not sub.spent else (450.0 if sub.quiet else 2200.0)) and sees(here): return [here, "sub"]
			var b := loudest(2400.0)                      # (they glow, a little)
			if not b.is_empty(): return b
		CALLING:
			if sub.piloted and not hid and ds < sub.noise * 0.5: return [here, "sub"]
		RAGING:
			var b := loudest(minf(ds, 1500.0) if not hid else 3000.0)
			if not b.is_empty(): return b
			if sub.piloted and not hid and ds < 5200.0: return [here, "sub"]
	if form != RAGING and hum_rest <= 0.0: for r in road.humming(): if r.distance_to(global_position) < 5000.0: return [r, "hum"]
	return []

func in_stone(p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	q.exclude = [sub.get_rid(), sub.player.get_rid()] if sub.player else [sub.get_rid()]
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()

func _physics_process(delta: float) -> void:
	if state == ASLEEP or sub == null: return
	clock += delta
	if state == LED:
		follow(delta)
		return
	t += delta
	choke = maxf(choke - delta, 0.0)
	hum_rest -= delta
	hunger = HUNGER if state in [WINDUP, LUNGE, GRAB, FLINCH, DAZED] else hunger - delta
	# the light in its eye
	var seen := lid > 0.45 and state != FLINCH and state != GONE and sub.burns(eye(), 0.09 if state != CLIMB else 0.12, 1100.0)
	burn = clampf(burn + delta * (1.5 if state in [GRAB, DAZED] or form == WATCHING else 1.0) / grit if seen else burn - delta * 0.35, 0.0, 1.0)
	if burn >= 1.0:
		burn = 0.0
		grit = minf(grit + 0.25, 2.1)
		if state == GRAB:
			sub.held = false
			sub.safe = maxf(sub.safe, 3.0)                    # earned: time to get away
		Sfx.play(self, TritusSfx.sound("shriek"), -7.0)
		if state == CLIMB:
			spd = -520.0
			rush = 0.0
			rush_in = 5.0
			wait = 1.7
		else:
			post = away()
			to(FLINCH)
		once("burnt", "It can't stand the light! In the eye, and hold it there.")
	var open: float = [0.6, 1.0, 0.7, 0.0, 1.0][form]
	match state:
		ROAR:
			spd = move_toward(spd, 40.0, delta * 700.0)
			head += sin(clock * 9.0) * delta * 0.5
			gape = move_toward(gape, 1.0, delta * 4.0)
			glare = move_toward(glare, 1.0, delta * 3.0)
			if t > 1.0:
				wait = 0.2
				to(DRIFT)
		DRIFT:
			wait -= delta
			far_in -= delta
			if far_in <= 0.0:                                    # out there somewhere, in the dark
				far_in = randf_range(13.0, 22.0)
				cry("deep_roar", -9.0, 0, 0.6, 0.0, 0.7)
			glare = move_toward(glare, 0.0, delta * 1.5)
			gape = move_toward(gape, 0.18 + 0.1 * sin(clock * 1.3), delta)
			if post.distance_to(global_position) < 260.0: post = somewhere()
			swim(post, 330.0, 1.5, delta)
			if form == CALLING:
				call_in -= delta
				if call_in <= 0.0 and ring < 0.0: to(CALL)
			if wait <= 0.0 and state == DRIFT: hear()
		CALL:
			spd = move_toward(spd, 30.0, delta * 500.0)
			gape = move_toward(gape, 0.8, delta * 3.0)
			if t > 0.6 and ring < 0.0:
				ring = 0.0
				ring_at = mouth()
				call_in = CALL_EVERY
				Sfx.play(self, TritusSfx.sound("ping"), -5.0)
			if t > 1.0: to(DRIFT)
		SEEK:
			if wait <= 0.0:
				wait = 0.25
				hear()
			wait -= delta
			if state == SEEK:
				var d := mouth().distance_to(goal)
				gape = move_toward(gape, 0.4, delta)
				if goal_kind == "hum":                       # it winds itself round what is lit, and smothers it
					var off := global_position - goal
					swim(goal + off.rotated(0.7 * signf(roll)).limit_length(1.0) * 330.0 if off.length() < 520.0 else goal, 300.0, 2.2, delta)
				else:
					swim(goal, (620.0 if form == RAGING else 500.0) if goal_kind == "buoy" else [450.0, 490.0, 490.0, 600.0, 400.0][form], 2.7, delta)
					var aimed := absf(angle_difference(head, (goal - global_position).angle())) < 0.75
					if d < (720.0 if form == RAGING else 540.0) and aimed:
						strikes = [1, 1, 1, 2, 0][form]
						to(WINDUP)
						cry("monster_growl", -4.0, 2, 0.1, 1.2, 0.95 if form == RAGING else 0.75)
				if t > 6.0 and goal_kind == "hum":
					hum_rest = 13.0
					give_up()
				elif t > 20.0 and goal_kind != "buoy": give_up()
		WINDUP:                                              # it rears back, everything open
			spd = move_toward(spd, -110.0, delta * 1500.0)
			glare = move_toward(glare, 1.0, delta * 3.2)
			gape = move_toward(gape, 1.0, delta * 3.0)
			var set_for := 0.6 if form == RAGING else 0.7
			if goal_kind == "sub" and sure and t < set_for - 0.28: goal = sub.global_position
			elif goal_kind == "buoy":                          # it follows the song until it goes: a buoy on its way isn't where it was
				for b: Node2D in get_tree().get_nodes_in_group("buoys"): if b.global_position.distance_to(goal) < 260.0: goal = b.global_position
			head = rotate_toward(head, (goal - global_position).angle(), delta * 5.0)
			if t > set_for:
				spd = 1450.0 if form == RAGING else 1180.0
				clear = false
				to(LUNGE)
				Sfx.play_part(self, "wave", -8.0, 0.0, 1.2, 0.5)
		LUNGE: lunge_step()
		RECOVER:
			spd = move_toward(spd, 60.0, delta * 1500.0)
			glare = move_toward(glare, 0.0, delta * 1.5)
			gape = move_toward(gape, 0.2, delta * 1.4)
			var d := sub.global_position.distance_to(mouth())
			if strikes > 0 and goal_kind == "sub" and sub.piloted and sub.safe <= 0.0 and not road.hidden(sub.global_position) and d < 1100.0:
				head = rotate_toward(head, (sub.global_position - global_position).angle(), delta * 4.5)     # missed: round it comes, and again
				if t > 0.4 and absf(angle_difference(head, (sub.global_position - global_position).angle())) < 0.7:
					strikes -= 1
					sure = true
					goal = sub.global_position
					to(WINDUP)
			elif t > (0.5 if form == RAGING else 0.7):
				wait = 0.0
				post = near_boat()
				to(DRIFT)
		DAZED:
			open = 0.8
			spd = move_toward(spd, 0.0, delta * 1200.0)
			head += sin(clock * 2.0) * delta * 0.25
			gape = move_toward(gape, 0.55 + 0.2 * sin(clock * 5.0), delta * 2.0)
			glare = 0.0
			if t > 3.2:
				if temper <= 0:
					road.calmed()
					if state == DAZED: become(LISTENING)
				else:
					wait = 0.0
					to(DRIFT)
		GRAB:
			open = 1.0
			glare = 1.0
			gape = move_toward(gape, 0.16, delta * 6.0)
			spd = move_toward(spd, 90.0, delta * 1500.0)
			head += (sin(clock * 6.0) * 1.1 + sin(clock * 11.0) * 0.6) * delta             # shaking it
			sub.velocity = Vector2.ZERO
			sub.move_and_collide((grip() + Vector2(randf_range(-2, 2), randf_range(-2, 2)) - sub.global_position) * (1.0 - exp(-12.0 * delta)))          # (never into the stone)
			sub.shake = maxf(sub.shake, 0.3)
			if t > CRUSH:
				sub.held = false
				sub.hurt(global_position)
				road.check()
				to(RECOVER)
		FLINCH:
			open = 0.0
			glare = move_toward(glare, 0.0, delta * 4.0)
			gape = move_toward(gape, 0.0, delta * 4.0)
			swim(post, 720.0, 4.5, delta)
			if t > 1.9 or post.distance_to(global_position) < 300.0:
				wait = 1.7
				call_in = maxf(call_in, 3.0)
				post = near_boat()
				to(DRIFT)
		GONE:
			open = 0.3
			swim(global_position + Vector2(-300.0 if t < 1.2 else 60.0, 900), 520.0, 3.0, delta)
		CLIMB: open = climb_step(delta)
	if state == GRAB and form == RAGING: open = 1.0                                     # it has to look at what it holds
	lid = move_toward(lid, open, delta * (3.0 if open > 0.0 else 9.0))
	ring_step(delta)
	vel = Vector2.from_angle(head) * spd
	global_position += vel * delta
	follow(delta)

func away() -> Vector2:                               # a far corner of its waters
	var best := bounds.get_center()
	for k in 6:
		var p := bounds.position + Vector2(randf(), randf()) * bounds.size
		if p.distance_to(sub.global_position) > best.distance_to(sub.global_position): best = p
	return best

## Where it wanders: round the boat, now and then off somewhere else.
func somewhere() -> Vector2:
	var p := bounds.position + Vector2(randf(), randf()) * bounds.size
	return p if randf() < 0.12 else near_boat()

## It is never far off: it knows about where the boat is, only not quite.
func near_boat() -> Vector2:
	return (sub.global_position + Vector2.from_angle(randf() * TAU) * randf_range(350.0, 750.0)).clamp(bounds.position, bounds.end)

## Turns toward p and swims, in long strokes. It can't turn on the spot.
func swim(p: Vector2, fast: float, turn: float, delta: float) -> void:
	if state != FLINCH and not bounds.grow(380.0).has_point(global_position): p = bounds.get_center()
	var off := angle_difference(head, (p - global_position).angle())
	head = wrapf(head + clampf(off * 3.0, -turn, turn) * delta + sin(clock * 1.9) * 0.22 * delta, -PI, PI)
	spd = move_toward(spd, fast * lerpf(1.0, 0.5, clampf(absf(off) / 1.6, 0.0, 1.0)) * (0.88 + 0.12 * sin(clock * 2.6)), delta * 520.0)

func hear() -> void:
	var h := listen()
	if (h.is_empty() or h[1] == "hum") and hunger <= 0.0 and form != RAGING and (state == DRIFT or goal_kind == "hum") and sub.piloted and not road.hidden(sub.global_position):
		hum_rest = 8.0
		hunger = HUNGER                                      # to where the boat is now: whoever creeps away from there is missed
		goal = sub.global_position
		goal_kind = "sub"
		sure = false
		to(SEEK)
		wait = 0.5
		cry("dragon_roar", -5.0, 1, 1.0, 2.2, 0.7)
		once("smell", "It's turned. It's coming HERE. Move, quietly, move!")
		return
	sure = not h.is_empty() and h[1] == "sub"
	if h.is_empty():
		if state == SEEK and goal_kind == "sub" and t < 12.0 and mouth().distance_to(goal) > 260.0: return       # to where it had it last
		if state == SEEK and not (form == CALLING and goal_kind == "sub" and t < 4.0): give_up()
		return
	goal = h[0]
	if goal_kind != h[1] and state == SEEK: t = 0.0
	goal_kind = h[1]
	if state != SEEK:
		to(SEEK)
		if goal_kind == "sub" and growl_in <= 0.0:                # it has found the boat
			growl_in = 5.0
			cry("dragon_roar", -7.0, 1, 1.0, 1.9, 0.75)

func give_up() -> void:
	post = somewhere()
	wait = 0.2
	to(DRIFT)

## Its call going out. What it touches, with no stone between, it knows of; a buoy near the boat answers louder.
func ring_step(delta: float) -> void:
	if ring < 0.0: return
	var was := ring
	ring += CALL_FAST * delta
	if ring > 3000.0: ring = -1.0
	var d := sub.global_position.distance_to(ring_at)
	if not sub.piloted or d < was or d > was + CALL_FAST * delta or form != CALLING or state in [GRAB, LUNGE, FLINCH, ASLEEP]: return
	var q := PhysicsRayQueryParameters2D.create(sub.global_position, ring_at, 1, [sub.get_rid(), sub.player.get_rid()])
	if road.hidden(sub.global_position) or not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		once("missed", "It went right over me. Stone stops it.")
		return
	for b: Node2D in get_tree().get_nodes_in_group("buoys"): if b.global_position.distance_to(sub.global_position) < 1100.0:
		goal = b.global_position
		goal_kind = "buoy"
		to(SEEK)
		wait = 0.6
		once("jammed", "The buoy answered it! It's going for that instead.")
		return
	goal = sub.global_position
	goal_kind = "sub"
	sure = true
	sub.pinged = 1.0
	Sfx.play(self, TritusSfx.sound("tick"), -2.0)
	to(SEEK)
	wait = 0.4

func lunge_step() -> void:
	gape = move_toward(gape, 0.95, 0.1)
	var m := mouth()
	if sub.safe <= 0.0 and sub.piloted and minf(m.distance_to(sub.global_position), grip().distance_to(sub.global_position)) < 160.0 and not road.hidden(sub.global_position):
		to(GRAB)
		sub.held = true
		once("held", "It's got us! Its eye - the lamp, NOW!")
		Sfx.play(self, TritusSfx.bite(), -4.0)
		cry("dragon_roar", -3.0, 4, 1.6, 2.8, 1.0)
		return
	for b: Node2D in get_tree().get_nodes_in_group("buoys"): if minf(m.distance_to(b.global_position), grip().distance_to(b.global_position)) < 180.0:
		struck.emit(b.global_position, true)
		Puff.burst(road, b.global_position, Vector2(10, 10), 18, Color(1.0, 0.8, 0.45), 0.8, Vector2(60, 220), 180.0, 0.0, Vector2(3, 7), 0.8)
		b.queue_free()
		Sfx.play(self, TritusSfx.bite(), -4.0)
		if road.by_slab(b.global_position): break             # its own weight carries it on, into the stone
		if form == RAGING:
			temper = 0
			choke = 3.6
			once("choke", "It swallowed it. It's singing inside it!")
			to(DAZED)
		else:
			spd *= 0.3
			to(RECOVER)
		return
	var stone := in_stone(m)
	if not stone: clear = true
	elif clear:
		road.rammed(m)
		Sfx.play(self, Sfx.boom(), -12.0)
		Sfx.play_part(self, "sand", 0.0, 0.9, 2.2, 0.7)            # grit, coming down
		sub.shake = maxf(sub.shake, clampf(1.2 - m.distance_to(sub.global_position) / 1600.0, 0.0, 0.9))
		Puff.burst(road, m, Vector2(30, 60), 34, Color8(120, 128, 140), 1.4, Vector2(60, 300), 180.0, 200.0, Vector2(4, 12), 0.9)
		spd = -160.0
		if form == RAGING:
			temper -= 1
			to(DAZED)
		else: to(RECOVER)
		return
	if t > (0.85 if form == RAGING else 0.66): to(RECOVER)

## Up the throat behind the boat, never stopping for long.
func climb_step(delta: float) -> float:
	wait -= delta
	var m := mouth()
	gape = move_toward(gape, 0.95 if rush > 0.0 or glare > 0.8 else 0.5, delta * 3.0)
	var mid := road.CHIMNEY.get_center().x
	var prey: Node2D = null
	for b: Node2D in get_tree().get_nodes_in_group("buoys"): if absf(b.global_position.y - m.y) < 900.0: prey = b
	var top := road.ceiling_for(m.y)                     # a gate that has shut in its face
	if wait > 0.0:                                       # burnt, or fed
		spd = move_toward(spd, 0.0, delta * 520.0)
		glare = move_toward(glare, 0.0, delta * 2.0)
		return 0.15
	if prey:                                             # it can't leave it be
		glare = move_toward(glare, 0.5, delta)
		swim_free(prey.global_position, 260.0, 3.0, delta)
		if m.distance_to(prey.global_position) < 150.0:
			prey.queue_free()
			Sfx.play(self, TritusSfx.bite(), -5.0)
			wait = 1.3
		return 1.0
	speed_up = minf(speed_up + delta * 4.0, 345.0)
	var gap := m.y - sub.global_position.y
	rush_in -= delta
	rush = maxf(rush - delta, 0.0)
	if rush_in < 0.9 and rush_in + delta >= 0.9 and gap < 1300.0: cry("epic_roar", -9.0, 3, 0.2, 1.7, 1.05)
	glare = move_toward(glare, 1.0 if rush > 0.0 or rush_in < 0.9 else 0.2, delta * 3.0)
	if rush_in <= 0.0:
		rush_in = randf_range(3.2, 4.6)
		if gap > 150.0: rush = 1.1
	var fast := speed_up + clampf((gap - 260.0) * 1.1, 0.0, 620.0) + (500.0 if rush > 0.0 else 0.0)          # it never drops far behind
	var way := sub.global_position.x if rush > 0.3 or rush_in < 0.9 else mid + sin(clock * 0.9) * 330.0
	if top > -9000.0 and m.y - top < 900.0: way = mid              # the gate's gap is in the middle
	if m.y - 40.0 < top + 70.0:
		spd = move_toward(spd, 0.0, delta * 4000.0)
		head = rotate_toward(head, -PI / 2.0, delta * 2.0)
		road.pound(delta)
	elif gap < -40.0:                                        # it is above the boat: it lets itself sink back
		spd = move_toward(spd, -170.0, delta * 900.0)
		head = rotate_toward(head, -PI / 2.0, delta * 2.0)
	else: swim_free(Vector2(way, global_position.y - 900.0), fast, 1.6, delta)
	if minf(m.distance_to(sub.global_position), grip().distance_to(sub.global_position)) < 135.0 and sub.safe <= 0.0:
		sub.hurt(m + Vector2(0, 200))
		road.check()
		Sfx.play(self, TritusSfx.bite(), -4.0)
		rush = 0.0
		wait = 1.6
		spd = -260.0
	return 1.0

## Through a gate: it doesn't stop for that.
func burst_out() -> void:
	spd = 700.0
	rush = 0.7
	rush_in = maxf(rush_in, 2.2)
	cry("epic_roar", -8.0, 4, 0.2, 1.6, 1.0)

func swim_free(p: Vector2, fast: float, turn: float, delta: float) -> void:
	var off := angle_difference(head, (p - global_position).angle())
	head = wrapf(head + clampf(off * 3.5, -turn, turn) * delta, -PI, PI)
	spd = move_toward(spd, fast, delta * 900.0)

## By hand: its neck at p, facing `way`. The rest of it follows.
func lead(p: Vector2, way: float) -> void:
	state = LED
	visible = true
	global_position = p
	head = way

## The body after the head.
func follow(delta: float) -> void:
	var c := cos(head)
	var side := signf(roll) if absf(c) < 0.2 else signf(c)
	roll = move_toward(roll, side if side != 0.0 else 1.0, delta * 4.0)
	pts[0] = global_position
	pts[1] = pts[1].lerp(pts[0] - Vector2.from_angle(head) * LINK, 1.0 - exp(-14.0 * delta))
	rolls[0] = roll
	for i in range(1, LINKS):
		pts[i] = pts[i - 1] + (pts[i] - pts[i - 1]).limit_length(LINK)
		if i > 1:                                             # it doesn't fold: each link bends only so far from the last
			var was := (pts[i - 2] - pts[i - 1]).angle()
			var now := (pts[i - 1] - pts[i]).angle()
			var bend := angle_difference(was, now)
			if absf(bend) > 0.42: pts[i] = pts[i - 1] - Vector2.from_angle(was + 0.42 * signf(bend)) * LINK
		rolls[i] = move_toward(rolls[i], rolls[i - 1], delta * 9.0)
	var from := road.view_point().distance_to(global_position)
	visible = from < 4300.0
	lamp.enabled = visible and from < 2000.0 and state != LED
	if not visible: return
	lamp.global_position = local(Vector2(40, 0))
	lamp.color = COLORS[form]
	lamp.energy = 0.9 + 0.8 * glare
	for n: Node2D in [body, front, glow]: n.queue_redraw()

# ---------------------------------------------------------------- how it looks
func hold(n: Node2D) -> void: n.draw_set_transform(Vector2.ZERO, head, Vector2(SC, SC * wide(roll)))

static func wide(r: float) -> float: return maxf(absf(r), 0.3) * (1.0 if r >= 0.0 else -1.0)

## A sickle, its root at `root` (art px round the neck), turned by a.
func claw(n: Node2D, root: Vector2, a: float, low: bool, tint: Color) -> void:
	var w := wide(roll)
	n.draw_set_transform_matrix(Transform2D(head, Vector2(SC, SC * w), 0.0, Vector2.ZERO) * Transform2D(-a if not low else a, root) * Transform2D(0.0, Vector2(1, -1 if low else 1), 0.0, Vector2.ZERO))
	n.draw_texture(CLAW, -Vector2(9, 46), tint)

func fin(n: Node2D, i: int, lag: float, tint: Color) -> void:
	var d := (pts[i - 1] - pts[i + 1]).normalized()
	n.draw_set_transform_matrix(Transform2D(d.angle(), Vector2(SC, SC * wide(rolls[i])), 0.0, wave(i) + d.orthogonal() * -44.0 * wide(rolls[i]) - global_position) * Transform2D(-0.35 + 0.45 * sin(clock * 2.6 + lag), Vector2.ZERO))
	n.draw_texture(FIN, -Vector2(64, 10), tint)

## Where link i is, with its swimming in it.
func wave(i: int) -> Vector2:
	var d := (pts[maxi(i - 1, 0)] - pts[mini(i + 1, LINKS - 1)]).normalized()
	return pts[i] + d.orthogonal() * sin(clock * 3.4 - i * 0.44) * 30.0 * smoothstep(0.0, 9.0, i) * clampf(0.4 + absf(spd) / 500.0, 0.4, 1.3)

func skin(n: Node2D, tex: Texture2D, tint: Color) -> void:
	var p := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var ix := PackedInt32Array()
	var mid := PackedVector2Array()
	for i in LINKS: mid.append(wave(i) - global_position)
	for i in LINKS:
		var d := (mid[maxi(i - 1, 0)] - mid[mini(i + 1, LINKS - 1)]).normalized()
		var up := d.orthogonal() * wide(rolls[i]) * SC
		p.append(mid[i] + up * 50.0)
		p.append(mid[i] - up * 38.0)
		var u := float(i) / (LINKS - 1)
		uv.append(Vector2(u, 0))
		uv.append(Vector2(u, 1))
		var c := tint
		if tex == SPOTS: c.a *= (0.35 + 0.65 * pow(0.5 + 0.5 * sin(clock * (9.0 if glare > 0.5 else 3.0) - i * 0.5), 2.0))
		col.append(c)
		col.append(c)
		if i > 0: ix.append_array([i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2 + 1, i * 2])
	RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), ix, p, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

func draw_body() -> void:
	var far := Color(0.5, 0.52, 0.62)
	fin(body, 5, 0.8, far)
	fin(body, 13, 2.0, far)
	claw(body, Vector2(70, -12), lerpf(0.0, 0.75, gape) + 0.1, false, far)
	claw(body, Vector2(64, 10), lerpf(-0.05, 0.75, gape) + 0.1, true, far)
	body.draw_set_transform(Vector2.ZERO)
	skin(body, HIDE, Color.WHITE)
	body.draw_set_transform_matrix(Transform2D(head, Vector2(SC, SC * wide(roll)), 0.0, Vector2.ZERO) * Transform2D(0.08 + 0.55 * gape, Vector2(42, 13)))
	body.draw_texture(JAW, -Vector2(8, 10))
	hold(body)
	body.draw_texture(HEAD, -JOINT)
	fin(body, 4, 0.0, Color.WHITE)
	fin(body, 12, 1.2, Color.WHITE)
	body.draw_set_transform(Vector2.ZERO)

func draw_front() -> void:                              # the near sickles, in front of what they hold
	claw(front, Vector2(66, -4), lerpf(-0.08, 0.85, gape), false, Color.WHITE)
	claw(front, Vector2(60, 18), lerpf(-0.12, 0.85, gape), true, Color.WHITE)
	front.draw_set_transform(Vector2.ZERO)

func draw_glow() -> void:
	var c: Color = COLORS[form]
	skin(glow, SPOTS, Color(c.lerp(Color.WHITE, 0.25), 0.9))
	if choke > 0.0:                                          # the buoy, singing on its way down
		var q := wave(2 + int((3.6 - choke) * 2.0)) - global_position
		glow.draw_texture_rect(LabArt.HALO, Rect2(q - Vector2(200, 200), Vector2(400, 400)), false, Color(1.0, 0.8, 0.4, 0.5 + 0.4 * sin(clock * 14.0)))
	hold(glow)
	var e := EYE
	var o := smoothstep(0.0, 1.0, lid) * (0.1 if fposmod(clock, 5.3) < 0.12 else 1.0)
	var white := c.lerp(Color(1.0, 0.3, 0.2), glare * 0.7).lerp(Color.WHITE, burn)
	if form == RAGING and o < 0.3:                             # the plate over it, with a line of red in it
		glow.draw_rect(Rect2(e.x - 9.0, e.y - 1.0, 18, 2), Color(1.0, 0.25, 0.15, 0.6 + 0.4 * sin(clock * 12.0)))
	for y in range(-7, 8):
		var w := roundf(9.0 * sqrt(maxf(1.0 - pow(y / 7.5, 2.0), 0.0)))
		if absf(y) > 7.0 * o: continue
		glow.draw_rect(Rect2(e.x - w, e.y + y, w * 2.0, 1), white if w > 0.0 else Color.TRANSPARENT)
	if o > 0.15:                                             # its pupil: a slit, turned to the boat
		var look := ((sub.global_position - eye()) / 420.0).limit_length(1.0).rotated(-head) * Vector2(4, 2.5)
		look.y *= signf(roll)
		var q := (e + look).round()
		for y in range(-5, 6): if absf(q.y + y - e.y) < 6.5 * o: glow.draw_rect(Rect2(q.x - (2.0 if absf(y) < 3 else 1.0), q.y + y, 4.0 if absf(y) < 3 else 2.0, 1), Color(0.05, 0.02, 0.05))
		glow.draw_rect(Rect2(q.x - 4.0, q.y - 4.0, 2, 2), Color(1, 1, 1, 0.9))
	for k in 3: glow.draw_rect(Rect2(6.0 + k * 7.0, -9.0, 1, 18), Color(c, 0.25 + 0.5 * glare + 0.2 * sin(clock * 3.0 - k)))      # its gills, lit from inside
	glow.draw_set_transform(Vector2.ZERO)
	var ec := eye() - global_position
	glow.draw_texture_rect(LabArt.HALO, Rect2(ec - Vector2(210, 170), Vector2(420, 340)), false, Color(white, (0.16 + 0.26 * glare + 0.35 * burn) * maxf(o, 0.3)))
	if burn > 0.05: for k in 24:                            # how nearly it has had enough
		if k / 24.0 < burn: glow.draw_rect(Rect2((ec + Vector2.from_angle(TAU * k / 24.0 - PI / 2.0) * 84.0).snapped(Vector2(4, 4)) - Vector2(4, 4), Vector2(8, 8)), Color(1, 1, 0.9, 0.95))
	if ring > 0.0:                                          # its call
		for j in 3:
			var r := ring - j * 46.0
			if r < 20.0: continue
			var n := mini(int(r / 9.0) + 12, 150)
			for k in n: glow.draw_rect(Rect2((ring_at - global_position + Vector2.from_angle(TAU * k / n) * r).snapped(Vector2(4, 4)), Vector2(8, 8) if j == 0 else Vector2(4, 4)), Color(COLORS[CALLING], (0.85 - j * 0.25) * (1.0 - ring / 3100.0)))
	if state == DAZED: for k in 5:                           # seeing stars
		var a := clock * 3.0 + TAU * k / 5.0
		glow.draw_rect(Rect2((local(Vector2(50, -34)) - global_position + Vector2(cos(a) * 110.0, sin(a) * 34.0)).snapped(Vector2(4, 4)), Vector2(12, 12)), Color(1.0, 0.95, 0.6, 0.9))
