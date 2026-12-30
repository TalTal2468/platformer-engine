extends Node
## Autoload: Trader. The merchant who flies from city to city on TERRA in a ship of his own. Every few puzzles and quests he
## turns up in another one, with four things nobody else sells (Goods), one of them always cheaper, and one skin for one
## of the cadet's drones, which never is.
## What he brings is drawn at random from a bank that is dealt out like cards: whatever isn't bought goes back in when the
## bank runs out, so everything comes round again. He never leaves while the cadet is in the city he is in.
signal changed

const EVERY := 3                     # puzzles and quests until he flies on
const STOCK := 4
const DEAL := 0.2                    # off the price of one of them
const BANKS := {"skins": ["skin"], "small": ["hat", "trim", "paint", "face"], "drones": ["drone"]}

var city := ""                       # where he is ("": he hasn't come yet)
var stock := []                      # ["skin:spartan", ...]
var deal := -1                       # which of them is cheaper (-1: none)
var landed := false                  # the cadet has seen him come down here
var since := 0                       # how much was solved when he came
var bank := {"skins": [], "small": [], "drones": []}        # what is still to come before it is shuffled again
var told := false
var wait := 3.0

func _ready() -> void:
	Quests.changed.connect(look_round)
	get_tree().scene_changed.connect(look_round, CONNECT_DEFERRED)
	if OS.is_debug_build(): add_child(preload("res://Dev/dev_panel.gd").new())

## Puzzles and quests done so far.
func solved() -> int:
	return Quests.paid.keys().filter(func(k: String) -> bool: return k.begins_with("puzzle:")).size() + Quests.LIST.keys().filter(func(q: String) -> bool: return Quests.done(q)).size()

func to_go() -> int: return maxi(EVERY - (solved() - since), 0)

func here() -> bool:
	var stop := get_tree().get_first_node_in_group("trader_stop")
	return stop != null and stop.city == city

func look_round() -> void:
	if to_go() == 0 and GameState.ship_seen and not here(): fly_on()

## To another city, with other things.
func fly_on(to := "") -> void:
	var others := TerraLine.CITIES.map(func(c: Dictionary) -> String: return c.id).filter(func(id: String) -> bool: return id != city)
	city = to if to != "" else others.pick_random()
	since = solved()
	landed = false
	told = false
	restock()

func restock() -> void:
	stock = draw_from("skins", 1)
	stock += draw_from("small", STOCK - stock.size())
	if stock.size() < STOCK: stock += draw_from("skins", STOCK - stock.size())
	stock.shuffle()
	deal = randi() % stock.size() if not stock.is_empty() else -1
	stock += draw_drone()              # always the last one, and never the cheaper one
	changed.emit()

## Not what is bought already, nor a skin for a suit that isn't open yet.
func wanted(key: String) -> bool:
	var k := key.split(":")
	return not Suits.owned.has(key) and (k[0] != "skin" or Suits.open(Goods.SETS[k[1]].suit)) and not stock.has(key) and (k[0] != "drone" or has_drone(Goods.whose(k[1])))

## Skins are for drones the cadet has. Without any yet: for Ojos, who most begin with.
func has_drone(id: String) -> bool:
	return Upgrades.get_level(id) > 0 or (id == "ojos" and not Field.DRONES.any(func(d: String) -> bool: return Upgrades.get_level(d) > 0))

## The next drone skin. The others stay in the bank, so a drone bought today can have its turn tomorrow.
func draw_drone() -> Array:
	for again in 2:
		for i in range(bank.drones.size() - 1, -1, -1): if wanted(bank.drones[i]): return [bank.drones.pop_at(i)]
		bank.drones = Goods.keys(["drone"]).filter(func(k: String) -> bool: return not Suits.owned.has(k))
		bank.drones.shuffle()
	return []

## What was on the counter lately waits at the bottom of the next bag, so nothing stays away for long, however much there is.
var lately := {}
func draw_from(which: String, n: int) -> Array:
	var old: Array = lately.get_or_add(which, [])
	var out := []
	var shuffled := false
	while out.size() < n:
		if bank[which].is_empty():
			if shuffled: break
			shuffled = true
			bank[which] = Goods.keys(BANKS[which]).filter(func(k: String) -> bool: return wanted(k) and not out.has(k))
			bank[which].shuffle()
			var again: Array = old.slice(-int(bank[which].size() / 2.0)) if bank[which].size() > 1 else []
			bank[which] = bank[which].filter(func(k: String) -> bool: return k in again) + bank[which].filter(func(k: String) -> bool: return k not in again)
			if bank[which].is_empty(): break
		var key: String = bank[which].pop_back()
		if wanted(key) and not out.has(key):
			out.append(key)
			old.erase(key)
			old.append(key)
	return out

func full_price(i: int) -> int:
	var k: PackedStringArray = stock[i].split(":")
	return Goods.price(k[0], k[1])
func price(i: int) -> int: return full_price(i) if i != deal else ceili(full_price(i) * (1.0 - DEAL))
func sold(i: int) -> bool: return Suits.owned.has(stock[i])

func buy(i: int) -> bool:
	if i < 0 or i >= stock.size() or sold(i) or not GameState.spend_style(price(i)): return false
	var k: PackedStringArray = stock[i].split(":")
	Suits.owned[stock[i]] = true
	Suits.put_on(k[0], k[1])
	changed.emit()
	return true

func city_name() -> String: return TerraLine.find(city).get("name", "")

## Says where he is, once, as soon as the cadet is about.
func _process(delta: float) -> void:
	if told or city == "": return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not player.can_move or Letterbox.busy(self) or not GameState.ship_seen: wait = 3.0
	wait -= delta
	if wait > 0.0: return
	told = true
	wait = 3.0
	if not landed and not here(): Quests.toast.emit("MERCHANT AT " + city_name(), "TAKE THE BULLET LINE. ONE THING IS CHEAPER, AND HE HAS A DRONE SKIN", PixelUI.GOLD)

# ---------------------------------------------------------------- kept on disk by Progress
func pack() -> Dictionary: return {"city": city, "stock": stock, "deal": deal, "landed": landed, "since": since, "bank": bank}

func unpack(d: Dictionary) -> void:
	var real := func(v: Variant, kinds: Array) -> Array: return Progress.as_set(v).keys().filter(func(k: Variant) -> bool: return k is String and k in Goods.keys(kinds))
	city = str(d.get("city", ""))
	if TerraLine.find(city).is_empty(): city = ""
	stock = real.call(d.get("stock"), Goods.ALL)
	deal = clampi(int(d.get("deal", -1)), -1, STOCK - 1)
	if deal >= 0 and (deal >= stock.size() or stock[deal].begins_with("drone:")): deal = -1
	landed = d.get("landed", false) == true
	since = int(d.get("since", 0))
	var was := Progress.as_dict(d.get("bank"))
	for b: String in BANKS: bank[b] = real.call(was.get(b), BANKS[b])
	if city != "" and not stock.is_empty() and not stock.any(func(k: String) -> bool: return k.begins_with("drone:")): stock += draw_drone()      # (saved before he had them)
	told = false
	if city != "" and stock.is_empty(): restock()
	changed.emit()
	look_round()
