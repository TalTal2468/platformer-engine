@tool
extends Node2D
## Feet at the origin. These are placed individually in planet_1.tscn.
@export_enum("board", "gate", "anchor", "winch", "cache", "chest", "coil", "heal") var kind := "board":
	set(value):
		kind = value
		queue_redraw()
@export var pillar: NodePath
@export var caption := "":
	set(value):
		caption = value
		queue_redraw()

const ROCK := preload("res://Assets/Planet1/rock_fill.png")
const IRON := preload("res://Assets/Planet1/ore_iron.png")
const COPPER := preload("res://Assets/Planet1/ore_copper.png")
const DARK := Color("19212e")
const STEEL := Color("526273")
const SILVER := Color("afc1c6")
const PAPER := Color("f0dcac")
const CYAN := Color("5cdde2")
const AMBER := Color("f6b85e")
const RUST := Color("a95d3d")
var used := false
var lit := false
var broken := false
var rock: StaticBody2D

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if Engine.is_editor_hint(): return
	if not pillar.is_empty():
		# Follow the rising checkpoints. A sunken pillar cannot offer a heal.
		var base := get_node(pillar) as Node2D
		var mount := RemoteTransform2D.new()
		mount.position.y = -124
		base.add_child(mount)
		mount.remote_path = mount.get_path_to(self)
		base.visibility_changed.connect(func(): visible = base.visible and not used)
		visible = base.visible
	if kind == "gate": lit = Field.completed.has(Field.TRIAL)
	if kind in ["chest", "coil", "winch", "cache"] and GameState.was_taken(self):
		hide()
		return
	if kind == "cache":
		add_to_group("scout_ore")
		rock = StaticBody2D.new()
		rock.collision_layer = 255
		var hit := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(48, 76)
		hit.shape = shape
		hit.position.y = -38
		rock.add_child(hit)
		add_child(rock)

func visit(p: Player) -> String:
	var d := p.global_position - global_position
	match kind:
		"cache":
			if absf(d.y + 30) > 75 or absf(d.x) > 110: return ""
			if not broken:
				if p.is_dashing and absf(d.x) <= 54 and d.y > -76 and p.dash_direction.x * d.x <= 0:
					broken = true
					rock.queue_free()
					Sfx.play(self, Sfx.boom(), -16.0)
					queue_redraw()
				else:
					return "DOUBLE TAP LEFT OR RIGHT   /   BREAK SEAM"
			if d.length() < 42 and GameState.take(self):
				GameState.add_coins(2)
				Field.earn(10)
				Field.notice.emit("ORE CACHE   +2 COINS   +10 XP")
				hide()
		"board":
			if d.length() <= 94:
				if Input.is_action_just_pressed("interact"):
					get_node("../../FieldKit").open()
				return "F  BOUNTY BOARD"
		"heal":
			if d.length() < 56 and Field.heal():
				used = true
				hide()
				Sfx.play_part(self, "activate", -12.0, 0.0, 0.35, 1.3)
		"winch", "coil", "chest":
			if d.length() > 78: return ""
			if not Input.is_action_just_pressed("interact"): return "F  " + caption
			if not GameState.take(self): return ""
			Sfx.play_part(self, "activate", -10.0)
			if kind == "winch":
				Field.tether = true
				Field.notice.emit("TETHER   /   HOLD Q NEAR A RING")
			else:
				Field.discover(0 if kind == "chest" else 1)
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
		"board":
			for x in [-19, 12]:
				plate(x,-37,7,37,STEEL)
				plate(x-2,-5,11,5,SILVER)
			plate(-27,-44,54,33,STEEL)
			rect(-24,-41,48,26,DARK)
			for x in [-21,-7,7]:
				plate(x,-36,13,21,PAPER)
				rect(x+4,-37,4,3,RUST)
				for i in 3: rect(x+3,-30+i*3,7-i,1,STEEL)
			plate(-30,-47,60,7,SILVER)
			rect(-23,-43,46,2,CYAN)
			rect(0,-55,2,8,STEEL)
			rect(-1,-56,4,3,AMBER)
		"gate":
			var color := PixelUI.GOOD if lit else AMBER
			plate(-4,-44,8,44,STEEL)
			plate(-7,-7,14,7,SILVER)
			rect(-1,-38,2,26,color)
			plate(-9,-50,18,16,DARK)
			for i in 6:
				rect(i-4,i-48,4,2,color)
				rect(i-4,-38-i,4,2,color)
			plate(-13,-63,26,12,STEEL)
			draw_string(PixelUI.font(), Vector2(-12,-53),caption,HORIZONTAL_ALIGNMENT_CENTER,24,10,Color.WHITE)
		"winch", "chest", "coil":
			plate(-15,-16,30,16,STEEL)
			plate(-16,-19,32,9,RUST if kind == "chest" else SILVER)
			for x in [-12, 7]: plate(x,-18,5,17,AMBER)
			plate(-4,-12,8,8,DARK)
			rect(-2,-10,4,3,CYAN)
			if kind == "winch":
				ring(Vector2(0,-26),8,AMBER)
				rect(-1,-32,3,7,SILVER)
			else:
				for i in 6:
					rect(-i,-35+i,1+2*i,1,CYAN)
					rect(-i,-24-i,1+2*i,1,PixelUI.BORDER)
				rect(-2,-31,3,3,Color.WHITE)
		"heal":
			plate(-10,-18,20,18,Color("ab4a49"))
			plate(-5,-21,10,5,STEEL)
			rect(-2,-14,4,10,Color.WHITE)
			rect(-5,-11,10,4,Color.WHITE)
		"anchor":
			plate(-5,-27,10,20,STEEL)
			plate(-12,-32,6,5,STEEL)
			plate(6,-32,6,5,STEEL)
			plate(-15,-29,30,7,SILVER)
			rect(-10,-26,20,2,CYAN)
			ring(Vector2.ZERO,11,AMBER)
			rect(-2,-2,4,4,CYAN)
		"cache":
			if broken:
				draw_texture(IRON,Vector2(-21,-21))
				draw_texture(COPPER,Vector2(-4,-20))
			else:
				plate(-13,-39,26,39,STEEL)
				draw_texture_rect_region(ROCK,Rect2(-12,-37,24,36),Rect2(0,0,24,36))
				for i in 36:
					var x := roundi(4.0 * sin(i*0.33)) - 1
					rect(x-1,i-37,5,1,DARK)
					rect(x,i-37,2,1,AMBER)
					if i in [6,18,25]: rect(x+2,i-37,5,2,RUST)
