extends RefCounted
## A spatial recording in chamber coordinates. A landing is recorded once per
## roost. A bad stretch can be retried without losing previously gathered brood.
const ROOSTS=[Vector2(478,-536),Vector2(583,-143),Vector2(1640,-157)]
const FIRES=[Rect2(770,-428,56,199), Rect2(1360,-277,54,277)]
const ROUTE_END=Vector2(1900,-237)
var path=Curve2D.new()
var arrivals=[]
var group=0
var playback=false
var distance=0.0
var delay=0.0

func reset():
	group=0
	path.clear_points()
	arrivals.clear()
	playback=false
	distance=0
	delay=0

func target():
	return ROOSTS[group] if group<3 else ROUTE_END

func danger(a,b):
	for r in FIRES:
		var hazard=r.grow(10)
		var steps=maxi(1,ceili(a.distance_to(b)/6.0))
		for i in range(steps+1):
			if hazard.has_point(a.lerp(b,float(i)/steps)):return true
	return false

func advance(m,before):
	if group==0 or group==4:return
	var previous=path.get_point_position(path.point_count-1)
	if before.distance_to(m.drone)>60 or danger(before,m.drone) or path.point_count>2400:
		var last=arrivals.back()
		while path.point_count>last:path.remove_point(path.point_count-1)
		m.drone=ROOSTS[group-1]
		m.carried_from=m.drone
		m.speed=Vector2.ZERO
		m.trail.clear()
		m.message("TRAIL LOST   /   RESUME FROM THIS ROOST")
	elif previous.distance_to(m.drone)>6:
		path.add_point(m.drone)

func land(m):
	if group==4:
		m.message("Q   PARK HERE   /   CUT THE LAMP ON FOOT")
		return
	if not m.near(m.drone,target(),m.profile.capture+19):
		m.message("FOLLOW THE NURSERY COUNT   /   TWO   ONE   THREE" if group<3 else "TAKE THE TRAIL TO THE OPEN ARCH")
		return
	m.drone=target()
	m.speed=Vector2.ZERO
	m.carried_from=m.drone
	path.add_point(m.drone)
	arrivals.append(path.point_count)
	group+=1
	m.click()
	m.message(["","PAIR RECORDED   /   FIND THE LONE LIGHT","THREE ABOARD   /   FIND THE LAST FAMILY","ALL SIX   /   FLY TO THE OPEN ARCH","Q   PARK   /   CUT THE LAMP ON FOOT"][group])

func darken(m):
	if group<4:
		m.message("THEY NEED A TRAIL TO THE ARCH FIRST")
		return
	playback=true
	m.camera.enabled=true
	m.camera.make_current()
	m.camera.reset_smoothing()
	m.cadet.can_move=false
	m.cadet.velocity=Vector2.ZERO
	m.click()

func update(m,dt):
	distance+=dt*410
	if distance>path.get_baked_length()+160:
		delay+=dt
		if delay>.64:
			playback=false
			m.camera.enabled=false
			m.cadet.camera.make_current()
			m.cadet.camera.reset_smoothing()
			m.cadet.can_move=true
			m.latch()

func render(art,m):
	if not playback:
		for r in FIRES:
			art.block(r.position,r.size,Color("ff471d65"))
			for j in 3:
				var a=r.position+Vector2(10+j*17,0)
				art.line(a,a+Vector2(0,r.size.y),Color("ff9239"),6)
				art.block(a+Vector2(-4,fposmod(m.age*177+j*24,r.size.y-18)),Vector2(8,18),art.WHITE)
			art.label(r.get_center()+Vector2(0,7),"HEAT")
	else:
		art.block(Vector2(-80,-820),Vector2(2320,1160),Color("090f25ca"))
	if path.point_count>1:
		art.c.draw_polyline(path.get_baked_points(),Color("66ece595"),5)
	if group>0 and group<4:
		art.line(path.get_point_position(path.point_count-1),m.drone,art.MINT,4)
	for i in 3:
		var a=ROOSTS[i]
		art.socket(a,i<group)
		var count=m.brood()[i]
		for j in count:
			var pt=a+Vector2((j-(count-1)*.5)*44,-51+sin(m.age*3+j)*6)
			if playback:
				var start=path.get_closest_offset(a)
				var u=maxf(start,distance-18*(j+2*i))
				if u>start:
					pt=path.sample_baked(minf(u,path.get_baked_length()))+Vector2(0,(j-1)*15+sin(m.age*7+j)*6)
			art.moth(pt,j+i,1.4)
	art.socket(ROUTE_END,group==4)
	art.label(ROUTE_END+Vector2(0,-55),"EXIT")
	if playback:
		var head=path.sample_baked(minf(distance,path.get_baked_length()))
		art.bloom(head,95,Color("9cffe5c0"))
		art.disk(head,9,art.WHITE)
