@tool
extends RefCounted
## A seamless basalt skin in world coordinates. Grain and fractured plates are
## baked once. Moving lava, reflections and silhouette detail remain separate.
var stone:Texture2D
var glow:Texture2D
var hot:Texture2D

func install(w):
	var g=Gradient.new()
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.28),Color(1,1,1,0)])
	g.offsets=PackedFloat32Array([0,.43,1])
	var stamp=GradientTexture2D.new()
	stamp.gradient=g
	stamp.fill=GradientTexture2D.FILL_RADIAL
	stamp.fill_from=Vector2(.5,.5)
	stamp.fill_to=Vector2(1,.5)
	stamp.width=80
	stamp.height=80
	glow=stamp
	var rng=RandomNumberGenerator.new()
	rng.seed=8973
	var im=Image.create(512,256,false,Image.FORMAT_RGBA8)
	var colors=[Color("131424"),Color("1c1b2b"),Color("272337"),Color("352c40"),Color("493446"),Color("684352")]
	var rows=[]
	for k in 16:
		var points=[]
		for j in 16:points.append(Vector2i(j*32+rng.randi_range(1,29),rng.randi_range(1,3)))
		rows.append(points)
	for x in 512:
		var arch=sin(x*TAU/128)*4+sin(x*TAU/512)*11+cos(x*TAU/64)*2
		for y in 256:
			var h=y+roundi(arch+sin(y*.073631+x*.09817)*2)
			var row=rows[posmod(h>>4,16)]
			var u=posmod(x+int((h%16)*.32)+int(sin(y*.19635+x*.04)*2),512)
			var i=u>>5
			if u<row[i].x:i=posmod(i-1,16)
			var d=posmod(u-row[i].x,512)
			var depth=posmod(h,16)
			var shade=row[i].y
			if d<2 or depth<2:shade=0
			elif depth==2 or d==2:shade+=2
			elif depth<5:shade+=1
			elif depth>11:shade-=1
			if rng.randf()<.045:shade+=1
			im.set_pixel(x,y,colors[clampi(shade,0,5)])
	stone=ImageTexture.create_from_image(im)
	var magma=Image.create(256,96,false,Image.FORMAT_RGBA8)
	for j in 96:
		for i in 256:
			var v=sin(i*.098175+sin(j*.65))+cos(i*.19635+j*.48)+sin(j*.21+i*.049087)
			var t=j+v*5
			var c=Color("ffeb93") if t<4 else (Color("ffab47") if t<10 else (Color("f76a31") if t<20 else (Color("c2362b") if t<43 else Color("792538"))))
			if v>1.9 and j>8:c=Color("ff8437") if j<42 else Color("b23532")
			magma.set_pixel(i,j,c)
	hot=ImageTexture.create_from_image(magma)
	w.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED

func halo(w,at,r,c):
	w.draw_texture_rect(glow,Rect2(at-r,2*r),false,c)

func crust(w,r,z):
	var a=r.position
	var width=r.size.x
	w.draw_rect(r,Color("171526"))
	var cut=Rect2(a,Vector2(width,880))
	w.draw_texture_rect_region(stone,cut,Rect2(Vector2(fposmod(a.x,1024),0)*.5,cut.size*.5),Color("e0ebff") if z>=4 else Color("ffe4cb"),false,false)
	var top=Color("ffd390") if z!=4 else Color("b4f4ed")
	var amber=Color("b75b39") if z!=4 else Color("458a92")
	for i in range(0,int(width),4):
		var u=a.x+i
		var h=round(6+3*sin(.065*u)+2*sin(.19*u)+sin(.9*u))*2
		var span=minf(4,width-i)
		w.draw_rect(Rect2(u,a.y,span,h+18),Color("342635"))
		w.draw_rect(Rect2(u,a.y,span,h+9),amber.darkened(.42))
		w.draw_rect(Rect2(u,a.y,span,h),amber)
		w.draw_rect(Rect2(u,a.y,span,4+int(h*.15)),top)
		if int(u*13)%41<5:w.draw_rect(Rect2(u,a.y+h+4,span,5),top.darkened(.25))
	for i in range(44,int(width)-38,102):
		var base=a+Vector2(i,0)
		if int(base.x)%5==1:continue
		for j in 6:
			var q=base+Vector2((j-3)*6,0)
			var tip=q+Vector2(5*(j-3),-8-abs(sin(i*4+j*1.8))*32)
			w.draw_line(q,tip,Color("3e2b41"),7)
			w.draw_line(q,tip,amber,3)
			w.draw_rect(Rect2(tip-Vector2(2,3),Vector2(5,6)),top)
	for side in [0,1]:
		var edge=a.x+width*side
		for j in 7:
			var delta=round(4+3*sin(j+edge))*2
			w.draw_rect(Rect2(edge-delta*side,a.y+24+j*32,delta,30),Color("190f20ab"))
			w.draw_rect(Rect2(edge-3*side,a.y+24+j*32,3,25),Color("cc553855"))

func deck(w,r):
	var a=r.position
	var l=r.size.x
	w.draw_rect(Rect2(a,Vector2(l,24)),Color("161526"))
	for s in [0,1]:
		var end=a+Vector2(l*s,0)
		var sign_dir=1-s*2
		w.draw_line(end+Vector2(sign_dir*10,12),end+Vector2(sign_dir*44,42),Color("242136"),9)
		w.draw_line(end+Vector2(sign_dir*44,42),end+Vector2(sign_dir*62,20),Color("504251"),6)
		w.draw_rect(Rect2(end.x-12*s,a.y+3,12,28),Color("99704e"))
	w.draw_rect(Rect2(a+Vector2(4,4),Vector2(l-8,7)),Color("9a7762"))
	w.draw_rect(Rect2(a,Vector2(l,4)),Color("ffdf9d"))
	w.draw_rect(Rect2(a+Vector2(13,15),Vector2(l-26,3)),Color("4a404e"))
	for j in range(18,int(l)-17,26):
		w.draw_rect(Rect2(a.x+j,a.y+7,7,6),Color("ffd18d"))
		w.draw_rect(Rect2(a.x+j+3,a.y+24,6,6),Color("4e3942"))

func flow(w,r):
	var a=r.position
	var wid=r.size.x
	var t=w.elapsed
	w.draw_rect(r,Color("7b2330"))
	w.draw_texture_rect_region(hot,Rect2(a,Vector2(wid,192)),Rect2(Vector2(fposmod(a.x/2+t*9,256),0),Vector2(wid*.5,96)),Color.WHITE,false,false)
	for j in range(0,int(wid),6):
		var v=round(sin((a.x+j)*.04+t*3)*2+sin(j*.17+t*4))*2
		w.draw_rect(Rect2(a.x+j,a.y-6+v,mini(6,int(wid)-j),10),Color("fff2a4"))
		if j%24==0:
			var k=fposmod(t*(37+j%31)+j*99,136)
			w.draw_rect(Rect2(a.x+j+8*sin(k*.08),a.y-k,4,5),Color(1,.7,.3,1-k/136))
	halo(w,a+Vector2(wid*.5,0),Vector2(wid*.83,144),Color("ff652e52"))
	for edge in [a,a+Vector2(wid,0)]:
		halo(w,edge,Vector2(65,120),Color("ff703a4f"))

func vista(w,cam,size):
	# Deep silhouettes move more slowly than the walkable rock.
	var t=w.elapsed
	var cool=w.current==4
	var tint=Color("22324aa0") if cool else Color("40213788")
	var bright=Color("62c9caa0") if cool else Color("ff854684")
	for i in range(-2,4):
		var id=floori(cam.x*.43/550)+i
		var x=round(cam.x+id*550-cam.x*.43)
		var y=round(cam.y+116+sin(id*1.6)*116)
		if id%3==0:
			w.draw_arc(Vector2(x,y+82),202,PI,TAU,48,tint,22)
			for side in [-1,1]:
				w.draw_rect(Rect2(x+side*202-14,y+76,28,520),tint)
			for j in 9:
				var q=Vector2(x,y+82)+Vector2.from_angle(PI+PI*j/8)*201
				w.draw_rect(Rect2(q-Vector2(5,5),Vector2(10,10)),bright)
		else:
			for j in 4:
				var u=x+j*38
				var h=y+abs(2-j)*42+sin(j+id)*74
				w.draw_rect(Rect2(u,h,32,690),tint)
				w.draw_rect(Rect2(u,h,4,612),bright.darkened(.3))
				w.draw_rect(Rect2(u-3,h,38,7),tint)
				for n in 3:w.draw_rect(Rect2(u+10,h+22+n*13,6,6),bright)
		if id%4==0:
			for j in 4:
				var off=round(sin(.7*t+j)*5)
				w.draw_rect(Rect2(x+74+j*8,y+120+off,6,580),Color("fa602b88"))
				w.draw_rect(Rect2(x+74+j*8,y+120+fposmod(144*t+j*67,320),4,45),Color("ffb258ac"))

# The horizon is a record of the player's route. The physical aqueduct and
# its reflection share a position. Water only runs after the Foundry fills it.
func district(w,cam,size):
	var t=w.elapsed
	var lights=w.locks[3].solved
	var water=w.locks[1].solved
	var choir=w.locks[2].solved
	var pitch=760
	var first=floori((cam.x*.63-size.x*.5)/pitch)
	for j in range(first-1,first+4):
		var x=round(cam.x+j*pitch-cam.x*.63)
		if w.locks.any(func(machine):return abs(j*pitch/.63-machine.position.x-870)<1940):continue
		var y=round(cam.y+82+sin(j*4.91)*96)
		var q=Vector2(x,y)
		if j%3==0 and w.current<3:
			# Steam condensers and streams of embers at the sulfur vents.
			for k in 3:
				var base=q+Vector2(k*52,60-abs(sin(k+j))*120)
				w.draw_rect(Rect2(base,Vector2(38,560)),Color("201b2bcb"))
				for n in 3:w.draw_rect(Rect2(base+Vector2(-5,n*15),Vector2(48,6)),Color("493140"))
				if not w.locks[0].solved:continue
				for n in 10:
					var f=fposmod(t*.29+.1*n+.32*k,1)
					var a=base+Vector2(17+sin(n*73+t)*f*42,-f*180)
					halo(w,a,Vector2.ONE*(8+45*f),Color(.92,.75,.58,.49*(1-f)))
		elif w.current in [2,3,4]:
			# Broken aqueducts with staggered sluice gates.
			var slate=Color("191931cc")
			var rim=Color("674356")
			for k in 3:
				var at=q+Vector2(k*190,0)
				w.draw_arc(at,95,PI,TAU,26,slate,24)
				w.draw_arc(at,84,PI,TAU,26,rim,4)
				w.draw_rect(Rect2(at+Vector2(-110,-4),Vector2(30,540)),slate)
				w.draw_rect(Rect2(at+Vector2(-100,-4),Vector2(4,540)),rim)
			var lip=q-Vector2(112,144)
			w.draw_rect(Rect2(lip,Vector2(614,45)),slate)
			for i in 19:w.draw_rect(Rect2(lip+Vector2(6+32*i,20),Vector2(21,6)),rim)
			if water:
				w.draw_rect(Rect2(lip,Vector2(614,8)),Color("8adfc9bb"))
				for k in [0,1]:
					var spout=lip+Vector2(590*k,0)
					halo(w,spout,Vector2(74,92),Color("80f5ee65"))
					for i in 6:
						var a=spout+Vector2(5*i,(i%2)*3)
						w.draw_rect(Rect2(a,Vector2(5,658)),Color("488799a3") if i%2 else Color("7cd4c999"))
						for b in 4:
							var diff=fposmod(t*(180+12*i)+i*76+139*b,556)
							w.draw_rect(Rect2(a+Vector2(0,diff),Vector2(3,22)),Color("b5fff8aa"))
			if choir:
				for k in 7:
					var a=lip+Vector2(40+83*k,-8)
					var h=54+abs(sin(k*3+j))*68
					var d=Vector2(0,-h)
					w.draw_line(a,a+d,slate,16)
					w.draw_line(a,a+d,Color("b17853"),3)
					var f=pow(maxf(0,cos(t*2.3-k*.73)),4)
					halo(w,a+d,Vector2.ONE*(24+28*f),Color(1,.56,.18,.4+f*.6))
					w.draw_circle(a+d,5,Color("ffe99a"))
		if lights:
			var at=q-Vector2(0,130)
			var u=Vector2.from_angle(-1.57+.6*sin(t*.21+j))
			var tint=Color("ffdb8e21")
			w.draw_colored_polygon(PackedVector2Array([at,at+u.rotated(.063)*1100,at+u.rotated(-.063)*1100]),tint)
			w.draw_line(at,at+u*1100,Color("ffebac65"),3)
			w.draw_rect(Rect2(at-Vector2(13,0),Vector2(26,775)),Color("261c2ed9"))
			halo(w,at,Vector2.ONE*65,Color("ffb546a9"))
			w.draw_circle(at,8,Color("ffefa8"))

func crown(w,at):
	var t=w.elapsed
	var rising=smoothstep(0,3.3,w.sunrise)
	var q=at-Vector2(0,123+rising*101)
	var r=120+23*rising
	var gold=Color("ffda7b")
	var brass=Color("bd6945")
	var dark=Color("181729")
	halo(w,q,Vector2.ONE*(290+450*rising),Color(1,.55,.13,.44+.54*rising))
	for k in 46:
		var u=Vector2.from_angle(TAU*k/46+t*.064)
		var len_px=(42+27*cos(k*65+t))*(1+2*rising)
		w.draw_line(q+u*r,q+u*(r+len_px),Color("ffd27b7e"),5)
	w.draw_circle(q,r,gold)
	w.draw_circle(q,r-5,brass)
	w.draw_circle(q,r-11,Color("ffb450"))
	w.draw_circle(q,(r-13)*(1-rising),dark)
	for k in 5:
		var a=TAU*k/5+t*.22
		w.draw_arc(q,r-22,a,a+1.07,32,brass,9)
		var u=Vector2.from_angle(a+.535)
		var b=q+u*(r-23)
		w.draw_circle(b,16,dark)
		w.draw_arc(b,14,0,TAU,18,gold,3)
		if w.locks[k].solved:
			halo(w,b,Vector2.ONE*47,Color("75fcebbe"))
			w.draw_circle(b,7,Color("9affef"))
	for side in [-1,1]:
		var a=at+Vector2(156*side,0)
		for i in 8:
			var wid=27-i*2
			w.draw_rect(Rect2(a-Vector2(wid,(i+1)*29),Vector2(wid*2,29)),dark)
			w.draw_rect(Rect2(a-Vector2(wid,(i+1)*29),Vector2(wid*2,5)),brass)
			w.draw_rect(Rect2(a-Vector2(4,(i+1)*29),Vector2(8,18)),gold)
	for i in 3+w.freed.size()*10+int(30*rising):
		var u=Vector2.from_angle(i*72.9+t*(.43+.17*(i%3)))
		var b=q+u*(52+i%8*9+rising*140)-Vector2(0,rising*40)
		var h=roundi(5*sin(t*17+i))
		for side in [-1,1]:
			w.draw_line(b,b+Vector2(side*9,h),dark,7)
			w.draw_line(b,b+Vector2(side*9,h),gold,4)
		w.draw_circle(b,3,dark)
