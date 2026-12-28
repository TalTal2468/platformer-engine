class_name AstraBeacon extends QuestThing
## LAST SIGNALS: one of ASTRA-4's beacons, still sending under the noise. On the receiver, A / D change how close the waves
## are and W / S how high. When yours lies on theirs for a moment, the words come out. ESC leaves it.

@export_multiline var message := ""
## Their wave: how many crests (2 to 9), and how high (0.2 to 1).
@export var crests := 5.0
@export var height := 0.7

const SCREEN := Rect2(30, 62, 680, 150)
const HOLD := 0.9
var mine := Vector2(2.0, 0.3)
var held := 0.0
var told := false
var layer: CanvasLayer
var view: Control

func use() -> void:
	hold(true)
	mine = Vector2(2.0 if crests > 5.5 else 9.0, 0.25 if height > 0.6 else 1.0)
	held = 0.0
	told = false
	Sfx.play_part(self, "activate", -10.0)
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = Control.new()
	view.size = Vector2(740, 344)
	view.draw.connect(draw_receiver)
	layer.add_child(view)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null

func close() -> void:
	dropped()
	hold(false)
	if told: Quests.collect(quest, name)

## How well the two waves lie on each other, 0 to 1.
func match_now() -> float:
	return clampf(1.0 - maxf(absf(mine.x - crests) / 2.2, absf(mine.y - height) / 0.45), 0.0, 1.0)

func tune(by: Vector2) -> void:
	mine.x = clampf(mine.x + by.x, 1.5, 9.5)
	mine.y = clampf(mine.y + by.y, 0.15, 1.0)

static func pressed(a: Key, b: Key) -> float: return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))

func live(delta: float) -> void:
	if not busy or layer == null: return
	view.position = ((get_viewport_rect().size - view.size) / 2.0).round()
	view.queue_redraw()
	if told: return
	tune(Vector2((pressed(KEY_D, KEY_RIGHT) - pressed(KEY_A, KEY_LEFT)) * 1.5, (pressed(KEY_W, KEY_UP) - pressed(KEY_S, KEY_DOWN)) * 0.35) * delta)
	held = held + delta if match_now() > 0.86 else maxf(held - delta * 2.0, 0.0)
	if held >= HOLD:
		told = true
		Sfx.play_part(self, "start_chime", -14.0)

func _unhandled_input(event: InputEvent) -> void:
	if not busy: return
	if event.is_action_pressed("ui_cancel") or (told and event.is_action_pressed("interact") and not event.is_echo()):
		get_viewport().set_input_as_handled()
		close()

func wave(crest_count: float, high: float, tint: Color, noise: float) -> void:
	var line := PackedVector2Array()
	for i in 161:
		var x := i / 160.0
		var y := sin(x * TAU * crest_count + clock * 2.0) * high * 62.0
		if noise > 0.0: y += (fposmod(sin(i * 91.7 + floorf(clock * 14.0) * 37.3) * 4375.0, 1.0) - 0.5) * noise
		line.append(SCREEN.position + Vector2(x * SCREEN.size.x, SCREEN.size.y / 2.0 + roundf(y / 2.0) * 2.0))
	view.draw_polyline(line, tint, 3.0)

## The message, more of it the better the waves fit.
func words_now() -> String:
	var clear := 1.0 if told else match_now()
	var out := ""
	for i in message.length():
		var c := message[i]
		out += c if c in " \n" or fposmod(sin(i * 12.99) * 43758.5, 1.0) < clear * clear else "#/=-+:"[(i * 7 + int(clock * 12.0)) % 6]
	return out

func draw_receiver() -> void:
	var font := PixelUI.font()
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(0.02, 0.07, 0.07, 0.97))
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(0.32, 0.66, 0.6), false, 3.0)
	view.draw_string(font, Vector2(30, 42), "ASTRA-4 // BEACON", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.45, 0.95, 0.85))
	view.draw_rect(SCREEN, Color(0.01, 0.03, 0.04))
	for i in range(1, 8): view.draw_rect(Rect2(SCREEN.position.x + i * 85, SCREEN.position.y, 1, SCREEN.size.y), Color(0.3, 0.7, 0.65, 0.16))
	view.draw_rect(Rect2(SCREEN.position.x, SCREEN.get_center().y, SCREEN.size.x, 1), Color(0.3, 0.7, 0.65, 0.3))
	var fit := match_now()
	wave(crests, height, Color(0.95, 0.72, 0.3, 0.85), 0.0 if told else 26.0 * (1.0 - fit))
	wave(mine.x, mine.y, PixelUI.GOOD if told or fit > 0.86 else PixelUI.TEAL, 0.0)
	view.draw_rect(Rect2(SCREEN.position.x, 218, SCREEN.size.x, 6), PixelUI.BORDER_DIM)
	view.draw_rect(Rect2(SCREEN.position.x, 218, SCREEN.size.x * (1.0 if told else held / HOLD), 6), PixelUI.GOOD)
	view.draw_multiline_string(font, Vector2(30, 252), words_now(), HORIZONTAL_ALIGNMENT_LEFT, 680, 20, 3, PixelUI.TEXT if told else PixelUI.TEXT_DIM)
	view.draw_string(font, Vector2(30, 328), "F  CLOSE" if told else "A / D  CLOSER OR WIDER     W / S  HIGHER OR LOWER     ESC  LEAVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEAL)

func _draw() -> void:
	part(Vector2(-22, -70), Rect2(54, 0, 22, 36))
	var on := gone() or fmod(clock, 2.4) < 0.12          # a faint blink now and then; steady once it was heard
	if on:
		draw_rect(Rect2(-4, -64, 8, 4), Color8(255, 176, 80) if not gone() else Color8(110, 240, 190))
		draw_rect(Rect2(-10, -70, 20, 16), Color(1.0, 0.7, 0.3, 0.14) if not gone() else Color(0.4, 1.0, 0.75, 0.14))
