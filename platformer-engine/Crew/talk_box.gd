class_name TalkBox extends Control
@warning_ignore_start("integer_division")
## A conversation: the speaker big on the left, what they say typed out along the bottom of the screen, and the answers
## stacked over it on the right, with the world still in sight behind. crew_panel.gd fills it: say(), then add_choice().
## F / ENTER / a click: on with it, or take the answer. W / S or the arrows: up and down. 1 to 9: that answer.

const BOX := Vector2(1040, 176)
const FACE := Vector2(164, 196)
const TEXT_X := 204.0
const LINES := 5                 # on one page
const SPEED := 62.0              # letters a second
## Each speaker's own colour, and how high their voice is.
const VOICE := {"mira": [Color("3f9a72"), 610.0], "ivo": [Color("9a5478"), 380.0], "wen": [Color("c8484e"), 330.0], "illari": [Color("c25a70"), 540.0],
	"marisol": [Color("e07c4e"), 500.0], "astrid": [Color("c89a34"), 430.0], "samir": [Color("4a9aa6"), 350.0], "nila": [Color("5a7ee0"), 690.0],
	"drones": [Color("9478e0"), 720.0], "utility": [Color("e08a3c"), 300.0], "suit": [Color("4a80d8"), 460.0], "jump": [Color("34a8a4"), 640.0],
	"wall": [Color("d09a3c"), 290.0], "tools": [Color("cc4a48"), 260.0], "move": [Color("6cb858"), 580.0], "dash": [Color("30b4b8"), 520.0]}

var who := ""
var radio := false               # over the buoy: a little noise in the picture
var mood := ""
var quest := ""                  # its card is shown beside the answers
var stamp := ""                  # ... with this across it
var pages: PackedStringArray = []
var at_page := 0
var shown := 0.0
var hush := 0.0                  # a breath at the end of a sentence
var picked := 0
var clock := 0.0
var since_done := 0.0
var choices: Array[Button] = []
var icons: Array[String] = []
var words: RichTextLabel
var face: Control
var on_end := Callable()         # F on the last page, when there is nothing to choose

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face = Control.new()
	face.clip_contents = true
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = FACE - Vector2(8, 8)
	face.draw.connect(draw_face)
	add_child(face)
	words = RichTextLabel.new()
	words.bbcode_enabled = true
	words.scroll_active = false
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_font_override("normal_font", PixelUI.font())
	words.add_theme_font_size_override("normal_font_size", 20)
	words.add_theme_color_override("default_color", PixelUI.TEXT)
	words.add_theme_constant_override("line_separation", 5)
	add_child(words)
	open_page(0)

static func plain(text: String) -> String: return text.replace("*", "")
## *word* in gold.
static func marked(text: String) -> String:
	var out := ""
	var parts := text.to_upper().split("*")
	for i in parts.size(): out += "[color=#f2cc70]%s[/color]" % parts[i] if i % 2 else parts[i]
	return out

func say(text: String) -> void:
	pages = PackedStringArray()
	var page := ""
	var open := false                                      # a gold word can run on over the end of a sentence
	for sentence in sentences(text):
		var more := page + sentence
		if page != "" and lines_of(more) > LINES and not open:
			pages.append(page.strip_edges())
			page = sentence
		else: page = more
		if sentence.count("*") % 2: open = not open
	if page.strip_edges() != "" or pages.is_empty(): pages.append(page.strip_edges())

static func sentences(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var now := ""
	for i in text.length():
		now += text[i]
		if text[i] == " " and i > 0 and text[i - 1] in ".!?":
			out.append(now)
			now = ""
	out.append(now)
	return out

func lines_of(text: String) -> int:
	return int(ceilf(PixelUI.font().get_multiline_string_size(plain(text).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, room(), 20).y / PixelUI.font().get_height(20)))
func room() -> float: return BOX.x - TEXT_X - 40.0

## icon: "!" something new, "?" something to hand in, "" its number.
func add_choice(text: String, what: Callable, icon := "") -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", PixelUI.font())
	b.add_theme_font_size_override("font_size", 20)
	for look in ["normal", "hover", "pressed"]:
		var style := PixelUI.box(Color(0.05, 0.08, 0.13, 0.94), PixelUI.BORDER_DIM, 0, 8)
		style.content_margin_left = 46
		style.content_margin_right = 18
		b.add_theme_stylebox_override(look, style)
	var i := choices.size()
	b.pressed.connect(func() -> void:
		Sfx.play(get_parent(), ShipSfx.blip(660.0), -18.0)
		what.call())
	b.mouse_entered.connect(func() -> void: pick(i))
	b.draw.connect(draw_choice.bind(b, i))
	b.hide()
	add_child(b)
	choices.append(b)
	icons.append(icon)

func pick(i: int) -> void:
	if i == picked or choices.is_empty(): return
	picked = posmod(i, choices.size())
	Sfx.play(self, ShipSfx.blip(480.0), -26.0)

func open_page(i: int) -> void:
	at_page = i
	shown = 0.0
	words.text = marked(pages[i] if i < pages.size() else "")
	words.visible_characters = 0

func typing() -> bool: return shown < words.get_total_character_count()
func at_end() -> bool: return not typing() and at_page >= pages.size() - 1

func on() -> void:
	if typing(): shown = words.get_total_character_count()
	elif at_page < pages.size() - 1:
		Sfx.play(self, ShipSfx.blip(560.0), -24.0)
		open_page(at_page + 1)
	elif not choices.is_empty(): choices[picked].pressed.emit()
	elif on_end.is_valid(): on_end.call()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if at_end() and not choices.is_empty(): return     # (the buttons take it)
		on()
	elif event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode
		if event.is_action_pressed("interact") or code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: on()
		elif at_end() and code in [KEY_W, KEY_UP]: pick(picked - 1)
		elif at_end() and code in [KEY_S, KEY_DOWN]: pick(picked + 1)
		elif at_end() and code >= KEY_1 and code <= KEY_9:
			if code - KEY_1 >= choices.size(): return
			choices[code - KEY_1].pressed.emit()
		else: return
	else: return
	if is_inside_tree(): get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	clock += delta
	if typing():
		hush -= delta
		if hush <= 0.0:
			var was := int(shown)
			shown = minf(shown + SPEED * delta, words.get_total_character_count())
			var said := words.get_parsed_text()
			if int(shown) > was and int(shown) < said.length():
				if said[int(shown) - 1] in ".!?" and said[int(shown)] == " ": hush = 0.2
				if int(shown) / 4 != was / 4 and VOICE.has(who): Sfx.play(self, ShipSfx.blip(float(VOICE[who][1]) * [1.0, 1.06, 0.94, 1.12, 0.98][int(shown) / 4 % 5]), -31.0)
		since_done = 0.0
	else: since_done += delta
	words.visible_characters = int(shown)
	var box := frame()
	words.position = box.position + Vector2(TEXT_X, 30)
	words.size = Vector2(room() + 8.0, BOX.y - 36.0)
	face.position = box.position + Vector2(20, -40)
	face.queue_redraw()
	var wide := 380.0
	for b in choices: wide = maxf(wide, b.get_minimum_size().x)
	for i in choices.size():
		var b := choices[i]
		var a := clampf((since_done - 0.04 * i) / 0.12, 0.0, 1.0) if at_end() else 0.0
		b.visible = a > 0.0
		b.modulate.a = a
		b.size = Vector2(minf(wide, 560.0), 36)
		b.position = Vector2(box.end.x - b.size.x + roundf((1.0 - a) * 10.0) * 2.0, box.position.y - 14.0 - (choices.size() - i) * 40.0)
		b.queue_redraw()
	queue_redraw()

func frame() -> Rect2: return Rect2(Vector2((size.x - BOX.x) / 2.0, size.y - BOX.y - 18.0).round(), BOX)
func colour() -> Color: return VOICE[who][0] if VOICE.has(who) else PixelUI.BORDER

# ---------------------------------------------------------------- drawing
func put(on: CanvasItem, at: Vector2, text: String, fs: int, c: Color) -> void: on.draw_string(PixelUI.font(), at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
static func wide_of(text: String, fs: int) -> float: return PixelUI.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func _draw() -> void:
	for i in 12: draw_rect(Rect2(0, size.y - 26.0 * (i + 1), size.x, 26.0 * (i + 1)), Color(0.01, 0.02, 0.05, 0.055))
	var r := frame()
	var c := colour()
	draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Color("0c1420"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), c)
	draw_rect(Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 5)), Color(c, 0.22))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), PixelUI.BORDER_DIM)
	# who it is: a tab on the box's edge
	var title := People.name_of(who) if People.known(who) else who
	var w := wide_of(title, 20) + 28.0
	var tab := Rect2(r.position + Vector2(TEXT_X - 14.0, -17), Vector2(w, 34))
	draw_rect(tab, c.darkened(0.45))
	draw_rect(Rect2(tab.position, Vector2(w, 3)), c.lightened(0.25))
	put(self, tab.position + Vector2(14, 25), title, 20, Color.WHITE)
	var job: String = People.card(who).job if People.known(who) else ""
	if radio and job != "": job += "  -  OVER THE RADIO"
	put(self, Vector2(tab.end.x + 12.0, r.position.y + 21.0), job, 10, PixelUI.TEXT_DIM)
	# the picture's frame
	var f := Rect2(face.position - Vector2(4, 4), FACE)
	draw_rect(Rect2(f.position + Vector2(4, 4), f.size), Color(0, 0, 0, 0.35))
	draw_rect(f, c.darkened(0.35))
	draw_rect(Rect2(f.position, Vector2(f.size.x, 2)), c.lightened(0.3))
	if quest != "" and at_end(): draw_card(Rect2(r.position + Vector2(TEXT_X - 14.0, -190), Vector2(396, 158)), clampf(since_done / 0.15, 0.0, 1.0))
	# more to come
	if not typing() and (at_page < pages.size() - 1 or choices.is_empty()):
		var at := r.end - Vector2(40, 28 + (2 if fmod(clock, 0.8) < 0.4 else 0))
		if at_page < pages.size() - 1: for i in 4: draw_rect(Rect2(at + Vector2(i * 2, i * 2), Vector2(14 - i * 4, 2)), PixelUI.GOLD)
		else: QuestLook.key(self, r.end - Vector2(42, 36), "F")

func draw_face() -> void:
	var c := colour()
	var s := face.size
	for i in 8: face.draw_rect(Rect2(0, i * s.y / 8.0, s.x, s.y / 8.0 + 1.0), Color("101a2c").lerp(c.darkened(0.45), i / 9.0))
	for i in 5: face.draw_rect(Rect2(0, 22 + i * 34, s.x, 2), Color(1, 1, 1, 0.035))
	face.draw_rect(Rect2(0, s.y - 18, s.x, 18), c.darkened(0.6))
	if not People.known(who):                         # nobody yet: the buoy itself, calling
		for q: Array in [[-3, 70, 6, 70], [-22, 136, 44, 8], [-14, 122, 28, 14], [-9, 60, 18, 12]]: face.draw_rect(Rect2(s.x / 2.0 + q[0], q[1], q[2], q[3]), c.lightened(0.25))
		face.draw_rect(Rect2(s.x / 2.0 - 5, 62, 10, 8), PixelUI.GOLD if fmod(clock, 1.0) < 0.5 else c)
		for i in 3: for side: float in [-1.0, 1.0]: for k in 7:
			face.draw_rect(Rect2((Vector2(s.x / 2.0, 66) + Vector2.from_angle((0.0 if side > 0.0 else PI) + (k - 3) * 0.24) * (22.0 + i * 16.0)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 6)), Color(0.7, 1.0, 0.95, 0.9 if int(clock * 4.0) % 4 > i else 0.15))
		return
	var hop := absf(sin(clock * 9.0)) * 4.0 if typing() and hush <= 0.0 else 0.0
	var at := Vector2(70, s.y + 6.0 - roundf(hop / 2.0) * 2.0)
	Explorer.paint(face, at, who, "idle", clock, 4.0)
	Explorer.eyes(face, at, who, "idle", clock, 4.0, false, [0, 1, 1, 0, 0][int(clock * 0.8) % 5], mood if mood != "" and (typing() or since_done < 1.5) else ("happy" if clock < 1.2 else ""), clock)
	if radio:                                             # lines rolling through, and a flicker
		for i in int(s.y / 6.0): face.draw_rect(Rect2(0, i * 6.0, s.x, 2), Color(0.1, 0.5, 0.7, 0.16))
		var roll := fmod(clock * 60.0, s.y + 60.0) - 30.0
		face.draw_rect(Rect2(0, roll, s.x, 14), Color(0.6, 1.0, 1.0, 0.1))
		if fmod(clock, 2.7) < 0.1: face.draw_rect(Rect2(0, fmod(clock * 977.0, s.y), s.x, 6), Color(0.8, 1.0, 1.0, 0.4))

func draw_choice(b: Button, i: int) -> void:
	var on_it := i == picked
	var icon := icons[i]
	var tint := PixelUI.GOLD if icon == "!" else (PixelUI.GOOD if icon == "?" else (PixelUI.TEXT if on_it else PixelUI.TEXT_DIM))
	if on_it:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(colour(), 0.3))
		b.draw_rect(Rect2(0, 0, 4, b.size.y), PixelUI.GOLD)
		b.draw_rect(Rect2(0, b.size.y - 2, b.size.x, 2), Color(PixelUI.GOLD, 0.5))
	var cap := Rect2(12, 7, 22, 22)
	b.draw_rect(cap, Color(tint, 0.95) if icon != "" else Color(1, 1, 1, 0.08))
	var mark := icon if icon != "" else str(i + 1)
	put(b, cap.position + Vector2(roundf((22.0 - wide_of(mark, 20)) / 2.0) + 1.0, 18), mark, 20, Color("0c1420") if icon != "" else tint)
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", tint)

func draw_card(r: Rect2, a: float) -> void:
	r.position.y += roundf((1.0 - a) * 6.0) * 2.0
	draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Color(0, 0, 0, 0.35 * a))
	draw_rect(r, Color("0c1420", a))
	draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Color(PixelUI.GOLD, a))
	if a < 1.0: return
	var q: Dictionary = Quests.LIST[quest]
	QuestLook.planet(self, r.position + Vector2(34, 30), q.planet, 12.0)
	put(self, r.position + Vector2(58, 28), q.title, 20, PixelUI.GOLD)
	put(self, r.position + Vector2(58, 44), QuestLook.place_of(quest), 10, PixelUI.TEXT_DIM)
	draw_rect(Rect2(r.position + Vector2(20, 58), Vector2(r.size.x - 40, 2)), PixelUI.BORDER_DIM)
	var todo := mini(q.steps.size(), 3)
	for i in todo:
		var text: String = q.steps[i].text + ("  x%d" % q.steps[i].find if int(q.steps[i].get("find", 1)) > 1 else "")
		if i == 2 and q.steps.size() > 3: text = "... AND %d MORE" % (q.steps.size() - 2)
		draw_rect(Rect2(r.position + Vector2(20, 71 + i * 15), Vector2(6, 6)), PixelUI.GOOD if stamp != "" else PixelUI.TEAL)
		put(self, r.position + Vector2(34, 78 + i * 15), text, 10, PixelUI.TEXT)
	QuestLook.pay(self, r.position + Vector2(20, 122), quest)
	if stamp != "":
		var w := wide_of(stamp, 20) + 24.0
		var s := Rect2(r.end - Vector2(w + 14.0, 48 + roundf(maxf(0.0, 0.3 - since_done) * 40.0) * 2.0), Vector2(w, 34))
		draw_rect(s, Color("0c1420"))
		draw_rect(s, PixelUI.GOOD, false, 3.0)
		put(self, s.position + Vector2(12, 25), stamp, 20, PixelUI.GOOD)
