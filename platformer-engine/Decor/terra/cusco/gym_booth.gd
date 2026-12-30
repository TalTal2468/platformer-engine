class_name GymBooth extends Node2D
@warning_ignore_start("integer_division")
## The two gyms of Alto Cusco, behind a VendorStation: 0 the Spring House (Jump), 1 the Wall Gym (Wall). Whoever
## runs it shows how it is done; the pips are what has been bought.

const WALL := preload("res://Assets/earth/cusco/stone.png")
const CLOTH := [Color8(214, 60, 96), Color8(250, 184, 64), Color8(48, 160, 164), Color8(236, 112, 56), Color8(118, 80, 168)]
const IDS := [["jump_height", "air_jumps", "gravity", "coyote_time"], ["wall_push", "wall_cling", "wall_master"]]
@export_range(0, 1) var kind := 0
var clock := 0.0
var act := 0.0                 # how far they are in showing it; they stop for the cadet
var resting := false
var keeper: Keeper

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	keeper = Keeper.new(self, "Jump" if kind == 0 else "Wall")

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.get_screen_center_position().distance_to(global_position) > 1300.0: return
	clock += delta
	keeper.tick(delta)
	show_it(delta)
	queue_redraw()

## Once round, and round again, until somebody comes in: then they land first, and stand still.
func show_it(delta: float) -> void:
	if resting:
		if keeper.near: return
		resting = false
		act = 0.0
	var was := act
	if kind == 0:
		act = fposmod(act + delta * 0.62, 1.0)
		resting = keeper.near and act > 0.72
	else:
		act = fposmod(act + delta * (2.4 if keeper.near else 1.36), 4.9)
		resting = keeper.near and act < was

func who(pose: String, at: Vector2, left: bool) -> void: keeper.paint(self, at + Vector2(0, 24), pose, -1.0, left, pose == "idle")

func _draw() -> void:
	var accent: Color = CLOTH[2] if kind == 0 else CLOTH[1]
	draw_rect(Rect2(-126, -190, 252, 190), Color8(78, 60, 92))                      # inside
	for i in 5: draw_rect(Rect2(-126, -190 + i * 38, 252, 38), Color8(96, 64, 104).lerp(Color8(36, 28, 58), i / 4.0))
	for x in range(-110, 110, 22): draw_rect(Rect2(x, -190, 2, 190), Color(0.1, 0.06, 0.18, 0.4))
	for s: float in [-1.0, 1.0]:                                                # shelves, and what is on them
		for j in 3:
			var y := -146.0 + j * 34.0
			var x0 := -106.0 if s < 0.0 else 66.0
			if kind == 1: x0 += s * -4.0
			draw_rect(Rect2(x0, y, 40, 4), Color8(150, 104, 74))
			for k in 4:
				var h := 8.0 + 4.0 * ((k + j * 2) % 3)
				draw_rect(Rect2(x0 + 2 + k * 10, y - h, 7, h), CLOTH[(k + j + kind) % 5].darkened(0.15))
				draw_rect(Rect2(x0 + 2 + k * 10, y - h, 7, 2), CLOTH[(k + j + kind) % 5].lightened(0.4))
	for x: float in [-60.0, 60.0]:                                              # lamps
		draw_rect(Rect2(x - 1, -190, 2, 22), Color8(30, 24, 44))
		for k in 3: draw_rect(Rect2(x - 14 - k * 8, -170 - k * 2, 28 + k * 16, 20 + k * 12), Color(1.0, 0.8, 0.45, 0.07))
		draw_rect(Rect2(x - 8, -170, 16, 10), Color8(255, 226, 150))
		draw_rect(Rect2(x - 8, -170, 16, 4), Color8(220, 156, 58))
	draw_rect(Rect2(-126, -8, 252, 8), Color8(60, 46, 74))
	draw_rect(Rect2(-126, -8, 252, 2), accent)
	if kind == 0:                                                              # up off a spring plate, twice
		var u := act
		var h := 96.0 * sin(PI * minf(u * 1.5, 1.0)) if u < 0.667 else 0.0
		for i in 9: draw_rect(Rect2(-2, -44 - i * 13, 4, 6), Color(accent, 0.5 if i * 13 < h else 0.18))
		var press := 6.0 if u > 0.667 or u < 0.04 else 0.0
		draw_rect(Rect2(-34, -22 + press, 68, 6), Color8(255, 246, 196))
		for i in 3: draw_rect(Rect2(-22 + i * 2, -16 + press + i * (4 - press / 3.0), 44 - i * 4, 2), accent)
		draw_rect(Rect2(-40, -6, 80, 6), Color8(176, 164, 158))
		who("idle" if h <= 0.0 else ("jump" if u < 0.33 else "fall"), Vector2(0, -44 - h + press), false)
	else:                                                                      # from wall to wall, up a shaft
		for s: float in [-1.0, 1.0]:
			draw_set_transform(Vector2(s * 58 - 14, -180), 0.0, Vector2(2, 2))
			draw_texture_rect_region(WALL, Rect2(0, 0, 14, 90), Rect2(20 + s * 9, 0, 14, 90))
			draw_set_transform(Vector2.ZERO)
			draw_rect(Rect2(s * 44 - (2 if s > 0 else 0), -180, 2, 180), Color8(255, 246, 196))
		var k := mini(floori(act), 3)
		var f := minf(act - k, 1.0)
		var side := -1.0 if k % 2 == 0 else 1.0
		var hop := clampf((f - 0.35) / 0.65, 0.0, 1.0)
		var at := Vector2(lerpf(side * 28.0, -side * 28.0, hop), -34.0 - (k + hop) * 30.0 - 10.0 * sin(PI * hop))
		if resting: who("idle", Vector2(0, -32), false)
		elif act >= 4.0:                                                       # down again, on a rope
			var down := clampf((act - 4.0) / 0.9, 0.0, 1.0)
			draw_rect(Rect2(8, -178, 2, 170), Color8(250, 232, 190))
			who("fall", Vector2(lerpf(at.x, 0.0, minf(down * 4.0, 1.0)), lerpf(at.y, -32.0, down * down)), false)
		else: who("cling" if hop <= 0.0 else "jump", at, (side > 0.0) != (hop <= 0.0))
	for s: float in [-1.0, 1.0]:                                               # posts
		draw_set_transform(Vector2(s * 122 - 16, -196), 0.0, Vector2(2, 2))
		draw_texture_rect_region(WALL, Rect2(0, 0, 16, 98), Rect2(60 + s * 13, 10, 16, 98))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(s * 122 - 16, -196, 4, 196), accent)
		draw_rect(Rect2(s * 122 + 12, -196, 4, 196), Color8(84, 78, 92))
	for i in 18:                                                               # the awning
		var drop := 4.0 * roundf(sin(i * 0.9 + clock * 1.6))
		draw_rect(Rect2(-144 + i * 16, -210, 16, 34 + drop), CLOTH[(i / 2 + kind) % 5])
		draw_rect(Rect2(-144 + i * 16, -194, 16, 4), Color8(255, 240, 210))
		draw_rect(Rect2(-144 + i * 16, -178 + drop, 16, 4), CLOTH[(i / 2 + kind) % 5].darkened(0.3))
	draw_rect(Rect2(-150, -218, 300, 10), Color8(150, 104, 74))
	draw_rect(Rect2(-150, -218, 300, 4), Color8(206, 156, 110))
	var ids: Array = IDS[kind]
	for i in ids.size():                                                       # what has been bought
		var x := -100 if i % 2 == 0 else 66
		var y := -52 + (i / 2) * 22
		var n := Upgrades.get_max_level(ids[i])
		for j in n: draw_rect(Rect2(x + (j % 5) * 8, y + (j / 5) * 8, 6, 6), accent if j < Upgrades.get_level(ids[i]) else Color8(104, 88, 112))
