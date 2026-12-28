class_name LineMap extends CanvasLayer
## The board at a station of the bullet line: the five cities; pick one that is open and the train goes there.

signal picked(id: String)
var here := ""
var page: Control
var choice := 0

static func open(station: Node, city: String) -> LineMap:
	var m := LineMap.new()
	m.here = city
	station.add_child(m)
	return m

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	Alive.pause(get_tree())
	for i in TerraLine.CITIES.size(): if can_go(i): choice = i
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.7)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page = Control.new()
	page.size = Vector2(760, 408)
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page)
	page.gui_input.connect(on_mouse)

func can_go(i: int) -> bool:
	var c: Dictionary = TerraLine.CITIES[i]
	return c.scene != "" and c.id != here

func row(i: int) -> Rect2: return Rect2(24, 66 + i * 58, 712, 52)

func on_mouse(event: InputEvent) -> void:
	if not event is InputEventMouse: return
	for i in TerraLine.CITIES.size():
		if row(i).has_point((event as InputEventMouse).position):
			if choice != i:
				choice = i
				page.queue_redraw()
			var b := event as InputEventMouseButton
			if b and b.pressed and b.button_index == MOUSE_BUTTON_LEFT: go(i)

func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed: return
	get_viewport().set_input_as_handled()
	if k.echo: return
	var code := k.physical_keycode if k.physical_keycode else k.keycode
	if code == KEY_ESCAPE: close()
	elif code in [KEY_UP, KEY_W]: step(-1)
	elif code in [KEY_DOWN, KEY_S]: step(1)
	elif code in [KEY_ENTER, KEY_SPACE, KEY_F]: go(choice)
	elif code >= KEY_1 and code <= KEY_5: go(code - KEY_1)

func step(d: int) -> void:
	choice = posmod(choice + d, TerraLine.CITIES.size())
	page.queue_redraw()

func go(i: int) -> void:
	choice = i
	page.queue_redraw()
	if not can_go(i): return
	close()
	picked.emit(TerraLine.CITIES[i].id)

func close() -> void:
	Alive.resume(get_tree())
	queue_free()

func word(x: float, y: float, s: String, c: Color, fs := 20) -> void: page.draw_string(PixelUI.font(), Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_page() -> void:
	page.draw_rect(Rect2(Vector2.ZERO, page.size), PixelUI.BG)
	page.draw_rect(Rect2(Vector2.ZERO, page.size), PixelUI.BORDER, false, 2)
	word(24, 38, "TERRA BULLET LINE", PixelUI.TEXT, 30)
	word(560, 36, "WHERE TO, CADET?", PixelUI.TEXT_DIM)
	page.draw_rect(Rect2(24, 54, 712, 2), PixelUI.BORDER_DIM)
	for i in TerraLine.CITIES.size():
		var c: Dictionary = TerraLine.CITIES[i]
		var r := row(i)
		var open_now: bool = c.scene != ""
		if i == choice: page.draw_rect(r, PixelUI.BG_ROW_HOVER)
		var tint: Color = c.color if open_now else PixelUI.BORDER_DIM
		if i < TerraLine.CITIES.size() - 1: page.draw_rect(Rect2(50, r.position.y + 26, 4, 58), PixelUI.BORDER if TerraLine.CITIES[i + 1].scene != "" else PixelUI.BORDER_DIM)
		page.draw_rect(Rect2(42, r.position.y + 16, 20, 20), tint)
		page.draw_rect(Rect2(46, r.position.y + 20, 12, 12), Color.WHITE if c.id == here else PixelUI.BG)
		word(84, r.position.y + 23, c.name, PixelUI.TEXT if open_now else PixelUI.TEXT_DIM)
		word(84, r.position.y + 43, c.land, tint)
		word(270, r.position.y + 33, c.sells if open_now else "LINE NOT OPEN YET", PixelUI.TEXT_DIM)
		if c.id == Trader.city:
			page.draw_rect(Rect2(500, r.position.y + 14, 116, 26), Color("3a2a14"))
			page.draw_rect(Rect2(500, r.position.y + 14, 116, 26), PixelUI.GOLD, false, 2)
			word(508, r.position.y + 34, "MERCHANT", PixelUI.GOLD)
		if c.id == here: word(630, r.position.y + 33, "HERE", PixelUI.GOLD)
		elif open_now: word(630, r.position.y + 33, "%d  TRAVEL" % (i + 1), PixelUI.TEAL)
	word(24, 390, "F / ENTER  BOARD     ESC  STAY", PixelUI.TEXT_DIM)
