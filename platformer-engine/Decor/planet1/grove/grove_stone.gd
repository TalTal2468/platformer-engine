class_name GroveStone extends Node2D
## A stone the builders left, with a picture cut into it. F: the cadet says what they make of it.
@export_multiline var words: Array[String] = []
@export var picture := 0
@export var reach := 80.0
var prompt: WallSign
var player: Player
var before := true
var clock := 0.0
var glow := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	prompt = MiningState.prompt(self, "F - LOOK AT IT", NodePath(), GroveKit.GLOW)

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null or absf(player.global_position.x - global_position.x) > 1300.0: return
	var near := player.can_move and player.global_position.distance_to(global_position) < reach
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		GroveKit.keep("seen", String(name))
		for w in words: MiningState.say(self, w)
		Sfx.play_part(self, "mystery", -26.0, 0.0, 3.0)
	before = down
	glow = move_toward(glow, 1.0 if near or GameState.grove.get("seen", {}).has(String(name)) else 0.25, delta * 2.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-80, -190)).round()
	queue_redraw()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	var ink := Color8(56, 44, 42)
	for i in 18:                                      # the slab
		var half := 46.0 + (4.0 if i > 14 else 0.0) - (8.0 - i * 4.0 if i < 2 else 0.0)
		b(-half - 2, -146 + i * 8, half * 2 + 4, 9, ink)
		b(-half, -144 + i * 8, half * 2, 8, Color8(112, 98, 90) if (i / 4) % 2 else Color8(122, 108, 98))
		b(-half, -144 + i * 8, 4, 8, Color8(172, 156, 142))
		b(half - 6, -144 + i * 8, 6, 8, Color8(88, 76, 70))
	for k in 5: draw_texture_rect_region(GroveGround.TOPS[0], Rect2(-46 + k * 18, -156, 20, 34), Rect2(k * 21, 0, 10, 17))
	var g := Color(GroveKit.GLOW, 0.25 + 0.7 * glow * (0.85 + 0.15 * sin(clock * 2.0)))
	match picture:
		0:                                              # eleven trees, one like the other
			for k in 11:
				b(-33 + k * 6, -90 - (k % 2) * 4, 2, 40, g)
				b(-37 + k * 6, -100 - (k % 2) * 4, 10, 8, g)
		1:                                              # a world with nothing on it, and a ship over it
			for k in 24:
				var p := Vector2.from_angle(TAU * k / 24.0) * 26.0
				b(roundf(p.x) - 2, roundf(p.y) - 66, 4, 4, g)
			b(-4, -122, 8, 4, g)
			b(-8, -118, 16, 4, g)
			for k in 3: b(-2, -110 + k * 6, 2, 3, g)
		2:                                              # a tree breathing out
			b(-2, -78, 4, 40, g)
			for k in 5: b(-15 + k * 6, -88 + absf(k - 2) * 4, 6, 8, g)
			for k in 4:
				b(-30 + k * 16, -116 + (k % 2) * 8, 10, 2, g)
				b(-26 + k * 16, -110 + (k % 2) * 8, 8, 2, g)
		3:                                              # someone standing under it, small, looking up
			b(8, -110, 6, 76, g)
			for k in 6: b(-14 + k * 8, -122 + absf(k - 2.5) * 4, 10, 10, g)
			b(-26, -46, 4, 10, g)
			b(-26, -52, 4, 4, g)
		4: for j in 11: var p := Vector2.from_angle(TAU * j / 11.0 - PI / 2) * 32.0; b(roundf(p.x) - 3, roundf(p.y) - 76, 6, 6, g); GroveKit.cord(self, Vector2(p.x, p.y - 74), Vector2(0, -74), 0.0, Color(g, g.a * 0.5), 2.0)        # all joined to one
