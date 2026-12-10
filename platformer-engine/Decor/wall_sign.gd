@tool
class_name WallSign extends Node2D
## A small wall sign in the ARRO pixel font. The top-left corner sits at the node's position.

@export_multiline var text := "SIGN":
	set(v): text = v; rebuild()
@export var font_size := 20:   # keep a multiple of 10 for crisp pixels
	set(v): font_size = v; rebuild()
@export var accent := Color(0.16, 0.78, 0.92):
	set(v): accent = v; rebuild()
@export var background := Color(0.11, 0.12, 0.15, 0.95):
	set(v): background = v; rebuild()

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
var panel: PanelContainer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rebuild()

func rebuild() -> void:
	if not is_inside_tree(): return
	if panel: panel.queue_free()
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = accent
	style.set_border_width_all(2)
	style.border_width_left = 4
	style.content_margin_left = 10
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	label.add_theme_constant_override("line_spacing", 2)
	panel.add_child(label)
	add_child(panel, false, Node.INTERNAL_MODE_FRONT)
