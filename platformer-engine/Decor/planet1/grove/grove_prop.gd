@tool
class_name GroveProp extends Node2D
## Something growing or standing in the wood, out of the props picture, or a trunk behind the way (TRUNK).
enum What {FERN, TOADSTOOLS, STONE, MARKED_STONE, RING_STONE, MOSS, BRACKET, BUSH, TRUNK, ROOT_ARCH, POOL}
@export var what := What.FERN:
	set(v): what = v; queue_redraw()
@export var kind := 0:
	set(v): kind = v; queue_redraw()
@export var size := Vector2(150, 1600):
	set(v): size = v; queue_redraw()
@export var flip := false
@export var shade := Color.WHITE
const ART := "res://Assets/Planet1/"
const TUFTS := preload(ART + "grass_tufts.png")
const SHROOM := preload(ART + "cave_shroom.png")
const WALL := preload(ART + "ruin_wall.png")
const PILLAR := preload(ART + "ruin_pillar.png")
const OBELISK := preload(ART + "ruin_obelisk.png")
const ROCKS := preload(ART + "rocks.png")
const HANG := [preload(ART + "cave_root_0.png"), preload(ART + "cave_root_1.png"), preload(ART + "cave_root_2.png")]
const TRUNKS := [preload(ART + "grove/trunk_a.png"), preload(ART + "grove/trunk_b.png"), preload(ART + "grove/trunk_c.png")]
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_process(what == What.POOL and not Engine.is_editor_hint())

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

## A picture of ARCADIA's own, standing on the node.
func own(t: Texture2D, r: Rect2, deep := 4.0) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1 if flip else 1, 1))
	draw_texture_rect_region(t, Rect2(roundf(-r.size.x), -r.size.y * 2.0 + deep, r.size.x * 2.0, r.size.y * 2.0), r, shade)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	match what:
		What.FERN: for k in 3: draw_texture_rect_region(TUFTS, Rect2(-44 + k * 30, -34 - k % 2 * 2, 32, 48), Rect2(((kind * 3 + k * 2) % 9) * 16, 0, 16, 24), shade)
		What.TOADSTOOLS: own(SHROOM, Rect2(0, 0, 18, 12), 2.0)
		What.STONE: own(WALL, Rect2(0, 0, 100, 46))
		What.MARKED_STONE: own(PILLAR, Rect2(0, 0, 24, 96))
		What.RING_STONE: own(OBELISK, Rect2(0, 0, 34, 132))
		What.MOSS: for k in 3: draw_texture_rect(HANG[(kind + k) % 3], Rect2(-34 + k * 22 + (k % 2) * 4, -4 - (k * 7 + kind * 5) % 13 * 2, 28, 80), false, shade)
		What.BRACKET: own(SHROOM, Rect2(0, 0, 18, 12), 2.0)
		What.BUSH: own(ROCKS, Rect2(0, 32 if kind % 2 else 0, 32, 32), 4.0)
		What.TRUNK:                                             # its foot on the node
			var t: Texture2D = TRUNKS[0 if size.x < 140.0 else 1 if size.x < 180.0 else 2]
			var h := minf(size.y, 1800.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1 if flip else 1, 1))
			draw_texture_rect_region(t, Rect2(-240, -h + 6, 480, h), Rect2(0, 900.0 - h / 2.0, 240, h / 2.0), shade)
			draw_set_transform(Vector2.ZERO)
		What.ROOT_ARCH:                                        # a root as thick as a corridor, over the way
			for i in 60:
				var u := i / 59.0
				var x := (u - 0.5) * size.x
				var y := -size.y * pow(sin(u * PI), 0.6)
				var t := 34.0 + 26.0 * absf(u - 0.5)
				draw_rect(Rect2(x, y, size.x / 59.0 + 1, t + 6), Color8(76, 42, 42))
				draw_texture_rect_region(GroveGround.FILLS[1], Rect2(x, y, size.x / 59.0 + 1, t), Rect2(x / 2.0, y / 2.0, size.x / 118.0, t / 2.0), shade)
				draw_texture_rect_region(GroveGround.TOPS[0], Rect2(x, y - 8, size.x / 59.0 + 1, 20), Rect2(fposmod(x, 256.0) / 2.0, 0, size.x / 118.0, 10), shade)
		What.POOL:                                             # black water, `size` from the top left
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.52, 0.58, 0.72))
			for i in int(size.x / 8.0):
				var h := 2.0 * roundf(1.4 * sin(clock * 1.6 + i * 0.5))
				draw_rect(Rect2(i * 8.0, h, 8, 4), Color(0.71, 0.93, 1.0, 0.95))
				if int(i * 7.3) % 5 == 0: draw_rect(Rect2(i * 8.0, 12 + h * 2 + (i % 3) * 14, 26, 2), Color(0.5, 0.82, 0.86, 0.3 + 0.14 * sin(clock + i)))
