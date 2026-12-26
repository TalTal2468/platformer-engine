extends Node2D
## Three charging bays with a live preview of the models on sale.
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
	draw_rect(Rect2(-116,-168,232,168),dark)
	draw_rect(Rect2(-110,-162,220,154),frame)
	for i in 3:
		var x := -68 + i*68
		var id: String = Field.DRONES[i]
		var rank := Upgrades.get_level(id)
		draw_rect(Rect2(x-32,-146,64,104),dark)
		draw_rect(Rect2(x-29,-142,58,94),Color("1d354d"))
		for y in 4:
			draw_rect(Rect2(x-27,-134+y*18,54,2),Color("24425e"))
		DroneArt.paint(self,Vector2(x,-108+roundi(4*sin(clock*2+i))),id,rank,clock)
		draw_rect(Rect2(x-22,-78,44,5),trim)
		draw_rect(Rect2(x-18,-73,36,3),blue)
		for j in 3:
			draw_rect(Rect2(x-14+j*10,-62,8,4),blue if j<rank else frame)
		draw_rect(Rect2(x-28,-37,56,30),dark)
		for j in 3:
			draw_rect(Rect2(x-21,-32+6*j,42,3),frame)
	for x in [-116,104]:
		draw_rect(Rect2(x,-164,12,162),trim)
		draw_rect(Rect2(x+3,-143,6,92),frame)
		draw_rect(Rect2(x+3,-42,6,25),blue)
	draw_rect(Rect2(-124,-179,248,24),dark)
	draw_rect(Rect2(-120,-175,240,9),trim)
	draw_rect(Rect2(-108,-163,216,4),blue)
	draw_rect(Rect2(-123,-10,246,10),dark)
	draw_rect(Rect2(-120,-9,240,4),trim)
