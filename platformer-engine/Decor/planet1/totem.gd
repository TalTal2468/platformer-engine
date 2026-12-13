class_name Totem extends Node2D
## One of the three totems (totems.png, top to bottom: moon, sun, blood). Asleep, its symbol is a dark carving;
## lit, the symbol glows in its own colour with a slow pulsing haze and drifting sparks. Stands on its node.

@export var sheet: Texture2D = preload("res://Assets/Planet1/totems.png")
## 0 moon, 1 sun, 2 blood.
@export_range(0, 2) var index := 0
@export var lit := false

const COLORS := [Color8(158, 255, 255), Color8(255, 221, 120), Color8(223, 51, 51)]
const CELL := 128                                   # each totem's square in the sheet
const REGION := Rect2i(30, 6, 60, 122)              # the totem inside its square
const CARVED := Color8(88, 97, 95)

var tex_lit: ImageTexture
var tex_unlit: ImageTexture
var symbol_center := Vector2.ZERO
var glow := 0.0
var clock := 0.0
var sparks: CPUParticles2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := sheet.get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var cell := img.get_region(Rect2i(REGION.position + Vector2i(0, index * CELL), REGION.size))
	var unlit := cell.duplicate() as Image
	var sum := Vector2.ZERO
	var n := 0
	for y in cell.get_height():
		for x in cell.get_width():
			var c := cell.get_pixel(x, y)
			if c.a > 0.5 and is_symbol(c):
				unlit.set_pixel(x, y, CARVED)
				sum += Vector2(x + 0.5, y + 0.5)
				n += 1
	symbol_center = sum / maxi(n, 1)
	tex_lit = ImageTexture.create_from_image(cell)
	tex_unlit = ImageTexture.create_from_image(unlit)
	sparks = CPUParticles2D.new()
	sparks.amount = 14
	sparks.lifetime = 1.6
	sparks.emitting = false
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 10.0
	sparks.direction = Vector2.UP
	sparks.spread = 50.0
	sparks.gravity = Vector2(0, -12)
	sparks.initial_velocity_min = 6.0
	sparks.initial_velocity_max = 18.0
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, COLORS[index])
	fade.set_color(1, Color(COLORS[index], 0.0))
	sparks.color_ramp = fade
	sparks.position = top_left() + symbol_center
	add_child(sparks, false, Node.INTERNAL_MODE_FRONT)

## The bright symbol pixels: coloured, and not the moss.
static func is_symbol(c: Color) -> bool:
	var moss := c.g > c.r + 0.15 and c.g > c.b - 0.05 and c.s > 0.3 and c.v < 0.8
	if moss: return false
	return (c.s > 0.3 and c.v > 0.6) or (c.s > 0.3 and c.r > c.g + 0.2)

func top_left() -> Vector2:
	return Vector2(-REGION.size.x / 2.0, -REGION.size.y)

func _process(delta: float) -> void:
	clock += delta
	var was := glow
	glow = move_toward(glow, 1.0 if lit else 0.0, delta * 1.5)
	sparks.emitting = lit
	if glow > 0.0 or was > 0.0: queue_redraw()

func _draw() -> void:
	if tex_unlit == null: return
	draw_texture(tex_unlit, top_left())
	if glow <= 0.0: return
	draw_texture(tex_lit, top_left(), Color(1, 1, 1, glow))
	var col: Color = COLORS[index]
	var pulse := 0.75 + 0.25 * sin(clock * 2.4)
	for i in 3:                                       # a soft haze around the symbol
		draw_circle(top_left() + symbol_center, 9.0 + i * 6.0, Color(col, 0.14 * glow * pulse / (i + 1)))
