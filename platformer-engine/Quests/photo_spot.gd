class_name PhotoSpot extends QuestThing
## POSTCARDS: a camera on three legs. F waits for the hour the picture needs (the day runs by), then the viewfinder opens:
## move it with WASD until what matters is in the middle, and F takes the picture.
const ART2 := preload("res://Quests/quest_art2.png")
@export var hour := CityDay.NIGHT
@export var subject := ""
## Where that is on the screen (0 to 1 across, 0 to 1 down), while the cadet stands at the camera.
@export var aim := Vector2(0.6, 0.3)
const FRAME := Vector2(420, 264)
const NAMES := ["DAY", "DUSK", "NIGHT", "DAWN"]
enum {OFF, WAITING, AIMING, SHOWN}
var phase := OFF
var at := Vector2.ZERO
var t := 0.0
var picture: ImageTexture
var layer: CanvasLayer
var view: Control

func use() -> void:
	hold(true)
	phase = WAITING
	t = 0.0
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.draw.connect(draw_view)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	phase = OFF

func close(took := false) -> void:
	dropped()
	hold(false)
	if took: Quests.collect(quest, name)

func target() -> Vector2: return (aim * view.size).round()
func on_it() -> bool: return at.distance_to(target() + sway()) < 30.0
func sway() -> Vector2: return Vector2(sin(clock * 1.1) * 14.0, sin(clock * 1.7) * 9.0)

func live(delta: float) -> void:
	if not busy or layer == null: return
	t += delta
	view.queue_redraw()
	match phase:
		WAITING:
			if CityDay.amount(hour) > 0.97:
				phase = AIMING
				at = view.size * Vector2(0.3 if aim.x > 0.5 else 0.7, 0.62)
				Sfx.play(self, ShipSfx.blip(880.0), -18.0)
			else: CityDay.hour = fposmod(CityDay.hour + delta * 26.0, CityDay.LONG)
		AIMING:
			var push := Vector2(AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT), AstraBeacon.pressed(KEY_S, KEY_DOWN) - AstraBeacon.pressed(KEY_W, KEY_UP))
			at = (at + push * 260.0 * delta).clamp(FRAME / 2.0, view.size - FRAME / 2.0)
		SHOWN: if t > 2.6: close(true)

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") and phase != SHOWN: close()
	elif event.is_action_pressed("interact") and phase == AIMING and t > 0.3:
		if on_it(): snap()
		else: Sfx.play(self, ShipSfx.blip(240.0), -18.0)

func snap() -> void:
	phase = SHOWN
	t = 0.0
	view.hide()                                              # (not the viewfinder itself)
	for i in 2: await get_tree().process_frame
	if layer == null: return
	view.show()
	var shot := get_viewport().get_texture().get_image()
	if shot and not shot.is_empty():                        # (what the frame was on, as it is on the screen)
		var k := Vector2(shot.get_size()) / view.size
		picture = ImageTexture.create_from_image(shot.get_region(Rect2i(Rect2((at - FRAME / 2.0 + Vector2(6, 6)) * k, (FRAME - Vector2(12, 12)) * k))))
	Sfx.play_part(self, "activate", -12.0, 0.0, 0.4, 1.8)

func text(y: float, words_now: String, tint := PixelUI.TEXT) -> void:
	var w := PixelUI.font().get_string_size(words_now, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var x := roundf((view.size.x - w) / 2.0)
	view.draw_rect(Rect2(x - 14, y - 22, w + 28, 32), PixelUI.BG)
	view.draw_string(PixelUI.font(), Vector2(x, y), words_now, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint)

func draw_view() -> void:
	if phase == WAITING: text(80, "WAITING FOR " + NAMES[hour] + "  " + ".".repeat(1 + int(t * 3.0) % 3), PixelUI.GOLD)
	if phase == AIMING:
		var good := on_it()
		var tint := PixelUI.GOOD if good else PixelUI.TEXT
		var r := Rect2((at - FRAME / 2.0).round(), FRAME)
		for q: Rect2 in [Rect2(0, 0, view.size.x, r.position.y), Rect2(0, r.end.y, view.size.x, view.size.y), Rect2(0, r.position.y, r.position.x, FRAME.y), Rect2(r.end.x, r.position.y, view.size.x, FRAME.y)]: view.draw_rect(q, Color(0, 0, 0, 0.45))
		for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]:
			var c := at + FRAME / 2.0 * Vector2(sx, sy)
			view.draw_rect(Rect2(c, Vector2.ZERO).expand(c - Vector2(sx * 40.0, sy * 4.0)), tint)
			view.draw_rect(Rect2(c, Vector2.ZERO).expand(c - Vector2(sx * 4.0, sy * 40.0)), tint)
		for q: Rect2 in [Rect2(-12, -1, 24, 3), Rect2(-1, -12, 3, 24)]: view.draw_rect(Rect2(at.round() + q.position, q.size), tint)
		var s := (target() + sway()).round()                 # what to have in the middle
		for k in 4: view.draw_rect(Rect2(s + Vector2.from_angle(k * PI / 2.0 + PI / 4.0) * 22.0 - Vector2(3, 3), Vector2(6, 6)), PixelUI.GOLD if fmod(clock, 0.8) < 0.6 or good else Color(PixelUI.GOLD, 0.4))
		text(view.size.y - 74.0, subject + ("     F  TAKE IT" if good else "     WASD  MOVE THE CAMERA"), tint)
	if phase == SHOWN:
		var a := clampf(1.0 - t * 3.0, 0.0, 1.0)
		if picture:
			var c := (view.size / 2.0 + Vector2(0, maxf(0.0, 0.5 - t) * 500.0)).round()
			view.draw_rect(Rect2(c - FRAME / 2.0 - Vector2(14, 14), FRAME + Vector2(28, 62)), Color8(246, 240, 226))
			view.draw_texture_rect(picture, Rect2(c - FRAME / 2.0, FRAME), false)
			view.draw_string(PixelUI.font(), c + Vector2(-FRAME.x / 2.0 + 4.0, FRAME.y / 2.0 + 32.0), subject, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(60, 56, 80))
		view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(1, 1, 1, a))

func _draw() -> void:
	draw_texture_rect_region(ART2, Rect2(-20, -70, 40, 72), Rect2(222, 0, 20, 36))
	if gone(): draw_rect(Rect2(-14, -62, 6, 4), PixelUI.GOOD)
