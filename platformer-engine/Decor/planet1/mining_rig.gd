class_name MiningRig extends Node2D
## Rig M-7, the Astra-4 expedition's mining vehicle, dead in front of the rare-earth seam. Bring it back to life:
## fill its three bays (energy crystals for power, copper for the conduits, iron for the drill head), then key in the
## override code the miners left scattered through the caves. It wakes, drives at the seam and drills it open.

signal mission_complete

@export var body_texture: Texture2D
@export var drill_frames: Array[Texture2D] = []
@export var code := "4391"
@export var needs := {"crystal": 3, "copper": 4, "iron": 2}
@export var prompt_layer: NodePath
## Where its lights are drawn (the caves' glow layer, so they shine in the dark).
@export var glow_layer: NodePath
## The rock it drills away, and where it stops to drill (world x).
@export var seam_wall: NodePath
@export var drive_to := 0.0
@export var lamp_texture: Texture2D
## The rare earth behind the seam (a sprite); collected at the end.
@export var prize: NodePath
@export var prize_glow: NodePath

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const SYSTEMS := [["crystal", "POWER BAY", "ENERGY CRYSTALS"], ["copper", "CONDUITS", "COPPER ORE"], ["iron", "DRILL HEAD", "IRON ORE"]]
const W := 130
const H := 80

var stored := {"crystal": 0, "copper": 0, "iron": 0}
var online := false
var drilling := false
var opened := false
var collected := false
var player: Player
var prompt: WallSign
var key_was_down := true
var body: Sprite2D
var drill: Sprite2D
var lights: Node2D
var beam: PointLight2D
var clock := 0.0
var quake := 0.0
var ui: CanvasLayer
var keypad := false
var typed := ""
var code_label: Label
var status_label: Label
var filming := false
var aim := Vector2.ZERO             # where the camera looks while filming (world)
var home_zoom := 1.0
var awake := 0                      # how many of its systems have come on, waking up
var halo: PointLight2D              # its own work lights, so it isn't lost in the dark
var hot: PointLight2D               # the glow where the bit bites
var gem_light: PointLight2D
var crack := 0.0                    # the seam splitting, 0..1
var strain := 0.0                   # the last push: the drill bogging down
var shine := 0.0                    # the rare earth lighting up the hole
var smoke_wait := 0.0
var cam_back := false
var cam_home := Vector2.ZERO
var gem_prompt: WallSign

func _ready() -> void:
	add_to_group("rig")
	player = get_tree().get_first_node_in_group("player") as Player
	body = Sprite2D.new()
	body.texture = body_texture
	body.centered = false
	body.scale = Vector2(2, 2)
	body.position = Vector2(-W, -H * 2 + 4)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)
	drill = Sprite2D.new()
	drill.texture = drill_frames[0] if not drill_frames.is_empty() else null
	drill.centered = false
	drill.scale = Vector2(2, 2)
	drill.position = body.position + Vector2(124, 31) * 2.0
	drill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(drill)
	lights = Node2D.new()
	lights.draw.connect(draw_lights)
	var holder := get_node_or_null(glow_layer)
	if holder: holder.add_child.call_deferred(lights)
	else: add_child(lights)
	beam = PointLight2D.new()
	beam.texture = lamp_texture
	beam.offset = Vector2(128, 0)
	beam.texture_scale = 2.4
	beam.energy = 0.0
	beam.color = Color(1.0, 0.92, 0.75)
	beam.position = body.position + Vector2(108, 32) * 2.0
	add_child(beam)
	halo = lamp(Color(1.0, 0.9, 0.74), 9.0, Vector2(20, -80))
	hot = lamp(Color(1.0, 0.55, 0.25), 6.0, drill.position + Vector2(70, 26))
	prompt = MiningState.prompt(self, "F - CHECK THE RIG", prompt_layer)

func lamp(color: Color, reach: float, at: Vector2) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = load("res://Assets/Planet1/cave_halo.png")
	l.texture_scale = reach
	l.color = color
	l.energy = 0.0
	l.position = at
	add_child(l)
	return l

func _exit_tree() -> void:
	if filming: Engine.time_scale = 1.0

func panel_point() -> Vector2:
	return global_position + Vector2(-50, -40)

func ready_systems() -> bool:
	for s in SYSTEMS:
		if stored[s[0]] < needs[s[0]]: return false
	return true

func _process(delta: float) -> void:
	clock += delta
	if player and player.camera:
		if filming:
			player.camera.position = player.camera.position.lerp(aim - player.global_position, minf(delta * 3.2, 1.0))
			player.resize_camera()               # (the player only does this itself while it can move)
		elif cam_back:
			player.camera.position = player.camera.position.lerp(cam_home, minf(delta * 3.0, 1.0))
			if player.camera.position.distance_to(cam_home) < 2.0:
				player.camera.position = cam_home
				cam_back = false
	quake = maxf(quake - delta * 2.5, 0.0)
	if player and player.camera and (drilling or quake > 0.0):
		player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * quake * 8.0
	lights.global_position = global_position
	lights.queue_redraw()
	if drilling:
		drill.texture = drill_frames[int(clock * lerpf(18.0, 5.0, strain)) % drill_frames.size()]
		smoke_wait -= delta
		if smoke_wait <= 0.0:                    # exhaust, thicker when it is working hard
			smoke_wait = lerpf(0.14, 0.05, strain)
			Puff.burst(self, body.global_position + Vector2(70, 6), Vector2(6, 2), 2, Color(0.55, 0.53, 0.58), 1.5, Vector2(40, 90), 16.0, -40.0, Vector2(5, 11), 0.4, Vector2(-0.3, -1), 5)
	if hot.energy > 0.0 or crack > 0.0: hot.energy = crack * randf_range(0.7, 1.5) if drilling else move_toward(hot.energy, 0.0, delta * 2.0)
	if player == null: return
	var down := Input.is_action_pressed("interact")
	var pressed := down and not key_was_down
	key_was_down = down
	var near := player.can_move and not online and not opened and player.global_position.distance_to(panel_point()) < 130.0
	if opened:
		if pressed and not keypad: close()
		return
	if near and pressed: open()
	if is_instance_valid(prompt):
		prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
		prompt.global_position = panel_point() + Vector2(-100, -150)
	# the rare earth, once the seam is open
	var gem := get_node_or_null(prize) as Node2D
	if online and not drilling and not collected and gem and player.can_move and player.global_position.distance_to(gem.global_position) < 80.0:
		if pressed: collect(gem)
	if gem_prompt: gem_prompt.modulate.a = move_toward(gem_prompt.modulate.a, 1.0 if online and not drilling and not collected and gem and player.global_position.distance_to(gem.global_position) < 80.0 else 0.0, delta * 6.0)
	if gem_prompt and gem: gem_prompt.global_position = gem.global_position + Vector2(-130, -140)

## Lamps over the three bays (red: empty, amber: part-filled, green: done), the keypad screen, a slow red beacon.
func draw_lights() -> void:
	var origin := body.position
	for i in 3:
		var kind: String = SYSTEMS[i][0]
		var c := Color(0.9, 0.2, 0.15) if stored[kind] == 0 else (Color(1.0, 0.7, 0.2) if stored[kind] < needs[kind] else Color(0.3, 1.0, 0.5))
		var at := origin + Vector2(63 + i * 14, 50) * 2.0
		Pix.disc(lights, at, 9.0, Color(c, 0.18))
		lights.draw_rect(Rect2(at - Vector2(3, 2), Vector2(6, 4)), c)
	var scr := Rect2(origin + Vector2(24, 40) * 2.0, Vector2(12, 5) * 2.0)
	if online: lights.draw_rect(scr, Color(0.4, 1.0, 0.7, 0.9))
	elif ready_systems(): lights.draw_rect(scr, Color(0.4, 1.0, 0.7, 0.5 + 0.4 * sin(clock * 5.0)))
	if not online and fmod(clock, 2.0) < 0.25: Pix.disc(lights, origin + Vector2(96, 24) * 2.0, 4.0, Color(1, 0.2, 0.1))
	if crack > 0.0: draw_cracks()
	if shine > 0.0: draw_shine()
	if online:
		for k in mini(awake, 3): Pix.disc(lights, origin + Vector2(56 + k * 6, 24) * 2.0, 2.0, Color(0.4, 1.0, 0.6))

## The seam splitting open round the bit: jagged lines of light, longer with every bite.
func draw_cracks() -> void:
	var tip := drill.position + Vector2(66, 26)
	for i in 9:
		var dir := Vector2.from_angle(lerpf(-1.35, 1.35, i / 8.0))
		var at := tip
		var reach := crack * (90.0 + 70.0 * fposmod(i * 0.618, 1.0))
		var n := int(reach / 6.0)
		for k in n:
			at += dir.rotated(sin(k * 1.7 + i * 2.3) * 0.7) * 6.0
			var f := float(k) / n
			lights.draw_rect(Rect2((at / 2.0).floor() * 2.0, Vector2(4, 4) if f < 0.4 else Vector2(2, 2)), Color(1.0, 0.85, 0.6).lerp(Color(1.0, 0.4, 0.75), f) * Color(1, 1, 1, 0.55 + 0.45 * sin(clock * 30.0 + i)))

## Light pouring out from the rare earth, in slow turning rays.
func draw_shine() -> void:
	var gem := get_node_or_null(prize) as Node2D
	if gem == null: return
	var at := lights.to_local(gem.global_position) + Vector2(0, -16)
	for i in 16:
		var a := TAU * i / 16.0 + clock * 0.1 + sin(i * 5.0) * 0.12
		var far := (130.0 + 60.0 * sin(clock * 1.3 + i * 2.0)) * shine
		var tint := Color(1.0, 0.65, 1.0, (0.1 + 0.12 * fposmod(i * 0.618, 1.0)) * shine)
		lights.draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.05) * far, at + Vector2.from_angle(a + 0.05) * far]), PackedColorArray([tint, Color(tint, 0.0), Color(tint, 0.0)]))
	for i in 14:
		var u := fposmod(clock * 0.25 + i * 0.37, 1.0)
		var q := at + Vector2(sin(i * 2.4) * (20.0 + 60.0 * u), 20.0 - 110.0 * u)
		lights.draw_rect(Rect2((q / 2.0).floor() * 2.0, Vector2(2, 2)), Color(1.0, 0.8, 1.0, shine * sin(u * PI)))

## Up close: hand over what ore is carried, then show the bays (or, once they're full, the keypad).
func open() -> void:
	var s := MiningState.state(self)
	Sfx.play_part(self, "activate", -8.0)
	var given := []
	if s:
		for sys in SYSTEMS:
			var kind: String = sys[0]
			var n := mini(s.carried[kind], needs[kind] - stored[kind])
			if n > 0:
				s.carried[kind] -= n
				stored[kind] += n
				if kind == "iron": Field.delivered(stored[kind])
				given.append("%d %s" % [n, sys[2]])
	opened = true
	keypad = ready_systems()
	player.can_move = false
	player.velocity = Vector2.ZERO
	build_ui(given)

func label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func build_ui(given: Array) -> void:
	ui = CanvasLayer.new()
	ui.layer = 15
	add_child(ui)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.07, 0.97)
	style.border_color = Color(0.95, 0.6, 0.2)
	style.set_border_width_all(3)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(620, 0)
	panel.position = Vector2(-310, -190)
	ui.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	label(box, "RIG M-7 // ASTRA-4 EXPEDITION // SYSTEM REBOOT", 18, Color(0.95, 0.65, 0.25))
	if not given.is_empty(): label(box, "LOADED: " + ", ".join(given), 12, Color(0.6, 1.0, 0.7))
	for sys in SYSTEMS:
		var kind: String = sys[0]
		var done: bool = stored[kind] >= needs[kind]
		var tint := Color(0.4, 1.0, 0.55) if done else Color(0.9, 0.85, 0.8)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		pips(row, stored[kind], needs[kind], tint)
		label(row, "%s  -  %s %d/%d  %s" % [sys[1], sys[2], stored[kind], needs[kind], "ONLINE" if done else "OFFLINE"], 14, tint)
	if not keypad:
		label(box, "OVERRIDE: LOCKED UNTIL ALL SYSTEMS ARE ONLINE", 12, Color(0.9, 0.35, 0.3))
		label(box, "F / CLICK - CLOSE", 10, Color(0.6, 0.55, 0.5))
		return
	label(box, "ALL SYSTEMS ONLINE. ENTER OVERRIDE CODE:", 14, Color(0.95, 0.65, 0.25))
	code_label = label(box, "", 30, Color(0.5, 1.0, 0.75))
	status_label = label(box, "", 12, Color(0.9, 0.35, 0.3))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for key in ["1", "2", "3", "4", "5", "DEL", "6", "7", "8", "9", "0", "ENTER"]:
		var b := Button.new()
		b.text = key
		b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(84 if key.length() > 1 else 56, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(press_key.bind(key))
		grid.add_child(b)
	label(box, "TYPE OR CLICK THE DIGITS  -  ESC - CLOSE", 10, Color(0.6, 0.55, 0.5))
	show_code()

## A little square for each ore a bay needs, lit once it is loaded (the pixel font has no block characters).
func pips(parent: Node, have: int, need: int, tint: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.custom_minimum_size.x = 60       # room for four, so the names line up
	parent.add_child(row)
	for i in need:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 12)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = tint if i < have else Color(0.27, 0.25, 0.29)
		row.add_child(pip)

func show_code() -> void:
	if code_label == null: return
	var s := ""
	for i in code.length(): s += (typed[i] if i < typed.length() else "-") + " "
	code_label.text = s

func press_key(key: String) -> void:
	if status_label == null: return
	if key == "DEL": typed = typed.left(maxi(typed.length() - 1, 0))
	elif key == "ENTER": check()
	elif typed.length() < code.length():
		typed += key
		status_label.text = ""
	show_code()
	if typed.length() == code.length() and key != "ENTER" and key != "DEL": check()

func check() -> void:
	if typed == code:
		status_label.text = "OVERRIDE ACCEPTED"
		status_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			close()
			reboot())
	else:
		status_label.text = "ACCESS DENIED"
		typed = ""
		show_code()
		var t := create_tween()
		t.tween_property(code_label, "modulate", Color(1, 0.3, 0.3), 0.05)
		t.tween_property(code_label, "modulate", Color.WHITE, 0.4)

func _unhandled_input(event: InputEvent) -> void:
	if not opened: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif not keypad and event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		close()
	elif keypad and event is InputEventKey and event.pressed and not event.echo:
		var k: InputEventKey = event
		if k.keycode >= KEY_0 and k.keycode <= KEY_9: press_key(str(k.keycode - KEY_0))
		elif k.keycode >= KEY_KP_0 and k.keycode <= KEY_KP_9: press_key(str(k.keycode - KEY_KP_0))
		elif k.keycode == KEY_BACKSPACE: press_key("DEL")
		elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER: press_key("ENTER")
		else: return
		get_viewport().set_input_as_handled()

func close() -> void:
	if ui: ui.queue_free()
	ui = null
	code_label = null
	opened = false
	typed = ""
	key_was_down = true
	if not online and player: player.can_move = true
	var s := MiningState.state(self)
	if s and not s.briefed and not online:
		s.briefed = true
		MiningState.say(self, "M-7's bays are empty. It needs 3 energy crystals, 4 copper and 2 iron.")
		MiningState.say(self, "There was ore in the tunnel back there. Time to dig.")

## The override takes. In close, its systems come on one by one and the headlight stutters into life; the camera rides
## along as it rolls to the seam; then right in on the bit as the rock splits, bogs down, and gives way.
func reboot() -> void:
	online = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	cam_home = player.camera.position if player.camera else Vector2.ZERO
	home_zoom = player.base_zoom
	filming = true
	aim = global_position + Vector2(-10, -80)
	prompt.queue_free()
	Letterbox.set_on(self, true)
	MiningState.say(self, "It's taking the code... M-7's waking up!", true)
	zoom_to(1.5, 1.2)
	var t := create_tween()
	t.tween_interval(0.5)
	for i in 3:
		t.tween_callback(func() -> void:
			awake += 1
			quake = 0.25
			Sfx.play(self, Sfx.knock(), -8.0))
		t.tween_interval(0.4)
	t.tween_callback(func() -> void: Sfx.play_part(self, "activate", -10.0))
	t.tween_property(halo, "energy", 0.75, 0.7)
	for e: float in [1.6, 0.2, 1.2, 0.3, 1.8]: t.tween_property(beam, "energy", e, 0.09)      # the headlight, stuttering on
	t.tween_interval(0.5)
	t.tween_callback(func() -> void:
		drilling = true
		quake = 0.7
		zoom_to(1.12, 1.6))
	t.tween_interval(0.5)
	var from := global_position.x
	t.tween_method(func(x: float) -> void:
		global_position.x = x
		aim = global_position + Vector2(90, -90)
		body.position.y = -H * 2 + 4 + (1.0 if int(clock * 14.0) % 2 == 0 else 0.0), from, drive_to, 2.8).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(drill_seam)

func zoom_to(share: float, seconds: float) -> void:
	create_tween().tween_property(player, "base_zoom", home_zoom * share, seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func drill_seam() -> void:
	var wall := get_node_or_null(seam_wall) as Node2D
	var gem := get_node_or_null(prize) as Node2D
	aim = global_position + drill.position + Vector2(50, 0)
	zoom_to(1.6, 1.4)
	var t := create_tween()
	for i in 6:
		t.tween_callback(func() -> void:
			quake = 0.5 + i * 0.12
			crack = (i + 1) / 7.0
			spray()
			sparks()
			if i % 2 == 1: rubble())
		t.tween_interval(0.42)
	# it bogs down, the whole rig straining...
	t.tween_property(self, "strain", 1.0, 0.35)
	t.parallel().tween_property(halo, "energy", 0.3, 0.3)
	t.tween_interval(0.45)
	# ...and one last push
	t.tween_callback(func() -> void:
		quake = 1.4
		sparks()
		sparks())
	t.tween_property(self, "strain", 0.0, 0.2)
	t.parallel().tween_property(self, "crack", 1.35, 0.35)
	t.parallel().tween_property(halo, "energy", 0.75, 0.3)
	if wall: t.parallel().tween_property(wall, "modulate:a", 0.0, 0.35)
	t.tween_callback(func() -> void:
		breakthrough()
		white_flash()
		Sfx.play(self, Sfx.boom(), -10.0)
		crack = 0.0
		if wall:
			for c in wall.get_children():
				if c is CollisionObject2D: c.queue_free()
		drilling = false
		quake = 0.9
		drill.texture = drill_frames[0]
		# a breath of slow motion while the rock hangs in the air
		Engine.time_scale = 0.35
		get_tree().create_timer(0.7, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
		if gem: aim = gem.global_position + Vector2(-60, -40)
		zoom_to(1.35, 1.6)
		create_tween().tween_property(self, "shine", 1.0, 1.8)
		if gem:
			gem_light = lamp(Color(1.0, 0.6, 1.0), 8.0, Vector2.ZERO)
			gem_light.top_level = true
			gem_light.global_position = gem.global_position + Vector2(0, -20)
			create_tween().tween_property(gem_light, "energy", 1.1, 1.6)
		gem_prompt = MiningState.prompt(self, "F - COLLECT THE RARE EARTH", prompt_layer, Color(1.0, 0.6, 1.0))
		var glow := get_node_or_null(prize_glow) as CanvasItem
		if glow:
			glow.visible = true
			glow.modulate.a = 0.0
			create_tween().tween_property(glow, "modulate:a", 1.0, 1.5)
		MiningState.say(self, "It's through! Rare earth - that's what we came for.", true))
	t.tween_property(self, "global_position:x", drive_to - 120.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_interval(2.6)
	t.tween_callback(func() -> void:
		Letterbox.set_on(self, false)
		filming = false
		cam_back = true
		zoom_to(1.0, 1.0)
		player.can_move = true)

func spray() -> void:
	var p := CPUParticles2D.new()
	p.position = drill.position + Vector2(64, 26)
	p.one_shot = true
	p.explosiveness = 0.7
	p.amount = 30
	p.lifetime = 0.9
	p.direction = Vector2(-1, -0.6)
	p.spread = 50.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 600)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 6.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.5))
	g.set_color(1, Color(0.5, 0.36, 0.36, 0.0))
	p.color_ramp = g
	p.z_index = 6
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)

func collect(gem: Node2D) -> void:
	collected = true
	MiningState.pop(self, prompt_layer, gem.global_position + Vector2(0, -70), "RARE EARTH MATERIALS", Color(1.0, 0.6, 1.0))
	var t := create_tween()
	t.tween_property(gem, "modulate:a", 0.0, 0.8)
	t.parallel().tween_property(self, "shine", 0.0, 0.8)
	if gem_light: t.parallel().tween_property(gem_light, "energy", 0.0, 0.8)
	MiningState.say(self, "Rare earth secured. Control will want to hear about this.", true)
	Field.discover(2)
	mission_complete.emit()

# ---------------------------------------------------------------- breakthrough effects
func fx(parent: Node, at: Vector2, amount: int, life: float, dir: Vector2, spread: float, speed: Vector2, grav: Vector2, size: Vector2, ramp: Array, tex: Texture2D = null, additive := false, spin := 0.0, explode := 0.9) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.top_level = true
	p.global_position = at
	p.one_shot = true
	p.explosiveness = explode
	p.amount = amount
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = grav
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	p.texture = tex
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(14, 60)
	var g := Gradient.new()
	g.set_color(0, ramp[0])
	g.set_color(1, ramp[1])
	p.color_ramp = g
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
	p.z_index = 7
	p.z_as_relative = false
	parent.add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free)
	return p

## Sparks off the bit while it bites (drawn over the dark).
func sparks() -> void:
	var tip := global_position + drill.position + Vector2(64, 26)
	var s := fx(lights.get_parent(), tip, 26, 0.5, Vector2(-1, -0.4), 70.0, Vector2(120, 380), Vector2(0, 700), Vector2(1.5, 3.0), [Color(1.0, 0.95, 0.6), Color(1.0, 0.45, 0.1, 0.0)], null, true, 0.0, 0.8)
	s.emission_rect_extents = Vector2(4, 10)

## The wall gives: chunks of rock tumbling, a rolling cloud of dust, a flash, and glitter from the rare earth behind.
func breakthrough() -> void:
	var wall_at := global_position + drill.position + Vector2(90, 20)
	var glow_parent := lights.get_parent()
	fx(self, wall_at, 60, 1.6, Vector2(-1, -0.7), 55.0, Vector2(140, 420), Vector2(0, 900), Vector2(1.5, 3.5), [Color(1, 1, 1), Color(0.8, 0.7, 0.7, 0.9)], load("res://Assets/Planet1/cave_chunk.png"), false, 540.0)
	fx(self, wall_at, 26, 3.2, Vector2(-1, -0.2), 70.0, Vector2(30, 120), Vector2(-6, -12), Vector2(4.0, 9.0), [Color(0.6, 0.48, 0.46, 0.55), Color(0.5, 0.42, 0.42, 0.0)], load("res://Assets/Planet1/cave_halo.png"), false, 30.0, 0.6)
	fx(glow_parent, wall_at, 70, 2.4, Vector2(-1, -0.5), 80.0, Vector2(40, 220), Vector2(0, 60), Vector2(1.0, 2.5), [Color(1.0, 0.6, 1.0), Color(0.5, 0.9, 1.0, 0.0)], null, true, 0.0, 0.7)
	var flash := PointLight2D.new()
	flash.texture = load("res://Assets/Planet1/cave_halo.png")
	flash.texture_scale = 14.0
	flash.color = Color(1.0, 0.85, 1.0)
	flash.energy = 3.0
	flash.position = wall_at - global_position
	add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "energy", 0.0, 1.2).set_ease(Tween.EASE_OUT)
	t.tween_callback(flash.queue_free)
	quake = 2.6

## Grit and stones shaken loose from the roof over the seam while the drill bites.
func rubble() -> void:
	Sfx.play_part(self, "stones_falling", -8.0, 0.0, 0.0, randf_range(0.85, 1.1))
	var over := global_position + drill.position + Vector2(40, -260)
	var r := fx(self, over, 14, 1.4, Vector2(0, 1), 20.0, Vector2(20, 90), Vector2(0, 900), Vector2(1.0, 2.5), [Color(0.9, 0.85, 0.85), Color(0.7, 0.6, 0.6, 0.9)], load("res://Assets/Planet1/cave_chunk.png"), false, 360.0, 0.5)
	r.emission_rect_extents = Vector2(160, 10)
	var d := fx(self, over, 30, 1.6, Vector2(0, 1), 30.0, Vector2(30, 120), Vector2(0, 300), Vector2(1.0, 2.0), [Color(0.6, 0.5, 0.5, 0.8), Color(0.5, 0.42, 0.42, 0.0)], null, false, 0.0, 0.3)
	d.emission_rect_extents = Vector2(200, 10)

## The moment it breaks through: the screen goes white and fades back.
func white_flash() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	var w := ColorRect.new()
	w.color = Color(1.0, 0.92, 1.0, 0.85)
	w.set_anchors_preset(Control.PRESET_FULL_RECT)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(w)
	add_child(layer)
	var t := create_tween()
	t.tween_property(w, "color:a", 0.0, 0.7).set_ease(Tween.EASE_OUT)
	t.tween_callback(layer.queue_free)
