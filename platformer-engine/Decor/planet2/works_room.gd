class_name WorksRoom extends Node2D
## What the drowned works' rooms share: a glow layer, one prompt, and the F key. In _process: begin(), then ask() for
## whatever is in reach, then end().

var works: DrownedWorks
var ocean: Ocean
var me := Vector2.ZERO             # the cadet's middle
var clock := 0.0
var step := 0.0
var asked := false
var down := false
var was_down := true
var glow: Node2D
var prompt: WallSign

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.z_index = 2
	glow.z_as_relative = false
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	prompt = MiningState.prompt(self, "F", NodePath(""), LabArt.GLOW)
	prompt.material = m
	var n := get_parent()
	while n and not n is DrownedWorks: n = n.get_parent()
	works = n

func begin(delta: float) -> bool:
	ocean = works.ocean
	if ocean == null or ocean.player == null: return false
	visible = works.awake
	if not visible: return false
	me = ocean.player.global_position + Vector2(0, -25)
	clock += delta
	asked = false
	down = Input.is_action_pressed("interact")
	return true

## Offers something at p (within r of the cadet). True on the frame F goes down.
func ask(words: String, p: Vector2, r := 52.0) -> bool:
	if asked or me.distance_to(p) > r or not ocean.player.can_move or ocean.player.is_dead: return false
	asked = true
	if prompt.text != words: prompt.text = words
	prompt.global_position = p + Vector2(-20.0 - 4.6 * words.length(), -100.0)
	return down and not was_down

func end(delta: float) -> void:
	was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if asked else 0.0, delta * 8.0)
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()

func draw_glow() -> void:
	pass

## A wheel on a stalk that F turns.
func wheel(p: Vector2, turn: float, col: Color) -> void:
	for k in 8: glow.draw_rect(Rect2((p + Vector2.from_angle(TAU * k / 8.0 + turn) * 12.0).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), col)
	glow.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col.darkened(0.3))
