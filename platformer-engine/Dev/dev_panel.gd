extends CanvasLayer
## Playtesting, only in debug runs (never in an exported game): CTRL+M anywhere opens this panel. TAB goes from page to
## page, typing searches all of them, "/" calls something by its name in the code. What is on the pages stands in
## dev_pages.gd, what stays switched on while one plays in dev_tools.gd, how a key or a dial looks in dev_cell.gd.
## What it changes is saved like everything else, so the first change keeps a copy of the game as it was, and PUT MY GAME
## BACK returns to it.
const Pages := preload("res://Dev/dev_pages.gd")
const Tools := preload("res://Dev/dev_tools.gd")
const Cell := preload("res://Dev/dev_cell.gd")
const PAGE := Vector2(1120, 620)
const SIDE := 176.0                       # the list of pages
const TAB := 42.0
const BODY := Rect2(192, 68, 912, 484)
const FIND := Rect2(192, 14, 560, 36)
const BEFORE := "user://progress.before_dev.json"
const SLOTS := 6
const FILMS := ["res://Decor/terra/retrania_intro.gd", "res://Decor/terra/cape/cape_intro.gd", "res://Decor/terra/cusco/cusco_intro.gd", "res://Decor/terra/nordhavn/nord_intro.gd", "res://Decor/terra/solhara/sol_intro.gd"]
const NAMES := ["GameState", "Upgrades", "Field", "Crew", "Quests", "Suits", "Trader", "Progress", "Menu"]
## A picture for each page, 9 by 9.
const ICONS := {
	"quick": "....###.....###.....###.....######.....###.....###.....###......##.......#.......",
	"travel": "..#####...#.....#..#.###.#..#.###.#..#.....#...#...#.....#.#.......#.............",
	"cadet": "..#####...#.....#..#.###.#..#.###.#..#.....#...#####....#...#....#...#...##...##.",
	"gear": "...#.#....#######..#.....#.##.###.##.#.#.#.#.##.###.##.#.....#..#######....#.#...",
	"suits": "..##.##...#######.############...###.##...##...#####....#####....##.##...###.###.",
	"quests": ".#######..#.....#..#.###.#..#.....#..#.###.#..#.....#..#.##..#..#.....#..#######.",
	"world": "..#####...#..#..#.#...#...###########...#...###########...#...#.#..#..#...#####..",
	"merchant": ".#######.#########.#.#.#.#..#.....#..#.....#..#######..#.....#..#.....#..........",
	"view": ".............###.....##.##...#..#..#.#..###..#.#..#..#...##.##.....###...........",
	"saves": "########.#.####.###.####..##.......##.#####.##.#...#.##.#...#.##.#...#.##########"}

var pages := Pages.new()
var tools := Tools.new()
var screen := Control.new()
var page := Control.new()
var scroll := ScrollContainer.new()
var flow := Control.new()
var hint := Label.new()
var tab := "quick"
var query := ""
var note := ""
var owns_pause := false
var before := {}                  # the game as it was before the first thing done here
var older := {}                   # the copy an earlier sitting left
var folder := "user://dev"
var pins := []                    # ids
var recent := []
var spots := {}                   # scene -> [[name, x, y], ...]
var slots := {}
var answers := []                 # what was asked with "/", and what came back
var wait := 0.0
var over := ""                    # the tab under the mouse

func _ready() -> void:
	name = "DevPanel"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 70
	pages.panel = self
	pages.tools = tools
	add_child(tools)
	add_child(screen)
	screen.hide()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.7)
	screen.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(page)
	page.size = PAGE
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page)
	page.gui_input.connect(on_page)
	page.mouse_exited.connect(func() -> void: over = ""; page.queue_redraw())
	page.add_child(scroll)
	scroll.position = BODY.position
	scroll.size = BODY.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: page.queue_redraw())
	scroll.add_child(flow)
	flow.mouse_filter = Control.MOUSE_FILTER_PASS
	hint.text = "DEV  CTRL+M  PANEL"
	PixelUI.apply_label(hint, 10, Color(1, 1, 1, 0.5))
	add_child(hint)
	hint.hide()
	if not GameState.saving: folder = "user://dev_test"
	read_files()

func _exit_tree() -> void: Cell.letters = null

func _process(delta: float) -> void:
	if owns_pause: page.queue_redraw()
	wait -= delta
	if wait > 0.0: return
	wait = 0.5
	var scene := get_tree().current_scene
	hint.visible = scene != null and get_tree().get_first_node_in_group("trader_stop") != null and not Letterbox.busy(self)      # (the planets have a line of their own)
	hint.position = hint.get_viewport_rect().size - Vector2(hint.size.x + 12.0, 22.0)

# ================================================================ keys and mouse
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not owns_pause: mouse(event)
	var k := event as InputEventKey
	if k == null or not k.pressed: return
	if k.physical_keycode == KEY_M and k.ctrl_pressed:
		get_viewport().set_input_as_handled()
		if k.echo: return
		if owns_pause: close()
		else: open()
	elif owns_pause:
		get_viewport().set_input_as_handled()
		typed(k)
	elif not k.echo and (not get_tree().paused or tools.frozen) and shortcut(k): get_viewport().set_input_as_handled()

func mouse(b: InputEventMouseButton) -> void:
	if get_tree().paused and not tools.frozen: return
	if tools.eye != null and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		tools.eye_zoom = clampf(tools.eye_zoom * (1.15 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 0.05, 12.0)
		get_viewport().set_input_as_handled()
	elif tools.blink and tools.player != null and b.button_index == MOUSE_BUTTON_MIDDLE:
		var at := get_viewport().canvas_transform.affine_inverse() * get_viewport().get_mouse_position()
		var spawn: Vector2 = tools.player.get_node("PlayerSpawnPoint").global_position
		tools.put(at)
		tools.player.get_node("PlayerSpawnPoint").global_position = spawn      # (only a hop: the checkpoint stays)
		get_viewport().set_input_as_handled()

## The shortcuts while one plays. Letters the game has no use for with CTRL.
func shortcut(k: InputEventKey) -> bool:
	var code := k.physical_keycode
	if k.alt_pressed and not k.ctrl_pressed and code >= KEY_1 and code <= KEY_9:
		if code - KEY_1 >= pins.size(): return false
		var it := find_item(pins[code - KEY_1])
		if it.is_empty(): return false
		if it.kind in ["key", "flip"]: press(it.id)
		else: tools.tell("%s IS A DIAL. OPEN THE PANEL FOR IT" % it.text)
		if it.kind == "flip": tools.tell("%s: %s" % [it.text, "ON" if it.now.call() else "OFF"])
		return true
	if not k.ctrl_pressed or k.alt_pressed: return false
	match code:
		KEY_Y: quick_flip("fly")
		KEY_N: quick_flip("numbers")
		KEY_O: quick_flip("outlines")
		KEY_I: quick_flip("names")
		KEY_H: quick_flip("no_hud")
		KEY_B: quick_flip("eye")
		KEY_COMMA:
			tools.set_frozen(not tools.frozen)
			tools.tell("FROZEN.  CTRL+ .  NEXT FRAME" if tools.frozen else "ON IT GOES")
		KEY_PERIOD: tools.step()
		KEY_C:
			if not tools.names: return false
			tools.tell(tools.copy_path())
		_: return false
	return true

func quick_flip(id: String) -> void:
	var it := find_item(id)
	it.put.call(not it.now.call())
	tools.tell("%s: %s" % [it.text, "ON" if it.now.call() else "OFF"])

func typed(k: InputEventKey) -> void:
	var on := get_viewport().gui_get_focus_owner()
	var cell: Control = on if on != null and flow.is_ancestor_of(on) else null
	match k.physical_keycode:
		KEY_ESCAPE:
			if k.echo: return
			if query != "": search("")
			else: close()
		KEY_TAB: if not k.echo: show_tab(Pages.PAGES[posmod(tab_at() + (-1 if k.shift_pressed else 1), Pages.PAGES.size())][0])
		KEY_UP: go_focus(cell, SIDE_TOP)
		KEY_DOWN: go_focus(cell, SIDE_BOTTOM)
		KEY_LEFT, KEY_RIGHT:
			var way := 1 if k.physical_keycode == KEY_RIGHT else -1
			if cell != null and cell.item.kind in ["dial", "pick"]: cell.turn(way)
			else: go_focus(cell, SIDE_RIGHT if way > 0 else SIDE_LEFT)
		KEY_PAGEUP: scroll.scroll_vertical -= int(BODY.size.y) - 60
		KEY_PAGEDOWN: scroll.scroll_vertical += int(BODY.size.y) - 60
		KEY_ENTER, KEY_KP_ENTER:
			if k.echo: return
			if query.begins_with("/"): ask(query.substr(1).strip_edges())
			elif cell != null: cell.press()
		KEY_BACKSPACE:
			if query != "": search("" if k.ctrl_pressed else query.left(-1))
			elif cell != null: cell.back()
		KEY_DELETE: if cell != null and not k.echo: pin(cell.item.id)
		_:
			if k.unicode >= 32 and not k.ctrl_pressed and not (k.unicode == 32 and query == ""): search(query + char(k.unicode))

func go_focus(from: Control, side: Side) -> void:
	var to: Control = from.find_valid_focus_neighbor(side) if from != null else null
	if from == null: for c in flow.get_children(): if c.focus_mode == Control.FOCUS_ALL and c.position.y + c.size.y > scroll.scroll_vertical:
		to = c
		break
	if to == null or not flow.is_ancestor_of(to): return
	to.grab_focus()
	scroll.ensure_control_visible(to)
	if to.position.y < 90.0: scroll.scroll_vertical = 0

func on_page(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var was := over
		over = tab_under(event.position)
		if over != was: page.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and tab_under(event.position) != "": show_tab(tab_under(event.position))

func tab_under(at: Vector2) -> String:
	var i := floori((at.y - 68.0) / TAB)
	return Pages.PAGES[i][0] if at.x < SIDE and i >= 0 and i < Pages.PAGES.size() else ""

func tab_at() -> int: return Pages.PAGES.map(func(p: Array) -> String: return p[0]).find(tab)

# ================================================================ open and shut
func open() -> void:
	if owns_pause or (get_tree().paused and not tools.frozen) or get_tree().current_scene == null: return
	owns_pause = true
	get_tree().paused = true
	note = ""
	query = ""
	pages.scanned = null
	screen.show()
	build(true)

func close() -> void:
	if not owns_pause: return
	owns_pause = false
	screen.hide()
	get_viewport().gui_release_focus()
	get_tree().paused = tools.frozen

func show_tab(id: String) -> void:
	tab = id
	query = ""
	note = ""
	build(true)
	blip(660.0)

func search(what: String) -> void:
	query = what
	build(true)

func blip(f: float) -> void: Sfx.play(self, ShipSfx.blip(f), -20.0)

# ================================================================ the pages
## All there is on all the pages: [page, heading, thing]. (Not the first page: it only shows what the others have.)
func everything(but := "") -> Array:
	var out := []
	for p: Array in Pages.PAGES:
		if p[0] == but or (p[0] == "quick" and but == ""): continue
		var under := ""
		for it: Dictionary in pages.page(p[0]):
			if it.kind == "head": under = it.text
			elif it.kind == "line": for k: Dictionary in it.keys: out.append([p[1], it.text, k])
			elif it.kind != "say": out.append([p[1], under, it])
	return out

func find_item(id: String, but := "") -> Dictionary:
	for e: Array in everything(but): if e[2].id == id: return e[2]
	if but == "": for it: Dictionary in pages.page_quick(): if it.get("id", "") == id: return it
	return {}

## The same for the first page, where it stands without its heading: "GIANT: KOSMO".
func full_item(id: String) -> Dictionary:
	for e: Array in everything("quick"): if e[2].id == id:
		if e[2].text.length() < 14 and e[1] != "" and (e[2].id.count(":") > 0): e[2].text = "%s: %s" % [e[1], e[2].text]
		return e[2]
	return {}

func results() -> Array:
	var words := query.to_lower().split(" ", false)
	var out := []
	var under := ""
	var n := 0
	for e: Array in everything():
		var text := (" ".join([e[0], e[1], e[2].text])).to_lower()
		if not Array(words).all(func(w: String) -> bool: return w in text): continue
		if e[0] + e[1] != under:
			under = e[0] + e[1]
			out.append(pages.head(e[1] if e[1] != "" else e[0], e[0]))
		out.append(e[2])
		n += 1
		if n >= 80: break
	if n == 0: out.append(pages.say("NOTHING HERE IS CALLED THAT. (SHIPS AND TRAINS ARE ONLY FOUND IN THEIR OWN CITY)", {"tint": PixelUI.TEXT_DIM}))
	return out

func console() -> Array:
	var out := [pages.head("ASK THE GAME", "ENTER RUNS IT.  player, level, tools, " + ", ".join(NAMES))]
	for t in ["/player.velocity", "/Quests.next(\"spare\")", "/player.set(\"max_jumps\", 4)", "/level.get_node(\"CityDay\").city"]: if answers.is_empty(): out.append(pages.say(t, {"tint": PixelUI.TEXT_DIM}))
	for a: Array in answers:
		out.append(pages.say("/" + a[0], {"tint": PixelUI.TEXT_DIM}))
		out.append(pages.say(a[1], {"tint": PixelUI.BAD if a[2] else PixelUI.GOOD}))
	return out

func ask(what: String) -> void:
	if what == "": return
	keep()
	var e := Expression.new()
	var failed := e.parse(what, PackedStringArray(["player", "level", "tools"] + NAMES)) != OK
	var said: Variant = null
	if not failed:
		said = e.execute([tools.player, tools.level, tools] + NAMES.map(func(n: String) -> Node: return get_node("/root/" + n)), tools.level, false)
		failed = e.has_execute_failed()
	answers.push_front([what, e.get_error_text() if failed else str(said).left(400), failed])
	answers = answers.slice(0, 8)
	query = "/"
	build(true)

## Lay the page out: keys flow like words, switches and dials stand in two columns.
func build(fresh := false) -> void:
	var on := get_viewport().gui_get_focus_owner()
	var was: String = on.item.id if on != null and flow.is_ancestor_of(on) else ""
	var top := 0 if fresh else scroll.scroll_vertical
	for c in flow.get_children():
		flow.remove_child(c)
		c.queue_free()
	var wide := BODY.size.x - 16.0
	var half := (wide - 8.0) / 2.0
	var x := 0.0
	var y := 0.0
	var high := 0.0
	var last := ""
	for it: Dictionary in (console() if query.begins_with("/") else (results() if query != "" else pages.page(tab))):
		var w := wide
		var h := 34.0
		var thin: bool = it.kind == "line" and it.sub == ""
		match it.kind:
			"key": w = minf(Cell.wide(it.text) + 30.0, wide)
			"flip", "dial", "pick": w = half
			"say": h = 20.0 if it.get("fs", 20) == 10 else 30.0
			"line": h = 42.0 if thin else 46.0
		var sort: String = "half" if it.kind in ["flip", "dial", "pick"] else it.kind       # (keys and switches don't share a row)
		if x > 0.0 and (x + w > wide + 0.5 or sort != last):
			x = 0.0
			y += high + 8.0
			high = 0.0
		last = sort
		if it.kind == "head" and y > 0.0: y += 8.0
		var c := add(it, Rect2(x, y, w, h))
		if it.kind == "line":
			var right := wide - 8.0
			for i in range(it.keys.size() - 1, -1, -1):
				var kw: float = Cell.wide(it.keys[i].text) + 22.0
				right -= kw
				add(it.keys[i], Rect2(right, y + (4.0 if thin else 6.0), kw, 34))
				right -= 6.0
			it.room = right - 24.0
		x += w + 8.0
		high = maxf(high, h)
	flow.custom_minimum_size = Vector2(wide, y + high + 6.0)
	scroll.set_deferred("scroll_vertical", top)
	var first: Control = null
	for c in flow.get_children():
		if c.focus_mode != Control.FOCUS_ALL: continue
		if first == null: first = c
		if c.item.id == was and not fresh:
			first = c
			break
	if first != null and (query != "" or (was != "" and not fresh)): first.grab_focus()
	page.queue_redraw()

func add(it: Dictionary, r: Rect2) -> Control:
	var c := Cell.new()
	flow.add_child(c)
	c.setup(it)
	c.position = r.position
	c.size = r.size
	if c.live():
		c.ahead = ahead.bind(it)
		c.used.connect(on_used.bind(it))
		c.pinned.connect(pin.bind(it.id))
		c.star = it.id in pins
		c.number = pins.find(it.id) + 1 if pins.find(it.id) < 9 else 0
	return c

## Before anything changes.
func ahead(it: Dictionary) -> void: if not it.get("free", false): keep()

func on_used(it: Dictionary) -> void:
	if it.kind == "key": use(it)
	elif it.kind == "dial":
		note = ""
		for c in flow.get_children(): c.queue_redraw()
	else:
		note = ""
		blip(760.0)
		remember(it.id)
		build.call_deferred()

## The same as pressing it on its page.
func press(id: String) -> void:
	var it := find_item(id)
	if it.is_empty() or (it.has("off") and it.off.call()): return
	if it.kind == "key": use(it)
	elif it.kind == "flip":
		ahead(it)
		it.put.call(not it.now.call())
		if owns_pause: build.call_deferred()

func use(it: Dictionary) -> void:
	blip(760.0)
	ahead(it)
	if it.id not in ["close", "back", "back_too"]: remember(it.id)
	var said: Variant = it.do.call()
	note = said if said is String else ""
	if it.get("shut", false): close()
	if owns_pause: build.call_deferred()
	elif note != "": tools.tell(note)

func remember(id: String) -> void:
	recent.erase(id)
	recent.push_front(id)
	recent = recent.slice(0, 6)

func pin(id: String) -> void:
	if id in pins: pins.erase(id)
	else: pins.append(id)
	note = "PINNED TO THE FIRST PAGE" + ("" if pins.size() > 9 else ", ALT+%d WHILE YOU PLAY" % pins.size()) if id in pins else "NOT PINNED ANY MORE"
	write_file()
	build.call_deferred()

# ================================================================ the game as it was, and saves
func whole() -> Dictionary: return JSON.parse_string(JSON.stringify({"progress": Progress.pack(), "done": GameState.planets_done.keys(), "reached": GameState.planets_reached.keys(), "hour": CityDay.hour}))

func keep() -> void:
	if not before.is_empty(): return
	before = whole()
	if GameState.saving: put_file(BEFORE, before)

## Make the game that one.
func become(d: Dictionary) -> void:
	GameState.planets_done = Progress.as_set(d.get("done"))
	GameState.planets_reached = Progress.as_set(d.get("reached"))
	Progress.unpack(Progress.as_dict(d.get("progress")))
	GameState.news = ""
	if float(d.get("hour", -1.0)) >= 0.0: CityDay.hour = float(d.hour)
	GameState.save_planets()
	Progress.touch()
	for s: Signal in [Upgrades.changed, Quests.changed, Suits.changed, Crew.changed]: s.emit()
	GameState.coins_changed.emit(GameState.coins)
	GameState.wood_changed.emit(GameState.wood_count)
	GameState.style_changed.emit(GameState.style_coins)

func put_back() -> String:
	if before.is_empty(): return ""
	become(before)
	before = {}
	return "YOUR GAME IS AS IT WAS BEFORE THE DEV PANEL"

func put_old_back() -> String:
	become(older)
	return "THE GAME FROM BEFORE THE DEV PANEL, LAST TIME"

func save_slot(i: int) -> String:
	var now := Time.get_datetime_dict_from_system()
	var s := {"game": whole(), "place": place(), "scene": tools.level.scene_file_path,
		"about": "%02d.%02d  %02d:%02d   %s, %d XP   %d COINS" % [now.day, now.month, now.hour, now.minute, Quests.rank_name(), Quests.xp, GameState.coins]}
	if tools.player != null: s.at = [roundf(tools.player.global_position.x), roundf(tools.player.global_position.y)]
	slots[i] = JSON.parse_string(JSON.stringify(s))
	put_file("%s/save_%d.json" % [folder, i + 1], s)
	return "SAVED"

func load_slot(i: int) -> void:
	var s: Dictionary = slots[i]
	become(s.game)
	travel(s.scene, s.has("at"), false, Vector2(s.at[0], s.at[1]) if s.has("at") else Vector2.INF)

func erase_slot(i: int) -> String:
	slots.erase(i)
	DirAccess.remove_absolute("%s/save_%d.json" % [folder, i + 1])
	return "EMPTY AGAIN"

func ready_made(which: String) -> void:
	become({"progress": {}, "done": [], "reached": []})
	if which == "new":
		travel(Menu.TUTORIAL)
		return
	Progress.begun = true
	GameState.ship_seen = true
	for p: String in ["arcadia"] if which == "arcadia" else ["arcadia", "tritus"]:
		GameState.planets_done[p] = true
		GameState.planets_reached[p] = true
		for s: Dictionary in Quests.LIST[p].steps: Quests.flags[s.flag] = true
	GameState.planets_reached["earth"] = true
	GameState.save_planets()
	Quests.xp = {"arcadia": 320, "tritus": 900, "all": 3000}[which]
	Suits.earned = Quests.rank()
	GameState.add_coins({"arcadia": 40, "tritus": 90, "all": 2000}[which])
	GameState.add_style({"arcadia": 16, "tritus": 40, "all": 500}[which])
	if which == "all":
		for id: String in Quests.ids("side"): pages.make_done(id)
		pages.upgrade_all(true)
		for id in ["records", "meet", "wild", "all"]: find_item(id).do.call()
	Quests.changed.emit()
	travel(Menu.SHIP)

# ---------------------------------------------------------------- on disk
func put_file(path: String, what: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(what))

func get_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	return Progress.as_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))

func write_file() -> void: put_file(folder + "/panel.json", {"pins": pins, "spots": spots})

func read_files() -> void:
	var d := get_file(folder + "/panel.json")
	pins = d.get("pins", []) if d.get("pins") is Array else []
	spots = Progress.as_dict(d.get("spots"))
	slots.clear()
	for i in SLOTS:
		var s := get_file("%s/save_%d.json" % [folder, i + 1])
		if s.has("game") and s.has("scene"): slots[i] = s
	if GameState.saving: older = get_file(BEFORE)
	if not older.is_empty() and not older.has("progress"): older = {"progress": older, "done": GameState.planets_done.keys(), "reached": GameState.planets_reached.keys()}       # (from the first dev panel)

# ================================================================ going places
func place() -> String:
	var words: String = Menu.where() if tools.level != null else ""
	return words if words != "" else (tools.level.scene_file_path.get_file().get_basename().to_upper().replace("_", " ") if tools.level != null else "NOWHERE")

## Load that level. `skip`: past its arrival film; `film`: with it, whatever the switch says; `at`: and stand there.
func travel(to: String, skip := false, film := false, at := Vector2.INF) -> void:
	tools.set_eye(false)
	tools.frozen = false
	close()
	get_tree().change_scene_to_file.call_deferred(to)
	if not film and (skip or tools.skip_films): arrive(at)

## The level is there: past its film, and to the place asked for.
func arrive(at: Vector2) -> void:
	await get_tree().scene_changed
	for i in 14: await get_tree().process_frame
	tools.end_film()
	await get_tree().process_frame
	if tools.player == null: return
	pages.loose()
	if at != Vector2.INF: tools.put(at)

func watch_film(to: String) -> void:
	for f: String in FILMS: load(f).set("seen", false)
	TerraLine.arriving = ""
	travel(to, false, true)

func by_train() -> void:
	TerraLine.arriving = "retrania"
	travel(TerraLine.find("retrania").scene, false, true)

func spots_here() -> Array: return spots.get(tools.level.scene_file_path, []) if tools.level != null else []

func keep_spot() -> String:
	var at: Vector2 = tools.player.global_position.round()
	var mine := spots_here()
	mine.append(["SPOT %d" % (mine.size() + 1), at.x, at.y])
	spots[tools.level.scene_file_path] = mine
	write_file()
	return "KEPT, UNDER YOUR OWN SPOTS"

func go_spot(i: int) -> void: tools.put(Vector2(spots_here()[i][1], spots_here()[i][2]))

func drop_spot(i: int) -> void:
	spots_here().remove_at(i)
	write_file()

# ================================================================ things the pages ask for
func stop() -> TraderStop: return get_tree().get_first_node_in_group("trader_stop") as TraderStop

func land_here() -> void:
	pages.come(stop().city)
	stop().again()

func open_wardrobe() -> String:
	if tools.player == null: return "NOT HERE: THERE IS NO CADET TO DRESS"
	close()
	var w: Node = tools.level.get_node_or_null("Wardrobe")
	if w == null:
		w = preload("res://Suits/wardrobe.gd").new()
		w.name = "Wardrobe"
		tools.level.add_child(w)
	w.open()
	return ""

## Without the panel, the badges and the numbers in it.
func photo() -> void: snap()

func snap() -> void:
	await get_tree().process_frame
	tools.top_layer.hide()
	hint.hide()
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	tools.top_layer.show()
	var path := "%s/pictures/%s.png" % [folder, Time.get_datetime_string_from_system().replace(":", "-")]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if shot != null and shot.save_png(path) == OK: tools.tell("PICTURE KEPT")

func open_photos() -> void:
	DirAccess.make_dir_recursive_absolute(folder + "/pictures")
	OS.shell_open(ProjectSettings.globalize_path(folder + "/pictures"))

# ================================================================ how it looks
func words(at: Vector2, text: String, fs: int, tint: Color, room := -1.0) -> void: page.draw_string(Cell.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, room, fs, tint)

func draw_page() -> void:
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), Color("0d1520"))
	page.draw_rect(Rect2(0, 0, SIDE, PAGE.y), Color("0a101a"))
	page.draw_rect(Rect2(SIDE, 0, 2, PAGE.y), PixelUI.BORDER_DIM)
	page.draw_rect(Rect2(SIDE, 60, PAGE.x - SIDE, 2), PixelUI.BORDER_DIM)
	page.draw_rect(Rect2(SIDE, PAGE.y - 60, PAGE.x - SIDE, 2), PixelUI.BORDER_DIM)
	words(Vector2(18, 40), "DEV PANEL", 20, PixelUI.TEXT)
	for i in Pages.PAGES.size():
		var id: String = Pages.PAGES[i][0]
		var r := Rect2(0, 68 + i * TAB, SIDE, TAB - 2)
		var on := id == tab and query == ""
		if on or over == id: page.draw_rect(r, PixelUI.BG_BTN_HOVER if on else PixelUI.BG_BTN)
		if on: page.draw_rect(Rect2(0, r.position.y, 4, r.size.y), PixelUI.BORDER)
		var ink := PixelUI.TEXT if on or over == id else PixelUI.TEXT_DIM
		icon(id, r.position + Vector2(18, 11), PixelUI.BORDER if on else ink)
		words(r.position + Vector2(48, 27), Pages.PAGES[i][1], 20, ink)
	words(Vector2(18, PAGE.y - 74), "%d FPS" % int(Engine.get_frames_per_second()), 20, PixelUI.GOOD if Engine.get_frames_per_second() >= 55.0 else PixelUI.GOLD)
	var on_now: Array = tools.badges()
	for i in mini(on_now.size(), 4): words(Vector2(18, PAGE.y - 54 + i * 13), on_now[i] if i < 3 or on_now.size() == 4 else "AND %d MORE" % (on_now.size() - 3), 10, PixelUI.GOLD, SIDE - 24.0)
	# the search
	page.draw_rect(FIND, Color(0.03, 0.04, 0.07))
	page.draw_rect(FIND, PixelUI.BORDER if query != "" else PixelUI.BORDER_DIM, false, 2.0)
	var asked := "TYPE TO SEARCH" if query == "" else (query if query.begins_with("/") else query.to_upper()).right(40)
	words(FIND.position + Vector2(14, 25), asked, 20, PixelUI.TEXT_DIM if query == "" else PixelUI.TEXT)
	if Time.get_ticks_msec() % 900 < 520: page.draw_rect(Rect2(FIND.position + Vector2(18 + roundf(Cell.wide(asked)), 9), Vector2(3, 18)), PixelUI.BORDER)
	var here := place()
	words(Vector2(PAGE.x - 18.0 - minf(Cell.wide(here), 320.0), 39), here, 20, PixelUI.GOLD, 320.0)
	# how far down one is
	var all := flow.custom_minimum_size.y
	if all > BODY.size.y:
		var long := maxf(BODY.size.y * BODY.size.y / all, 30.0)
		var bar := Rect2(BODY.end.x - 8, BODY.position.y, 6, BODY.size.y)
		page.draw_rect(bar, Color(0.03, 0.04, 0.07))
		page.draw_rect(Rect2(bar.position.x, roundf(bar.position.y + (BODY.size.y - long) * clampf(scroll.scroll_vertical / (all - BODY.size.y), 0.0, 1.0)), 6, roundf(long)), PixelUI.BORDER_DIM.lightened(0.2))
	words(Vector2(BODY.position.x, PAGE.y - 34), note, 20, PixelUI.GOOD, BODY.size.x)
	words(Vector2(BODY.position.x, PAGE.y - 12), "TAB  NEXT PAGE     ARROWS AND ENTER  CHOOSE     RIGHT-CLICK OR DELETE  PIN     /  ASK THE GAME     ESC  CLOSE", 10, PixelUI.TEXT_DIM)

func icon(id: String, at: Vector2, c: Color) -> void:
	var dots: String = ICONS[id]
	for i in mini(dots.length(), 81): if dots[i] == "#": page.draw_rect(Rect2(at + Vector2(i % 9, i / 9) * 2.0, Vector2(2, 2)), c)
