extends Node2D
## The deck is optional. All travel remains in the original star map.
const W := 2240
const INK := Color("172434")
const DARK := Color("25394b")
const STEEL := Color("445a6d")
const LITE := Color("8196a0")
const GLASS := Color("142438")
const SKY := Color("83b8c3")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const NEBULA := preload("res://Ship/nebula.png")
const TABLETS := [preload("res://Assets/Planet1/sanctum_tablet_0.png"), preload("res://Assets/Planet1/sanctum_tablet_1.png"), preload("res://Assets/Planet1/sanctum_tablet_2.png"), preload("res://Assets/Planet1/vault_tablet.png"), preload("res://Assets/Planet1/wreck_comms.png")]
var clock := 0.0

func _ready() -> void:
	Crew.changed.connect(queue_redraw)
	Upgrades.changed.connect(queue_redraw)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func poly(points: Array, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),c)

func label(at: Vector2, text: String, c: Color = SKY, px := 20) -> void:
	draw_string(FONT,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func bevel(x: int,y: int,w: int,h: int,c: Color) -> void:
	rect(x,y,w,h,INK)
	rect(x+4,y+4,w-8,h-8,c)
	rect(x+4,y+4,w-8,4,c.lightened(0.2))
	rect(x+4,y+h-8,w-8,4,c.darkened(0.28))

func vent(x: int,y: int) -> void:
	bevel(x,y,64,32,DARK)
	for i in 6: rect(x+6+i*9,y+8,4,16,INK)

func port(x: int, y: int, w: int, h: int) -> void:
	poly([Vector2(x,y+24),Vector2(x+24,y),Vector2(x+w-24,y),Vector2(x+w,y+24),Vector2(x+w,y+h-24),Vector2(x+w-24,y+h),Vector2(x+24,y+h),Vector2(x,y+h-24)],INK)
	rect(x+12,y+24,w-24,h-48,GLASS)
	rect(x+24,y+12,w-48,h-24,GLASS)
	draw_texture_rect_region(NEBULA,Rect2(x+24,y+24,w-48,h-48),Rect2(0,0,NEBULA.get_width(),NEBULA.get_height()),Color(0.55,0.7,0.85,1),false)
	for i in 30:
		var a := Vector2(x+28+fposmod(i*73.0,w-56),y+28+fposmod(i*41.0,h-56))
		rect(a.x,a.y,2 if i%4 else 4,2 if i%4 else 4,Color("bbcdd8"))
	rect(x+24,y+12,w-48,4,Color("d69b60"))
	rect(x+24,y+h-16,w-48,4,Color("b57c4e"))
	rect(x+8,y+28,4,h-56,STEEL)
	rect(x+w-12,y+28,4,h-56,STEEL)
	# Reflections on the glazing.
	for i in 4:
		rect(x+30+i*4,y+30+i*4,4,20,Color(0.5,0.78,0.85,0.35))

func console(x: int,y: int,wide: int) -> void:
	bevel(x,y,wide,72,STEEL)
	rect(x+8,y+4,wide-16,24,GLASS)
	for i in int((wide-24)/22):
		rect(x+12+i*22,y+12,14,4,SKY if i%3 else Color("cbb36e"))
		rect(x+12+i*22,y+20,8,4,DARK)
	rect(x+8,y+40,wide-16,4,LITE)
	for i in range(4):
		rect(x+12+i*12,y+50,7,6,[INK,SKY,Color("bd995f"),INK][i])
	rect(x+wide-34,y+50,20,6,INK)
	for k in [x+12,x+wide-20]: rect(k,y+72,8,20,INK)

func chair(x: int,y: int) -> void:
	bevel(x,y,32,60,STEEL)
	bevel(x,y+36,60,24,Color("516d80"))
	rect(x+24,y+60,12,20,INK)
	rect(x+12,y+80,36,4,LITE)

func plant(x: int,y: int, seed: int) -> void:
	bevel(x-10,y-20,20,24,Color("b08d6e"))
	rect(x-2,y-42,4,24,Color("42785e"))
	for i in 5:
		var side := -1 if (i+seed)%2 else 1
		rect(x+side*8-4,y-42+i*5,10,8,Color("6eaa7d") if i%2 else Color("4b8469"))
	rect(x-4,y-48,8,12,Color("91bb88"))

func _draw() -> void:
	var trim: Color = Crew.PALETTES[Crew.trim]
	# Continuous cross-section: joists, floor plates, inside walls and pressure hull.
	rect(-1200,-1100,W+2400,2100,Color("101b29"))
	rect(0,-368,W,368,DARK)
	rect(0,-352,W,28,INK)
	rect(0,-324,W,8,STEEL)
	rect(0,-316,W,4,trim)
	rect(0,-312,W,12,DARK.lightened(0.15))
	# Recessed overhead coolant pipes with clamps and ends.
	for x in range(36,W-64,224):
		rect(x,-346,186,8,INK)
		rect(x,-346,186,3,STEEL)
		for clamp_x in [x+12,x+156]:
			rect(clamp_x,-350,8,16,LITE)
	for x in range(0,W,112):
		rect(x+2,-300,108,270,Color("344a5b"))
		rect(x+2,-300,108,4,STEEL)
		rect(x+2,-34,108,4,INK)
		rect(x+8,-282,4,4,LITE)
		rect(x+100,-282,4,4,LITE)
		rect(x+8,-42,4,4,LITE)
	rect(0,-28,W,12,STEEL)
	rect(0,-16,W,4,trim.darkened(0.15))
	rect(0,-12,W,12,INK)
	for x in [0,448,896,1344,1792,2208]:
		bevel(x,-352,32,352,STEEL)
		rect(x+8,-320,16,8,trim)
		rect(x+8,-24,16,8,trim)
		rect(x+12,-260,8,184,Color("293c4d"))
	# Ceiling rail and light fixtures.
	for x in [94,542,990,1438,1886]:
		bevel(x,-300,224,20,INK)
		rect(x+16,-294,192,6,Color("cad7d6"))
		rect(x+16,-288,192,2,SKY)
	for x in [346,794,1242,1690,2138]: vent(x,-296)
	# Bridge: chart screen, controls and a seat.
	port(42,-264,382,132)
	bevel(84,-176,196,80,DARK)
	rect(96,-166,172,58,GLASS)
	for i in range(5):
		var sx := 109+i*29
		rect(sx,-152+(i%3)*11,4+4*(i%2),4+4*(i%2),SKY)
		if i>0: draw_line(Vector2(sx-25,-146+((i-1)%3)*11),Vector2(sx,-146+(i%3)*11),STEEL,2)
	console(70,-96,230)
	chair(322,-84)
	label(Vector2(98,-115),"NAVIGATION",SKY)
	# Crew lounge: large window, benches and an engineer's work cart.
	port(492,-266,380,156)
	bevel(494,-75,134,60,STEEL)
	rect(502,-70,118,10,Color("778f9e"))
	rect(506,-14,12,14,INK); rect(602,-14,12,14,INK)
	bevel(718,-71,106,52,Color("526c80"))
	rect(754,-19,34,19,INK)
	bevel(804,-102,48,102,DARK)
	for i in 3: rect(812,-94+i*26,30,16,STEEL)
	# Archive console and physical copies of discovered artifacts.
	bevel(934,-268,382,164,INK)
	rect(948,-254,354,132,Color("1e3242"))
	for i in Crew.EVIDENCE.size():
		var row: Array = Crew.EVIDENCE[i]
		var x := 953+i*69
		bevel(x,-224,64,96,DARK)
		rect(x+4,-136,56,4,SKY if Crew.archive.has(row[0]) else Color("394f60"))
		if Crew.archive.has(row[0]):
			var tex: Texture2D = TABLETS[i]
			var k := minf(58.0/tex.get_width(),78.0/tex.get_height())
			var dims := tex.get_size()*k
			draw_texture_rect(tex,Rect2(Vector2(x+32,-180)-dims/2,dims),false)
		else:
			label(Vector2(x+26,-170),"?",STEEL)
	label(Vector2(952,-236),"FIELD RECORDS",Color("9eb9c7"))
	console(1004,-102,118)
	# Drone dock: charging rail, rack and three physical bays.
	bevel(1382,-260,382,150,INK)
	var docked := Field.DRONES.filter(func(d): return Upgrades.get_level(d) > 0) + Field.DRONES.filter(func(d): return Upgrades.get_level(d) == 0)   # the ones you own first
	for i in 3:
		var x := 1400+i*118
		bevel(x,-246,108,126,STEEL)
		rect(x+8,-236,92,92,GLASS)
		rect(x+14,-148,80,8,INK)
		var id: String = docked[i]
		var rank := Upgrades.get_level(id)
		if rank > 0:
			DroneArt.paint(self,Vector2(x+54,-182+sin(clock*2+i)*2),id,rank,clock)
		else: label(Vector2(x+22,-174),"EMPTY",LITE)
		label(Vector2(x+10,-128),id.to_upper(),SKY,10)
	console(1508,-96,128)
	for i in 4: rect(1398+i*88,-106,48,4,trim)
	# Quarters: bed and optional garden / reading corner.
	port(1834,-264,354,132)
	bevel(1844,-62,142,48,STEEL)
	rect(1852,-58,126,10,Color("c3ced0"))
	rect(1856,-56,30,10,Color("e3e4db"))
	rect(1890,-58,88,26,trim.darkened(0.28))
	rect(1852,-14,12,14,INK); rect(1968,-14,12,14,INK)
	if Crew.installed.get("garden",false):
		bevel(2000,-118,88,118,STEEL)
		for y in [-66,-10]:
			rect(2008,y,72,6,LITE)
			for i in 3: plant(2022+i*25,y-7,i)
	else:
		bevel(2000,-104,88,104,DARK)
		for i in 3: bevel(2008,-96+i*30,72,24,STEEL)
	if Crew.installed.get("nook",false):
		chair(2112,-84)
		bevel(2116,-152,64,38,STEEL)
		for i in 7: rect(2124+i*7,-146,5,22,[trim,SKY,LITE][i%3])
	else:
		bevel(2112,-78,64,78,DARK)
		vent(2112,-68)
	# Under-floor section with overlapping steel plates and visible cables.
	rect(0,0,W,8,LITE)
	rect(0,8,W,12,STEEL)
	rect(0,20,W,70,INK)
	rect(0,90,W,10,trim.darkened(0.35))
	for x in range(0,W,112):
		bevel(x+4,28,104,52,DARK)
		rect(x+10,38,92,4,STEEL)
		rect(x+10,66,92,4,STEEL)
		if x%224==0: rect(x+10,48,14,12,trim)
	for x in [24,W-32]: rect(x,-340,8,340,INK)
