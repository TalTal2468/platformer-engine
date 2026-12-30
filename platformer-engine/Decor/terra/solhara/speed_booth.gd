class_name SpeedBooth extends Node2D
@warning_ignore_start("integer_division")
## The two shops of Solhara, behind a VendorStation: 0 the Move Lab, 1 the Dash Track. Whoever runs it shows how it is
## done; the lamps are what has been bought.

const BRICK := preload("res://Assets/earth/solhara/stone.png")
const IDS := [["move_speed", "fins", "push_power", "elasticity"], ["dash_speed", "dash_reach", "dash_cooldown", "phantom_dash"]]
const TURQ := Color8(84, 240, 226)
const GOLD := Color8(255, 212, 108)
@export_range(0, 1) var kind := 0
var clock := 0.0
var act := 0.0                 # how far they are in showing it; they stop for the cadet
var pace := 1.0                # how fast the belt goes
var keeper: Keeper

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	keeper = Keeper.new(self, "Movement" if kind == 0 else "Dash")

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.get_screen_center_position().distance_to(global_position) > 1300.0: return
	clock += delta
	keeper.tick(delta)
	if kind == 0:
		pace = move_toward(pace, 0.0 if keeper.near else 1.2 + 0.8 * sin(clock * 0.5), delta * 2.4)
		act += delta * pace
	elif not keeper.near or fposmod(act, 1.0) > 0.5: act += delta * 0.55
	queue_redraw()

func _draw() -> void:
	var accent := Color8(150, 226, 110) if kind == 0 else Color8(255, 128, 150)
	for i in 6: draw_rect(Rect2(-138, -206 + i * 35, 276, 36), (Color8(38, 74, 110) if kind == 0 else Color8(92, 44, 104)).lerp(Color8(26, 18, 52), i / 5.0))
	for x in range(-126, 128, 28): for j in 3:                                 # stars cut in the back wall
		draw_rect(Rect2(x + 4, -188 + j * 26, 8, 12), Color(1.0, 0.8, 0.5, 0.16))
		draw_rect(Rect2(x + 2, -186 + j * 26, 12, 8), Color(1.0, 0.8, 0.5, 0.16))
	draw_rect(Rect2(-138, -10, 276, 10), Color8(58, 40, 98))
	draw_rect(Rect2(-138, -10, 276, 2), accent)
	if kind == 0: lab(accent)
	else: track(accent)
	for s: float in [-1.0, 1.0]:                                               # pillars
		draw_set_transform(Vector2(s * 140 - 18, -210), 0.0, Vector2(2, 2))
		draw_texture_rect_region(BRICK, Rect2(0, 0, 18, 105), Rect2(40 + s * 11, 6, 18, 105))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(s * 140 - 18, -210, 4, 210), Color8(252, 214, 160))
		draw_rect(Rect2(s * 140 + 14, -210, 4, 210), Color8(110, 62, 82))
		draw_rect(Rect2(s * 140 - 22, -14, 44, 14), Color8(134, 84, 96))
	for i in 5:                                                                # pointed arches between them
		var x := -122.0 + i * 49.0
		for j in 12: 
			var w := roundf(24.0 * pow(j / 12.0, 1.7) / 2.0) * 2.0
			draw_rect(Rect2(x, -178 - j * 2, w, 2), Color8(188, 128, 108))
			draw_rect(Rect2(x + 48 - w, -178 - j * 2, w, 2), Color8(232, 180, 134))
	draw_rect(Rect2(-166, -226, 332, 26), Color8(188, 128, 108))
	draw_rect(Rect2(-166, -226, 332, 4), Color8(252, 214, 160))
	draw_rect(Rect2(-160, -218, 320, 12), Color8(30, 92, 116))
	for x in range(-154, 150, 20): draw_rect(Rect2(x, -215, 10, 6), TURQ if (x / 20 + int(clock * 3.0)) % 7 else Color.WHITE)
	for x in range(-164, 160, 24): draw_rect(Rect2(x, -238, 14, 12), Color8(214, 152, 120))
	for i in 27:                                                               # a sail in front for shade
		var u := i / 26.0
		var y := roundf((14.0 * sin(PI * u) + 2.0 * sin(clock * 1.7 + i * 0.4)) / 2.0) * 2.0
		draw_rect(Rect2(-162 + i * 12, -200 + y, 12, 10), accent if (i / 3) % 2 else Color8(255, 240, 210))
		draw_rect(Rect2(-162 + i * 12, -190 + y, 12, 4), (accent if (i / 3) % 2 else Color8(255, 240, 210)).darkened(0.3))
	var ids: Array = IDS[kind]
	for i in 4:
		var n := Upgrades.get_max_level(ids[i])
		for j in n: draw_rect(Rect2((-114 if i % 2 == 0 else 74) + j * 10, -44 + (i / 2) * 14, 6, 8), accent if j < Upgrades.get_level(ids[i]) else Color8(78, 62, 112))

## Running on a belt, faster and faster, before a wall of numbers.
func lab(accent: Color) -> void:
	draw_rect(Rect2(-118, -150, 58, 74), Color8(18, 14, 38))
	draw_rect(Rect2(-114, -146, 50, 66), Color8(24, 62, 72))
	for i in 12:
		var h := roundf((8.0 + 22.0 * pace * absf(sin(act * 4.0 + i * 0.7))) / 2.0) * 2.0
		draw_rect(Rect2(-112 + i * 4, -84 - minf(h, 56.0), 2, minf(h, 56.0)), accent)
	draw_rect(Rect2(66, -150, 52, 74), Color8(18, 14, 38))                         # boots and fins on the shelf
	for j in 2:
		draw_rect(Rect2(68, -118 + j * 36, 48, 4), Color8(214, 152, 120))
		for k in 2:
			draw_rect(Rect2(74 + k * 22, -132 + j * 36, 8, 14), [TURQ, GOLD, accent, Color8(255, 128, 150)][j * 2 + k])
			draw_rect(Rect2(74 + k * 22, -124 + j * 36, 14, 6), [TURQ, GOLD, accent, Color8(255, 128, 150)][j * 2 + k].darkened(0.2))
	draw_rect(Rect2(-52, -22, 104, 12), Color8(34, 24, 66))
	draw_rect(Rect2(-52, -22, 104, 4), Color8(150, 116, 170))
	for i in 6: draw_rect(Rect2(floorf((-52.0 + fposmod(i * 17.0 - act * 130.0, 98.0)) / 2.0) * 2.0, -22, 6, 4), TURQ)
	draw_rect(Rect2(48, -78, 6, 58), Color8(150, 116, 170))
	draw_rect(Rect2(36, -82, 20, 6), accent)
	keeper.paint(self, Vector2(-8, -22), "walk" if pace > 0.15 else "idle", act if pace > 0.15 else -1.0, false, pace <= 0.15)
	if pace > 0.15: for i in 4: draw_rect(Rect2(-76 - (i * 13) % 20, -70 + i * 11, 12.0 + 8.0 * pace, 2), Color(1, 1, 1, 0.12 + 0.12 * pace))

## Across the shop in a blink, through a ring.
func track(accent: Color) -> void:
	var u := fposmod(act, 1.0)
	var back := int(act) % 2 == 1
	var go := smoothstep(0.55, 0.68, u)
	var x := lerpf(-84.0, 84.0, 1.0 - go if back else go)
	for y in range(-52, 54, 4):
		var w := roundf(sqrt(1.0 - pow(y / 56.0, 2.0)) * 9.0) * 2.0
		draw_rect(Rect2(-w - 4, -72 + y, 6, 4), GOLD.darkened(0.25))
	if go > 0.0 and go < 1.0: for i in 5: Explorer.paint(self, Vector2(x - (i + 1) * 16.0 * (-1.0 if back else 1.0), -10), "dash", "walk", clock, 1.5, back, Color(accent, 0.34 - i * 0.06))
	var still := go <= 0.0 or go >= 1.0
	keeper.paint(self, Vector2(x, -10), "idle" if still else "walk", -1.0, back, still)
	var hit := 1.0 if go > 0.2 and go < 1.0 else maxf(0.0, 1.0 - (u - 0.68) * 5.0) if u > 0.68 else 0.0
	for y in range(-52, 54, 4):
		var w := roundf(sqrt(1.0 - pow(y / 56.0, 2.0)) * 9.0) * 2.0
		draw_rect(Rect2(w - 2, -72 + y, 6, 4), GOLD.lerp(Color.WHITE, hit))
	if hit > 0.0: for k in 3: draw_rect(Rect2(-20 - k * 12, -124 - k * 6, 40 + k * 24, 104 + k * 12), Color(1.0, 0.85, 0.5, 0.1 * hit))
