extends SceneTree
## Run with --fixed-fps 60. Travel is used only to skip the trail between rooms.
## Every step inside a room uses the player's own input.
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
		print(p.position-m.position," ",w.prompt)
		quit(1)
func steer(dir):
	if direction==dir:return
	if direction!="":Input.action_release(direction)
	direction=dir
	if dir!="":Input.action_press(dir)
func walk(x):
	for i in 190:
		var dx=x-(p.position.x-m.position.x)
		var drift=p.velocity.x*abs(p.velocity.x)/4000
		if abs(dx)<17 and abs(p.velocity.x)<30 and p.is_on_floor():break
		steer("" if abs(dx-drift)<11 else ("right" if dx>drift else "left"))
		await physics_frame
	steer("")
	await wait(5)
	check(abs(p.position.x-m.position.x-x)<22 and p.is_on_floor(),"walk "+str(x))
func use():
	Input.action_press("interact")
	await wait(2)
	Input.action_release("interact")
	await wait(13)
func step(x):
	await walk(x)
	await use()
func key_q():
	var e=InputEventKey.new()
	e.physical_keycode=KEY_Q
	e.keycode=KEY_Q
	e.pressed=true
	Input.parse_input_event(e)
	await wait(3)
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await wait(4)
func fly_to(target: Vector2):
	for i in 500:
		var d=target-m.drone
		if d.length()<26:break
		steer("right" if d.x>10 else ("left" if d.x<-10 else ""))
		if d.y<-10:Input.action_press("ui_up")
		else:Input.action_release("ui_up")
		if d.y>10:Input.action_press("ui_down")
		else:Input.action_release("ui_down")
		await physics_frame
	steer("")
	Input.action_release("ui_up")
	Input.action_release("ui_down")
	await wait(6)
	check(m.drone.distance_to(target)<40,"drone reaches "+str(target))
func cross_jet(j: int, y: float):
	var x=m.JETS[j]
	await fly_to(Vector2(x-70,y))
	for i in 400:
		if not m.jet_on(j):break
		await physics_frame
	await fly_to(Vector2(x+70,y))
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
			0:                                   # ember, west lamp, ember, east lamp, ember, middle lamp
				for x in [560,150,560,710,560,430]: await step(x)
			1:                                   # two strokes on A, two on B
				for x in [305,305,555,555]: await step(x)
			2:                                   # the west and the east bell
				for x in [170,670]: await step(x)
			3:                                   # lower mirror, upper mirror, the far mirror
				for x in [340,440,800]: await step(x)
			4:                                   # the west valve, then the middle one
				for x in [290,550]: await step(x)
			5:                                   # the drone: launch, carry three embers through the flue
				await walk(110)
				await key_q()
				check(m.flying,"Q launches the remote")
				for i in 3:
					await fly_to(m.HOPPER)
					await use()
					check(m.cargo,"ember aboard")
					await cross_jet(0,m.FLUE_Y)
					await fly_to(Vector2(m.FLUE_X,m.FLUE_Y))
					await cross_jet(1,m.FLUE_Y)
					await fly_to(m.MOUTHS[i])
					await use()
				await key_q()
				check(not m.flying and p.can_move,"Q parks the drone again")
		await wait(40)
		check(m.solved,m.title())
	w.travel(Vector2(w.x-735,w.y))
	await wait(18)
	await use()
	await wait(202)
	check(root.get_node("Crew").archive.has("v_six"),"crew receives flight report")
	check(w.complete and w.sunrise>3.3,"Crown opens after the six rooms")
	quit()
