class_name SeaPlants extends Node2D
## A stretch of seabed planted from a list of pictures: scattered the same way every time for the same seed, standing
## on the ground, swaying in the current. Nothing here is redrawn: the swaying is a shader.

@export var from_x := 0.0
@export var to_x := 1000.0
## What grows here, and how many of each.
@export var pictures: Array[Texture2D] = []
@export var amounts: PackedInt32Array = []
@export var seed_number := 1
## Size, smallest to largest (2 = the art's normal size). Tall strands (kelp) are cut to a random length instead.
@export var scale_range := Vector2(2, 2)
@export var lengths := Vector2(0, 0)
@export var sway := 0.0
## Light of its own: shown at full brightness in the dark, with a soft halo.
@export var glowing := false
## Some of it in front of the cadet.
@export var front_share := 0.25
## Not on slopes steeper than this.
@export var steepest := 0.8

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build.call_deferred()

func build() -> void:
	var floor_node := get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	if floor_node == null: return
	var r := RandomNumberGenerator.new()
	r.seed = seed_number
	var mat: Material = null
	if sway > 0.0:
		var m := ShaderMaterial.new()
		m.shader = preload("res://Decor/planet2/sway.gdshader")
		m.set_shader_parameter("reach", sway)
		mat = m
	elif glowing:
		var u := CanvasItemMaterial.new()
		u.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		mat = u
	for i in pictures.size():
		for k in amounts[i] if i < amounts.size() else 1:
			var x := 0.0
			for tries in 8:
				x = roundf(r.randf_range(from_x, to_x) / 2.0) * 2.0
				if absf(floor_node.height_at(x + 16.0) - floor_node.height_at(x - 16.0)) / 32.0 <= steepest: break
			var s := Sprite2D.new()
			s.texture = pictures[i]
			s.centered = false
			var size := pictures[i].get_size()
			if lengths.y > 0.0:                       # a strand: its lower part only
				s.region_enabled = true
				var l := minf(roundf(r.randf_range(lengths.x, lengths.y)), size.y)
				if mat: l = size.y                    # (the shader bends whole pictures: shorter ones are scaled down)
				s.region_rect = Rect2(0, 0, size.x, l)
				size.y = l
				s.scale = Vector2(2, 2.0 * r.randf_range(lengths.x, lengths.y) / size.y)
			else: s.scale = Vector2.ONE * roundf(r.randf_range(scale_range.x, scale_range.y) * 2.0) / 2.0
			s.flip_h = r.randf() < 0.5
			var ahead := r.randf() < front_share
			s.z_index = 5 if ahead else 1
			s.z_as_relative = false
			var dim := 0.75 + 0.25 * r.randf()
			s.modulate = Color(dim, dim, dim) if not ahead else Color(0.62, 0.66, 0.72)
			if glowing: s.modulate = Color.WHITE
			s.position = Vector2(x - size.x * s.scale.x / 2.0, floor_node.height_at(x) + 5.0 - size.y * s.scale.y)
			s.material = mat
			add_child(s, false, Node.INTERNAL_MODE_FRONT)
			if glowing:
				s.z_index = 2
				var halo := Sprite2D.new()
				halo.texture = preload("res://Assets/Planet1/cave_halo.png")
				halo.material = mat
				halo.modulate = Color(0.3, 0.9, 1.0, 0.22)
				halo.position = Vector2(x - 6.0, floor_node.height_at(x) - 60.0)
				halo.scale = Vector2.ONE * 1.3
				add_child(halo, false, Node.INTERNAL_MODE_FRONT)
