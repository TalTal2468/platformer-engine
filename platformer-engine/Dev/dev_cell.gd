extends Control
## One thing on a page of the dev panel, drawn by itself: a key to press, a switch, a dial, a choice, or only words.
## What it shows and does stands in `item` (see dev_pages.gd). Right-click pins it to the first page.
signal used
signal pinned

const HIGH := 34.0
var item := {}
var hot := false
var held := false
var star := false                # it is pinned
var number := 0                  # as which one (ALT+1 .. 9)
var ahead := Callable()          # called before anything is changed

func setup(what: Dictionary) -> void:
	item = what
	custom_minimum_size.y = HIGH
	mouse_filter = Control.MOUSE_FILTER_PASS
	if not live(): return
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: hot = true; queue_redraw())
	mouse_exited.connect(func() -> void: hot = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func live() -> bool: return item.kind in ["key", "flip", "dial", "pick"]
func off() -> bool: return item.has("off") and item.off.call()

## The game's letters; what they lack (_ = < >) comes from the engine's own.
static var letters: FontVariation
static func font() -> Font:
	if letters == null:
		letters = FontVariation.new()
		letters.base_font = PixelUI.font()
		letters.fallbacks = [ThemeDB.fallback_font]
	return letters

static func wide(text: String, fs := 20) -> float: return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

## Where a dial's bar runs.
func bar() -> Rect2: return Rect2(roundf(size.x * 0.48), 13, roundf(size.x * 0.52) - 86.0, 8)

# ---------------------------------------------------------------- using it
func press() -> void:
	if off(): return
	if item.kind != "key": first()
	match item.kind:
		"flip": item.put.call(not item.now.call())
		"pick": turn(1)
		"key": pass                                         # (the panel does it: it may close, or go somewhere)
	if item.kind != "pick": used.emit()

func turn(way: int) -> void:
	if off(): return
	if item.kind == "dial": give(item.now.call() + item.step * way)
	elif item.kind == "pick":
		first()
		var at: int = item.list.map(func(e: Array) -> Variant: return e[0]).find(item.now.call())
		item.put.call(item.list[posmod(at + way, item.list.size())][0])
		used.emit()
	elif item.kind == "flip": press()

func first() -> void: if ahead.is_valid(): ahead.call()

func give(v: float) -> void:
	first()
	item.put.call(clampf(snappedf(v, item.step), item.low, item.high))
	used.emit()

func back() -> void: if item.has("norm") and not off(): give(item.norm)

func _gui_input(event: InputEvent) -> void:
	if not live(): return
	var b := event as InputEventMouseButton
	if b != null and b.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		held = b.pressed and item.kind == "dial" and not off()
		if held: slide(b.position.x)
		elif b.pressed and item.kind == "pick": turn(-1 if b.position.x < size.x - 60.0 and b.position.x > size.x * 0.4 and b.position.x < size.x * 0.4 + 60.0 else 1)
		elif b.pressed: press()
	elif b != null and b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
		accept_event()
		if item.kind == "dial": back()
		else: pinned.emit()
	elif event is InputEventMouseMotion and held:
		accept_event()
		slide(event.position.x)

func slide(x: float) -> void:
	var r := bar()
	give(lerpf(item.low, item.high, clampf((x - r.position.x) / r.size.x, 0.0, 1.0)))

# ---------------------------------------------------------------- how it looks
func put(x: float, text: String, c: Color, fs := 20, y := 24.0, room := -1.0) -> void:
	draw_string(font(), Vector2(roundf(x), y), text, HORIZONTAL_ALIGNMENT_LEFT, room, fs, c)

func _draw() -> void:
	var focus := has_focus()
	var gone := off()
	var text: String = item.get("text", "")
	var ink := PixelUI.TEXT_DIM.darkened(0.35) if gone else (PixelUI.TEXT if hot or focus else Color(0.84, 0.89, 0.96))
	match item.kind:
		"head":
			put(0, text, PixelUI.TEAL, 20, 26)
			var from := wide(text) + 14.0
			if item.get("say", "") != "":
				put(from, item.say, PixelUI.TEXT_DIM, 10, 24)
				from += wide(item.say, 10) + 14.0
			if from < size.x: draw_rect(Rect2(roundf(from), 19, size.x - roundf(from), 2), Color(PixelUI.BORDER_DIM, 0.6))
			return
		"say":
			put(2, item.words.call() if item.has("words") else text, item.get("tint", PixelUI.TEXT), item.get("fs", 20), 23, size.x)
			return
		"line":
			draw_rect(Rect2(Vector2.ZERO, size), PixelUI.BG_ROW)
			draw_rect(Rect2(0, 0, 4, size.y), item.get("tint", PixelUI.BORDER_DIM))
			put(16, text, item.get("ink", PixelUI.TEXT), 20, 21 if item.sub != "" else size.y / 2.0 + 8.0, item.room)
			put(16, item.get("sub", ""), PixelUI.TEXT_DIM, 10, 37, item.room)
			return
	var on: bool = item.now.call() if item.kind == "flip" else (item.has("on") and item.on.call())
	var fill := PixelUI.BG_BTN_HOVER if hot or focus else PixelUI.BG_BTN
	if item.kind == "key" and on: fill = Color(0.10, 0.36, 0.44)
	if gone: fill = Color(PixelUI.BG_BTN, 0.4)
	draw_rect(Rect2(Vector2.ZERO, size), fill)
	draw_rect(Rect2(0, size.y - 2, size.x, 2), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), PixelUI.TEXT if focus else (item.get("tint", PixelUI.BORDER) if (hot or on) and not gone else PixelUI.BORDER_DIM), false, 2.0)
	match item.kind:
		"key": put((size.x - wide(text)) / 2.0, text, item.tint if item.has("tint") and not gone else ink)
		"flip":
			draw_rect(Rect2(10, 9, 32, 16), Color(0.03, 0.04, 0.07))
			draw_rect(Rect2(10, 9, 32, 16), PixelUI.GOOD if on else PixelUI.BORDER_DIM, false, 2.0)
			draw_rect(Rect2(28 if on else 12, 11, 12, 12), PixelUI.GOOD if on else PixelUI.TEXT_DIM)
			put(52, text, ink)
			var tip: String = item.get("key", "")
			if tip != "": put(size.x - wide(tip, 10) - (24 if star else 12), tip, PixelUI.TEXT_DIM, 10, 21)
		"dial":
			var r := bar()
			var v: float = item.now.call()
			put(10, text, ink)
			draw_rect(r, Color(0.03, 0.04, 0.07))
			var u := clampf(inverse_lerp(item.low, item.high, v), 0.0, 1.0)
			draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * u / 2.0) * 2.0, r.size.y)), PixelUI.TEAL if not gone else PixelUI.BORDER_DIM)
			if item.has("norm"): draw_rect(Rect2(roundf(r.position.x + r.size.x * inverse_lerp(item.low, item.high, item.norm)) - 1.0, r.position.y - 4, 2, 16), PixelUI.GOLD)
			draw_rect(Rect2(roundf(r.position.x + r.size.x * u) - 4.0, r.position.y - 5, 8, 18), PixelUI.TEXT if not gone else PixelUI.TEXT_DIM)
			var said: String = item.say.call(v) if item.has("say") else "%d" % roundi(v)
			put(size.x - wide(said) - 12.0, said, PixelUI.GOLD if not gone else ink)
		"pick":
			put(10, text, ink)
			var now: Variant = item.now.call()
			var said := "?"
			for e: Array in item.list: if e[0] == now: said = e[1]
			var from := roundf(size.x * 0.4)
			for i in 5:                                       # two little arrows
				draw_rect(Rect2(from + 10 + i * 2, 17 - i * 2, 2, i * 4 + 2), PixelUI.BORDER if hot or focus else PixelUI.TEXT_DIM)
				draw_rect(Rect2(size.x - 14 - i * 2, 17 - i * 2, 2, i * 4 + 2), PixelUI.BORDER if hot or focus else PixelUI.TEXT_DIM)
			var room := size.x - from - 60.0
			put(from + 30.0 + maxf((room - wide(said)) / 2.0, 0.0), said, PixelUI.GOLD if not gone else ink, 20, 24, room)
	if star:
		var told: bool = number > 0 and item.kind in ["key", "flip"]
		draw_rect(Rect2(size.x - 14, 0, 14, 14) if told else Rect2(size.x - 8, 0, 8, 8), PixelUI.GOLD)
		if told: put(size.x - 10, str(number), Color(0.08, 0.09, 0.14), 10, 11)
