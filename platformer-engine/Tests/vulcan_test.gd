extends SceneTree
## Run with --headless --fixed-fps 60 --script res://Tests/vulcan_test.gd
var failed := false
func _initialize():
	run.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed=true

func frames(n):
	for i in n: await physics_frame

func interact():
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	await frames(3)

func run():
	# A level must contain editable geometry before any gameplay script runs.
	var authored=load("res://vulcan.tscn").instantiate()
	var shelves=authored.get_node("Map/Terrain").get_child_count()
	var pools=authored.get_node("Map/Lava").get_child_count()
	check(authored.get_node("Map/Checkpoints").get_child_count()==44,"44 saved checkpoints before _ready")
	check(authored.get_node("Map/Records").get_child_count()==5,"5 saved lore terminals")
	for i in 5:
		var chamber=authored.get_node("Engine%d"%i)
		shelves+=chamber.get_node("Terrain").get_child_count()
		pools+=chamber.get_node("Lava").get_child_count()
		check(chamber.get_node("ExitGate/CollisionShape2D").shape!=null and chamber.get_node("MachineryPreview").texture!=null,"saved chamber %d collision and art"%i)
	check(shelves==137 and pools==114,"all saved terrain and lava before _ready")
	var coin_count=0
	for child in authored.get_children():
		if child.scene_file_path=="res://coin.tscn":coin_count+=1
	check(coin_count==215,"all 215 coins authored")
	authored.free()
	var progress=root.get_node("GameState")
	check(not progress.planet_unlocked("vulcan"),"locked before Tritus")
	progress.finish_planet("tritus")
	check(progress.planet_unlocked("vulcan"),"Tritus unlocks Vulcan")
	change_scene_to_file("res://vulcan.tscn")
	await scene_changed
	var w=current_scene
	var p=w.p
	await frames(20)
	check(p.is_on_floor(),"safe spawn")
	for id in [1,3,4]:
		var at=w.extras[id][0].position+Vector2(110,0)
		w.travel(at)
		await frames(14)
		await interact()
		check(w.extras[id][1],"record "+str(id))
		await frames(250)
		await interact()
		await frames(10)
		check(w.chamber==id and p.is_on_floor(),"gallery "+str(id))
		for n in w.nests:
			if n[1]!=id:continue
			w.travel(n[0])
			await frames(14)
			await interact()
		check(w.freed.has(id),"moth release "+str(id))
		await frames(190)
		await interact()
		check(w.chamber==-1 and p.position.distance_to(at)<10,"return "+str(id))
	var spawn=w.markers[1]
	w.travel(spawn)
	await frames(15)
	p.position=w.pools[4].position+Vector2(50,25)
	await frames(130)
	check(p.position.distance_to(spawn)<10 and not p.is_dead,"lava respawn")
	check(w.x>=70000 and w.zones.size()==7,"route scale")
	check(w.ledges.size()>60 and w.sights.size()==12,"alternate routes and overlooks")
	check(w.locks.size()==5,"five live works")
	for m in w.locks:
		check(m.barrier.collision_layer!=0 and not m.solved,"closed "+m.TITLES[m.kind])
		check(m.decks.all(func(d):return d.collision_layer==0),"no phantom spans")
	var spring=w.locks[0]
	w.travel(spring.position+Vector2(340,0))
	await frames(20)
	spring.change_focus()
	check(spring.flying and not p.can_move,"cadet anchors drone")
	for i in 60:spring.fly(Vector2.UP,1.0/60)
	check(spring.drone.y>=-320,"sealed roof")
	spring.disengage()
	check(p.can_move and not spring.parked and p.camera.is_current(),"release and recall")
	w.travel(spring.position+Vector2(240,0))
	await frames(16)
	spring.change_focus()
	for i in 60:spring.fly(Vector2.UP,1.0/60)
	check(spring.drone.y< -320,"weight opens flue")
	spring.release()
	check(spring.parked and p.can_move,"drone holds position")
	spring.disengage()
	check(spring.sockets()==[spring.MOTES[1],spring.MOLDS[0]],"seeds are crossed")
	spring.drone=spring.MOTES[0]
	spring.remote_action()
	check(spring.cargo<0,"the near seed is not this cabin's")
	spring.drone=spring.MOTES[1]
	spring.remote_action()
	check(spring.cargo==0,"the far seed is")
	spring.disengage()
	var tide=w.locks[1]
	tide.ground_action(0)
	check(tide.liquid==[6,0,0],"disconnected piston has no effect")
	var states=[[6,0,0]]
	var cursor=0
	while cursor<states.size():
		var state=states[cursor]
		for i in 6:
			var next=tide.transfer(state,i>>1,i%2==1)
			if next not in states:states.append(next)
			if next[0]+next[1]+next[2]!=6:check(false,"lost water")
		cursor+=1
	check(states.size()==19,"all flow states conserve six units")
	for phase in 2:
		tide.phase=phase
		for state in states:
			tide.liquid=state
			var path=tide.flow_path()
			var result=state
			for i in path:result=tide.transfer(result,i>>1,i%2==1)
			check(result[1]==3 if phase==0 else result==[2,1,3],"recover %s in phase %d"%[state,phase])
	tide.phase=0
	tide.liquid=[6,0,0]
	var choir=w.locks[2]
	choir.ground_action(0)
	check(choir.chord==0,"empty key rejected")
	choir.tone=2
	choir.ground_action(1)
	check(choir.chord==0 and choir.tone==2,"mistakes retain imprint")
	choir.tone=0
	choir.ground_action(1)
	choir.ground_action(2)
	check(choir.chord==1 and choir.tone==-1,"one imprint per strike")
	for index in [3,4]:
		var optics=w.locks[index]
		var solutions=[0,0]
		for a in 2:
			for b in 2:
				optics.hinges=[a,b]
				for socket in range(-1,3):
					optics.dock=socket
					for turn in [1,2]:
						optics.tilt=turn
						optics.trace()
						if optics.light_exit in [0,2]:
							solutions[optics.light_exit>>1]+=1
							if socket<0:check(false,"cannot bypass drone")
		check(solutions==[1,1],"unique optical paths "+str(index))
		optics.disengage()
		optics.ground_action(1)
		check(optics.phase==0,"empty lock rejected")
	var sun=w.locks[4]
	sun.drone=sun.cell(2)
	sun.remote_action()
	check(sun.dock==-1,"a bare drone cannot reflect the eclipse")
	var eye=load("res://Field/puzzle_eye.gd").new()
	eye.survey(w)
	for m in w.locks:
		var before=[m.hinges.duplicate(),m.dock,m.tilt,m.light_exit,m.beam.duplicate()]
		var read=eye.read([m,"works"])
		check(read.get("title","")==m.TITLES[m.kind] and read.get("goal","")!="" and read.get("pieces",[]).size()>0,"ojos reads "+m.TITLES[m.kind])
		check(read.get("steps",[]).size()>0 and read.get("of",0)>0,"ojos gives the next step "+m.TITLES[m.kind])
		check(m.hinges==before[0] and m.dock==before[1] and m.tilt==before[2] and m.light_exit==before[3],"the reader moves nothing "+m.TITLES[m.kind])
	tide.phase=1
	tide.inspected=[false,false,false]
	var nest_read=eye.read([tide,"works"])
	check(nest_read.get("steps",[]).size()==3 and nest_read.steps[0][0]==tide.position+tide.VALVES[0]+Vector2(0,-61),"the foundry asks for the nest count first")
	tide.phase=0
	choir.chord=3
	choir.tone=-1
	var last=eye.read([choir,"works"])
	check(last.get("steps",[]).size()==1 and last.steps[0][0]==choir.position+choir.INSTRUMENTS[3],"ojos answers the last call")
	choir.chord=0
	w.locks[4].phase=1
	var flight=eye.read([w.locks[4],"works"])
	check(flight.get("title","")=="THE LAST FLIGHT" and flight.get("steps",[]).size()>0,"ojos reads the last flight")
	w.locks[4].phase=0
	var field=root.get_node("Field")
	var up=root.get_node("Upgrades")
	for id in field.DRONES:
		up.levels[id]=3
		field.equip(id)
		spring.refresh()
		check(spring.profile.speed>1 and spring.profile.capture>34,"flight upgrade "+id)
	field.equip("patch",1)
	field.equip("mason")
	spring.refresh()
	check(spring.shield==3 and spring.profile.gate==48,"shield plus wide aperture")
	spring.drone=spring.blades[0]
	spring.fly(Vector2.ZERO,1.0/60)
	check(spring.shield==2,"impact absorbed")
	quit(1 if failed else 0)
