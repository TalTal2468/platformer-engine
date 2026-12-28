extends RefCounted
const INK=Color("151927")
const SLATE=Color("373449")
const RUST=Color("834935")
const BRASS=Color("cc8a52")
const FOIL=Color("ffe09b")
const MINT=Color("80f6e0")
const HEAT=Color("ff7543")
const WHITE=Color("fff4d9")
const FONT=preload("res://Assets/Fonts/arro_pixel.fnt")
var c
var m
func line(a,b,color,w=3):
	c.draw_line(a.round(),b.round(),color,w)
func block(at,size,color):
	c.draw_rect(Rect2(at.round(),size.round()),color)
func disk(at,r,color):
	c.draw_circle(at.round(),r,color)
func ring(at,r,color,w=3):
	c.draw_arc(at.round(),r,0,TAU,36,color,w)
func label(at,s,color=WHITE,size=20):
	var len_px=FONT.get_string_size(s,0,-1,size).x
	c.draw_string(FONT,(at-Vector2(len_px/2,0)).round()+Vector2(2,2),s,0,-1,size,INK)
	c.draw_string(FONT,(at-Vector2(len_px/2,0)).round(),s,0,-1,size,color)
func bloom(at,r,color):
	m.world.geology.halo(c,at,Vector2(r,r),color)
func pipe(a,b,lit=false):
	line(a,b,INK,18)
	line(a,b,RUST,12)
	line(a,b,BRASS if not lit else MINT,5)
	for i in range(1,ceili(a.distance_to(b)/86)):
		var q=a.move_toward(b,86*i)
		disk(q,11,INK)
		disk(q,8,BRASS)
		disk(q,4,SLATE)
	if lit:
		for i in 5:disk(a.lerp(b,fposmod(m.age*.32+i*.2,1)),4,WHITE)
func gear(at,r,turn,lit=false):
	disk(at,r+7,INK)
	disk(at,r+3,RUST)
	disk(at,r-4,SLATE)
	ring(at,r-7,BRASS,3)
	for i in 12:
		var u=Vector2.from_angle(turn+TAU*i/12)
		line(at+u*(r-2),at+u*(r+8),INK,9)
		line(at+u*(r-1),at+u*(r+6),BRASS,5)
	for j in 4:
		var u=Vector2.from_angle(turn+PI*j/2)
		line(at,at+u*(r-8),BRASS,5)
	disk(at,10,INK)
	disk(at,5,MINT if lit else FOIL)
func socket(q,lit=false):
	disk(q,32,INK)
	ring(q,29,BRASS,4)
	ring(q,22,MINT if lit else FOIL,3)
	for j in 4:
		var u=Vector2.from_angle(PI*j/2+m.age*.55)
		line(q+u*29,q+u*37,MINT if lit else FOIL,6)
	if lit:bloom(q,67,Color("54ffe654"))
func rune(q,bits,scale=1):
	for i in 4:
		var pt=q+Vector2(2*(i%2)-1,2*(i>>1)-1)*7*scale
		block(pt-Vector2.ONE*6*scale,Vector2.ONE*12*scale,MINT if bits&(1<<i) else Color("495065"))
func foundation(at):
	block(at-Vector2(23,72),Vector2(46,72),INK)
	block(at-Vector2(16,60),Vector2(32,60),SLATE)
	for i in 3:block(at+Vector2(-23,-27+i*9),Vector2(46,4),BRASS)
func paint(machine):
	m=machine
	c=m
	var time=m.age
	# Ring monuments have cast shadows, concentric enamel tracks and geared spokes.
	var center=Vector2(1090,-297)
	var radius=365
	var haze=Color("101729ad")
	# Different silhouettes make each district readable from the approach.
	if m.kind==2:
		for i in 33:
			var h=90+abs(sin(i*.26))*310+55*sin(i)
			var a=Vector2(64*i,-750)
			block(a,Vector2(37,h),Color("1c2032c4"))
			block(a+Vector2(4,0),Vector2(5,h),Color("a57b647b"))
			block(a+Vector2(0,h-14),Vector2(37,6),BRASS)
			if m.last_hit>0 and (m.landed&(1<<(i%4))):
				bloom(a+Vector2(18,h),64,Color(.2,1,.9,m.last_hit*.36))
	elif m.kind==1:
		for x in [210,640,1280,1800]:
			block(Vector2(x,-800),Vector2(58,916),Color("11354997"))
			for i in 14:
				block(Vector2(x+3+(i*13)%50,-fposmod(time*53+91*i+x,800)),Vector2(5,24),Color("7cebdf72"))
			for sign_dir in [-1,1]:
				line(Vector2(x+29+sign_dir*32,-800),Vector2(x+29+sign_dir*32,116),haze,10)
	for j in range(0,5):
		var q=Vector2(80+515*j,-606)
		block(q-Vector2(24,140),Vector2(48,862),haze)
		for a in [0,1]:block(q+Vector2(34*a-18,-140),Vector2(4,860),Color("e3a16d55"))
		for i in 6:block(q+Vector2(-34,i*116),Vector2(68,20),haze)
		block(Vector2(q.x-32,94),Vector2(64,22),SLATE)
		block(Vector2(q.x-36,110),Vector2(72,6),RUST)
		bloom(Vector2(q.x,116),56,Color("ff8d454d"))
		c.draw_arc(q+Vector2(258,110),255,PI,TAU,42,haze,34)
	if m.kind==4:
		eclipse(center)
	elif m.kind==3 or m.kind==0:
		ring(center,radius,Color("131829be"),48)
		ring(center,radius+17,Color("d6a060aa"),5)
		ring(center,radius-13,RUST,8)
		ring(center,radius-27,Color("ffdc8b9f"),3)
		for j in 48:
			var u=Vector2.from_angle(TAU*j/48+time*.026)
			line(center+u*(radius-13),center+u*(radius+10),BRASS if j%4==0 else SLATE,9)
			if j%6==0:
				line(center+u*86,center+u*335,haze,19)
				disk(center+u*radius,9,MINT if m.phase*4>j/6 else FOIL)
		gear(center,83,time*.08,m.phase>0)
	for j in 2:
		var x=m.CENTRES[j]
		var at=Vector2(x,-88)
		var f=m.charge[j]
		for side in [-1,1]:
			var foot=Vector2(x+side*250,0)
			var end=at+Vector2(side*84,19)
			line(foot,foot.lerp(end,f),INK,17)
			line(foot,foot.lerp(end,f),BRASS,5)
			gear(foot-Vector2(0,28),24,f*3*side,f>=1)
		if f>0:
			bloom(at,140,Color("7bf3de46"))
			if m.kind<=1:
				m.world.geology.deck(c,Rect2(at-Vector2(113*f,0),Vector2(226*f,26)))
			elif m.kind==2:
				for k in range(-5,6):
					var q=at+Vector2(20*k-9,0)
					var depth=25+int(65*cos(k*.86+time*.85)*.45+38)
					block(q,Vector2(18,depth*f),Color("245265"))
					block(q,Vector2(4,depth*f),MINT)
					block(q+Vector2(4,depth*f-8),Vector2(14,8),BRASS)
			else:
				for k in 7:
					line(at+Vector2(-110*f,4*k),at+Vector2(110*f,4*k),Color(1,.65,.24,.9-k*.11),5)
				for k in 12:
					var q=at+Vector2(fposmod(k*43+time*82,212)-106,5+5*(k%3))
					block(q,Vector2(12,3),WHITE)
			if f<1:
				for k in 24:
					var p=at+Vector2(sin(k*87)*107*f,170*(1-f)*sin(k*3))
					block(p,Vector2(5,5),WHITE)
			block(at-Vector2(113*f,0),Vector2(226*f,5),MINT)
		else:
			for i in 18:block(at+Vector2(-108+i*12,0),Vector2(7,3),Color("ffe59899"))
	var gate=Vector2(2050,-m.opening*760)
	block(gate-Vector2(0,850),Vector2(56,850),INK)
	for j in 19:
		var q=gate-Vector2(0,42*j+42)
		block(q+Vector2(5,2),Vector2(46,38),SLATE)
		line(q+Vector2(5,5),q+Vector2(51,34),RUST,6)
		block(q+Vector2(22,15),Vector2(12,10),MINT if m.solved else HEAT)
	match m.kind:
		0:spring()
		1:tanks()
		2:choir()
		_:optics()
	for i in (0 if m.guiding() else m.blades.size()):
		var q=m.blades[i]
		var u=m.rot(i)
		ring(q,79,Color("ffb4747a"),2)
		for s in [-1,1]:
			line(q,q+u*s,INK,19)
			line(q,q+u*s,HEAT if m.brake<=0 else MINT,10)
			line(q+u*s*.8,q+u*s,WHITE,5)
		gear(q,18,m.rotor_time)
	for i in [0,1]:
		var x=[242,1118][i]
		if m.kind==2:continue
		if m.kind==0:
			block(Vector2(x-72,-9),Vector2(144,10),MINT if m.aperture()==i else BRASS)
			label(Vector2(x,-82),"Q",MINT)
		else:
			for j in 2:
				var at=m.STATIONS[2*i+j]
				foundation(at)
				gear(at-Vector2(0,53),23,m.connection*2+i+j,i<=m.phase)
				var s="LOCK" if j else "TURN"
				if m.kind==1:s=(["PUSH","PULL"][j] if i==m.phase else "OFF")
				elif m.guiding():s=["","","FLUE","DARK"][2*i+j]
				elif m.kind==4 and i==0 and j==0:s="LOWER" if not m.hinges[0] else "LIFT"
				label(at-Vector2(0,96),s)
	c=null
	m=null

func eclipse(center):
	# A dark photosphere recedes as the two receivers take the load.
	var r=230-70*m.charge[0]-135*m.charge[1]
	bloom(center,590,Color("ff7b288f"))
	for i in 96:
		var u=Vector2.from_angle(TAU*i/96+m.age*.031)
		var l=245+sin(i*16)*36+sin(m.age*2+i)*22
		line(center+u*160,center+u*l,Color("ff9f4549"),10)
		if i%4==0:line(center+u*170,center+u*(l+110),Color("ffc674ab"),3)
	disk(center,227,HEAT)
	disk(center,212,FOIL)
	disk(center,r,INK)
	for i in 36:
		var a=TAU*i/36+sin(m.age*.7)*.12
		c.draw_arc(center,r-10-i%5*3,a,a+.10,6,SLATE,3)
	if not m.solved:
		for i in 5:
			c.draw_arc(center,r-40,m.age*.22+1.257*i,m.age*.22+1.257*i+.85,24,RUST,3)
	ring(center,r+4,WHITE,5)
	for i in 7:
		var a=m.age*.14+TAU*i/7
		c.draw_arc(center,275,a,a+.73,25,BRASS,7)
		gear(center+Vector2.from_angle(a)*275,13,-m.age*.7,true)
	if m.solved:return
	var x=m.IRIS[m.phase]
	var gap=54+m.profile.gate*.65 if m.aperture()>=0 else 0
	for side in [-1,1]:
		var edge=Vector2(x+side*gap,m.VEIL)
		var end=Vector2(0 if side==-1 else 2050,m.VEIL)
		line(edge,end,INK,15)
		line(edge,end,BRASS,5)
		gear(edge,16,side*m.age)
	block(Vector2(x-71,-9),Vector2(142,10),MINT if gap else FOIL)
	if m.cargo<0 and not m.guiding():
		var at=m.MOTES[m.phase]
		bloom(at,95,Color("68ffe5be"))
		socket(at,true)
		disk(at,12,MINT)
		label(at+Vector2(0,-50),"SEED",MINT)

func moth(at,id,scale=1.0):
	var flap=sin(m.age*10+id)*6
	bloom(at,32*scale,Color("ffc56288"))
	for side in [-1,1]:
		var tip=at+Vector2(side*10,flap-3)*scale
		line(at,tip,INK,9*scale)
		line(at,tip,FOIL,6*scale)
		block(tip-Vector2(2,2),Vector2(5,5),WHITE)
	line(at-Vector2(0,4),at+Vector2(0,5),INK,4*scale)

func spring():
	for i in 2:
		var x=m.HATCH[i]
		var half=54+m.profile.gate*.65 if m.aperture()==i else 0
		var a=-36 if i==0 else 746
		var b=746 if i==0 else 2050
		pipe(Vector2(a,-320),Vector2(x-half,-320))
		pipe(Vector2(x+half,-320),Vector2(b,-320))
		for side in [-1,1]:
			var q=Vector2(x+side*half,-320)
			gear(q,17,m.age*side*.5)
		var seed=m.MOTES[1-i]
		var at=m.MOLDS[i]
		for j in range(6):
			var u=Vector2.from_angle(j*TAU/6+m.age*.16)
			line(seed+u*38,seed+u*65,Color("e3a162af"),8)
		socket(seed,m.phase==i)
		# The two casts expose two rows of the relief bus.
		var row=at+Vector2(0,137)
		block(row-Vector2(112,60),Vector2(224,86),INK)
		for seat in 3:
			var seat_at=row+Vector2(-90+65*seat,-49)
			block(seat_at,Vector2(51,59),SLATE)
			block(seat_at+Vector2(7,6),Vector2(37,39),RUST)
			line(seat_at+Vector2(5,8),seat_at+Vector2(42,42),FOIL,5)
			block(seat_at+Vector2(6,45),Vector2(39,8),BRASS)
			if m.charge[i]<1:
				block(seat_at,Vector2(51,59*(1-m.charge[i])),Color("589da7e0"))
				line(seat_at,seat_at+Vector2(48,0),MINT,4)
		socket(at,m.phase>i)
		if m.phase<=i and m.cargo!=i:
			bloom(seed,80,Color("63fbe5a4"))
			disk(seed,12,MINT)
			disk(seed-Vector2(4,4),4,WHITE)
		if m.phase==i:
			label(at-Vector2(0,53),"CABIN",FOIL)
			label(seed+Vector2(0,87),"COLD SEED",MINT)

func tanks():
	for i in 3:
		var q=m.VALVES[i]
		var a=m.CYLINDERS[i]
		var b=m.CYLINDERS[(i+1)%3]
		if i==2:
			b=Vector2(1820,-185)
			# Close the long return pipe back to A above the other hoses.
			pipe(b,Vector2(1820,-610),m.dock==i)
			pipe(Vector2(1820,-610),Vector2(143,-610),m.dock==i)
			pipe(Vector2(143,-610),Vector2(143,-240),m.dock==i)
			pipe(Vector2(143,-240),Vector2(206,-240),m.dock==i)
		for pt in [a,b]:
			var bend=Vector2(pt.x,q.y)
			pipe(pt,bend,m.dock==i)
			pipe(bend,q,m.dock==i)
	for i in 3:
		var a=m.CYLINDERS[i]
		var top=a-Vector2(84,m.CAP[i]*28)
		block(top-Vector2(9,9),Vector2(186,m.CAP[i]*28+18),INK)
		block(top,Vector2(168,m.CAP[i]*28),SLATE)
		var amount=m.fluid[i]*28
		block(a-Vector2(84,amount),Vector2(168,amount),Color("247c84"))
		block(a-Vector2(84,amount),Vector2(168,5),MINT)
		for j in m.CAP[i]:
			block(a-Vector2(83,28*j+4),Vector2(166,3),INK)
			block(a-Vector2(83,28*j+9),Vector2(19,4),FOIL)
		for x in [-94,83]:block(top+Vector2(x,-7),Vector2(11,m.CAP[i]*28+16),BRASS)
		label(a-Vector2(0,22),str(m.liquid[i]),WHITE,30)
		label(a+Vector2(0,32),["A","B","C"][i],FOIL)
		socket(m.VALVES[i],m.dock==i)
		if m.phase>0:
			var nest=m.VALVES[i]+Vector2(0,-61)
			if m.inspected[i]:
				for k in m.NESTS[i]:moth(nest+Vector2((k-(m.NESTS[i]-1)*.5)*42,0),i+k,1.35)
			else:
				ring(nest,17+sin(m.age*4)*4,FOIL)
				label(nest+Vector2(0,8),"?")
		label(m.VALVES[i]+Vector2(0,60),["A TO B","B TO C","C TO A"][i])

func choir():
	for i in 3:
		var q=m.TONES[i]
		var u=Vector2(0,-90)
		line(q,q+u,BRASS,6)
		for j in 9:
			var span=26+j*j*.35
			block(q+Vector2(-span,-55+j*9),Vector2(span*2,10),RUST if j<7 else BRASS)
		socket(q,m.tone==i)
		rune(q,m.BELLS[i] if not m.listen() else 0)
		for k in m.brood()[i]:moth(q+Vector2((k-(m.brood()[i]-1)*.5)*44,-90),i+k,1.45)
	for i in 6:
		var a=m.INSTRUMENTS[i]
		foundation(a)
		socket(a-Vector2(0,60),false)
		rune(a-Vector2(0,60),m.KEYS[i%3])
	for i in 4:
		var a=Vector2(385+425*i,-225)
		disk(a,66,INK)
		ring(a,60,MINT if m.chord>i else (FOIL if m.chord==i else SLATE),7)
		rune(a,m.CHORD[i],2)
		if i==3 and m.listen():
			bloom(a,106,Color(1,.6,.18,.35+.25*sin(m.age*5)))
			ring(a,74+sin(m.age*5)*6,FOIL,3)

func optics():
	if m.guiding():
		m.migration.render(self,m)
		return
	var grid=m.layout()
	for i in range(1,m.beam.size()):
		var a=m.beam[i-1]
		var b=m.beam[i]
		line(a,b,Color("ff72294d"),26)
		line(a,b,HEAT,9)
		line(a,b,FOIL,4)
		disk(a.lerp(b,fposmod(m.age*.7,1)),5,WHITE)
	for i in 12:
		var q=m.cell(i)
		var mobile=i in m.LENSES[m.kind-3]
		if not grid[i] and not mobile:continue
		if mobile:socket(q,grid[i]!=0)
		else:gear(q,30,0,i in m.GEARS[m.kind-3])
		if grid[i]:
			var d=Vector2(25,25) if grid[i]==2 else Vector2(25,-25)
			line(q-d,q+d,INK,15)
			line(q-d,q+d,MINT if mobile else WHITE,7)
		if i in m.GEARS[m.kind-3]:
			label(q+Vector2(0,-51),"WEST" if i==m.GEARS[m.kind-3][0] else "MID",MINT)
	for j in [0,2]:
		var eye=Vector2(1877,m.cell(4*j).y)
		gear(eye,42,m.age*.23,m.light_exit==j)
		if m.phase*2==j:
			ring(eye,53,FOIL,5)
			label(eye+Vector2(0,78),"RECEIVER",FOIL)
	bloom(m.beam[0],100,Color("ff9544b0"))
	gear(m.beam[0],36,-m.age*.36,true)

	if m.kind==3:
		for i in m.phase:
			var q=Vector2(256+860*i,-227)
			block(q-Vector2(100,64),Vector2(200,128),INK)
			block(q-Vector2(94,58),Vector2(188,116),Color("265163"))
			for j in 12:
				block(q+Vector2(-93,-56+j*10),Vector2(186,2),Color("449a9a80"))
			var pilot=q+Vector2(-32,-16)
			if i==0:
				line(pilot-Vector2(0,42),pilot,MINT,3)
				disk(pilot,14,WHITE)
				block(pilot+Vector2(-4,-7),Vector2(18,10),INK)
				block(pilot+Vector2(-11,12),Vector2(22,24),WHITE)
				for side in [-1,1]:
					line(pilot+Vector2(6*side,16),pilot+Vector2(17*side,-14),WHITE,5)
					line(pilot+Vector2(6*side,32),pilot+Vector2(14*side,49),WHITE,7)
			var lamp=q+Vector2(37,9)
			line(lamp,lamp+Vector2(0,46),INK,12)
			disk(lamp,10,FOIL)
			bloom(lamp,51,Color(1,.67,.15,.6+.38*sin(m.age*5)))
			if i:
				for j in 6:moth(q+Vector2(-66+28*(j%3),-23+43*(j>>1)),j,.78)

func remote(machine,canvas):
	c=canvas
	m=machine
	var q=m.drone
	if m.flying:
		for i in m.trail.size():
			var z=float(i)/m.trail.size()
			disk(m.trail[i],2+3*z,Color(.4,.96,1,.5*z))
	bloom(q,68,Color("67ffff66"))
	if Field.active=="":c.draw_texture_rect(PetDrone.STARTER,Rect2(q-Vector2(30,22),Vector2(60,44)),false)
	else:DroneArt.paint(c,q,Field.active,Field.equipped_rank(Field.active),m.age,2.0)
	if m.cargo>=0:disk(q+Vector2(0,24),9,MINT)
	if m.shield>0 or m.immunity>0:ring(q,34,MINT,2)
	if m.flying:
		for i in 4:
			var u=Vector2.from_angle(PI*.5*i)
			line(q+u*37,q+u*45,WHITE,4)
	if m.guiding():
		if Field.equipped("ojos") and m.flying:
			ring(m.migration.target(),49,MINT,4)
	elif Field.equipped("ojos") and m.flying and not m.listen():
		var targets=m.sockets()
		if not targets.is_empty():
			var to=targets[0]
			if m.kind==0:to=targets[int(m.cargo>=0)]
			elif m.kind==1:
				var path=m.flow_path()
				if m.phase==1 and m.inspected.has(false):to=targets[m.inspected.find(false)]
				elif path:to=targets[path[0]>>1]
			elif m.kind==4 and m.cargo<0:to=m.MOTES[m.phase]
			elif m.kind==2:to=targets[m.chord]
			elif m.kind>=3:to=targets[([2,0] if m.kind==3 else [0,2])[m.phase]]
			else:
				for a in targets:
					if a.distance_to(q)<to.distance_to(q):to=a
			if m.kind in [0,4]:
				var y=m.VEIL if m.kind==4 else -320
				if (q.y<y)!=(to.y<y):
					var pass_at=Vector2((m.IRIS if m.kind==4 else m.HATCH)[m.phase],y)
					c.draw_dashed_line(q,pass_at,MINT,2,10)
					q=pass_at
			c.draw_dashed_line(q,to,MINT,2,10)
	c=null
	m=null

func hud(machine,canvas,size):
	c=canvas
	m=machine
	var center=Vector2(round(size.x*.5),53)
	var status=["FLUE OPEN" if m.aperture()>=0 else "WEIGHT OPENS THE FLUE","RAISE B TO 3" if m.phase==0 else "ONE CUP PER MOTH","GLASS MEMORY","EXPOSE THE FIRST FRAME" if m.phase==0 else "EXPOSE THE LAST FRAME","LIFT THE SUN" if m.phase==0 else "GUIDE THEM OUT"][m.kind]
	if m.guiding():
		status=["FIND THE PAIR","FIND THE LONE MOTH","FIND THE THREE","REACH THE ARCH","TRAIL RECORDED"][m.migration.group]
		if m.migration.playback:status="THE LAST FLIGHT"
	block(center-Vector2(218,40),Vector2(436,72),Color("101728ef"))
	block(center-Vector2(218,40),Vector2(4,72),MINT if m.flying else FOIL)
	label(center-Vector2(0,12),("DRONE   /   " if m.flying else "")+m.TITLES[m.kind],MINT if m.flying else FOIL)
	if m.kind==2:
		label(center+Vector2(-146,18),["PAIR","ONE","THREE","ALONE"][m.chord])
		rune(center+Vector2(-68,10),m.CHORD[m.chord])
		label(center+Vector2(6,18),"HELD")
		rune(center+Vector2(56,10),m.BELLS[m.tone] if m.tone>=0 else 0)
		if m.last_hit>0:rune(center+Vector2(154,10),m.landed)
	else:label(center+Vector2(0,17),status)
	if m.kind>=3 and not m.flying and not m.guiding():
		# Small optical bench mirrors live ray changes while the lens is off screen.
		var origin=center+Vector2(-144,44)
		block(origin-Vector2(12,9),Vector2(312,87),Color("101728ea"))
		for i in range(1,m.beam.size()):
			var offset=Vector2(90,-528)
			line(origin+(m.beam[i-1]-offset)*.16,origin+(m.beam[i]-offset)*.16,HEAT,3)
		var layout=m.layout()
		for i in 12:
			var pt=origin+(m.cell(i)-Vector2(90,-528))*.16
			if layout[i]:
				var d=Vector2(6,6 if layout[i]==2 else -6)
				line(pt-d,pt+d,MINT if i in m.LENSES[m.kind-3] else WHITE,3)
			elif i in m.LENSES[m.kind-3]:ring(pt,5,BRASS,2)
		ring(origin+Vector2(286,58*m.phase),6,MINT if m.light_exit==2*m.phase else FOIL,3)
	if m.kind==1:
		block(center+Vector2(-150,34),Vector2(300,32),INK)
		label(center+Vector2(0,58),"A  %d      B  %d      C  %d"%m.liquid,MINT)
		if m.phase==1:
			var readings=[]
			for i in 3:readings.append(str(m.NESTS[i]) if m.inspected[i] else "?")
			block(center+Vector2(-159,66),Vector2(318,31),INK)
			label(center+Vector2(0,88),"WINGS    "+"     ".join(readings),FOIL)
		elif m.dock>=0:
			block(center+Vector2(-111,66),Vector2(222,30),SLATE)
			label(center+Vector2(0,87),["A TO B","B TO C","C TO A"][m.dock]+"   /   2 MAX",FOIL)
	c=null
	m=null
