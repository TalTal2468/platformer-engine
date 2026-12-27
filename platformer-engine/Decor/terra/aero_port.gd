class_name AeroPort extends Node2D
@warning_ignore_start("confusable_local_declaration")
## ARRO's port in Retrania, at the end of the street: the hangar and its pad, the control tower, the terminal. This node
## stands in the middle of the pad, on the ground. The cadet's ship is `docked` in the cradle here (the arrival cutscene
## flies it in and closes the cradle on it).

const SHIP := preload("res://Assets/Planet1/ship_tilt_0.png")
const DOCK := Vector2(0, -158)          # the ship's middle, docked
const PORT := preload("res://Assets/earth/city/aero.png")
const PORT_NEON := preload("res://Assets/earth/city/aero_neon.png")
const PORT_GLOW := preload("res://Assets/earth/city/aero_glow.png")
const PORT_AT := Vector2(-392, -660)
const GLOW := Color(0.35, 0.9, 1.0)
const AMBER := Color(1.0, 0.6, 0.27)

var docked := true
var grip := 1.0                         # the cradle's arms: 0 down .. 1 round the ship
var calling := 0.0                      # a ship is on its way down: rings in the air, the lights chasing
var hatch := 0.0                        # the docked ship's hatch
var clock := 0.0
var behind: Node2D
var lights: Node2D
var signals: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("aero_port")
	z_index = -7
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var neon := ShaderMaterial.new()
	neon.shader = preload("res://Decor/terra/neon.gdshader")
	for q: Array in [[PORT, null, 2.0], [PORT_GLOW, add, 8.0], [PORT_NEON, neon, 2.0]]:
		var s := Sprite2D.new()
		s.texture = q[0]
		s.material = q[1]
		s.scale = Vector2(q[2], q[2])
		s.centered = false
		s.position = PORT_AT
		if q[0] == PORT_GLOW: s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)
	behind = Node2D.new()
	behind.draw.connect(draw_behind)
	add_child(behind)
	lights = Node2D.new()
	lights.material = add
	lights.z_index = 9
	lights.draw.connect(draw_lights)
	add_child(lights)
	signals = Node2D.new()                                     # in front of the ship: the near arms
	signals.z_index = 12
	signals.draw.connect(draw_near)
	add_child(signals)
	var hum := AudioStreamPlayer.new()
	var s := (load("res://Assets/Sounds/city_hum.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	hum.stream = s
	hum.volume_db = -26.0
	hum.bus = Sfx.nature_bus()
	add_child(hum)
	hum.play()

func _process(delta: float) -> void:
	clock += delta
	for n: Node2D in [behind, lights, signals]: n.queue_redraw()

func arm(on: Node2D, x: float, side: float, front: bool) -> void:
	var up := lerpf(18.0, 112.0, grip)
	var dark := Color8(46, 52, 92) if front else Color8(34, 38, 72)
	var lit := Color8(104, 114, 164) if front else Color8(62, 70, 112)
	on.draw_rect(Rect2(x - 20, -16, 40, 16), dark)
	on.draw_rect(Rect2(x - 20, -16, 40, 4), lit)
	on.draw_rect(Rect2(x - 8, -up, 16, up - 12), dark)
	on.draw_rect(Rect2(x - 8, -up, 4, up - 12), lit)
	for k in 3: on.draw_rect(Rect2(x - 4, -up + 14 + k * 26, 8, 6), AMBER.darkened(0.25) if k % 2 == 0 else Color8(24, 26, 48))
	var reach := 34.0 * grip
	on.draw_rect(Rect2(x - 8 if side > 0.0 else x + 8 - reach - 16, -up - 8, reach + 16, 10), lit)
	on.draw_rect(Rect2(x - 8 + (reach + 8 if side > 0.0 else -reach), -up - 18, 8, 12), AMBER)

func draw_behind() -> void:
	# the pad: a plate let into the street, edged in warning stripes
	for i in 44: behind.draw_rect(Rect2(-352 + i * 16, -6, 16, 6), Color8(240, 180, 70) if i % 2 else Color8(28, 28, 46))
	behind.draw_rect(Rect2(-352, -10, 704, 4), Color8(110, 120, 168))
	for x: float in [-200.0, 150.0]: arm(behind, x, 1.0 if x < 0.0 else -1.0, false)
	# the dish on the tower, turning
	var c := cos(clock * 1.4)
	var at := PORT_AT + Vector2(478, 330 - 298) * 2.0
	behind.draw_rect(Rect2(at.x - absf(c) * 26.0, at.y - 6, absf(c) * 52.0 + 4.0, 8), Color8(170, 180, 214) if c > 0.0 else Color8(90, 98, 140))
	if docked:
		behind.draw_texture_rect(SHIP, Rect2(DOCK - SHIP.get_size() * 1.5, SHIP.get_size() * 3.0), false)
		if hatch > 0.0:
			var h := DOCK + (Vector2(14, 12) + Vector2(110, 46) - SHIP.get_size() / 2.0) * 3.0
			behind.draw_rect(Rect2(h.x - 30, h.y - 3, 60, 9), Color8(16, 18, 26))
			behind.draw_line(h + Vector2(-30, 3), h + Vector2(-30, 3) + Vector2(60, 0).rotated(hatch * 1.35), Color8(150, 64, 42), 6.0)
			behind.draw_colored_polygon(PackedVector2Array([h + Vector2(-24, 3), h + Vector2(24, 3), h + Vector2(46, 124), h + Vector2(-46, 124)]), Color(1.0, 0.86, 0.5, 0.16 * hatch))

func draw_near() -> void:
	for x: float in [-248.0, 214.0]: arm(signals, x, 1.0 if x < 0.0 else -1.0, true)

func draw_lights() -> void:
	for i in 23:                                              # along the pad, running in to the middle
		var x := -352.0 + i * 32.0
		var run := pow(fposmod(absf(i - 11) * 0.09 + clock * 0.8, 1.0), 4.0)
		var k := 0.4 + 0.6 * run * (0.4 + 0.6 * calling)
		lights.draw_rect(Rect2(x - 3, -12, 6, 4), Color(GLOW.lerp(AMBER, 1.0 - calling), k))
		lights.draw_circle(Vector2(x, -10), 12.0, Color(GLOW.lerp(AMBER, 1.0 - calling), 0.12 * k))
	if calling > 0.0:
		for i in 7:                                           # rings of light, the way down through the towers
			var y := -330.0 - i * 130.0
			var on := pow(fposmod(i * 0.14 + clock * 0.9, 1.0), 2.0)
			var w := 380.0 + i * 14.0
			for k in 48:
				if k % 6 == 5: continue
				var a := k * TAU / 48.0
				var at := (Vector2(cos(a) * w, y + sin(a) * w * 0.14) / 4.0).floor() * 4.0
				var c := Color(GLOW.lerp(Color.WHITE, 0.4 * on), (0.35 + 0.65 * on) * calling)
				lights.draw_rect(Rect2(at, Vector2(roundf(10.0 * absf(sin(a)) + 2.0) * 4.0, 8)), c)
				lights.draw_rect(Rect2(at - Vector2(8, 8), Vector2(56, 24)), Color(GLOW, 0.05 * calling))
		for side: float in [-1.0, 1.0]:                       # and a beam up either side of the pad
			for k in 3: lights.draw_colored_polygon(PackedVector2Array([Vector2(side * 372 - 6, -10), Vector2(side * 372 + 6, -10), Vector2(side * 470 + 20 + k * 16, -1500), Vector2(side * 470 - 20 - k * 16, -1500)]), Color(GLOW, 0.05 * calling))
