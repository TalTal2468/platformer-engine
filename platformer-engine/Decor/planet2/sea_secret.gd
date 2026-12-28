class_name SeaSecret extends Node2D
## A small hidden place: a hollow behind a cover that looks like the rock (or the hull) round it and fades once the
## cadet is in. A faint light blinks by the way in, so that a careful eye finds it. Finding it shows how many are left.
## The hole itself is in the rock's outline or the lab's solids(); this is the back wall, the cover and the way in.

enum Kind { ROCK, HULL, PANEL, WRECK }

@export var kind := Kind.ROCK
## The hollow, as an outline (world px).
@export var hollow: PackedVector2Array = []
## ROCK: the outline of the whole rock as it looks from outside (the cover is cut to it).
@export var rock: PackedVector2Array = []
## Where the light by the way in is.
@export var glint := Vector2.ZERO
## ROCK: part of the ground, with its strata.
@export var strata := false
## What the cadet says on finding it.
@export var line := ""
## HULL: how far down the hull goes there (the cover reaches as far).
@export var hull_end := 0.0
## A grate over the way in (HULL): it lies there until it is lifted with F. No size: no grate.
@export var grate := Rect2()
@export var tone := 1.0

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")

var found := false
var hollow_out := PackedVector2Array()
var open := 1.0                    # how solid the cover is
var lifted := false
var slide := 0.0
var clock := 0.0
var step := 0.0
var key_was_down := true
var box := Rect2()
var cover: Node2D
var glow: Node2D
var lid: StaticBody2D
var prompt: WallSign
var ocean: Ocean

func _ready() -> void:
	add_to_group("sea_secrets")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	box = Rect2(hollow[0], Vector2.ZERO)
	for p in hollow: box = box.expand(p)
	found = GameState.was_taken(self)
	if kind == Kind.ROCK:
		var back := stone(0)
		back.color = Color(0.3, 0.34, 0.42)
		back.modulate = Color(0.34, 0.38, 0.48)
		add_child(back)
		var wide := Geometry2D.offset_polygon(hollow, 20.0)       # over the hollow's own edges too, but not out past the rock
		var cut := Geometry2D.intersect_polygons(wide[0], rock) if wide.size() > 0 else []
		if cut.size() > 0: hollow_out = cut[0]
	cover = stone(4) if kind == Kind.ROCK else Node2D.new()
	cover.z_index = 4
	cover.z_as_relative = false
	if kind != Kind.ROCK: cover.draw.connect(draw_cover)
	add_child(cover)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.z_index = 4
	glow.z_as_relative = false
	glow.draw.connect(draw_glow)
	add_child(glow)
	if kind == Kind.WRECK: LabArt.solid(self, [Rect2(box.position.x - 14.0, box.position.y - 12.0, box.size.x + 14.0, 12), Rect2(box.position.x - 14.0, box.position.y, 14, box.size.y)])
	if grate.has_area():
		lid = LabArt.solid(self, [grate])
		prompt = MiningState.prompt(self, "F - LIFT THE GRATE", NodePath(""), LabArt.GLOW)
		prompt.material = m
		prompt.global_position = Vector2(grate.get_center().x - 92.0, grate.position.y - 116.0)

func stone(z: int) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = Pix.steps(hollow if z == 0 or hollow_out.is_empty() else hollow_out)
	p.z_index = z
	p.z_as_relative = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://Decor/planet2/sea_rock.gdshader")
	m.set_shader_parameter("atlas", preload("res://Assets/Planet1/terrain.png"))
	m.set_shader_parameter("ground", strata)
	p.material = m
	return p

func _process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null: return
	var pl := ocean.player
	var me := pl.global_position + Vector2(0, -25)
	visible = box.get_center().distance_to(me) < 1100.0
	if not visible: return
	clock += delta
	var within := Geometry2D.is_point_in_polygon(me, hollow)
	if within and not found and not pl.is_dead: find()
	open = move_toward(open, 0.0 if within else (0.55 if found else 1.0), delta * 3.5)
	cover.modulate.a = open
	if lid:
		var near := absf(me.x - grate.get_center().x) < 48.0 and absf(pl.global_position.y - grate.position.y) < 8.0 and pl.can_move and pl.is_on_floor() and not lifted
		prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 8.0)
		var down := Input.is_action_pressed("interact")
		if near and down and not key_was_down:
			lifted = true
			lid.queue_free()
			Sfx.play(self, TritusSfx.sound("creak"), -8.0)
		key_was_down = down
	if lifted and slide < 1.0:
		slide = move_toward(slide, 1.0, delta * 3.0)
		cover.queue_redraw()
	step += delta
	if step > 1.0 / 20.0:
		step = 0.0
		glow.queue_redraw()

func find() -> void:
	found = true
	GameState.take(self)
	Quests.secret(self)
	if ocean and ocean.player: ocean.player.collect_coin(2 + 3 * Upgrades.get_level("salvager"))
	var all := get_tree().get_nodes_in_group("sea_secrets")
	var n := 0
	for q in all: n += int((q as SeaSecret).found)
	ocean.title("SECRET %d / %d" % [n, all.size()])
	Sfx.play_part(self, "mystery", -4.0)
	if line != "": MiningState.say(self, line)

func _draw() -> void:                    # what is behind the cover
	if kind == Kind.ROCK: return
	if kind == Kind.WRECK:
		draw_wreck_inside()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(box.position.x)
	LabArt.plates(self, box, rng, tone * 0.34)
	for k in 3: LabArt.box(self, Rect2(box.position.x, box.position.y + 6.0 + k * 8.0, box.size.x, 4), LabArt.shade_of(LabArt.HULL, tone * (0.3 + 0.06 * k)))
	LabArt.growth(self, box.position.x, box.end.x, box.end.y, 0.4)

func draw_cover() -> void:
	if kind == Kind.WRECK:
		draw_wreck_skin()
		return
	if kind == Kind.PANEL:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		LabArt.plates(cover, box, rng, tone * 0.5)
		LabArt.growth(cover, box.position.x, box.end.x, box.end.y, 0.7)
		return
	var top := grate.position.y
	LabArt.deck(cover, Rect2(box.position.x, top, box.size.x, maxf(box.end.y, hull_end) - top), tone)
	# the grate, and the dark under its bars; lifted, it lies beside the hole
	var g := Rect2(grate.position.x + roundf(slide * 33.0) * 2.0, top - 4.0 * float(slide > 0.0), grate.size.x, 8)
	cover.draw_rect(Rect2(grate.position.x, top, grate.size.x, 28), Color(0.02, 0.03, 0.05))
	cover.draw_rect(g, LabArt.EDGE)
	for k in int(g.size.x / 8.0): cover.draw_rect(Rect2(g.position.x + 2.0 + k * 8.0, g.position.y + 2.0, 4, 4), LabArt.shade_of(LabArt.PALE, tone))

## The way in has a small light; once it is found, only its trace.
func draw_glow() -> void:
	if glint == Vector2.ZERO: return
	var a := 0.12 if found else 0.35 + 0.4 * pow(0.5 + 0.5 * sin(clock * 1.9), 3.0)
	glow.draw_texture_rect(LabArt.HALO, Rect2(glint - Vector2(34, 34), Vector2(68, 68)), false, Color(LabArt.GLOW, 0.4 * a))
	for q: Vector2 in [Vector2(0, -6), Vector2(-4, -2), Vector2(4, -2), Vector2(0, 2), Vector2(0, 6)]: glow.draw_rect(Rect2((glint + q).snapped(Vector2(2, 2)) - Vector2(1, 1), Vector2(2, 2)), Color(LabArt.GLOW, a))

# ---------------------------------------------------------------- the ASTRA-4 lander
func draw_wreck_inside() -> void:
	var r := box
	draw_rect(Rect2(r.position - Vector2(14, 12), r.size + Vector2(14, 24)), Color8(20, 24, 32))
	draw_rect(r, Color8(34, 40, 50))
	for k in 5: draw_rect(Rect2(r.position.x + 14.0 + k * 34.0, r.position.y, 4, r.size.y), Color8(24, 29, 38))
	draw_rect(Rect2(r.position.x + 8.0, r.end.y - 34.0, 34, 34), Color8(58, 64, 74))               # a seat and a dead screen
	draw_rect(Rect2(r.position.x + 8.0, r.end.y - 62.0, 10, 30), Color8(72, 78, 88))
	draw_rect(Rect2(r.position.x + 60.0, r.position.y + 14.0, 40, 24), Color8(14, 18, 26))
	draw_rect(Rect2(r.position.x + 62.0, r.position.y + 16.0, 36, 2), Color8(66, 88, 100))

func draw_wreck_skin() -> void:
	var o := box.position - Vector2(14, 12)
	var w := box.size.x + 14.0
	var h := box.size.y + 24.0
	var pale := Color8(150, 154, 156)
	var y := 0.0
	while y < h:                                            # a rounded nose on the left, torn open on the right
		var u := absf(y / h - 0.45) * 2.0
		var nose := roundf(20.0 * u * u / 2.0) * 2.0
		var torn := roundf((6.0 + 10.0 * fposmod(sin(y * 1.3) * 43.7, 1.0)) / 2.0) * 2.0
		cover.draw_rect(Rect2(o.x + nose, o.y + y, w - nose - torn, 4), pale.darkened(0.12 + 0.5 * y / h))
		cover.draw_rect(Rect2(o.x + nose, o.y + y, 4, 4), Color8(24, 28, 36))
		y += 4.0
	cover.draw_rect(Rect2(o.x + 16.0, o.y, w - 28.0, 2), pale.lightened(0.2))
	cover.draw_rect(Rect2(o.x + 24.0, o.y + 22.0, w - 60.0, 8), Color8(176, 92, 48))
	for k in 6: cover.draw_rect(Rect2(o.x + 34.0 + k * 28.0, o.y + 8.0, 2, h - 18.0), Color(0.1, 0.12, 0.16, 0.5))
	cover.draw_string(FONT, o + Vector2(44, 62), "ASTRA-4", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color8(44, 50, 60))
	for k in 26: cover.draw_rect(Rect2((o + Vector2(20.0 + fposmod(k * 47.0, w - 50.0), h * (0.5 + 0.45 * fposmod(k * 0.37, 1.0)))).snapped(Vector2(2, 2)), Vector2(4 + k % 3 * 4, 4)), Color(0.42, 0.24, 0.14, 0.6) if k % 3 else Color(0.16, 0.44, 0.34, 0.8))
