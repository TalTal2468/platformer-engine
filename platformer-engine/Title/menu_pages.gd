class_name MenuPages extends Control
@warning_ignore_start("integer_division")
## The pages of the title screen and of the pause menu: a list to choose from, the settings, the controls, and one that
## asks "are you sure?". W/S or the arrows choose, A/D change a setting, ENTER, SPACE or F press; the mouse does it all too.

signal chosen(id: String)          # something on the first page (or, after a "yes", what was asked about)
signal closed                      # ESC on the first page

const ROW := 42.0
const SETTINGS := [["all", "ALL SOUND"], ["world", "WIND AND WATER"], ["voice", "VOICES"], ["full", "FULL SCREEN"], ["gloves", "SHOW MAGNET GLOVES"]]
const KEYS := [
	["A  D", "WALK"], ["W  SPACE", "JUMP"], ["A A   D D", "DASH: TAP TWICE"], ["W A S D", "SWIM"], ["F", "TALK, USE, PICK UP"], ["R", "BACK TO THE CHECKPOINT"], ["B", "BUILD WITH PLANKS"],
	["J", "DRONES"], ["X", "USE YOUR DRONE'S POWER"], ["V", "SWAP DRONES"], ["C", "USE YOUR SUIT'S POWER"], ["Z", "CHANGE SUIT"], ["L", "QUEST LOG"], ["TAB", "UPGRADES"], ["M", "HOLD: BACK TO THE SHIP"], ["ESC", "THIS MENU, SKIP A FILM"]]

var title := "PAUSED"
var entries: Array = []            # the first page: [id, words]
var bare := false                  # no box round the first page (the title screen)
var first_size := Vector2(330, 0)  # how wide the first page is; its height follows from the list
var beside := Callable()           # draws something more on the first page
var page := "first"
var question := []                 # [id, what is asked, what it means, the word for yes]
var rows: Array = []               # [id, words, box]
var at := 0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	clock += delta
	queue_redraw()

func show_page(id: String, pick := 0) -> void:
	page = id
	rows.clear()
	var y := 74.0
	var w := 460.0
	match page:
		"first":
			w = first_size.x
			if bare: y = 0.0
			for e: Array in entries: y = add(e[0], e[1], y, minf(w - 48.0, 300.0) if not bare else w)
		"settings":
			w = 560.0
			for e: Array in SETTINGS: y = add(e[0], e[1], y, w - 48.0)
			y = add("back", "BACK", y + 12.0, 200.0)
		"controls":
			w = 860.0
			y = add("back", "BACK", 74.0 + 8 * 36.0 + 12.0, 200.0)
		"ask":
			w = 560.0
			y = add("no", "NO, GO BACK", 170.0, 250.0)
			y = add("yes", question[3], y, 250.0)
	size = Vector2(w, maxf(y + 16.0, first_size.y if page == "first" else 0.0))
	at = clampi(pick, 0, rows.size() - 1)

func add(id: String, words: String, y: float, w: float) -> float:
	rows.append([id, words, Rect2(0.0 if bare and page == "first" else 24.0, y, w, ROW - 6.0)])
	return y + ROW

func ask(id: String, what: String, means: String, yes: String) -> void:
	question = [id, what, means, yes]
	show_page("ask")

func leave_page() -> void:
	if page == "first": closed.emit()
	else: show_page("first", maxi(entries.map(func(e: Array) -> String: return e[0]).find(question[0] if page == "ask" else page), 0))
	blip(520.0)

func blip(high := 660.0) -> void: Sfx.play(self, ShipSfx.blip(high), -20.0)

func press(id: String, way := 1) -> void:
	blip(880.0)
	match id:
		"back", "no": leave_page()
		"yes": chosen.emit(question[0])
		"settings", "controls": show_page(id)
		"full", "gloves": Menu.change(id, not Menu.settings[id])
		"all", "world", "voice": Menu.change(id, clampi(Menu.settings[id] + way, 0, 10))
		_: chosen.emit(id)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey: return
	get_viewport().set_input_as_handled()                       # nothing behind the menu hears a key
	if not event.pressed or rows.is_empty(): return
	var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var id: String = rows[at][0]
	match code:
		KEY_W, KEY_UP: move(-1)
		KEY_S, KEY_DOWN: move(1)
		KEY_A, KEY_LEFT: if page == "settings" and id != "back": press(id, -1)
		KEY_D, KEY_RIGHT: if page == "settings" and id != "back": press(id, 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F: if not event.echo and (page != "settings" or id in ["back", "full", "gloves"]): press(id)
		KEY_ESCAPE: if not event.echo: leave_page()

func move(way: int) -> void:
	at = posmod(at + way, rows.size())
	blip()

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse: return
	for i in rows.size():
		if not (rows[i][2] as Rect2).has_point(event.position): continue
		if event is InputEventMouseMotion: at = i
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			at = i
			if rows[i][0] in ["all", "world", "voice"]:          # the block that was clicked
				Menu.change(rows[i][0], clampi(ceili((event.position.x - bar_x(rows[i][2])) / 20.0), 0, 10))
				blip(880.0)
			else: press(rows[i][0])
		accept_event()
		return

func bar_x(box: Rect2) -> float: return box.end.x - 214.0

# ---------------------------------------------------------------- what it looks like
func words(where: Vector2, text: String, fs := 20, tint := PixelUI.TEXT) -> void: draw_string(PixelUI.font(), where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tint)

func _draw() -> void:
	var framed := not (bare and page == "first")
	if framed:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0d1520"))
		draw_rect(Rect2(Vector2.ZERO, size), PixelUI.BORDER, false, 2.0)
		draw_rect(Rect2(0, 0, 5, size.y), PixelUI.BORDER)
		words(Vector2(24, 40), {"first": title, "settings": "SETTINGS", "controls": "CONTROLS", "ask": question[1] if page == "ask" else ""}[page], 30)
		draw_rect(Rect2(24, 56, size.x - 48, 2), PixelUI.BORDER_DIM)
	match page:
		"first": if beside.is_valid(): beside.call(self)
		"ask": draw_multiline_string(PixelUI.font(), Vector2(24, 92), question[2], HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 20, -1, PixelUI.TEXT_DIM)
		"controls":
			for i in KEYS.size():
				var where := Vector2(24 + (i / 8) * 410, 74 + (i % 8) * 36)
				draw_rect(Rect2(where, Vector2(122, 30)), PixelUI.BG_BTN)
				draw_rect(Rect2(where, Vector2(122, 30)), PixelUI.BORDER_DIM, false, 2.0)
				var w := PixelUI.font().get_string_size(KEYS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
				words(where + Vector2(roundf((122 - w) / 2.0), 22), KEYS[i][0], 20, PixelUI.GOLD)
				words(where + Vector2(136, 22), KEYS[i][1])
	for i in rows.size():
		var id: String = rows[i][0]
		var box: Rect2 = rows[i][2]
		var on := i == at
		if framed or on: draw_rect(box, (PixelUI.BG_BTN_HOVER if on else PixelUI.BG_BTN) if framed else Color(0.05, 0.08, 0.16, 0.8))
		if framed: draw_rect(box, PixelUI.BORDER if on else PixelUI.BORDER_DIM, false, 2.0)
		if on: draw_rect(Rect2(box.position, Vector2(5, box.size.y)), PixelUI.GOLD)
		var where := box.position + Vector2(16, 25)
		if not framed: words(where + Vector2(2, 2), rows[i][1], 20, Color(0.02, 0.03, 0.08, 0.9))
		words(where, rows[i][1], 20, PixelUI.GOLD if on else PixelUI.TEXT)
		if id in ["all", "world", "voice"]:
			for k in 10: draw_rect(Rect2(bar_x(box) + k * 20, box.position.y + 10, 16, 16), (PixelUI.GOLD if on else PixelUI.TEAL) if k < Menu.settings[id] else PixelUI.BORDER_DIM)
		elif id in ["full", "gloves"]: words(Vector2(bar_x(box), where.y), "ON" if Menu.settings[id] else "OFF", 20, PixelUI.GOOD if Menu.settings[id] else PixelUI.TEXT_DIM)
	if page == "settings" and Menu.embedded(): words(Vector2(250, size.y - 32), "FULL SCREEN WORKS OUTSIDE THE EDITOR", 10, PixelUI.TEXT_DIM)
