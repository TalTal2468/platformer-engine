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
	var key := text.begins_with("F - ")              # a thing to do: the key is drawn as a key
	label.text = text.trim_prefix("F - ") if key else text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	label.add_theme_constant_override("line_spacing", 2)
	if key: panel.add_child(with_key(label))
	else: panel.add_child(label)
	add_child(panel, false, Node.INTERNAL_MODE_FRONT)

## The words with an F key before them, together as wide as the plain text was (whoever places the sign counts on that).
func with_key(label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6 if font_size >= 20 else 4)
	var cap := Label.new()
	cap.text = "F"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.add_theme_font_override("font", FONT)
	cap.add_theme_font_size_override("font_size", font_size)
	cap.add_theme_color_override("font_color", Color(0.09, 0.13, 0.22))
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.9, 0.93, 0.98)
	face.border_color = Color(0.56, 0.64, 0.77)
	face.border_width_bottom = 3 if font_size >= 20 else 2
	cap.add_theme_stylebox_override("normal", face)
	cap.custom_minimum_size.x = maxf(FONT.get_string_size("F - ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x - row.get_theme_constant("separation"), 0.0)
	row.add_child(cap)
	row.add_child(label)
	return row
