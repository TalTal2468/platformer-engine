@tool
extends Node2D
## Draws the actual terrain art from the saved collision shape. Works in the
## editor and in-game, with the same palette and texture as the caldera.
@export_enum("Basalt","Deck","Lava","Glass","Checkpoint","Lookout","Archive","Nest","Boundary") var style=0:
	set(value):
		style=value
		queue_redraw()
@export var district=0:
	set(value):
		district=value
		queue_redraw()
@export var extent=Vector2(80,80):
	set(value):
		extent=value
		queue_redraw()
static var geology
var elapsed=0.0
func _ready():
	set_notify_transform(true)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	if not Engine.is_editor_hint():
		hide()
		return
	if style==8:hide()
	var collider=get_parent().get_node_or_null("CollisionShape2D")
	if collider and collider.shape:
		collider.shape.changed.connect(queue_redraw)
	if geology==null:
		geology=preload("res://Vulcan/strata.gd").new()
		geology.install(self)
func _notification(what):
	if what==NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree():
		queue_redraw()
func _draw():
	if geology==null:return
	var size=extent
	var shape=get_parent().get_node_or_null("CollisionShape2D")
	var at=global_position
	if shape and shape.shape is RectangleShape2D:
		size=shape.shape.size*shape.global_scale.abs()
		at=shape.global_position-size*.5
	draw_set_transform(-global_position)
	var r=Rect2(at,size)
	match style:
		0:geology.crust(self,r,district)
		1:geology.deck(self,r)
		2:geology.flow(self,r)
		3:
			draw_rect(r,Color("245665dd"))
			for k in 23:draw_line(at+Vector2(size.x*(k%2),size.y*k/23),at+Vector2(size.x*(1-k%2),size.y*(k+1)/23),Color("96d6db"),3)
		4:
			draw_rect(Rect2(at-Vector2(5,65),Vector2(10,65)),Color("363849"))
			draw_rect(Rect2(at-Vector2(10,70),Vector2(20,20)),Color("8adad3"))
		5,6:
			if style==6:geology.deck(self,r)
			draw_rect(Rect2(at+Vector2(92,-82) if style==6 else at-Vector2(24,128),Vector2(48,82)),Color("50586b"))
			draw_circle(at+Vector2(116,-52) if style==6 else at-Vector2(0,100),9,Color("8ae2da"))
		7:
			draw_circle(at-Vector2(0,20),22,Color("facc77"))
		8:pass
