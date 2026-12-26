@tool
extends Node2D
## Feet at the origin. These are placed individually in planet_1.tscn.
@export_enum("anchor","winch") var kind := "anchor"
@export var caption := "TAKE TETHER"
const DARK := Color("19212e")
const STEEL := Color("526273")
const SILVER := Color("afc1c6")
const CYAN := Color("5cdde2")
const AMBER := Color("f6b85e")

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint() and kind == "winch" and Field.tether:
		hide()

func visit(p: Player) -> String:
	if kind != "winch" or p.global_position.distance_to(global_position) > 78: return ""
	if not Input.is_action_just_pressed("interact"): return "F  " + caption
	Field.tether = true
	Sfx.play_part(self, "activate", -10.0)
	Field.notice.emit("TETHER   /   HOLD Q NEAR A RING")
	hide()
	return ""

func rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x,y,w,h), color)

func plate(x: int, y: int, w: int, h: int, face: Color) -> void:
	rect(x, y, w, h, DARK)
	rect(x+1, y+1, w-2, h-3, face)
	rect(x+2, y+1, w-4, 1, face.lightened(0.35))
	rect(x+1, y+h-3, w-2, 1, face.darkened(0.25))

func ring(at: Vector2, radius: int, color: Color) -> void:
	for x in range(-radius, radius+1):
		for y in range(-radius, radius+1):
			var dist := roundi(Vector2(x,y).length())
			if dist <= radius and dist >= radius-4:
				draw_rect(Rect2(at + Vector2(x,y), Vector2.ONE), DARK if dist in [radius, radius-4] else color)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2,2))
	match kind:
		"winch":
			plate(-15,-16,30,16,STEEL)
			plate(-16,-19,32,9,SILVER)
			for x in [-12, 7]: plate(x,-18,5,17,AMBER)
			plate(-4,-12,8,8,DARK)
			rect(-2,-10,4,3,CYAN)
			ring(Vector2(0,-26),8,AMBER)
			rect(-1,-32,3,7,SILVER)
		"anchor":
			plate(-5,-27,10,20,STEEL)
			plate(-12,-32,6,5,STEEL)
			plate(6,-32,6,5,STEEL)
			plate(-15,-29,30,7,SILVER)
			rect(-10,-26,20,2,CYAN)
			ring(Vector2.ZERO,11,AMBER)
			rect(-2,-2,4,4,CYAN)
