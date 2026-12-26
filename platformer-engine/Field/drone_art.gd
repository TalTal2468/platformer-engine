class_name DroneArt extends RefCounted

## 2 px sprites shared by the follower, hangar and field kit.
static func paint(c: CanvasItem, at: Vector2, id: String, rank: int, time: float) -> void:
	var ink := Color("152235")
	var metal := Color("637b93")
	var white := Color("e1edf1")
	var color := Color("efaf41") if id == "finch" else (Color("46c8c8") if id == "mole" else Color("ed6859"))
	var box := func(x:int,y:int,w:int,h:int,tint:Color):
		c.draw_rect(Rect2(at+Vector2(x,y)*2,Vector2(w,h)*2),tint)
	var flap := roundi(sin(time*12))
	if id == "finch":
		for i in 5:
			box.call(-10+i,-6+i+flap,6,3,ink)
			box.call(-9+i,-5+i+flap,4,1,color)
		box.call(5,-1,4,3,ink)
		box.call(6,0,2,1,color)
	elif id == "mole":
		box.call(-2,-8,2,5,ink)
		box.call(-5,-9,8,3,ink)
		box.call(-4,-8,6,1,color)
		for x in [-9,6]:
			box.call(x,-2,4,7,ink)
			box.call(x+1,-1,2,5,metal)
			box.call(x+1,2,2,1,color)
	else:
		for x in [-8,6]:
			box.call(x,-5,3,9,ink)
			box.call(x+1,-4,1,7,color)
			box.call(x-2,-6,7,2,ink)
			box.call(x-1+flap,-6,5,1,white)
	box.call(-6,-4,12,8,ink)
	box.call(-4,-5,8,10,ink)
	box.call(-5,-3,10,6,metal)
	box.call(-4,-4,8,6,color)
	box.call(-4,-4,7,1,white)
	box.call(-1,-2,7,4,ink)
	box.call(1,-1,1,2,white)
	box.call(4,-1,1,2,white)
	if id == "patch":
		box.call(-4,-1,3,1,white)
		box.call(-3,-2,1,3,white)
	for i in rank:
		box.call(-3+2*i,3,1,1,white)
	box.call(-3,5,5,1+int(flap>0),Color("88e5fc"))
