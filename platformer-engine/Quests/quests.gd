extends Node
## Autoload: Quests. The quest log, experience (XP) and the cadet's rank.
##
## MAIN quests are the story: they follow along by themselves. SIDE quests are given by the people in People.WHO (Mira and
## Ivo aboard the ship and in Retrania, one more in every city of TERRA) and handed in to them. Puzzles are the main way to get XP; quests, records and secrets help.
## Quests pay two kinds of coins: upgrade coins (the shops) and style coins (the ship's fittings, only looks).
##
## A NEW SIDE QUEST is one more entry in LIST. What a step can be:
##   "read": the title of a log somewhere (LoreTerminal). One that was read before the quest counts too.
##   "find": how many things of this quest to find: QuestThing nodes in a planet, with this quest's name.
##   "flag": something in the story, see watch().
##   "secret": one of TRITUS's hidden places (SeaSecret), by its name. Found before the quest counts too.
## "needs": quests to finish first; "rank": the rank it takes; "after": a planet to have landed on, if it isn't `planet`.
## "hint": what the giver says when asked again. A word between two * is shown in gold.
## "ask" makes the giver ask a question before it is done: the answer has to be worked out from what was found.

signal changed
signal toast(title: String, line: String, tint: Color)

const RANKS := [["CADET", 0], ["SCOUT", 120], ["SURVEYOR", 300], ["PATHFINDER", 540], ["SPECIALIST", 880], ["LIEUTENANT", 1300], ["COMMANDER", 1800], ["CAPTAIN", 2400]]
const RANK_COINS := 6
const HIDDEN := "res://tritus.tscn:Map/"      # where TRITUS's hidden places are kept, in GameState.taken
const PUZZLE_XP := 25
const PUZZLE_STYLE := 2          # style coins, for the wardrobe
const RECORD_XP := 10
const SECRET_XP := 5
## Every puzzle that gives XP when it is solved: its class, what tells that it is, and its name.
const PUZZLES := {
	"TotemPuzzle": ["solved", "THE THREE STONES"], "TimePuzzle": ["solved", "THE HOURS"], "StormCanyon": ["calmed", "THE STORM CANYON"],
	"MiningRig": ["online", "RIG M-7"], "ChimeGate": ["solved", "THE CHIME GATE"], "SnowField": ["called", "THE BURIED PAD"],
	"TideChamber": ["solved", "THE TIDE CHAMBER"], "SignalLock": ["state", "THE SIGNAL TOWERS"], "LanternRoom": ["solved", "THE LANTERNS"],
	"FloodedWard": ["done", "THE FLOODED WARD"], "PumpHall": ["solved", "THE PUMP HALL"], "FloatYard": ["done", "THE FLOATING YARD"],
	"RingVault": ["taken", "THE RING VAULT"], "CoreValves": ["taken", "THE CORE VALVES"], "JetRun": ["taken", "THE JETS"],
	"MarkSafe": ["taken", "THE MARKED SAFE"], "Cradle": ["solved", "THE FIRST SHORE"], "TideLocks": ["done", "THE TIDE LOCKS"],
}
const LIST := {
	# ---- the story
	"arcadia": {"kind": "main", "title": "A WORLD WITH WEATHER", "planet": "arcadia", "xp": 100, "coins": 10, "style": 4,
		"text": "Somebody gave ARCADIA its rain. Find out who, and find a way off it again.",
		"steps": [{"text": "FIND A WAY DOWN INTO THE CAVES", "flag": "arcadia_caves"}, {"text": "GET RIG M-7 RUNNING", "flag": "arcadia_rig"},
			{"text": "CLEAR THE PAD ON THE SUMMIT", "flag": "arcadia_pad"}, {"text": "LEAVE ARCADIA", "flag": "arcadia_done"}]},
	"grove": {"kind": "main", "title": "THE GROWN WOOD", "planet": "arcadia", "opens": "arcadia", "xp": 100, "coins": 20, "style": 6,
		"text": "A stream that wasn't there before runs to ARCADIA's storm canyon, over a rock with a gap in it. Something green shines behind the water.",
		"steps": [{"text": "GO BEHIND THE NEW FALLS AT THE STORM CANYON", "flag": "grove_in"}, {"text": "WAKE THE HOLLOW TREE", "flag": "grove_hollow"}, {"text": "OPEN THE HEART OF THE WOOD", "flag": "grove_heart"}]},
	"climb": {"kind": "main", "title": "THE MOUNTAIN EXPEDITION", "planet": "arcadia", "opens": "grove", "xp": 150, "coins": 20, "style": 10,
		"text": "The stars in the bowl drew an open door, and it has to stand somewhere. Above the falls the builders cut a warning into a stone. Behind it the hills only go one way: up.",
		"locked": "There is a mountain behind the falls that nobody has climbed. Nobody goes up there alone, without the right gear, and without having seen worse. *Get ready first.*",
		"locks": [{"text": "BRING THE HEAT CORE OUT OF THE GROWN WOOD", "done": "grove", "say": "I'm not done in the wood behind the stream.", "where": "THE GROWN WOOD, ON ARCADIA"},
			{"text": "FINISH A WORLD OF WATER", "done": "tritus", "say": "Nobody goes up there as a beginner. Command wants TRITUS finished first.", "where": "THE STORY ON TRITUS"},
			{"text": "GET THE HEATING WORKS RUNNING", "done": "gears", "say": "I need climbing gear. Astrid knows about that... and Astrid's heating works stand still.", "where": "FROZEN GEARS, A QUEST FROM ASTRID. HAND IT IN, TOO"},
			{"text": "PICK UP THE CLIMBING GEAR", "flag": "gear_got", "say": "Astrid has the climbing gear for me, in Nordhavn. I'm not going up without it.", "where": "FROM ASTRID IN NORDHAVN, IN PERSON, AFTER FROZEN GEARS"},
			{"text": "JOIN THE STARS THAT GO OUT", "done": "blink", "found": true, "say": "That bowl of water by the dial... I should look into that first.", "where": "THE WORLD THAT BLINKS, A QUEST FROM ILLARI"},
			{"text": "EARN THE HOOK SUIT", "suit": "hook", "say": "Those cliffs need a grappling hook. I haven't earned the Hook Suit yet.", "where": ""}],
		"steps": [{"text": "GO UP PAST THE WARNING STONE, ABOVE THE FALLS", "flag": "climb_in"}, {"text": "CROSS THE FOOTHILLS", "flag": "climb_hills"}, {"text": "CLIMB THE FIRST WALL", "flag": "climb_wall"},
			{"text": "GO DOWN INTO THE GORGE", "flag": "climb_gorge_in"}, {"text": "FIND A WAY THROUGH THE GORGE", "flag": "climb_gap"},
			{"text": "TELL ASTRID ABOUT THE GAP, ON THE FIELD RADIO", "flag": "gap_called"}, {"text": "FETCH THE CHARGES FROM ASTRID IN NORDHAVN", "flag": "gap_charges"},
			{"text": "MEASURE THE SNOW AT THE THREE STAKES BY THE GAP", "flag": "gap_snow"}, {"text": "CALL ASTRID AGAIN FROM THE GAP", "flag": "gap_astrid"},
			{"text": "FILL THE GAP WITH SNOW, AND CROSS IT", "flag": "climb_gorge"}, {"text": "GO UP THE ROPE, TO THE ICY RIDGES", "flag": "climb_ridges_in"},
			{"text": "CROSS THE FIELD OF CREVASSES", "flag": "climb_field"}, {"text": "GET DOWN TO THE FOOT OF THE SHELF", "flag": "climb_slide"}, {"text": "CLIMB THE ICE SHELF", "flag": "climb_shelf"}, {"text": "CROSS THE LAST RIDGE", "flag": "climb_ridges"},
			{"text": "GO UP THE ROPE, INTO THE CLOUDS", "flag": "climb_sky_in"},
			{"text": "BUILD A WAY OUT OF ICE ON THE POLES", "flag": "climb_rime"}, {"text": "LOOK AT THE MELTING BRIDGE", "flag": "climb_melts"},
			{"text": "TELL ILLARI ABOUT THE ICE, ON THE FIELD RADIO", "flag": "shade_called"}, {"text": "SOLVE ILLARI'S LIGHT BOARD IN ALTO CUSCO", "flag": "shade_board"},
			{"text": "TALK TO ILLARI IN ALTO CUSCO", "flag": "shade_cord"}, {"text": "CALL ILLARI AGAIN FROM THE BRIDGE", "flag": "shade_illari"},
			{"text": "SHADE THE BRIDGE, MORNING AND EVENING", "flag": "climb_shade"}, {"text": "CROSS THE CORNICE", "flag": "climb_notes"}, {"text": "GET UP THE CLIFF", "flag": "climb_cat"}, {"text": "OPEN THE DOOR IN THE MOUNTAIN", "flag": "climb_door"},
			{"text": "IT GOES ON INSIDE THE MOUNTAIN. NOT TODAY", "flag": "climb_inside"}]},
	"tritus": {"kind": "main", "title": "A WORLD OF WATER", "planet": "tritus", "xp": 120, "coins": 15, "style": 6,
		"text": "The builders kept something down here. Find their laboratory, and what they locked away.",
		"steps": [{"text": "FIND THE OLD LABORATORY", "flag": "tritus_lab"}, {"text": "REACH THE MOORING BELOW IT", "flag": "tritus_mooring"},
			{"text": "LEAVE TRITUS", "flag": "tritus_done"}]},
	# ---- on the side
	"spare": {"kind": "side", "from": "mira", "title": "SPARE PARTS", "planet": "arcadia", "xp": 40, "coins": 8, "style": 3,
		"text": "The star drive runs on ember crystal, and I'm down to my last piece. ARCADIA's caves have it. A pick shatters it, so take my hand drill. Stop the needle in the green, three times, and it comes out whole.",
		"hint": "The first one is plain drilling. The second gets *hot*: wait between strokes until it has cooled. The third *hangs*: watch where the small stones land, and push the cart *there* before the last stroke.",
		"steps": [{"text": "DRILL OUT EMBER CRYSTAL IN THE CAVES", "find": 3}],
		"thanks": "Not one crack in them! You've got steadier hands than I have. Keep the drill's trick in mind: slow is fast."},
	"signals": {"kind": "side", "from": "ivo", "title": "LAST SIGNALS", "planet": "arcadia", "xp": 60, "coins": 10, "style": 4,
		"text": "ASTRA-4 left three beacons on ARCADIA. They still send, very faintly: one in the forest, one by a lake, one high in the peaks. Match your receiver to the wave and the words will come out of the noise.",
		"steps": [{"text": "TUNE IN TO ASTRA-4'S BEACONS", "find": 3}],
		"thanks": "Rain that keeps time. Somebody counting. And that last one... eleven? I've seen something counted to eleven before, or I'm about to. If you ever hear it, write down what it says."},
	"number07": {"kind": "side", "from": "mira", "title": "NUMBER 07", "planet": "arcadia", "rank": 1, "xp": 50, "coins": 8, "style": 4,
		"text": "I keep ARRO's launch lists. The drop pods go 05, 06, 08. When I ask about the gap, people change the subject. The old tracks point at ARCADIA: a green hill, far back the way nobody walks. Would you look?",
		"steps": [{"text": "FIND THE POD'S FLIGHT RECORDER", "read": "ARRO // DROP POD 07 // FLIGHT RECORDER"}, {"text": "FIND WHAT THE PILOT LEFT BEHIND", "read": "CRACKED HELMET"}],
		"thanks": "Cadet 07. That's you. That's your number. So either the list is wrong, or somebody made it wrong. I won't write this down anywhere. Not yet."},
	"shrimp": {"kind": "side", "from": "ivo", "title": "RATLIA SHRIMP", "planet": "tritus", "xp": 50, "coins": 8, "style": 4,
		"text": "Something small lives in the kelp forests on TRITUS: ratlia shrimp. I need three, alive. They feel the water move, so rush at one and it's gone. Drift in, let it calm down, then use the jar.",
		"steps": [{"text": "CATCH RATLIA SHRIMP IN THE KELP", "find": 3}],
		"thanks": "Look at them glow! They only light up when they feel safe. The builders filled a whole sea, and they still remembered to make something this small."},
	"day31": {"kind": "side", "from": "ivo", "title": "DAY 31", "planet": "", "after": "tritus", "rank": 1, "xp": 80, "coins": 12, "style": 6,
		"text": "Two of ASTRA-4's logs carry the same date: day 31. One is from ARCADIA's caves. The other lies under a flag on TRITUS. Same ship, same day, two worlds. Read both, look at the names, and tell me how.",
		"steps": [{"text": "READ THE MINER'S LOG IN ARCADIA'S CAVES", "read": "ASTRA-4 // FIELD TABLET // MINER OKONJO"}, {"text": "READ THE LOG UNDER THE FLAG ON TRITUS", "read": "ASTRA-4 LOG"}],
		"ask": "Okonjo and Vex are in the caves on day 31. Osei is out on the sea on day 31. So how was ASTRA-4 on two worlds at once?",
		"answers": ["ONE OF THE DATES IS WRONG", "THE CREW SPLIT UP", "IT'S A DAY'S FLIGHT BETWEEN THEM"], "right": 1,
		"wrong": "I thought so too, at first. But look at the names again. Is anyone on both worlds?",
		"thanks": "Yes. No name is on both lists. Half of them stayed to dig, and half went on ahead to listen. And after day 31, neither half ever wrote again."},
	# ---- TERRA
	"line": {"kind": "side", "from": "wen", "title": "LOST ON THE LINE", "planet": "earth", "xp": 40, "coins": 10, "style": 4,
		"text": "Four parcels fell off my trains, one in each of the other cities. Alto Cusco: up on the stone terraces. Cape Meridian: at the end of the pier. Nordhavn: on the lighthouse rock. Solhara: on somebody's roof. The rain has taken the *labels* off. So look inside, and work out who each one *belongs* to.",
		"steps": [{"text": "FIND A PARCEL IN EACH OTHER CITY", "find": 4, "of": "Parcel"}, {"text": "GIVE EACH ONE TO ITS OWNER", "find": 4, "of": "to_"}],
		"hint": "All four live on the line. Not the shops, they get theirs by drone. Look at the people *out in the open*, at what they do and what they wear. Two of the parcels have to do with *paint*, so mind which is which.",
		"thanks": "Four out of four, and not one dent. The timetable thanks you. So do four people who've been ringing me all week."},
	"oldline": {"kind": "side", "from": "wen", "title": "THE OLD LINE", "planet": "earth", "needs": ["line"], "xp": 60, "coins": 10, "style": 4,
		"text": "Under this street is the line my grandmother drove. The last train never left: the power died with it standing at the platform. The way down is right behind me. Turn the old rails until the current gets through, and give it one more evening.",
		"steps": [{"text": "GO DOWN INTO THE OLD LINE", "flag": "oldline"}, {"text": "BRING THE POWER BACK", "find": 1}],
		"thanks": "I felt it through my boots. The lamps are on down there, aren't they? She always said that train was only running late."},
	"signs": {"kind": "side", "from": "illari", "title": "THREE OLD SIGNS", "planet": "earth", "rank": 1, "xp": 80, "coins": 12, "style": 5,
		"text": "ARCADIA isn't the only place with their signs. There is one in a hollow high in this mountain. There is one under the quay in Nordhavn, and one under a house in Solhara. Each has marks on it, and each *hides* them in its own way. Count them for me.",
		"steps": [{"text": "COUNT THE MARKS UNDER THREE CITIES", "find": 3}],
		"hint": "The builders wrote with *light*. My stone up here is blank at noon, and I've never climbed up to it at *breakfast*. In Nordhavn look down, not up. In Solhara let the *wind* do the digging.",
		"ask": "Two and three here. Five in Nordhavn. Seven in Solhara. They were counting something, and the last stone is blank. What number belongs on it?",
		"dial": 11,
		"wrong": "Hm. Two, three, five, seven. Each of them can only be shared out by one, or by itself. Yours can't be next.",
		"thanks": "Eleven. Of course. My grandfather had a rule: never count past ten out loud at night. He couldn't say why. I'm going to go on keeping it."},
	"sunroom": {"kind": "side", "from": "illari", "title": "THE ROOM OF MIRRORS", "planet": "arcadia", "xp": 60, "coins": 10, "style": 4,
		"text": "We watched the sky through holes in the rock. They did it better. On ARCADIA, in the forest past the storm canyon, stands an arch that leads down to a room of mirrors. Turn the sunlight until it reaches the lens, and tell me what it shows.",
		"steps": [{"text": "FIND THE ARCH IN ARCADIA'S FOREST", "flag": "sunroom"}, {"text": "BRING THE LIGHT TO THE LENS", "find": 1}],
		"thanks": "A small yellow star, with eight worlds round it. And the third one marked. Cadet, that's us. They had us on their wall."},
	"fuel": {"kind": "side", "from": "marisol", "title": "FILL HER UP", "planet": "earth", "xp": 40, "coins": 8, "style": 3,
		"text": "The gauge on the fuel stand is dead and the next launch won't wait. She needs exactly four. I've got tanks for eight, five and three, and that's all. Pour until one of them holds four. It's right there on the pier.",
		"steps": [{"text": "MEASURE OUT EXACTLY 4 ON THE PIER", "find": 1}],
		"thanks": "Did you see her go? You did that. You and a bit of subtraction."},
	"capsules": {"kind": "side", "from": "marisol", "title": "LOST CAPSULES", "planet": "tritus", "xp": 60, "coins": 10, "style": 4,
		"text": "We dropped three supply capsules on TRITUS before you flew. All three sank. I've put a sonar in your suit: it pings faster the closer you get, and turns gold when you're nearly on top of one. Look along the seabed, from the shallows to the dim. Finding them is half of it. Getting them *up* is the other half.",
		"hint": "Air swells as it rises, so a lifting bag gets quicker and quicker: let some *out* on the way. In the forest, use the *current*. And if something lives on top of one, give it something else to *listen* to.",
		"steps": [{"text": "SEND THREE CAPSULES UP", "find": 3}],
		"thanks": "All three! One has bite marks on it. I'm going to pretend I didn't see how big they are."},
	"cold": {"kind": "side", "from": "astrid", "title": "COLD STORE", "planet": "earth", "xp": 70, "coins": 12, "style": 5,
		"text": "My cold store froze over, floor and all, with three crates in the wrong places. Push one and it slides till it hits something. The cranes still work, so do it from the desks. Get each crate to stop on its hatch.",
		"steps": [{"text": "GO INTO THE COLD STORE", "flag": "cold"}, {"text": "SLIDE THE CRATES ONTO THEIR HATCHES", "find": 3}],
		"thanks": "Three crates, no broken toes. That beats my whole night shift. Go and warm your hands."},
	"photos": {"kind": "side", "from": "astrid", "title": "POSTCARDS", "planet": "earth", "xp": 50, "coins": 8, "style": 6,
		"text": "My sister works on the moon and misses the weather. I've had cameras put up: here on the quay for the northern lights, on the terraces of Alto Cusco for dawn, and on a roof in Solhara for dusk. Take her three good ones.",
		"steps": [{"text": "TAKE A PICTURE IN THREE CITIES", "find": 3}],
		"thanks": "Oh, these are lovely. She'll cry, and then she'll say it's the moon dust. Thank you, Cadet."},
	"feathers": {"kind": "side", "from": "samir", "title": "AS THE FALCON FLIES", "planet": "arcadia", "xp": 60, "coins": 10, "style": 5,
		"text": "Noor drops a feather wherever she has flown well. There is one in the sand below the city, one on the pier at Cape Meridian, and one in ARCADIA's forest: she went with a survey team. Touch it, and follow her trail before it fades.",
		"steps": [{"text": "FLY NOOR'S THREE TRAILS", "find": 3}],
		"thanks": "She watched you, you know. From somewhere. She's decided that you're slow, but that you may stay."},
	"birds": {"kind": "side", "from": "nila", "title": "THE BIRDS NOBODY SEES", "planet": "arcadia", "xp": 70, "coins": 12, "style": 5,
		"text": "I've listened to all your recordings from ARCADIA. There are *birds* in every one of them. And in all your pictures, not a single bird! They hide, Cadet. They sing half a tune and wait. I think they only come out for somebody who knows how it *goes on*.",
		"steps": [{"text": "FINISH THE SONGS OF THREE HIDDEN BIRDS", "find": 3}, {"text": "ANSWER THE OLD ONE, UP BEFORE THE CANYON", "flag": "oldbird"}],
		"hint": "Stand still in the first forest and listen. There's one by the *biggest tree on the first hills*, one *before the giant tree*, one *after the gorge*. Every song has a rule. Whistle the rest of it.",
		"thanks": "Four! Four kinds, and one of them has been sitting there pretending to be a *tree*. They let you see them, Cadet. Do you know how long I've waited to write that down?"},
	"film": {"kind": "side", "from": "samir", "title": "NOOR'S SHADOW", "planet": "arcadia", "xp": 80, "coins": 14, "style": 6,
		"text": "ASTRA-4 left *cameras* standing about on ARCADIA, with the film still in them. Each shows only the line of the hills. My grandmother found her wells that way: you hold up the picture and walk until the *hills agree with it*. Noor went with the survey team again. She'll know when you're standing right.",
		"steps": [{"text": "STAND WHERE ASTRA-4 STOOD, THREE TIMES", "find": 3}],
		"hint": "The tripods are at the *end of the first forest*, *after the canyon*, and *down by the lake*. Watch the near trees last: far hills hardly move when you walk, near ones do. If nothing ever fits, perhaps the film is in *the wrong way round*.",
		"thanks": "A falcon's shadow. In a picture that is older than Noor, on a planet with no falcons. Don't tell her. She's impossible enough already."},
	"yard": {"kind": "side", "from": "wen", "title": "OFF THE TIMETABLE", "planet": "arcadia", "xp": 80, "coins": 14, "style": 6,
		"text": "I've read ASTRA-4's mining log. Under ARCADIA there's a *sorting yard* with carts that drive themselves, and on the last page it says: \"Crashed again. Nobody can write a timetable for one track.\" *Nobody!* That is an insult to my whole family, Cadet. Go down there and write one.",
		"steps": [{"text": "FIND THE SORTING YARD, IN THE CAVES", "flag": "yard"}, {"text": "BRING BOTH SHIFTS IN WITHOUT A CRASH", "find": 2}],
		"hint": "The way in is a *timber gate in the caves*, not far in. On the timetable, the *same colour* must never stand twice in the same column. Start with the cart that has the longest stay on the bridge.",
		"thanks": "Seven carts, one track, no scratches. I'm sending a copy of your timetable to every driver on the line. I've underlined your name. Twice."},
	"blink": {"kind": "side", "from": "illari", "title": "THE WORLD THAT BLINKS", "planet": "arcadia", "rank": 1, "xp": 80, "coins": 14, "style": 6,
		"text": "My grandfather said ARCADIA *blinks*. Everyone laughed: planets don't blink, and stars only twinkle. But by the builders' dial there's a *bowl of water*, and I think it's there to look at the sky in. Turn the dial to *night*, look into the bowl, and find the stars that go out.",
		"steps": [{"text": "JOIN THE STARS THAT GO OUT, IN THE BOWL BY THE DIAL", "find": 1}],
		"hint": "The dial and the bowl are *after the canyon*, on the way to the falls. A star that only gets dim is just a star. The right ones go out *one after the other*, always in the same order.",
		"ask": "Eleven stars, and one line through them. Something goes past them, always the same way round. So what did the line draw, Cadet?",
		"answers": ["A CROWN", "AN OPEN DOOR", "A SHIP"], "right": 1,
		"wrong": "Hm. Two straight sides, round at the top. And one line inside it that leans. Think of your own house.",
		"thanks": "A door. He always drew one on the last page of his notebooks. We thought he meant that he wanted to go home."},
	"lastday": {"kind": "side", "from": "ivo", "title": "THE LAST DAY", "planet": "arcadia", "rank": 1, "xp": 90, "coins": 14, "style": 6,
		"text": "Four of ASTRA-4 stayed behind on ARCADIA: *Hale*, *Okonjo*, *Vex* and *Mori*. By their wreck stands a crew locker, and it only opens for somebody who knows how their *last day* went. They left notes that day. Find them, and work out who was where, and with what.",
		"steps": [{"text": "FIND THE FOUR TORN NOTES", "find": 4}, {"text": "OPEN THE CREW LOCKER AT THE WRECK", "flag": "lastday"}],
		"hint": "Two of the notes are *near the wreck*: one above the beach, one beside a chair. Two are *in the caves*, where a lamp still burns. H is Hale, and O is Okonjo. What nobody else has left belongs to the last one.",
		"thanks": "I've played it nine times. There's the knocking, then a door. Then Mori says \"Oh. It's you.\" And Mori doesn't sound afraid, Cadet. Mori sounds *glad*."},
	"gears": {"kind": "side", "from": "astrid", "title": "FROZEN GEARS", "planet": "arcadia", "rank": 2, "xp": 100, "coins": 16, "style": 6,
		"text": "Up on ARCADIA's peaks, before the slope where the snow comes down, ASTRA-4 built a *heating works*. I know the type: we had one on the quay. It's not broken, it's *frozen*. Get it running and there'll be one more warm place up there. But mind the water. Melt one part, and it runs down and freezes the next.",
		"steps": [{"text": "GET ASTRA-4'S HEATING WORKS RUNNING, ON THE PEAKS", "find": 1}],
		"hint": "It stands *between the second shelter and the avalanche slope*. The blue arrows show where the water goes *next*. Water that runs into the *fire* comes up as steam and freezes the big gear, so leave the big gear until nothing more will run into the fire.",
		"thanks": "Ha! Listen to it! That's the sound of my childhood. Every winter, five in the morning. I hated it. Leave the line open a moment longer, will you?"},
	"warm": {"kind": "side", "from": "mira", "title": "KEEP IT WARM", "planet": "arcadia", "needs": ["grove"], "xp": 120, "coins": 18, "style": 8,
		"text": "Your scans show an ASTRA-4 *core drill* in that wood, standing on the Trunks. It isn't broken. Its burner needs something hot that *stays* hot, and out there that's *sap*. There's a tap in the Hollow, and I've had a pan put next to it. It's an open pan, Cadet. So walk like it.",
		"steps": [{"text": "CARRY HOT SAP FROM THE HOLLOW BACK TO THE CORE DRILL IN THE TRUNKS", "flag": "coredrill"}, {"text": "LOOK AT THE CORE IT BROUGHT UP", "find": 1}],
		"hint": "The tap is *left of the rising sap*, the drill stands *where the Trunks begin*. Don't drop far: slide down the walls, and land on every pillar. The wind in the *Break* cools it twice as fast, but two old *roots* there still run warm. Six drops have to arrive.",
		"ask": "ASTRA-4 cored forty trees, and wrote: *that isn't a forest, that's a date*. You've had the last core under the glass, from the bark to the heart. So what's wrong with it?",
		"answers": ["THE RINGS GET WIDER TOWARDS THE BARK", "THE RINGS STOP LONG BEFORE THE BARK", "THERE IS A RING MISSING IN THE MIDDLE"], "right": 1,
		"wrong": "Hm. No, I've got your picture here. Start at the bark and go *in*. What comes first?",
		"thanks": "So they all grew in step, and then they all stopped in step. Trees don't *stop*, Cadet. Machines do. When they're *finished*."},
	"eleventh": {"kind": "side", "from": "samir", "title": "THE ELEVENTH", "planet": "arcadia", "needs": ["grove"], "xp": 120, "coins": 18, "style": 8,
		"text": "I counted the animals in your pictures of that wood. Three by the way in, five and two under the great tree. *Ten*. But everything there comes in elevens, no? One of them has left the others, and an animal leaves its herd for a reason. Read the ground, Cadet. Look for the one that *limps*.",
		"steps": [{"text": "READ THE PRINTS ON THE FLOOR OF THE WOOD", "find": 3, "of": "Prints"}, {"text": "COME NEAR TO THE ELEVENTH, AND STAND STILL", "find": 1, "of": "Eleventh"}],
		"hint": "The first prints are *on the Floor, past the high caps*. Three deep ones, then one that drags. When you've found it: move while it *grazes*, a little at a time, and be a stone when its head comes up. If it runs, step back. It will come out again. And never touch it.",
		"thanks": "Beside the young tree. The one nobody planted, and the one that can't keep up. No, I wouldn't bring it back to the others either. Noor sat very still while you told me that."},
	"lights": {"kind": "side", "from": "astrid", "title": "LIGHTS TO STEER BY", "planet": "arcadia", "needs": ["grove"], "xp": 130, "coins": 20, "style": 10,
		"text": "There are three *harbour lights* missing from our stores, signed out to ASTRA-4. What does anybody want with harbour lights in a *forest*? But I know how one uses them. A light like that is *white* along one line only. Beside it, it's red or green. Where two of them are white, the lines *cross*. And that's where you look.",
		"steps": [{"text": "FLY THE SEED, AND FIND THE THREE PLACES WHERE TWO LIGHTS ARE WHITE", "find": 3}],
		"hint": "They stand over *the long flight*. Watch the three colours while you fly. In the *middle* of the way the wind blows out up high and back down low, so you can go round and round there, like a ship waiting for its pilot. Fold the threads to go slower. *Two white*, then *F*.",
		"thanks": "Okonjo's mother ran this harbour before me. She left a light burning on the quay every night, and never said for whom. I'll write *lent* in the book. Not *lost*."},
	"salt": {"kind": "side", "from": "nila", "title": "THE SALT IN ITS BONES", "planet": "arcadia", "after": "tritus", "xp": 130, "coins": 20, "style": 10,
		"text": "Something is stirring up *mud* in ARCADIA's lake, by ASTRA-4's wreck. Nothing we know there is big enough. Find it for me, but *slowly*. If it has plates on its back, they'll have rings, one for every year, just like a tree. A fish's whole life is written in there, Cadet.",
		"steps": [{"text": "FOLLOW THE MUD IN THE LAKE BY THE WRECK", "flag": "salt_met"}, {"text": "SWIM SLOWLY, AND READ ITS PLATES", "flag": "salt_read"}, {"text": "TRITUS: FIND THE SPRING WITH ITS BEAT", "flag": "salt_spring"}, {"text": "PLAY THE BEAT AT THE GATE IN THE LAKE", "flag": "salt_gate"}],
		"hint": "In the lake, don't rush at it. Its plates say *wide, narrow, narrow, wide, wide, narrow*. On TRITUS there are three old springs: in the *shallows*, in the *kelp*, and in the *Dim*. A wide year is a *long* beat. And there is a *stone gate* at the far end of the lake that nobody has ever seen open.",
		"ask": "Its first six years are TRITUS's salt. All the others are ARCADIA's sweet water. So how did a fish get from one world to another?",
		"answers": ["THE LAKE USED TO BE A SEA", "THE BUILDERS CARRIED IT", "ASTRA-4 BROUGHT IT ALONG"], "right": 1,
		"wrong": "Hm. But the rings start on TRITUS, and it's far older than ASTRA-4. Think of what you saw next to its *spring*.",
		"thanks": "Three cradles, the size of an egg. They moved to a new world and took a *fish* with them, and they built it a sea so it wouldn't miss its own. Whoever they were, Cadet... I think I'd have liked them."},
	"engine": {"kind": "side", "from": "samir", "title": "WARM SAND", "planet": "earth", "rank": 2, "needs": ["signs"], "xp": 120, "coins": 20, "style": 8,
		"text": "The big dune is warm at night. The wind has uncovered an arch in it, and something down there hums. Noor won't go near. It asks questions, and I don't know the answers. I think ASTRA-4 did. Look at what they left on ARCADIA and TRITUS.",
		"steps": [{"text": "GO IN UNDER THE WARM SAND", "flag": "engine"}, {"text": "ANSWER THE ENGINE", "find": 1}],
		"thanks": "It counted to ten, and stopped? And now it's waiting. Then please, Cadet. Whatever it is waiting for, don't let it be you who says the next number."},
	# ---- TRITUS: its animals, and the places they lead to
	"guide": {"kind": "side", "from": "nila", "title": "LIFE ON TRITUS", "planet": "tritus", "xp": 80, "coins": 12, "style": 6,
		"text": "I'm writing the first book about this planet, and I've got no pictures. Five animals, please, and not just floating there. I want to see them *do* something. Get close, wait for the moment, then take it. Whatever you learn goes in your log, under *wildlife*.",
		"steps": [{"text": "PHOTOGRAPH FIVE ANIMALS AT THE RIGHT MOMENT", "find": 5}],
		"hint": "A kelp hunter with its *jaws open*. A ray with its *tail up*. A jelly at the *top* of its rise, a shoal that *hasn't noticed* you, and the big one in the drop, from as far off as you like.",
		"thanks": "This one's blurry because you were swimming for your life, isn't it? It's my favourite. It's going on the cover."},
	"fieldguide": {"kind": "side", "from": "nila", "title": "THE FIELD GUIDE", "planet": "tritus", "needs": ["guide"], "xp": 90, "coins": 20, "style": 15,
		"text": "It's printed! The first *field guide* to TRITUS, and the first copy is yours. It's the *wildlife* pages in your log. Ten animals, and I've only drawn shapes for the ones nobody has met. Go and meet them all, and then it's a finished book.",
		"steps": [{"text": "MEET EVERY ANIMAL IN THE FIELD GUIDE", "wild": true}],
		"hint": "Look under *wildlife* in your log. Every shape has a line that says *where it lives*. One of them got as far as Earth. Ask *Wen* about that one.",
		"thanks": "Ten out of ten. I've put your name on the cover next to mine. Yours is *first*. I just write things down. You went and looked."},
	"soft": {"kind": "side", "from": "nila", "title": "SOFT LIGHTS", "planet": "tritus", "xp": 60, "coins": 10, "style": 5,
		"text": "The lantern jellies aren't lamps. They *sing*, and they do it in light: up, down, left and right. Three big ones keep to themselves. One floats high in the kelp, one halfway down, one where it gets dark. Let it show you its song, then give it back. It wants to know somebody is listening.",
		"steps": [{"text": "LEARN A SONG FROM EACH BIG JELLY", "find": 3}],
		"hint": "The first is above the *flat-topped rock* in the kelp. The second is over the *stone arch*. The third is out where the *Dim* begins. Watch first, then answer with W, A, S and D.",
		"thanks": "You answered them. Nobody has ever answered them! They won't sting you now, I'm nearly sure of it. And did you notice? It's not three songs. It's *three verses of one*."},
	"organ": {"kind": "side", "from": "ivo", "title": "THE TIDE ORGAN", "planet": "tritus", "needs": ["soft"], "xp": 90, "coins": 14, "style": 6,
		"text": "Those songs have the builders' counting in them. The jellies were *taught*, Cadet. And ever since you sang, there's an echo coming from the sand under the *great stone arch*. Something has opened there. Take the three songs down, and play them in the right order.",
		"steps": [{"text": "GO DOWN UNDER THE STONE ARCH", "flag": "organ"}, {"text": "PLAY THE THREE SONGS IN ORDER", "find": 1}],
		"hint": "Under the *stone arch*, where the kelp ends. Your suit has kept the songs. All you need is the *order*, and I'd bet it's written down there somewhere.",
		"thanks": "So that's what they're for. Not lamps, not pets. A choir, so that the sea would never be silent. I think whoever made it was *afraid* of the silence."},
	"splinter": {"kind": "side", "from": "nila", "title": "THE SPLINTER", "planet": "tritus", "xp": 60, "coins": 10, "style": 5,
		"text": "There's a ray by the old wreck that won't go under the sand any more. It has *cable* wound round its tail. That's ASTRA-4's cable, so it's ours to put right. Go gently. Pull only while it breathes *out*, and let go the moment it tenses.",
		"steps": [{"text": "FREE THE RAY BY THE WRECK", "find": 1}, {"text": "FOLLOW IT, NOT TOO CLOSE", "flag": "nursery"}],
		"hint": "Just past the *ASTRA-4 wreck*, where the bottom starts to fall away. Hold F to pull. Let go when it turns *red*. Once it's free it *bolts*. Follow it east, over the drop: it slows down when you *keep your distance*. Fill up on air first.",
		"thanks": "A nursery, out past the drop! It didn't take you there, you know. It was running *home*, and you were polite enough to stay back. It won't remember you, and that's how it should be. They're *wild*. So mind the tails, same as always."},
	"herd": {"kind": "side", "from": "marisol", "title": "LOST SHOALS", "planet": "tritus", "xp": 60, "coins": 10, "style": 4,
		"text": "A storm pulled three *silver shoals* off the reef, and they can't find the way home. You can't carry a shoal. But fish always swim *away* from you, don't they? So get on the far side of them, and push. They live in the old coral rings.",
		"steps": [{"text": "DRIVE THREE SHOALS INTO THE CORAL RINGS", "find": 3}],
		"hint": "Slow is better. Come at them from *behind*, with the ring in front of them. Rush, and they'll scatter.",
		"thanks": "Three for three! I've met ranchers who'd pay for hands like that. It looks like a reef again."},
	"giant": {"kind": "side", "from": "nila", "title": "THE HILL THAT BREATHES", "planet": "tritus", "needs": ["splinter", "herd"], "xp": 100, "coins": 16, "style": 8,
		"text": "Out past the drop there's a quiet shelf with one hill on it. I've had an instrument on that hill for a week. Cadet, the hill *breathes*. Twice a minute. Something has grown over it, hard as armour. Get that off, gently. Then stand back.",
		"steps": [{"text": "CLEAR THE GROWTH OFF THE HILL", "flag": "hillback"}, {"text": "SEE WHAT IT WAS LYING ON", "flag": "hatch"}, {"text": "LIGHT THE PLATES THAT GLOW ON ITS SHELL", "find": 1}],
		"hint": "Swim *over* the drop, not into it, and keep going east. Stay high. If a door down there wants a pattern, look up: it's *swimming around* above you.",
		"thanks": "It had been lying on that door for longer than there have been people. It only got up because it decided that you may go in. I'm calling them *hillbacks*. You can name the next one."},
	"eggs": {"kind": "side", "from": "nila", "title": "SMALL HILLS", "planet": "tritus", "needs": ["giant"], "xp": 80, "coins": 12, "style": 6,
		"text": "The hillback had eggs, and the current took *three* of them. They have to stay warm, and this sea is cold. Carry one at a time, and stop at the *vents* to warm it up. If it gets too cold it goes to sleep, and drifts back to where it lay. The nest is on the shelf, where the hill was.",
		"steps": [{"text": "BRING THREE EGGS TO THE NEST, WARM", "find": 3}],
		"hint": "One lies in the *kelp*, one near the *stone arch*, one down in the *Dim*. Go from vent to vent. There's a new one on the shelf, right by the nest.",
		"thanks": "Three small hills! They'll be big ones in about nine hundred years. Somebody will land on that shelf, and wonder why the ground is breathing."},
	"night": {"kind": "side", "from": "illari", "title": "THE ROAD AT NIGHT", "planet": "tritus", "rank": 1, "xp": 60, "coins": 10, "style": 5,
		"text": "My grandfather's oldest story is about *a sea that keeps a road, and only shows it at night*. He can't have meant our sea. When it's dark on TRITUS, look for a light on the sand, a little east of the flag. Touch it, and another will wake. Be at the end of the road before dawn.",
		"steps": [{"text": "FOLLOW THE LIGHTS BEFORE DAWN", "find": 1}, {"text": "GO THROUGH THE DOOR AT THE END", "flag": "bones"}],
		"hint": "Only when it's *dark*. You can sleep at the radio buoy until then. The first light is on the sand *east of the flag*.",
		"thanks": "Eleven lights? He would never say how many. He'd tell the story, count as far as ten, and then look out of the window."},
	"bones": {"kind": "side", "from": "ivo", "title": "THE LONG BONES", "planet": "tritus", "needs": ["night"], "xp": 70, "coins": 12, "style": 5,
		"text": "You found bones? How long? *How* long? Go back for me, Cadet. Look at the teeth, the ribs, the sand, and whatever is lying around it. I want to know what killed it, and I don't want a guess.",
		"steps": [{"text": "LOOK CLOSELY AT THE BONES", "find": 4}],
		"hint": "The door at the *end of the night road* stays open for you now, day or night. There are *four* things worth looking at.",
		"ask": "So. Not one rib is broken. No tooth marks. Its own teeth are worn down to nothing, and somebody raked the sand and set lamps along it. What killed the biggest thing in the sea?",
		"answers": ["THE ONE IN THE DROP", "THE BUILDERS", "NOTHING. IT GREW OLD"], "right": 2,
		"wrong": "Then where are the marks? Something that big doesn't go without a fight. Unless there wasn't one.",
		"thanks": "Yes. It got old, and they sat with it. They could have made another one in an afternoon, Cadet. They put out lamps instead. That's the first thing I've learned about them that I *like*."},
	"hollows": {"kind": "side", "from": "marisol", "title": "HOLLOW PLACES", "planet": "tritus", "xp": 60, "coins": 12, "style": 5,
		"text": "Divers trade secrets in riddles. It's tradition, don't ask. I've got *six* about the open sea on TRITUS, off a chart that ASTRA-4 left behind. Each one is a hollow somebody could hide in. Find all six, and I'll tell you who drew it.",
		"steps": [{"text": "UNDER A FLAG THAT NOBODY SALUTES", "secret": "SecretNeedle"}, {"text": "IN A STONE THAT SOMETHING SLEPT IN", "secret": "SecretBoulder"}, {"text": "A SHIP THAT HAS FORGOTTEN THE SKY", "secret": "SecretAstra4"},
			{"text": "BEHIND CORAL THAT BREAKS FOR THE FAST", "secret": "SecretReef"}, {"text": "A POCKET IN A STONE MUSHROOM", "secret": "SecretShelf"}, {"text": "WHERE THE CURRENT MINDS THE DOOR", "secret": "SecretDim"}],
		"hint": "Look for a small *green light* that blinks where no light should be. They're in order: the further down the list, the *deeper* you go.",
		"thanks": "All six! The chart is signed *Osei*. It says: for whoever comes next. That's you, by the way."},
	"walls": {"kind": "side", "from": "ivo", "title": "BEHIND THEIR WALLS", "planet": "tritus", "needs": ["hollows"], "xp": 80, "coins": 14, "style": 6,
		"text": "The builders hid things too. From *each other*. There are six places in and under their laboratory that are on none of their plans. I only know because the walls are the wrong thickness. Go and see what they didn't want to share.",
		"steps": [{"text": "UP A CHIMNEY WITH NO FIRE BELOW IT", "secret": "SecretRoof"}, {"text": "UNDER THE FLOOR OF THE FIRST HALL", "secret": "SecretHall"}, {"text": "UNDER THE WARD, HIDDEN FROM THE OTHERS", "secret": "SecretWard"},
			{"text": "BELOW THE QUAY, WHERE NOBODY LOOKS", "secret": "SecretYard"}, {"text": "BEHIND THE WALL OF HER FRONT DOOR", "secret": "SecretThroat"}, {"text": "WHERE ONE OF THEM STAYED TO THE END", "secret": "SecretWorks"}],
		"hint": "Lift the *grates*. Knock on what looks thinner than the rest. And one of them is at the bottom of the *drop*, so take your time.",
		"thanks": "Somebody living under the floor. Something kept from the others. One who stayed to the end. They weren't one mind, Cadet. They were *people*. They argued."},
	"crab": {"kind": "side", "from": "wen", "title": "THE STOWAWAY", "planet": "earth", "after": "tritus", "xp": 40, "coins": 10, "style": 5,
		"text": "Something small rode home in your boots from TRITUS, and now it's on my trains. It has been seen in *Retrania*, *Nordhavn* and *Solhara*. It glows, and it has eaten a timetable. Chase it, and it hides. Find out what it *wants*, and it comes by itself.",
		"steps": [{"text": "COAX THE LANTERN CRAB OUT IN THREE CITIES", "find": 3}],
		"hint": "In Retrania it sits under the *warmest* lantern, and they're all on one cable. In Nordhavn it jumps when the *horn* blows, always the same round: be at the next box *just in time*, too early and it sees you. In Solhara it only walks in the *shade*. And whatever you do, *stand still* at the end.",
		"thanks": "Three? There were *three* of them? I've been blaming one crab for everything. They can have the old ticket booth. It's warm, and nobody needs tickets."},
}

var xp := 0
var state := {}            # side quests: "active" or "done". Main ones are here only once they are done
var found := {}            # quest -> the names of its things that were found
var read := {}             # the logs that were read, by title
var flags := {}            # how far the story has come
var paid := {}             # what has given XP already
var tracked := ""          # the quest shown on the screen
var air := ""                # the planet the cadet can call home from ("": none): quests can be handed in over it
var hail := false          # the cadet has been told about the log
var scene: Node            # the level being watched
var watched := []          # [puzzle, property, key]
var wait := 0.0

func _ready() -> void:
	Crew.changed.connect(records)
	changed.connect(unlock)
	add_child(preload("res://Quests/quest_log.gd").new())

func ids(kind: String) -> Array: return LIST.keys().filter(func(id: String) -> bool: return LIST[id].kind == kind)

# ---------------------------------------------------------------- how a quest stands
func done(id: String) -> bool: return state.get(id, "") == "done"
func active(id: String) -> bool:
	if not LIST.has(id): return false                # (something that belongs to no quest)
	if LIST[id].kind == "main": return not done(id) and GameState.planets_reached.has(LIST[id].planet) and (not LIST[id].has("opens") or done(LIST[id].opens)) and not locked(id)
	return state.get(id, "") == "active"

## A part of the story that stands in the log with what it still takes ("locks").
func locked(id: String) -> bool:
	var q: Dictionary = LIST[id]
	return q.has("locks") and not done(id) and done(q.opens) and GameState.planets_reached.has(q.planet) and not q.locks.all(lock_ok)
func lock_ok(l: Dictionary) -> bool:
	if l.has("suit"): return Suits.open(l.suit)
	if l.has("flag"): return flags.has(l.flag)
	return done(l.done) or (l.get("found", false) and not found.get(l.done, []).is_empty())
func lock_where(l: Dictionary) -> String: return "%s: %d OF %d XP" % [RANKS[Suits.rank_of(l.suit)][0], mini(xp, RANKS[Suits.rank_of(l.suit)][1]), RANKS[Suits.rank_of(l.suit)][1]] if l.has("suit") else l.where
func unlock() -> void:
	for id: String in ids("main"):
		if LIST[id].has("locks") and active(id) and not flags.has("open_" + id):
			flags["open_" + id] = true
			toast.emit("UNLOCKED: " + LIST[id].title, LIST[id].steps[0].text, PixelUI.GOLD)
## Astrid keeps the climbing gear for whoever got the heating works running, and hands it over in person.
func gear_waits() -> bool: return done("gears") and not flags.has("gear_got")
## What Astrid has to say about the gap in the gorge, here and now ("" for nothing): "call", "charges" or "come". See SnowGap.
func gap_talk(radio: bool) -> String:
	if not flags.has("climb_gap") or flags.has("gap_astrid"): return ""
	if radio and not flags.has("gap_called"): return "call"
	if not radio and flags.has("gap_called") and not flags.has("gap_charges"): return "charges"
	return "come" if radio and flags.has("gap_charges") and flags.has("gap_snow") and scene != null and scene.scene_file_path == "res://gorge.tscn" else ""

## The same for Illari and the ice that melts: "call", "board", "cord" or "come". See ColdShade.
func shade_talk(radio: bool) -> String:
	if not flags.has("climb_melts") or flags.has("shade_illari"): return ""
	if radio and not flags.has("shade_called"): return "call"
	if not radio and flags.has("shade_called") and not flags.has("shade_cord"): return "cord" if flags.has("shade_board") else "board"
	return "come" if radio and flags.has("shade_cord") and scene != null and scene.scene_file_path == "res://summit.tscn" else ""

## Can be taken on now.
func offered(id: String) -> bool:
	var q: Dictionary = LIST[id]
	var planet: String = q.get("after", q.planet)
	return q.kind == "side" and not state.has(id) and rank() >= int(q.get("rank", 0)) \
		and (planet == "earth" or GameState.planets_reached.has(planet)) and q.get("needs", []).all(done)

## [how much is done, of how much] of one step.
func step(id: String, i: int) -> Array:
	var s: Dictionary = LIST[id].steps[i]
	if s.has("find"): return [mini(found.get(id, []).filter(func(k: String) -> bool: return k.begins_with(s.get("of", ""))).size(), int(s.find)), int(s.find)]
	if s.has("secret"): return [int(done(id) or GameState.taken.has(HIDDEN + str(s.secret))), 1]
	if s.has("wild"): return [Wildlife.guide().size() if done(id) else Wildlife.met(), Wildlife.guide().size()]
	return [int(done(id) or (read.has(s.read) if s.has("read") else flags.has(s.flag))), 1]

## [done, of how much] of all of it.
func progress(id: String) -> Array:
	var out := [0, 0]
	for i in LIST[id].steps.size():
		var s := step(id, i)
		out[0] += s[0]
		out[1] += s[1]
	return out

func ready_to_hand_in(id: String) -> bool:
	if LIST[id].kind != "side" or not active(id): return false
	for i in LIST[id].steps.size():
		var s := step(id, i)
		if s[0] < s[1]: return false
	return true

## What to do now, in a few words.
func next(id: String) -> String:
	for i in LIST[id].steps.size():
		var s := step(id, i)
		if s[0] < s[1]: return LIST[id].steps[i].text + ("  %d/%d" % s if s[1] > 1 else "")
	if LIST[id].kind != "side": return ""
	var who: String = LIST[id].from
	if air != "" and who in on_the_air(): return "CALL %s FROM THE %s" % [People.name_of(who), "RADIO BUOY" if air == "tritus" else "FIELD RADIO"]
	return "GO BACK TO " + People.name_of(who) + (", " + People.home_of(who) if People.WHO[who].has("first") else "")

func of_person(who: String) -> Array: return ids("side").filter(func(id: String) -> bool: return LIST[id].from == who)
## The sign over a giver's head: "!" something new, "?" something to hand in.
func badge(who: String) -> String:
	var mine := of_person(who)
	if who == "astrid" and (gear_waits() and air == "" or gap_talk(air != "") != ""): return "!"
	if who == "illari" and shade_talk(air != "") not in ["", "board"]: return "!"
	if mine.any(ready_to_hand_in): return "?"
	return "!" if mine.any(offered) else ""

# ---------------------------------------------------------------- what happens to it
func accept(id: String) -> bool:
	if not offered(id): return false
	state[id] = "active"
	tracked = id
	changed.emit()
	return true

func track(id: String) -> void:
	tracked = "" if tracked == id else id
	changed.emit()

func finish(id: String) -> bool:
	if done(id) or (LIST[id].kind == "side" and not ready_to_hand_in(id)): return false
	var q: Dictionary = LIST[id]
	state[id] = "done"
	if tracked == id:
		tracked = ""
		for other: String in ids("side"): if tracked == "" and active(other): tracked = other
	GameState.add_coins(q.coins)
	GameState.add_style(q.style)
	toast.emit("QUEST DONE", "%s   +%d COINS   +%d STYLE" % [q.title, q.coins, q.style], PixelUI.GOLD)
	earn("quest:" + id, q.xp, "")
	if id == "gears": toast.emit("ASTRID HAS SOMETHING FOR YOU", "PICK IT UP IN NORDHAVN, IN PERSON", PixelUI.TEAL)
	changed.emit()
	return true

func reward(id: String) -> String: return "%d XP     %d UPGRADE COINS     %d STYLE COINS" % [LIST[id].xp, LIST[id].coins, LIST[id].style]

## Who answers the radio (RadioBuoy, FieldRadio): those who have work on that planet, and on ARCADIA everybody the cadet knows.
func on_the_air() -> Array:
	var out := []
	if air == "": return out
	for id: String in ids("side"): if LIST[id].planet == air and LIST[id].from not in out: out.append(LIST[id].from)
	if shade_talk(true) != "" and "illari" not in out: out.append("illari")
	if air == "arcadia": for who: String in People.WHO: if who not in out and Crew.met.has(who): out.append(who)
	return out

## A thing of a quest was picked up, tuned in to, caught.
func collect(id: String, key: String) -> void:
	if not active(id) or has(id, key): return
	found[id] = found.get(id, []) + [key]
	news(id)

func has(id: String, key: String) -> bool: return key in found.get(id, [])

## A log was read (LoreTerminal).
func saw(title: String) -> void:
	if read.has(title): return
	read[title] = true
	for id: String in ids("side"):
		if active(id) and LIST[id].steps.any(func(s: Dictionary) -> bool: return s.get("read", "") == title): news(id)
	changed.emit()

func news(id: String) -> void:
	toast.emit(LIST[id].title, next(id), PixelUI.GOLD if ready_to_hand_in(id) else PixelUI.TEAL)
	changed.emit()

# ---------------------------------------------------------------- experience and rank
func rank() -> int:
	var r := 0
	while r + 1 < RANKS.size() and xp >= RANKS[r + 1][1]: r += 1
	return r

func rank_name() -> String: return RANKS[rank()][0]

## XP for something, once and never again.
func earn(key: String, amount: int, why: String) -> void:
	if paid.has(key): return
	paid[key] = true
	var before := rank()
	xp += amount
	if why != "": toast.emit("+%d XP" % amount, why, PixelUI.TEAL)
	for r in range(before + 1, rank() + 1):
		GameState.add_coins(RANK_COINS)
		toast.emit("NEW RANK: " + RANKS[r][0], "+%d COINS" % RANK_COINS, PixelUI.GOLD)
		if not Suits.earned_before(r): toast.emit("NEW SUIT: " + Suits.name_of(Suits.ids()[r]), "PUT IT ON AT A WARDROBE, ON THE SHIP OR IN CAPE MERIDIAN", PixelUI.TEAL)
	changed.emit()

## A puzzle that isn't in PUZZLES (the cities' courses) says so itself.
func solved(node: Node, title: String) -> void:
	var key := "puzzle:" + GameState.take_key(node)
	if paid.has(key): return
	GameState.add_style(PUZZLE_STYLE)
	earn(key, PUZZLE_XP, title + "   +%d STYLE" % PUZZLE_STYLE)
func secret(node: Node) -> void:
	earn("secret:" + GameState.take_key(node), SECRET_XP, "SECRET FOUND")
	for id: String in ids("side"):
		if active(id) and LIST[id].steps.any(func(s: Dictionary) -> bool: return s.get("secret", "") == node.name): news(id)

func records() -> void:
	for row: Array in Crew.EVIDENCE: if Crew.archive.has(row[0]): earn("record:" + row[0], RECORD_XP, "RECORD: " + row[1])

func flag(id: String) -> void:
	if flags.has(id): return
	flags[id] = true
	for q: String in ids("side"): if active(q) and LIST[q].steps.any(func(s: Dictionary) -> bool: return s.get("flag", "") == id): news(q)
	changed.emit()

# ---------------------------------------------------------------- watching the level: nothing in it has to know about quests
func _process(delta: float) -> void:
	wait -= delta
	if wait > 0.0: return
	wait = 0.4
	for planet: String in ["arcadia", "tritus"]:
		if not GameState.planets_done.has(planet): continue
		for s: Dictionary in LIST[planet].steps: flag(s.flag)
		if not done(planet): finish(planet)
	var now := get_tree().current_scene
	if now != scene: look_round(now)
	if scene != null: watch()

func look_round(now: Node) -> void:
	scene = now
	air = {"res://tritus.tscn": "tritus", "res://planet_1.tscn": "arcadia", "res://grove.tscn": "arcadia", "res://hills.tscn": "arcadia", "res://gorge.tscn": "arcadia", "res://ridges.tscn": "arcadia", "res://summit.tscn": "arcadia"}.get(now.scene_file_path, "") if now != null else ""
	watched.clear()
	if now == null: return
	var todo: Array[Node] = [now]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		var kind := PuzzleEye.name_of(n) if n is Node2D else ""
		if PUZZLES.has(kind): watched.append([n, PUZZLES[kind][0], PUZZLES[kind][1]])

func watch() -> void:
	for i in range(watched.size() - 1, -1, -1):
		var w: Array = watched[i]
		if not is_instance_valid(w[0]):
			watched.remove_at(i)
			continue
		var v: Variant = w[0].get(w[1])
		if (int(v) == SignalLock.OPEN) if w[1] == "state" else v == true:
			watched.remove_at(i)
			solved(w[0], "SOLVED: " + w[2])
			if w[2] == "RIG M-7": flag("arcadia_rig")
			if w[2] == "THE BURIED PAD": flag("arcadia_pad")
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not player.can_move: return
	var at := player.global_position
	match scene.scene_file_path:
		"res://planet_1.tscn":
			if at.x > 31500.0 and at.x < 43700.0: flag("arcadia_caves")
		"res://tritus.tscn":
			if at.x > 11400.0: flag("tritus_lab")
			if at.x > 24300.0: flag("tritus_mooring")

# ---------------------------------------------------------------- kept on disk by Progress
func pack() -> Dictionary:
	return {"xp": xp, "state": state, "found": found, "read": read.keys(), "flags": flags.keys(), "paid": paid.keys(), "tracked": tracked, "hail": hail}

func unpack(d: Dictionary) -> void:
	xp = maxi(int(d.get("xp", 0)), 0)
	state.clear()
	found.clear()
	var was := Progress.as_dict(d.get("state"))
	for id: String in was: if LIST.has(id): state[id] = str(was[id])       # a quest that no longer exists is dropped
	var things := Progress.as_dict(d.get("found"))
	for id: String in things: if LIST.has(id) and things[id] is Array: found[id] = things[id]
	read = Progress.as_set(d.get("read"))
	flags = Progress.as_set(d.get("flags"))
	paid = Progress.as_set(d.get("paid"))
	tracked = str(d.get("tracked", ""))
	if not LIST.has(tracked): tracked = ""
	hail = d.get("hail", false) == true
	scene = null
	changed.emit()
