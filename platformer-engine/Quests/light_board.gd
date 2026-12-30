class_name LightBoard extends QuestThing
## Illari's light board, for the ice bridge above the clouds (ColdShade): sixteen stones on a table, four heights, each height once in every row
## and column. A number at the edge says how many of them the low sun reaches from there: a tall one hides the shorter ones behind it.
## (With these five numbers there is only one way to set them.)
const N := 4
const CLUES := {5: 3, 6: 2, 7: 1, 8: 3, 12: 2}          # row r: 2r from the left, 2r+1 from the right; column c: 8+2c from above, 9+2c from below
const ANSWER := [1, 4, 2, 3, 2, 3, 4, 1, 4, 1, 3, 2, 3, 2, 1, 4]
const SIZE := Vector2(792, 520)
const CELL := 84.0
const FROM := Vector2(120, 92)
const STONE := [Color8(136, 124, 116), Color8(168, 146, 126), Color8(202, 172, 138), Color8(240, 206, 156)]
var stones: Array[int] = []
var at := Vector2i.ZERO
var shown := false
var t := 0.0
var layer: CanvasLayer
var view: Control
var title := "THE LIGHT BOARD"
var hint: String:
	get: return "The number is how many stones the sun touches from that side. A one means the tallest stands right there."

func _init() -> void:
	stones.resize(N * N)
	stones.fill(0)

func gone() -> bool: return Quests.flags.has("shade_board")
func wanted() -> bool: return Quests.active("climb") and Quests.flags.has("shade_called") and not gone()

static func line_of(list: Array, clue: int) -> Array:
	var out := []
	@warning_ignore("integer_division")
	var k := clue % 8 / 2
	for i in N: out.append(list[k * N + i] if clue < 8 else list[i * N + k])
	if clue % 2: out.reverse()
	return out

## How many of a row the sun reaches (-1: one of them is still missing).
static func lit(row: Array) -> int:
	var top := 0
	var n := 0
	for h: int in row:
		if h == 0: return -1
		if h > top:
			top = h
			n += 1
	return n

## Whether that height is in the row or the column twice.
static func twice(list: Array, i: int) -> bool:
	if list[i] == 0: return false
	@warning_ignore("integer_division")
	var r := i / N
	for k in N: if (k != i % N and list[r * N + k] == list[i]) or (k != r and list[k * N + i % N] == list[i]): return true
	return false

static func right(list: Array) -> bool:
	for i in N * N: if list[i] == 0 or twice(list, i): return false
	for c: int in CLUES: if lit(line_of(list, c)) != CLUES[c]: return false
	return true

func advice() -> String:
	for i in N * N: if stones[i] != ANSWER[i]:
		@warning_ignore("integer_division")
		return "ROW %d, STONE %d: HEIGHT %d" % [i / N + 1, i % N + 1, ANSWER[i]]
	return "LOOK AT THE BOARD"

func use() -> void:
	hold(true)
	shown = false
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.05, 0.74)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = Control.new()
	view.size = SIZE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	view.gui_input.connect(func(e: InputEvent) -> void:
		if not e is InputEventMouse: return
		var c := Vector2i(((e.position - FROM) / CELL).floor())
		if c.x < 0 or c.y < 0 or c.x >= N or c.y >= N: return
		at = c
		if e is InputEventMouseButton and e.pressed: change(1 if e.button_index == MOUSE_BUTTON_LEFT else (-1 if e.button_index == MOUSE_BUTTON_RIGHT else 0)))
	layer.add_child(view)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null

func leave() -> void:
	dropped()
	hold(false)
	if not shown: return
	Quests.flag("shade_board")
	GroveKit.chime(self, -10.0)
	MiningState.say(self, "Every stone in the light it's meant to be in. Illari has got to see this.")

func change(by: int) -> void:
	if by != 0: put(posmod(stones[at.y * N + at.x] + by, N + 1))

func put(h: int) -> void:
	if shown: return
	stones[at.y * N + at.x] = h
	Sfx.play_part(self, "stones_falling", -26.0, 0.1, 0.15, 1.5 - h * 0.12)
	if right(stones):
		shown = true
		t = 0.0

func live(delta: float) -> void:
	if not busy or layer == null: return
	t += delta
	view.position = ((get_viewport_rect().size - SIZE) / 2.0).round()
	view.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	var k: Key = event.physical_keycode
	if event.is_action_pressed("ui_cancel") or (shown and t > 1.0 and event.is_action_pressed("interact")): leave()
	elif shown: return
	elif k >= KEY_0 and k <= KEY_4: put(k - KEY_0)
	elif k in [KEY_F, KEY_SPACE, KEY_ENTER]: change(1)
	elif k == KEY_T: stones.fill(0)
	else:
		var to: Vector2i = {KEY_A: Vector2i.LEFT, KEY_LEFT: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_RIGHT: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_UP: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_DOWN: Vector2i.DOWN}.get(k, Vector2i.ZERO)
		at = Vector2i(posmod(at.x + to.x, N), posmod(at.y + to.y, N))

# ---------------------------------------------------------------- the table
func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	var ink := Color8(46, 36, 44)
	for x: float in [-40.0, 30.0]: b(x - 2, -34, 14, 36, ink); b(x, -32, 10, 32, Color8(122, 84, 62)); b(x, -32, 4, 32, Color8(158, 112, 80))
	b(-54, -44, 108, 14, ink); b(-52, -42, 104, 10, Color8(166, 118, 82)); b(-52, -42, 104, 4, Color8(206, 156, 108))
	for i in 7:
		var h: float = [10, 22, 14, 26, 8, 18, 12][i]
		b(-46 + i * 13, -44 - h, 12, h, ink); b(-44 + i * 13, -42 - h, 8, h - 2, STONE[i % 4]); b(-44 + i * 13, -42 - h, 8, 2, Color8(255, 226, 164))
	if gone(): b(-14, -82, 28, 4, PixelUI.GOOD)

func draw_view() -> void:
	var v := view
	var box := func(r: Rect2, c: Color) -> void: v.draw_rect(r, c)
	box.call(Rect2(-6, -6, SIZE.x + 12, SIZE.y - 28), Color8(46, 36, 44))
	box.call(Rect2(0, 0, SIZE.x, SIZE.y - 40), Color8(146, 100, 70))
	for i in 6: box.call(Rect2(0, i * 80, SIZE.x, 4), Color8(168, 120, 84)); box.call(Rect2(0, i * 80 + 74, SIZE.x, 4), Color8(124, 82, 60))
	box.call(Rect2(FROM - Vector2(10, 10), Vector2(CELL * N + 20, CELL * N + 20)), Color8(46, 36, 44))
	box.call(Rect2(FROM - Vector2(6, 6), Vector2(CELL * N + 12, CELL * N + 12)), Color8(94, 70, 66))
	for i in N * N:
		@warning_ignore("integer_division")
		var p := FROM + Vector2(i % N, i / N) * CELL
		box.call(Rect2(p + Vector2(2, 2), Vector2(CELL - 4, CELL - 4)), Color8(72, 52, 54))
		var h := stones[i]
		if h > 0:                                                         # the higher, the more steps, and the lighter on top
			box.call(Rect2(p + Vector2(8, 8), Vector2(CELL - 16, CELL - 16)), Color8(46, 36, 44))
			for k in h:
				var s := 5.0 * k
				box.call(Rect2(p + Vector2(10 + s, 10 + s), Vector2(CELL - 20 - s * 2, CELL - 20 - s * 2)), STONE[k].darkened(0.28))
				box.call(Rect2(p + Vector2(10 + s, 10 + s), Vector2(CELL - 23 - s * 2, CELL - 23 - s * 2)), STONE[k])
			v.draw_string(PixelUI.font(), p + Vector2(CELL / 2.0 - 8, CELL / 2.0 + 11), str(h), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, PixelUI.BAD if twice(stones, i) else Color8(66, 46, 48))
		if Vector2i(p - FROM) / int(CELL) == at and not shown:
			for q: Array in [[0, 0, 24, 4], [0, 0, 4, 24], [60, 0, 24, 4], [80, 0, 4, 24], [0, 80, 24, 4], [0, 60, 4, 24], [60, 80, 24, 4], [80, 60, 4, 24]]: box.call(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), PixelUI.GOLD)
	for c: int in CLUES:                                                # a small sun at the edge, with its number
		@warning_ignore("integer_division")
		var k := c % 8 / 2
		var side := -48.0 if c % 2 == 0 else CELL * N + 48.0
		var p := FROM + (Vector2(side, (k + 0.5) * CELL) if c < 8 else Vector2((k + 0.5) * CELL, side))
		var n := lit(line_of(stones, c))
		var tint := Color8(255, 214, 110) if n == CLUES[c] else (Color8(214, 116, 92) if n > 0 else Color8(236, 190, 128))
		for q: Array in [[-24, -10, 48, 20], [-10, -24, 20, 48], [-19, -19, 38, 38]]: box.call(Rect2(p + Vector2(q[0] - 2, q[1] - 2), Vector2(q[2] + 4, q[3] + 4)), Color8(46, 36, 44))
		for q: Array in [[-24, -10, 48, 20], [-10, -24, 20, 48], [-19, -19, 38, 38]]: box.call(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), tint)
		v.draw_string(PixelUI.font(), p + Vector2(-8, 11), str(CLUES[c]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color8(66, 46, 48))
	var x := FROM.x + CELL * N + 92.0
	var words := ["THE LIGHT BOARD", "", "FOUR HEIGHTS, 1 TO 4", "EACH ONCE IN EVERY", "ROW AND COLUMN", "", "A SUN AT THE EDGE:", "SO MANY STONES IT", "REACHES FROM THERE", "", "A TALL STONE HIDES", "THE SHORTER ONES", "BEHIND IT"]
	for i in words.size(): v.draw_string(PixelUI.font(), Vector2(x, 100 + i * 25), words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD if i == 0 else Color8(255, 238, 212))
	var said := "EVERY STONE IN ITS LIGHT      F  GO ON" if shown else "WASD  MOVE    1-4  HOW HIGH    0  TAKE AWAY    T  START AGAIN    ESC  LEAVE"
	var w := TalkBox.wide_of(said, 20)
	box.call(Rect2(roundf((SIZE.x - w) / 2.0) - 12, SIZE.y - 24, w + 24, 30), PixelUI.BG)
	v.draw_string(PixelUI.font(), Vector2(roundf((SIZE.x - w) / 2.0), SIZE.y - 2), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD if shown else PixelUI.TEXT)
