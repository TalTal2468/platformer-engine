class_name MistFall extends Node2D
## A thin waterfall down over the way. It carries whoever walks into it back to the left. Enough weight in any one of its bowls
## lifts a bough up into it, and it is dry underneath. The node stands on the ground, in the middle of the fall.

@export var bowls: Array[NodePath] = []
@export var need := 1
@export var wide := 130.0
@export var from := 1300.0                      ## how far up it comes from
const ROOF := 250.0

var lift := 0.0                                  # 0 wet .. 1 dry
var open_for_good := false
var clock := 0.0
var came := 0.0
var player: Player
var sound: AudioStreamPlayer2D
var front: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	process_physics_priority = 20
	front = Node2D.new()
	front.z_index = 5
	front.draw.connect(draw_water)
	add_child(front)
	sound = AudioStreamPlayer2D.new()
	sound.stream = Sfx.looped("waterfall")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -16.0
	sound.max_distance = 1100.0
	add_child(sound)
	sound.play()

func held_up() -> bool:
	return open_for_good or bowls.any(func(b: NodePath) -> bool: return (get_node(b) as RootBowl).weight() >= need)

func _physics_process(delta: float) -> void:
	clock += delta
	lift = move_toward(lift, 1.0 if held_up() else 0.0, delta * 1.4)
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null or absf(player.global_position.x - global_position.x) > 1500.0: return
	front.queue_redraw()
	queue_redraw()
	var x := player.global_position.x - global_position.x
	var half := wide / 2.0 + 14.0
	if absf(x) > half + 60.0: came = signf(x)
	var wet := lift < 0.7 or player.global_position.y < global_position.y - ROOF * lift - 10.0
	if not wet or absf(x) > half or player.is_dead: return
	player.is_dashing = false
	player.dash_bursts = 0
	player.velocity.x = -360.0
	if came < 0.0: player.global_position.x = minf(player.global_position.x, global_position.x - half + 6.0)
	else: player.global_position.x -= 460.0 * delta

func _draw() -> void:                                 # the bough, grown out of the rock behind
	var y := snappedf(lerpf(-34.0, -ROOF, smoothstep(0.0, 1.0, lift)), 2.0)
	for s: float in [-1.0, 1.0]: for k in 2: GroveKit.bough(self, Vector2(s * (70.0 - k * 44.0), y - 40.0 - k * 14.0), s > 0.0)
	for i in 30:
		var u := absf(i - 14.5) / 14.5
		var t := 24.0 - 12.0 * u
		var x := (i - 15) * 8.0
		draw_rect(Rect2(x, y + 14.0 * u * u, 8, t + 4), Color8(62, 34, 34))
		draw_texture_rect_region(GroveGround.FILLS[1], Rect2(x, y + 14.0 * u * u + 2, 8, t), Rect2(x / 2.0, 0, 4, t / 2.0))

func draw_water() -> void:
	var y1 := snappedf(lerpf(0.0, -ROOF - 14.0, smoothstep(0.1, 0.9, lift)), 2.0)
	var w := wide / 2.0
	front.draw_rect(Rect2(-w, -from, wide, from + y1), Color(0.62, 0.86, 0.9, 0.5))
	for i in int(wide / 6.0):
		var x := -w + i * 6.0
		var k := fposmod(sin(i * 12.9) * 43.7, 1.0)
		var y := -from + fposmod(clock * (640.0 + k * 260.0) + k * 900.0, 150.0) - 150.0
		while y < y1:
			var a := maxf(y, -from)
			var z := minf(y + 40.0 + k * 60.0, y1)
			if z > a: front.draw_rect(Rect2(x, snappedf(a, 2.0), 2.0 + 2.0 * floorf(k * 2.0), snappedf(z - a, 2.0)), Color(0.93, 1.0, 1.0, 0.45 + 0.3 * k))
			y += 150.0
	for s: float in [-w - 4, w]: front.draw_rect(Rect2(s, -from, 4, from + y1), Color(0.9, 1.0, 1.0, 0.35))
	for i in 12:                                       # spray where it lands, and off the bough's ends
		var k := fposmod(clock * 1.7 + i * 0.37, 1.0)
		var x := (fposmod(sin(i * 7.7) * 91.3, 1.0) - 0.5) * (wide + 30.0)
		if lift > 0.5: x = signf(x) * (104.0 + absf(x) * 0.3)
		front.draw_rect(Rect2(snappedf(x + x * 0.4 * k, 2.0), snappedf(y1 - 40.0 * k * (1.0 - k) * 2.0 - 4.0 + (lift * 130.0 * k * k if lift > 0.5 else 0.0), 2.0), 6, 4), Color(0.95, 1.0, 1.0, 0.8 * (1.0 - k)))
