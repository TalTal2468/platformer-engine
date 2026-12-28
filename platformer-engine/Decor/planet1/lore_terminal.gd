class_name LoreTerminal extends Node2D
## A half-working computer in a wreck: its screen flickers; walk up and press F (or click it) to read the log on it.
## The log comes up on a flickering old screen and types out; F, Escape or a click closes it.

@export var archive_id := ""
@export var texture: Texture2D
@export var pixel_scale := 2.0
@export var title := "LOG"
@export_multiline var text := ""
@export var reach := 70.0
## Where the screen is in the picture (art pixels), for the glow.
@export var screen := Rect2(4, 5, 16, 10)
## The prompt's words, and where to put it (the caves' glow layer, so the dark doesn't swallow it).
@export var prompt_text := "F - READ THE LOG"
@export var prompt_layer: NodePath
## A machine (a log, a recorder, a console), not a carving: it beeps when opened.
@export var tech := false
## A builder machine: it wakes with their own sound, not a human beep.
@export var alien := false

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const GLOW := Color(0.45, 0.95, 0.85)

var prompt: WallSign
var player: Player
var clock := 0.0
var key_was_down := true
var reading := false
var layer: CanvasLayer
var body: Label

func _ready() -> void:
	prompt = MiningState.prompt(self, prompt_text, prompt_layer, GLOW)
	player = get_tree().get_first_node_in_group("player") as Player

func near() -> bool:
	return player != null and player.global_position.distance_to(global_position) < reach

func _process(delta: float) -> void:
	clock += delta
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down:
		if reading: close()
		elif near() and player.can_move: open()
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near() and not reading else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-90, -150)
	if reading and body: body.modulate.a = 0.85 + 0.15 * sin(clock * 37.0) * (1.0 if fmod(clock, 2.3) < 0.15 else 0.2)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if reading and (event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed)):
		get_viewport().set_input_as_handled()
		close()
	elif not reading and texture and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var size := texture.get_size() * pixel_scale
		var box := Rect2(global_position - Vector2(size.x / 2.0, size.y), size).grow(10.0)
		if box.has_point(get_global_mouse_position()) and near() and player.can_move:
			get_viewport().set_input_as_handled()
			open()

func open() -> void:
	if not archive_id.is_empty(): Crew.record(archive_id, text)
	Quests.saw(title)
	reading = true
	if alien: Sfx.play(self, Sfx.alien(), -12.0)
	elif tech: Sfx.play_part(self, "activate", -10.0)
	player.can_move = false
	player.velocity = Vector2.ZERO
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.07, 0.07, 0.96)
	style.border_color = GLOW.darkened(0.3)
	style.set_border_width_all(3)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(720, 0)
	panel.position = Vector2(-360, -150)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", FONT)
	head.add_theme_font_size_override("font_size", 20)
	head.add_theme_color_override("font_color", GLOW)
	box.add_child(head)
	body = Label.new()
	body.text = text.to_upper()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", FONT)
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_constant_override("line_spacing", 6)
	body.add_theme_color_override("font_color", GLOW.lightened(0.4))
	body.visible_ratio = 0.0
	box.add_child(body)
	var foot := Label.new()
	foot.text = "F / CLICK - CLOSE"
	foot.add_theme_font_override("font", FONT)
	foot.add_theme_font_size_override("font_size", 10)
	foot.add_theme_color_override("font_color", GLOW.darkened(0.35))
	box.add_child(foot)
	create_tween().tween_property(body, "visible_ratio", 1.0, text.length() / 40.0)
	key_was_down = true

func close() -> void:
	reading = false
	if layer: layer.queue_free()
	layer = null
	body = null
	if player: player.can_move = true
	key_was_down = true

func _draw() -> void:
	if texture == null: return
	var size := texture.get_size() * pixel_scale
	var origin := Vector2(-size.x / 2.0, -size.y)
	draw_texture_rect(texture, Rect2(origin, size), false)
	if screen.size == Vector2.ZERO: return
	# the screen: mostly dead, now and then it stutters back to life
	var on := 0.55 + 0.45 * sin(clock * 3.1) if fmod(clock, 1.7) > 0.12 else 0.1
	var s := Rect2(origin + screen.position * pixel_scale, screen.size * pixel_scale)
	draw_rect(s, Color(GLOW, 0.25 * on))
	for i in int(screen.size.y / 2.0):
		if (i + int(clock * 6.0)) % 3 == 0: continue
		var w := screen.size.x * (0.3 + 0.6 * fposmod(sin(i * 12.9 + floor(clock * 2.0)) * 43.7, 1.0))
		draw_rect(Rect2(s.position + Vector2(pixel_scale, (i * 2 + 1) * pixel_scale), Vector2(w * pixel_scale * 0.8, pixel_scale)), Color(GLOW, 0.8 * on))
	draw_circle(s.get_center(), s.size.x, Color(GLOW, 0.06 * on))
