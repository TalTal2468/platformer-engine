@tool
class_name SwayTree extends Node2D
## A tree that sways in the wind. Put the node where the trunk meets the ground: the picture stands on it,
## its trunk centred on the node. It bends row by row, a whole art pixel at a time, so it stays crisp.

@export var texture: Texture2D = preload("res://Assets/Planet1/tree.png"):
	set(v): texture = v; measure(); queue_redraw()
## Size of one art pixel on screen.
@export var pixel_scale := 2:
	set(v): pixel_scale = maxi(1, v); queue_redraw()
## Mirror the tree.
@export var flip := false:
	set(v): flip = v; queue_redraw()
## How far the top moves in the wind, in art pixels.
@export var sway := 2.0
## Seconds for one sway back and forth.
@export var period := 3.4
## How much the branches rustle on their own, in art pixels.
@export var rustle := 0.55

const STEP := 1.0 / 15.0     # redrawn at most this often: pixel-art timing, and cheap with a whole forest
const GUST_SPEED := 240.0    # px a second: gusts roll through the forest from left to right

## 0 calm .. 1 storm: set by Rain while it rains; the trees lean further and sway harder.
static var storm := 0.0

var clock := 0.0
var tick := 0.0
var shift_top := 0.0   # current lean of the top, in art pixels
var trunk_x := 0.0     # trunk centre in the picture, in art pixels
var size := Vector2i.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tick = randf() * STEP      # so the forest doesn't all redraw on the same frame
	measure()

## Finds the trunk: the middle of the bottom few rows of the picture.
func measure() -> void:
	if texture == null: return
	size = Vector2i(texture.get_width(), texture.get_height())
	var img := texture.get_image()
	if img.is_compressed(): img.decompress()
	var lo := size.x
	var hi := 0
	for y in range(size.y - 12, size.y - 6):
		for x in size.x:
			if img.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	trunk_x = (lo + hi + 1) / 2.0 if hi >= lo else size.x / 2.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	tick += delta
	if tick < STEP: return      # (checked first: hundreds of trees, most of them far away)
	var passed := tick
	tick = 0.0
	if not on_screen(): return
	clock += passed
	shift_top = wind() * sway
	redraw_lean()

## A steady breeze leaning the trees a little to the right, slow swells on top of it, and quicker gusts.
## The time is offset by the tree's position, so each gust reaches the trees one after another.
func wind() -> float:
	var u := clock - global_position.x / GUST_SPEED
	var w := 0.3 + 0.55 * sin(u * TAU / period) + 0.25 * sin(u * TAU / (period * 0.41) + 1.3) + 0.12 * sin(u * TAU / (period * 2.6) + 0.4)
	return w * (1.0 + storm * 0.8) + storm * 0.5 + blast_push(global_position.x, clock)

func redraw_lean() -> void:
	queue_redraw()

func on_screen() -> bool:
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var w := size.x * pixel_scale
	return view.grow(64.0).intersects(Rect2(global_position - Vector2(w, size.y * pixel_scale), Vector2(w * 2, size.y * pixel_scale)))

func _draw() -> void:
	draw_rows(self, 0, size.y, Vector2.ZERO, shift_top)

## Draws picture rows [from, to) onto `canvas`, with the bottom of the picture at `origin` (trunk centred),
## leaning `lean` art pixels at the very top and less further down.
func draw_rows(canvas: CanvasItem, from: int, to: int, origin: Vector2, lean: float) -> void:
	if texture == null: return
	var s := float(pixel_scale)
	var u := clock - global_position.x / GUST_SPEED
	# rows shifted by the same whole pixel go down together as one strip
	var row := from
	var shift := row_shift(row, lean, u)
	while row < to:
		var run := 1
		var next := 0.0
		while row + run < to:
			next = row_shift(row + run, lean, u)
			if next != shift: break
			run += 1
		var src := Rect2(0, row, size.x, run)
		var y := origin.y - (size.y - row) * s
		var dst := Rect2(origin.x - trunk_x * s + shift * s, y, size.x * s, s * run)
		# mirrored: Godot draws a negative-width rect flipped but still from its left edge, where the
		# mirrored trunk is (size.x - trunk_x) in
		if flip: dst = Rect2(origin.x - (size.x - trunk_x) * s + shift * s, y, -size.x * s, s * run)
		canvas.draw_texture_rect_region(texture, dst, src)
		row += run
		shift = next

## How far picture row `row` is shifted sideways, in whole art pixels.
func row_shift(row: int, lean: float, u: float) -> float:
	var k := float(size.y - row) / size.y      # 1 at the top, 0 at the ground
	var bend := lean * pow(k, 1.7)              # the trunk stays put, the top bends most
	if k > 0.25:                                 # branches rustle: a ripple running down the crown
		bend += rustle * k * sin(u * 4.3 - row * 0.16)
	return roundf(bend)

## A blast of air from something (the ship's thrusters coming down): where it is (world), how hard (0..1), how far
## it reaches (px). Trees near it are bent hard away from it, shaking.
static var blast_at := Vector2.INF
static var blast_power := 0.0
static var blast_reach := 520.0

static func blast_push(x: float, t: float) -> float:
	if blast_power <= 0.0: return 0.0
	var dx := x - blast_at.x
	var k := clampf(1.0 - absf(dx) / blast_reach, 0.0, 1.0)
	if k <= 0.0: return 0.0
	return (signf(dx) if absf(dx) > 8.0 else 0.0) * blast_power * k * 6.0 + sin(t * 23.0 + x * 0.05) * blast_power * k * 1.4
