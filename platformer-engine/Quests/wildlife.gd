class_name Wildlife
## The animals the cadet has met: what the log's WILDLIFE page says about them, and how they are drawn there. What is known
## of one is kept in Quests.flags: "seen:ray" (it has been near), "photo:ray" (LIFE ON TRITUS), "friend:jelly" (it trusts them).
## A new animal: one entry here, a picture in paint(), and Wildlife.meet("its name") where it lives.

const LIST := {
	"minnow": {"name": "MINNOWS", "where": "NEARLY EVERYWHERE", "text": "Small enough to lose behind a bubble. Every reef has its own colour of them, and far down they give up colour altogether and glow a little instead. Everything on TRITUS eats them. There are always more.",
		"friend": ""},
	"shoal": {"name": "SILVER SHOAL", "where": "THE SUNLIT SHALLOWS", "text": "Seven or eight fish that behave like one. They keep the same distance from everything, and from you most of all. Every fish follows its neighbour. Nobody has found the one that leads.",
		"friend": "Back in the coral rings, all three of them."},
	"shrimp": {"name": "RATLIA SHRIMP", "where": "THE KELP FOREST", "text": "As long as a thumb. It feels the water move, and is gone before you know that you moved it. It only glows when it's calm, so if you can see one well, you are doing it right.",
		"friend": "Three of them live in a jar on Ivo's desk now, glowing."},
	"snapjaw": {"name": "KELP HUNTER", "where": "THE KELP FOREST AND THE DIM", "text": "It patrols the same stretch all day. Before it strikes it stops, coils back and opens its jaws. That's your warning, and you only get the one. It can't turn in a lunge.",
		"friend": ""},
	"ray": {"name": "BARBTAIL RAY", "where": "UNDER THE SAND", "text": "It lies buried with only its eyes out, and wants to be left alone. Swim low over it and it bursts up, and the tail comes over its back: a warning. Stay close and it stings. Back off and it goes and hides somewhere else. The barb is for defence. It never hunts with it.",
		"friend": ""},
	"jelly": {"name": "LANTERN JELLY", "where": "WHERE IT GETS DARK", "text": "It rises and sinks with a beat of its own, lit from inside. The arms sting, and that costs air. The big ones sing in light, four notes, always in the same order. Somebody taught them.",
		"friend": "You gave them their song back. They don't sting you any more."},
	"hillback": {"name": "HILLBACK", "where": "THE QUIET SHELF, PAST THE DROP", "text": "It lies so still that a reef grows on it. It breathes twice a minute. Its shell has eleven plates, and some of them glow. Nila thinks it is older than ARRO. Nila thinks it's older than writing.",
		"friend": "It got up for you. It hadn't done that for a very long time."},
	"deep": {"name": "THE ONE IN THE DROP", "where": "BELOW 275 M, IN THE DARK", "text": "An eel as long as a ship. It keeps away from the light of the old stones. It isn't guarding the drop. It is circling, always the same way round, like somebody looking for something they have lost.",
		"friend": ""},
	"keeper": {"name": "THE KEEPER", "where": "THE HOLLOW, ON THE DEEP ROAD", "text": "It hears everything and sees very little. Sound brings it, light hurts it. The builders fed it, or were afraid of it, or both. Nila has one question about it, and it is whether you are all right.",
		"friend": ""},
	"saltplate": {"name": "SALTPLATE", "planet": "arcadia", "where": "ARCADIA, THE LAKE BY THE WRECK", "text": "As long as six of you in a row, and older than ARRO. It feels along the bottom for food with four soft whiskers, and hears you with its whole skin. Every year adds a ring to its plates. The first six are salt. There is no salt in that lake.",
		"friend": "It comes and goes through its gate now. It never once looked back, and that is how it should be."},
	"mossback": {"name": "MOSSBACK", "planet": "arcadia", "where": "ARCADIA, THE GROWN WOOD", "text": "Moss grows on it, and it doesn't seem to mind. They graze in the open and one of them always looks up. If that one looks at you, all of them do. Come any nearer and they're gone, and the smallest runs in the middle.",
		"friend": ""},
	"leafwing": {"name": "LEAFWING", "planet": "arcadia", "where": "ARCADIA, THE TREETOPS", "text": "They sit so still that you walk right into them. Then they all go up at once, every one a different way, so that nothing can decide which to chase. It works on cadets too.",
		"friend": ""},
	"barkrunner": {"name": "BARKRUNNER", "planet": "arcadia", "where": "ARCADIA, THE GREAT TRUNKS", "text": "It never runs away from a tree, it runs around it. Whatever side you are on, it is on the other one, a little higher up, looking at you past the bark.",
		"friend": ""},
	"whistler": {"name": "WHISTLER", "planet": "arcadia", "where": "ARCADIA, THE FOOTHILLS", "text": "They sit up by their burrows and keep watch in turns. One whistle, and there is nobody on the meadow. Wait, and they come up again one by one, and the smallest is always first.",
		"friend": ""},
	"craggoat": {"name": "CRAG GOAT", "planet": "arcadia", "where": "ARCADIA, THE FOOTHILLS", "text": "It stands where there is nothing to stand on, and chews. Go after it, and it takes one step to a place that is worse. It has never needed a hook.",
		"friend": ""},
	"snowcat": {"name": "MOUNTAIN CAT", "planet": "arcadia", "where": "ARCADIA, THE GORGE", "text": "You never find it, it finds you. It lies on a ledge high up with its paws crossed and watches you do something difficult. When it has seen enough it gets up and goes. It isn't afraid. It just has other plans.",
		"friend": ""},
	"fogmoth": {"name": "FOG MOTH", "planet": "arcadia", "where": "ARCADIA, THE HALL IN THE FOG", "text": "They can't see in there either. When something makes a sound, they fly to whatever answers it, and sit down on it. Only on stone. Ice is too cold for their feet, and that is worth remembering.",
		"friend": ""},
	"drifthare": {"name": "DRIFTHARE", "planet": "arcadia", "where": "ARCADIA, THE ICY RIDGES", "text": "White on white. You don't see a hare, you see two eyes and wonder. When it has had enough of you it runs three corners and dives into the snow head first. The feet stay out for a moment.",
		"friend": ""},
	"woolback": {"name": "WOOLBACK", "planet": "arcadia", "where": "ARCADIA, IN THE WHITEOUT", "text": "You feel them in the ice before you see them. As big as a house, with wool down to their knees, always one behind the other and the small one last. A storm that stops everybody else is a walk to them. They have never looked round at anyone.",
		"friend": ""},
	"crab": {"name": "LANTERN CRAB", "where": "TERRA, BY ACCIDENT", "text": "It came along from TRITUS. It eats paper, and likes warm machines. Run, and it's gone. Stand still, and it takes you for a rock, and rocks are its favourite thing in the world.",
		"friend": "Three of them run the old ticket booth in Retrania."},
}

static func knows(what: String, id: String) -> bool: return Quests.flags.has(what + ":" + id)
static func friend(id: String) -> bool: return LIST[id].friend != "" and knows("friend", id)      # (some never do)
static func befriend(id: String) -> void:
	meet(id)
	Quests.flag("friend:" + id)

## The first time the cadet comes near one.
static func meet(id: String) -> void:
	if knows("seen", id): return
	Quests.flag("seen:" + id)
	Quests.toast.emit("NEW IN THE LOG", "WILDLIFE: " + LIST[id].name, PixelUI.GOOD)

static func count() -> int: return LIST.keys().filter(func(id: String) -> bool: return knows("seen", id)).size()
## The animals of the FIELD GUIDE TO TRITUS (all but those that belong to another planet), and how many of them are met.
static func guide() -> Array: return LIST.keys().filter(func(id: String) -> bool: return not LIST[id].has("planet"))
static func met() -> int: return guide().filter(func(id: String) -> bool: return knows("seen", id)).size()

const HUNTER := preload("res://Assets/Planet2/kelp_fish_sheet.png")
const RAY := preload("res://Assets/Planet2/stingray.png")
const JELLY := preload("res://Assets/Planet2/jelly.png")
const DEEP := preload("res://Assets/Planet2/deep_head.png")
const KEEPER := preload("res://Assets/Planet2/lev_head.png")
const SHRIMP := preload("res://Quests/quest_art.png")

## One animal with its middle at `at`, k screen px to an art pixel. dark: only its shape (not met yet).
static func paint(c: CanvasItem, id: String, at: Vector2, k := 2.0, clock := 0.0, dark := false) -> void:
	var tint := Color(0.09, 0.15, 0.22) if dark else Color.WHITE
	var bob := Vector2(0, roundf(sin(clock * 1.6) * 2.0) * k * 0.5)
	match id:
		"snapjaw": sheet(c, HUNTER, Rect2(int(clock * 7.0) % 8 * 70, 0, 70, 46), at + bob, k, tint)
		"ray": sheet(c, RAY, Rect2(int(clock * 6.0) % 8 * 72, 0, 72, 48), at + bob, k, tint)
		"shrimp": sheet(c, SHRIMP, Rect2(80 + int(clock * 4.0) % 2 * 20, 0, 20, 12), at + bob, k * 2.0, tint)
		"deep": sheet(c, DEEP, Rect2(110 if fmod(clock, 5.0) > 4.0 else 0, 0, 110, 80), at + bob * 0.5, k * 0.8, tint)
		"jelly":
			for arm in 6: for i in 11: c.draw_rect(Rect2((at + bob + Vector2((arm - 2.5) * 3.6 + sin(clock * 1.6 - i * 0.35 + arm) * i * 0.3, 4.0 + i * 2.0) * k).snapped(Vector2(k, k)), Vector2(k, k * 2.0)), (Color(0.86, 0.6, 1.0, 0.8 - i * 0.06) if not dark else tint))
			sheet(c, JELLY, Rect2([0, 1, 2, 1][int(clock * 2.6) % 4] * 28, 0, 28, 20), at + bob, k, tint)
		"shoal":
			for i in 8:
				var p := at + Vector2(sin(i * 2.4) * 22.0 + sin(clock * 0.9 + i) * 3.0, cos(i * 1.7) * 10.0 + sin(clock * 1.7 + i * 2.0) * 1.5) * k
				Shoal.fish(c, p, k, tint if dark else Color8(196, 220, 234), true)
		"minnow":
			for i in 9:
				var p := (at + Vector2(sin(i * 2.9) * 24.0 + sin(clock * 0.8 + i) * 4.0, cos(i * 1.9) * 11.0 + sin(clock * 1.3 + i * 2.0) * 2.0) * k).snapped(Vector2(k, k))
				var col: Color = [Color8(230, 170, 96), Color8(240, 120, 110), Color8(120, 210, 220)][i % 3] if not dark else tint
				c.draw_rect(Rect2(p, Vector2(k * 2.0, k)), col)
				c.draw_rect(Rect2(p - Vector2(k, 0), Vector2(k, k)), col.darkened(0.3))
		"keeper": sheet(c, KEEPER, Rect2(0, 0, 112, 80), at + bob * 0.5, k * 0.8, tint)
		"hillback": Hillback.portrait(c, at + bob * 0.5, k * 0.5, clock, tint)
		"saltplate": Saltplate.whole(c, at + bob * 0.5, k, 1.0, clock * 1.6, 0.0, clock, tint, 0.6)
		"mossback": GroveLife.paint(c, 1 if fmod(clock, 6.0) > 3.6 else 0, at + Vector2(0, 20.0 * k), false, tint if not dark else Color(0.35, 0.5, 0.65), k)
		"leafwing": BirdArt.paint(c, int(clock / 5.0) % 3, 1 if fmod(clock, 5.0) > 4.0 else 0, at + Vector2(0, 7.0 * k), false, tint if not dark else Color(0.2, 0.3, 0.4), k)
		"barkrunner": GroveLife.squirrel(c, at, false, clock * 9.0 if fmod(clock, 6.0) < 3.0 else -1.0, tint, clock, k * 0.5)
		"whistler", "craggoat": HillsLife.paint(c, id, at, k, clock, tint if not dark else Color(0.2, 0.3, 0.45))
		"drifthare", "woolback": RidgeLife.paint(c, id, at, k, clock, tint if not dark else Color(0.2, 0.3, 0.45))
		"snowcat", "fogmoth": GorgeCat.paint(c, id, at, k, clock, tint if not dark else Color(0.2, 0.3, 0.45))
		"crab": Stowaway.crab(c, at + Vector2(0, 8.0 * k), k * 1.4, clock, 1.0, tint, dark)

static func sheet(c: CanvasItem, tex: Texture2D, from: Rect2, at: Vector2, k: float, tint: Color) -> void:
	if tint != Color.WHITE:                    # a shape in the dark: the picture darkened, a little lighter round it
		c.draw_texture_rect_region(tex, Rect2((at - from.size * k / 2.0).round(), from.size * k), from, Color(tint, 1.0))
		return
	c.draw_texture_rect_region(tex, Rect2((at - from.size * k / 2.0).round(), from.size * k), from)
