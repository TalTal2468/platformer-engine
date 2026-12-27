extends Node2D
@warning_ignore_start("integer_division")
## Six charging bays with a live preview of the drones on sale.
var clock := 0.0

func _process(delta: float) -> void:
	if get_viewport().get_camera_2d() and absf(get_viewport().get_camera_2d().get_screen_center_position().x-global_position.x) > 950: return
	clock += delta
	queue_redraw()

func _draw() -> void:
	var dark := Color("101b31")
	var frame := Color("426281")
	var trim := Color("96b4ca")
	var blue := Color("54d9eb")
	draw_rect(Rect2(-146,-196,292,196),dark)
	draw_rect(Rect2(-140,-190,280,182),frame)
	for i in 6:
		var x := -88 + (i % 3) * 88
		var y := -104 + (i / 3) * 88
		var id: String = Field.DRONES[i]
		var rank := Upgrades.get_level(id)
		var tint: Color = Field.CARD[id].color
		draw_rect(Rect2(x-41,y-78,82,82),dark)
		draw_rect(Rect2(x-38,y-75,76,76),Color("1d354d"))
		for k in 4: draw_rect(Rect2(x-36,y-68+k*17,72,2),Color("24425e"))
		for k in 3: draw_rect(Rect2(x-30+k*6,y-16-k*14,60-k*12,14),Color(tint, 0.05))        # its own light, up from the pad
		DroneArt.paint(self,Vector2(x,y-42+roundi(2*sin(clock*2+i))*2),id,rank,clock + i * 0.13)
		draw_rect(Rect2(x-24,y-12,48,4),trim)
		draw_rect(Rect2(x-18,y-8,36,3),tint)
		for j in 3: draw_rect(Rect2(x-15+j*11,y-3,8,3),tint if j<rank else frame)
	for x in [-146,134]:
		draw_rect(Rect2(x,-192,12,190),trim)
		draw_rect(Rect2(x+3,-170,6,104),frame)
		draw_rect(Rect2(x+3,-50,6,30),blue)
	draw_rect(Rect2(-154,-207,308,20),dark)
	draw_rect(Rect2(-150,-203,300,8),trim)
	draw_rect(Rect2(-138,-193,276,3),blue)
	draw_rect(Rect2(-153,-10,306,10),dark)
	draw_rect(Rect2(-150,-9,300,4),trim)
