extends RefCounted
## What is on each page of the dev panel. A page is a list of things, one after another:
##   head(text, say)                              a heading with a line behind it
##   key(id, text, do, more)                      a button. do() may return what to say about it
##   flip(id, text, now, put, more)               a switch
##   dial(id, text, now, put, [low, high, step], more)
##   pick(id, text, list, now, put, more)         a choice out of [[what, words], ...]
##   line(text, sub, keys, more)                  a row with keys at its right end
##   say(words, more)                             only words (a text, or a function that gives one)
## `more`: "off" (a function: true when it can't be used), "on" (a key that is lit), "key" (its shortcut, only words),
##   "tint", "norm" (a dial's usual value), "say" (how a dial's value is written), "shut" (the panel closes),
##   "free" (it changes nothing that is saved, so no copy of the game is made before it).
## A new dev control is one more line in one of these pages. It can be searched for and pinned at once.

const PAGES := [["quick", "QUICK"], ["travel", "TRAVEL"], ["cadet", "CADET"], ["gear", "GEAR"], ["suits", "SUITS"], ["quests", "QUESTS"], ["world", "WORLD"], ["merchant", "MERCHANT"], ["view", "VIEW"], ["saves", "SAVES"]]
const PLACES := [["TUTORIAL", "res://level_1.tscn"], ["STAR MAP", "res://Ship/ship.tscn"], ["YOUR SHIP", "res://Ship/crew_deck.tscn"], ["ARCADIA", "res://planet_1.tscn"], ["GROWN WOOD", "res://grove.tscn"], ["FOOTHILLS", "res://hills.tscn"], ["THE GORGE", "res://gorge.tscn"], ["ICY RIDGES", "res://ridges.tscn"], ["ABOVE THE CLOUDS", "res://summit.tscn"], ["TRITUS", "res://tritus.tscn"], ["VULCAN", "res://vulcan.tscn"], ["PLAYGROUND", "res://main_world.tscn"], ["TITLE", "res://welcome_screen.tscn"]]
const KINDS := {"PEOPLE AND SHOPS": ["VendorStation", "TraderStop", "TrainStation", "Explorer"],
	"SECRETS": ["SeaSecret", "SecretRoom", "SunkenVault", "RootChamber", "Sanctum", "OrreryRoom", "LifePond", "DeepWorks", "BuilderStones"],
	"DOORS AND ROOMS": ["RoomDoor", "SeaDoor", "TrailDoor", "MinersLift"],
	"THREATS": ["Stalker", "Snapjaw", "DeepOne", "Warden"]}
const RANGE := {"speed": [0.25, 5.0, 0.05], "jump": [0.25, 3.0, 0.05], "fall": [0.0, 2.0, 0.05], "size": [0.2, 3.0, 0.05], "pace": [0.05, 8.0, 0.05], "zoom": [0.1, 5.0, 0.05]}

var panel: Node
var tools: Node
var planet := ""                 # the quests of which planet are shown
var scanned: Node                # the level `things` belongs to
var things := []                 # [group, label, node]
var round_trip := {}             # quest -> which of its things was visited last

func page(id: String) -> Array: return call("page_" + id)

func head(text: String, say := "") -> Dictionary: return {"kind": "head", "text": text, "say": say}
func key(id: String, text: String, do: Callable, more := {}) -> Dictionary: return more.merged({"kind": "key", "id": id, "text": text, "do": do})
func flip(id: String, text: String, now: Callable, put: Callable, more := {}) -> Dictionary: return more.merged({"kind": "flip", "id": id, "text": text, "now": now, "put": put, "free": true})
func dial(id: String, text: String, now: Callable, put: Callable, r: Array, more := {}) -> Dictionary: return more.merged({"kind": "dial", "id": id, "text": text, "now": now, "put": put, "low": float(r[0]), "high": float(r[1]), "step": float(r[2])})
func pick(id: String, text: String, list: Array, now: Callable, put: Callable, more := {}) -> Dictionary: return more.merged({"kind": "pick", "id": id, "text": text, "list": list, "now": now, "put": put})
func line(text: String, sub: String, keys: Array, more := {}) -> Dictionary: return more.merged({"kind": "line", "text": text, "sub": sub, "keys": keys})
func say(words: Variant, more := {}) -> Dictionary: return more.merged({"kind": "say", "words": words} if words is Callable else {"kind": "say", "text": words})

func times(v: float) -> String: return "X%.2f" % v
func no_cadet() -> bool: return tools.player == null
func in_level(of: String) -> bool: return tools.level != null and tools.level.scene_file_path == of

# ================================================================ QUICK
func page_quick() -> Array:
	var out := [say(where), say(who, {"tint": PixelUI.TEXT_DIM, "fs": 10})]
	out.append(head("PINNED", "RIGHT-CLICK ANYTHING TO PIN IT.  ALT+1 .. 9 USES A PIN WHILE YOU PLAY"))
	var any := false
	for id: String in panel.pins:
		var it: Dictionary = panel.full_item(id)
		if it.is_empty(): continue
		out.append(it)
		any = true
	if not any: out.append(say("NOTHING YET. TRY A CITY, THE MERCHANT, OR A QUEST YOU ARE TESTING.", {"tint": PixelUI.TEXT_DIM}))
	out.append_array([head("NOW"),
		key("film_end", "END THIS FILM", func() -> String: return "ON WE GO" if tools.end_film() else "NO FILM IS RUNNING", {"shut": true, "free": true, "off": func() -> bool: return not Letterbox.cutscene(panel)}),
		key("loose", "LET ME MOVE", loose, {"free": true, "off": no_cadet, "shut": true}),
		key("reload", "START THIS LEVEL AGAIN", again, {"free": true}),
		key("puzzle_new", "PLAY THE NEAREST PUZZLE AGAIN", puzzle_new, {"off": func() -> bool: return nearest_solved() == null}),
		key("back", "PUT MY GAME BACK", panel.put_back, {"free": true, "tint": PixelUI.GOLD, "off": func() -> bool: return panel.before.is_empty()}),
		key("close", "CLOSE", func() -> void: pass, {"free": true, "shut": true}),
		head("MOST USED"), safe(), flying(), endless(),
		flip("no_films", "SKIP EVERY FILM", func() -> bool: return tools.skip_films, func(v: bool) -> void: tools.skip_films = v)])
	if not panel.recent.is_empty(): out.append(head("LAST USED"))
	for id: String in panel.recent:
		var it: Dictionary = panel.full_item(id)
		if not it.is_empty(): out.append(it)
	return out

func where() -> String:
	var place: String = panel.place()
	return place + ("" if tools.player == null else "     %d, %d" % [tools.player.global_position.x, tools.player.global_position.y]) + ("" if not tools.has_day() else "     HOUR %d" % tools.hour())

func who() -> String:
	return "%s, %d XP     %d COINS     %d STYLE COINS     %d WOOD     %d OF %d QUESTS DONE     %s" % [Quests.rank_name(), Quests.xp, GameState.coins, GameState.style_coins, GameState.wood_count,
		Quests.LIST.keys().filter(Quests.done).size(), Quests.LIST.size(), merchant()]

func merchant() -> String: return "NO MERCHANT YET" if Trader.city == "" else "MERCHANT AT %s, %s" % [Trader.city_name(), "LANDED" if Trader.landed else "WAITING FOR YOU"]

func loose() -> String:
	tools.end_film()
	tools.player.can_move = true
	tools.player.visible = true
	tools.player.modulate.a = 1.0
	return "THE CADET IS YOURS"

func again() -> void: panel.travel(tools.level.scene_file_path)

## The solved puzzle room closest to the cadet (in the wood and on the mountain).
func nearest_solved() -> Node2D:
	if tools.player == null or tools.level == null: return null
	var rooms: Array = tools.level.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n is GrovePuzzle and GroveKit.solved(n.name))
	var me: Vector2 = tools.player.global_position
	rooms.sort_custom(func(a: GrovePuzzle, b: GrovePuzzle) -> bool: return off(a, me) < off(b, me))
	return null if rooms.is_empty() else rooms[0]

func off(r: GrovePuzzle, me: Vector2) -> float:
	var p := r.to_local(me)
	return p.distance_to(p.clamp(r.room.position, r.room.end))

func puzzle_new() -> void:
	var r := nearest_solved()
	GameState.grove.solved.erase(String(r.name))
	Progress.touch()
	again()

# ================================================================ TRAVEL
func page_travel() -> Array:
	var out := [head("PLACES", "LANDING SOMEWHERE COUNTS AS HAVING BEEN THERE")]
	for p: Array in PLACES: out.append(key("to:" + p[0].to_lower(), p[0], panel.travel.bind(p[1]), {"on": in_level.bind(p[1])}))
	out.append(head("TERRA", "STRAIGHT TO THE STREET, WITHOUT THE FILM"))
	for c: Dictionary in TerraLine.CITIES: out.append(key("to:" + c.id, c.name, panel.travel.bind(c.scene, true), {"on": in_level.bind(c.scene), "tint": c.color}))
	out.append(head("WATCH THE ARRIVAL FILM", "FROM THE BEGINNING, AS ON THE FIRST VISIT"))
	for f: Array in [["ARCADIA", "res://planet_1.tscn"], ["TRITUS", "res://tritus.tscn"]] + TerraLine.CITIES.map(func(c: Dictionary) -> Array: return [c.name, c.scene]):
		out.append(key("film:" + f[0].to_lower(), f[0], panel.watch_film.bind(f[1])))
	out.append(key("film:train", "RETRANIA BY TRAIN", panel.by_train))
	out.append(head("YOUR OWN SPOTS", "KEPT FOR EVERY LEVEL"))
	out.append(key("spot_save", "KEEP THIS SPOT", panel.keep_spot, {"off": no_cadet, "free": true}))
	var mine: Array = panel.spots_here()
	for i in mine.size(): out.append(line(mine[i][0], "%d, %d" % [mine[i][1], mine[i][2]], [key("spot_go:%d" % i, "GO", panel.go_spot.bind(i), {"shut": true, "free": true}), key("spot_x:%d" % i, "FORGET", panel.drop_spot.bind(i), {"free": true})], {"free": true}))
	var w: DevWarp = tools.warp()
	if w != null:
		out.append(head("WARPS OF THIS LEVEL", "THE SAME AS CTRL+1 .. 9 AND CTRL+F1 .."))
		for i in w.points.size(): out.append(key("warp:%d" % i, w.names[i] if i < w.names.size() else str(i + 1), w.warp.bind(i), {"shut": true, "free": true}))
		for i in w.more.size(): out.append(key("more:%d" % i, w.more_names[i], func() -> void: tools.put(w.more[i]), {"shut": true, "free": true}))
		if w.lake != Vector2.ZERO: out.append(key("lake", w.lake_name, func() -> void: tools.put(w.lake), {"shut": true, "free": true}))
		if not w.pad.is_empty(): out.append(key("pad", "CLEAR THE PAD, CALL THE SHIP", w.pad_and_call, {"shut": true}))
	if tools.player != null:
		scan()
		var group := ""
		var n := 0
		var rows := {}                                       # quest -> its row
		for t: Array in things:
			if t[0] != group:
				group = t[0]
				out.append(head(group, "IN THIS LEVEL"))
			var go := key("thing:%d" % n, t[1], visit.bind(t[2]), {"shut": true, "free": true})
			n += 1
			if group != "QUEST THINGS":
				out.append(go)
				continue
			var id := str(t[2].get("quest"))
			if not rows.has(id):
				rows[id] = line(Quests.LIST[id].title, "", [], {"tint": stand(id)[1], "kinds": {}})
				out.append(rows[id])
			var kind := spaced(PuzzleEye.name_of(t[2]))
			var many: int = rows[id].kinds.get(kind, 0) + 1
			rows[id].kinds[kind] = many
			go.text = kind if many == 1 else str(many)
			rows[id].keys.append(go)
	return out

func visit(n: Node2D) -> String:
	if not is_instance_valid(n): return "IT IS GONE"
	tools.put(n.global_position)
	return label(n)

## Everything worth going to in this level, found by what it is. Nothing has to be told to the panel.
func scan() -> void:
	if scanned == tools.level and things.all(func(t: Array) -> bool: return is_instance_valid(t[2])): return
	scanned = tools.level
	things.clear()
	var groups := {"PEOPLE AND SHOPS": [], "PUZZLES": [], "QUEST THINGS": [], "SECRETS": [], "DOORS AND ROOMS": [], "LOGS": [], "THREATS": []}
	for n in tools.level.find_children("*", "Node2D", true, false):
		if n.get_script() == null: continue
		var kind := PuzzleEye.name_of(n)
		if n.is_in_group("crew_station"): groups["PEOPLE AND SHOPS"].append(n)
		elif Quests.PUZZLES.has(kind): groups["PUZZLES"].append(n)
		elif n is LoreTerminal: groups["LOGS"].append(n)
		elif not kind in KINDS["DOORS AND ROOMS"] and str(n.get("quest")) != "" and Quests.LIST.has(str(n.get("quest"))): groups["QUEST THINGS"].append(n)
		else: for g: String in KINDS: if kind in KINDS[g]: groups[g].append(n)
	for g: String in groups:
		var of: Array = groups[g]
		of.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
		var names := {}
		for n: Node2D in of:
			var text := label(n)
			names[text] = names.get(text, 0) + 1
			things.append([g, text if names[text] == 1 else "%s %d" % [text, names[text]], n])

func label(n: Node2D) -> String:
	var kind := PuzzleEye.name_of(n)
	if Quests.PUZZLES.has(kind): return Quests.PUZZLES[kind][1]
	if n.is_in_group("crew_station"): return str(n.get("role")).to_upper()
	if n is LoreTerminal: return n.title.trim_prefix("ASTRA-4 // ").trim_prefix("ARRO // ").left(30)
	if n is TraderStop: return "MERCHANT'S PLACE"
	if n is VendorStation: return n.title
	var id := str(n.get("quest"))
	if Quests.LIST.has(id): return "%s: %s" % [Quests.LIST[id].title, spaced(kind)]
	return spaced(String(n.name)).trim_suffix(" ")

static func spaced(s: String) -> String: return s.capitalize().to_upper()

# ================================================================ CADET
func safe() -> Dictionary: return flip("god", "CAN'T DIE", tools.is_safe, tools.set_safe, {"key": "CTRL+G"})
func flying() -> Dictionary: return flip("fly", "FLY THROUGH WALLS", func() -> bool: return tools.fly, tools.set_fly, {"key": "CTRL+Y"})
func endless() -> Dictionary: return flip("endless", "ENDLESS AIR, WARMTH, POWER", func() -> bool: return tools.endless, func(v: bool) -> void: tools.endless = v)

func page_cadet() -> Array:
	return [head("ABILITIES", "THEY STAY ON IN THE NEXT LEVEL. NOTHING HERE IS SAVED"), safe(), flying(), endless(),
		flip("hops", "ENDLESS JUMPS", func() -> bool: return tools.hops, func(v: bool) -> void: tools.hops = v),
		flip("triple", "TRIPLE DASH", func() -> bool: return tools.player != null and tools.player.triple_dash, func(v: bool) -> void: lend("base_triple_dash", "triple_dash", v), {"key": "CTRL+T", "off": no_cadet}),
		flip("sea", "NO DEPTH LIMIT", func() -> bool: return tools.player != null and tools.player.aquatic, func(v: bool) -> void: lend("base_aquatic", "aquatic", v), {"off": no_cadet}),
		flip("blink", "MIDDLE CLICK TAKES ME THERE", func() -> bool: return tools.blink, func(v: bool) -> void: tools.blink = v),
		head("DIALS", "GOLD MARK: AS USUAL.  RIGHT-CLICK PUTS A DIAL BACK"), dials("speed", "SPEED"), dials("jump", "JUMP"), dials("fall", "GRAVITY"),
		dial("size", "SIZE", func() -> float: return tools.player.scale.x if tools.player != null else 1.0, func(v: float) -> void: tools.player.initiate_size_change(v, 0.0), RANGE.size, {"norm": 1.0, "say": times, "off": no_cadet, "free": true}),
		key("usual", "ALL AS USUAL", usual, {"free": true}),
		head("DO"), key("fill", "FILL AIR, WARMTH, POWER", tools.fill, {"free": true}),
		key("flip", "TURN GRAVITY OVER", func() -> void: tools.player.toggle_gravity(), {"free": true, "off": no_cadet, "shut": true}),
		key("die", "DIE NOW", func() -> void:
			tools.set_safe(false)
			tools.player.has_flashed_red = true
			tools.player.die(), {"free": true, "off": no_cadet, "shut": true}),
		key("respawn_set", "COME BACK TO LIFE HERE", func() -> String:
			tools.player.get_node("PlayerSpawnPoint").global_position = tools.player.global_position
			return "FROM NOW ON YOU START AGAIN HERE", {"free": true, "off": no_cadet}),
		key("respawn_go", "TO MY LAST CHECKPOINT", func() -> void: tools.put(tools.player.get_node("PlayerSpawnPoint").global_position), {"free": true, "off": no_cadet, "shut": true}),
		key("ore", "ORE FOR THE RIG, AND A PICKAXE", ore, {"free": true, "off": func() -> bool: return panel.get_tree().get_first_node_in_group("mining") == null})]

func dials(what: String, text: String) -> Dictionary:
	return dial(what, text, func() -> float: return tools.get(what), func(v: float) -> void:
		tools.set(what, v)
		tools.apply(), RANGE[what], {"norm": 1.0, "say": times, "free": true})

func lend(base: String, now: String, yes: bool) -> void:
	tools.player.set(base, yes)
	tools.player.set(now, yes)
	if not yes: tools.player.apply_upgrades()

func usual() -> String:
	for k in ["speed", "jump", "fall"]: tools.set(k, 1.0)
	for k in ["endless", "hops", "blink"]: tools.set(k, false)
	tools.set_fly(false)
	tools.set_safe(false)
	tools.apply()
	if tools.player != null: tools.player.initiate_size_change(tools.player.default_size, 0.0)
	return "AN ORDINARY CADET AGAIN"

func ore() -> String:
	var st := panel.get_tree().get_first_node_in_group("mining") as MiningState
	st.carried = {"crystal": 3, "copper": 4, "iron": 2}
	if st.swings <= 0: st.add_pickaxe()
	return "ENOUGH FOR RIG M-7"

# ================================================================ GEAR
func page_gear() -> Array:
	var out := [head("COINS"), key("coins", "+1000 COINS", func() -> String:
			GameState.add_coins(1000)
			return "%d COINS" % GameState.coins),
		key("coins_few", "+20", func() -> String:
			GameState.add_coins(20)
			return "%d COINS" % GameState.coins),
		key("broke", "NO COINS", func() -> String:
			GameState.coins = 0
			GameState.coins_changed.emit(0)
			return "NOT ONE"),
		key("wood", "+25 WOOD", func() -> String:
			GameState.add_wood(25)
			return "%d WOOD" % GameState.wood_count),
		head("ALL UPGRADES"), key("up_all", "EVERYTHING AT ITS BEST", upgrade_all.bind(true)), key("up_none", "NOTHING BOUGHT", upgrade_all.bind(false)),
		head("DRONES", "THE FIRST ONE ACTS ON X, THE SECOND HELPS")]
	var with := [["", "NONE"]] + Field.DRONES.map(func(id: String) -> Array: return [id, id.to_upper()])
	for slot in 2:
		out.append(pick("drone%d" % slot, ["MAIN DRONE", "SUPPORT"][slot], with, func() -> String: return [Field.active, Field.support][slot], func(id: String) -> void:
			if id != "" and not Field.owned(id): set_level(id, 1)
			Field.equip(id, slot)))
	var kinds := []
	for id: String in Upgrades.get_ids(): if Upgrades.DEFS[id].category not in kinds: kinds.append(Upgrades.DEFS[id].category)
	for kind: String in kinds:
		out.append(head(kind.to_upper(), "0 IS NOT BOUGHT"))
		for id: String in Upgrades.get_ids():
			if Upgrades.DEFS[id].category != kind: continue
			var top: int = Upgrades.get_max_level(id)
			out.append(dial("up:" + id, str(Upgrades.DEFS[id].name).get_slice("   /", 0).to_upper(), func() -> float: return Upgrades.get_level(id), func(v: float) -> void: set_level(id, int(v)), [0, top, 1], {"say": func(v: float) -> String: return "%d/%d" % [v, top]}))
	return out

func set_level(id: String, n: int) -> void:
	if n <= 0: Upgrades.levels.erase(id)
	else: Upgrades.levels[id] = n
	if n <= 0 and Field.equipped(id): Field.equip("", 0 if Field.active == id else 1)
	Upgrades.changed.emit()

func upgrade_all(yes: bool) -> String:
	for id: String in Upgrades.get_ids(): set_level(id, Upgrades.get_max_level(id) if yes else 0)
	return "EVERY UPGRADE AND DRONE, AT ITS BEST" if yes else "BACK TO THE BARE CADET"

# ================================================================ SUITS
func page_suits() -> Array:
	var ranks := []
	for i in Quests.RANKS.size(): ranks.append([i, Quests.RANKS[i][0]])
	var out := [head("RANK"), pick("rank", "RANK", ranks, Quests.rank, func(r: int) -> void: set_xp(Quests.RANKS[r][1])),
		dial("xp_dial", "XP", func() -> float: return Quests.xp, func(v: float) -> void: set_xp(int(v)), [0, 3000, 20]),
		key("xp", "+200 XP", func() -> String:
			Quests.earn("dev:%d" % Time.get_ticks_usec(), 200, "DEV")
			return "%s, %d XP" % [Quests.rank_name(), Quests.xp]),
		key("suits", "OPEN ALL SUITS", func() -> String:
			Suits.earned = Suits.LIST.size() - 1
			Suits.changed.emit()
			return "EVERY SUIT IS IN THE WARDROBE"),
		key("style", "+50 STYLE COINS", func() -> String:
			GameState.add_style(50)
			return "%d STYLE COINS" % GameState.style_coins),
		key("wardrobe", "OPEN THE WARDROBE", panel.open_wardrobe, {"free": true}),
		head("WEAR", "ON THE CADET AT ONCE, OPEN OR NOT")]
	for id: String in Suits.ids(): out.append(key("wear:" + id, Suits.name_of(id).trim_suffix(" SUIT"), func() -> String:
			Suits.earned = maxi(Suits.earned, Suits.rank_of(id))
			Suits.wear(id)
			return Suits.LIST[id].get("does", Suits.LIST[id].say), {"on": func() -> bool: return Suits.worn == id}))
	out.append(pick("folded", "FOLDED (Z)", [["", "NONE"]] + Suits.ids().map(func(id: String) -> Array: return [id, Suits.name_of(id).trim_suffix(" SUIT")]), func() -> String: return Suits.packed, func(id: String) -> void:
			if id == Suits.worn: id = Suits.ids()[posmod(Suits.rank_of(id) + 1, Suits.LIST.size())]
			Suits.earned = maxi(Suits.earned, Suits.rank_of(id))
			Suits.packed = id
			Suits.changed.emit()))
	out.append_array([head("LOOKS", "WHAT YOU TRY ON IS YOURS UNTIL YOU PUT THE GAME BACK"), key("all", "OWN ALL HIS GOODS", func() -> String:
			for k: String in Goods.keys(Goods.ALL): Suits.owned[k] = true
			Suits.changed.emit()
			return "PUT THEM ON AT A WARDROBE, UNDER SETS AND TREASURES"),
		key("none", "FORGET THEM", forget),
		pick("skin", "ITS SKIN", [["", "NONE"]] + Goods.SETS.keys().filter(func(id: String) -> bool: return Goods.SETS[id].suit == Suits.worn).map(func(id: String) -> Array: return [id, Goods.SETS[id].name]),
			func() -> String: return Suits.skins.get(Suits.worn, ""), func(id: String) -> void: dress("skin", id))])
	for kind: String in ["hat", "face", "trim", "paint", "eyes"]:
		var list := []
		for id: String in Suits.STYLE[kind]: list.append([id, "NONE" if id == "" else id.to_upper()])
		if kind != "eyes":
			if kind != "face": for id: String in Goods.SETS: list.append([id, Goods.title(kind, id)])
			for id: String in Goods.ALONE.get(kind, {}): list.append([id, Goods.title(kind, id)])
		out.append(pick("look:" + kind, Goods.KIND_NAMES[kind], list, func() -> String: return Suits.look[kind], func(id: String) -> void: dress(kind, id)))
	out.append(head("DRONE SKINS", "EACH DRONE HAS ITS OWN"))
	var coats := [["", "NONE"]] + Goods.DRONES.keys().map(func(id: String) -> Array: return [id, Goods.DRONES[id][0]])
	for d: String in Field.DRONES: out.append(pick("coat:" + d, d.to_upper(), coats, func() -> String: return Suits.coats.get(d, ""), func(id: String) -> void:
			if id != "": dress("drone", id + "@" + d)
			else:
				Suits.coats.erase(d)
				Suits.changed.emit()))
	return out

func set_xp(n: int) -> void:
	Quests.xp = n
	Suits.earned = Quests.rank()
	if not Suits.open(Suits.worn): Suits.worn = "field"
	if not Suits.open(Suits.packed): Suits.packed = ""
	Quests.changed.emit()
	Suits.changed.emit()

func dress(kind: String, id: String) -> void:
	if id == "":
		if kind == "skin": Suits.skins.erase(Suits.worn)
		else: Suits.look[kind] = ""
		Suits.changed.emit()
		return
	Suits.owned[kind + ":" + id] = true
	Suits.put_on(kind, id)

func forget() -> String:
	for k: String in Goods.keys(Goods.ALL):
		Suits.owned.erase(k)
		var p := k.split(":")
		if Suits.wears(p[0], p[1]): Suits.take_off(p[0], p[1])
	Suits.changed.emit()
	Trader.changed.emit()
	return "HE CAN SELL EVERYTHING AGAIN"

# ================================================================ QUESTS
func page_quests() -> Array:
	var out := [head("THE STORY")]
	for p: Array in [["arcadia", "ARCADIA"], ["tritus", "TRITUS"], ["vulcan", "VULCAN"]]:
		out.append(flip("reached:" + p[0], "LANDED ON " + p[1], func() -> bool: return GameState.planets_reached.has(p[0]), func(v: bool) -> void: story(GameState.planets_reached, p[0], v), {"free": false}))
		out.append(flip("done:" + p[0], p[1] + " FINISHED", func() -> bool: return GameState.planets_done.has(p[0]), func(v: bool) -> void: story(GameState.planets_done, p[0], v), {"free": false}))
	out.append_array([key("records", "FILL THE ARCHIVE", func() -> String:
			for row: Array in Crew.EVIDENCE: Crew.record(row[0], "FILED BY THE DEV PANEL")
			return "ALL %d RECORDS" % Crew.EVIDENCE.size()),
		key("meet", "MEET EVERYBODY", func() -> String:
			for id: String in People.WHO: Crew.meet(id)
			for i in TerraLine.CITIES.size(): Crew.visit(i)
			return "THEY ALL KNOW YOU, AND YOU KNOW EVERY CITY"),
		key("wild", "FILL THE FIELD GUIDE", func() -> String:
			for id: String in Wildlife.LIST: Quests.flags["seen:" + id] = true
			Quests.changed.emit()
			return "EVERY ANIMAL, SEEN ONCE"),
		head("SIDE QUESTS", "TAKE: AS IF THEY GAVE IT TO YOU.   READY: ALL FOUND, HAND IT IN.   GO: TO ITS NEXT THING IN THIS LEVEL"),
		pick("q_planet", "SHOW", [["", "ALL"], ["arcadia", "ARCADIA"], ["tritus", "TRITUS"], ["earth", "TERRA"]], func() -> String: return planet, func(v: String) -> void: planet = v, {"free": true}),
		line("ALL OF THESE", "", [key("q_take_all", "TAKE", all_quests.bind(take)), key("q_ready_all", "READY", all_quests.bind(make_ready)),
			key("q_done_all", "DONE", all_quests.bind(make_done)), key("q_new_all", "NEW", all_quests.bind(make_new))])])
	for id: String in listed():
		var q: Dictionary = Quests.LIST[id]
		var how: Array = stand(id)
		var steps: Array = Quests.progress(id)
		out.append(line(q.title, "%s   %s   %d/%d   %d XP" % [how[0], str(People.name_of(q.from)), steps[0], steps[1], q.xp], [
			key("q_take:" + id, "TAKE", take.bind(id), {"on": func() -> bool: return Quests.active(id)}), key("q_ready:" + id, "READY", make_ready.bind(id), {"on": func() -> bool: return Quests.ready_to_hand_in(id)}),
			key("q_done:" + id, "DONE", make_done.bind(id), {"on": func() -> bool: return Quests.done(id)}), key("q_new:" + id, "NEW", make_new.bind(id)),
			key("q_go:" + id, "GO", go_quest.bind(id), {"off": func() -> bool: return things_of(id).is_empty(), "free": true, "shut": true})], {"tint": how[1]}))
	return out

func listed() -> Array: return Quests.ids("side").filter(func(id: String) -> bool: return planet == "" or Quests.LIST[id].planet == planet or Quests.LIST[id].get("after", "") == planet)

func stand(id: String) -> Array:
	if Quests.done(id): return ["DONE", PixelUI.GOOD]
	if Quests.ready_to_hand_in(id): return ["HAND IT IN", PixelUI.GOLD]
	if Quests.active(id): return ["ON IT", PixelUI.TEAL]
	return ["OFFERED", PixelUI.TEXT] if Quests.offered(id) else ["NOT YET", PixelUI.BORDER_DIM]

func story(set_of: Dictionary, id: String, yes: bool) -> void:
	if yes: set_of[id] = true
	else: set_of.erase(id)
	if yes and set_of == GameState.planets_done: GameState.planets_reached[id] = true
	if not yes and Quests.LIST.has(id) and Quests.done(id): make_new(id)
	GameState.save_planets()
	Quests.changed.emit()

func all_quests(what: Callable) -> String:
	for id: String in listed(): what.call(id)
	return "%d QUESTS" % listed().size()

func take(id: String) -> String:
	if Quests.done(id): make_new(id)
	Quests.state[id] = "active"
	Quests.tracked = id
	Quests.changed.emit()
	return Quests.LIST[id].title + ": " + Quests.next(id)

func make_ready(id: String) -> String:
	take(id)
	for s: Dictionary in Quests.LIST[id].steps:
		if s.has("find"):
			var have: Array = Quests.found.get(id, [])
			for i in int(s.find): if Quests.step(id, Quests.LIST[id].steps.find(s))[0] < int(s.find): have.append("%sdev%d" % [s.get("of", ""), i])
			while have.size() < int(s.find): have.append("dev%d" % have.size())
			Quests.found[id] = have
		elif s.has("read"): Quests.read[s.read] = true
		elif s.has("secret"): GameState.taken[Quests.HIDDEN + str(s.secret)] = true
		elif s.has("wild"): for animal: String in Wildlife.guide(): Quests.flags["seen:" + animal] = true
		elif s.has("flag"): Quests.flags[s.flag] = true
	Quests.changed.emit()
	return Quests.LIST[id].title + ": " + Quests.next(id)

func make_done(id: String) -> String:
	if Quests.done(id): return Quests.LIST[id].title + " IS DONE ALREADY"
	make_ready(id)
	Quests.finish(id)
	return Quests.LIST[id].title + ": " + Quests.reward(id)

## As if it had never been: its things lie there again too (once the level is loaded anew).
func make_new(id: String) -> String:
	Quests.state.erase(id)
	Quests.found.erase(id)
	Quests.paid.erase("quest:" + id)
	if Quests.tracked == id: Quests.tracked = ""
	for s: Dictionary in Quests.LIST[id].steps:
		if s.has("read"): Quests.read.erase(s.read)
		elif s.has("secret"): GameState.taken.erase(Quests.HIDDEN + str(s.secret))
		elif s.has("flag"): Quests.flags.erase(s.flag)
	Quests.changed.emit()
	return Quests.LIST[id].title + " IS NEW AGAIN. START THE LEVEL AGAIN TO FIND ITS THINGS IN THEIR PLACE"

## What of it is in this level: its things, its logs and hidden places, and who gave it.
func things_of(id: String) -> Array:
	if tools.player == null: return []
	scan()
	var q: Dictionary = Quests.LIST[id]
	return things.filter(func(t: Array) -> bool:
		var n: Node = t[2]
		if not is_instance_valid(n): return false
		if str(n.get("quest")) == id or (n.is_in_group("crew_station") and str(n.get("role")) == q.from): return true
		return q.steps.any(func(s: Dictionary) -> bool: return (n is LoreTerminal and s.get("read", "") == n.title) or s.get("secret", "") == String(n.name))).map(func(t: Array) -> Node: return t[2])

func go_quest(id: String) -> String:
	var to := things_of(id)
	round_trip[id] = (int(round_trip.get(id, -1)) + 1) % to.size()
	return visit(to[round_trip[id]]) + "   (%d OF %d)" % [round_trip[id] + 1, to.size()]

# ================================================================ WORLD
func page_world() -> Array:
	var no_day := func() -> bool: return not tools.has_day()
	var out := [head("TIME"),
		dial("pace", "GAME SPEED", func() -> float: return tools.pace, tools.set_pace, RANGE.pace, {"norm": 1.0, "say": times, "free": true}),
		flip("frozen", "FREEZE THE WORLD", func() -> bool: return tools.frozen, func(v: bool) -> void: tools.frozen = v, {"key": "CTRL+ ,   NEXT FRAME CTRL+ ."}),
		dial("hour", "TIME OF DAY", tools.hour, tools.set_hour, [0, tools.day_long() - 1.0, 1], {"off": no_day, "free": true}),
		flip("clock", "STOP THE CLOCK", func() -> bool: return tools.held_hour >= 0.0, func(v: bool) -> void: tools.held_hour = tools.hour() if v else -1.0, {"off": no_day})]
	var sea: bool = tools.ocean() != null
	for t: Array in ([["DAY", 30], ["DUSK", 112], ["NIGHT", 160], ["DAWN", 215]] if sea else [["DAY", 40], ["DUSK", 107], ["NIGHT", 165], ["DAWN", 224]]):
		out.append(key("hour:" + t[0].to_lower(), t[0], func() -> void: tools.set_hour(t[1]), {"off": no_day, "free": true, "shut": true}))
	var bay := panel.get_tree().get_first_node_in_group("harbour_traffic") as HarbourTraffic
	if bay != null:
		out.append(head("CALL A SHIP", "IT COMES INTO THE PICTURE AT ONCE"))
		for k: Array in [["liner", "CRUISE LINER", HarbourTraffic.LINERS], ["giant", "GIANT", HarbourTraffic.LINES], ["ferry", "FERRY", HarbourTraffic.FERRIES], ["cargo", "TO THE CRANES", HarbourTraffic.LINES], ["feeder", "FEEDER", HarbourTraffic.LINES], ["tug", "TUG", HarbourTraffic.TUGS]]:
			var keys := []
			for i: int in k[2].size(): keys.append(key("ship:%s:%d" % [k[0], i], k[2][i][0], call_ship.bind(bay, k[0], i), {"shut": true, "free": true}))
			out.append(line(k[1], "", keys))
		out.append(key("bay_clear", "EMPTY THE BAY", func() -> String:
			bay.ships.clear()
			bay.wait = 60.0
			return "CALM FOR A MINUTE", {"free": true, "shut": true}))
		var rail: FreightLine = panel.get_tree().get_first_node_in_group("north_sky").line
		out.append(head("CALL A FREIGHT TRAIN"))
		for i in RollingStock.ENGINES.size(): out.append(key("engine:%d" % i, RollingStock.ENGINES[i].name, func() -> void:
				rail.send(false)
				rail.train.engine = i, {"shut": true, "free": true}))
		out.append(key("engine:stop", "ONE THAT LOADS", func() -> void: rail.send(true), {"shut": true, "free": true}))
	var others := []
	for n in panel.get_tree().get_nodes_in_group("bullet_rail"): if n is BulletRail: others.append(key("bullet:%d" % others.size(), "BULLET TRAIN", func() -> void:
			for t: Dictionary in n.runs: if not t.on:
				t.wait = 0.0
				return, {"shut": true, "free": true}))
	if tools.level != null: for n in tools.level.find_children("*", "AndesSky", true, false): others.append(key("ore_train", "ORE TRAIN", func() -> void: n.ore.wait = 0.0, {"shut": true, "free": true, "off": func() -> bool: return n.ore.on}))
	if not others.is_empty(): out.append_array([head("CALL A TRAIN")] + others)
	out.append_array([head("SOUND", "FOR NOW ONLY: THE GAME'S OWN SETTINGS STAY"), flip("mute", "MUTE EVERYTHING", func() -> bool: return tools.mute, tools.set_mute)])
	for b in range(1, AudioServer.bus_count):
		out.append(dial("bus:" + AudioServer.get_bus_name(b).to_lower(), AudioServer.get_bus_name(b).to_upper(), func() -> float: return roundf(db_to_linear(AudioServer.get_bus_volume_db(b)) * 100.0), func(v: float) -> void: AudioServer.set_bus_volume_db(b, linear_to_db(maxf(v / 100.0, 0.0001))), [0, 150, 5], {"norm": 100.0, "free": true, "say": func(v: float) -> String: return "%d%%" % v}))
	return out

## A ship right at the edge of the picture. The medium ones make fast under the cranes.
func call_ship(bay: HarbourTraffic, kind: String, which: int) -> String:
	if kind == "cargo" and not bay.moored().is_empty(): return "SOMEBODY LIES THERE ALREADY. EMPTY THE BAY FIRST"
	var s: Dictionary = bay.berth(which) if kind == "cargo" else bay.send(kind, which)
	if kind != "cargo":
		var from: float = bay.view.position.x * HarbourTraffic.FAR
		var by: float = (from - s.long + 40.0 if s.way > 0.0 else from + bay.view.size.x - 40.0) - s.x
		s.x += by
		if kind == "giant" or kind == "liner": for t: Dictionary in bay.ships.slice(-2): if t.led: t.x += by
	return ""

# ================================================================ MERCHANT
func page_merchant() -> Array:
	var stop: TraderStop = panel.stop()
	var out := [say(merchant, {"tint": PixelUI.GOLD}),
		key("bring", "LAND HERE NOW", panel.land_here, {"off": func() -> bool: return stop == null, "shut": true}),
		key("stock", "NEW THINGS", func() -> String:
			if Trader.city == "": Trader.fly_on()
			else: Trader.restock()
			return "HE HAS: " + ", ".join(Trader.stock.map(func(k: String) -> String: return Goods.title(k.get_slice(":", 0), k.get_slice(":", 1))))),
		key("on", "SEND HIM ON", func() -> String:
			Trader.fly_on()
			return "MERCHANT AT " + Trader.city_name(), {"off": func() -> bool: return Trader.city == ""}),
		head("GO TO A CITY AND WATCH HIM LAND")]
	for c: Dictionary in TerraLine.CITIES: out.append(key("go:" + c.id, c.name, func() -> void:
			come(c.id)
			TerraLine.arriving = c.id
			panel.travel(c.scene, false, true), {"tint": c.color}))
	if not Trader.stock.is_empty(): out.append(head("ON HIS COUNTER"))
	for i in Trader.stock.size():
		var k: String = Trader.stock[i]
		var kind := k.get_slice(":", 0)
		var id := k.get_slice(":", 1)
		out.append(line(Goods.title(kind, id), "%s %s   %d STYLE COINS%s%s" % [Goods.TIERS[Goods.tier(kind, id)], Goods.KIND_NAMES[kind], Trader.price(i), "   HIS DEAL" if Trader.deal == i else "", "   YOURS" if Trader.sold(i) else ""], [
			key("own:%d" % i, "OWN IT", func() -> String:
				Suits.owned[k] = true
				Suits.changed.emit()
				return Goods.title(kind, id) + " IS YOURS", {"on": func() -> bool: return Suits.owned.has(k)}),
			key("try:%d" % i, "PUT IT ON", func() -> String:
				Suits.owned[k] = true
				Suits.put_on(kind, id)
				return "FOR " + Goods.fits(kind, id)),
			key("deal:%d" % i, "DEAL", func() -> String:
				Trader.deal = i
				Trader.changed.emit()
				return "NOW THIS ONE IS CHEAPER", {"on": func() -> bool: return Trader.deal == i})], {"tint": Goods.COLORS[Goods.tier(kind, id)]}))
	return out

## He is in that city, about to come down, with new things.
func come(to: String) -> void:
	Trader.fly_on(to)
	Trader.told = true

# ================================================================ VIEW
func page_view() -> Array:
	var out := [head("OVER THE PICTURE"),
		flip("numbers", "NUMBERS", func() -> bool: return tools.numbers, func(v: bool) -> void: tools.numbers = v, {"key": "CTRL+N"}),
		flip("outlines", "SOLID THINGS", func() -> bool: return tools.outlines, tools.set_outlines, {"key": "CTRL+O"}),
		flip("names", "NAMES UNDER THE MOUSE", func() -> bool: return tools.names, func(v: bool) -> void: tools.names = v, {"key": "CTRL+I"}),
		flip("no_hud", "HIDE THE HUD", func() -> bool: return tools.no_hud, tools.set_hud, {"key": "CTRL+H"}),
		say("SOLID THINGS:  BLUE IS SOLID,  GOLD FEELS YOU,  RED IS DEADLY,  GREEN MOVES", {"tint": PixelUI.TEXT_DIM, "fs": 10}),
		head("CAMERA", "WASD MOVES IT, SHIFT FASTER, THE WHEEL ZOOMS. WITH THE WORLD FROZEN IT IS A PHOTO MODE"),
		flip("eye", "FREE CAMERA", func() -> bool: return tools.eye != null, tools.set_eye, {"key": "CTRL+B"}),
		dial("zoom", "ZOOM", zoom, set_zoom, RANGE.zoom, {"say": times, "free": true, "off": func() -> bool: return tools.eye == null and (no_cadet() or tools.player.camera == null)}),
		key("photo", "TAKE A PICTURE", panel.photo, {"free": true, "shut": true}), key("photos", "OPEN THEIR FOLDER", panel.open_photos, {"free": true}),
		head("RIGHT NOW")]
	for i in tools.facts().size(): out.append(say(func() -> String:
			var f: Array = tools.facts()
			return "" if i >= f.size() else "%s:   %s" % f[i], {"tint": PixelUI.TEXT_DIM}))
	return out

func zoom() -> float: return tools.eye_zoom if tools.eye != null else (tools.player.base_zoom if tools.player != null else 1.0)
func set_zoom(v: float) -> void:
	if tools.eye != null: tools.eye_zoom = v
	else: tools.player.base_zoom = v

# ================================================================ SAVES
func page_saves() -> Array:
	var out := [head("PUT BACK", "THE FIRST CHANGE YOU MAKE HERE KEEPS A COPY OF YOUR GAME"),
		key("back_too", "PUT MY GAME BACK", panel.put_back, {"free": true, "tint": PixelUI.GOLD, "off": func() -> bool: return panel.before.is_empty()}),
		key("back_old", "THE COPY FROM LAST TIME", panel.put_old_back, {"off": func() -> bool: return panel.older.is_empty()}),
		head("YOUR SAVES", "THE WHOLE GAME, THE LEVEL AND WHERE YOU STAND IN IT")]
	for i in panel.SLOTS:
		var s: Dictionary = panel.slots.get(i, {})
		var keys := [key("save:%d" % i, "SAVE", panel.save_slot.bind(i), {"free": true})]
		if not s.is_empty(): keys = [key("load:%d" % i, "LOAD", panel.load_slot.bind(i), {"tint": PixelUI.GOOD})] + keys + [key("erase:%d" % i, "ERASE", panel.erase_slot.bind(i), {"free": true})]
		out.append(line("%d   %s" % [i + 1, s.get("place", "EMPTY")], s.get("about", ""), keys, {"tint": PixelUI.GOOD if not s.is_empty() else PixelUI.BORDER_DIM, "ink": PixelUI.TEXT if not s.is_empty() else PixelUI.TEXT_DIM}))
	out.append_array([head("READY-MADE GAMES", "TO SEE THE GAME AS SOMEBODY WHO GOT THIS FAR"),
		key("made:new", "BRAND NEW", panel.ready_made.bind("new")), key("made:arcadia", "ARCADIA FINISHED", panel.ready_made.bind("arcadia")),
		key("made:tritus", "TRITUS FINISHED", panel.ready_made.bind("tritus")), key("made:all", "EVERYTHING THERE IS", panel.ready_made.bind("all"))])
	return out
