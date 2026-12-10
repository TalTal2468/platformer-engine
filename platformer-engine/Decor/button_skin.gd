@tool
class_name ButtonSkin extends Node2D
## Look for an EventButton: a lightly shaded pixel-art housing and cap (2x texture pixels) with a coloured
## strip. Child of the button; follows the button's ButtonVisual height as it is pressed.
## Red while waiting, green while held down, blue once it has been used.

@export var idle_color := Color(0.93, 0.25, 0.2)
@export var held_color := Color(0.3, 0.85, 0.45)
@export var used_color := Color(0.11, 0.67, 0.82)

const UP_H := 25.0
const DOWN_H := 15.0

var _base: Texture2D
var _cap: Texture2D
var _height := UP_H
var _used := false

func _ready() -> void:
	_base = load("res://Decor/textures/button_base.png")
	_cap = load("res://Decor/textures/button_cap.png")

func _process(_delta: float) -> void:
	var visual := get_parent().get_node_or_null("ButtonVisual") as Control if get_parent() else null
	var h := visual.size.y if visual else UP_H
	if h <= DOWN_H + 5.0 and not Engine.is_editor_hint(): _used = true
	if h != _height:
		_height = h
		queue_redraw()

func _draw() -> void:
	if not _base or not _cap: return
	var top := -_height
	var held := _height <= DOWN_H + 5.0
	var color := held_color if held else (used_color if _used else idle_color)
	# stem between cap and housing
	draw_rect(Rect2(-18, top + 10, 36, maxf(0.0, -8.0 - (top + 10))), Color8(128, 133, 141))
	# coloured strip seen through the cap's window: light top, base colour, darker bottom
	draw_rect(Rect2(-18, top + 2, 36, 2), color.lightened(0.3))
	draw_rect(Rect2(-18, top + 4, 36, 2), color)
	draw_rect(Rect2(-18, top + 6, 36, 2), color.darkened(0.25))
	draw_texture_rect(_cap, Rect2(-24, top, 48, 10), false)
	draw_texture_rect(_base, Rect2(-32, -8, 64, 8), false)
