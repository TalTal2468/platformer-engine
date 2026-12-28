extends Node2D
## The title screen: the cadet by the ship on ARCADIA, looking up, before the sun is there. CONTINUE goes on aboard the ship
## (or in the tutorial, for who never got out of it); NEW GAME begins with the tutorial.

const NAME := ["REMNANTS", "OF THE LOST CIVILIZATION"]     # the game's name: change it here
const LINE := "AN ARRO EXPEDITION"
const FAR := preload("res://Assets/Planet1/mountains_far.png")
const MID := preload("res://Assets/Planet1/mountains_mid.png")
const WOODS := preload("res://Assets/Planet1/forest_near.png")
const GRASS := preload("res://Assets/Planet1/grass_tile.png")
const TUFTS := preload("res://Assets/Planet1/grass_tufts.png")
const TREES := [preload("res://Assets/Planet1/tree_tall.png"), preload("res://Assets/Planet1/tree_huge.png"), preload("res://Assets/Planet1/tree_b.png")]
const OBELISK := preload("res://Assets/Planet1/ruin_obelisk.png")
const SHIP := preload("res://Assets/Planet1/ship_level.png")
const GALAXY := preload("res://Ship/galaxy_soft.png")
const RINGED := preload("res://Cutscenes/planet_ringed.png")
const OCEAN := preload("res://Cutscenes/planet_ocean.png")
const SKY := ["070a1c", "0a0e26", "0f1433", "171a42", "231f50", "34265c", "4b2e66", "68386c", "8a4870", "b06072", "d28274", "eeaa80"]
const P := 3.0                                       # one art pixel

var pages := MenuPages.new()
var ground: Node2D
var clock := 0.0
var lean := Vector2.ZERO
var black := 1.0
var leaving := ""

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_tree().paused = false
	get_window().title = " ".join(NAME).capitalize()
	var top := CanvasLayer.new()
	add_child(top)
	top.add_child(pages)
	pages.bare = true
	pages.first_size = Vector2(330, 0)
	var last: Array = [["continue", "CONTINUE"]] if Progress.has_game() else []
	pages.entries = last + [["new", "NEW GAME"], ["settings", "SETTINGS"], ["controls", "CONTROLS"], ["quit", "QUIT GAME"]]
	pages.chosen.connect(choose)
	pages.show_page("first")
	var air := AudioStreamPlayer.new()
	air.stream = Sfx.looped("wind")
	air.volume_db = -30.0
	air.bus = Sfx.nature_bus()
	add_child(air)
	air.play()

func choose(id: String) -> void:
	if leaving != "": return
	match id:
		"continue": leave(Progress.where_to())
		"new":
			if Progress.has_game() and pages.page != "ask":
				pages.ask("new", "START OVER?", "YOUR SAVED GAME WILL BE REPLACED: COINS, UPGRADES, DRONES, QUESTS AND PLANETS. YOUR SETTINGS STAY.", "YES, A NEW GAME")
				return
			Progress.start_over()
			Progress.begin()
			leave(Menu.TUTORIAL)
		"quit": get_tree().quit()

func leave(scene: String) -> void:
	leaving = scene
	pages.hide()

func _process(delta: float) -> void:
	clock += delta
	black = move_toward(black, 1.0 if leaving != "" else 0.0, delta * (1.6 if leaving != "" else 0.9))
	if leaving != "" and black >= 1.0:
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(leaving)
	var view := get_viewport_rect().size
	lean = lean.lerp(((get_viewport().get_mouse_position() / view) - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5)), minf(delta * 2.0, 1.0))
	pages.position = Vector2(70, 250) if pages.page == "first" else ((view - pages.size) / 2.0).round()
	queue_redraw()

func snap(v: float) -> float: return roundf(v / P) * P

## A row of the same picture, across the whole screen.
func row(t: Texture2D, y: float, slide: float, tint: Color) -> void:
	var w := t.get_width() * P
	var x := snap(fposmod(slide, w)) - w
	while x < get_viewport_rect().size.x:
		draw_texture_rect(t, Rect2(x, snap(y), w, t.get_height() * P), false, tint)
		x += w

func put(t: Texture2D, foot: Vector2, tint: Color, flip := false) -> void:
	var s := t.get_size() * P
	draw_texture_rect(t, Rect2(Vector2(snap(foot.x - s.x / 2.0), snap(foot.y - s.y)), Vector2(-s.x if flip else s.x, s.y)), false, tint)

func _draw() -> void:
	var v := get_viewport_rect().size
	var floor_y := snap(v.y - 78.0)
	var tall := floor_y - 90.0
	for i in SKY.size(): draw_rect(Rect2(0, snap(tall * i / SKY.size()), v.x, tall / SKY.size() + P + 1.0), Color(SKY[i]))
	draw_rect(Rect2(0, tall, v.x, v.y - tall), Color(SKY[SKY.size() - 1]))
	for i in 130:                                                 # stars, fewer towards the light
		var h := pow(SideRoom.dice(i, 2.0), 1.6)
		var a := (0.35 + 0.65 * SideRoom.dice(i, 3.0)) * (1.0 - h) * (0.75 + 0.25 * sin(clock * (1.0 + SideRoom.dice(i, 4.0) * 2.0) + i))
		draw_rect(Rect2(snap(SideRoom.dice(i, 1.0) * v.x - lean.x * 6.0), snap(h * tall * 0.85), P, P), Color(0.92, 0.95, 1.0, a))
	draw_texture_rect(GALAXY, Rect2(snap(v.x * 0.5 - lean.x * 8.0), snap(18.0 - lean.y * 6.0), 420, 276), false, Color(1, 1, 1, 0.8))
	put(RINGED, Vector2(v.x * 0.9 - lean.x * 14.0, 190.0 - lean.y * 8.0), Color.WHITE)
	if GameState.planets_reached.has("tritus"): put(OCEAN, Vector2(v.x * 0.46 - lean.x * 14.0, 130.0 - lean.y * 8.0), Color.WHITE)
	var fall := fmod(clock, 11.0)                                 # a shooting star now and then
	if fall < 0.8:
		var from := Vector2(v.x * (0.4 + 0.4 * SideRoom.dice(floorf(clock / 11.0), 7.0)), 60.0)
		for k in 9: draw_rect(Rect2(((from + Vector2(-1.0, 0.45) * (fall * 420.0 - k * 9.0)) / P).round() * P, Vector2(P, P)), Color(1, 1, 1, (1.0 - k / 9.0) * (1.0 - fall / 0.8)))
	row(FAR, floor_y - 390.0, 140.0 - lean.x * 16.0, Color(0.62, 0.44, 0.66))
	row(MID, floor_y - 270.0, 520.0 - lean.x * 26.0, Color(0.42, 0.34, 0.6))
	row(WOODS, floor_y - 186.0, 60.0 - lean.x * 40.0, Color(0.24, 0.26, 0.46))
	var near := -lean.x * 60.0
	var night := Color(0.4, 0.42, 0.66)
	for q: Array in [[0, -20.0, false], [2, 118.0, true], [1, 0.0, true]]: if q[0] != 1: put(TREES[q[0]], Vector2(q[1] + near, floor_y + 9.0), night, false)
	put(TREES[1], Vector2(v.x * 0.36 + near, floor_y + 9.0), night)
	put(OBELISK, Vector2(v.x * 0.445 + near, floor_y + 6.0), Color(0.5, 0.5, 0.7))
	# the ship, standing on its legs, its nose this way and its tail out of the picture
	var s := Vector2(snap(v.x - 480.0 + near), floor_y - 240.0)
	for x: float in [150.0, 420.0]:
		draw_rect(Rect2(s.x + x, floor_y - 54, 12, 48), Color8(44, 40, 70))
		draw_rect(Rect2(s.x + x + 3, floor_y - 54, 3, 48), Color8(104, 96, 140))
		draw_rect(Rect2(s.x + x - 12, floor_y - 9, 36, 9), Color8(44, 40, 70))
	draw_texture_rect(SHIP, Rect2(s, Vector2(-SHIP.get_width(), SHIP.get_height()) * P), false, Color(0.74, 0.62, 0.8))
	row(GRASS, floor_y - 6.0, near, night)
	row(TUFTS, floor_y - 69.0, near + 40.0, Color(0.34, 0.38, 0.6))
	# the cadet, and the drone that is with them
	var me := Vector2(snap(v.x * 0.53 + near), floor_y + 3.0)
	var big := SuitArt.BACK.get_size() * P
	SuitArt.back(self, Vector2(snap(me.x - big.x / 2.0), snap(me.y - big.y + (-P if fmod(clock, 2.6) < 1.3 else 0.0))), P, clock, Color(0.86, 0.8, 0.94))
	var pet: String = Field.active if Field.active != "" else (Field.support if Field.support != "" else "ojos")
	DroneArt.paint(self, (me + Vector2(48.0, -112.0 + sin(clock * 1.7) * 6.0)).round(), pet, maxi(Upgrades.get_level(pet), 1), clock, 2.0)
	for i in 9:                                                   # fireflies
		var a := sin(clock * (0.7 + i * 0.13) + i * 2.0)
		if a > 0.0: draw_rect(Rect2(snap(v.x * SideRoom.dice(i, 5.0) + sin(clock * 0.5 + i) * 30.0 + near), snap(floor_y - 20.0 - SideRoom.dice(i, 6.0) * 90.0 + cos(clock * 0.6 + i * 3.0) * 12.0), P, P), Color(1.0, 0.9, 0.5, a))
	if pages.page == "first":
		var f := PixelUI.font()
		for shade in 2:
			var by := Vector2(5, 5) * (1 - shade)
			var col := Color(0.03, 0.03, 0.1, 0.9) if shade == 0 else Color(1.0, 0.95, 0.86)
			draw_string(f, Vector2(68, 138) + by, NAME[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 90, col)
			draw_string(f, Vector2(70, 178) + by * 0.6, NAME[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
		draw_rect(Rect2(72, 198, 60, 6), Color(1.0, 0.6, 0.3))
		draw_string(f, Vector2(146, 210), LINE, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.72, 0.5))
		if Progress.has_game(): draw_string(f, Vector2(70, v.y - 20.0), "SAVED GAME:  %s,  %d XP,  %d COINS" % [Quests.rank_name(), Quests.xp, GameState.coins], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.92, 1.0, 0.75))
	else: draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.03, 0.06, 0.55))
	if black > 0.0: draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, black))
