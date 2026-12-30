class_name FallsDoor extends Node2D
## ARCADIA after its story is done. A new stream runs to the storm canyon over a rock with a gap in it: the way into the grown wood
## (grove.tscn). And what stands before the canyon stays solved from then on: the gap is bridged, the totems are awake.
## Before that, none of it is there. A node in planet_1.tscn, by the rim.

static var arriving := false                  ## the cadet comes out here, instead of landing

@export var totems: NodePath
@export var intro: NodePath
@export var rim := 380.0                          ## how far the canyon's edge is, to the right
@export var bridge := Rect2()                    ## planks to lay over the first gap (world): from its left edge, one row
const ART := preload("res://Assets/Planet1/grove/falls_rock.png")
const PLANK := preload("res://plank_block.tscn")

var open := false
var player: Player
var prompt: WallSign
var part := 0.0
var clock := 0.0
var before := true
var leaving := false
var sound: AudioStreamPlayer2D
var said := false

func _enter_tree() -> void:                     # before anything in the level is ready
	open = GameState.planets_done.has("arcadia")
	if not open:
		arriving = false
		return
	var t := get_node_or_null(totems) as TotemPuzzle
	if t: t.solved = true
	if arriving:
		var film := get_node_or_null(intro)
		if film: film.set("play_on_start", false)
		(owner.get_node("Player") as Node2D).position = global_position + Vector2(0, -2)

func _ready() -> void:
	visible = open
	set_process(open)
	arriving = false
	if not open: return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt = MiningState.prompt(self, "F - INTO THE GAP", NodePath(), GroveKit.GLOW)
	sound = AudioStreamPlayer2D.new()
	sound.stream = Sfx.looped("waterfall")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -14.0
	sound.max_distance = 900.0
	add_child(sound)
	sound.play()
	if bridge.size.x > 0.0:
		for i in int(ceilf(bridge.size.x / 32.0)):
			var b := PLANK.instantiate() as Node2D
			b.name = "OldPlank%d" % i
			get_parent().add_child.call_deferred(b)
			b.position = bridge.position + Vector2(16.0 + i * 32.0, 16.0)

static func fade_to(host: Node, scene: String) -> void:
	var p := host.get_tree().get_first_node_in_group("player") as Player
	if p: p.freeze_player()
	var layer := CanvasLayer.new()
	layer.layer = 20
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	host.add_child(layer)
	var t := host.create_tween()
	t.tween_property(black, "color:a", 1.0, 0.6)
	t.tween_callback(func() -> void: host.get_tree().change_scene_to_file.call_deferred(scene))

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var d := player.global_position - global_position
	if absf(d.x) > 1500.0: return
	var close := absf(d.x) < 150.0 and absf(d.y) < 160.0
	part = move_toward(part, 1.0 if close else 0.0, delta * 2.6)
	if close and not said and player.can_move:
		said = true
		if not GameState.grove.has("camp"): MiningState.say(self, "This stream wasn't here before. And there's a gap behind the water... with a light in it. A green one.")
	var near := player.can_move and not leaving and absf(d.x) < 60.0 and absf(d.y) < 70.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		leaving = true
		fade_to(self, "res://grove.tscn")
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-90, -190)).round()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(ART, Rect2(-150, -276, 300, 284), false)
	var g := 0.6 + 0.4 * sin(clock * 1.6)
	for r: Array in [[30, 0.12], [20, 0.2], [9, 0.55]]: draw_rect(Rect2(-r[0], -52 - r[0], r[0] * 2, r[0] * 2), Color(0.4, 1.0, 0.76, r[1] * g * (0.35 + 0.65 * part)))
	for i in 12:                                              # the falls over the gap; they part for whoever stands before them
		var x := -48.0 + i * 8.0
		var s := signf(x + 4.0)
		var at := snappedf(x + s * 26.0 * part, 2.0)
		var k := fposmod(sin(i * 12.9) * 43.7, 1.0)
		draw_rect(Rect2(at, -196, 8, 196), Color(0.55, 0.82, 0.88, 0.62))
		var y := fposmod(clock * (330.0 + 90.0 * k) + k * 200.0, 66.0) - 66.0
		while y < 196.0:
			var a := maxf(y, 0.0)
			var z := minf(y + 34.0, 196.0)
			if z > a: draw_rect(Rect2(at + 2, -196 + snappedf(a, 2.0), 4, snappedf(z - a, 2.0)), Color(0.95, 1.0, 1.0, 0.8))
			y += 66.0
	draw_rect(Rect2(-52, -200, 104, 8), Color(0.72, 0.92, 0.95, 0.9))
	for i in int((rim + 60.0) / 8.0):                       # the stream, along to the canyon's edge
		var x := -60.0 + i * 8.0
		var h := 2.0 * roundf(0.8 * sin(clock * 5.0 - i * 0.6))
		draw_rect(Rect2(x, -4 + h * 0.5, 8, 10), Color(0.38, 0.7, 0.76, 0.9))
		if (i * 7 + int(clock * 9.0)) % 11 < 3: draw_rect(Rect2(x, -4 + h * 0.5, 8, 2), Color(0.94, 1.0, 1.0, 0.9))
	for i in 5:                                               # and over it
		var y := fposmod(clock * 300.0 + i * 31.0, 60.0)
		draw_rect(Rect2(rim - 2 + i * 4, 0, 4, 420), Color(0.5, 0.8, 0.86, 0.7))
		while y < 400.0:
			draw_rect(Rect2(rim - 2 + i * 4, snappedf(y, 2.0), 4, 24), Color(0.95, 1.0, 1.0, 0.7))
			y += 60.0
	for i in 8:
		var u := fposmod(clock * 1.5 + i * 0.29, 1.0)
		draw_rect(Rect2(snappedf(-50.0 + i * 13.0 + 8.0 * u, 2.0), snappedf(-26.0 * u * (1.6 - u), 2.0) - 4, 4, 4), Color(0.95, 1.0, 1.0, 0.8 * (1.0 - u)))
