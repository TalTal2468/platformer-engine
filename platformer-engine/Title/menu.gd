extends CanvasLayer
## Autoload: Menu. ESC in any level, on the crew deck or on the star map: the game stops and the pause menu opens. It also
## keeps the settings (the title screen shows the same pages), in a file of their own, which a new game leaves alone.
## ESC still closes whatever screen is open and skips the films; the menu only opens when there is nothing else to leave.

const TITLE := "res://Title/title.tscn"
const SHIP := "res://Ship/ship.tscn"
const TUTORIAL := "res://level_1.tscn"

var settings := {"all": 10, "world": 10, "voice": 10, "full": false, "gloves": true}
var path := "user://settings.json"
var pages := MenuPages.new()
var dim := ColorRect.new()
var owns_pause := false
var calm := false                  # as of the last frame: the cadet is just playing, so ESC is for us
var place := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	for bus in ["World", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.set_bus_send(AudioServer.get_bus_index(Sfx.nature_bus()), &"World")      # (cutscenes hush Nature itself)
	get_tree().node_added.connect(func(n: Node) -> void: if n is Narrator: (n as Narrator).bus = &"Voice")
	load_settings()
	dim.color = Color(0.02, 0.03, 0.06, 0.7)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pages)
	pages.beside = draw_beside
	pages.chosen.connect(choose)
	pages.closed.connect(close)
	hide()

# ---------------------------------------------------------------- opening and closing
func can_open() -> bool:
	var scene := get_tree().current_scene
	if scene == null or get_tree().paused: return false
	if scene.has_method("at_rest"): return scene.at_rest()                 # the star map
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.is_dead: return false
	var boat := get_tree().get_first_node_in_group("sea_sub")
	if boat != null and boat.get("piloted") and not Letterbox.cutscene(self): return true
	return not Letterbox.busy(self)

func _process(_delta: float) -> void:
	calm = can_open()
	if visible: pages.position = ((get_viewport().get_visible_rect().size - pages.size) / 2.0).round()

func _unhandled_input(event: InputEvent) -> void:
	if calm and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		open()

func open() -> void:
	if owns_pause or not can_open(): return
	owns_pause = true
	calm = false
	get_tree().paused = true
	place = where()
	pages.entries = [["resume", "RESUME"], ["settings", "SETTINGS"], ["controls", "CONTROLS"]]
	if link() != null: pages.entries.append(["ship", "BACK TO THE SHIP"])
	pages.entries.append_array([["title", "TITLE SCREEN"], ["quit", "QUIT GAME"]])
	pages.first_size = Vector2(760, 350)
	pages.show_page("first")
	show()
	pages.blip(880.0)

func close() -> void:
	if not owns_pause: return
	owns_pause = false
	hide()
	get_tree().paused = false

## The way back to the ship, where there is one.
func link() -> PlanetLink:
	for n: PlanetLink in get_tree().current_scene.find_children("*", "PlanetLink", true, false): if n.always or n.revisit: return n
	return null

func where() -> String:
	var scene := get_tree().current_scene
	for c: Dictionary in TerraLine.CITIES: if c.scene == scene.scene_file_path: return c.name + ", " + c.land
	for pl: Dictionary in StarSystem.PLANETS: if pl.scene == scene.scene_file_path: return pl.name
	return {SHIP: "THE STAR MAP", "res://Ship/crew_deck.tscn": "YOUR SHIP", TUTORIAL: "TRAINING"}.get(scene.scene_file_path, "")

func choose(id: String) -> void:
	var on_planet := link() != null
	var sure: bool = pages.page == "ask"
	match id:
		"resume": close()
		"ship", "title", "quit":
			if on_planet and not sure:
				pages.ask(id, "LEAVE NOW?", "Coins, quests, upgrades and finds are saved. Puzzles you are in the middle of start over the next time you land.".to_upper(), {"ship": "YES, TO THE SHIP", "title": "YES, TO THE TITLE", "quit": "YES, QUIT"}[id])
				return
			Progress.save_all()
			var way := link()
			if id == "quit": get_tree().quit()
			else:
				close()
				if id == "ship": way.leave()
				else: get_tree().change_scene_to_file.call_deferred(TITLE)

## Next to the list: where the cadet is, how far along, and what they were doing.
func draw_beside(on: MenuPages) -> void:
	var x := 356.0
	on.draw_rect(Rect2(x - 18, 74, 2, 252), PixelUI.BORDER_DIM)
	on.words(Vector2(x, 92), place, 20, PixelUI.TEAL)
	on.words(Vector2(x, 126), Quests.rank_name(), 30, PixelUI.GOLD)
	var r := Quests.rank()
	var top := r + 1 >= Quests.RANKS.size()
	var low: int = Quests.RANKS[r][1]
	var high: int = Quests.xp if top else Quests.RANKS[r + 1][1]
	on.draw_rect(Rect2(x, 138, 210, 10), PixelUI.BORDER_DIM)
	on.draw_rect(Rect2(x, 138, roundf(210.0 * (1.0 if top else clampf(float(Quests.xp - low) / (high - low), 0.0, 1.0))), 10), PixelUI.GOOD)
	on.words(Vector2(x + 222, 149), "%d XP" % Quests.xp if top else "%d / %d XP" % [Quests.xp, high], 20, PixelUI.TEXT_DIM)
	on.words(Vector2(x, 163), Suits.next_line(), 10, PixelUI.TEAL)
	on.words(Vector2(x, 190), "%d COINS     %d STYLE" % [GameState.coins, GameState.style_coins])
	var id: String = Quests.tracked
	if id == "": for m: String in Quests.ids("main"): if Quests.active(m): id = m
	if id == "" or not Quests.active(id): return
	on.words(Vector2(x, 226), Quests.LIST[id].title, 20, PixelUI.TEAL)
	on.draw_multiline_string(PixelUI.font(), Vector2(x, 252), Quests.next(id), HORIZONTAL_ALIGNMENT_LEFT, on.size.x - x - 24.0, 20, 3, PixelUI.TEXT)

# ---------------------------------------------------------------- settings
func embedded() -> bool: return Engine.is_embedded_in_editor()

func change(id: String, value: Variant) -> void:
	settings[id] = value
	apply()
	if not GameState.saving: return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(settings))

func apply() -> void:
	for e: Array in [["all", "Master"], ["world", "World"], ["voice", "Voice"]]:
		var i := AudioServer.get_bus_index(e[1])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pow(settings[e[0]] / 10.0, 1.5), 0.0001)))
		AudioServer.set_bus_mute(i, settings[e[0]] == 0)
	if DisplayServer.get_name() == "headless" or embedded() or not GameState.saving: return
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if settings.full != is_full: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.full else DisplayServer.WINDOW_MODE_MAXIMIZED)

func load_settings() -> void:
	if GameState.saving and FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			for id: String in ["all", "world", "voice"]: if d.get(id) is float: settings[id] = clampi(int(d[id]), 0, 10)
			settings.full = d.get("full", false) == true
			settings.gloves = d.get("gloves", true) == true
	apply()
