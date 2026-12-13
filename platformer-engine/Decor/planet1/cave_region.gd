class_name CaveRegion extends Node2D
## The caves: while the player is inside `area` the world outside goes away (its sky, its backdrop, its rain), the
## cave's own backdrop shows instead, everything goes dark, and the cadet's headlamp comes on and lights the way ahead.

@export var area := Rect2()
## The level's light (a CanvasModulate the time of day sets); held dark while in the caves.
@export var tint: NodePath
## What belongs to the world outside: hidden while in the caves.
@export var outside: Array[NodePath] = []
## What belongs to the caves (their backdrop and glows): shown only while in them.
@export var inside_only: Array[NodePath] = []
@export var darkness := Color(0.07, 0.06, 0.1)
@export var lamp_texture: Texture2D
@export var lamp_color := Color(1.0, 0.93, 0.8)

var inside := false
var player: Player
var lamp: PointLight2D
var aura: PointLight2D
var beam: Polygon2D
var told := false

func _ready() -> void:
	process_priority = 100              # after the time of day has set the light, so the dark wins in here
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	lamp = PointLight2D.new()
	lamp.texture = lamp_texture
	lamp.offset = Vector2(128, 0)
	lamp.texture_scale = 1.9
	lamp.energy = 1.5
	lamp.color = lamp_color
	lamp.enabled = false
	player.add_child.call_deferred(lamp)
	aura = TimeOfDay.glow_light(Color(1.0, 0.9, 0.78), 90.0)
	aura.energy = 0.75
	aura.enabled = false
	player.add_child.call_deferred(aura)
	# the beam itself, faintly in the air (drawn on the caves' glow layer, so the dark doesn't swallow it)
	beam = Polygon2D.new()
	beam.polygon = PackedVector2Array([Vector2(0, -3), Vector2(470, -150), Vector2(470, 150), Vector2(0, 3)])
	beam.vertex_colors = PackedColorArray([Color(1, 0.95, 0.8, 0.16), Color(1, 0.95, 0.8, 0.0), Color(1, 0.95, 0.8, 0.0), Color(1, 0.95, 0.8, 0.16)])
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add_mat
	beam.visible = false
	if not inside_only.is_empty():
		var glow_layer := get_node_or_null(inside_only[inside_only.size() - 1])
		if glow_layer: glow_layer.add_child.call_deferred(beam)
	set_inside(false)

func set_inside(v: bool) -> void:
	inside = v
	for p in outside:
		var n := get_node_or_null(p)
		if n: n.set("visible", not v)
	for p in inside_only:
		var n := get_node_or_null(p)
		if n: n.set("visible", v)
	if lamp:
		lamp.enabled = v
		aura.enabled = v
		beam.visible = v
	if v and not told:
		told = true
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator:
			var line := VoiceLine.new()
			line.speaker = "CADET"
			line.text = "Too dark to see... headlamp on."
			narrator.say(line)

func _process(_delta: float) -> void:
	if player == null: return
	var now := area.has_point(player.global_position)
	if now != inside: set_inside(now)
	if not inside: return
	var cm := get_node_or_null(tint) as CanvasModulate
	if cm: cm.color = darkness
	var facing := 1.0 if player.player_visuals == null or player.player_visuals.scale.x >= 0.0 else -1.0
	var head := Vector2(7.0 * facing, -20.0)
	lamp.position = head
	lamp.rotation = 0.0 if facing > 0.0 else PI
	aura.position = Vector2(0, -14)
	beam.global_position = player.global_position + head
	beam.scale = Vector2(facing, 1.0)
