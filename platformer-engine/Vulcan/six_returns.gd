extends RefCounted
## The ship has heard one unanswered call. The player discovers who is relaying it.
## Use the same field recorder, narrator, cadet thoughts and ship archive as Arcadia.
const COMMS=preload("res://Assets/Planet1/wreck_comms.png")
const SLATE=preload("res://Assets/Planet2/lore_slate.png")
const HULL=preload("res://Assets/Planet1/wreck_front.png")
const WING=preload("res://Assets/Planet1/wreck_wing.png")
const POD=preload("res://Assets/Planet1/secret_pod.png")
const LOGS=[
	["v_manifest","ASTRA-4  /  RELIEF FLIGHT 06","Seats fitted, six. Persons aboard, one.\n\nOne ember in the brazier and three lamps round the door. Take an ember and light them in the order cut into the wall: west, then east, then the middle. A lamp lit out of turn puts them all out.\n\nI asked for a tug. Dispatch sent the school bus. The kids left paper stars stuck to the windows.\n\nSenn, night pilot."],
	["v_nursery","UNDER THE NURSERY WINDOW","One cup of cold water for every pair of wings. A stroke of a valve moves two cups along its pipe, no more than the source holds or the target takes. Set the three tanks to two, one and three.\n\nWe counted them every morning. They never sat still."],
	["v_choir","GLASSWORKER'S BENCH","Each bell carries a mark. Ring a bell and its mark joins the sum; two marks that meet cancel out. Ring the bells so the sum left over is the mark cut into the wall.\n\nLeave the last window for the one who has no wings."],
	["v_lamp","ASTRA-4  /  SENN'S POCKET RECORDER","The lamp throws a ray along the kiln wall. Each mirror turns it a quarter turn. Turn the three mirrors so the ray lands in the gold bowl at the bottom of the wall.\n\nRescue spotted my flashers. I'm going up on the winch.\n\nThere's a little thing on my sleeve. Every time my lamp blinks, she blinks back. I've put her on the sill with the others.\n\nSomeone please come back for the lamp."],
	["v_route","A CARVING BESIDE THE FLUE","Three vents in the wall and three valves under them. Turning a valve opens its own vent and the one beside it. Light all three.\n\nOur young fly yesterday's path. We flew it for them in the light, then put out the lamps.\n\nTwo at the rafters. One beneath the lip. Three at the far end. Never take them through the fire."],
	["v_flue","THE FLUE RUN","Q launches the remote from its dock. Steer it with the movement keys; F lifts an ember out of the hopper or sets it in a kiln mouth. The wall between them has one flue in it, and two steam jets sweep the room in turn. Carry three embers through to the three mouths.\n\nSomeone still has to fly the little one up to the lamp."]
]
const APPROACH=[
	"The signal's coming through that ice. There's an ember in the brazier and three lamps round the door.",
	"Three tanks and two valves. The glass is too thick to see through from down here.",
	"Three bells, each with its own mark. The wall has a mark of its own.",
	"There's film behind that kiln wall. I need light to reach it.",
	"Three vents, all cold but one. Three valves under them.",
	"A dock, a hopper of embers and three kiln mouths across the wall. The drone can make that flight."
]
const HALF=[
	"There's a seat under the ice. The belt's still buckled.",
	"The shutters lifted. From above I can count what's moving in each pipe.",
	"I'm behind the glass now. Every lit pane looks dark from here.",
	"That's the pilot. She's on a rescue line. Who's been calling us?",
	"Watch the wings. If I cut the light, they'll need a route to follow.",
	"The steam's on a clock. I can time the flue."
]
const AFTER=[
	"All three lamps are burning. The signal just moved uphill.",
	"Wings. Two, one, three. The scanner was picking up their body heat.",
	"That last flash came from the lamp. The other six were copying it.",
	"Senn made it out. Her distress lamp kept the brood here.",
	"They made it through. They're waiting for me at the Crown.",
	"Three mouths fed. The crown is one climb away."
]
const RECORDS=[
	"We lit the three lamps round the relief bus. All six seats were empty. The distress signal moved uphill.",
	"We set the three tanks to two, one and three. Six living heat traces inside the nursery: two above the west pipe, one above the middle, three above the east.",
	"The last window answered with no bell sounding. It was the original distress lamp. The six smaller lights were mimicking it.",
	"The kiln mirrors showed a pilot leaving on a rescue line and a lamp still flashing below. We turned the lens toward the old migration route.",
	"We opened all three vents and the brood came out through the flue. All six reached the Crown.",
	"We flew the remote through the flue and fed the three kiln mouths. The brood stirred at the crown."
]
var world
var terminals=[]
var visited={}
var flight_counts=[]
var events=[]
var finished=false

func install(w):
	world=w
	terminals=w.get_node("Map/Records").get_children()
	say("MISSION CONTROL","Cadet, we've picked up an ASTRA-4 distress call on Vulcan. Six returns. Find the crew.")
	say("MIRA","Take your drone. The signal moves every time we get a fix.")

func say(speaker,text):
	var line=VoiceLine.new()
	line.speaker=speaker
	line.text=text
	world.get_node("Gameplay/Narrator").say(line)

func tick():
	if finished:return
	for i in terminals.size():
		var t=terminals[i]
		if t.reading:return
		var dx=world.p.position.x-world.locks[i].position.x
		if dx>=-208 and dx<415 and not visited.has(i) and not world.locks[i].solved:
			visited[i]=true
			say("CADET",APPROACH[i])
	if world.locks.back().solved and world.p.position.x>world.x-1370 and not visited.has(5):
		visited[5]=true
		say("MIRA","I found Senn on a rescue manifest. She signed it eighteen years ago.")

func latched(m):
	var i=m.kind
	if m.phase==1:
		say("CADET",HALF[i])
		return
	if i==1:flight_counts=m.liquid.duplicate()
	events.append(RECORDS[i])
	say("CADET",AFTER[i])
	if i==3:
		say("SENN  /  RECOVERED FILM","When you get here, shut mine off. They can't see the stars with that thing on.")
	if i==4:
		say("MIRA","I'm tracking all six. Your drone just taught them the way out.")

func finish():
	finished=true
	world.get_node("Gameplay/Narrator").clear()
	say("CADET","Control, the beacon's off. Look out the port window.")
	say("MISSION CONTROL","Six returns. They're above the ash now. We can see them.")
	var entry="\n\n".join(events)+"\n\nWe shut down the distress signal. The six lights kept flying."
	if world.freed.size()>0:entry+=" We also opened %d of the three old roosts."%world.freed.size()
	Crew.record("v_six",entry)

func scenery(left,right):
	for i in terminals.size():
		var at=terminals[i].position
		if at.x<left-380 or at.x>right+380:continue
		if i==0:
			world.draw_texture_rect(HULL,Rect2(at-Vector2(182,134),Vector2(198,134)),false)
			world.draw_texture_rect(WING,Rect2(at+Vector2(66,-120),Vector2(92,120)),false)
		elif i==3:
			world.draw_texture_rect(POD,Rect2(at-Vector2(173,92),Vector2(100,92)),false)
		else:
			for side in [-1,1]:
				for k in 3:
					var q=at+Vector2(side*(76+k*18),-22-k*13)
					world.draw_line(q,Vector2(q.x,at.y),Color("302338"),12)
					world.draw_circle(q,5,Color("ffd783"))
