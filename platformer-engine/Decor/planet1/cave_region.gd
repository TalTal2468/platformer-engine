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
var lamp_level := 0.0       # the headlamp fades on and off (never snaps: no flash on the floor)
var switch_time := 0.0      # how long the player has been across the area's edge (brief crossings are ignored)

func _ready() -> void:
	process_priority = 100              # after the time of day has set the light, so the dark wins in here
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	lamp = PointLight2D.new()
	lamp.texture = lamp_texture
	lamp.texture_scale = 1.9
	lamp.offset = Vector2(128.0 * lamp.texture_scale, 0)     # the cone's tip (its left edge) at the visor: the offset isn't scaled with the texture
	lamp.energy = 1.5
	lamp.color = lamp_color
	lamp.enabled = false
	player.add_child.call_deferred(lamp)
	aura = TimeOfDay.glow_light(Color(1.0, 0.9, 0.78), 90.0)
	aura.energy = 0.75
	aura.enabled = false
	aura.range_item_cull_mask = 2       # it lights the cadet only (their sprites carry light mask bit 2), never the floor
	mark_player.call_deferred(player)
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
		var glow_layer := get_node_or_null("CaveGlow")      # (by name: the list can hold more than the layers)
		if glow_layer == null: glow_layer = get_node_or_null(inside_only[inside_only.size() - 1])
		if glow_layer: glow_layer.add_child.call_deferred(beam)
	set_inside(false)

## Light-mask bit 2 on everything the cadet draws, so the aura finds them.
func mark_player(n: Node) -> void:
	if n is CanvasItem: (n as CanvasItem).light_mask |= 2
	for c in n.get_children(): mark_player(c)

func set_inside(v: bool) -> void:
	inside = v
	for p in outside:
		var n := get_node_or_null(p)
		if n: n.set("visible", not v)
	for p in inside_only:
		var n := get_node_or_null(p)
		if n: n.set("visible", v)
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
	switch_time = switch_time + _delta if now != inside else 0.0
	if switch_time > 0.25 or (now and not told): set_inside(now)
	lamp_level = move_toward(lamp_level, 1.0 if inside else 0.0, _delta * 2.0)
	if lamp:
		lamp.enabled = lamp_level > 0.0
		aura.enabled = lamp_level > 0.0
		beam.visible = lamp_level > 0.0
		lamp.energy = 1.5 * lamp_level
		aura.energy = 0.4 * lamp_level
		beam.modulate.a = lamp_level
	if not inside: return
	var cm := get_node_or_null(tint) as CanvasModulate
	if cm: cm.color = darkness
	var reach := Field.lamp_reach()
	if not is_equal_approx(lamp.texture_scale, 1.9 * reach):
		lamp.texture_scale = 1.9 * reach
		lamp.offset.x = 128.0 * lamp.texture_scale
	var facing := 1.0 if player.player_visuals == null or player.player_visuals.scale.x >= 0.0 else -1.0
	var head := Vector2(7.0 * facing, -20.0)
	lamp.position = head
	lamp.rotation = 0.0 if facing > 0.0 else PI
	aura.position = Vector2(0, -14)
	beam.global_position = player.global_position + head
	beam.scale = Vector2(facing, 1.0) * reach
