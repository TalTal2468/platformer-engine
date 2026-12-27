@tool
class_name LitProp extends Node2D
## A thing on Retrania's street with its lights on: a cell of props.png (0 lamp, 1 drinks machine, 2 bench, 3 lantern
## pole, 4 light pillar, 5 crates), or the gate. The node stands on the ground in the middle of it.

const PROPS := preload("res://Assets/earth/city/props.png")
const PROPS_NEON := preload("res://Assets/earth/city/props_neon.png")
const PROPS_GLOW := preload("res://Assets/earth/city/props_glow.png")
const GATE := preload("res://Assets/earth/city/gate.png")
const GATE_NEON := preload("res://Assets/earth/city/gate_neon.png")
const GATE_GLOW := preload("res://Assets/earth/city/gate_glow.png")

@export_range(0, 5) var kind := 0
@export var gate := false

func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var neon := ShaderMaterial.new()
	neon.shader = preload("res://Decor/terra/neon.gdshader")
	var pics := [GATE, GATE_GLOW, GATE_NEON] if gate else [PROPS, PROPS_GLOW, PROPS_NEON]
	var cell := Vector2(220, 160) if gate else Vector2(40, 100)
	for i in 3:
		var s := Sprite2D.new()
		s.texture = pics[i]
		s.material = [null, add, neon][i]
		var k := 4.0 if i == 1 else 1.0
		s.region_enabled = true
		s.region_rect = Rect2(Vector2(kind * cell.x if not gate else 0.0, 0) / k, cell / k)
		s.scale = Vector2(2, 2) * k
		s.position = Vector2(0, -cell.y)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if i == 1 else CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s, false, Node.INTERNAL_MODE_FRONT)
