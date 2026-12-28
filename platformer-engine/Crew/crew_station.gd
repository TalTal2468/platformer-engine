extends Node2D
## Physical, local-only interactions; no changes to the player's controller.
@export var role := "mira"
@export var title := "MIRA"
@export var outdoor := false
## How much higher the name hangs (over what stands behind them).
@export var sign_up := 0.0
## Where they stroll to while nobody is near, from where they were put.
@export var stops := PackedFloat32Array([0.0])
## Which of those is a place to work at, facing right (-1: none).
@export var bench := -1
const SCALE := 1.5            # the cadet's
const SIGN_X := {"map": 0.0, "archive": 64.0, "drones": 4.0, "outfit": 16.0, "wardrobe": 0.0}      # the signs hang in the middle of their rooms
const USE := {"map": "F - STAR MAP", "archive": "F - READ", "drones": "F - DRONES", "outfit": "F - FITTINGS", "wardrobe": "F - WARDROBE"}
var player
var prompt: WallSign
var panel
var clock := 0.0
var was_down := true
var left := false
var home := 0.0
var goal := 0
var rest := 2.0
var pose := "idle"
var greet := 0.0           # they have just seen the cadet: a hop, and happy eyes
var seen := false
var glance := 0
var mood := ""

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	panel = get_tree().current_scene.get_node_or_null("CrewPanel") if get_tree().current_scene else null
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = position.x * 0.01                       # they don't all breathe together
	home = position.x
	add_to_group("crew_station")
	var person := People.WHO.has(role)
	put(title, 20, Vector2(SIGN_X.get(role, 0.0), -124.0 - sign_up if outdoor else (-104.0 if person else -344.0)))
	prompt = put("F - TALK" if person else USE[role], 10, Vector2(0, -92.0 if outdoor else (-126.0 if person else -92.0)))
	prompt.z_index = 4
	prompt.hide()

func put(words: String, font_size: int, at: Vector2) -> WallSign:
	var s := WallSign.new()
	s.text = words
	s.font_size = font_size
	s.position = (at - Vector2(PixelUI.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0 + 10.0, 0)).round()
	add_child(s)
	return s

func _process(delta: float) -> void:
	if not is_instance_valid(player): return
	clock += delta
	var near: bool = player.global_position.distance_to(global_position) < 90 and player.can_move and not player.is_dead and not Letterbox.busy(self) and nearest()
	prompt.visible = near
	var down := Input.is_action_pressed("interact")
	if near and down and not was_down: activate()
	was_down = down
	if People.WHO.has(role): live(delta)

func activate() -> void:
	match role:
		"map":
			get_tree().current_scene.take_helm()
		"drones":
			get_tree().current_scene.get_node("FieldKit").open()
		"wardrobe":
			var w := get_tree().current_scene.get_node_or_null("Wardrobe")
			if w == null:
				w = preload("res://Suits/wardrobe.gd").new()
				w.name = "Wardrobe"
				get_tree().current_scene.add_child(w)
			w.open()
		_:
			if not is_instance_valid(panel): panel = get_tree().current_scene.get_node_or_null("CrewPanel")
			if panel == null:                              # (most cities have none of their own)
				panel = preload("res://Crew/crew_panel.gd").new()
				panel.name = "CrewPanel"
				get_tree().current_scene.add_child(panel)
			panel.open(role)

## Two of them close together: only the nearer one answers.
func nearest() -> bool:
	var mine := player.global_position.distance_to(global_position) as float
	for s: Node2D in get_tree().get_nodes_in_group("crew_station"):
		if s != self and player.global_position.distance_to(s.global_position) < mine: return false
	return true

## What they do with themselves: potter about, look round, stop and turn to the cadet when they come by.
func live(delta: float) -> void:
	greet = maxf(greet - delta, 0.0)
	var side: float = player.global_position.x - global_position.x
	var by := absf(side) < (150.0 if seen else 120.0) and absf(player.global_position.y - global_position.y) < 160.0
	if by and not seen: greet = 1.3
	seen = by
	mood = ""
	glance = 0
	pose = "idle"
	if by:
		if absf(side) > 12.0: left = side < 0.0
		if greet > 0.0 or (is_instance_valid(panel) and panel.owns_pause): mood = "happy"
		elif player.global_position.y < global_position.y - 70.0: mood = "up"
	else:
		var to: float = home + stops[goal] - position.x
		if absf(to) > 2.0:
			pose = "walk"
			left = to < 0.0
			position.x += signf(to) * minf(absf(to), 52.0 * delta)
			rest = randf_range(2.5, 6.0) * (1.8 if goal == bench else 1.0)
		else:
			rest -= delta
			if goal == bench:
				left = false
				mood = "busy"
			else: glance = [0, 0, 1, 1, 0, -1, -1, 0][int(clock * 0.9) % 8]
			if rest <= 0.0: goal = (goal + 1 + randi() % maxi(stops.size() - 1, 1)) % stops.size()
	queue_redraw()

func _draw() -> void:
	if not People.WHO.has(role): return
	var hop := absf(sin(greet * 9.6)) * 10.0 if greet > 0.65 else 0.0
	var beat := clock * (0.62 if pose == "walk" else 1.0)
	Explorer.paint(self, Vector2(0, -hop), role, pose, beat, SCALE, left)
	Explorer.eyes(self, Vector2(0, -hop), role, pose, beat, SCALE, left, glance, mood, clock)
	if role == "samir": falcon(Vector2(-11.0 if left else 11.0, -44.0 - hop))
	var sign_now := Quests.badge(role)                                             # something new to do ("!"), or something to hand in ("?")
	if sign_now != "" and not (is_instance_valid(panel) and panel.owns_pause):
		var at := Vector2(18, -72 + roundf(sin(clock * 3.0) * 2.0) * 2.0)
		draw_rect(Rect2(at, Vector2(22, 26)), PixelUI.BG)
		draw_rect(Rect2(at, Vector2(22, 26)), PixelUI.GOLD, false, 2.0)
		draw_string(PixelUI.font(), at + Vector2(7, 20), sign_now, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)
	if mood == "busy" and role == "mira" and fmod(clock, 1.6) < 0.9:                 # sparks from what she mends
		for i in 7:
			var t := fposmod(clock * 2.6 + i * 0.37, 1.0)
			var at := Vector2(44.0 + (i * 5 % 9 - 4) * 6.0 * t, -64.0 - (18.0 + i * 3.0) * t + 46.0 * t * t).snapped(Vector2(2, 2))
			draw_rect(Rect2(at, Vector2(2, 2) if t > 0.4 else Vector2(4, 2)), Color("fff2b0") if t < 0.35 else Color("ff9a4a"))
		draw_rect(Rect2(40, -68, 6, 6), Color.WHITE if fmod(clock * 13.0, 1.0) < 0.5 else Color("8fe6ee"))

## Noor, on Samir's shoulder: she looks round, and shakes out her wings now and then.
func falcon(at: Vector2) -> void:
	var turn := -1.0 if int(clock * 0.4) % 3 == 0 else 1.0
	var flap := fmod(clock, 9.0) < 0.8
	var brown := Color8(150, 104, 72)
	for q: Array in [[-6, -16, 10, 14, brown], [-4, -12, 6, 10, Color8(240, 224, 196)], [-4, -22, 8, 8, Color8(92, 66, 60)], [4, -18, 4, 2, Color8(250, 200, 80)], [0, -20, 2, 2, Color8(250, 240, 210)], [-10, -6, 6, 10, Color8(92, 66, 60)], [-2, -2, 2, 4, Color8(250, 200, 80)]]:
		draw_rect(Rect2(at + Vector2(q[0] if turn > 0.0 else -q[0] - q[2], q[1]), Vector2(q[2], q[3])), q[4])
	if flap:
		var up := 10.0 if int(clock * 14.0) % 2 else -2.0
		for s: float in [-1.0, 1.0]: for i in 3: draw_rect(Rect2(at + Vector2(s * (8.0 + i * 6.0) - 3.0, -14.0 - up * i * 0.5), Vector2(6, 8 - i * 2)), brown if i < 2 else Color8(92, 66, 60))
