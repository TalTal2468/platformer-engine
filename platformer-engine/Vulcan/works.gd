extends Node2D
## The player and the remote occupy one continuous chamber. A parked drone
## stays in its socket and the machine runs with either operator in control.
const TITLES=["THE HANGING SPRING","THE TIDAL FOUNDRY","THE NEGATIVE CHOIR","THE HELIOGRAPH","THE ECLIPSE ENGINE"]
const ART=preload("res://Vulcan/engraving.gd")
const WIDTH=2240
const CENTRES=[670,1570]
var STATIONS=[Vector2(170,0),Vector2(340,0),Vector2(1020,0),Vector2(1210,0)]
const LENSES=[[10,3,2],[2,5,6]]
const GRIDS=[[2,2,0,0,0,2,1,0,2,1,0,0],[2,2,0,0,2,0,0,1,0,0,1,0]]
const GEARS=[[0,6],[-1,10]]
const CHORD=[7,8,1,12]
const NESTS=[2,1,3]
var migration=preload("res://Vulcan/migration.gd").new()
var inspected=[false,false,false]

func brood():
	return world.story.flight_counts if world.story.flight_counts.size()==3 else NESTS

func guiding():
	return kind==4 and phase==1

func listen():
	return kind==2 and chord==3 and not solved

const BELLS=[1,4,8]
const KEYS=[3,6,12]
var MOTES=[Vector2(560,-520),Vector2(1510,-520)]
var MOLDS=[Vector2(670,-157),Vector2(1570,-157)]
var HATCH=[240,1120]
var VALVES=[Vector2(480,-425),Vector2(1090,-495),Vector2(1700,-425)]
const CAP=[6,4,3]
const CYLINDERS=[Vector2(280,-190),Vector2(880,-190),Vector2(1450,-190)]
var TONES=[Vector2(330,-462),Vector2(1120,-490),Vector2(1760,-460)]
var INSTRUMENTS=[Vector2(75,0),Vector2(220,0),Vector2(365,0),Vector2(985,0),Vector2(1120,0),Vector2(1255,0)]
@export_range(0,4) var kind:int
var width=WIDTH
var solved=false
var barrier
var decks=[]
var phase=0
var charge=[0.0,0.0]
var opening=0.0
var flying=false
var parked=false
var drone=Vector2.ZERO
var speed=Vector2.ZERO
var dock=-1
var cargo=-1
var rotor_time=0.0
var brake=0.0
var cool=0.0
var immunity=0.0
var shield=0
var profile={}
var blades=[]
var hinges=[0,0]
var liquid=[6,0,0]
var paths={}
var fluid=[6.0,0.0,0.0]
var chord=0
var tone=-1
var beam=[]
var light_exit=-1
var tilt=1
var last_note=""
var timer=0.0
var age=0.0
var hint_time=0.0
var connection=0.0
var camera:Camera2D
var illustration
var world
var cadet
var carried_from=Vector2.ZERO
var guide_rank=0
var landed=0
var trail=[]
var last_hit=0.0
var remote_art:Node2D
const IRIS=[170,1020]
const VEIL=-428

func bind_room(level):
	world=level
	cadet=world.p
	decks=[$Span0,$Span1]
	barrier=$ExitGate
	var control=$Controls
	match kind:
		0:
			HATCH=[control.get_node("Ground0").position.x,control.get_node("Ground1").position.x]
			MOTES=[control.get_node("Socket0").position,control.get_node("Socket1").position]
			MOLDS=[control.get_node("Socket2").position,control.get_node("Socket3").position]
		1,2:
			var stations=[]
			for i in (4 if kind==1 else 6):
				stations.append(control.get_node("Ground%d"%i).position)
			var sockets=[]
			for i in 3:sockets.append(control.get_node("Socket%d"%i).position)
			if kind==1:
				STATIONS=stations
				VALVES=sockets
			else:
				INSTRUMENTS=stations
				TONES=sockets
		3,4:
			for i in 4:STATIONS[i]=control.get_node("Ground%d"%i).position

	camera=Camera2D.new()
	camera.enabled=false
	camera.position_smoothing_enabled=true
	camera.position_smoothing_speed=6
	add_child(camera)
	blades=[[Vector2(845,-455)],[Vector2(800,-336),Vector2(1420,-348)],[Vector2(700,-395),Vector2(1430,-410)],[],[Vector2(906,-353),Vector2(1380,-405)]][kind]
	illustration=ART.new()
	remote_art=Node2D.new()
	remote_art.z_index=5
	add_child(remote_art)
	remote_art.draw.connect(draw_remote)
	if kind>=3:trace()
	refresh()
	set_process(false)

func refresh():
	profile=Field.flight_profile()
	shield=int(profile.shield)

func near(at:Vector2,point:Vector2,r:float):
	return at.distance_to(point)<=r

func message(s,seconds=2.0):
	last_note=s
	timer=seconds

func change_focus():
	if migration.playback:return
	if flying:
		release()
		return
	if solved or cadet.is_dead or cadet.has_flashed_red or not cadet.is_on_floor() or not cadet.can_move:return
	if not parked:
		drone=(cadet.position-position+Vector2(0,-82)).clamp(Vector2(32,-570),Vector2(1980,-50))
		carried_from=drone
		refresh()
	else:
		profile=Field.flight_profile()
	flying=true
	parked=true
	speed=Vector2.ZERO
	cadet.velocity=Vector2.ZERO
	cadet.can_move=false
	camera.position=Vector2(1035,-254)
	camera.zoom=Vector2.ONE*minf(get_viewport_rect().size.x/2190.0,get_viewport_rect().size.y/1110.0)
	camera.enabled=true
	camera.make_current()
	camera.reset_smoothing()
	timer=0
	Sfx.play(self,preload("res://Assets/Sounds/drone_scan.wav"),-16)

func release():
	if not flying:return
	flying=false
	cadet.can_move=true
	cadet.velocity=Vector2.ZERO
	camera.enabled=false
	cadet.camera.make_current()
	cadet.camera.reset_smoothing()
	timer=0

func disengage():
	if guiding():
		if migration.playback:
			flying=true
		migration.reset()
	release()
	parked=false
	# The valve or mirror is physically carried by the drone.
	dock=-1
	cargo=-1
	trail.clear()
	if kind>=3:trace()

func click():
	Sfx.play(self,preload("res://Assets/Sounds/dock_clamp.wav"),-12)
	connection=.65

func latch():
	if solved:return
	phase+=1
	world.story.latched(self)
	click()
	if phase==1:
		if kind==4:
			cargo=-1
			dock=-1
			trace()
		message(["FIRST ROW CLEAR   /   THAW THE OTHER THREE SEATS","CHECK THE BROOD ABOVE EACH TANK","CROSS TO THE BACK OF THE GLASS","FIRST FRAME   /   EXPOSE THE LOWER PLATE","CROSS TO THE CENTRE   /   RECORD A FLIGHT"][kind],2.6)
	else:
		solved=true
		release()
		parked=false
		world.tell(["RELIEF BUS   /   EMPTY","NURSERY   /   SIX ALIVE","BEACON   /   SOURCE LOCATED","FILM   /   PILOT RECOVERED","ALL SIX THROUGH THE ARCH"][kind],2.8)
		if GameState.take(self):
			GameState.add_coins(5+int(Field.flight_stat("salvage")))
			Field.train(Field.active,4)
			Field.train(Field.support,2)
		Field.power=Field.max_power()

func sockets():
	match kind:
		0:return [MOTES[phase],MOLDS[phase]] if not solved else []
		1:return VALVES
		2:return TONES
		_:
			var a=[]
			for idx in LENSES[kind-3]:a.append(cell(idx))
			return a

func hand(at):
	if kind==2:
		for i in INSTRUMENTS.size():
			if near(at,INSTRUMENTS[i],58):return i
	else:
		for i in STATIONS.size():
			if near(at,STATIONS[i],70):return i
	return -1

func aperture():
	if solved:return -1
	var at=cadet.position-position
	var plate=IRIS[phase] if kind==4 else HATCH[phase]
	if cadet.is_on_floor() and abs(at.y)<12 and abs(at.x-plate)<72:return phase
	return -1

func remote_action():
	if guiding():
		migration.land(self)
		return
	if listen():
		tone=-1
		message("BELLS MUTED   /   STRIKE ONLY THE GLASS")
		return
	if kind==4 and cargo<0:
		if near(drone,MOTES[phase],profile.capture+19):
			cargo=phase
			drone=MOTES[phase]
			carried_from=drone
			speed=Vector2.ZERO
			click()
			message("LENS CHARGED   /   FIT IT TO THE SUN TRACK")
		else:message("TAKE A COLD SEED TO POWER THE LENS")
		return
	var points=sockets()
	var which=-1
	var reach=profile.capture+19
	for i in points.size():
		if near(drone,points[i],reach):which=i
	if which<0:
		message("MOVE CLOSER TO A BRASS SOCKET",1.0)
		return
	match kind:
		0:
			if which==0:
				cargo=phase
				message("COLD SEED   /   CARRY IT BELOW THE SHUTTER")
			elif cargo==phase:
				cargo=-1
				latch()
			else:
				message("THE CAST NEEDS A SEED FROM ABOVE")
				return
		1:
			dock=which
			message("HOSE CLAMPED   /   Q   RETURN TO THE PUMPS")
		2:
			tone=which
			message("IMPRINT HELD   /   Q   STRIKE A GLASS KEY")
		_:
			if dock==which:tilt=3-tilt
			else:
				dock=which
				tilt=1
			trace()
			message("F   TURN LENS   /   Q   RETURN TO CRANKS")
	drone=points[which]
	speed=Vector2.ZERO
	carried_from=drone
	if not solved and connection<=0:click()

# A stroke always moves two measures, unless a source empties or a tank fills.
func transfer(state,hose,reverse):
	var a=(hose+int(reverse))%3
	var b=(hose+int(not reverse))%3
	var amount=mini(2,mini(state[a],CAP[b]-state[b]))
	var out=state.duplicate()
	out[a]-=amount
	out[b]+=amount
	return out

# Ojos searches from the actual liquid levels so bad strokes are recoverable.
func flow_path():
	var key=str([phase,liquid])
	if paths.has(key):return paths[key]
	var queue=[[liquid,[]]]
	var visited={str(liquid):true}
	while not queue.is_empty():
		var entry=queue.pop_front()
		var state=entry[0]
		if (phase==0 and state[1]==3) or (phase==1 and state==NESTS):
			paths[key]=entry[1]
			return entry[1]
		for i in 6:
			var next=transfer(state,i>>1,i%2==1)
			if visited.has(str(next)):continue
			visited[str(next)]=true
			queue.append([next,entry[1]+[i]])
	return []

func pump(reverse:bool):
	if dock<0:
		message("PARK THE DRONE ON A HOSE FIRST")
		return
	var next=transfer(liquid,dock,reverse)
	if liquid==next:
		message("NO FLOW   /   REVERSE OR CHANGE THE HOSE")
		return
	liquid=next
	click()
	if phase==0 and liquid[1]==3:
		latch()
	elif phase==1 and liquid==NESTS:
		if inspected.has(false):message("Q   CHECK THE UNSEEN NESTS ABOVE THE HOSES")
		else:latch()

func scan_nests():
	if kind!=1 or phase!=1:return
	for i in 3:
		if not inspected[i] and near(drone,VALVES[i],profile.capture+62):
			inspected[i]=true
			message(["WEST   /   TWO PAIRS OF WINGS","MIDDLE   /   ONE PAIR OF WINGS","EAST   /   THREE PAIRS OF WINGS"][i],1.25)
			if not inspected.has(false) and liquid==NESTS:latch()

func play_key(i):
	if tone<0 and not listen():
		message("NO IMPRINT   /   SAMPLE A BELL WITH THE DRONE")
		return
	if (i<3)!=(chord<2):
		message("THE OTHER BANK HOLDS THE KEYS")
		return
	var mask=KEYS[i%3]^(BELLS[tone] if tone>=0 else 0)
	if chord>=2:mask=15^mask
	landed=mask
	last_hit=2.0
	click()
	if mask==CHORD[chord] and (listen() or tone==chord):
		chord+=1
		tone=-1
		if chord==2 or chord==4:latch()
		elif listen():
			world.story.say("CADET","The bells stopped. That last window's still flashing. What if I answer it alone?")
			message("NO BELL   /   STRIKE THE INVERTED KEY")
		else:message("ANSWER HELD   /   SAMPLE THE NEXT FAMILY")
	else:message("COMPARE YOUR PRINT WITH THE LIT WINDOW")

func ground_action(i):
	if guiding():
		if i==3:migration.darken(self)
		else:message("Q   LAUNCH FROM THE CENTRAL TREADLE   /   F   MARK A ROOST")
		return
	match kind:
		1:
			if (i>>1)==phase:pump(i%2==1)
			else:message("PRESSURE HAS MOVED TO THE OTHER BANK")
		2:play_key(i)
		3,4:
			if i%2==0:
				hinges[i>>1]=1-hinges[i>>1]
				click()
				trace()
			elif light_exit==phase*2 and (i>>1)==phase:
				latch()
			else:message("ALIGN THE BEAM WITH THE LIT RECEIVER")

func cell(i):
	return Vector2(392+(i%4)*395,-528+floori(i/4.0)*181)

func layout():
	var grid=GRIDS[kind-3].duplicate()
	for i in 2:
		var index=GEARS[kind-3][i]
		if index>=0 and hinges[i]==1:grid[index]=3-grid[index]
	if dock>=0:grid[LENSES[kind-3][dock]]=tilt
	return grid

func trace():
	var grid=layout()
	var row=1 if kind==3 else hinges[0]*2
	var col=0
	var dir=0
	var seen={}
	light_exit=-1
	beam=[Vector2(90,cell(row*4).y)]
	while col>=0 and col<4 and row>=0 and row<3:
		var index=row*4+col
		var key=index*4+dir
		if seen.has(key):return
		seen[key]=true
		beam.append(cell(index))
		if grid[index]==1:dir=[3,2,1,0][dir]
		elif grid[index]==2:dir=[1,0,3,2][dir]
		col+=[1,0,-1,0][dir]
		row+=[0,1,0,-1][dir]
	if col==4:light_exit=row
	beam.append(beam.back()+[Vector2(300,0),Vector2(0,134),Vector2(-300,0),Vector2(0,-100)][dir])

func rot(i):
	return Vector2.from_angle(rotor_time*(1.4+.3*i)+i)*75

func fly(dir,dt):
	var before=drone
	speed=speed.move_toward(dir.limit_length()*335*profile.speed,dt*profile.accel)
	var target=(drone+speed*dt).clamp(Vector2(32,-588),Vector2(1980,-48))
	var wall=VEIL if kind==4 else -320
	if kind in [0,4] and (drone.y<wall)!=(target.y<wall):
		var gap=54+profile.gate*.65
		if aperture()<0 or abs(target.x-(IRIS if kind==4 else HATCH)[phase])>gap:
			target.y=drone.y
			speed.y=0
			if timer<=0:message("STAND ON THE BRASS TREADLE TO OPEN A FLUE",1.1)
	drone=target
	if dock>=0 and drone.distance_to(carried_from)>profile.capture+20:
		dock=-1
		if kind>=3:trace()
	for i in (0 if guiding() else blades.size()):
		var arm=rot(i)
		if immunity<=0 and Geometry2D.get_closest_point_to_segment(drone,blades[i]-arm,blades[i]+arm).distance_to(drone)<profile.strike_radius:
			immunity=profile.recovery
			if shield>0:
				shield-=1
				message("PATCH   /   IMPACT ABSORBED")
			else:
				drone=carried_from
				speed=Vector2.ZERO
				message("TURBINE   /   SPACE STOPS THE BLADES")
	if guiding():migration.advance(self,before)
	if before.distance_to(drone)>1:
		trail.append(drone)
		if trail.size()>14:trail.pop_front()


func tick(dt,p,use):
	var at=p.position-position
	if at.x< -530 or at.x>width+380 or abs(at.y)>1200:
		if parked:disengage()
		return
	age+=dt
	timer-=dt
	hint_time-=dt
	connection-=dt
	last_hit-=dt
	immunity-=dt
	cool-=dt
	brake-=dt
	if brake<=0:rotor_time+=dt*profile.rotor_speed
	for i in 3:fluid[i]=move_toward(fluid[i],float(liquid[i]),dt*4)
	for i in 2:
		if phase>i:
			charge[i]=minf(charge[i]+dt*1.6,1)
			if charge[i]>=.97:decks[i].collision_layer=1
	if solved:
		opening=minf(opening+dt,1)
		if opening>.8:barrier.collision_layer=0
	else:
		if p.is_dead or p.has_flashed_red:
			if parked:disengage()
		elif migration.playback:
			migration.update(self,dt)
		elif flying:
			var up=Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W)
			var down=Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)
			var dir=Vector2(Input.get_axis("left","right"),float(down)-float(up))
			if Input.is_action_just_pressed("jump") and not Input.is_physical_key_pressed(KEY_W) and not Input.is_physical_key_pressed(KEY_UP) and cool<=0:
				brake=profile.brake
				cool=profile.cooldown
			if not guiding() or migration.group<4:fly(dir,dt)
			scan_nests()
			if use and not solved:remote_action()
		elif at.x>=-170 and at.x<2050:
			var i=hand(at)
			if p.is_on_floor() and abs(at.y)<10 and at.x>955 and at.x<1290 and phase>0:
				p.get_node("PlayerSpawnPoint").global_position=position+Vector2(1100,-3)
			if i>=0 and p.is_on_floor() and use:ground_action(i)
		if not solved and (flying or (at.x>=-170 and at.x<2050)):
			world.prompt=prompts(at)
	queue_redraw()
	remote_art.queue_redraw()

func prompts(at):
	if timer>0:return last_note
	if migration.playback:return "THE BROOD IS FOLLOWING YOUR FLIGHT"
	if hint_time>0:return hint()
	if guiding():
		if migration.group==4:return "Q   PARK AT THE ARCH" if flying else "F   BLACKOUT AT THE RIGHT LEVER"
		if flying:return "F   MARK THE EXIT" if migration.group==3 else "F   MARK ROOST   /   AVOID THE HEAT"
		return "Q   FLY FROM THE CENTRAL TREADLE"
	if listen():return "Q   PARK   /   THE LAST CALL HAS NO BELL" if flying else "F   ANSWER WITH THE INVERTED GLASS ALONE"
	if kind==4 and cargo<0:
		if flying:return "F   TAKE SEED   /   Q   PARK OVER THE FLUE"
		match hand(at):
			0:return "F   SHIFT SOURCE   /   Q   FLY FROM THE LIT TREADLE"
			2:return "F   TURN MIRROR   /   Q   RECHARGE FROM THE CENTRAL TREADLE"
			_:return "STAND ON THE LIT TREADLE   /   Q   FLY TO A SEED"
	if flying:
		var points=sockets()
		for i in points.size():
			if near(drone,points[i],profile.capture+19):
				return ["F   /   TAKE SEED" if i==0 else "F   /   THAW CABIN","F   /   CONNECT HOSE","F   /   SAMPLE IMPRINT","F   /   SET OR TURN LENS","F   /   SET OR TURN LENS"][kind]
		return "WASD   F  DOCK   Q  PARK   SPACE  BRAKE %s"%("READY" if cool<=0 else str(ceili(cool)))
	var h=hand(at)
	if kind==0:return "Q  FLY FROM THE TREADLE   /   CARRY COLD SEEDS TO THE CABINS"
	if h>=0:
		match kind:
			1:
				if (h>>1)!=phase:return "CROSS TO THE LIVE PUMPS"
				return ("F  PUMP FORWARD" if h%2==0 else "F  PUMP BACK") + "    Q  MOVE HOSE"
			2:return "F   STRIKE GLASS   /   "+("OVERLAP CANCELS" if chord<2 else "INVERT THE RESULT")+"   /   Q   FLY"
			_:return ("F  SHIFT SOURCE" if kind==4 and h==0 else "F  TURN MIRROR") + "   /   Q  FLY" if h%2==0 else "F   LOCK BEAM   /   Q   FLY"
	return ["","Q   ROUTE THE HOSE   /   F   PUMP","Q   SAMPLE THE BELLS   /   F   STRIKE A KEY","Q   PLACE THE MISSING MIRROR","Q   PLACE THE MISSING MIRROR"][kind]

func guide(rank):
	guide_rank=rank
	hint_time=7
	timer=0

func hint():
	if guiding():return ["PAIR ABOVE   /   WEST","THROUGH THE CENTRAL GAP THEN UNDER THE HEAT","PASS HIGH OVER THE SECOND VENT","PARK AT THE OPEN ARCH","CUT THE LAMP AT THE RIGHT LEVER"][migration.group]
	if kind==1 and phase==1 and inspected.has(false):return "FLY CLOSE TO THE NESTS ABOVE THE THREE TANKS"
	if guide_rank==1:return ["YOUR WEIGHT OPENS THE CEILING","THE PLUNGER MOVES TWO UNLESS A TANK RUNS DRY","TWO LIT PANES CANCEL EACH OTHER","FOLLOW THE RAY BACK FROM THE GOLD EYE","THE SOURCE CAN MOVE BETWEEN TWO HEIGHTS"][kind]
	match kind:
		0:return "STAND AT THE %s FLUE   /   TAKE THE BLUE SEED THROUGH IT"%("CENTRAL" if phase else "WEST")
		1:
			var route=flow_path()
			var notes=[]
			for step in route:
				notes.append(["AB PUSH","AB PULL","BC PUSH","BC PULL","CA PUSH","CA PULL"][step])
				if guide_rank<3:break
			return "   /   ".join(notes)
		2:return ["LEFT BELL   /   MIDDLE KEY","MIDDLE BELL   /   RIGHT KEY","RIGHT BELL   /   MIDDLE KEY","NO BELL   /   LEFT KEY"][chord]
		3:return "TURN THE WEST MIRROR   /   DOCK HIGH LEFT" if phase==0 else "TURN THE CENTRAL MIRROR   /   USE THE LOW SOCKET"
		_:return "LOW SOURCE   /   HIGH SOCKET" if phase==0 else "HIGH SOURCE   /   TURN THE CENTRAL MIRROR AND USE THE EAST SOCKET"

func _draw():
	if not get_viewport().get_camera_2d():return
	if abs(get_viewport().get_camera_2d().get_screen_center_position().x-position.x-1100)>3200:return
	illustration.paint(self)

func draw_remote():
	if parked:illustration.remote(self,remote_art)
