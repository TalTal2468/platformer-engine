class_name ParcelOwner extends QuestConsole
## LOST ON THE LINE: anybody in the street could be the one a parcel belongs to. With a parcel in the bag, F shows it to them.
## Four of them are right; the others say so, each in their own way. Sits on a DockHand, or follows whoever of the
## Passers is closest.

const SHEET := preload("res://Assets/earth/townspeople.png")
const ROWS := ["commuter", "student", "old", "umbrella", "courier", "phone", "shopper", "child", "tea", "signal", "weld", "lash", "count", "break", "break2", "painter", "shovel", "weaver", "artist"]
## What they are called, what they say when asked, and when it isn't theirs.
const PEOPLE := {
	"commuter": ["COMMUTER", "A parcel? I've got four minutes. Show me.", "I only own things that fit in this case. Not mine."],
	"student": ["STUDENT", "Hm? Sorry, music. What is it?", "I wish. I'm still waiting for my books."],
	"old": ["OLD MAN WITH A STICK", "Something for me? Nobody writes to me any more. Let me see.", "No, no. But it was kind of you to ask."],
	"umbrella": ["SOMEBODY WITH AN UMBRELLA", "Is it going to rain in there? No? Then show me.", "Not mine. It's a nice box, though."],
	"courier": ["COURIER", "You deliver too? On foot? Respect. What have you got?", "I carry them, I never get them. Have you tried asking what the thing is *for*?"],
	"phone": ["SOMEBODY READING", "One second. One more second. All right, what?", "It isn't in my orders. So it isn't mine."],
	"shopper": ["SHOPPER", "My hands are full, love. Hold it up for me?", "Not mine. Ask the little one, everything we own is *hers* in the end."],
	"child": ["GIRL WITH A LANTERN", "Is that for *me*?", "That's boring. Is there another one?"],
	"tea": ["TEA DRINKER", "I'm on my break. It's a long one. Show me.", "No. If it had been tea, I'd have lied."],
	"signal": ["CRANE SIGNALLER", "Stand clear of the hook. Right. What is it?", "Not mine. Look at me, I haven't got a free hand till spring."],
	"weld": ["WELDER", "Don't look at the light. What have you got?", "If it doesn't melt, I've got no use for it."],
	"lash": ["LASHER", "Quick, before she rolls. What's in it?", "That won't hold a box down. Not mine."],
	"count": ["TALLY CLERK", "Is that on my list? Nothing is ever on my list.", "Let me see. No. Four hundred and six boxes, and that isn't one of them."],
	"break": ["DOCKER ON A BREAK", "Sit down, you're letting the cold in. What's that?", "Not ours. Ours would have biscuits in it."],
	"painter": ["SHIP'S PAINTER", "Up here! No, down here! What have you got for me?", "I paint a ship, friend. Have you seen the size of those letters?"],
	"shovel": ["SNOW CLEARER", "Mind the edge, it's ice. What is it?", "Has it got a handle this long? Then it isn't mine."],
	"weaver": ["WEAVER", "Come closer, my hands can't stop now. What did you bring?", "That isn't for me. Look at my loom, Cadet, and think again."],
	"artist": ["SOMEBODY PAINTING THE SEA", "Shh. The light is about to change. All right, it's changed. What is it?", "It isn't mine. I only need small things, and patience."],
}
## Close, but not theirs; and what the right ones say.
const NEARLY := {"painter:Parcel1": "Those? I'd be at the first letter till *spring*. Somebody paints very small pictures with these.",
	"artist:Parcel2": "With *that*? One stroke and there'd be no sea left. That's for somebody with a wall. Or a ship.",
	"weaver:Parcel1": "Pretty blues. But I don't paint my colours, I *tie* them.",
	"shopper:Parcel4": "Oh! That's not mine, that's *hers*. The one with the lantern. Ask her yourself, she'll like that.",
	"child:Parcel3": "Wool! Mum, can we get a sheep? No? Then it's not mine."}
const THANKS := {"painter": "My roller! I've been doing the second R with a *brush*. And yes, yes. I'm clipping on. Look. Clipped.",
	"artist": "My brushes! Look at the water. That blue was gone while you walked over here. Now I can catch the next one.",
	"weaver": "The old red! They stopped making it when I was a girl. You'll find it in this cloth long after both of us, Cadet.",
	"child": "It FLIES! Mum! Mum, the astronaut fixed my hat! Look, it's going! It's going!"}

var who := ""
var crowd: Passers
var pick := 0
var says := ""
var glad := 0.0

func _ready() -> void:
	quest = "line"
	words = "F - SHOW THE PARCELS"
	look = Look.NONE
	reach = 58.0
	prompt_height = 84.0
	wide = Vector2(800, 520)
	super()
	set_process_unhandled_input(true)

func gone() -> bool: return Quests.has(quest, "to_" + who)
func wanted() -> bool: return Quests.active(quest) and not gone() and not bag().is_empty()
func pointed() -> bool: return false
func near() -> bool: return super() and is_visible_in_tree() and not get_tree().paused
func about() -> String: return "Show them what you found. Think of what they do all day."
func advice() -> String: return "SHOW THEM A PARCEL"

## The parcels the cadet has with them.
static func bag() -> Array: return LostParcel.GOODS.keys().filter(func(k: String) -> bool: return Quests.has("line", k) and not Quests.has("line", "to_" + str(LostParcel.GOODS[k].to)))

func _process(delta: float) -> void:
	if crowd and not busy and player and wanted_at_all():
		var o := crowd.closest(player.global_position.x - crowd.global_position.x)
		if o:
			who = Passers.NAMES[o.who]
			position = Vector2(o.x, 0)
	super(delta)

func wanted_at_all() -> bool: return Quests.active(quest)

func begin() -> void:
	pick = 0
	glad = 0.0
	title = PEOPLE[who][0]
	says = PEOPLE[who][1]
	if crowd: crowd.held = crowd.closest(position.x)
	tell()

func tell() -> void:
	var have := bag()
	pick = clampi(pick, 0, maxi(have.size() - 1, 0))
	how = "" if have.is_empty() else str(LostParcel.GOODS[have[pick]].card)

func key(code: Key) -> void:
	var have := bag()
	var go := way(code).x
	if go != 0 and have.size() > 1:
		pick = posmod(pick + go, have.size())
		says = PEOPLE[who][1]
		blip(520.0)
		tell()
	elif code == KEY_F or code == KEY_ENTER or code == KEY_SPACE: give(have[pick])

func give(what: String) -> void:
	if LostParcel.GOODS[what].to == who:
		says = THANKS[who]
		won_line = "It was theirs."
		win()
		return
	says = NEARLY.get(who + ":" + what, PEOPLE[who][2])
	blip(300.0)

func dropped() -> void:
	super()
	if crowd: crowd.held = null

func close() -> void:
	dropped()
	hold(false)
	if won: Quests.collect(quest, "to_" + who)

func click(at: Vector2) -> void:
	for i in bag().size(): if slot(i).has_point(at):
		if i == pick: give(bag()[i])
		else:
			pick = i
			tell()
		return

func slot(i: int) -> Rect2: return Rect2(28 + i * 188, 282, 180, 140)

func paint() -> void:
	glad += view.get_process_delta_time() if won else 0.0
	box(Rect2(28, 60, 190, 206), Color(0.08, 0.13, 0.17))
	for i in 9: box(Rect2(28, 60 + i * 23, 190, 1), Color(0.45, 0.95, 0.85, 0.05))
	box(Rect2(28, 246, 190, 20), Color(0.14, 0.2, 0.25))
	var row := ROWS.find(who)
	var hop := roundf(absf(sin(glad * 7.0)) * 4.0) * 4.0 if won and glad < 2.4 else 0.0
	view.draw_texture_rect_region(SHEET, Rect2(31, 78 - hop, 192, 192), Rect2(int(clock * 9.0) % 8 * 48 if row < 9 else 0, row * 48, 48, 48))
	if row < 9:                                                     # (the dock hands have theirs painted on)
		var small := who == "child"
		var top := float(Explorer.VISOR.idle[int(clock * 9.0) % 8]) + 5.0
		for i in 2: box(Rect2(31 + (24.0 + i * 4.0 if small else 26.0 + i * 5.0) * 4.0, 78.0 - hop + (roundf(top * 0.75) + 10.0 if small else top) * 4.0, 8, 8 if fposmod(clock, 3.7) < 0.13 else (16 if small else 24)), Passers.EYES[row])
	box(Rect2(236, 60, 536, 206), Color(0.96, 0.95, 0.88))
	box(Rect2(224, 150, 12, 12), Color(0.96, 0.95, 0.88))
	view.draw_multiline_string(PixelUI.font(), Vector2(258, 100), says.replace("*", ""), HORIZONTAL_ALIGNMENT_LEFT, 494, 20, 6, Color8(48, 40, 62))
	var have := bag()
	for i in have.size():
		var r := slot(i)
		box(r, Color(0.09, 0.16, 0.2) if i == pick else Color(0.05, 0.09, 0.12))
		if i == pick: view.draw_rect(r, PixelUI.GOLD, false, 3.0)
		LostParcel.goods(view, have[i], Vector2(r.get_center().x, r.end.y - 16.0), 3.0)
	if not won: write(Vector2(view.size.x - 330, view.size.y - 16), "A / D  CHOOSE    F  GIVE", 20, PixelUI.TEAL)

func _draw() -> void: pass
