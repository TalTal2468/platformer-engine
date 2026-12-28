class_name TrainStation extends Node2D
## A stop on Terra's bullet line. This node: on the ground, where the cadet boards. F opens the line map.
## At Cape Meridian the train stands at the platform behind it; in Retrania the line runs overhead, and a glass lift
## goes up to it (`lift`).

signal arrived

@export var city := "cape"
@export var lift := false
@export var reach := 120.0

const LIFT_TOP := -190.0
const TRAIN_FROM := -3000.0
var prompt: WallSign
var player: Player
var train: BeachTrain
var front: Node2D                        # the lift's cabin, in front of the cadet
var key_down := true
var busy := false
var cabin := 0.0                         # 0 down .. 1 up at the line
var doors := 0.0
var clock := 0.0
var cam_zoom := 0.85
var cam_at := Vector2.ZERO
var filming := false
var smoothing := true
var ride: Tween                          # what is playing now: whoever skips it stops it
var cover_color := Color.BLACK           # what an arrival fades in from (see-through: nothing)

func _ready() -> void:
	add_to_group("train_station")
	z_index = -6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	prompt = WallSign.new()
	prompt.text = "F - BULLET LINE"
	prompt.accent = Color(1.0, 0.62, 0.35)
	prompt.position = Vector2(-88, -104)
	prompt.z_as_relative = false
	prompt.z_index = 5
	prompt.modulate.a = 0.0
	add_child(prompt)
	if lift:
		front = Node2D.new()
		front.z_as_relative = false
		front.z_index = 4
		front.draw.connect(draw_cabin)
		add_child(front)
		return
	train = BeachTrain.new()
	train.scale = Vector2(2, 2)
	train.position = Vector2(stop_x(), 0)
	add_child(train)

func stop_x() -> float: return -BeachTrain.door_x() * 2.0 - 6.0        # its nose, when the door is where the cadet stands

func _process(delta: float) -> void:
	clock += delta
	if front:
		queue_redraw()
		front.queue_redraw()
	if player == null: return
	var near := not busy and player.can_move and not player.is_dead and player.global_position.distance_to(global_position) < reach
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if near and down and not key_down: LineMap.open(self, city).picked.connect(depart)
	key_down = down
	if filming: film()

func film() -> void:
	var cam := player.camera
	if cam == null: return
	cam.zoom = Vector2(cam_zoom, cam_zoom)
	cam.offset = (cam_at - cam.global_position).round()

func take_camera(on: bool) -> void:
	var had := filming
	filming = on
	var cam := player.camera
	if cam == null: return
	if on:
		if not had: smoothing = cam.position_smoothing_enabled
		cam.position_smoothing_enabled = false
	else:
		cam.create_tween().tween_property(cam, "offset", Vector2.ZERO, 0.9).set_trans(Tween.TRANS_SINE)
		cam.position_smoothing_enabled = smoothing

## On board, and off.
func depart(id: String) -> void:
	if busy or player == null: return
	busy = true
	player.freeze_player()
	player.anim.play("idle")
	Letterbox.set_on(self, true)
	var cover := make_cover(0.0)
	var t := create_tween()
	ride = t
	t.tween_property(player, "global_position:x", global_position.x, clampf(absf(player.global_position.x - global_position.x) / 240.0, 0.05, 0.6))
	if lift:
		t.tween_property(self, "doors", 1.0, 0.3)
		t.tween_interval(0.25)
		t.tween_property(self, "doors", 0.0, 0.3)
		t.tween_property(self, "cabin", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(player, "global_position:y", global_position.y + LIFT_TOP, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -22.0)
		t.tween_property(train, "door", 1.0, 0.4)
		t.tween_property(player.player_visuals, "modulate:a", 0.0, 0.35)
		t.tween_callback(func() -> void: train.cadet = face())
		t.tween_property(train, "door", 0.0, 0.4)
		t.tween_callback(func() -> void: Sfx.play_part(self, "diesel_horn", -19.0, 0.0, 0.0, 1.25))      # the horn first; then it leaves
		t.tween_interval(1.1)
		t.tween_property(train, "position:x", stop_x() - 1900.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(cover, "color:a", 1.0, 0.7).set_delay(1.2)
	t.tween_callback(func() -> void:
		TerraLine.arriving = id
		get_tree().change_scene_to_file.call_deferred(TerraLine.find(id).scene))

## The cadet gets off here. `quick`: control straight after; else the caller goes on with the camera.
func arrive(quick := true) -> void:
	if player == null: return
	busy = true
	player.freeze_player()
	player.global_position = global_position + Vector2(0, -2)
	player.anim.play("idle")
	Letterbox.set_on(self, true)
	take_camera(true)
	var cover := make_cover(0.0 if cover_color.a <= 0.0 else 1.0)
	var t := create_tween()
	ride = t
	t.tween_property(cover, "color:a", 0.0, 0.6)
	if lift:
		cabin = 1.0
		player.player_visuals.visible = true
		player.global_position.y = global_position.y + LIFT_TOP
		cam_at = global_position + Vector2(0, -300)
		cam_zoom = 0.8
		Sfx.play(self, preload("res://Assets/Sounds/train_pass.wav"), -20.0)
		t.parallel().tween_property(self, "cabin", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
		t.parallel().tween_property(player, "global_position:y", global_position.y - 2.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
		t.parallel().tween_property(self, "cam_at", global_position + Vector2(0, -240), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
		t.tween_property(self, "doors", 1.0, 0.35)
	else:
		player.player_visuals.visible = false
		player.player_visuals.modulate.a = 0.0
		train.cadet = face()
		train.position.x = stop_x() + TRAIN_FROM
		cam_at = global_position + Vector2(-160, -190)
		cam_zoom = 0.95
		Sfx.play_part(self, "train_passing", -22.0, 10.6, 3.4)
		Sfx.play_part(self, "train_screech", -27.0, 0.4, 3.2, 1.1)
		t.parallel().tween_property(train, "position:x", stop_x(), 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(self, "cam_at", global_position + Vector2(0, -130), 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(self, "cam_zoom", 1.3, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_callback(func() -> void: Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -22.0))
		t.tween_property(train, "door", 1.0, 0.4)
		t.tween_callback(func() -> void:
			train.cadet = null
			player.player_visuals.visible = true)
		t.tween_property(player.player_visuals, "modulate:a", 1.0, 0.35)
		t.tween_property(train, "door", 0.0, 0.4)
	t.tween_callback(func() -> void:
		cover.get_parent().queue_free()
		if quick: hand_over()
		arrived.emit())

func hand_over() -> void:
	player.player_visuals.visible = true
	player.player_visuals.modulate.a = 1.0
	take_camera(false)
	Letterbox.set_on(self, false)
	player.velocity = Vector2.ZERO
	player.can_move = true
	busy = false
	create_tween().tween_property(self, "doors", 0.0, 0.5).set_delay(0.6)

## Everything as it is once the train is in: for whoever skips.
func settle() -> void:
	if ride: ride.kill()
	for c in get_children(): if c is CanvasLayer: c.queue_free()
	if train:
		train.position.x = stop_x()
		train.door = 0.0
		train.cadet = null
	cabin = 0.0
	player.global_position = global_position + Vector2(0, -2)

func face() -> Texture2D: return player.anim.sprite_frames.get_frame_texture("idle", 0)

func make_cover(a: float) -> ColorRect:
	var l := CanvasLayer.new()
	l.layer = 8
	add_child(l)
	var c := ColorRect.new()
	c.color = Color(cover_color, a)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

# ---------------------------------------------------------------- Retrania's lift
const DARK := Color8(24, 24, 48)
const STEEL := Color8(74, 80, 124)
const LIT := Color8(140, 152, 204)
const GLOW := Color(0.45, 0.95, 1.0)

func _draw() -> void:
	if not lift: return
	draw_rect(Rect2(-62, -236, 124, 236), Color(0.1, 0.16, 0.3, 0.8))                      # the shaft
	for i in 8: draw_rect(Rect2(-56, -28 - i * 28, 112, 2), Color(0.45, 0.9, 1.0, 0.16))
	draw_rect(Rect2(-52, -230, 8, 230), Color(0.6, 0.9, 1.0, 0.12))
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(s * 62 - 6, -240, 12, 240), STEEL)
		draw_rect(Rect2(s * 62 - 6, -240, 4, 240), LIT)
	for i in 6: draw_rect(Rect2(-64, -36 - i * 36, 4, 12), Color(1.0, 0.62, 0.35, 0.4 + 0.6 * pow(fposmod(clock * 0.8 - i * 0.16, 1.0), 3.0)))
	draw_rect(Rect2(-84, -252, 168, 18), DARK)
	draw_rect(Rect2(-80, -248, 160, 6), LIT)
	draw_rect(Rect2(-74, -238, 148, 3), GLOW)
	var y := roundf(LIFT_TOP * cabin)
	draw_rect(Rect2(-48, y - 92, 96, 92), Color8(255, 226, 170) * Color(1, 1, 1, 0.9))
	draw_rect(Rect2(-48, y - 92, 96, 6), Color8(255, 250, 230))
	draw_rect(Rect2(-48, y - 6, 96, 6), STEEL)

func draw_cabin() -> void:
	var y := roundf(LIFT_TOP * cabin)
	var open := roundf(42.0 * doors)
	for s: float in [-1.0, 1.0]:
		var x := s * open + (0.0 if s > 0.0 else -46.0)
		var w := 46.0 - maxf(open - 2.0, 0.0)
		if s < 0.0: x = -48.0
		else: x = 48.0 - w
		front.draw_rect(Rect2(x, y - 88, w, 84), Color(0.5, 0.86, 1.0, 0.24))
		front.draw_rect(Rect2(x + (w - 3 if s < 0.0 else 0.0), y - 88, 3, 84), LIT)
	front.draw_rect(Rect2(-52, y - 96, 104, 8), DARK)
	front.draw_rect(Rect2(-52, y - 96, 104, 2), LIT)
	front.draw_rect(Rect2(-52, y - 4, 104, 4), DARK)
