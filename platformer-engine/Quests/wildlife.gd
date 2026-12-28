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
		"crab": Stowaway.crab(c, at + Vector2(0, 8.0 * k), k * 1.4, clock, 1.0, tint, dark)

static func sheet(c: CanvasItem, tex: Texture2D, from: Rect2, at: Vector2, k: float, tint: Color) -> void:
	if tint != Color.WHITE:                    # a shape in the dark: the picture darkened, a little lighter round it
		c.draw_texture_rect_region(tex, Rect2((at - from.size * k / 2.0).round(), from.size * k), from, Color(tint, 1.0))
		return
	c.draw_texture_rect_region(tex, Rect2((at - from.size * k / 2.0).round(), from.size * k), from)
