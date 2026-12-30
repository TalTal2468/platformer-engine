class_name TraderStop extends Node2D
@warning_ignore_start("integer_division")
## Where the merchant comes down in a city; this node: on the ground, in the middle of his ship. When he is here and the cadet
## gets off the train, he lands, comes out and sets up shop, once per visit (ESC skips it). F at the counter: his shop.

@export var city := "cape"
const HIGH := 940.0
const HALF := 210.0                  # as far as he hears you
const COUNTER := Vector2(26, 0)      # the middle of the counter
const HIS := 62.0                    # where he stands, left of it
static var at_counter := false        # the cadet stands at it: F is his, not that of what is next to him
var player: Player
var prompt: WallSign
var sign_up: WallSign
var shop: CanvasLayer
var up := 1.0                        # the ship: 1 in the sky, 0 on the ground
var door := 0.0
var walk := 0.0                      # he: 0 inside, 1 at his place
var stall := 0.0                     # the counter and the awning
var thrust := 0.0
var squash := 0.0
var wave := false
var here := false
var filming := false
var busy := false
var free_for := 0.0
var play: Tween
var clock := 0.0
var cam_at := Vector2.ZERO
var cam_zoom := 1.0
var smoothing := true
var key_down := true
var hum: AudioStreamPlayer
var front := Node2D.new()

func _ready() -> void:
	add_to_group("trader_stop")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -2
	player = get_tree().get_first_node_in_group("player") as Player
	sign_up = put("MERCHANT", 20, Vector2(0, -190), Color(1.0, 0.8, 0.36))
	prompt = put("F - SEE WHAT HE HAS", 10, COUNTER + Vector2(0, -110), PixelUI.BORDER)
	Trader.changed.connect(check)
	settle(Trader.city == city and Trader.landed)

func put(words: String, fs: int, at: Vector2, accent: Color) -> WallSign:
	var s := WallSign.new()
	s.text = words
	s.font_size = fs
	s.accent = accent
	s.position = (at - Vector2(PixelUI.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0 + 10.0, 0)).round()
	s.z_as_relative = false
	s.z_index = 4
	add_child(s)
	s.hide()
	return s

## Everything as it is while he is here, or isn't.
func settle(yes: bool) -> void:
	here = yes
	up = 0.0 if yes else 1.0
	door = float(yes)
	walk = float(yes)
	stall = float(yes)
	thrust = 0.0
	squash = 0.0
	wave = false
	sign_up.visible = yes
	visible = yes
	queue_redraw()

func check() -> void:
	if busy: return
	if here and (Trader.city != city or not Trader.landed): leave()

func _process(delta: float) -> void:
	clock += delta
	if player == null: return
	var free := player.can_move and not player.is_dead and not Letterbox.busy(self)
	free_for = free_for + delta if free else 0.0
	var gap := player.global_position - global_position
	if not here and not busy and Trader.city == city and not Trader.landed and free_for > 0.5 and player.is_on_floor() and absf(gap.x) < 1900.0: land()
	var near := here and not busy and free and (gap - COUNTER).length() < 64.0
	prompt.visible = near
	at_counter = near
	var down := Input.is_action_pressed("interact")
	if near and down and not key_down: open_shop()
	key_down = down
	if filming: film()
	if hum: Sfx.engine_to(hum, thrust, delta, -20.0)
	if visible and (busy or absf(gap.x) < 1300.0): queue_redraw()

func open_shop() -> void:
	if shop == null:
		shop = preload("res://Trader/trader_shop.gd").new()
		add_child(shop)
	shop.open()

# ---------------------------------------------------------------- coming and going
func land() -> void:
	busy = true
	visible = true
	settle(false)
	visible = true
	player.freeze_player()
	player.anim.play("idle")
	Letterbox.set_on(self, true)
	take_camera(true)
	cam_at = player.camera.get_screen_center_position()
	cam_zoom = player.camera.zoom.x
	hum = Sfx.engine(self)
	var far := clampf(cam_at.distance_to(global_position) / 1100.0, 0.7, 1.5)
	if play: play.kill()
	play = create_tween()
	play.tween_property(self, "cam_at", global_position + Vector2(0, -330), far).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	play.parallel().tween_property(self, "cam_zoom", 0.95, far).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	play.parallel().tween_property(self, "thrust", 0.7, far)
	play.tween_property(self, "up", 0.0, 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	play.parallel().tween_property(self, "thrust", 1.0, 1.6)
	play.parallel().tween_property(self, "cam_at", global_position + Vector2(0, -130), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
	play.parallel().tween_property(self, "cam_zoom", 1.35, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
	play.tween_callback(touch_down)
	play.tween_property(self, "squash", 1.0, 0.12)
	play.tween_property(self, "squash", 0.0, 0.3)
	play.parallel().tween_property(self, "thrust", 0.0, 0.5)
	play.tween_callback(func() -> void: Sfx.play(self, preload("res://Assets/Sounds/drone_low.wav"), -18.0))
	play.tween_property(self, "door", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	play.tween_interval(0.25)
	play.tween_property(self, "walk", 1.0, 1.3)
	play.tween_interval(0.2)
	play.tween_callback(func() -> void: Sfx.play(self, preload("res://Assets/Sounds/drone_build.wav"), -18.0))
	play.tween_property(self, "stall", 1.0, 1.0)
	play.tween_callback(func() -> void:
		sign_up.show()
		wave = true
		Sfx.play(self, ShipSfx.blip(880.0), -18.0))
	play.tween_interval(1.3)
	play.tween_callback(done)

func touch_down() -> void:
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -14.0)
	for s: float in [-1.0, 1.0]: Puff.burst(self, Vector2(s * 70.0, -4), Vector2(26, 3), 16, Color(0.85, 0.8, 0.9), 0.7, Vector2(50, 170), 60.0, 40.0, Vector2(3, 7), 0.7)

## He is here now, whether it was watched to the end or not.
func done() -> void:
	if play: play.kill()
	settle(true)
	quiet()
	busy = false
	Trader.landed = true
	Trader.told = true
	take_camera(false)
	Letterbox.set_on(self, false)
	player.velocity = Vector2.ZERO
	player.can_move = true
	key_down = true
	Trader.changed.emit()

## Packs up and flies off (only seen when he is sent on from the dev panel: by himself he waits until the cadet has left).
func leave() -> void:
	busy = true
	here = false
	sign_up.hide()
	prompt.hide()
	hum = Sfx.engine(self)
	if play: play.kill()
	play = create_tween()
	play.tween_property(self, "stall", 0.0, 0.5)
	play.tween_property(self, "walk", 0.0, 0.6)
	play.tween_property(self, "door", 0.0, 0.4)
	play.tween_property(self, "thrust", 1.0, 0.3)
	play.tween_property(self, "up", 1.0, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	play.tween_callback(func() -> void:
		quiet()
		settle(false)
		busy = false)

## Off the ground at once, to come down once more (the dev panel).
func again() -> void:
	if play: play.kill()
	quiet()
	busy = false
	settle(false)

func quiet() -> void:
	if hum: hum.queue_free()
	hum = null

func _unhandled_input(event: InputEvent) -> void:
	if filming and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		done()

func film() -> void:
	var cam := player.camera
	if cam == null: return
	var shake := Vector2.ZERO
	if thrust > 0.4 and up < 0.12: shake = Vector2(sin(clock * 71.0), cos(clock * 59.0)) * 1.6
	cam.zoom = Vector2(cam_zoom, cam_zoom)
	cam.offset = (cam_at + shake - cam.global_position).round()

func take_camera(on: bool) -> void:
	filming = on
	var cam := player.camera
	if cam == null: return
	if on:
		smoothing = cam.position_smoothing_enabled
		cam.position_smoothing_enabled = false
	else:
		cam.create_tween().tween_property(cam, "offset", Vector2.ZERO, 0.9).set_trans(Tween.TRANS_SINE)
		cam.position_smoothing_enabled = smoothing

func _exit_tree() -> void:
	at_counter = false
	if filming and is_instance_valid(player): Letterbox.set_on(self, false)

# ---------------------------------------------------------------- what it looks like (2 units to an art pixel)
func box(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(roundf(x / 2.0) * 2.0, roundf(y / 2.0) * 2.0, roundf(w / 2.0) * 2.0, roundf(h / 2.0) * 2.0), c)

func _draw() -> void:
	var y := roundf((-up * HIGH + squash * 4.0 + (sin(clock * 3.0) * 4.0 if up > 0.02 else 0.0)) / 2.0) * 2.0
	if up < 0.6:                                                               # its shadow
		var w := 200.0 * (1.0 - up)
		box(-w / 2.0, -2, w, 4, Color(0.03, 0.02, 0.08, 0.5 * (1.0 - up)))
	var t := TraderArt.ship()
	if thrust > 0.02:                                                          # fire under the engines
		for s: float in [-1.0, 1.0]:
			var long := (34.0 + 10.0 * sin(clock * 47.0 + s)) * thrust
			for q: Array in [[11, 1.0, Color("2a9ab8")], [8, 0.8, Color("46e0e8")], [4, 0.55, Color("e8ffff")]]: box(s * 96.0 - q[0], y - 44, q[0] * 2.0, long * q[1], q[2])
			if up < 0.13: for i in 6:                                          # and what it blows about
				var u := fposmod(clock * 2.2 + i * 0.17, 1.0)
				box(s * (96.0 + u * 90.0), -4.0 - u * 16.0 * (i % 3), 8.0 - u * 5.0, 8.0 - u * 5.0, Color(0.86, 0.82, 0.92, 0.5 * (1.0 - u)))
	draw_texture_rect(t, Rect2(-TraderArt.FOOT.x * 2.0, y - TraderArt.FOOT.y * 2.0, t.get_width() * 2.0, t.get_height() * 2.0), false)
	lights(y)
	bay(y)
	if walk < 1.0 and walk > 0.0 or (door > 0.5 and walk == 0.0 and busy):
		var u := clampf(walk * 1.0, 0.0, 1.0)                                  # out of the dark, down the step, to his place
		var at := Vector2(lerpf(8.0, -HIS, smoothstep(0.25, 1.0, u)), lerpf(y - 24.0, 0.0, smoothstep(0.1, 0.4, u)))
		TraderArt.merchant(self, at, clock, 1.5, u > 0.25, u > 0.0, false, false, 0, Color(0.4, 0.36, 0.5).lerp(Color.WHITE, minf(u * 4.0, 1.0)))
	if stall > 0.0: shop_front()
	if walk >= 1.0:
		var side := player.global_position.x - global_position.x + HIS if player else 1.0
		var by := absf(side) < 170.0
		TraderArt.merchant(self, Vector2(-HIS, 0), clock, 1.5, side < 0.0 and by, false, wave and (busy or fmod(clock, 7.0) < 1.2), by, 0 if by else [0, 1, 0, -1][int(clock * 0.8) % 4])

func lights(y: float) -> void:
	for i in 9:                                                                # a string of them, from the roof out to the engines
		var u := absf(i - 4.0) / 4.0
		var x := (i - 4.0) * 23.0
		var on := (int(clock * 2.0) + i) % 5 != 0
		var col: Color = [Color("ffcb5c"), Color("ff7a8a"), Color("63f2df")][i % 3]
		var h := y - 146.0 + 56.0 * u * u + (4.0 if i % 2 else 0.0)
		if on: box(x - 5, h - 3, 10, 12, Color(col, 0.22))
		box(x - 2, h, 4, 6, col if on else col.darkened(0.55))
	box(-2, y - 170, 4, 4, Color("ff5a50") if fmod(clock, 1.2) < 0.5 else Color("6a2a30"))
	box(58, y - 100, 14, 14, Color("ffd88a") if fmod(clock, 9.0) > 0.4 else Color("a8743e"))
	box(60, y - 98, 4, 4, Color("fff6d8"))

## The bay: warm light and shelves behind a door that rolls up.
func bay(y: float) -> void:
	if door > 0.0:
		box(-40, y - 90, 80, 64, Color("3c2440"))
		for i in 4: box(-36 + i * 4, y - 88 + i * 14, 72 - i * 8, 16, Color(1.0, 0.75, 0.4, 0.12))
		for j in 2:
			box(-38, y - 66 + j * 20, 76, 3, Color("8a5c40"))
			for i in 7:
				var tall := 6.0 + (i * 7 + j * 5) % 4 * 2.0
				box(-35 + i * 10.5, y - 66 + j * 20 - tall, 6, tall, [Color("d8485a"), Color("38c8b8"), Color("ffcb5c"), Color("9a62f0"), Color("4aa8ff")][(i * 3 + j) % 5])
		box(-3, y - 90, 6, 8, Color("fff0b8"))
	var shut := roundf(64.0 * (1.0 - door) / 2.0) * 2.0
	if shut > 0.0:
		box(-40, y - 90, 80, shut, Color("5c5680"))
		for i in int(shut / 8.0): box(-40, y - 90 + i * 8.0, 80, 2, Color("8a84b0"))
	if door > 0.4: box(-34, y - 26, 68, 26.0 - y * 0.0 if up <= 0.0 else 4.0, Color("463a64"))               # the step
	if door > 0.4 and up <= 0.0: for i in 3: box(-34 - i * 4, -24 + i * 8, 68 + i * 8, 4, Color("8a84b0"))

## The counter folds out, the awning rolls down, and what he has is set out on it.
func shop_front() -> void:
	var a := smoothstep(0.0, 0.45, stall)
	var b := smoothstep(0.35, 0.8, stall)
	var w := 124.0 * a
	var x := COUNTER.x - w / 2.0
	box(x, -34, w, 34, Color("5e3c2e"))
	for i in int(w / 16.0): box(x + 3 + i * 16.0, -26, 10, 22, Color("8a5c40"))
	box(x - 4, -38, w + 8, 6, Color("b88052"))
	box(x - 4, -38, w + 8, 2, Color("e0ac74"))
	if a >= 1.0:
		for i in 6: box(x + 4 + i * 20.0, -8, 14, 4, [Color("38c8b8"), Color("d8485a")][i % 2])
	for s: float in [-1.0, 1.0]: box(COUNTER.x + s * 62.0 - 2, -36 - 62 * a, 4, 62 * a, Color("5e3c2e"))
	var drop := 26.0 * b                                                      # the awning, in stripes, its edge in the wind
	for i in 9:
		var ax := COUNTER.x - 72.0 + i * 16.0
		var col: Color = [Color("d8485a"), Color("fff0dc")][i % 2]
		box(ax, -102, 16, drop, col)
		box(ax, -102, 16, 4 * b, col.lightened(0.25))
		if b > 0.9: box(ax + 2, -102 + drop, 12, 4.0 + 2.0 * roundf(sin(clock * 2.6 + i * 0.8)), col.darkened(0.15))
	for i in Trader.stock.size():
		if stall < 0.7 + i * 0.07 or Trader.sold(i): continue
		var k: PackedStringArray = Trader.stock[i].split(":")
		var at := Vector2(COUNTER.x - 44.0 + i * 30.0, -52.0)
		var tint: Color = Goods.shine(Goods.tier(k[0], k[1]), clock)
		for g in 3: box(at.x - 13 + g * 3, at.y + 10 - g * 10, 26 - g * 6, 10, Color(tint, 0.2 - g * 0.05))
		box(at.x - 12, at.y + 10, 24, 4, tint)
		Goods.paint(self, k[0], k[1], at + Vector2(0, -2.0 + roundf(sin(clock * 2.0 + i)) if k[0] != "skin" else 0.0), 0.5 if k[0] != "skin" else 0.6, clock)
		if i == Trader.deal: box(at.x + 6, at.y - 20, 8, 8, Color("ffcb5c") if fmod(clock, 0.8) < 0.5 else Color("d8485a"))
