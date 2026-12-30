class_name ToolHouse extends Node2D
## The containers Nordhavn sells its tools and lamps from, behind a VendorStation. Its docker tries a lamp out; the pips are what has been bought.

const ART := preload("res://Assets/earth/nordhavn/booth.png")
const IDS := ["bright_lamp", "field_tools", "salvager", "builders_range"]
var clock := 0.0
var beam: Node2D
var keeper: Keeper

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	beam = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = m
	beam.draw.connect(draw_beam)
	add_child(beam)
	keeper = Keeper.new(self, "Tools")

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.get_screen_center_position().distance_to(global_position) > 1300.0: return
	clock += delta
	keeper.tick(delta)
	queue_redraw()
	beam.queue_redraw()

func _draw() -> void:
	draw_texture_rect(ART, Rect2(-190, -300, 380, 300), false)
	keeper.paint(self, Vector2(-54, -4))
	for i in IDS.size():
		for j in Upgrades.get_max_level(IDS[i]): draw_rect(Rect2(34 + j * 10, -46 + i * 10, 8, 6), Color(0.45, 0.95, 0.9) if j < Upgrades.get_level(IDS[i]) else Color8(70, 60, 88))

## The lamp: a short beam, then a longer one, then the longest.
func draw_beam() -> void:
	var step := floorf(fposmod(clock * 0.6, 4.0))
	if step <= 0.0 or keeper.near: return                      # (not into somebody's eyes)
	var from := Vector2(-22, -66)
	for k in 3: beam.draw_polygon(PackedVector2Array([from, from + Vector2(50.0 * step, -10.0 * step + k * 4.0), from + Vector2(50.0 * step, 12.0 * step - k * 4.0)]), PackedColorArray([Color(1.0, 0.95, 0.75, 0.24), Color(1.0, 0.9, 0.6, 0.05), Color(1.0, 0.9, 0.6, 0.05)]))
	Pix.disc(beam, from, 8.0, Color(1.0, 0.95, 0.7, 0.5), 2.0)
