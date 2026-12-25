class_name TotemPlate extends Area2D
## A stone pressure plate in front of a totem. Anything sinks it a little, but it only wakes its totem when the
## stone box with the same symbol (StoneBox) rests on it: then the little symbol carved in its front glows.
## Anything else on it (the player, another box) only presses it down. Stands on its node.

## 0 moon, 1 sun, 2 blood: the symbol it wants.
@export_range(0, 2) var index := 0

const W := 56
const SNAP := 18.0                     # how near the middle of the plate the stone has to be
const STONE := [Color8(142, 144, 144), Color8(121, 133, 133), Color8(106, 111, 109), Color8(88, 97, 95)]
const MOSS := Color8(35, 126, 98)
# the symbols in 5x5 pixels, carved into the front of the plate
const GLYPHS := [
	["..##.", ".#...", ".#...", ".#...", "..##."],   # moon
	["#.#.#", ".###.", "#####", ".###.", "#.#.#"],   # sun
	["#...#", "##.##", ".###.", ".###.", "..#.."],   # blood
]

var pressed := false
var satisfied := false
var sink := 0.0
var light := 0.0

func _ready() -> void:
	collision_mask = 255
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(W - 8, 16)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	add_child(shape, false, Node.INTERNAL_MODE_FRONT)

func _physics_process(delta: float) -> void:
	pressed = false
	satisfied = false
	for b in get_overlapping_bodies():
		if b is CharacterBody2D:                        # the player or a box
			pressed = true
			if b is StoneBox and (b as StoneBox).symbol == index and absf(b.global_position.x - global_position.x) < SNAP: satisfied = true
	var s := move_toward(sink, 3.0 if pressed else 0.0, delta * 30.0)
	var l := move_toward(light, 1.0 if satisfied else 0.0, delta * 3.0)
	if s != sink or l != light:
		sink = s
		light = l
		queue_redraw()

func _draw() -> void:
	var col: Color = Totem.COLORS[index]
	# base slab, sunk into the ground
	draw_rect(Rect2(-W / 2.0, -6, W, 6), STONE[2])
	draw_rect(Rect2(-W / 2.0, -6, W, 1), STONE[3])
	draw_rect(Rect2(-W / 2.0, -6, 1, 6), STONE[3])
	draw_rect(Rect2(W / 2.0 - 1, -6, 1, 6), STONE[3])
	draw_rect(Rect2(-W / 2.0, -7, 5, 1), MOSS)
	draw_rect(Rect2(W / 2.0 - 7, -7, 6, 1), MOSS)
	# the plate on top, which sinks
	var top := -13.0 + roundf(sink)
	draw_rect(Rect2(-W / 2.0 + 4, top, W - 8, -6 - top), STONE[0])
	draw_rect(Rect2(-W / 2.0 + 4, top, W - 8, 1), Color8(166, 168, 168))
	draw_rect(Rect2(-W / 2.0 + 4, -7, W - 8, 1), STONE[1])
	# its symbol, carved into the front; glowing when the right stone is on it
	var glyph: Array = GLYPHS[index]
	var c := STONE[3].lerp(col, light)
	for y in 5:
		for x in 5:
			if (glyph[y] as String)[x] == "#": draw_rect(Rect2(x - 2, top + 1 + y, 1, 1), c)
	if light > 0.0:
		draw_rect(Rect2(-W / 2.0 + 4, top - 1, W - 8, 1), Color(col, 0.5 * light))
