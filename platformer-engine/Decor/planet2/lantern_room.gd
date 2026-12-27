class_name LanternRoom extends Node2D
## The lantern room: an old lamp still throws a beam along the floor. Three great eyes in the walls open for light, and
## all three have to see it at once. The lens pods (LensPod, children of this node: move them in the editor) send the
## beam up and let it through as well; two mirrors turn at their cranks (F). When all three eyes are open, so is the
## door.
## Light goes on a grid of right angles: cast() follows it.

signal solved_now

const FLOOR := 3320.0
const ROOF := 2984.0
const LAMP := Vector2(16424, FLOOR - 25.0)
const COLUMNS := [16740.0, 17070.0]                    # under the first eye; under the first mirror
const HIGH := FLOOR - 240.0
const SHELF := FLOOR - 170.0
const WEST := 16340.0
const EAST := 17560.0
const LIGHT := Color(0.98, 1.0, 0.82)
## The eyes: in the ceiling over the first column, in the west wall, in the east wall.
const EYES := [Vector2(16740, ROOF + 22.0), Vector2(WEST + 26.0, HIGH), Vector2(EAST - 26.0, SHELF)]
## The mirrors: where, and which way they lean at first. true "/", false "\". The last one is fixed.
const MIRRORS := [Vector2(17070, HIGH), Vector2(17310, FLOOR - 25.0), Vector2(17310, SHELF)]
const CRANKS := [16492.0, 17230.0]                     # the first turns mirror 0, the second mirror 1
const RESET_X := 16556.0
const RAIL := Vector2(16650, 17262)                    # how far the pods' middles go
const SILL := Rect2(17400, FLOOR - 60.0, 24, 60)       # what stops the beam going straight on

var lean := [true, false, true]
var turn := [0.0, 1.0, 0.0]                            # eased: 0 "/", 1 "\"
var open_eyes := [0.0, 0.0, 0.0]
var seen := [false, false, false]
var beams: Array[PackedVector2Array] = []
var pods: Array[LensPod] = []
var solved := false
var hold := 0.0
var clock := 0.0
var step := 0.0
var key_was_down := true
var lab: SeaLab
var prompt: WallSign
var glow: Node2D
var lamps: Array[PointLight2D] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for c in get_children(): if c is LensPod:
		pods.append(c)
		c.marks = PackedFloat32Array(COLUMNS)
		c.rail = RAIL
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.z_index = 3
	glow.z_as_relative = false
	glow.draw.connect(draw_glow)
	add_child(glow)
	var body := StaticBody2D.new()
	body.collision_layer = 255
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = SILL.size
	c.shape = s
	c.position = SILL.get_center()
	body.add_child(c)
	add_child(body)
	for i in 4:                                        # the light the beam gives off where it lands
		var l := TimeOfDay.glow_light(Color(0.92, 1.0, 0.8), 230.0)
		l.enabled = false
		add_child(l)
		lamps.append(l)
	prompt = MiningState.prompt(self, "F - CALL THE LENSES BACK", NodePath(""), SeaLab.GLOW)
	prompt.material = m

func _physics_process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	if absf(lab.ocean.player.global_position.x - 16950.0) > 1600.0 or lab.ocean.player.global_position.y < 2900.0: return
	cast()
	for i in 3:
		if seen[i] and open_eyes[i] == 0.0: Sfx.play(self, TritusSfx.sound("creak"), -13.0)
		open_eyes[i] = move_toward(open_eyes[i], 1.0 if seen[i] or solved else 0.0, delta * (1.4 if seen[i] else 0.9))
	if solved: return
	hold = hold + delta if seen[0] and seen[1] and seen[2] else 0.0
	if hold > 1.2: solve()

func solve() -> void:
	solved = true
	for p in pods: p.locked = true
	Sfx.play(self, Sfx.alien(), -10.0)
	MiningState.say(self, "They're open. All three... and they're looking at me.")
	solved_now.emit()

## Follows the light from the lamp: a list of stretches, and which eyes it ends in.
func cast() -> void:
	beams.clear()
	seen = [false, false, false]
	for p in pods: p.lit = false
	var todo: Array = [[LAMP, Vector2.RIGHT]]
	var n := 0
	while not todo.is_empty() and n < 24:
		n += 1
		var ray: Array = todo.pop_back()
		var at: Vector2 = ray[0]
		var way: Vector2 = ray[1]
		var end := at
		if way.x > 0.0: end.x = EAST
		elif way.x < 0.0: end.x = WEST
		elif way.y < 0.0: end.y = ROOF
		else: end.y = FLOOR
		var dist := at.distance_to(end)
		var hit := ""
		var what := -1
		if way == Vector2.RIGHT and at.y > SILL.position.y and at.x < SILL.position.x and SILL.position.x - at.x < dist: dist = SILL.position.x - at.x
		for i in pods.size():
			var d := pods[i].global_position - at
			var along := d.dot(way)
			if along > 2.0 and along < dist and absf(d.dot(way.orthogonal())) < (24.0 if way.x != 0.0 else 12.0):
				dist = along
				hit = "pod"
				what = i
		for i in 3:
			var d: Vector2 = MIRRORS[i] - at
			var along := d.dot(way)
			if along > 2.0 and along < dist and absf(d.dot(way.orthogonal())) < 11.0:
				dist = along
				hit = "mirror"
				what = i
		for i in 3:
			var d: Vector2 = EYES[i] - at
			var along := d.dot(way)
			if along > 2.0 and along <= dist and absf(d.dot(way.orthogonal())) < 14.0:
				dist = along
				hit = "eye"
				what = i
		var to := at + way * dist
		beams.append(PackedVector2Array([at, to]))
		match hit:
			"eye": seen[what] = true
			"pod":
				pods[what].lit = true
				if way.x != 0.0:
					todo.append([to, way])                 # on through, and up
					todo.append([Vector2(pods[what].global_position.x, to.y), Vector2.UP])
			"mirror": todo.append([MIRRORS[what], Vector2(-way.y, -way.x) if lean[what] else Vector2(way.y, way.x)])

func _process(delta: float) -> void:
	if lab == null: lab = find_lab()
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	visible = absf(pl.global_position.x - 16950.0) < 1500.0 and pl.global_position.y > 2900.0
	for l in lamps: l.enabled = false
	if not visible: return
	clock += delta
	for i in 3: turn[i] = move_toward(turn[i], 0.0 if lean[i] else 1.0, delta * 3.0)
	for i in mini(beams.size(), lamps.size()):
		lamps[i].enabled = true
		lamps[i].position = beams[i][1]
		lamps[i].energy = 0.55 + 0.04 * sin(clock * 19.0 + i)
	var me := pl.global_position
	var at := ""
	var x := 0.0
	if not solved and pl.can_move and not pl.is_dead and absf(me.y - FLOOR) < 60.0:
		for i in 2: if absf(me.x - CRANKS[i]) < 30.0:
			at = str(i)
			x = CRANKS[i]
		if absf(me.x - RESET_X) < 28.0:
			at = "reset"
			x = RESET_X
	if at != "":
		var words := "F - CALL THE LENSES BACK" if at == "reset" else "F - TURN THE MIRROR"
		if prompt.text != words: prompt.text = words
		prompt.global_position = Vector2(x - 100.0, FLOOR - 128.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at != "" else 0.0, delta * 7.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at != "":
		Sfx.play(self, TritusSfx.sound("crank"), -10.0)
		if at == "reset": for p in pods: p.reset_box()
		else: lean[int(at)] = not lean[int(at)]
	key_was_down = down
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()

func find_lab() -> SeaLab:
	var n := get_parent()
	while n and not n is SeaLab: n = n.get_parent()
	return n as SeaLab

# ---------------------------------------------------------------- painted once
func _draw() -> void:
	var tone := 0.72
	# the lamp, on its stand
	LabArt.box(self, Rect2(LAMP.x - 34.0, FLOOR - 6.0, 44, 6), SeaLab.EDGE)
	LabArt.box(self, Rect2(LAMP.x - 26.0, FLOOR - 46.0, 26, 40), SeaLab.EDGE)
	LabArt.box(self, Rect2(LAMP.x - 24.0, FLOOR - 44.0, 20, 36), LabArt.shade_of(SeaLab.HULL, tone))
	LabArt.box(self, Rect2(LAMP.x - 24.0, FLOOR - 44.0, 20, 2), LabArt.shade_of(SeaLab.PALE, tone))
	LabArt.box(self, Rect2(LAMP.x - 4.0, FLOOR - 36.0, 10, 22), SeaLab.EDGE)
	for k in 3: LabArt.box(self, Rect2(LAMP.x - 22.0, FLOOR - 18.0 + k * 4.0, 16, 2), SeaLab.EDGE)
	# the sill
	LabArt.deck(self, SILL, tone)
	# cranks, each with a cable up the wall to its mirror
	for i in 2:
		var x: float = CRANKS[i]
		var to: Vector2 = MIRRORS[i]
		LabArt.box(self, Rect2(x - 2.0, FLOOR - 70.0, 4, 30), SeaLab.DARK)
		if i == 0:
			LabArt.box(self, Rect2(x - 2.0, HIGH + 38.0, 4, FLOOR - 70.0 - HIGH - 38.0), SeaLab.DARK)
			LabArt.box(self, Rect2(x - 2.0, HIGH + 38.0, to.x - x, 4), SeaLab.DARK)
			LabArt.box(self, Rect2(to.x - 4.0, HIGH + 16.0, 4, 28), SeaLab.DARK)
		else: LabArt.box(self, Rect2(x, FLOOR - 70.0, to.x - x, 4), SeaLab.DARK)
		stand(x, tone)
	stand(RESET_X, tone)
	# the mirrors' mounts
	for i in 3:
		var p: Vector2 = MIRRORS[i]
		for q: Array in [[14.0, 6.0], [10.0, 12.0], [6.0, 16.0]]: LabArt.box(self, Rect2(p.x - q[1], p.y - q[0], q[1] * 2.0, q[0] * 2.0), SeaLab.EDGE)
		if i == 1: LabArt.box(self, Rect2(p.x - 4.0, p.y + 10.0, 8, 15), SeaLab.EDGE)
	# the eyes' sockets
	for p: Vector2 in EYES:
		for q: Array in [[30.0, 14.0], [26.0, 22.0], [18.0, 28.0]]: LabArt.box(self, Rect2(p.x - q[0], p.y - q[1], q[0] * 2.0, q[1] * 2.0), SeaLab.EDGE)
		for q: Array in [[26.0, 12.0], [22.0, 18.0], [16.0, 22.0]]: LabArt.box(self, Rect2(p.x - q[0], p.y - q[1], q[0] * 2.0, q[1] * 2.0), Color8(34, 40, 48))

func stand(x: float, tone: float) -> void:
	LabArt.box(self, Rect2(x - 14.0, FLOOR - 6.0, 28, 6), SeaLab.EDGE)
	LabArt.box(self, Rect2(x - 6.0, FLOOR - 40.0, 12, 36), SeaLab.EDGE)
	LabArt.box(self, Rect2(x - 4.0, FLOOR - 40.0, 8, 34), LabArt.shade_of(SeaLab.HULL, tone))
	LabArt.box(self, Rect2(x - 4.0, FLOOR - 40.0, 2, 34), LabArt.shade_of(SeaLab.PALE, tone))

func draw_glow() -> void:
	# the rail in the floor, and where the lenses belong on it
	glow.draw_rect(Rect2(RAIL.x - 25.0, FLOOR + 6.0, RAIL.y - RAIL.x + 50.0, 2), Color(0.16, 0.26, 0.3))
	for x: float in [RAIL.x - 25.0, RAIL.y + 23.0]: glow.draw_rect(Rect2(x, FLOOR + 2.0, 2, 10), Color(0.3, 0.44, 0.48))
	for x: float in COLUMNS:
		var set_in := false
		for p in pods: if absf(p.global_position.x - x) < 2.0: set_in = true
		var c := SeaLab.GLOW if set_in else Color(0.8, 0.55, 0.28)
		for s: float in [-26.0, 18.0]: glow.draw_rect(Rect2(x + s, FLOOR + 4.0, 8, 4), Color(c, 0.9 if set_in else 0.5 + 0.2 * sin(clock * 2.0)))
		glow.draw_rect(Rect2(x - 2.0, FLOOR + 4.0, 4, 4), Color(c, 0.8))
	# crank wheels
	for i in 2:
		var c := Vector2(CRANKS[i], FLOOR - 48.0)
		for k in 8: glow.draw_rect(Rect2((c + Vector2.from_angle(TAU * k / 8.0 + turn[i] * PI / 2.0) * 12.0 - Vector2(2, 2)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.34, 0.62, 0.6))
		glow.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color(0.6, 0.95, 0.88))
	glow.draw_rect(Rect2(RESET_X - 10.0, FLOOR - 44.0, 20, 4), Color(0.7, 0.48, 0.24))
	# mirrors
	for i in 3:
		var dir := Vector2(1, -1).normalized().rotated(turn[i] * PI / 2.0)
		for k in range(-6, 7): glow.draw_rect(Rect2((MIRRORS[i] + dir * k * 2.4 - Vector2(2, 2)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.55, 0.78, 0.8) if absi(k) < 6 else Color(0.3, 0.42, 0.46))
	# the beam: a hard bright line, a dithered edge, dust in it
	for b in beams:
		var a := b[0]
		var way := (b[1] - a).normalized()
		var long := a.distance_to(b[1])
		var side := way.orthogonal().abs()
		var from := a.min(b[1])
		glow.draw_rect(Rect2(from - side * 7.0, (b[1] - a).abs() + side * 14.0), Color(LIGHT, 0.07 + 0.015 * sin(clock * 13.0)))
		glow.draw_rect(Rect2(from - side * 3.0, (b[1] - a).abs() + side * 6.0), Color(LIGHT, 0.26))
		glow.draw_rect(Rect2(from - side, (b[1] - a).abs() + side * 2.0), Color(LIGHT, 0.95))
		for k in int(long / 44.0):
			var u := fposmod(k * 44.0 + clock * (5.0 + k % 3 * 4.0), long)
			glow.draw_rect(Rect2((a + way * u + side * (sin(clock * 0.8 + k * 2.1) * 9.0)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(LIGHT, 0.55))
	for q: Array in [[12, 3], [8, 7], [4, 9]]: glow.draw_rect(Rect2(LAMP.x - q[1], LAMP.y - q[0], q[1] * 2, q[0] * 2), Color(LIGHT, 0.3 + 0.3 * float(q[1] == 3)))
	glow.draw_texture_rect(SeaLab.HALO, Rect2(LAMP - Vector2(80, 80), Vector2(160, 160)), false, Color(LIGHT, 0.4))
	for i in 3: eye(EYES[i], open_eyes[i], i)

## One of the eyes: shut lids, or an iris that follows the cadet about.
func eye(p: Vector2, o: float, i: int) -> void:
	var gap := roundf(16.0 * smoothstep(0.0, 1.0, o) * (0.1 if solved and fposmod(clock + i * 1.3, 5.1) < 0.13 else 1.0) / 2.0) * 2.0
	if gap < 2.0:
		glow.draw_rect(Rect2(p.x - 20.0, p.y - 1.0, 40, 2), Color(0.12, 0.3, 0.3))
		return
	for k in range(-10, 11):                                # an almond of light
		var h := minf(roundf(gap * sqrt(1.0 - pow(k / 10.5, 2.0)) / 2.0) * 2.0, gap)
		if h > 0.0: glow.draw_rect(Rect2(p.x + k * 2.0 - 1.0, p.y - h, 2, h * 2.0), Color(0.62, 0.8, 0.72))
	var look := (lab.ocean.player.global_position + Vector2(0, -25) - p).limit_length(1.0) * Vector2(9, 5)
	var c := (p + look).snapped(Vector2(2, 2))
	for q: Array in [[8.0, 6.0, Color(0.1, 0.44, 0.42)], [6.0, 8.0, Color(0.1, 0.44, 0.42)], [2.0, 8.0, Color(0.01, 0.03, 0.05)]]:
		var h := minf(q[1], gap)
		glow.draw_rect(Rect2(c.x - q[0], c.y - h, q[0] * 2.0, h * 2.0), q[2])
	glow.draw_texture_rect(SeaLab.HALO, Rect2(p - Vector2(70, 70), Vector2(140, 140)), false, Color(0.4, 1.0, 0.85, 0.22 * o))
