extends Node
## Autoload: Suits. The path of experience: every rank opens another TYPE of suit, each with a strength, something it is
## worse at, and mostly a power of its own on C. One is worn and one goes along folded; Z changes into it. They are picked,
## and painted with style coins, at a wardrobe (Suits/wardrobe.gd): on the ship and at the Suit Works in Cape Meridian.
signal changed

## In the order of Quests.RANKS: the suit of rank 0 first. The numbers multiply what the cadet has from upgrades (left out: 1).
##   speed, jump, push, recover (time until the next dash), drain (of the suit's reserve), refill, lamp
##   dash false: can't dash.  deep: no depth limit, like Deep Fins.  armour: takes a deadly hit, like Emergency Shield.
## power: what C does (suit_power.gd). Every suit has to be worth wearing on every planet.
const LIST := {
	"field": {"name": "FIELD SUIT", "power": "", "say": "The one you came in. Does a bit of everything.", "good": ["NOTHING MISSING"], "bad": []},
	"sprint": {"name": "SPRINT SUIT", "speed": 1.12, "recover": 0.6, "drain": 1.25, "power": "burst",
		"say": "Light, thin, and in a hurry.",
		"does": "A burst the way you point, straight up too. Once until you land.",
		"good": ["12% FASTER", "DASH IS BACK 40% SOONER"], "bad": ["COLD AND THIN AIR BITE 25% HARDER"]},
	"hook": {"name": "HOOK SUIT", "dash": false, "power": "hook",
		"say": "Why run when you can be pulled?",
		"does": "A grappling hook. It flies up ahead, or straight up with W held, and pulls you in. Once until you land. Iron rings make it ready again, and hold for five seconds.",
		"good": ["REACHES LEDGES NO JUMP REACHES"], "bad": ["NO DASH"]},
	"deep": {"name": "DEEP SUIT", "speed": 0.92, "drain": 0.6, "refill": 1.4, "lamp": 1.3, "deep": true, "power": "cell",
		"say": "Made for places that don't want you.",
		"does": "Gives half your warmth or air back, once a minute. Where you need neither, it charges your drone.",
		"good": ["WARMTH AND AIR LAST 40% LONGER", "NO DEPTH LIMIT, BRIGHTER LAMP"], "bad": ["8% SLOWER"]},
	"loader": {"name": "LOADER SUIT", "speed": 0.92, "push": 1.6, "armour": true, "power": "tow",
		"say": "Dock workers wear these. Nothing hurts them.",
		"does": "A magnet clamp: the nearest crate comes to you, out of any corner.",
		"good": ["PUSHES 60% HARDER", "TAKES ONE DEADLY HIT, READY AGAIN LATER"], "bad": ["8% SLOWER"]},
	"glider": {"name": "GLIDER SUIT", "jump": 1.06, "push": 0.7, "power": "glide",
		"say": "Folds up small. Opens up wide.",
		"does": "Hold it in the air: wings carry you for a while. They fold when you land.",
		"good": ["JUMPS 6% HIGHER", "CROSSES WIDE GAPS"], "bad": ["PUSHES 30% WEAKER"]},
	"echo": {"name": "ECHO SUIT", "refill": 1.25, "drain": 1.15, "power": "echo",
		"say": "Ivo wired something of the builders' into it.",
		"does": "Leaves an echo of you. Press again within 12 seconds and you are back where it stands.",
		"good": ["A WAY BACK, ALWAYS", "WARMTH AND AIR COME BACK 25% FASTER"], "bad": ["COLD AND THIN AIR BITE 15% HARDER"]},
	"pioneer": {"name": "PIONEER SUIT", "speed": 1.06, "push": 1.2, "drain": 0.8, "power": "burst+glide",
		"say": "There is only one, and it is yours, Captain.",
		"does": "A burst the way you point. Keep holding, and the wings open.",
		"good": ["A LITTLE BETTER AT EVERYTHING", "TWO POWERS IN ONE"], "bad": []},
}
const POWER_NAMES := {"burst": "BURST", "hook": "HOOK", "cell": "SPARE CELL", "tow": "TOW", "glide": "GLIDE", "echo": "ECHO", "burst+glide": "BURST"}
## What the style shop has for any suit, in style coins ("": without, or as it comes). How it all looks is in SuitArt.
const STYLE := {
	"hat": {"": 0, "cap": 4, "beanie": 4, "party": 5, "sun": 6, "propeller": 6, "shrimp": 6, "chullo": 8, "ushanka": 8, "stars": 10, "captain": 12, "crown": 20},
	"face": {"": 0, "happy": 2, "wink": 3, "focused": 3, "sleepy": 3, "surprised": 3, "dizzy": 4, "smitten": 5, "starstruck": 5, "scanner": 8},
	"trim": {"": 0, "chrome": 4, "hazard": 5, "gold": 6, "ember": 8, "neon": 8, "rainbow": 10},
	"paint": {"": 0, "arro": 0, "moss": 4, "coral": 4, "night": 4, "ice": 6, "candy": 6, "gold": 10},
	"eyes": {"": 0, "cyan": 3, "green": 3, "pink": 3, "white": 3, "red": 3}}
## Some things have to be earned before they can be bought.
const EARN := {"hat:shrimp": "DO THE QUEST RATLIA SHRIMP FIRST", "hat:captain": "FOR CAPTAINS ONLY"}
## The ladder of ranks as it was before it was made steeper: a suit that was open stays open.
const OLD_RANKS := [0, 80, 200, 360, 560, 800, 1100, 1500]

var worn := "field"
var packed := ""
var look := {"hat": "", "face": "", "trim": "", "paint": "", "eyes": ""}
var owned := {}            # what was bought: "paint:moss", "hat:cap"
var skins := {}            # what the merchant sold for a suit, and is on it: suit -> skin
var coats := {}            # and for a drone: drone -> skin
var earned := 0            # the highest rank whose suit was open once

func ids() -> Array: return LIST.keys()
func rank_of(id: String) -> int: return ids().find(id)
func open(id: String) -> bool: return LIST.has(id) and maxi(Quests.rank(), earned) >= rank_of(id)
func earned_before(r: int) -> bool: return earned >= r
func name_of(id: String) -> String: return LIST[id].name
## The next one on the path ("": all are open).
func next() -> String:
	var r := maxi(Quests.rank(), earned) + 1
	return ids()[r] if r < LIST.size() else ""
func next_line() -> String: return "" if next() == "" else "NEXT SUIT:  %s  AT %s, %d XP" % [name_of(next()), Quests.RANKS[rank_of(next())][0], Quests.RANKS[rank_of(next())][1]]

func num(what: String) -> float: return float(LIST[worn].get(what, 1.0))
func has(what: String) -> bool: return LIST[worn].get(what, false) == true
func dashes() -> bool: return LIST[worn].get("dash", true)
func power() -> String: return LIST[worn].power

func wear(id: String) -> bool:
	if not open(id) or id == worn: return false
	if packed == id: packed = worn
	worn = id
	changed.emit()
	return true

## Take it along folded; the same one again: leave it here.
func pack_suit(id: String) -> bool:
	if not open(id) or id == worn: return false
	packed = "" if packed == id else id
	changed.emit()
	return true

func change() -> bool: return packed != "" and wear(packed)

## A suit the way it looks: itself, or the skin that is on it.
func shown(suit: String) -> String: return skins.get(suit, suit)
func wears(kind: String, id: String) -> bool:
	if kind == "drone": return coats.get(Goods.whose(id), "") == Goods.coat(id)
	return skins.get(Goods.SETS[id].suit, "") == id if kind == "skin" else look[kind] == id
func has_got(kind: String, id: String) -> bool: return owned.has(kind + ":" + id)
func price(kind: String, id: String) -> int: return 0 if has_got(kind, id) else (Goods.price(kind, id) if Goods.has(kind, id) else int(STYLE[kind][id]))

## Why it can't be bought yet ("": it can).
func missing(kind: String, id: String) -> String:
	if Goods.has(kind, id): return "" if has_got(kind, id) else "ONLY THE MERCHANT SELLS THIS"
	match kind + ":" + id:
		"hat:shrimp": if not Quests.done("shrimp"): return EARN["hat:shrimp"]
		"hat:captain": if Quests.rank() < LIST.size() - 1: return EARN["hat:captain"]
	return ""

## Put something on, buying it first if need be.
func style(kind: String, id: String) -> bool:
	var cost := price(kind, id)
	if cost > 0:
		if missing(kind, id) != "" or not GameState.spend_style(cost): return false
		owned[kind + ":" + id] = true
	put_on(kind, id)
	return true

func put_on(kind: String, id: String) -> void:
	if kind == "skin": skins[Goods.SETS[id].suit] = id
	elif kind == "drone": coats[Goods.whose(id)] = Goods.coat(id)
	else: look[kind] = id
	changed.emit()

func take_off(kind: String, id: String) -> void:
	if kind == "skin": skins.erase(Goods.SETS[id].suit)
	elif kind == "drone": coats.erase(Goods.whose(id))
	else: look[kind] = ""
	changed.emit()

# ---------------------------------------------------------------- kept on disk by Progress
func pack() -> Dictionary: return {"worn": worn, "packed": packed, "look": look, "skins": skins.values(), "coats": coats, "owned": owned.keys(), "earned": maxi(earned, Quests.rank())}

func unpack(d: Dictionary) -> void:                    # (after the quests: what is open hangs on the rank)
	owned = Progress.as_set(d.get("owned"))
	for id: String in Goods.DRONES: if owned.erase("drone:" + id):          # (bought when one fitted every drone: so it does)
		for drone: String in Field.DRONES: owned["drone:%s@%s" % [id, drone]] = true
	earned = 0
	if d.has("earned"): earned = clampi(int(d.earned), 0, LIST.size() - 1) if d.earned is float or d.earned is int else 0
	else: for i in OLD_RANKS.size(): if Quests.xp >= OLD_RANKS[i]: earned = i
	worn = str(d.get("worn", "field"))
	if not open(worn): worn = "field"
	packed = str(d.get("packed", ""))
	if not open(packed) or packed == worn: packed = ""
	var was := Progress.as_dict(d.get("look", d))                   # (paint and eyes once stood by themselves)
	for kind: String in look:
		var id := str(was.get(kind, ""))
		look[kind] = id if (STYLE.get(kind, {}).has(id) or Goods.has(kind, id)) and price(kind, id) == 0 else ""
	skins.clear()
	for id: Variant in Progress.as_set(d.get("skins")): if Goods.has("skin", str(id)) and has_got("skin", str(id)): skins[Goods.SETS[id].suit] = str(id)
	coats.clear()
	var on := Progress.as_dict(d.get("coats"))
	for drone: String in Field.DRONES:
		var id := str(on.get(drone, was.get("drone", "")))
		if has_got("drone", id + "@" + drone) and Goods.has("drone", id + "@" + drone): coats[drone] = id
	changed.emit()
