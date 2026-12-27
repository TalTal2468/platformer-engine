class_name PortCrane extends Node2D
## The gantry over the ship: a box on its wires goes along the beam and back, by itself, and carries whoever stands on it.
## This node: the top left of its picture.

const ART := preload("res://Assets/earth/nordhavn/gantry.png")
const RAIL := 120.0                       # the underside of the beam, from here

@export var from := 230.0                 # the middle of the box, at one end and the other
@export var to := 830.0
@export var drop := 200.0                 # its top, below the beam
@export var time := 3.2                   # across (s)
@export var rest := 1.1                   # and how long it stands there
@export var next: NodePath                # the pallet after it: with somebody aboard it waits for that to light up

var body: AnimatableBody2D
var clock := 0.0
var at := 0.0

func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body = AnimatableBody2D.new()
	body.sync_to_physics = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(152, 14)
	shape.shape = rect
	shape.position = Vector2(0, 7)
	shape.one_way_collision = true
	body.add_child(shape)
	body.position = Vector2(from, RAIL + drop)
	add_child(body)
	var box := Node2D.new()
	box.z_as_relative = false
	box.z_index = -1
	box.draw.connect(draw_box.bind(box))
	body.add_child(box)

func _physics_process(delta: float) -> void:
	clock += delta
	var t := fposmod(clock, 2.0 * (time + rest))
	if t >= time and t < time + delta * 1.5 and aboard():
		var pallet := get_node_or_null(next) as HoverPallet
		if pallet and pallet.left < HoverPallet.HOLD - 0.1:
			clock -= t - time
			t = time
	var u := clampf(t / time, 0.0, 1.0) if t < time + rest else 1.0 - clampf((t - time - rest) / time, 0.0, 1.0)
	at = lerpf(from, to, u * u * (3.0 - 2.0 * u))
	body.position.x = at
	queue_redraw()

func aboard() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	return p != null and absf(p.global_position.x - body.global_position.x) < 100.0 and absf(p.global_position.y - body.global_position.y) < 12.0

func draw_box(on: Node2D) -> void:
	for x: float in [-60.0, 56.0]: on.draw_rect(Rect2(x, -drop + 20.0, 4, drop - 32.0), Color8(150, 180, 212))
	on.draw_rect(Rect2(-76, -12, 152, 12), Color8(82, 108, 150))                  # the grab
	on.draw_rect(Rect2(-76, -12, 152, 2), Color8(190, 214, 238))
	on.draw_rect(Rect2(-76, 0, 152, 48), Color8(214, 112, 52))
	for i in 25: on.draw_rect(Rect2(-74 + i * 6, 6, 2, 38), Color8(168, 80, 44))
	on.draw_rect(Rect2(-76, 0, 152, 4), Color8(250, 176, 104))
	on.draw_rect(Rect2(-76, 44, 152, 4), Color8(110, 48, 40))
	on.draw_rect(Rect2(-60, 22, 120, 4), Color(0.45, 1.0, 0.95))

func _draw() -> void:
	draw_texture_rect(ART, Rect2(0, 0, 880, 1020), false)
	draw_rect(Rect2(at - 40, RAIL, 80, 20), Color8(44, 60, 96))                     # the trolley
	draw_rect(Rect2(at - 40, RAIL, 80, 4), Color8(150, 180, 212))
	draw_rect(Rect2(at - 14, RAIL + 8, 28, 8), Color8(255, 226, 170) if fposmod(clock, 0.8) < 0.5 else Color8(150, 96, 60))
