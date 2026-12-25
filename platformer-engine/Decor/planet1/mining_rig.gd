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
	prompt = MiningState.prompt(self, "F - CHECK THE RIG", prompt_layer)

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
			var focus := global_position + Vector2(60, -110) - player.global_position
			player.camera.position = player.camera.position.lerp(focus, minf(delta * 2.2, 1.0))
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
	if drilling: drill.texture = drill_frames[int(clock * 18.0) % drill_frames.size()]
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
	if online:
		for k in 3: Pix.disc(lights, origin + Vector2(56 + k * 6, 24) * 2.0, 2.0, Color(0.4, 1.0, 0.6))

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
		var bar := ""
		for i in needs[kind]: bar += "#" if i < stored[kind] else "-"
		var done: bool = stored[kind] >= needs[kind]
		label(box, "[%s]  %s  -  %s %d/%d  %s" % [bar, sys[1], sys[2], stored[kind], needs[kind], "ONLINE" if done else "OFFLINE"], 14, Color(0.4, 1.0, 0.55) if done else Color(0.9, 0.85, 0.8))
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

func show_code() -> void:
	if code_label == null: return
	var s := ""
	for i in code.length(): s += (typed[i] if i < typed.length() else "_") + " "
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

## The override takes: lights up, engine shudders, the rig rolls to the seam and drills it open.
func reboot() -> void:
	online = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	cam_home = player.camera.position if player.camera else Vector2.ZERO
	filming = true
	prompt.queue_free()
	Letterbox.set_on(self, true)
	MiningState.say(self, "It's taking the code... M-7's waking up!", true)
	var t := create_tween()
	t.tween_callback(func() -> void: quake = 0.6)
	t.tween_property(beam, "energy", 1.6, 1.2)
	t.tween_interval(0.6)
	t.tween_callback(func() -> void:
		drilling = true
		quake = 0.5)
	var from := global_position.x
	t.tween_method(func(x: float) -> void:
		global_position.x = x
		body.position.y = -H * 2 + 4 + (1.0 if int(clock * 14.0) % 2 == 0 else 0.0), from, drive_to, 3.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(drill_seam)

func drill_seam() -> void:
	var wall := get_node_or_null(seam_wall) as Node2D
	var t := create_tween()
	for i in 6:
		t.tween_callback(func() -> void:
			quake = 1.0 + i * 0.18
			spray()
			sparks()
			if i % 2 == 1: rubble())
		t.tween_interval(0.45)
	if wall:
		t.parallel().tween_property(wall, "modulate:a", 0.0, 2.4).set_delay(0.3)
	t.tween_callback(func() -> void:
		breakthrough()
		white_flash()
		if wall:
			for c in wall.get_children():
				if c is CollisionObject2D: c.queue_free()
		drilling = false
		quake = 0.8
		drill.texture = drill_frames[0]
		gem_prompt = MiningState.prompt(self, "F - COLLECT THE RARE EARTH", prompt_layer, Color(1.0, 0.6, 1.0))
		var glow := get_node_or_null(prize_glow) as CanvasItem
		if glow:
			glow.visible = true
			glow.modulate.a = 0.0
			create_tween().tween_property(glow, "modulate:a", 1.0, 1.5)
		MiningState.say(self, "It's through! Rare earth - that's what we came for.", true))
	t.tween_property(self, "global_position:x", drive_to - 120.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_interval(2.2)
	t.tween_callback(func() -> void:
		Letterbox.set_on(self, false)
		filming = false
		cam_back = true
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
	MiningState.say(self, "Rare earth secured. Control will want to hear about this.", true)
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
