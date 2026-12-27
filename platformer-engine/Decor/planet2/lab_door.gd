class_name LabDoor extends Node2D
## A sliding door in the laboratory: two halves that draw apart into the frame. Put it on the floor, in the middle of
## its doorway. Shut and amber until open() is called; then it stays open.

@export var width := 48.0
@export var height := 132.0
var gap := 0.0                     # 0 shut .. 1 open
var opened := false
var clock := 0.0
var shape: CollisionShape2D
var lamp: Node2D

func _ready() -> void:
	z_index = 2
	z_as_relative = false
	var body := StaticBody2D.new()
	body.collision_layer = 255
	shape = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(width - 12.0, height)
	shape.shape = s
	shape.position = Vector2(0, -height / 2.0)
	body.add_child(shape)
	add_child(body)
	lamp = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	lamp.material = m
	lamp.draw.connect(draw_lamp)
	add_child(lamp)

func open() -> void:
	if opened: return
	opened = true
	Sfx.play_part(self, "activate", -10.0)
	Puff.burst(self, global_position + Vector2(0, -height / 2.0), Vector2(6, 50), 24, Color(0.85, 0.97, 1.0), 0.9, Vector2(20, 120), 180.0, -20.0, Vector2(3, 8), 0.4)
	var t := create_tween()
	t.tween_property(self, "gap", 0.12, 0.25)
	t.tween_interval(0.25)
	t.tween_property(self, "gap", 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_callback(func() -> void: shape.set_deferred("disabled", true)).set_delay(0.55)

func _process(delta: float) -> void:
	clock += delta
	lamp.queue_redraw()
	if gap > 0.0 and gap < 1.0: queue_redraw()

func _draw() -> void:
	var w := width - 12.0
	var h := roundf(height / 2.0 * (1.0 - gap * 0.94) / 2.0) * 2.0
	for upper: bool in [true, false]:
		var y := -height if upper else -h
		var r := Rect2(-w / 2.0, y, w, h)
		draw_rect(r, SeaLab.EDGE)
		draw_rect(r.grow(-2.0), SeaLab.HULL)
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(4, h - 4.0)), SeaLab.PALE)
		draw_rect(Rect2(r.end.x - 8.0, y + 2.0, 6, h - 4.0), SeaLab.SHADE)
		for k in 3:
			var ry := (y + h - 16.0 - k * 16.0) if upper else (y + 12.0 + k * 16.0)      # ribs, kept to what shows
			if ry > y + 4.0 and ry < y + h - 6.0: draw_rect(Rect2(-w / 2.0 + 8.0, ry, w - 18.0, 4), SeaLab.SHADE)

func draw_lamp() -> void:
	var c := SeaLab.GLOW if opened else Color(1.0, 0.68, 0.3)
	var a := 0.95 if opened else 0.55 + 0.35 * sin(clock * 2.2)
	lamp.draw_rect(Rect2(-14, -height - 16.0, 28, 4), Color(c, a))
	lamp.draw_texture_rect(SeaLab.HALO, Rect2(-50, -height - 54.0, 100, 80), false, Color(c, 0.3 * a))
	if gap < 1.0:
		var h := height / 2.0 * (1.0 - gap * 0.94)
		lamp.draw_rect(Rect2(-width / 2.0 + 8.0, -height + h - 2.0, width - 16.0, 2), Color(c, a * 0.8))
		lamp.draw_rect(Rect2(-width / 2.0 + 8.0, -h, width - 16.0, 2), Color(c, a * 0.8))
