class_name TideChamber extends Node2D
## The tide chamber: the laboratory's first puzzle. Three sealed pods (TidePod), each with a sea creature's sign, belong
## in three sockets at three heights. The consoles pump the basin to LOW, MID or HIGH water; pods float, so the tide
## lifts them over ledges and the wall in the middle, and sets them down as it drops. A socket draws its own pod in when
## the water is right for it. What is set down low floats off
## again if the water comes back, so the highest socket has to be filled first, then following the water down.
## Pods are this node's children: move them in the editor.

signal solved_now

const BED := 2520.0                                   # the basin's floor
const LEFT := 13200.0
const RIGHT := 14160.0
const TIDES := [-6.0, 103.0, 166.0]                   # the water over the floor: LOW (dry), MID, HIGH
## Each socket (shell, jelly, fish): its middle and the floor it is on.
const SOCKETS := [Vector2(13655, 2520), Vector2(13272, 2457), Vector2(14134, 2410)]
const SIGNS := [Color(1.0, 0.81, 0.43), Color(0.84, 0.59, 1.0), Color(0.38, 0.93, 0.84)]
const PODS := preload("res://Assets/Planet2/tide_pods.png")
const WALK := 2352.0
@export var consoles := PackedFloat32Array([13158.0, 14215.0])
@export var reset_x := 13092.0

var level := 0
var heading := 1
var high := TIDES[0] as float                          # the water now, px over the floor
var solved := false
var hold := 0.0
var clock := 0.0
var step_time := 0.0
var key_was_down := true
var pool: SwimWater
var pods: Array[TidePod] = []
var filled := [false, false, false]
var prompt: WallSign
var water: Node2D
var glow: Node2D
var player: Player

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_physics_priority = -11                     # the water moves before anything swims in it
	for c in get_children(): if c is TidePod: pods.append(c)
	pool = SwimWater.new()
	add_child(pool)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	water = Node2D.new()
	water.z_index = 5
	water.z_as_relative = false
	water.material = m
	water.draw.connect(draw_water)
	add_child(water)
	prompt = MiningState.prompt(self, "F - LOWER THE TIDE", NodePath(""), SeaLab.GLOW)
	prompt.material = m
	for p in pods: p.home = SOCKETS[p.symbol]
	place_water()

func surface() -> float:
	return BED - high

func moving() -> bool:
	return not is_equal_approx(high, TIDES[level])

func place_water() -> void:
	pool.global_position = Vector2(LEFT, surface())
	pool.size = Vector2(RIGHT - LEFT, maxf(high, 0.0))
	if player and pool.inside: player.water_top = surface()
	for p in pods: p.surface = surface() if high > 0.0 else INF

## The next tide the pump would go to: up to HIGH, then down again.
func next_level() -> int:
	return level + (-1 if level == 2 else (1 if level == 0 else heading))

func pump() -> void:
	var to := next_level()
	heading = signi(to - level)
	level = to
	Sfx.play_part(self, "activate", -14.0)
	Sfx.play_part(self, "wave", -13.0, 0.0, 2.6, 0.6)

func call_back() -> void:
	Sfx.play_part(self, "activate", -14.0)
	for p in pods:
		Puff.burst(self, p.global_position, Vector2(20, 20), 14, SIGNS[p.symbol], 0.6, Vector2(20, 90), 180.0, 0.0, Vector2(2, 5), 0.7)
		p.reset_box()
		p.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	high = move_toward(high, TIDES[level], 64.0 * delta)
	place_water()
	var all := pods.size() > 0
	filled = [false, false, false]
	for p in pods:
		var s: Vector2 = SOCKETS[p.symbol]
		p.lit = solved or (not p.floating and absf(p.global_position.x - s.x) < 18.0 and absf(p.global_position.y + TidePod.HALF - s.y) < 5.0)
		if p.lit: filled[p.symbol] = true
		all = all and p.lit
	if not solved:
		hold = hold + delta if all else 0.0
		if hold > 0.7: solve()

func solve() -> void:
	solved = true
	for p in pods: p.locked = true
	Sfx.play(self, Sfx.alien(), -8.0)
	for s: Vector2 in SOCKETS: Puff.burst(self, s + Vector2(0, -25), Vector2(26, 26), 22, SeaLab.GLOW, 0.9, Vector2(30, 140), 180.0, -40.0, Vector2(2, 6), 0.9)
	MiningState.say(self, "All three home. And that... was a door.")
	solved_now.emit()

func _process(delta: float) -> void:
	if player == null: return
	var far := absf(player.global_position.x - (LEFT + RIGHT) / 2.0) > 1500.0
	visible = not far
	if far: return
	clock += delta
	var me := player.global_position
	var on_walk := player.can_move and not player.is_dead and absf(me.y - WALK) < 50.0 and not solved
	var at := ""
	var x := 0.0
	for c in consoles: if on_walk and absf(me.x - c) < 32.0:
		at = "tide"
		x = c
	if on_walk and absf(me.x - reset_x) < 30.0:
		at = "reset"
		x = reset_x
	if at != "":
		var words := "F - CALL THE PODS BACK" if at == "reset" else ("F - RAISE THE TIDE" if next_level() > level else "F - LOWER THE TIDE")
		if prompt.text != words: prompt.text = words
		prompt.global_position = Vector2(x - 100.0, WALK - 134.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at != "" and not moving() else 0.0, delta * 7.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at != "" and not moving():
		if at == "tide": pump()
		else: call_back()
	key_was_down = down
	step_time += delta
	if step_time > 1.0 / 30.0:
		step_time = 0.0
		water.queue_redraw()
		glow.queue_redraw()

# ---------------------------------------------------------------- painted once: sockets, rulers, consoles, pump pipes
func _draw() -> void:
	for i in 3:
		var s: Vector2 = SOCKETS[i]
		draw_rect(Rect2(s.x - 30.0, s.y - 6.0, 60, 6), SeaLab.EDGE)
		draw_rect(Rect2(s.x - 28.0, s.y - 6.0, 56, 2), SeaLab.PALE)
		var f := Rect2(s.x - 26.0, s.y - 118.0, 52, 52)                       # its sign, on the wall over it
		draw_rect(f, SeaLab.EDGE)
		draw_rect(f.grow(-2.0), SeaLab.HULL)
		draw_rect(f.grow(-8.0), SeaLab.DARK)
		draw_rect(Rect2(s.x - 2.0, s.y - 66.0, 4, 58), SeaLab.EDGE)
	for x: float in [13424.0, 13982.0]:                    # the rulers: a mark at each tide
		draw_rect(Rect2(x - 2.0, BED - 186.0, 4, 186), SeaLab.EDGE)
		for k in 18: draw_rect(Rect2(x - 8.0, BED - 10.0 - k * 10.0, 6, 2), SeaLab.SHADE)
		for i in 3: draw_rect(Rect2(x + 2.0, BED - [6.0, 103.0, 166.0][i] - 13.0, 26, 26), SeaLab.DARK)
	for x: float in [13560.0, 13860.0]:                    # where the water comes in
		draw_rect(Rect2(x - 26.0, 2300, 52, 30), SeaLab.EDGE)
		draw_rect(Rect2(x - 24.0, 2302, 48, 26), SeaLab.HULL)
		draw_rect(Rect2(x - 18.0, 2310, 36, 18), SeaLab.DARK)
		for k in 4: draw_rect(Rect2(x - 16.0 + k * 10.0, 2310, 2, 18), SeaLab.SHADE)
	for x in consoles: console(x, 62.0)
	console(reset_x, 44.0)

func console(x: float, h: float) -> void:
	draw_rect(Rect2(x - 20.0, WALK - 6.0, 40, 6), SeaLab.EDGE)
	draw_rect(Rect2(x - 12.0, WALK - h, 24, h - 4.0), SeaLab.EDGE)
	draw_rect(Rect2(x - 10.0, WALK - h + 2.0, 20, h - 8.0), SeaLab.HULL)
	draw_rect(Rect2(x - 10.0, WALK - h + 2.0, 4, h - 8.0), SeaLab.PALE)
	draw_rect(Rect2(x - 18.0, WALK - h - 6.0, 36, 8), SeaLab.PALE)
	draw_rect(Rect2(x - 18.0, WALK - h, 36, 2), SeaLab.EDGE)

func sign_at(n: Node2D, i: int, mid: Vector2, px: float, a: float) -> void:
	n.draw_texture_rect_region(PODS, Rect2((mid - Vector2(4.5, 4.5) * px).snapped(Vector2(2, 2)), Vector2(9, 9) * px), Rect2(i * 25 + 8, 25 + 7, 9, 9), Color(1, 1, 1, a))

func draw_glow() -> void:
	for i in 3:
		var s: Vector2 = SOCKETS[i]
		var on: bool = filled[i]
		var a := 1.0 if on else 0.5 + 0.2 * sin(clock * 2.0 + i)
		sign_at(glow, i, s + Vector2(0, -92), 4.0, a)
		glow.draw_rect(Rect2(s.x - 26.0, s.y - 4.0, 52, 2), Color(SIGNS[i], a))
		glow.draw_texture_rect(SeaLab.HALO, Rect2(s + Vector2(-70, -160), Vector2(140, 170)), false, Color(SIGNS[i], 0.34 if on else 0.1))
	for x: float in [13424.0, 13982.0]:
		for i in 3:
			var y: float = BED - [6.0, 103.0, 166.0][i]
			var now := level == i
			glow.draw_rect(Rect2(x - 12.0, y, 14, 2), Color(SIGNS[i], 1.0 if now else 0.45))
			sign_at(glow, i, Vector2(x + 15.0, y), 2.0, 1.0 if now else 0.45)
	for x in consoles:                                      # a gauge: the three marks, and the water in it
		var top := WALK - 62.0
		glow.draw_rect(Rect2(x - 2.0, top + 8.0, 10, 40), Color(0.03, 0.1, 0.14))
		var f := clampf(high / 166.0, 0.0, 1.0) * 36.0
		glow.draw_rect(Rect2(x - 2.0, top + 48.0 - f, 10, f), Color(0.3, 0.85, 0.95, 0.9))
		for i in 3: glow.draw_rect(Rect2(x + 4.0, top + 46.0 - [0.0, 22.0, 36.0][i], 4, 2), SIGNS[i])
		glow.draw_rect(Rect2(x - 14.0, top - 4.0, 28, 2), Color(SeaLab.GLOW, 0.5 + 0.4 * sin(clock * (9.0 if moving() else 2.0))))
	glow.draw_rect(Rect2(reset_x - 14.0, WALK - 48.0, 28, 2), Color(1.0, 0.72, 0.38, 0.7))

func wave(x: float) -> float:
	return roundf((sin(x * 0.045 + clock * 2.1) + 0.6 * sin(x * 0.021 - clock * 1.6)) * (1.5 if moving() else 0.8)) * 2.0

func draw_water() -> void:
	if high <= 2.0: return
	var top := surface()
	var x := LEFT
	while x < RIGHT:                                       # (over the ledges only where the water is over them)
		var bed := bed_at(x + 4.0)
		var y := minf(snappedf(top, 2.0) + wave(x), bed)
		if bed > y:
			water.draw_rect(Rect2(x, y, 8, bed - y), Color(0.13, 0.5, 0.6, 0.42))
			if bed > y + 40.0: water.draw_rect(Rect2(x, y + 40.0, 8, bed - y - 40.0), Color(0.04, 0.26, 0.38, 0.26))
			water.draw_rect(Rect2(x, y, 8, 2), Color(0.8, 0.98, 0.98, 0.9))
			if fposmod(x * 0.37 + clock * 9.0, 60.0) < 14.0: water.draw_rect(Rect2(x, y + 6.0, 8, 2), Color(0.8, 0.98, 0.98, 0.3))
		x += 8.0
	if moving() and heading > 0:                           # pouring in
		for px: float in [13560.0, 13860.0]:
			var fall := surface() - 2326.0
			for k in 5:
				water.draw_rect(Rect2(px - 16.0 + k * 7.0, 2326, 4, fall), Color(0.7, 0.95, 1.0, 0.35))
				for q in 4: water.draw_rect(Rect2(px - 16.0 + k * 7.0, 2326.0 + fposmod(clock * 260.0 + q * 47.0 + k * 19.0, maxf(fall, 1.0)), 4, 10), Color(0.95, 1.0, 1.0, 0.7))
			for k in 9: water.draw_rect(Rect2((Vector2(px - 30.0 + k * 7.0, surface() - 3.0 - absf(sin(clock * 11.0 + k * 2.0)) * 9.0)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.92, 1.0, 1.0, 0.8))

## The floor under x: the basin's, or the ledges at its sides and the wall in the middle.
static func bed_at(x: float) -> float:
	if x < 13246.0: return 2402.0
	if x < 13360.0: return 2457.0
	if x > 14030.0: return 2410.0
	if x > 13680.0 and x < 13704.0: return 2430.0
	return BED
