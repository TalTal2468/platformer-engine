extends SceneTree
## Exercises all shared perks and optional relay missions in the original levels.
var failed=0
var field
var up
var bank

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	print("PASS " if ok else "FAIL ",msg)
	if not ok:failed+=1

func frames(n:int):
	for i in n:await process_frame

func tap(k:int):
	var event=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.pressed=true
	Input.parse_input_event(event)
	await frames(2)
	event.pressed=false
	Input.parse_input_event(event)
	await frames(2)

func follow(f,route:Array):
	for point in route:
		var target:Vector2=Vector2(point[0],point[1])
		for j in 520:
			if f.win>0 or f.pos.distance_to(target)<3:break
			f.fly((target-f.pos).normalized(),1.0/60.0)
		if f.win>0:break
		if f.pos.distance_to(target)>5:
			print("STUCK ",target," at ",f.pos," stage ",f.stage)
			break
	return f.win>0

func run():
	field=root.get_node("Field")
	up=root.get_node("Upgrades")
	bank=root.get_node("GameState")
	var base=field.flight_profile()
	for id in field.DRONES:
		var last=base
		var prior_cost=INF
		for mark in range(1,4):
			up.levels[id]=mark
			field.equip(id)
			var current=field.flight_profile()
			check(current.accel>last.accel and current.hull<last.hull and current.capture>last.capture and field.cost(id)<prior_cost,"%s MK%d handling & power"%[id,mark])
			match id:
				"iris":check(current.rotor_speed<last.rotor_speed,"slower rotors")
				"mason":check(current.gate>last.gate,"wider gate")
				"lumen":check(current.brake>last.brake and current.cooldown<last.cooldown,"brake upgrade")
				"patch":check(current.shield>last.shield,"extra shield")
				"magpie":check(current.capture_bonus>last.capture_bonus,"longer collection reach")
				"finch":check(current.salvage>last.salvage,"extra salvage")
			last=current
			prior_cost=field.cost(id)
	field.equip("iris")
	field.equip("mason",1)
	check(field.flight_profile().rotor_speed==.46 and field.flight_profile().gate==48.0,"support perks stack")
	field.equip("mason")
	check(field.push()==1.6,"Mason improves carrying/pushing across worlds")
	field.reset()
	for id in ["planet_1","tritus"]:
		change_scene_to_file("res://"+id+".tscn")
		await scene_changed
		await frames(5)
		var w=current_scene
		w.get_node("Gameplay/IntroCutscene").finish(true)
		await frames(12)
		var player=w.get_node("Player")
		var terminal=w.get_node("Gameplay/DroneRelay")
		var f=terminal.flight
		player.global_position=terminal.global_position+Vector2(0,-8)
		player.velocity=Vector2.ZERO
		await frames(8)
		await tap(KEY_Q)
		check(paused and f.visible and f.rank("mason")==0,id+" Scout launch via Q")
		if not f.visible:quit(1);return
		var routes=[
			[[178,106],[205,402],[436,406],[484,406],[484,111],[681,110],[735,110],[735,400],[931,388]],
			[[110,405],[355,405],[413,405],[413,103],[610,103],[692,103],[692,395],[915,394],[962,394],[962,98],[905,98]]
		]
		var coins=bank.coins
		check(follow(f,routes[terminal.planet]),id+" Scout solves relay")
		check(bank.coins>=coins+5 and bank.was_taken(terminal),id+" reward once")
		f.close()
		check(not paused,id+" returns to exploration")
		f.done.clear()
		field.equip("ojos")
		field.equip("patch",1)
		check(f.launch(terminal.planet),id+" upgraded flight")
		f.fly(Vector2.ZERO,1.0/60)
		check(f.route.size()>1 and f.shield==3 and f.perks.hull==10.0,id+" live route & shield")
		# Force a hit in the same flight collision code, then verify no checkpoint penalty.
		var center:Vector2=f.rotors[0]
		f.pos=center
		f.flash=0
		f.fly(Vector2.ZERO,1.0/60)
		check(f.pos.distance_to(center)<2 and f.shield==2,id+" shield absorbs rotor collision")
		# Recall and re-enter with Lumen; confirm the actual brake duration & cooldown.
		f.close()
		field.equip("lumen")
		f.launch(terminal.planet)
		check(f.activate_brake() and f.brake>4.0 and f.cooldown<5.0,id+" upgraded brake")
		f.close()
		coins=bank.coins
		terminal.service_complete(terminal.planet,99)
		check(bank.coins==coins,id+" no repeat payout")
		field.equip("patch")
		field.power=100
		field.patch_left=0
		field.safe_left=0
		player.last_safe_position=terminal.global_position+Vector2(0,-8)
		check(field.patch_rescue(player) and field.patch_left>0 and field.power==85,id+" shared field rescue")
		check(not field.patch_rescue(player),id+" rescue cooldown")
		field.reset()
	quit(1 if failed else 0)
