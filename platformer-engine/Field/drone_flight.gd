class_name DroneFlight
extends CanvasLayer
## A remote camera inside the service shafts. Only this layer runs while piloting.
const FONT=preload("res://Assets/Fonts/arro_pixel.fnt")
const CYAN=Color("85e2df")
const AMBER=Color("ffbb63")
const DARK=Color("111c30")
const WALL=Color("43516a")
const PALE=Color("ede3c8")
var paper=Node2D.new()
var mission=-1
var title=""
var objective=""
var success_text="RELAY ONLINE"
var backdrop:Texture2D
var courier=false
var route:=PackedVector2Array()
var path_wait=0.0
var perks:Dictionary={}
signal completed(id:int,reward:int)
var done=[]
var pos=Vector2.ZERO
var safe=Vector2.ZERO
var velocity=Vector2.ZERO
var age=0.0
var stage=0
var walls=[]
var goals=[]
var rotors=[]
var seals=[]
var flash=0.0
var shield=0
var brake=0.0
var cooldown=0.0
var win=0.0
var model=""
var cargo=false

var feedback=""
var note=0.0
var owner_pause=false

func _ready():
	layer=86
	process_mode=Node.PROCESS_MODE_ALWAYS
	paper.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(paper)
	paper.draw.connect(paint)
	hide()

func rank(id):
	return Field.equipped_rank(id)

func launch(id):
	if visible or get_tree().paused or id in done:return false
	mission=id
	model=Field.active
	pos=Vector2(68,254)
	safe=pos
	velocity=Vector2.ZERO
	stage=0
	age=0
	win=0
	flash=0
	brake=0
	note=0
	cooldown=0
	cargo=false
	shield=int(Field.flight_stat("shield"))
	perks=Field.flight_profile()
	path_wait=0.0
	route.clear()
	walls=[]
	seals=[]
	goals=[]
	rotors=[]
	setup(id)
	if goals.is_empty():return false
	owner_pause=true
	get_tree().paused=true
	show()
	paper.queue_redraw()
	return true

func setup(_id:int):pass

func on_clear():
	completed.emit(mission,5+int(Field.flight_stat("salvage")))

func close():
	hide()
	if owner_pause:get_tree().paused=false
	owner_pause=false

func _exit_tree():
	if owner_pause:get_tree().paused=false

func _input(e):
	if not visible:return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE,KEY_Q:close()
			KEY_SPACE:activate_brake()
	get_viewport().set_input_as_handled()

func activate_brake():
	if cooldown>0:return false
	brake=perks.get("brake",1.4)
	cooldown=perks.get("cooldown",5.0)
	return true

func _process(dt):
	if not visible:return
	var size=get_viewport().get_visible_rect().size
	var scale_to_fit=minf(1.0,minf(size.x/1020.0,size.y/550.0))
	paper.scale=Vector2.ONE*scale_to_fit
	paper.position=((size-Vector2(1000,530)*scale_to_fit)/2).round()
	if win>0:
		win-=dt
		if win<=0:close()
		return
	var input=Vector2(Input.get_axis("left","right"),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_action_pressed("ui_down"))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up")))
	fly(input.limit_length(),minf(dt,.04))
	paper.queue_redraw()

func blade(i):
	return Vector2.from_angle(age*(1.45+.18*i)+i)*68

func fly(dir,dt):
	flash-=dt
	brake-=dt
	cooldown-=dt
	note-=dt
	if stage>=goals.size():return
	if brake<=0:age+=dt*perks["rotor_speed"]
	velocity=velocity.move_toward(dir*(180 if cargo else 245)*perks["speed"],dt*perks["accel"])
	var obstacles=walls+seals.slice(stage)
	for step in [Vector2(velocity.x*dt,0),Vector2(0,velocity.y*dt)]:
		var target=(pos+step).clamp(Vector2(20,67),Vector2(980,447))
		if not obstacles.any(func(r):return r.grow(perks["hull"]).has_point(target)):pos=target
	for i in rotors.size():
		var u=blade(i)
		if flash<=0 and Geometry2D.get_closest_point_to_segment(pos,rotors[i]-u,rotors[i]+u).distance_to(pos)<perks["strike_radius"]:
			flash=perks["recovery"]
			if shield>0:
				shield-=1
				feedback="PATCH   /   SHIELD USED"
			else:
				pos=safe
				velocity=Vector2.ZERO
				feedback="ROTOR STRIKE   /   BACK AT LAST BEACON"
			note=1.3
	if pos.distance_to(goals[stage])<perks["capture"] and clear_signal(pos,goals[stage],obstacles):
		safe=goals[stage]
		stage+=1
		path_wait=0.0
		cargo=courier and stage%2==1
		Sfx.play(self,preload("res://Assets/Sounds/drone_scan.wav"),-12)
		if stage==goals.size():
			done.append(mission)
			win=1.65
			on_clear()
	update_route(dt)

func clear_signal(a:Vector2,b:Vector2,obstacles:Array)->bool:
	for r:Rect2 in obstacles:
		var corners=[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null:return false
	return true

## Navigation routes avoid the solid shaft and unopened shutters. At MK3,
## prefer cells outside rotor sweep range when a less dangerous route exists.
func update_route(dt:float):
	if rank("ojos")<2 or stage>=goals.size():
		route.clear()
		return
	path_wait-=dt
	if path_wait>0:return
	path_wait=.2
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(1,4,49,19)
	grid.cell_size=Vector2(20,20)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var obstacles=walls+seals.slice(stage)
	for yy in range(4,23):
		for xx in range(1,50):
			var cell=Vector2i(xx,yy)
			var point=Vector2(cell)*20
			if obstacles.any(func(r):return r.grow(perks["hull"]+8).has_point(point)):
				grid.set_point_solid(cell,true)
			elif rank("ojos")>=3 and rotors.any(func(b):return b.distance_to(point)<94):
				grid.set_point_weight_scale(cell,5.0)
	var from=nearest_cell(grid,pos)
	var target=nearest_cell(grid,goals[stage])
	route=grid.get_point_path(from,target) if grid.region.has_point(from) and grid.region.has_point(target) else PackedVector2Array()

func nearest_cell(grid:AStarGrid2D,point:Vector2)->Vector2i:
	var best=Vector2i(-1,-1)
	var distance=INF
	var center=Vector2i((point/20).round())
	for yy in range(center.y-2,center.y+3):
		for xx in range(center.x-2,center.x+3):
			var id=Vector2i(xx,yy)
			if not grid.region.has_point(id) or grid.is_point_solid(id):continue
			var d=point.distance_squared_to(Vector2(id)*20)
			if d<distance:
				distance=d
				best=id
	return best

func rect(r,c):paper.draw_rect(r,c)
func word(x,y,s,c=PALE,size=20):
	paper.draw_string(FONT,Vector2(x,y),s,0,-1,size,c)

func paint():
	rect(Rect2(-2000,-1400,5000,3300),Color("070d1aeb"))
	rect(Rect2(-4,-4,1008,538),CYAN)
	rect(Rect2(0,0,1000,530),DARK)
	if backdrop:paper.draw_texture_rect(backdrop,Rect2(0,48,1000,418),false,Color(.39,.43,.51))
	for j in range(0,1000,50):
		for y in [48,458]:rect(Rect2(j,y,46,8),WALL)
	for r in walls:
		rect(r,DARK)
		rect(r.grow(-4),WALL)
		for y in range(int(r.position.y)+10,int(r.end.y)-9,22):
			rect(Rect2(r.position.x+8,y,r.size.x-16,7),Color("253247"))
	for r in seals.slice(stage):
		for y in range(int(r.position.y),int(r.end.y),14):rect(Rect2(r.position.x,y,r.size.x,6),AMBER)
	for i in rotors.size():
		var b=rotors[i]
		var u=blade(i)
		paper.draw_arc(b,69,0,TAU,40,Color("cab39788"),2)
		paper.draw_line(b-u,b+u,AMBER if brake<=0 else CYAN,11)
		paper.draw_circle(b,15,WALL)
		paper.draw_circle(b,6,PALE)
	if rank("ojos") and stage<goals.size():
		if route.size()>1:
			for i in range(1,route.size()):paper.draw_dashed_line(route[i-1],route[i],CYAN,2,6)
		else:paper.draw_dashed_line(pos,goals[stage],CYAN,2,10)
	for i in goals.size():
		var b=goals[i]
		var c=CYAN if i<stage else (AMBER if i==stage else STONE)
		paper.draw_circle(b,27,DARK)
		paper.draw_arc(b,26,0,TAU,16,c,4)
		word(b.x-6,b.y+7,str(i+1),c)
		if courier:word(b.x-28,b.y+46,"CELL" if i%2==0 else "DOCK",c)
	if not model.is_empty():DroneArt.paint(paper,pos,model,rank(model),age,1.0)
	else:paper.draw_texture_rect(PetDrone.STARTER,Rect2(pos-Vector2(20,15),Vector2(40,30)),false)
	if cargo:rect(Rect2(pos.x-8,pos.y+15,16,12),AMBER)
	if shield>0 or flash>0:paper.draw_arc(pos,26,0,TAU,24,CYAN,2)
	word(18,31,title,CYAN)
	var flight_name="SCOUT" if model=="" else "%s MK%d"%[model.to_upper(),rank(model)]
	if Field.support!="":flight_name+=" + %s MK%d"%[Field.support.to_upper(),rank(Field.support)]
	word(380,31,flight_name)
	word(690,31,"BEACONS   %d / %d"%[stage,goals.size()],AMBER)
	word(18,492,"WASD / ARROWS    SPACE  BRAKE %s    Q  RECALL"%("READY" if cooldown<=0 else str(ceili(cooldown))))
	word(18,520,success_text if win>0 else (feedback if note>0 else objective),CYAN)
	if rank("patch")>0:word(820,492,"SHIELDS %d"%shield,CYAN)
const STONE=Color("abb7ca")
