extends Node2D
## A brief wrist display check during long, uninterrupted idle.
var idle := 0.0
var anim
var player

func _ready() -> void:
	player = get_parent().get_parent()
	anim = get_parent().get_node("AnimatedSprite2D")

func _process(delta: float) -> void:
	if not player.can_move or player.is_dead or player.in_water or not player.normal_gravity or player.is_dashing or not player.is_on_floor() or absf(player.velocity.x)>12 or anim.animation != &"idle":
		idle = 0.0
	else:
		idle += delta
	queue_redraw()

func _draw() -> void:
	var t := fposmod(idle,12.0)-4.2
	if t < 0 or t > 1.8: return
	var rise := roundf(clampf(minf(t/0.24,(1.8-t)/0.26),0.0,1.0)*6)
	if rise <= 0: return
	var at := Vector2(21,20-rise*2)
	var pal := SuitArt.palette(Suits.shown(Suits.worn), Suits.look.paint)
	# Raised forearm and cuff; the screen projects just above the glove, not the visor.
	draw_rect(Rect2(8,12,10,6),SuitArt.swap(Color("6b7378"), pal))
	draw_rect(Rect2(8,12,8,4),SuitArt.swap(Color("dfddd6"), pal))
	draw_rect(Rect2(16,10,8,6),SuitArt.swap(Color("bfc4c2"), pal))
	draw_rect(Rect2(21,10,4,5),Color("314758"))
	draw_rect(Rect2(22,10,3,2),Color("9cdae0"))
	draw_rect(Rect2(at,Vector2(16,rise*2)),Color("284b59"))
	draw_rect(Rect2(at,Vector2(16,2)),Color("8ed4d6"))
	if rise >= 5:
		draw_rect(Rect2(at+Vector2(2,4),Vector2(10,2)),Color("67b3bc"))
		draw_rect(Rect2(at+Vector2(2,7),Vector2(6,2)),Color("8bd2d0"))
