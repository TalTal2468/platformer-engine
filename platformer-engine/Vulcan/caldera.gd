extends Node2D
## Each shelf is authored from its left edge. The same coordinates drive art, hazards and collision.
const FONT = preload("res://Assets/Fonts/arro_pixel.fnt")
const COIN = preload("res://coin.tscn")
const AREAS = ["ASHFALL SHELF","OBSIDIAN REACH","GLASS CAUSEWAY","THERMAL ARRAY","BLACKGLASS CITY","FAULT ENGINE","CALDERA CROWN"]
const ARCHIVE = [
	"THE FIRST MOTH FOLLOWED US OUT OF THE FISSURE.",
	"THE GLASS HOLDS A SHADOW OF EVERY ERUPTION.",
	"OUR STREETS WERE CAST FROM THE FIRST FLOW.",
	"ONE HEART. THREE DISTRICTS. NEVER ALL AT ONCE.",
	"WE CLOSED THE RING OURSELVES. THE NESTS WERE STILL WARM.",
	"WE MOVED THE CITY ONE SPAN TO SPARE THE HATCHERY.",
	"WHEN THE WINGS RETURN, TURN THE RING TOWARD THE SKY."]
@onready var p: Player = $Player
var story=preload("res://Vulcan/six_returns.gd").new()
var shelves = []
var pools = []
var zones = []
var locks = []
var markers = []
var extras = []
var glass = []
var lifts = []
var x := 0
var y := 0
var zone := -1
var current := -1
var elapsed := 0.0
var prompt := ""
var notice := ""
var life := 0.0
var complete := false
var sunrise:=0.0
var sky = []
var hud := Node2D.new()
var found := 0
var voice := AudioStreamPlayer.new()

func solid(r:Rect2, moving := false):
	var b = AnimatableBody2D.new() if moving else StaticBody2D.new()
	var c := CollisionShape2D.new()
	c.shape = RectangleShape2D.new()
	c.shape.size = r.size
	c.position = r.size/2
	b.position = r.position
	b.add_child(c)
	add_child(b)
	return b

func coin(at:Vector2):
	var c = COIN.instantiate()
	c.position = at
	c.name = "Amber_%d_%d" % [at.x,at.y]
	add_child(c)

func bank(w:int):
	var r = Rect2(x,y,w,1200)
	shelves.append([r,zone])
	solid(r)
	x += w

func cross(gap:int, rise:int, width:int):
	var sy = y
	y -= rise
	pools.append(Rect2(x,maxi(y,sy)+98,gap,1000))
	x += gap
	coin(Vector2(x+55,y-42))
	bank(width)

func section():
	zone += 1
	zones.append(x)
	bank(560)
	markers.append(Vector2(x-420,y))
	# Optional upper archive balconies are one-way so the low route stays open.
	var r = Rect2(x-290,y-244,192,26)
	solid(r).get_child(0).one_way_collision = true
	extras.append([r,false,zone])
	coin(r.position+Vector2(42,-38))

func trail(steps:Array):
	for s in steps: cross(s[0],s[1],s[2])

func shutter():
	var r = Rect2(x-105,y-460,34,460)
	glass.append([r,solid(r)])

var ledges=[]
var sights=[]
const SIGHTS=[
	["THE SULFUR STEPS","SIX BELTS FASTENED. NO FOOTPRINTS LEAD AWAY."],
	["GLASSWIND PASS","THE SIGNAL IS COMING FROM THE COOLING PIPES."],
	["THE FIRST CHANNEL","THREE MARKS IN THE MIDDLE LIFT THE NURSERY SHUTTERS."],
	["THE DIVIDE","TWO BLINKS. ONE. THREE. THEN A PAUSE."],
	["ASH VIADUCT","OUR YOUNG LEARN THE WAY BY COPYING LIGHT."],
	["FOUNDRY ROW","SOMEONE LEFT A HUMAN LAMP ON THE OTHER SIDE."],
	["THE OLD AQUEDUCT","SENN LEFT TWO FRAMES OF FILM IN THE GLASS."],
	["THE WITNESS WALK","A WINCH CABLE. ONE EMPTY HARNESS."],
	["SEISMIC RIDGE","THE BROOD WAITS FOR THE NEXT FLASH."],
	["THE DIVIDED LINE","THE LAMP IS BRIGHTER THAN EVERY STAR ABOVE IT."],
	["THE CHIMNEYS","SIX DOTS RISING THROUGH THE ASH."],
	["SKYLINE SPUR","THE BEACON SWITCH IS ON THE FAR SIDE OF THE LIFT."]]

func overlook(steps):
	# Each ridge has an upper route that lands beyond the low traverse.
	var region=sights.size()
	var x0=x
	var y0=y
	markers.append(Vector2(x-90,y))
	trail(steps)
	var count=int((x-x0-220)/310.0)
	sights.append(Vector2(x0-145,y0))
	for i in count:
		var arc=float(i)/count
		var h=lerpf(y0,y,arc)-252-110*sin(PI*arc)
		var shelf_y=10000
		for slab in shelves:
			if slab[0].end.x>x0+i*310-320 and slab[0].position.x<x0+i*310+240:shelf_y=minf(shelf_y,slab[0].position.y)
		match region%4:
			1:h-=min(i,count-i)*75
			2:h-=100*sin(arc*PI*2)
			3:h-=55*(i%2)
		# Several routes climb to a lookout, others cross the entire gorge.
		if region in [2,5,7,10] and i>4:break
		h=minf(h,shelf_y-244)
		var r=Rect2(x0+i*310-70,round(h),186,24)
		solid(r).get_child(0).one_way_collision=true
		ledges.append(r)
		coin(r.position+Vector2(88,-46))
		if i==4 and region in [2,5,7,10]:
			for offset in [-54,54]:coin(r.position+Vector2(88+offset,-48))
	markers.append(Vector2(x-114,y))

func puzzle():
	bank(530)
	var m=preload("res://Vulcan/works.gd").new()
	m.name="Engine"+str(locks.size())
	add_child(m)
	m.setup(locks.size(),Vector2(x,y))
	locks.append(m)
	markers.append(Vector2(x-135,y))
	x+=m.width
	bank(540)
	markers.append(Vector2(x-190,y))

func lift():
	var at = Vector2(x,y)
	markers.append(at-Vector2(100,0))
	lifts.append([at,solid(Rect2(x,y,210,28),true)])
	pools.append(Rect2(x,y+110,210,1100))
	x += 210
	y -= 450
	bank(320)

func _ready():
	sky = [preload("res://Vulcan/view0.png"),preload("res://Vulcan/view1.png"),
		preload("res://Vulcan/view2.png"),preload("res://Vulcan/view3.png")]
	var layer = CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(hud)
	hud.draw.connect(draw_hud)
	add_child(voice)
	section()
	trail([[130,55,350],[160,-80,340],[140,90,270],[180,-65,420]])
	puzzle()
	overlook([[129, 68, 423], [180, 102, 335], [155, -54, 465], [150, -104, 394], [124, -12, 475]])
	section()
	trail([[170,118,220],[136,92,270],[170,-150,300],[154,96,410]])
	shutter()
	trail([[112,-168,242],[170,-132,360],[122,-94,270]])
	overlook([[180, -94, 405], [122, -95, 310], [157, 58, 446], [166, 106, 395], [184, 25, 460]])
	section()
	overlook([[152, 94, 416], [134, 110, 358], [173, 35, 315], [176, -104, 380], [148, -135, 456]])
	puzzle()
	trail([[165,-90,255],[156,-100,342]])
	overlook([[168, -122, 421], [139, -114, 372], [167, 64, 448], [180, 95, 339], [128, 77, 417]])
	trail([[150,108,276],[172,-48,352],[126,-60,370]])
	section()
	overlook([[176, 85, 352], [130, -40, 405], [139, 87, 410], [157, -112, 495], [166, -20, 435]])
	puzzle()
	trail([[145,80,220],[180,-100,320]])
	overlook([[150, -80, 407], [171, 92, 412], [140, -120, 374], [173, 48, 420], [152, 60, 385]])
	trail([[150,108,276],[172,-48,352],[126,-60,370]])
	trail([[180,-160,350],[124,-102,300]])
	section()
	shutter()
	trail([[158,-114,275],[135,95,260],[172,100,310]])
	overlook([[180, 75, 314], [177, 93, 475], [147, -125, 405], [134, 82, 413], [153, -125, 460]])
	puzzle()
	trail([[170,-70,340],[140,105,350]])
	overlook([[128, -85, 449], [176, -125, 412], [154, 94, 351], [168, 76, 318], [140, 40, 415]])
	trail([[150,108,276],[172,-48,352],[126,-60,370]])
	section()
	overlook([[140, 88, 404], [175, 65, 352], [183, 80, 373], [163, -120, 430], [155, -113, 420]])
	trail([[150,108,276],[172,-48,352],[126,-60,370]])
	trail([[154,120,264],[148,90,350],[166,115,296]])
	overlook([[170, -87, 438], [148, 58, 351], [168, -103, 436], [170, 112, 343], [147, 20, 461]])
	puzzle()
	section()
	overlook([[140, 105, 350], [160, 120, 377], [170, -68, 373], [170, 81, 330], [150, -105, 450]])
	lift()
	trail([[150,112,254],[152,118,306]])
	overlook([[180, 97, 404], [158, 108, 390], [165, -53, 353], [120, 94, 407], [168, 85, 458]])
	lift()
	trail([[140,110,240],[180,80,360]])
	lift()
	bank(1080)
	solid(Rect2(-50,-1200,50,2400))
	solid(Rect2(x-40,y-1200,40,1400))
	build_galleries()
	ambience()
	p.camera.limit_right = x
	p.player_respawned.connect(func(): p.camera.reset_smoothing())
	geology=preload("res://Vulcan/strata.gd").new()
	geology.install(self)
	story.install(self)
	queue_redraw()

func tell(s:String, seconds:=2.6):
	notice = s
	life = seconds
	# A quiet, short mechanical click with a decaying resonant tail.
	var wave = AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var samples = PackedByteArray()
	samples.resize(6000)
	for i in 3000:
		samples.encode_s16(i*2,int(4800*sin(i*0.13+sin(i*0.04))*exp(-i/610.0)))
	wave.data = samples
	voice.stream = wave
	voice.play()

func _physics_process(dt):
	elapsed += dt
	if complete:sunrise+=dt
	life -= dt
	var pos = p.position
	var active = 0
	for i in zones.size():
		if pos.x >= zones[i]: active = i
	if current != active:
		current = active
		tell(AREAS[current])
	prompt = ""
	var use = Input.is_action_just_pressed("interact") and not p.is_dead
	if chamber>=0:
		if p.is_dead:chamber=-1
		else:gallery_tick(use)
		queue_redraw()
		hud.queue_redraw()
		return
	story.tick()
	for i in sights.size():
		if pos.distance_to(sights[i])<110:
			prompt="F   /   "+SIGHTS[i][0] if life<=0 else ""
			if use:
				tell(SIGHTS[i][1],4.0)
				prompt=""
	for at in markers:
		if pos.distance_to(at)<88 and p.is_on_floor(): p.get_node("PlayerSpawnPoint").global_position = at-Vector2(0,2)
	for a in extras:
		if a[1] and a[2] in GALLERIES and life<=0 and pos.distance_to(a[0].position+Vector2(112,0))<78:
			prompt = "F  /  ENTER "+GALLERIES[a[2]]
			if use:
				chamber=a[2]
				origin=a[0].position+Vector2(110,0)
				travel(gallery_at(chamber))
				return
		if not a[1] and pos.distance_to(a[0].position+Vector2(112,0))<78:
			prompt = "F  /  READ BUILDER RECORD"
			if use:
				found += 1
				a[1] = true
				prompt = ""
				tell(ARCHIVE[a[2]],4.0)
	for a in glass:
		if is_instance_valid(a[1]) and absf(pos.x-a[0].get_center().x)<80:
			prompt = "DOUBLE TAP  /  DASH THROUGH GLASS"
			if p.is_dashing:
				a[1].queue_free()
				tell("BLACKGLASS FRACTURED",1.2)
	var remote=false
	for m in locks:
		m.tick(dt,p,use)
		if m.parked:remote=true
	p.get_node("PetDrone").modulate.a=0.0 if remote else 1.0
	for a in lifts:
		var t = clampf((1.0-cos(elapsed*1.25))*0.8-0.3,0,1)
		a[1].position = a[0]-Vector2(0,450*t)
	rescued=maxf(0,rescued-dt)
	for r in pools:
		if r.has_point(pos) and not p.has_flashed_red and not p.is_dead:
			if Field.patch_rescue(p,true):
				rescued=Field.patch_left
			else:p.die()
			break
	if pos.y>1550: p.die()
	if pos.x>x-825 and not complete and locks.all(func(m):return m.solved):
		prompt = "F  /  SWITCH OFF THE DISTRESS BEACON"
		if use:
			complete = true
			story.finish()
			GameState.finish_planet("vulcan")
			tell("VULCAN  /  THE SKY IS OPEN",4)
			$Gameplay/Narrator.queue_finished.connect($Gameplay/PlanetLink.leave,CONNECT_ONE_SHOT)
	queue_redraw()
	hud.queue_redraw()

func box(a,b,w,h,c):
	draw_rect(Rect2(round(a),round(b),w,h),Color(c))

func tag(at,s,size=20):
	var w = FONT.get_string_size(s,0,-1,size).x
	draw_string(FONT,at-Vector2(w/2,0),s,0,-1,size,Color("fff0cf"))

func deck(r):
	geology.deck(self,r)

func rock(r,z):
	geology.crust(self,r,z)

func _draw():
	if DisplayServer.get_name()=="headless":return
	if current<0 or geology==null:return
	var cam = get_viewport().get_camera_2d().get_screen_center_position()
	var size = get_viewport_rect().size/get_viewport().get_camera_2d().zoom
	var s = maxf(size.x/16,size.y/9)*1.26
	var frame = Rect2(cam-Vector2(8*s+sin(cam.x*.00048)*s,4.5*s+80*sin(cam.y*.002)),Vector2(16,9)*s)
	draw_texture_rect(sky[0],frame,false)
	for entry in [[2,1],[4,2],[5,1],[6,3]]:
		var a = smoothstep(zones[entry[0]]-370,zones[entry[0]]+370,cam.x)
		if a>0:draw_texture_rect(sky[entry[1]],frame,false,Color(1,1,1,a))
	if chamber>=0:
		gallery_art()
		return
	var left = cam.x-size.x*.5-80
	var right = cam.x+size.x*.5+80
	geology.vista(self,cam,size)
	geology.district(self,cam,size)
	story.scenery(left,right)
	for i in sights.size():
		var at=sights[i]
		if at.x<left-3400 or at.x>right+400:continue
		if i in [0,4,8]:
			tag(at-Vector2(0,157),"F")
		box(at.x-6,at.y-128,12,128,"302a3d")
		box(at.x-28,at.y-134,56,61,"253347")
		box(at.x-20,at.y-125,40,5,"ffcb77")
		for n in 3:box(at.x-16,at.y-110+n*10,30-n*4,4,"a8c8c7")
	for data in shelves:
		var r = data[0]
		if r.end.x>left and r.position.x<right:rock(r,data[1])
	for r in ledges:
		if r.end.x>left and r.position.x<right:deck(r)
	for a in lifts:
		var b = a[0]
		box(b.x+86,b.y-510,38,710,"222332")
		for k in 17:box(b.x+92,b.y-500+k*34,26,10,"786761")
		deck(Rect2(a[1].position,Vector2(210,30)))
	for a in extras:
		var b = a[0].position
		deck(a[0])
		box(b.x+92,b.y-82,48,82,"2d3245")
		box(b.x+96,b.y-78,40,74,"50586b")
		draw_arc(b+Vector2(116,-52),11,0,TAU,12,Color("8ae2da") if not a[1] else Color("facc77"),4)
		box(b.x+114,b.y-42,4,24,"8ae2da")
	for a in glass:
		if is_instance_valid(a[1]):
			var b = a[0].position
			box(b.x,b.y,34,460,"245665dd")
			for k in 23:
				draw_line(b+Vector2(34*(k%2),20*k),b+Vector2(34*(1-k%2),20*k+20),Color("96d6db"),3)
	for a in markers:
		box(a.x-5,a.y-65,10,65,"363849")
		box(a.x-10,a.y-70,20,20,"8adad3")
	for r in pools:
		if r.end.x<left or r.position.x>right:continue
		geology.flow(self,r)
	for k in (6 if locks[4].solved and not complete else 0):
		var moth = Vector2(left+fposmod(381*k+elapsed*49,size.x+160),cam.y-120+sin(elapsed*2+k)*32+55*(k%3))
		var flap = roundi(6*sin(elapsed*17+k))
		box(moth.x-6,moth.y+flap,7,5,"f7b059")
		box(moth.x+4,moth.y+flap,7,5,"f7b059")
		box(moth.x,moth.y,5,8,"55384a")
	for j in 54:
		var u = left+fposmod(j*179+elapsed*16,size.x+160)
		var v = cam.y+size.y/2-fposmod(j*113+elapsed*(20+j%14),size.y)
		box(u,v,3,4,"ffdf94ad")
	var end = Vector2(x-630,y)
	if end.x<right+480:geology.crown(self,end)

func draw_hud():
	var size = get_viewport_rect().size
	for m in locks:
		if m.flying or (not m.solved and abs(p.position.x-m.position.x-990)<1160 and abs(p.position.y-m.position.y)<600):
			m.illustration.hud(m,hud,size)
	var msg = prompt if prompt!="" else (notice if life>0 else "")
	if msg=="":return
	var w = FONT.get_string_size(msg,0,-1,20).x
	var line=$Gameplay/Narrator.current
	var lift=76
	if line:
		if line.speaker=="CADET":lift=112
		else:lift=163
	var b = Vector2(round((size.x-w)/2),size.y-lift)
	hud.draw_rect(Rect2(b-Vector2(14,26),Vector2(w+28,38)),Color("101a2bea"))
	hud.draw_rect(Rect2(b-Vector2(14,26),Vector2(4,38)),Color("89dbdb"))
	hud.draw_string(FONT,b,msg,0,-1,20,Color.WHITE)

# Three optional galleries above the main caverns. Missing a jump returns
# the player to the gallery entrance. A return arch is always available.
const GALLERIES = {1:"THE ASH ROOST",3:"THE COUNTERWEIGHT",4:"THE LAST HATCHERY"}
var chamber := -1
var origin := Vector2.ZERO
var steps = []
var nests = []
var freed = {}
var ambient := AudioStreamPlayer.new()

func ambience():
	add_child(ambient)
	ambient.stream = preload("res://Assets/Sounds/cave_air.mp3")
	ambient.volume_db = -24
	ambient.finished.connect(ambient.play)
	ambient.play()

func gallery_at(i):
	return Vector2(zones[i]+200,-3300)

func build_galleries():
	for i in GALLERIES:
		var a = gallery_at(i)
		for j in 6:
			var rise = [0,115,230,145,230,316][j]
			var b = a+Vector2(310*j-90,-rise)
			var r = Rect2(b,Vector2(186,26))
			var body = solid(r,i==3 and j in [2,4])
			body.get_child(0).one_way_collision = true
			steps.append([body,b,i,j])
			if j>0:
				coin(b+Vector2(54,-42))
			if j in [1,3,5]:
				nests.append([b+Vector2(120,0),i,false])

func travel(at):
	p.velocity = Vector2.ZERO
	p.global_position = at-Vector2(0,3)
	p.camera.reset_smoothing()

func gallery_tick(use):
	var a = gallery_at(chamber)
	var pos = p.position
	if pos.y>a.y+190 or pos.x<a.x-180 or pos.x>a.x+1780:
		travel(a)
		return
	for item in steps:
		if item[2]==3 and item[3] in [2,4]:
			item[0].position = item[1]+Vector2(0,100*sin(elapsed*2+item[3]*PI/2))
	if pos.distance_to(a)<88:
		prompt = "F  /  RETURN TO THE ARCHIVE"
		if use:
			chamber = -1
			travel(origin)
		return
	var count = 0
	for n in nests:
		if n[1]!=chamber:continue
		if n[2]:count+=1
		if pos.distance_to(n[0])<72 and p.is_on_floor():
			if not n[2]:
				prompt = "F  /  RELEASE THE MOTHS"
				if use:
					n[2] = true
					count += 1
					tell("THE ROOST STIRS",1.2)
	if count==3:
		if not freed.has(chamber):
			freed[chamber]=true
			tell("THE FLOCK WILL MEET YOU AT THE CROWN",3)
		prompt="F  /  FOLLOW THE FLOCK HOME"
		if use and life<=0:
			chamber=-1
			travel(origin)
		elif life>0:prompt=""
	elif prompt=="" and life<=0:
		prompt = GALLERIES[chamber]+"   /   "+str(count)+" OF 3 ROOSTS"

func gallery_art():
	var a = gallery_at(chamber)
	for item in steps:
		if item[2]!=chamber:continue
		var b = item[0].position
		deck(Rect2(b,Vector2(186,26)))
		for j in [10,150]:
			box(b.x+j,b.y+25,24,620,"262438")
			box(b.x+j+4,b.y+25,5,620,"464453")
	draw_arc(a-Vector2(0,54),54,0,TAU,32,Color("a7e4d5"),8)
	for n in nests:
		if n[1]!=chamber:continue
		var b = n[0]
		for j in 5:
			var h = 12+abs(2-j)*6
			box(b.x-30+j*12,b.y-h,12,h,"a26e49")
			var tip = b+Vector2(j*10-24,-h-12)
			if n[2]:tip+=Vector2(72*sin(elapsed+j),-90+sin(j*7+elapsed)*48)
			box(tip.x,tip.y,12,8,"ffc36f")
			box(tip.x+4,tip.y-4,4,14,"fff1a1")

var geology
var rescued:=0.0

func _unhandled_key_input(event):
	if not (event is InputEventKey) or not event.pressed or event.echo or event.ctrl_pressed or get_tree().paused:return
	for m in locks:
		if m.flying and event.physical_keycode==KEY_ESCAPE:
			m.disengage()
			get_viewport().set_input_as_handled()
			return
		var dx=p.position.x-m.position.x
		if event.physical_keycode==KEY_Q and not m.solved and dx>=-170 and dx<2050 and abs(p.position.y-m.position.y)<500:
			m.change_focus()
			get_viewport().set_input_as_handled()
			return

func drone_hint(rank):
	for m in locks:
		if m.solved or p.position.x<m.position.x-300 or p.position.x>m.position.x+m.width+100:continue
		m.guide(rank)
		return true
	return false
