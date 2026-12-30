class_name Goods
## What only the merchant sells: nine sets, each a skin for one suit and a hat, a visor trim and a paint for any of them;
## single treasures (ALONE), legendary unless they say otherwise; and skins for the drones (DRONES, how they
## look: DroneSkins). A drone skin is bought for one drone, and only that one wears it: "drone:koi@finch".
## Everything in a set goes by the set's name ("skin:spartan", "hat:spartan"). How it looks: SkinArt, StyleArt, SuitArt.

enum {COMMON, RARE, EPIC, LEGENDARY, MYTHIC}
const TIERS := ["COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC"]
const COLORS := [Color("9aa8c4"), Color("4aa8ff"), Color("b978ff"), Color("ffc94a"), Color("ff6a9c")]
const KINDS := ["skin", "hat", "trim", "paint"]
const KIND_NAMES := {"skin": "SKIN", "hat": "HAT", "trim": "VISOR TRIM", "paint": "PAINT", "face": "FACE", "eyes": "EYE LIGHT", "drone": "DRONE SKIN"}
## In style coins, for what belongs to an epic and to a legendary skin; and how rare each is.
const PRICE := {EPIC: {"skin": 28, "hat": 10, "trim": 9, "paint": 6}, LEGENDARY: {"skin": 60, "hat": 20, "trim": 18, "paint": 12}, MYTHIC: {"skin": 120, "hat": 32, "trim": 30, "paint": 20}}
const RANK := {EPIC: {"skin": EPIC, "hat": RARE, "trim": RARE, "paint": COMMON}, LEGENDARY: {"skin": LEGENDARY, "hat": EPIC, "trim": EPIC, "paint": RARE}, MYTHIC: {"skin": MYTHIC, "hat": LEGENDARY, "trim": LEGENDARY, "paint": EPIC}}
const ALL := ["skin", "hat", "trim", "paint", "face", "drone"]
const ALONE := {
	"hat": {"everflame": ["EVERFLAME", "Doesn't burn you. Burns everything else a little."], "smallworld": ["SMALL WORLD", "It has weather. Be kind to it."], "orbit": ["STAR CIRCLE", "Five of them. They were six."],
		"ram": ["RAM'S HORNS", "Shed, not taken. The ram is fine.", RARE], "snowdrift": ["SNOWDRIFT", "You stood still too long.", COMMON],
		"icicles": ["CROWN OF ICICLES", "One falls off now and then. It grows back."], "hare": ["STOWAWAY HARE", "It got on in ARCADIA. It hasn't got off.", EPIC],
		"cloudsea": ["SEA OF CLOUDS", "Two peaks, one sun, and a day every nine seconds."], "sail": ["LITTLE SAIL", "Cut from a tent. Catches every breeze.", RARE]},
	"trim": {"storm": ["STORM RING", "Caught over ARCADIA, on a bad day."], "comet": ["COMET RING", "It comes round every two seconds."], "aurora": ["AURORA RING", "Nordhavn wants it back."],
		"echo": ["ECHO RING", "It calls. Something answers.", EPIC], "rope": ["CLIMBING ROPE", "Holds one cadet. Tested once.", COMMON],
		"paws": ["CAT'S WAY", "Round and round. It knows where the ice holds.", RARE],
		"daylight": ["DAYLIGHT RING", "The sun goes round it. So does the night.", EPIC]},
	"face": {"galaxy": ["GALAXY EYES", "They turn. Don't look too long."], "blaze": ["BLAZING EYES", "For the last puzzle, not the first."], "jackpot": ["JACKPOT", "Nobody knows what comes up. Not even you."],
		"goat": ["GOAT EYES", "They saw you before you saw them.", RARE],
		"whiteout": ["WHITEOUT", "It snows in there. Yes, inside.", EPIC],
		"sunmoon": ["SUN AND MOON", "They take turns. They have never met.", EPIC]}}
const ALONE_PRICE := {COMMON: 6, RARE: 14, EPIC: 24, LEGENDARY: 40}
const DRONES := {
	"northwind": ["NORTH WIND", RARE, "Cold to the touch. Good to have in Solhara."], "blossom": ["BLOSSOM", RARE, "It likes you. It shows."], "oldgrowth": ["OLD GROWTH", RARE, "Something in the forest looked back."],
	"koi": ["KOI", EPIC, "Swims in air. No two have the same patches."], "cloudlet": ["LITTLE CLOUD", EPIC, "It rains when it's happy. It's always happy."], "snowcat": ["MOUNTAIN CAT", EPIC, "Follows you all day. Pretends that it doesn't."], "builders": ["BUILDERS' WORK", EPIC, "The lines are writing. He won't say what of."], "nightline": ["NIGHT LINE", EPIC, "Paint from a bullet train. Don't ask which."],
	"emberwing": ["EMBERWING", LEGENDARY, "It has burned for as long as he has had it."], "starfall": ["STARFALL", LEGENDARY, "A piece of the sky that nobody was using."], "sunforged": ["SUNFORGED", LEGENDARY, "Beaten out of one piece, at noon."]}
const DRONE_PRICE := {RARE: 25, EPIC: 45, LEGENDARY: 80}
const SETS := {
	"spartan": {"name": "SPARTAN", "tier": LEGENDARY, "suit": "echo", "skin": ["SPARTAN", "Wings of gold, and no way back but forward."], "hat": ["LAUREL WREATH", "For whoever comes home."],
		"trim": ["AEGIS", "A shield's edge. Light runs along it."], "paint": ["OLD BRONZE", "Older than ARRO. Older than Earth's flags."]},
	"dragon": {"name": "SKY DRAGON", "tier": LEGENDARY, "suit": "glider", "skin": ["SKY DRAGON", "Retrania flies one every new year. This one flies back."], "hat": ["DRAGON HORNS", "They fit over any helmet. Mind the doors."],
		"trim": ["DRAGON SCALES", "They move when you don't look."], "paint": ["RED LACQUER", "Nine coats. He counted."]},
	"leviathan": {"name": "LEVIATHAN", "tier": LEGENDARY, "suit": "deep", "skin": ["LEVIATHAN", "The Keeper has seen it. It did not like it."], "hat": ["DEEP LURE", "Something down there follows the light."],
		"trim": ["ABYSS LIGHT", "It breathes, slowly."], "paint": ["ABYSS", "The colour of the last hundred metres."]},
	"inti": {"name": "SUN KING", "tier": LEGENDARY, "suit": "pioneer", "skin": ["SUN KING", "Alto Cusco stood still when he showed it."], "hat": ["CROWN OF PLUMES", "Every feather was given, none was taken."],
		"trim": ["SOLAR RIM", "Noon, all day."], "paint": ["TEMPLE GOLD", "It hums a little when the sun is up."]},
	"starbound": {"name": "STARBOUND", "tier": MYTHIC, "suit": "pioneer", "skin": ["STARBOUND PIONEER", "Built for a place nobody has named yet."], "hat": ["HORIZON HALO", "It turns with whatever you are standing on."],
		"trim": ["REACTOR RIM", "Warm. That's how you know it's on."], "paint": ["GUNMETAL", "Grey, until the light hits it."]},
	"ronin": {"name": "NEON RONIN", "tier": EPIC, "suit": "sprint", "skin": ["NEON RONIN", "No master, no map, no brakes."], "hat": ["LACQUER KASA", "Keeps off rain, neon and questions."],
		"trim": ["BLADE EDGE", "One line of light, very sharp."], "paint": ["MIDNIGHT INK", "Goes well with being gone."]},
	"frost": {"name": "FROST GIANT", "tier": EPIC, "suit": "loader", "skin": ["FROST GIANT", "Lifts crates. Lifts the ship they came on."], "hat": ["HORNED HELM", "Astrid says nobody ever wore these."],
		"trim": ["HOARFROST", "It never melts. Don't ask."], "paint": ["FJORD ICE", "Cut from under Nordhavn's harbour."]},
	"corsair": {"name": "CORSAIR", "tier": EPIC, "suit": "hook", "skin": ["CORSAIR", "It was always a grappling hook."], "hat": ["TRICORN", "Won in a game. He won't say which."],
		"trim": ["BRASS PORTHOLE", "Eight rivets. One is a button."], "paint": ["CORSAIR RED", "Hides jam."]},
	"astra": {"name": "ASTRA-4", "tier": EPIC, "suit": "field", "skin": ["ASTRA-4", "From before your time. He won't say where he found it."], "hat": ["ASTRA BEACON", "Still calling. Nobody has answered yet."],
		"trim": ["OLD SIGNAL", "Static, and a voice under it."], "paint": ["ASTRA CREAM", "It was white once."]}}

static func coat(id: String) -> String: return id.get_slice("@", 0)
static func whose(id: String) -> String: return id.get_slice("@", 1) if "@" in id else ""
static func has(kind: String, id: String) -> bool: return (DRONES.has(coat(id)) and whose(id) in Field.DRONES) if kind == "drone" else ((kind in KINDS and SETS.has(id)) or alone(kind, id))
static func alone(kind: String, id: String) -> bool: return ALONE.has(kind) and ALONE[kind].has(id)
static func price(kind: String, id: String) -> int:
	if kind == "drone": return DRONE_PRICE[DRONES[coat(id)][1]]
	if alone(kind, id): return ALONE_PRICE[tier(kind, id)] + (5 if kind == "hat" and tier(kind, id) == LEGENDARY else 0)
	return PRICE[SETS[id].tier][kind]
static func title(kind: String, id: String) -> String: return DRONES[coat(id)][0] + " FOR " + whose(id).to_upper() if kind == "drone" else (ALONE[kind][id][0] if alone(kind, id) else SETS[id][kind][0])
static func says(kind: String, id: String) -> String: return DRONES[coat(id)][2] if kind == "drone" else (ALONE[kind][id][1] if alone(kind, id) else SETS[id][kind][1])
static func tier(kind: String, id: String) -> int:
	if kind == "drone": return DRONES[coat(id)][1]
	if alone(kind, id): return ALONE[kind][id][2] if ALONE[kind][id].size() > 2 else LEGENDARY
	if has(kind, id): return RANK[SETS[id].tier][kind]
	var cost: int = Suits.STYLE[kind][id]
	return EPIC if cost >= 20 else (RARE if cost >= 6 else COMMON)
## The colour of a tier; the mythic one never stays the same.
static func shine(rank: int, clock: float) -> Color:
	if rank != MYTHIC: return COLORS[rank]
	var u := fposmod(clock * 0.35, 1.0) * 3.0
	var ring := [Color("ff6a9c"), Color("ffc24a"), Color("5ce6ff")]
	return (ring[int(u)] as Color).lerp(ring[(int(u) + 1) % 3], fposmod(u, 1.0))
## What it can be put on.
static func fits(kind: String, id: String) -> String: return ("THE " + Suits.name_of(SETS[id].suit)) if kind == "skin" else (whose(id).to_upper() if kind == "drone" else "EVERY SUIT")

## All there is of these kinds: ["skin:spartan", ...]
static func keys(kinds: Array) -> Array:
	var out := []
	for id: String in SETS: for k: String in kinds: if k in KINDS: out.append(k + ":" + id)
	for k: String in kinds: for id: String in ALONE.get(k, {}): out.append(k + ":" + id)
	if "drone" in kinds: for d: String in Field.DRONES: for id: String in DRONES: out.append("drone:%s@%s" % [id, d])
	return out

## A picture of one of them, round its middle; big: how large, 1 is for a cell of 60 or so.
static func paint(c: CanvasItem, kind: String, id: String, mid: Vector2, big := 1.0, clock := 0.0, tint := Color.WHITE) -> void:
	match kind:
		"drone":
			DroneArt.paint(c, mid + Vector2(0, roundf(sin(clock * 2.0) * 2.0)), whose(id), maxi(Upgrades.get_level(whose(id)), 1), clock, 2.0 * big, tint, coat(id))
		"face":
			c.draw_rect(Rect2(mid - Vector2(24, 18) * big, Vector2(48, 36) * big), Color("0a0a10") * tint)
			c.draw_set_transform(mid.round(), 0.0, Vector2(3, 3) * big)
			StyleArt.face(c, id, Vector2.ZERO, Color("ffd662") * tint, clock)
			c.draw_set_transform(Vector2.ZERO)
		"skin": SuitArt.paint(c, mid + Vector2(2, 22) * big, id, {}, clock, 1.5 * big, false, tint, 0.5 - 0.5 * cos(clock * 1.4))
		"hat":
			var t := StyleArt.hat_picture(id)
			c.draw_set_transform((mid - Vector2(StyleArt.HATS[id].at + t.get_size() / 2.0) * 2.0 * big).round(), 0.0, Vector2(2, 2) * big)
			StyleArt.hat(c, id, Vector2.ZERO, clock, tint)
			c.draw_set_transform(Vector2.ZERO)
		"trim":
			c.draw_set_transform((mid - Vector2(19, 19) * big).round(), 0.0, Vector2(3, 3) * big)
			for y in 13: for x in 13:
				var edge := x == 0 or y == 0 or x == 12 or y == 12
				if (x in [0, 12] and y in [0, 12]) or not (edge or x in [1, 11] or y in [1, 11]): continue
				var col := StyleArt.rim_colour(id, Vector2(23 + x, 18 + y), clock)
				c.draw_rect(Rect2(x, y, 1, 1), (col if edge else col.darkened(0.45)) * tint)
			c.draw_set_transform(Vector2.ZERO)
		"paint":
			var pal := SuitArt.palette("field", id)
			var o := (mid - Vector2(18, 18) * big).round()
			c.draw_rect(Rect2(o, Vector2(36, 36) * big), pal[1] * tint)
			c.draw_rect(Rect2(o, Vector2(36, 24) * big), pal[0] * tint)
			c.draw_rect(Rect2(o + Vector2(0, 24) * big, Vector2(36, 6) * big), pal[2] * tint)
			c.draw_rect(Rect2(o + Vector2(24, 6) * big, Vector2(6, 12) * big), pal[4] * tint)
