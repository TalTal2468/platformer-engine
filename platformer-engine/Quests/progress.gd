extends Node
## Autoload: Progress. Keeps what the cadet has earned on disk: coins, wood, upgrades, drones, the crew deck, quests.
## (Which planets are open has a file of its own: GameState.save_planets.) Puzzles inside a planet start afresh on every visit.
## It writes a second after something changed, and on the way out. Never while a tool script or a test runs the game.
## A new thing to remember is one more line in pack() and one in unpack().

const WAIT := 1.0
var path := "user://progress.json"
var due := -1.0
var begun := false         # a game was started from the title screen
var aboard := false        # (what was last saved of GameState.ship_seen)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_all()
	aboard = GameState.ship_seen
	for s: Signal in [GameState.coins_changed, GameState.wood_changed, GameState.style_changed]: s.connect(func(_n: int) -> void: touch())
	for s: Signal in [Upgrades.changed, Field.swapped, Crew.changed, Quests.changed, Suits.changed, Trader.changed]: s.connect(touch)

func touch() -> void:
	if due < 0.0: due = WAIT

func _process(delta: float) -> void:
	if GameState.ship_seen != aboard:
		aboard = GameState.ship_seen
		touch()
	if due < 0.0: return
	due -= delta
	if due < 0.0: save_all()

func _exit_tree() -> void:
	if due >= 0.0: save_all()

func pack() -> Dictionary:
	return {"version": 1, "begun": begun, "ship": GameState.ship_seen or not GameState.planets_reached.is_empty(),
		"coins": GameState.coins, "wood": GameState.wood_count, "style": GameState.style_coins, "taken": GameState.taken.keys(),
		"upgrades": Upgrades.levels, "main": Field.active, "support": Field.support,
		"archive": Crew.archive, "met": Crew.met.keys(), "cities": Crew.cities.keys(), "trim": Crew.trim, "owned": Crew.owned.keys(),
		"installed": Crew.installed, "quests": Quests.pack(), "suits": Suits.pack(), "trader": Trader.pack(), "grove": GameState.grove}

func unpack(d: Dictionary) -> void:
	begun = d.get("begun", false) == true
	GameState.ship_seen = d.get("ship", false) == true or not GameState.planets_reached.is_empty()
	GameState.coins = maxi(int(d.get("coins", 0)), 0)
	GameState.wood_count = maxi(int(d.get("wood", 0)), 0)
	GameState.style_coins = maxi(int(d.get("style", 0)), 0)
	GameState.taken = as_set(d.get("taken"))
	Upgrades.levels.clear()
	var levels := as_dict(d.get("upgrades"))
	for id: String in levels: if Upgrades.DEFS.has(id): Upgrades.levels[id] = clampi(int(levels[id]), 0, Upgrades.get_max_level(id))
	Field.active = ""
	Field.support = ""
	for slot in 2:
		var id := str(d.get(["main", "support"][slot], ""))
		if id != "" and Field.owned(id): Field.equip(id, slot)
	Crew.archive = as_dict(d.get("archive"))
	Crew.met = as_set(d.get("met"))
	Crew.cities.clear()
	for c: Variant in as_set(d.get("cities")): Crew.cities[int(c)] = true
	Crew.trim = clampi(int(d.get("trim", 0)), 0, Crew.PALETTES.size() - 1)
	Crew.owned = as_set(d.get("owned"))
	Crew.installed = as_dict(d.get("installed"))
	Quests.unpack(as_dict(d.get("quests")))
	Suits.unpack(as_dict(d.get("suits")))
	Trader.unpack(as_dict(d.get("trader")))
	GameState.grove = as_dict(d.get("grove"))

static func as_dict(v: Variant) -> Dictionary: return v if v is Dictionary else {}

static func as_set(v: Variant) -> Dictionary:
	var out := {}
	if v is Array: for k: Variant in v: out[k] = true
	return out

func load_all() -> void:
	if not GameState.saving or not FileAccess.file_exists(path): return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary: unpack(d)
	else: DirAccess.copy_absolute(path, path + ".broken")            # unreadable: put aside, never simply written over

func save_all() -> void:
	due = -1.0
	if not GameState.saving: return
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)      # written whole first, so a crash can't leave half a file
	if file == null: return
	file.store_string(JSON.stringify(pack()))
	file.close()
	DirAccess.rename_absolute(path + ".new", path)

## Is there anything to go on with?
func has_game() -> bool: return begun or not GameState.planets_reached.is_empty() or GameState.ship_seen

## Where one goes on: aboard the ship, or in the tutorial until one has been there.
func where_to() -> String: return Menu.SHIP if GameState.ship_seen or not GameState.planets_reached.is_empty() else Menu.TUTORIAL

func begin() -> void:
	begun = true
	touch()

## A new game: everything forgotten, the planets too. The old one is put aside, as .old files.
func start_over() -> void:
	if GameState.saving:
		if due >= 0.0: save_all()
		for f: String in [path, GameState.save_path]: if FileAccess.file_exists(f): DirAccess.copy_absolute(f, f + ".old")
	unpack({})
	GameState.planets_done.clear()
	GameState.planets_reached.clear()
	GameState.ship_seen = false
	GameState.news = ""
	Upgrades.reset()
	GameState.save_planets()
	save_all()
