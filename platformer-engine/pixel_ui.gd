class_name PixelUI
## Shared palette, font and style helpers so the HUD, the shop and the prompts sit
## in the same pixel look as the Planet 1 art (Assets/Planet1, Assets/Fonts/arro_pixel).

const FONT_PATH := "res://Assets/Fonts/arro_pixel.fnt"
const COIN_ICON := "res://Assets/ui/coin.png"
const WOOD_ICON := "res://Assets/Planet1/log.png"

## Panel fill, straight from the dark sky of the level.
const BG := Color(0.04, 0.05, 0.09, 0.90)
const BG_ROW := Color(0.07, 0.10, 0.15, 0.94)
const BG_ROW_HOVER := Color(0.11, 0.16, 0.24, 0.96)
const BG_BTN := Color(0.10, 0.15, 0.23, 0.96)
const BG_BTN_HOVER := Color(0.15, 0.23, 0.35, 0.98)
const BG_BTN_DOWN := Color(0.07, 0.10, 0.17, 0.98)

## Accents lifted from the level: cyan from the temple glyph, gold from the sun
## glyph, teal from the grass.
const BORDER := Color(0.16, 0.78, 0.92)
const BORDER_DIM := Color(0.20, 0.31, 0.44)
const TEXT := Color(0.95, 0.97, 1.0)
const TEXT_DIM := Color(0.55, 0.66, 0.80)
const GOLD := Color(0.95, 0.80, 0.44)
const TEAL := Color(0.36, 0.86, 1.0)
const GOOD := Color(0.50, 0.88, 0.62)
const BAD := Color(0.96, 0.45, 0.38)

static var _font: Font


static func font() -> Font:
	if _font == null and ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH) as Font
	return _font


## Flat box with square corners, the same shape the wall signs use.
static func box(bg: Color, border: Color, border_width: int, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


## Size must be a multiple of 10 for the ARRO pixel font to stay crisp.
static func apply_label(node: Label, size: int, color: Color) -> void:
	var pixel_font := font()
	if pixel_font:
		node.add_theme_font_override("font", pixel_font)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)


static func label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	apply_label(node, size, color)
	return node


## Texture stretched to `size` with crisp pixels.
static func icon(texture_path: String, size: Vector2) -> TextureRect:
	var node := TextureRect.new()
	if ResourceLoader.exists(texture_path):
		node.texture = load(texture_path)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = size
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return node
