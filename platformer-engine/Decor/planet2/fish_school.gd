class_name FishSchool extends Node2D
## A few little fish, three pixels long, as in ARCADIA's lagoon and sunken temple: drifting about their home spot,
## scattering from the cadet. Far down they are pale and faintly lit.

@export var count := 5
@export var roam := Vector2(260, 60)
@export var color := Color8(220, 160, 90)
## Pale, and seen in the dark.
@export var pale := false
@export var seed_number := 1
## A drawn fish instead of the three pixels: its frames side by side, facing right. (Select all the schools in the editor
## to give it to them in one go.)
@export var picture: Texture2D
@export var frames := 2
@export var picture_scale := 2.0
@export var frames_per_second := 5.0

var at: PackedVector2Array = []
var vel: PackedVector2Array = []
var turn: PackedFloat32Array = []
var clock := 0.0
var step_time := 0.0
var ground: SeaFloor
var player: Player

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	z_as_relative = false
	var r := RandomNumberGenerator.new()
	r.seed = seed_number
	for i in count:
		at.append(Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)) * roam * 0.6)
		vel.append(Vector2.ZERO)
		turn.append(r.randf() * TAU)
	if pale:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m

func _physics_process(delta: float) -> void:
	step_time += delta
	if step_time < 1.0 / 30.0: return              # 30 times a second is plenty for pixel art
	var dt := step_time
	step_time = 0.0
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if ground == null: ground = get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not view.grow(100.0).intersects(Rect2(global_position - roam * 1.5, roam * 3.0)): return
	clock += dt
	for i in at.size():
		var away := Vector2.ZERO
		if player:
			var d := at[i] + global_position - (player.global_position + Vector2(0, -25))
			if d.length() < 110.0: away = d.normalized() * 240.0
		var want := Vector2(cos(clock * 0.5 + turn[i]) * 46.0, sin(clock * 1.1 + turn[i]) * 14.0) + away
		if at[i].length() > roam.x: want -= at[i].normalized() * 40.0      # not too far from home
		vel[i] = vel[i].lerp(want, minf(dt * 2.0, 1.0))
		at[i] += vel[i] * dt
		var low := (ground.height_at(global_position.x + at[i].x) if ground else 9999.0) - global_position.y - 14.0
		at[i].y = clampf(at[i].y, minf(30.0 - global_position.y, low), low)
	queue_redraw()

func _draw() -> void:
	for i in at.size():
		var p := at[i].snapped(Vector2(2, 2))
		if picture:
			var one := Vector2(picture.get_width() / float(frames), picture.get_height())
			var s := one * picture_scale
			var k := (int(clock * frames_per_second) + i) % frames
			draw_texture_rect_region(picture, Rect2(p - s / 2.0, Vector2(-s.x if vel[i].x < 0.0 else s.x, s.y)), Rect2(k * one.x, 0, one.x, one.y))
			continue
		if pale:
			draw_rect(Rect2(p, Vector2(4, 2)), Color(0.75, 1.0, 0.95, 0.75))
			continue
		var side := -2.0 if vel[i].x < 0.0 else 2.0
		draw_rect(Rect2(p, Vector2(2, 2)), color)
		draw_rect(Rect2(p + Vector2(side, 0), Vector2(2, 2)), color)
		draw_rect(Rect2(p - Vector2(side, 0), Vector2(2, 2)), color.darkened(0.3))
