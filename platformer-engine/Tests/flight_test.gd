extends SceneTree
## Run with --fixed-fps 60. Travel is used only to skip the trail between
## machines. Every step inside them uses player input, including both spans.
var w
var p
var m
var direction=""
func _initialize():run.call_deferred()
func wait(n):
	for i in n:await physics_frame
func check(ok,s):
	print("PASS " if ok else "FAIL ",s," ",Engine.get_physics_frames())
	if not ok:
		print(p.position-m.position," drone ",m.drone," dock ",m.dock," phase ",m.phase," ",w.prompt)
		quit(1)
func steer(dir):
	if direction==dir:return
	if direction!="":Input.action_release(direction)
	direction=dir
	if dir!="":Input.action_press(dir)
func walk(x,jump=false):
	if jump:Input.action_press("jump")
	for i in 190:
		var dx=x-(p.position.x-m.position.x)
		var drift=p.velocity.x*abs(p.velocity.x)/4000
		if abs(dx)<17 and abs(p.velocity.x)<30 and p.is_on_floor():break
		steer("" if abs(dx-drift)<11 else ("right" if dx>drift else "left"))
		await physics_frame
		if i==4:Input.action_release("jump")
	steer("")
	await wait(5)
	check(abs(p.position.x-m.position.x-x)<22 and p.is_on_floor(),"walk "+str(x))
func swap():
	var old=m.flying
	var e=InputEventKey.new()
	e.keycode=KEY_Q
	e.physical_keycode=KEY_Q
	e.pressed=true
	Input.parse_input_event(e)
	await wait(3)
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await wait(10)
	check(old!=m.flying and not paused,"swap in live chamber")
func use():
	Input.action_press("interact")
	await wait(2)
	Input.action_release("interact")
	await wait(13)
func fly(target):
	for i in 480:
		var delta=target-m.drone
		var d=delta-m.speed*m.speed.length()/(2*m.profile.accel)
		if delta.length()<22 and m.speed.length()<65:break
		steer("" if abs(d.x)<11 else ("left" if d.x<0 else "right"))
		for side in [-1,1]:
			var action="ui_up" if side==-1 else "ui_down"
			if d.y*side>10:Input.action_press(action)
			else:Input.action_release(action)
		await physics_frame
	steer("")
	Input.action_release("ui_up")
	Input.action_release("ui_down")
	await wait(4)
	check(target.distance_to(m.drone)<33,"fly "+str(target))
func cross_span(index):
	await wait(28)
	await walk(377+index*900)
	await walk(670+index*900,true)
	await walk(983+index*900,true)
func sample(q):
	await swap()
	await fly(Vector2(m.drone.x,-559))
	await fly(Vector2(q.x,-559))
	await fly(q)
	await use()
	await swap()
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1152,648)
	change_scene_to_file("res://vulcan.tscn")
	await scene_changed
	w=current_scene
	p=w.p
	p.can_dash=false                     # the scripted walk taps the arrows; a double tap would dash into the lava
	await wait(30)
	for room in w.locks:
		m=room
		print("ENTER ",m.kind," ",Engine.get_physics_frames())
		w.travel(m.position+Vector2(99,0))
		await wait(28)
		match m.kind:
			0:
				for i in 2:
					var x=m.HATCH[i]
					var seed=m.MOTES[1-i]                         # the seeds are crossed: the far seed thaws this cabin
					await walk(x)
					await swap()
					await fly(Vector2(x,-157))
					await fly(Vector2(x,-570))                     # over the turbine
					await fly(Vector2(seed.x,-570))
					await fly(seed)
					await use()
					await fly(Vector2(seed.x,-570))
					await fly(Vector2(x,-570))
					await fly(Vector2(x,-157))
					await fly(m.MOLDS[i])
					await use()
					if not i:
						await swap()
						await cross_span(0)
			1:
				for step in [[0,170,2],[2,340,1],[1,170,1],[0,1210,1]]:
					if step[1]==1210:
						await cross_span(0)
						for id in [1,2]:await sample(m.VALVES[id])
					await sample(m.VALVES[step[0]])
					await walk(step[1])
					for j in step[2]:await use()
				check(m.liquid==[2,1,3],"balanced")
			2:
				for pair in [[0,1],[1,2],[2,4]]:
					await sample(m.TONES[pair[0]])
					await walk(m.INSTRUMENTS[pair[1]].x)
					await use()
					if pair[1]==2:await cross_span(0)
				check(m.listen(),"last caller is the lamp")
				await walk(985)
				await use()
			3,4:
				await walk(170)
				await use()
				await swap()
				await fly(Vector2(170,-528))
				if m.kind==4:
					await fly(m.MOTES[0])
					await use()
				await fly(m.cell(2))
				await use()
				await swap()
				check(m.light_exit==0,"upper light")
				await walk(340)
				await use()
				await cross_span(0)
				await walk(1020)
				if m.kind==4:
					await swap()
					for pt in [Vector2(478,-536),Vector2(1020,-536),Vector2(1020,-143),Vector2(583,-143),Vector2(1020,-143),Vector2(1020,-348),Vector2(1640,-348),Vector2(1640,-157),Vector2(1900,-237)]:
						await fly(pt)
						if pt==m.migration.target():await use()
					check(m.migration.group==4,"route recorded")
					await swap()
					await walk(1210)
					await use()
					await wait(670)
					check(p.can_move and p.camera.is_current(),"flight replay releases player")
				else:
					await use()
					await swap()
					await fly(m.cell(10))
					await use()
					await use()
					await swap()
					check(m.light_exit==2,"lower light")
					await walk(1210)
					await use()
		await wait(55)
		check(m.solved and not m.flying and m.barrier.collision_layer==0,m.TITLES[m.kind])
		await cross_span(1)
		await walk(2130)
		await wait(20)
	w.travel(Vector2(w.x-735,w.y))
	await wait(18)
	await use()
	await wait(202)
	check(root.get_node("Crew").archive.has("v_six"),"crew receives flight report")
	check(w.complete and w.sunrise>3.3,"Crown opens after five machines")
	quit()
