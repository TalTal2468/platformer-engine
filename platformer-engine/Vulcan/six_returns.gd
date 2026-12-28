extends RefCounted
## The ship has heard one unanswered call. The player discovers who is relaying it.
## Use the same field recorder, narrator, cadet thoughts and ship archive as Arcadia.
const COMMS=preload("res://Assets/Planet1/wreck_comms.png")
const SLATE=preload("res://Assets/Planet2/lore_slate.png")
const HULL=preload("res://Assets/Planet1/wreck_front.png")
const WING=preload("res://Assets/Planet1/wreck_wing.png")
const POD=preload("res://Assets/Planet1/secret_pod.png")
const LOGS=[
	["v_manifest","ASTRA-4  /  RELIEF FLIGHT 06","Seats fitted, six. Persons aboard, one.\n\nThe bus hangs on two springs. Your weight on a brass treadle lifts the shutter in the roof above it, and nothing else will. Fly the little drone up through the open flue, take the cold seed above the roof and bring it down to a cabin. The seeds are crossed: the east seed thaws the west row, and the west seed the east.\n\nI asked for a tug. Dispatch sent the school bus. The kids left paper stars stuck to the windows.\n\nSenn, night pilot."],
	["v_nursery","UNDER THE NURSERY WINDOW","One cup of cold water for every pair of wings. A stroke of the plunger moves two cups along the hose the drone is clamped to, no more and no less, and no tank takes more than its cap. When the middle tank reaches its third mark the shutters lift. Look through the glass from above before you divide the water: two at the west pipe, one at the middle, three at the east.\n\nWe counted them every morning. They never sat still."],
	["v_choir","GLASSWORKER'S BENCH","Touch a bell and its light stays on your wings. Strike the glass below. Where two lights meet they cancel. From behind the glass everything is reversed.\n\nEach step has its own bell: the first bell for the first answer, the second for the second, the third for the third. The wings you counted at the foundry are the wings that answer here. Leave the last window for the one who has no wings."],
	["v_lamp","ASTRA-4  /  SENN'S POCKET RECORDER","The glass over the foundry is a heliograph. The lamp throws a ray; a mirror turns it, a lens takes it. Set the two mirrors and the lens so the ray lands in the gold receiver and the film behind it takes a frame. The upper plate first, then the lower.\n\nRescue spotted my flashers. I'm going up on the winch.\n\nThere's a little thing on my sleeve. Every time my lamp blinks, she blinks back. I've put her on the sill with the others.\n\nSomeone please come back for the lamp."],
	["v_route","A CARVING BESIDE THE FLUE","Our young fly yesterday's path. We flew it for them in the light, then put out the lamps.\n\nTwo at the rafters. One beneath the lip. Three at the far end. Never take them through the fire.\n\nThe engine at the crown is the same glass turned to the sun: the source can be lifted or lowered, the lens will not turn until a cold seed has charged it, and the veil opens only under your weight."]
]
const APPROACH=[
	"The signal's coming through that ice. My weight on this treadle lifts the shutter above it.",
	"Six heat traces. The glass is too thick to see through from down here.",
	"The windows flash in the same groups as the nursery.",
	"There's film inside those two lenses. I need light behind it.",
	"The rescue lamp's still on. They're flying in circles around it."
]
const HALF=[
	"There's a seat under the ice. The belt's still buckled.",
	"The shutters lifted. From above I can count what's moving in each pipe.",
	"I'm behind the glass now. Every lit pane looks dark from here.",
	"That's the pilot. She's on a rescue line. Who's been calling us?",
	"Watch the wings. If I cut the light, they'll need a route to follow."
]
const AFTER=[
	"All six seats are empty. The signal just moved uphill.",
	"Wings. Two, one, three. The scanner was picking up their body heat.",
	"That last flash came from the lamp. The other six were copying it.",
	"Senn made it out. Her distress lamp kept the brood here.",
	"They made it through. They're waiting for me at the Crown."
]
const RECORDS=[
	"We thawed the buried relief bus. All six seats were empty. The distress signal moved when we cooled the glass.",
	"Six living heat traces inside the nursery. Two above the west pipe, one above the middle, three above the east. The drone recorded their flashes.",
	"The last window answered with no bell sounding. It was the original distress lamp. The six smaller lights were mimicking it.",
	"The heliograph showed a pilot leaving on a rescue line and a lamp still flashing below. We turned its lens toward the old migration route.",
	"We flew a path in daylight and played it back in darkness. All six reached the Crown."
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
	if world.locks[4].solved and world.p.position.x>world.x-1370 and not visited.has(5):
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
