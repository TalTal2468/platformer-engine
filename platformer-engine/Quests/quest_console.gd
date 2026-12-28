class_name QuestConsole extends QuestThing
## A machine with a puzzle on its screen: F opens it, ESC leaves it (nothing is lost but the state of the puzzle). A puzzle
## is a subclass: begin() sets it up, key() is one press, paint() draws it, and it calls win() when it is done.

enum Look {NONE, METRO, STEEL, FUEL, STONE}
@export var look := Look.STONE
@export var title := ""
@export_multiline var how := ""
@export_multiline var won_line := ""
## Doesn't follow the light of the level (for the rooms).
@export var bright := true

const ART2 := preload("res://Quests/quest_art2.png")
const LOOKS := [Rect2(), Rect2(76, 0, 30, 36), Rect2(110, 0, 32, 34), Rect2(146, 0, 34, 36), Rect2(184, 0, 34, 34)]
const EDGE := Color(0.32, 0.66, 0.6)
var layer: CanvasLayer
var view: Control
var won := false
var wide := Vector2(740, 470)

func _ready() -> void:
	super()
	if bright: material = SideRoom.unshaded()

## For Ojos: what it is about, and what to do next as it stands.
var hint: String:
	get: return about()
func about() -> String: return ""
func advice() -> String: return ""
func begin() -> void: pass
func key(_code: Key) -> void: pass
func click(_at: Vector2) -> void: pass
func paint() -> void: pass
func run(_delta: float) -> void: pass

func use() -> void:
	hold(true)
	won = false
	Sfx.play_part(self, "activate", -14.0)
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = Control.new()
	view.size = wide
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	view.gui_input.connect(func(e: InputEvent) -> void: if not won and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: click(e.position))
	layer.add_child(view)
	begin()

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null

func close() -> void:
	dropped()
	hold(false)
	if won: Quests.collect(quest, name)

func win() -> void:
	won = true
	Sfx.play_part(self, "start_chime", -14.0)

func blip(high := 660.0) -> void: Sfx.play(self, ShipSfx.blip(high), -20.0)

func live(delta: float) -> void:
	if not busy or layer == null: return
	view.position = ((get_viewport_rect().size - view.size) / 2.0).round()
	if not won: run(delta)
	view.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or (won and event.is_action_pressed("interact")): close()
	elif not won: key(event.physical_keycode)

## Which way a key points, or nothing.
static func way(code: Key) -> Vector2i:
	match code:
		KEY_A, KEY_LEFT: return Vector2i.LEFT
		KEY_D, KEY_RIGHT: return Vector2i.RIGHT
		KEY_W, KEY_UP: return Vector2i.UP
		KEY_S, KEY_DOWN: return Vector2i.DOWN
	return Vector2i.ZERO

func write(at: Vector2, text: String, fs := 20, tint := PixelUI.TEXT) -> void: view.draw_string(PixelUI.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tint)
func box(r: Rect2, c: Color) -> void: view.draw_rect(r, c)

func draw_view() -> void:
	box(Rect2(Vector2.ZERO, view.size), Color(0.02, 0.06, 0.08, 0.98))
	view.draw_rect(Rect2(Vector2.ZERO, view.size), PixelUI.GOOD if won else EDGE, false, 3.0)
	write(Vector2(28, 40), title, 20, Color(0.45, 0.95, 0.85))
	paint()
	view.draw_multiline_string(PixelUI.font(), Vector2(28, view.size.y - 60), won_line if won else how, HORIZONTAL_ALIGNMENT_LEFT, view.size.x - 56, 20, 2, PixelUI.GOLD if won else PixelUI.TEXT_DIM)
	write(Vector2(28, view.size.y - 16), "F  CLOSE" if won else "ESC  LEAVE", 20, PixelUI.TEAL)

func _draw() -> void:
	if look == Look.NONE: return
	var r: Rect2 = LOOKS[look]
	draw_texture_rect_region(ART2, Rect2(Vector2(-r.size.x, -r.size.y * 2.0), r.size * 2.0), r)
	if gone(): draw_rect(Rect2(-4, -r.size.y * 2.0 - 12, 8, 4), PixelUI.GOOD)
	elif wanted() and fmod(clock, 1.2) < 0.6: draw_rect(Rect2(-4, -r.size.y * 2.0 - 12, 8, 4), PixelUI.GOLD)
