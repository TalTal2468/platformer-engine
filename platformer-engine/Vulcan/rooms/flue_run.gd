class_name FlueRun extends VulcanRoom
## THE FLUE RUN: the drone's room. Q launches the remote from its dock; steer it with the movement keys,
## F lifts an ember out of the hopper or sets it in a kiln mouth. The wall between them has one flue in it,
## and two steam jets sweep the room in turn. Carry three embers through to the three mouths.

const DOCK := Vector2(110, -150)
const HOPPER := Vector2(240, -170)
const MOUTHS := [Vector2(770, -430), Vector2(770, -300), Vector2(770, -170)]
const FLUE_X := 470.0
const FLUE_Y := -290.0
const FLUE_HALF := 38.0
const JETS := [350.0, 620.0]
const JET_PERIOD := 2.4
const FLY := Rect2(70, -560, 770, 500)      # x, y, w, h the drone may fly in
const TITLE := "THE FLUE RUN"

var drone := Vector2.ZERO
var speed := Vector2.ZERO
var cargo := false
var filled := [false, false, false]

func _init():
	kind = 5

func title() -> String: return TITLE

func status() -> String:
	var n := 0
	for f in filled: if f: n += 1
	var s = "MOUTHS  %d OF 3" % n
	if cargo: s += "   /   EMBER ABOARD"
	return s

func change_focus():
	if flying:
		release()
		return
	if solved: return
	var p = world.p
	if p.is_dead or not p.is_on_floor() or not p.can_move: return
	flying = true
	parked = true
	speed = Vector2.ZERO
	drone = DOCK
	p.velocity = Vector2.ZERO
	p.can_move = false
	Sfx.play(self, preload("res://Assets/Sounds/drone_scan.wav"), -16)

func release():
	if not flying: return
	flying = false
	parked = false
	world.p.can_move = true
	world.p.velocity = Vector2.ZERO

func disengage():
	release()
	cargo = false
	drone = DOCK
	speed = Vector2.ZERO

func jet_on(i: int) -> bool:
	return fposmod(clock + i * JET_PERIOD * 0.5, JET_PERIOD) < JET_PERIOD * 0.45

func think(dt: float, p: Node) -> void:
	if not flying:
		if me.distance_to(to_global(DOCK)) < 130.0:
			world.prompt = "Q  /  LAUNCH THE DRONE"
		return
	var up = Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W)
	var down_key = Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)
	var dir = Vector2(Input.get_axis("left", "right"), float(down_key) - float(up))
	speed = speed.move_toward(dir.limit_length() * 330.0, dt * 1500.0)
	var target = (drone + speed * dt).clamp(Vector2(FLY.position.x, FLY.position.y), Vector2(FLY.end.x, FLY.end.y))
	if (drone.x < FLUE_X) != (target.x < FLUE_X) and absf(target.y - FLUE_Y) > FLUE_HALF:
		target.x = drone.x
		speed.x = 0.0
		world.prompt = "THE WALL   /   FLY THROUGH THE FLUE"
	drone = target
	for i in 2:
		if jet_on(i) and absf(drone.x - JETS[i]) < 24.0 and drone.y > -520.0:
			blown_back()
			return
	if down and not was_down:
		if not cargo and drone.distance_to(HOPPER) < 62.0:
			cargo = true
			Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -14)
		elif cargo:
			for i in 3:
				if filled[i] or drone.distance_to(MOUTHS[i]) > 62.0: continue
				filled[i] = true
				cargo = false
				Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -12)
				if filled[0] and filled[1] and filled[2]: solve("THE THREE MOUTHS ARE FED")
				break

func blown_back() -> void:
	drone = DOCK
	speed = Vector2.ZERO
	cargo = false
	world.tell("THE STEAM THROWS IT BACK   /   TIME THE JETS", 2.2)
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -18)

func _draw():
	art.c = self
	# the wall and its one flue
	art.block(Vector2(FLUE_X - 22, -620), Vector2(44, -620 - FLUE_Y - FLUE_HALF), ART.INK)
	art.block(Vector2(FLUE_X - 22, FLUE_Y + FLUE_HALF), Vector2(44, 0 - FLUE_Y - FLUE_HALF), ART.INK)
	art.block(Vector2(FLUE_X - 14, -620), Vector2(28, -620 - FLUE_Y - FLUE_HALF), ART.RUST)
	art.block(Vector2(FLUE_X - 14, FLUE_Y + FLUE_HALF), Vector2(28, 0 - FLUE_Y - FLUE_HALF), ART.RUST)
	art.label(Vector2(FLUE_X, FLUE_Y - 70), "FLUE", ART.BRASS, 18)
	# the hopper of embers
	art.block(HOPPER + Vector2(-46, -10), Vector2(92, 26), ART.INK)
	art.block(HOPPER + Vector2(-40, -6), Vector2(80, 16), ART.RUST)
	for side in [-1, 1]:
		art.line(HOPPER + Vector2(side * 30, 12), HOPPER + Vector2(side * 40, 70), ART.INK, 10)
	art.label(HOPPER + Vector2(0, -44), "EMBERS", ART.BRASS, 16)
	# the three kiln mouths
	for i in 3:
		var m = MOUTHS[i]
		art.block(m + Vector2(-40, -26), Vector2(80, 52), ART.INK)
		art.block(m + Vector2(-32, -18), Vector2(64, 36), ART.SLATE)
		art.label(m + Vector2(0, 46), ["UPPER", "MIDDLE", "LOWER"][i], ART.BRASS, 14)
	# the two steam nozzles
	for i in 2:
		art.block(Vector2(JETS[i] - 22, -20), Vector2(44, 20), ART.INK)
		art.block(Vector2(JETS[i] - 14, -30), Vector2(28, 12), ART.RUST)
		art.label(Vector2(JETS[i], 24), "STEAM", ART.BRASS, 14)
	# the dock the drone waits on
	art.block(DOCK + Vector2(-26, 12), Vector2(52, 16), ART.INK)
	art.block(DOCK + Vector2(-20, 14), Vector2(40, 8), ART.BRASS)
	art.label(DOCK + Vector2(0, 44), "DOCK", ART.BRASS, 14)

func draw_glow():
	art.c = glow
	# the steam
	for i in 2:
		if not jet_on(i): continue
		for k in 18:
			var y = -520 + k * 29
			var jitter = sin(clock * 9.0 + k * 1.3 + i) * 6.0
			art.block(Vector2(JETS[i] - 10 + jitter, y), Vector2(20, 22), Color("cfeee7aa"))
			art.block(Vector2(JETS[i] - 4 + jitter, y + 4), Vector2(8, 12), Color("ffffffff"))
	# the embers in the hopper
	for k in 4:
		var q = HOPPER + Vector2(-24 + k * 16, -12 + sin(clock * 3.0 + k) * 2.0)
		art.block(q, Vector2(8, 6), ART.HEAT if k % 2 == 0 else ART.FOIL)
	art.bloom(HOPPER + Vector2(0, -12), 44, Color("ff9a4a44"))
	# the filled mouths
	for i in 3:
		if filled[i]:
			art.bloom(MOUTHS[i], 54, Color("ffb34766"))
			art.block(MOUTHS[i] + Vector2(-24, -10), Vector2(48, 20), ART.HEAT)
	# the drone
	if not solved:
		art.bloom(drone, 60, Color("67ffff66"))
		if Field.active == "":
			glow.draw_texture_rect(PetDrone.STARTER, Rect2(drone - Vector2(30, 22), Vector2(60, 44)), false)
		else:
			DroneArt.paint(glow, drone, Field.active, Field.equipped_rank(Field.active), age, 2.0)
		if cargo:
			art.disk(drone + Vector2(0, 26), 10, ART.HEAT)
			art.disk(drone + Vector2(0, 26), 5, ART.FOIL)
		if flying:
			for i in 4:
				var u = Vector2.from_angle(PI * 0.5 * i)
				art.line(drone + u * 37, drone + u * 45, ART.WHITE, 4)
