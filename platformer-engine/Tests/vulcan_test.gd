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
	check(authored.get_node("Map/Checkpoints").get_child_count()==27,"27 saved checkpoints before _ready")
	check(authored.get_node("Map/Records").get_child_count()==6,"6 saved lore terminals")
	for i in 6:
		var room=authored.get_node("Room%d"%i)
		check(room.get_script()!=null and room.get_script().resource_path.begins_with("res://Vulcan/rooms/"),"saved room %d script"%i)
	check(shelves==117 and pools==71,"all saved terrain and lava before _ready")
	var coin_count=0
	for child in authored.get_children():
		if child.scene_file_path=="res://coin.tscn":coin_count+=1
	check(coin_count==190,"all 190 coins authored")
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
	for id in [1,3]:
		w.travel(w.extras[id][0].position+Vector2(110,0))
		await frames(14)
		await interact()
		check(w.extras[id][1],"record "+str(id))
	check(w.GALLERIES.size()==1,"one old roost, not three")
	var hat=w.GALLERIES.keys()[0]
	var at=w.extras[hat][0].position+Vector2(110,0)
	w.travel(at)
	await frames(14)
	await interact()
	check(w.extras[hat][1],"record "+str(hat))
	await frames(250)
	await interact()
	await frames(10)
	check(w.chamber==hat and p.is_on_floor(),"gallery "+str(hat))
	for n in w.nests:
		if n[1]!=hat:continue
		w.travel(n[0])
		await frames(14)
		await interact()
	check(w.freed.has(hat),"moth release "+str(hat))
	await frames(190)
	await interact()
	check(w.chamber==-1 and p.position.distance_to(at)<10,"return "+str(hat))
	var spawn=w.markers[1]
	w.travel(spawn)
	await frames(15)
	p.position=w.pools[4].position+Vector2(50,25)
	await frames(130)
	check(p.position.distance_to(spawn)<10 and not p.is_dead,"lava respawn")
	check(w.x>=60000 and w.x<=75000 and w.zones.size()==7,"route scale")
	check(w.ledges.size()>=60 and w.sights.size()==14,"upper decks and two slates a district")
	check(w.lifts.size()==8 and w.glass.size()==2,"eight steam lifts and two glass walls")
	for i in w.locks.size():
		check(w.story.terminals[i].position.distance_to(w.locks[i].position)<500,"a record beside "+w.locks[i].title())
	var slabs=w.shelves.map(func(s):return s[0])
	slabs.sort_custom(func(a,b):return a.position.x<b.position.x)
	var reachable=true
	for i in range(1,slabs.size()):
		var a=slabs[i-1]
		var b=slabs[i]
		var skip=false
		for m in w.locks:
			if a.position.x>=m.position.x-1 and b.position.x<m.position.x+2241: skip=true
		for l in w.lifts:
			if absf(a.end.x-l[0].x)<1 and absf(b.position.x-(l[0].x+210))<1 and absf(b.position.y-(l[0].y-450))<1: skip=true
		if skip: continue
		if b.position.x-a.end.x<=200 and a.position.y-b.position.y<=150: continue      # one clean jump
		# otherwise the cadet has to get across on the decks and plates that span the gap
		var pads=[a]
		for d in w.ledges:
			if d.position.x>=a.end.x-1 and d.end.x<=b.end.x+1: pads.append(d)
		pads.append(b)
		var seen=[a]
		var todo=[a]
		var across=false
		while not todo.is_empty() and not across:
			var pad=pads[pads.find(todo.pop_back())]
			for nxt in pads:
				if seen.has(nxt): continue
				if nxt.position.x-pad.end.x<=200 and pad.position.y-nxt.position.y<=150:
					if nxt==b: across=true
					else:
						seen.append(nxt)
						todo.append(nxt)
		if not across: reachable=false
	check(reachable,"every gap, plate and rise is one the cadet can jump")
	check(w.locks.size()==6,"six hand-built rooms")
	for m in w.locks:
		check(not m.solved and m.title()!="","closed "+m.title())
	var room_eye=load("res://Field/puzzle_eye.gd").new()
	room_eye.survey(w)
	for m in w.locks:
		var room_reader=room_eye.READERS.get(m.get_script().get_global_name(),"")
		check(room_reader!="","ojos knows "+m.title())
		var room_read=room_eye.read([m,room_reader])
		check(room_read.get("title","")==m.title() and room_read.get("goal","")!="" and room_read.get("steps",[]).size()>0 and room_read.get("of",0)>0,"ojos reads "+m.title())
	# THE EMBER LAMPS: an ember from the brazier, then the lamps in the carved order
	var lamps=w.locks[0]
	w.travel(lamps.position+Vector2(560,-25))
	await frames(10)
	await interact()
	check(lamps.carrying,"ember taken from the brazier")
	w.travel(lamps.position+Vector2(710,-25))
	await frames(10)
	await interact()
	check(lamps.next==0 and not lamps.carrying,"a lamp out of turn puts them all out")
	for spot in [Vector2(560,-25),Vector2(150,-25),Vector2(560,-25),Vector2(710,-25),Vector2(560,-25),Vector2(430,-25)]:
		w.travel(lamps.position+spot)
		await frames(10)
		await interact()
	check(lamps.solved and lamps.next==3,"the ember lamps burn in the carved order")
	# THE CINDER CISTERNS: a stroke moves two cups along the pipe, never past a cap
	var cisterns=w.locks[1]
	for spot in [Vector2(305,-25),Vector2(305,-25)]:
		w.travel(cisterns.position+spot)
		await frames(10)
		await interact()
	check(roundi(cisterns.liquid[0])==2 and roundi(cisterns.liquid[1])==4,"two strokes lift the west tank to four")
	for spot in [Vector2(555,-25),Vector2(555,-25)]:
		w.travel(cisterns.position+spot)
		await frames(10)
		await interact()
	check(cisterns.solved and roundi(cisterns.liquid[0])==2 and roundi(cisterns.liquid[1])==1 and roundi(cisterns.liquid[2])==3,"the cisterns hold two, one, three")
	# THE BELL FOUNDRY: ringed marks add, two that meet cancel
	var bells=w.locks[2]
	w.travel(bells.position+Vector2(170,-25))
	await frames(10)
	await interact()
	check(bells.sum()==1,"one bell leaves its own mark")
	w.travel(bells.position+Vector2(670,-25))
	await frames(10)
	await interact()
	check(bells.solved and bells.sum()==9,"the west and the east bell leave the wall's mark")
	# THE KILN MIRRORS: the lamp's ray turns a quarter at each mirror
	var kilns=w.locks[3]
	w.travel(kilns.position+Vector2(340,-25))
	await frames(10)
	await interact()
	check(kilns.tilt==[0,1,0],"the lower mirror turns")
	for spot in [Vector2(440,-25),Vector2(800,-25)]:
		w.travel(kilns.position+spot)
		await frames(10)
		await interact()
	check(kilns.solved and kilns.tilt==[0,0,1],"the ray lands in the gold bowl")
	# THE VENT VALVES: a valve turns its own vent and the one beside it
	var vents=w.locks[4]
	w.travel(vents.position+Vector2(290,-25))
	await frames(10)
	await interact()
	check(vents.hot==[true,false,false],"the west valve opens the west vent")
	w.travel(vents.position+Vector2(550,-25))
	await frames(10)
	await interact()
	check(vents.solved and vents.hot==[true,true,true],"all three vents are hot")
	# THE FLUE RUN: the drone's room - Q launches it, F takes an ember and fills a kiln mouth
	var flue=w.locks[5]
	w.travel(flue.position+Vector2(110,-25))
	await frames(30)
	check(w.prompt.begins_with("Q"),"the dock offers the launch")
	var key=InputEventKey.new()
	key.physical_keycode=KEY_Q
	key.keycode=KEY_Q
	key.pressed=true
	Input.parse_input_event(key)
	await frames(3)
	key=key.duplicate()
	key.pressed=false
	Input.parse_input_event(key)
	await frames(4)
	check(flue.flying and not p.can_move,"Q launches the remote and anchors the cadet")
	for i in 3:
		flue.drone=flue.HOPPER
		await frames(4)
		await interact()
		check(flue.cargo,"ember lifted out of the hopper")
		flue.drone=flue.MOUTHS[i]
		await frames(4)
		await interact()
	check(flue.solved and flue.filled==[true,true,true],"the flue run feeds the three mouths")
	check(w.locks.all(func(m):return m.solved),"all six rooms are open")
	quit(1 if failed else 0)
