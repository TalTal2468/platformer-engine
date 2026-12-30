class_name People
## Everyone one can talk to: Mira and Ivo (their own words are in crew_panel.gd), and one person in each city of TERRA.
## They are put in a level with crew_station.gd (role: their name here) and drawn by Explorer. Their quests: Quests.LIST.
##   first: what they say when they meet the cadet; chat: what they say after that, one after another
##   arcadia: what they say over the field radio there; first_call: if that is how they meet the cadet
##   ask: what one can ask them about: [topic, answer]. A word between two * is shown in gold.

const WHO := {
	"mira": {"name": "MIRA", "job": "FLIGHT ENGINEER", "home": "YOUR SHIP",
		"arcadia": ["There you are! I can see the storm over your canyon from up here. Don't race it. Watch what it *hits*, and stand somewhere else.", "If your pack sparks, that's the storm. If it rattles, that's me. I was in a hurry."],
		"ask": [["THE SHIP", "She's older than she looks, and faster than ARRO thinks. I took the limiter out in spring. You didn't hear that from me, and *please* don't let go of the stick in a turn."], ["DRONES", "Two can fly with you: your main one does his work and answers X, your support one only does his work. Swap them any time with *J*."], ["SHOPS", "Every shop on the bullet line sells something different. Suits in Cape Meridian, tools in Nordhavn. Ride it to the end."], ["YOU", "My mother fixed trains, her mother fixed boats. I wanted something that goes *further away*. Now I spend all day making sure that it comes back."]]},
	"ivo": {"name": "IVO", "job": "FIELD ANALYST", "home": "YOUR SHIP",
		"arcadia": ["I can hear the wind behind you. Everything the builders left on ARCADIA is about *weather* and *time*. I think they were practising.", "If you find one of their dials, don't ask what time it is. Ask what time it *wants*."],
		"ask": [["THE BUILDERS", "They counted in elevens, they wrote on stone, and they made whole worlds. And then nothing. No war, no ruin. They simply *put things away*, like people leaving a house."], ["ASTRA-4", "They flew before you did. ARRO says the ship was lost. I've read all their logs. They don't sound lost. They sound *busy*."], ["YOU", "I was a librarian. Then a stone with writing on it came in, and nobody could tell me which shelf it belonged on. I'm still looking for that shelf."]]},
	"wen": {"name": "WEN", "job": "KEEPER OF THE BULLET LINE", "home": "RETRANIA",
		"arcadia": ["A call from another planet, and it's on time. If something there moves by itself, Cadet, it has a timetable. Stand still, and *count*.", "The night driver's trick: never run for the platform you see. Walk to the one that's *coming*."],
		"first": "Mind the gap, Cadet. I'm Wen. Every train between the five cities runs because I say so, and most of them are on time.",
		"chat": ["Tourists always photograph the trains. Nobody photographs the timetable. The timetable is the beautiful part.",
			"If a train hums a little flat, it's going to rain. Don't tell the engineers I said so."],
		"ask": [["THE LINE", "Five cities, one line, eleven minutes end to end. The old line took all night. People *slept* on it. I almost miss that."], ["RETRANIA", "They tore the old quarter down and built it again, three hundred metres higher. My tea house is on floor ninety. The tea is the same. That's how I know it's still the same city."], ["YOU", "My grandmother drove the night train. I used to stand on the platform in my pyjamas and salute. She always blew the whistle *twice*."]]},
	"illari": {"name": "ILLARI", "job": "SKY WATCHER", "home": "ALTO CUSCO",
		"first_call": "Somebody is calling from ARCADIA! I'm *Illari*, in Alto Cusco. My family has watched this sky for four hundred years, and this is the first time it has called us.",
		"arcadia": ["Is the sun up where you are? The builders trusted light more than doors. If a way is shut, look for what the *light* should be touching.", "My grandfather said ARCADIA blinks. I said planets don't blink. Turn their dial, look at the sky, and tell me which of us was right."],
		"first": "You're the one who came back from ARCADIA. I'm Illari. My family has watched this sky for four hundred years, and it has never done anything by accident.",
		"chat": ["Look up when the wind drops. That's when the condor comes.",
			"The old ones left us stories about visitors who counted everything. Nobody ever says what they were counting."],
		"ask": [["THE SKY", "It isn't the bright ones you watch, it's the *dark* between them. We have names for the dark places. The llama, the toad, the one who waits."], ["THE CITY", "The stones are cut so close that a knife won't go between them. We say our people did it. *Mostly*, we did."], ["YOU", "I had a place at a big observatory, with a chair. I came home after a year. You can't *hear* anything through a telescope."]]},
	"marisol": {"name": "MARISOL", "job": "DIVE CHIEF", "home": "CAPE MERIDIAN",
		"arcadia": ["Lakes, on a dry planet? If the water starts to squeeze, that's the lake telling you to come up. *Deep Fins*, or turn round. Don't argue with a lake.", "Somebody dug those pools. Nobody digs that deep for nothing. I'd look at the *bottom*, once I had the fins for it."],
		"first": "Hey, you're dripping on my pier! Good sign. I'm Marisol. I teach astronauts to swim and swimmers to be astronauts. Same job, really.",
		"chat": ["They lift off from out there twice a day. I still stop and look, every single time.",
			"I hear TRITUS has no beach at all. A whole planet of sea and nowhere to put a towel."],
		"ask": [["DIVING", "Rule one: slow is calm, calm is air, and *air is everything*. There is no rule two. By then you're breathing properly and you've stopped asking."], ["NILA", "Best eyes on this coast. Can't swim a length. She once told me a fish was sad, and it *was*. I don't know how she does it."], ["YOU", "I had a seat on a launch once. Broke my ear the week before, on a dive. I watched it go from this pier. So now I make sure that *you lot* come back up."]]},
	"astrid": {"name": "ASTRID", "job": "HARBOUR MASTER", "home": "NORDHAVN",
		"arcadia": ["Going up the peaks? Then go from one *warm* place to the next, and never past the last one. That's how we cross the ice here.", "Old ice with a crack in it isn't a wall. It's a door that hasn't been knocked on yet."],
		"first": "Astrid. Harbour master. If it floats, hovers or freezes in Nordhavn, it goes through me. You're not carrying fish, are you?",
		"chat": ["The lights in the sky are best when it's dark and you've stopped looking for them.",
			"That lighthouse has been out twice in a hundred years. Both times somebody was very sorry."],
		"ask": [["THE HARBOUR", "Forty ships a day, and most of them have nobody aboard. I wave anyway. One of them *flashed its lights back* last winter. I've told nobody."], ["THE COLD", "The ice keeps everything. Ships, letters, bad ideas. You only have to wait for it to give them back."], ["YOU", "My sister went to the moon and I went to the dock. We fight about who's further from home. *I* say it's her. She says it's whoever isn't in the kitchen."]]},
	"samir": {"name": "SAMIR", "job": "FALCONER", "home": "SOLHARA",
		"arcadia": ["Noor heard your voice and put her head on one side. She likes heights. If you're going up, don't look for the top. Look for the next *perch*.", "A falcon never fights a gust. She holds on, lets it go by, and moves in the *quiet* after it."],
		"first": "Softly, please, she's only just settled. I'm Samir, and this is Noor. She's the fastest thing in Solhara, and she knows it.",
		"chat": ["Noor won't land on the big dune. No bird will. The sand is warm there, even at night.",
			"The sun tower makes enough light for the whole city. Noor mostly uses it to look at herself."],
		"ask": [["NOOR", "She's nine. She's had three offers from the racing club, and bitten every one of them. A falcon doesn't chase. She decides where you're *going* to be, and gets there first."], ["SOLHARA", "Glass and shade, that's the whole city. The old houses knew about shade, too. They just didn't *charge* for it."], ["YOU", "I repaired sun mirrors for eleven years. One day there was a chick in the frame, all beak. I carried her down in my hat. I *never went back up*."]]},
	"nila": {"name": "NILA", "job": "SEA BIOLOGIST", "home": "CAPE MERIDIAN",
		"arcadia": ["Wait, are those *birds*? I can hear birds! What do they look like? ... What do you mean, you haven't *seen* one?", "There are little fish in the gorge, aren't there? A dry planet, and somebody remembered the fish. Would you count the fins for me? No? Fine."],
		"first": "Oh! You're the one with the boots full of alien sand. Please don't shake them out. I'm *Nila*. I study the animals on TRITUS, which so far means I ask you what they look like.",
		"chat": ["Anything move? Anything new? Anything move that shouldn't have?", "I've been listening to forty hours of bubbles. One of them was *different*.", "Marisol says I should get some sun. I said I'm getting some sea."],
		"ask": [["TRITUS", "A whole planet of water, and we've met *nine* kinds of animal. Nine! Our seas have a million. Either the rest are hiding, or somebody only made what they needed."],
			["THE ANIMALS", "People ask me which one is dangerous. All of them, a little. But they all tell you *before* they do anything. Jaws, tail, light. You only have to look."],
			["YOU", "I failed my swimming test twice. Marisol passed me the third time because I'd named all the fish in the tank. I can't go down there. You can. So look *closely*, all right?"]]},
}

static func known(id: String) -> bool: return WHO.has(id) or Keepers.is_one(id)
## Everything about them: somebody of WHO, or behind a counter (Keepers).
static func card(id: String) -> Dictionary: return WHO[id] if WHO.has(id) else Keepers.card(id)
static func name_of(id: String) -> String: return card(id).name if known(id) else id.to_upper()
static func home_of(id: String) -> String: return WHO[id].home if WHO.has(id) else ""
