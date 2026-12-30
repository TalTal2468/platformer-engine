extends CanvasLayer
@warning_ignore_start("integer_division", "shadowed_variable_base_class")
## L: the quest log. Four pages: what the cadet is on, who has work for them, what is done, and the animals they have met.
## Also the tracked quest on the HUD, and the news about XP and ranks.
## Lives in the Quests autoload, so every place with the cadet in it has it.

const PAGE := Vector2(1064, 588)
const ROW := Vector2(384, 46)
const LIST_AT := Vector2(24, 128)
const FIT := 8                        # rows in view
const RIGHT := 444.0                  # where the right half starts
const NEWS_TIME := 3.6
const TABS := ["ON IT", "WORK FOR YOU", "DONE", "WILDLIFE"]
var screen := Control.new()
var page := Control.new()
var hud := Control.new()
var tab := 0
var tabs: Array[Button] = []
var rows: Array[Button] = []          # one for each thing on this page, in `shown`
var shown: Array[String] = []
var track_btn: Button
var over_btn: Button
var picked := ""
var owns_pause := false
var news: Array = []                  # [title, line, tint], waiting
var left := 0.0                       # of the one on screen
var sure := false
var top := 0                          # the first row in view
var clock := 0.0
var foot := 0.0                       # where the steps of the one shown end
var turned := 0.0                     # since something else was picked

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 38
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.draw.connect(draw_hud)
	add_child(screen)
	screen.hide()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.78)
	screen.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(page)
	page.size = PAGE
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page)
	for i in TABS.size():
		var b := bare(Vector2.ZERO, Vector2(120, 34))
		b.pressed.connect(turn.bind(i))
		b.draw.connect(draw_tab.bind(b, i))
		tabs.append(b)
	for i in maxi(Quests.LIST.size(), Wildlife.LIST.size()):
		var b := bare(Vector2.ZERO, ROW)
		b.pressed.connect(pick.bind(i))
		b.draw.connect(draw_row.bind(b, i))
		rows.append(b)
	track_btn = bare(Vector2(RIGHT, 494), Vector2(250, 34))
	track_btn.pressed.connect(func() -> void: track())
	track_btn.draw.connect(draw_track)
	over_btn = bare(Vector2(864, 552), Vector2(180, 24))
	over_btn.pressed.connect(start_over)
	over_btn.draw.connect(func() -> void: words(over_btn, Vector2(180.0 - wide(over_btn.text, 10), 16), over_btn.text, 10, PixelUI.BAD if sure or over_btn.is_hovered() else PixelUI.BORDER_DIM))
	Quests.toast.connect(func(title: String, line: String, tint: Color) -> void: news.append([title, line, tint]))
	Quests.changed.connect(hud.queue_redraw)

## A button that only draws itself.
func bare(at: Vector2, big: Vector2) -> Button:
	var b := Button.new()
	b.position = at
	b.size = big
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for look in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	for look in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(look, Color.TRANSPARENT)
	page.add_child(b)
	return b

func cadet() -> Player: return get_tree().get_first_node_in_group("player") as Player

# ---------------------------------------------------------------- opening and closing
func open() -> void:
	var player := cadet()
	if owns_pause or player == null or get_tree().paused or player.is_dead or Letterbox.busy(self): return
	owns_pause = true
	Alive.pause(get_tree())
	Quests.hail = true
	sure = false
	screen.show()
	tab = 0
	if Quests.tracked != "": picked = Quests.tracked
	fill()

func close() -> void:
	if not owns_pause: return
	owns_pause = false
	screen.hide()
	Alive.resume(get_tree())

## What is on each page.
func on_tab(i: int) -> Array[String]:
	var out: Array[String] = []
	match i:
		0:
			for id: String in Quests.ids("main"): if Quests.active(id) or Quests.locked(id): out.append(id)
			for id: String in Quests.ids("side"): if Quests.ready_to_hand_in(id): out.append(id)
			for id: String in Quests.ids("side"): if Quests.active(id) and not Quests.ready_to_hand_in(id): out.append(id)
		1: for id: String in Quests.ids("side"): if Quests.offered(id): out.append(id)
		2: for kind in ["main", "side"]: for id: String in Quests.ids(kind): if Quests.done(id): out.append(id)
		3: for id: String in Wildlife.LIST: out.append(id)
	return out

func fill() -> void:
	shown = on_tab(tab)
	if picked not in shown: picked = shown[0] if not shown.is_empty() else ""
	top = 0
	turned = 0.0
	refresh()

func turn(i: int) -> void:
	tab = posmod(i, TABS.size())
	Sfx.play(self, ShipSfx.blip(560.0), -22.0)
	fill()

func pick(i: int) -> void:
	if i >= shown.size(): return
	if picked != shown[i]:
		turned = 0.0
		Sfx.play(self, ShipSfx.blip(480.0), -26.0)
	picked = shown[i]
	refresh()

func track() -> void:
	if not track_btn.visible: return
	Quests.track(picked)
	Sfx.play(self, ShipSfx.blip(760.0), -18.0)
	refresh()

func refresh() -> void:
	var at := shown.find(picked)
	if at >= 0: top = clampi(top, at - FIT + 1, at)
	top = clampi(top, 0, maxi(shown.size() - FIT, 0))
	for i in rows.size():
		rows[i].visible = i >= top and i < mini(shown.size(), top + FIT)
		rows[i].position = LIST_AT + Vector2(0, (i - top) * 49.0)
	var x := 24.0
	for i in tabs.size():
		tabs[i].text = "%s  %d" % [TABS[i], on_tab(i).size() if i < 3 else Wildlife.count()]
		tabs[i].size.x = wide(tabs[i].text, 20) + 32.0
		tabs[i].position = Vector2(x, 78)
		x += tabs[i].size.x + 6.0
	track_btn.visible = tab == 0 and picked != "" and Quests.active(picked)
	track_btn.text = "ON YOUR SCREEN" if Quests.tracked == picked else "SHOW ON SCREEN"
	over_btn.visible = OS.is_debug_build()
	over_btn.text = "SURE? ALL IS LOST" if sure else "DEV: NEW GAME"

## Playtesting: everything forgotten, from the beginning. Asks once.
func start_over() -> void:
	if not sure:
		sure = true
		refresh()
		return
	close()
	news.clear()
	left = 0.0
	Progress.start_over()
	get_tree().change_scene_to_file("res://Ship/ship.tscn")

func _input(event: InputEvent) -> void:
	if owns_pause and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not shown.is_empty():
		pick(clampi(shown.find(picked) + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, shown.size() - 1))
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var code: Key = event.physical_keycode
	if code == KEY_L and not event.ctrl_pressed:
		if owns_pause: close()
		elif cadet() != null: open()
		else: return
	elif not owns_pause: return
	elif event.is_action_pressed("ui_cancel"): close()
	elif code in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		if not shown.is_empty(): pick(posmod(shown.find(picked) + (1 if code in [KEY_DOWN, KEY_S] else -1), shown.size()))
	elif code in [KEY_E, KEY_D, KEY_RIGHT, KEY_TAB]: turn(tab + 1)
	elif code in [KEY_Q, KEY_A, KEY_LEFT]: turn(tab - 1)
	elif code in [KEY_F, KEY_ENTER, KEY_KP_ENTER]: track()
	else: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if owns_pause:
		clock += delta
		turned += delta
		page.queue_redraw()
		for b in rows + tabs + [track_btn, over_btn] as Array[Button]: if b.visible: b.queue_redraw()
	var player := cadet()
	var clear := player != null and not get_tree().paused and not Letterbox.cutscene(self)
	hud.visible = clear and not Letterbox.busy(self)
	if not clear: return
	if left > 0.0:
		left -= delta
		if left <= 0.0: news.pop_front()
	elif not news.is_empty():
		left = NEWS_TIME
		Sfx.play(self, ShipSfx.blip(880.0 if news[0][2] == PixelUI.GOLD else 660.0), -20.0)
	if hud.visible: hud.queue_redraw()

# ---------------------------------------------------------------- on the screen while playing
## Under whatever the planet shows at the top left.
func draw_hud() -> void:
	var y := 122.0
	var id: String = Quests.tracked
	if id != "" and Quests.active(id):
		var line := Quests.next(id)
		var p := Quests.progress(id)
		var ready := Quests.ready_to_hand_in(id)
		var tint := PixelUI.GOOD if ready else PixelUI.GOLD
		var w := maxf(wide(line, 10), wide(Quests.LIST[id].title, 20) + (p[1] * 10.0 + 14.0 if p[1] > 1 else 0.0)) + 52.0
		hud.draw_rect(Rect2(16, y, w, 46), Color(PixelUI.BG, 0.82))
		hud.draw_rect(Rect2(16, y, 4, 46), tint)
		QuestLook.planet(hud, Vector2(36, y + 22), Quests.LIST[id].planet, 8.0)
		words(hud, Vector2(54, y + 22), Quests.LIST[id].title, 20, PixelUI.TEXT)
		words(hud, Vector2(54, y + 37), line, 10, tint if ready else PixelUI.TEXT_DIM)
		if p[1] > 1: QuestLook.pips(hud, Vector2(16.0 + w - 8.0, y + 12), p[0], p[1], tint)
		y += 52.0
	elif not Quests.hail:
		hud.draw_rect(Rect2(16, y, 126, 34), Color(PixelUI.BG, 0.82))
		hud.draw_rect(Rect2(16, y, 4, 34), PixelUI.BORDER)
		QuestLook.key(hud, Vector2(28, y + 5), "L")
		words(hud, Vector2(58, y + 23), "QUESTS", 20, PixelUI.TEXT)
		y += 40.0
	if left <= 0.0 or news.is_empty(): return
	var a := clampf(left / 0.4, 0.0, 1.0) * clampf((NEWS_TIME - left) / 0.2, 0.0, 1.0)
	var n: Array = news[0]
	var wn := maxf(maxf(wide(n[0], 20), wide(n[1], 10)) + 32.0, 220.0)
	var x := 16.0 - roundf((1.0 - a) * 12.0) * 2.0
	hud.draw_rect(Rect2(x, y, wn, 58), Color(PixelUI.BG, 0.94 * a))
	hud.draw_rect(Rect2(x, y, 4, 58), Color(n[2], a))
	hud.draw_rect(Rect2(x + 4, y, roundf(wn * clampf((NEWS_TIME - left) * 3.0, 0.0, 1.0)) - 4.0, 2), Color(n[2], a * 0.6))
	words(hud, Vector2(x + 16, y + 23), n[0], 20, Color(n[2], a))
	words(hud, Vector2(x + 16, y + 38), n[1], 10, Color(PixelUI.TEXT, a))
	bar(hud, Rect2(x + 16, y + 46, wn - 30.0, 5), a)

func bar(on: Control, box: Rect2, a := 1.0) -> void:
	var r := Quests.rank()
	var low: int = Quests.RANKS[r][1]
	var high: int = Quests.RANKS[r + 1][1] if r + 1 < Quests.RANKS.size() else low + 1
	on.draw_rect(box, Color(PixelUI.BORDER_DIM, a))
	on.draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * clampf(float(Quests.xp - low) / (high - low), 0.0, 1.0)), box.size.y)), Color(PixelUI.GOOD, a))

func wide(text: String, fs: int) -> float: return PixelUI.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
func words(on: Control, at: Vector2, text: String, fs: int, tint: Color) -> void: on.draw_string(PixelUI.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tint)

# ---------------------------------------------------------------- the frame round every page
func draw_page() -> void:
	page.draw_rect(Rect2(Vector2(6, 6), PAGE), Color(0, 0, 0, 0.4))
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), Color("0c1420"))
	page.draw_rect(Rect2(0, 0, PAGE.x, 66), Color("111c2c"))
	page.draw_rect(Rect2(0, 0, PAGE.x, 3), PixelUI.BORDER)
	# the cadet: rank, XP, what comes next, the purse
	var r := Quests.rank()
	for i in 8:                                                    # a stripe for every rank
		var on := i <= r
		page.draw_rect(Rect2(24 + (i % 4) * 9, 30 if i < 4 else 18, 7, 8), PixelUI.GOLD if on else PixelUI.BORDER_DIM)
	words(page, Vector2(70, 37), Quests.rank_name(), 20, PixelUI.TEXT)
	var x := 86.0 + wide(Quests.rank_name(), 20)
	bar(page, Rect2(x, 24, 260, 10))
	words(page, Vector2(x + 272, 35), "%d / %d XP" % [Quests.xp, Quests.RANKS[r + 1][1]] if r + 1 < Quests.RANKS.size() else "%d XP" % Quests.xp, 20, PixelUI.TEXT_DIM)
	words(page, Vector2(x, 50), Suits.next_line(), 10, PixelUI.TEAL)
	var right := PAGE.x - 24.0
	for i in 2:
		var n := str([GameState.style_coins, GameState.coins][i])
		right -= wide(n, 20)
		words(page, Vector2(right, 40), n, 20, PixelUI.TEXT)
		right -= 18.0
		if i == 0: QuestLook.gem(page, Vector2(right, 27))
		else: QuestLook.coin(page, Vector2(right, 28))
		right -= 20.0
	page.draw_rect(Rect2(24, 112, PAGE.x - 48, 2), PixelUI.BORDER_DIM)
	page.draw_rect(Rect2(RIGHT - 18.0, 128, 2, 404), Color(PixelUI.BORDER_DIM, 0.6))
	page.draw_rect(Rect2(0, 542, PAGE.x, 46), Color("111c2c"))
	x = 24.0
	for q: Array in [["W", ""], ["S", "CHOOSE"], ["Q", ""], ["E", "PAGES"], ["L", "CLOSE"]]:
		x += QuestLook.key(page, Vector2(x, 553), q[0]) + 6.0
		if q[1] != "":
			words(page, Vector2(x + 4, 572), q[1], 20, PixelUI.TEXT_DIM)
			x += wide(q[1], 20) + 26.0
	if shown.size() > FIT:                                         # there is more than fits
		var tall := 389.0
		page.draw_rect(Rect2(LIST_AT.x + ROW.x + 8.0, LIST_AT.y, 4, tall), Color(PixelUI.BORDER_DIM, 0.5))
		page.draw_rect(Rect2(LIST_AT.x + ROW.x + 8.0, LIST_AT.y + roundf(tall * top / shown.size()), 4, roundf(tall * FIT / shown.size())), PixelUI.TEAL)
	if shown.is_empty(): nothing_here()
	elif tab == 3: draw_animal(picked)
	else: draw_quest(picked)

func nothing_here() -> void:
	var text: Array = [["NOTHING TO DO RIGHT NOW", "ASK THE CREW, AND THE PEOPLE IN TERRA'S CITIES. PUZZLES GIVE XP, TOO."], ["NOBODY NEEDS YOU RIGHT NOW", "FINISH WHAT YOU ARE ON, OR LAND SOMEWHERE NEW. MORE PEOPLE WILL ASK."], ["NOTHING DONE YET", "WHAT YOU FINISH IS KEPT HERE, WITH WHAT THEY SAID."]][tab]
	words(page, Vector2(24, 164), text[0], 20, PixelUI.TEXT)
	page.draw_multiline_string(PixelUI.font(), Vector2(24, 196), text[1], HORIZONTAL_ALIGNMENT_LEFT, 380, 20, -1, PixelUI.TEXT_DIM)

func draw_tab(b: Button, i: int) -> void:
	var on := i == tab
	if on: b.draw_rect(Rect2(Vector2.ZERO, b.size), Color("1a2a40"))
	elif b.is_hovered(): b.draw_rect(Rect2(Vector2.ZERO, b.size), Color("142032"))
	if on: b.draw_rect(Rect2(0, b.size.y - 4, b.size.x, 4), PixelUI.GOLD)
	var n := b.text.get_slice("  ", 1)
	words(b, Vector2(12, 23), TABS[i], 20, PixelUI.TEXT if on else PixelUI.TEXT_DIM)
	words(b, Vector2(b.size.x - 12.0 - wide(n, 20), 23), n, 20, PixelUI.GOLD if i == 1 and n != "0" else (PixelUI.TEAL if on else PixelUI.BORDER_DIM.lightened(0.2)))

func draw_row(b: Button, i: int) -> void:
	if i >= shown.size(): return
	var id := shown[i]
	var on := id == picked
	b.draw_rect(Rect2(Vector2.ZERO, ROW), Color("1a2a40") if on else (Color("152236") if b.is_hovered() else Color("101a28")))
	if on: b.draw_rect(Rect2(0, 0, 4, ROW.y), PixelUI.GOLD)
	if tab == 3:
		var met := Wildlife.knows("seen", id)
		b.draw_rect(Rect2(12, 6, 50, 34), Color("16304a"))
		b.draw_set_transform(Vector2.ZERO)
		Wildlife.paint(b, id, Vector2(37, 22), {"mossback": 0.9, "leafwing": 2.0, "barkrunner": 1.4, "whistler": 2.0, "craggoat": 1.4, "drifthare": 1.8, "woolback": 0.42, "snowcat": 1.4, "fogmoth": 1.4, "snapjaw": 0.6, "saltplate": 0.34, "ray": 0.6, "deep": 0.5, "hillback": 0.36, "jelly": 0.9, "shoal": 0.8, "minnow": 0.8, "keeper": 0.5, "shrimp": 1.0, "crab": 1.0}[id], clock if on else 0.0, not met)
		words(b, Vector2(74, 22), Wildlife.LIST[id].name if met else "? ? ?", 20, PixelUI.TEXT if on else PixelUI.TEXT_DIM)
		words(b, Vector2(74, 37), Wildlife.LIST[id].where, 10, PixelUI.TEXT_DIM)
		if Wildlife.friend(id): heart(b, Vector2(ROW.x - 28, 17))
		return
	var q: Dictionary = Quests.LIST[id]
	var ready := Quests.ready_to_hand_in(id)
	var shut := Quests.locked(id)
	QuestLook.planet(b, Vector2(28, 22), q.planet, 11.0)
	words(b, Vector2(52, 22), q.title, 20, PixelUI.GOLD if on else (PixelUI.TEXT_DIM if shut else PixelUI.TEXT))
	var sub: String = Quests.next(id) if tab == 0 else ("%s, %s" % [People.name_of(q.from), People.home_of(q.from)] if q.kind == "side" else "THE STORY")
	if shut: sub = "LOCKED.  %d OF %d THINGS DONE" % [q.locks.filter(Quests.lock_ok).size(), q.locks.size()]
	while wide(sub, 10) > ROW.x - 66.0: sub = sub.left(-5).strip_edges() + "..."
	words(b, Vector2(52, 37), sub, 10, PixelUI.GOOD if ready else PixelUI.TEXT_DIM)
	if shut: padlock(b, Vector2(ROW.x - 26.0, 11), PixelUI.GOLD)
	elif tab == 0:
		var p := Quests.progress(id)
		if q.kind == "main": words(b, Vector2(ROW.x - 12.0 - wide("STORY", 10), 20), "STORY", 10, PixelUI.TEAL)
		elif p[1] > 1: QuestLook.pips(b, Vector2(ROW.x - 10.0, 13), p[0], p[1], PixelUI.GOOD if ready else PixelUI.GOLD)
		if Quests.tracked == id: b.draw_rect(Rect2(ROW.x - 18.0, 30, 8, 8), PixelUI.TEAL)
	elif tab == 2: tick(b, Vector2(ROW.x - 30.0, 16))

func tick(on: Control, at: Vector2, t := PixelUI.GOOD) -> void:
	for q: Vector2 in [Vector2(0, 6), Vector2(2, 8), Vector2(4, 10), Vector2(6, 8), Vector2(8, 6), Vector2(10, 4), Vector2(12, 2), Vector2(14, 0)]: on.draw_rect(Rect2(at + q, Vector2(3, 4)), t)
func padlock(on: Control, at: Vector2, c: Color) -> void:
	for q: Array in [[2, 0, 8, 2], [0, 2, 2, 6], [10, 2, 2, 6], [-2, 8, 16, 12]]: on.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), c)
	on.draw_rect(Rect2(at + Vector2(5, 12), Vector2(2, 4)), Color("0a111b"))
func heart(on: Control, at: Vector2) -> void:
	for q: Array in [[0, 2, 14, 4], [2, 0, 4, 2], [8, 0, 4, 2], [2, 6, 10, 2], [4, 8, 6, 2], [6, 10, 2, 2]]: on.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("f0728a"))
	on.draw_rect(Rect2(at + Vector2(2, 2), Vector2(2, 2)), Color("ffc4d0"))

func draw_track() -> void:
	var on := Quests.tracked == picked
	track_btn.draw_rect(Rect2(Vector2.ZERO, track_btn.size), PixelUI.BG_BTN_HOVER if track_btn.is_hovered() else PixelUI.BG_BTN)
	track_btn.draw_rect(Rect2(0, 0, 4, track_btn.size.y), PixelUI.TEAL if on else PixelUI.BORDER_DIM)
	QuestLook.key(track_btn, Vector2(14, 5), "F")
	words(track_btn, Vector2(48, 24), track_btn.text, 20, PixelUI.TEAL if on else PixelUI.TEXT)

# ---------------------------------------------------------------- one quest
func draw_quest(id: String) -> void:
	var q: Dictionary = Quests.LIST[id]
	var wide_page := PAGE.x - 24.0 - RIGHT
	var at := Vector2(RIGHT, 128)
	var tint := QuestLook.tint(q.planet)
	# the head: who it is from, in the colour of where it leads
	for i in 6: page.draw_rect(Rect2(at + Vector2(0, i * 16), Vector2(wide_page, 16)), Color("101a28").lerp(tint.darkened(0.55), 0.55 - i * 0.09))
	page.draw_rect(Rect2(at, Vector2(4, 96)), tint)
	words(page, at + Vector2(18, 42), q.title, 30, PixelUI.TEXT)
	QuestLook.planet(page, at + Vector2(27, 68), q.planet, 8.0)
	var from := "THE STORY" if q.kind == "main" else "FROM %s, %s" % [People.name_of(q.from), People.home_of(q.from)]
	words(page, at + Vector2(46, 72), QuestLook.place_of(id) + "   -   " + from, 10, PixelUI.TEXT)
	if q.kind == "side":                                            # looking out of their window
		var f := Rect2(at + Vector2(wide_page - 96, 0), Vector2(96, 96))
		page.draw_rect(f, tint.darkened(0.62))
		var foot := f.position + Vector2(42, 94)
		Explorer.paint(page, foot, q.from, "idle", clock, 2.0)
		Explorer.eyes(page, foot, q.from, "idle", clock, 2.0, false, [0, 1, 1, 0, 0][int(clock * 0.8) % 5], "happy" if Quests.done(id) or turned < 0.8 else "", clock)
	var done := Quests.done(id)
	var y := at.y + 118.0
	if tab == 1:
		words(page, Vector2(RIGHT, y + 4), "SOMEBODY HAS A REQUEST", 20, PixelUI.TEAL)
		var where := "%s IS ABOARD YOUR SHIP. TAKE C ON THE STAR MAP." % People.name_of(q.from) if not People.WHO[q.from].has("first") else "TALK TO %s IN %s. THE BULLET LINE STOPS THERE." % [People.name_of(q.from), People.home_of(q.from)]
		if q.planet == "tritus": where += " OR CALL FROM THE RADIO BUOY, WHERE YOU LAND ON TRITUS."
		elif q.planet == "arcadia": where += " OR CALL FROM A FIELD RADIO ON ARCADIA. ONE STANDS WHERE YOU LAND."
		page.draw_multiline_string(PixelUI.font(), Vector2(RIGHT, y + 36), where, HORIZONTAL_ALIGNMENT_LEFT, wide_page, 20, -1, PixelUI.TEXT)
		QuestLook.pay(page, Vector2(RIGHT, 500), id)
		return
	if Quests.locked(id):
		draw_locked(q, y, wide_page)
		return
	var text := TalkBox.plain(q.thanks if done and q.has("thanks") else q.text).to_upper()
	page.draw_multiline_string(PixelUI.font(), Vector2(RIGHT, y), text, HORIZONTAL_ALIGNMENT_LEFT, wide_page, 20, -1, PixelUI.TEXT if not done else PixelUI.TEXT_DIM.lightened(0.2))
	y += PixelUI.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide_page, 20).y + 8.0
	page.draw_rect(Rect2(RIGHT, y - 8, wide_page, 2), Color(PixelUI.BORDER_DIM, 0.6))
	y += 16.0
	var tight: bool = q.steps.size() > 4
	var open_seen := false
	for i in q.steps.size():
		var s := Quests.step(id, i)
		var ok: bool = s[0] >= s[1]
		if q.kind == "main" and not ok and open_seen: break                    # the story doesn't tell what comes later
		var now: bool = not ok and not open_seen and not tight
		if not ok: open_seen = true
		page.draw_rect(Rect2(RIGHT, y - 11, 14, 14), Color(PixelUI.GOOD, 0.2) if ok else Color("0a111b"))
		page.draw_rect(Rect2(RIGHT, y - 11, 14, 14), PixelUI.GOOD if ok else (PixelUI.GOLD if now else PixelUI.BORDER_DIM), false, 2.0)
		if ok: tick(page, Vector2(RIGHT + 1, y - 13))
		words(page, Vector2(RIGHT + 26, y + 2), q.steps[i].text, 20, PixelUI.TEXT_DIM if ok else PixelUI.TEXT)
		if s[1] > 1 and wide(q.steps[i].text, 20) + 40.0 + s[1] * 10.0 < wide_page: QuestLook.pips(page, Vector2(RIGHT + wide_page, y - 6), s[0], s[1], PixelUI.GOOD if ok else PixelUI.GOLD)
		elif s[1] > 1:
			y += 18.0
			QuestLook.pips(page, Vector2(RIGHT + 26.0 + s[1] * 10.0, y - 6), s[0], s[1], PixelUI.GOOD if ok else PixelUI.GOLD)
		y += 22.0 if tight else 28.0
	foot = y - 18.0
	if Quests.ready_to_hand_in(id): words(page, Vector2(RIGHT + 26, y + 2), Quests.next(id), 20, PixelUI.GOOD)
	QuestLook.pay(page, Vector2(RIGHT + (266.0 if track_btn.visible else 0.0), 500), id)

## What it still takes: a line for each, ticked off when it is done, and where to go for it.
func draw_locked(q: Dictionary, y: float, wide_page: float) -> void:
	var text := TalkBox.plain(q.locked).to_upper()
	page.draw_multiline_string(PixelUI.font(), Vector2(RIGHT, y), text, HORIZONTAL_ALIGNMENT_LEFT, wide_page, 20, -1, PixelUI.TEXT_DIM.lightened(0.2))
	y += PixelUI.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide_page, 20).y - 4.0
	padlock(page, Vector2(RIGHT + 2, y - 6), PixelUI.GOLD)
	words(page, Vector2(RIGHT + 26, y + 10), "TO UNLOCK THIS", 20, PixelUI.GOLD)
	y += 36.0
	for l: Dictionary in q.locks:
		var ok := Quests.lock_ok(l)
		page.draw_rect(Rect2(RIGHT, y - 11, 14, 14), Color(PixelUI.GOOD, 0.2) if ok else Color("0a111b"))
		page.draw_rect(Rect2(RIGHT, y - 11, 14, 14), PixelUI.GOOD if ok else PixelUI.GOLD, false, 2.0)
		if ok: tick(page, Vector2(RIGHT + 1, y - 13))
		words(page, Vector2(RIGHT + 26, y + 2), l.text, 20, PixelUI.TEXT_DIM if ok else PixelUI.TEXT)
		if not ok:
			words(page, Vector2(RIGHT + 26, y + 15), Quests.lock_where(l), 10, PixelUI.TEAL)
			y += 13.0
		y += 24.0
	foot = y - 18.0

# ---------------------------------------------------------------- one animal
func draw_animal(id: String) -> void:
	var a: Dictionary = Wildlife.LIST[id]
	var w := PAGE.x - 24.0 - RIGHT
	var met := Wildlife.knows("seen", id)
	var r := Rect2(RIGHT, 128, w, 196)
	var land := id in ["crab", "mossback", "leafwing", "barkrunner", "whistler", "craggoat", "snowcat", "fogmoth", "drifthare", "woolback"]
	for i in 14: page.draw_rect(Rect2(r.position + Vector2(0, i * 14), Vector2(w, 14)), (Color("3a4a78") if land else Color("2f7f9c")).lerp(Color("1a1c38") if land else Color("0d2440"), i / 13.0))
	if not land: for i in 9: page.draw_rect(Rect2(r.position + Vector2(fposmod(i * 83.0 + sin(clock * 0.7 + i) * 6.0, w - 8.0), fposmod(i * 57.0 - clock * (9.0 + i), 190.0)).snapped(Vector2(2, 2)), Vector2(4, 4) if i % 3 else Vector2(2, 2)), Color(0.8, 0.95, 1.0, 0.35))
	page.draw_rect(Rect2(r.position + Vector2(0, 184), Vector2(w, 12)), Color("29324e") if land else Color("1b2f42"))
	Wildlife.paint(page, id, r.position + Vector2(w / 2.0, 96), {"mossback": 3.0, "leafwing": 6.0, "barkrunner": 3.6, "whistler": 8.0, "craggoat": 5.0, "drifthare": 7.0, "woolback": 1.7, "snowcat": 6.0, "fogmoth": 7.0, "snapjaw": 3.0, "saltplate": 2.0, "ray": 3.0, "deep": 2.0, "hillback": 1.6, "jelly": 4.0, "shoal": 5.0, "minnow": 5.0, "keeper": 2.4, "shrimp": 5.0, "crab": 5.0}[id], clock, not met)
	page.draw_rect(r, PixelUI.BORDER_DIM, false, 2.0)
	if Wildlife.knows("photo", id):
		page.draw_rect(Rect2(r.end - Vector2(152, 34), Vector2(144, 26)), Color("0c1420", 0.9))
		tick(page, r.end - Vector2(144, 27))
		words(page, r.end - Vector2(120, 17), "PHOTOGRAPHED", 10, PixelUI.TEXT)
	words(page, Vector2(RIGHT, 358), a.name if met else "NOT MET YET", 30, PixelUI.TEXT)
	words(page, Vector2(RIGHT, 376), "LIVES: " + a.where, 10, PixelUI.TEAL)
	page.draw_multiline_string(PixelUI.font(), Vector2(RIGHT, 404), (a.text if met else "Something lives there. Go and have a look, and it will be in here.").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w, 20, 5, PixelUI.TEXT if met else PixelUI.TEXT_DIM)
	if Wildlife.friend(id) and a.friend != "":
		heart(page, Vector2(RIGHT, 510))
		words(page, Vector2(RIGHT + 24, 522), a.friend.to_upper(), 10, Color("f0a0b0"))
