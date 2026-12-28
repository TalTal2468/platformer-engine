class_name OldFilm extends QuestThing
## NOOR'S SHADOW: a tripod somebody left. On it is a film: the outline of the hills as they looked from the spot where it was
## shot. The cadet holds it up and walks until the hills lie on their own lines (the far ones hardly move, the near ones do:
## parallax). Then a falcon's shadow runs over the ground and circles over a buried tin with the next bit of film in it.

const ART2 := preload("res://Quests/quest_art2.png")
## Where it was shot, and where the tin is buried (in the level).
@export var shot_at := Vector2.ZERO
@export var tin := Vector2.ZERO
## In the camera the wrong way round: left is right until it is turned over.
@export var wrong_way := false
## Burnt: only this much of its width is left (from, to).
@export var left_over := Vector2(0, 1)
@export_range(0, 2) var picture := 0
const LAYERS := ["MountainsFar", "MountainsMid", "ForestNear"]
const NEED := [2.0, 2.6, 3.4]                 # how close each has to lie on its line, on the screen
const HOLD := 0.9
const LINE := "shader_type canvas_item;
uniform vec4 tone : source_color = vec4(1.0); uniform vec4 window = vec4(0.2, 0.1, 0.8, 0.5);
void fragment() {
	float here = texture(TEXTURE, UV).a; float up = 0.0;
	for (int i = 1; i <= 2; i++) { float y = UV.y - TEXTURE_PIXEL_SIZE.y * float(i); up += (y < 0.0) ? 0.0 : step(0.5, texture(TEXTURE, vec2(UV.x, y)).a); }
	bool seen = SCREEN_UV.x > window.x && SCREEN_UV.x < window.z && SCREEN_UV.y > window.y && SCREEN_UV.y < window.w;
	COLOR = vec4(tone.rgb, (here > 0.5 && up < 1.5 && seen) ? tone.a : 0.0);
}"
enum {OFF, UP, FLASH, SHADOW, SHOWN}
var phase := OFF
var turned := false
var t := 0.0
var held := 0.0
var fits := [false, false, false]
var ghosts := []              # [the layer's picture, its line]
var layer: CanvasLayer
var view: Control

static func bodies(q: String) -> int: return Quests.found.get(q, []).size()
func key_of() -> String: return name

func frame() -> Rect2: return Rect2(roundf(view.size.x * 0.5) - 330.0, 20, 660, 254)

func use() -> void:
	phase = UP
	turned = false
	held = 0.0
	layer = CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	view = Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := get_tree().current_scene.get_node("Backdrop")
	var sh := Shader.new()
	sh.code = LINE
	for n: String in LAYERS:
		var art := back.get_node(n + "/Art") as Sprite2D
		var g := Sprite2D.new()
		g.texture = art.texture
		g.centered = false
		g.scale = art.scale
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.z_as_relative = false
		g.z_index = 40
		var m := ShaderMaterial.new()
		m.shader = sh
		g.material = m
		art.get_parent().add_child(g)
		ghosts.append([art, g])
	Sfx.play(self, ShipSfx.blip(740.0), -18.0)

func dropped() -> void: put_down()
func put_down() -> void:
	for g: Array in ghosts: if is_instance_valid(g[1]): g[1].queue_free()
	ghosts.clear()
	if layer: layer.queue_free()
	layer = null
	if phase == UP or phase == FLASH: phase = OFF

func _exit_tree() -> void: for g: Array in ghosts: if is_instance_valid(g[1]): g[1].queue_free()

func near() -> bool: return super() and phase == OFF
func pointed() -> bool: return phase == OFF
func awake() -> float: return 1400.0 if phase == OFF else 1.0e6

## Each line lies where the hill was on the screen when the picture was taken.
func lay() -> void:
	var cam := player.camera as Camera2D
	var c := cam.get_screen_center_position()
	var rest: Vector2 = cam.position * cam.get_parent().global_scale + cam.offset
	var was := shot_at + rest
	var zoom := cam.zoom.x
	var all := true
	var box := frame()
	for i in 3:
		var art: Sprite2D = ghosts[i][0]
		var g: Sprite2D = ghosts[i][1]
		var s: Vector2 = (art.get_parent() as Parallax2D).scroll_scale
		var wide: float = (art.get_parent() as Parallax2D).repeat_size.x
		var off := (c - was) * s
		var right := wrong_way == turned
		if right: g.position = art.position + off
		else:
			var k := art.global_position.x - c.x + c.x * s.x
			g.position = art.position + Vector2(fposmod(c.x - k + was.x * s.x - wide - art.global_position.x, wide), off.y)
		g.flip_h = not right
		var fit: bool = right and absf(off.x) * zoom < NEED[i] and absf(off.y) * zoom < NEED[i] * 2.0
		if fit and not fits[i]: Sfx.play(self, SongBird.voice(i * 2, false), -20.0)
		fits[i] = fit
		all = all and fit
		var m := g.material as ShaderMaterial
		m.set_shader_parameter("tone", Color(1.0, 0.82, 0.32, 1.0) if fit else Color(1.0, 0.97, 0.86, 0.7 + 0.25 * sin(clock * 5.0 + i)))
		var a := box.position.x + 14.0 + (box.size.x - 28.0) * left_over.x
		var b := box.position.x + 14.0 + (box.size.x - 28.0) * left_over.y
		m.set_shader_parameter("window", Vector4(a / view.size.x, (box.position.y + 28.0) / view.size.y, b / view.size.x, (box.end.y - 28.0) / view.size.y))
	held = move_toward(held, 1.0 if all and player.is_on_floor() and absf(player.velocity.x) < 20.0 else 0.0, get_process_delta_time() / HOLD)

func live(delta: float) -> void:
	t += delta
	if view: view.queue_redraw()
	match phase:
		UP:
			lay()
			if player.global_position.distance_to(shot_at) > 3000.0: put_down()
			elif held >= 1.0:
				phase = FLASH
				t = 0.0
				Sfx.play_part(self, "activate", -12.0, 0.0, 0.4, 1.8)
		FLASH:
			if t > 0.5:
				put_down()
				phase = SHADOW
				t = 0.0
				Sfx.play_part(self, "eagle", -13.0)
				MiningState.say(self, "A shadow! Noor? She's circling over something.")
		SHADOW:
			if t > 2.4 and player.can_move and player.global_position.distance_to(tin) < 70.0 and Input.is_action_just_pressed("interact"): dig()
		SHOWN: if t > 5.0: end()

func dig() -> void:
	phase = SHOWN
	t = 0.0
	hold(true)
	Puff.burst(get_parent(), tin, Vector2(20, 4), 14, Color8(122, 78, 58), 0.6, Vector2(60, 160), 260.0, 0.0, Vector2(4, 6), 0.9)
	Sfx.play_part(self, "walk_grass", -8.0, 0.0, 0.0, 0.6)
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.draw.connect(draw_view)
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func end() -> void:
	put_down()
	hold(false)
	phase = OFF
	Quests.collect(quest, name)

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if phase == UP and event.physical_keycode == KEY_T:
		turned = not turned
		Sfx.play(self, ShipSfx.blip(500.0), -20.0)
	elif phase == UP and event.physical_keycode == KEY_G: put_down()
	elif phase == SHOWN and t > 0.8 and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")): end()
	else: return
	get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- how it looks
func _draw() -> void:
	draw_rect(Rect2(-18, -2, 36, 4), Color(0, 0, 0, 0.25))
	draw_texture_rect_region(ART2, Rect2(-20, -70, 40, 72), Rect2(222, 0, 20, 36), Color(0.86, 0.8, 0.74))
	if phase != UP and not gone(): for i in 3:                                  # the film hangs out of it
		draw_rect(Rect2(8 + i * 8, -52 + i * i * 4 + roundf(sin(clock * 2.0 + i) * 1.0) * 2.0, 10, 10), Color8(52, 40, 44)); draw_rect(Rect2(10 + i * 8, -50 + i * i * 4 + roundf(sin(clock * 2.0 + i) * 1.0) * 2.0, 6, 6), Color8(226, 170, 104))
	if gone(): draw_rect(Rect2(-14, -62, 6, 4), PixelUI.GOOD)
	if phase == SHADOW: draw_shadow()

## Noor high up, and her shadow on the ground: from the cadet to the tin, then round and round it.
func draw_shadow() -> void:
	var u := smoothstep(0.0, 1.0, clampf(t / 2.4, 0.0, 1.0))
	var round_it := Vector2(cos(t * 1.5) * 74.0, 0.0) * u
	var ground := shot_at.lerp(tin, u) + round_it
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(ground + Vector2(0, -160), ground + Vector2(0, 260), 1))
	if not hit.is_empty(): ground.y = hit.position.y
	var flap := absf(sin(t * 5.0)) if u < 1.0 else 0.75 + 0.25 * sin(t * 1.3)
	var g := to_local(ground).snapped(Vector2(2, 2))
	for k in 12: for s: float in [-1.0, 1.0]: draw_rect(Rect2(g + Vector2(s * k * 5.0 * flap - 3.0, 2.0 + k % 3 * 2.0), Vector2(6, 6 if k < 7 else 4)), Color(0.02, 0.05, 0.08, 0.5 if k < 9 else 0.35))
	for q: Rect2 in [Rect2(-14, 2, 28, 8), Rect2(-24, 4, 12, 4)]: draw_rect(Rect2(g + q.position, q.size), Color(0.02, 0.05, 0.08, 0.3))
	var up := to_local(ground + Vector2(sin(t * 1.5) * 20.0, -270.0)).snapped(Vector2(2, 2))
	var beat := roundf(sin(t * 7.0) * 3.0) if u < 1.0 else roundf(sin(t * 1.3))
	for k in 6: for s: float in [-1.0, 1.0]: draw_rect(Rect2(up + Vector2(s * (4.0 + k * 5.0) - 3.0, -beat * k), Vector2(6, 8 - k)), Color8(150, 104, 72) if k < 4 else Color8(92, 66, 60))
	draw_rect(Rect2(up + Vector2(-5, -2), Vector2(10, 14)), Color8(150, 104, 72)); draw_rect(Rect2(up + Vector2(-3, 12), Vector2(6, 8)), Color8(92, 66, 60)); draw_rect(Rect2(up + Vector2(-3, -8), Vector2(6, 8)), Color8(240, 224, 196))
	if t > 2.4:
		var at := to_local(tin)
		draw_rect(Rect2(at + Vector2(-10, -8), Vector2(20, 8)), Color8(148, 156, 150)); draw_rect(Rect2(at + Vector2(-10, -8), Vector2(20, 2)), Color8(214, 220, 206)); draw_rect(Rect2(at + Vector2(-16, -2), Vector2(32, 6)), Color8(104, 66, 50))
		if player.global_position.distance_to(tin) < 70.0:
			QuestLook.key(self, at + Vector2(-34, -86), "F"); draw_string(PixelUI.font(), at + Vector2(-4, -70), "DIG", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEXT)
		else: Hillback.mark(self, at + Vector2(0, -60), clock)

func words_at(y: float, said: String, tone := PixelUI.TEXT) -> void:
	var w := TalkBox.wide_of(said, 20)
	view.draw_rect(Rect2(roundf((view.size.x - w) / 2.0) - 12, y - 21, w + 24, 30), PixelUI.BG)
	view.draw_string(PixelUI.font(), Vector2(roundf((view.size.x - w) / 2.0), y), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tone)

func strip(r: Rect2, tint: Color) -> void:
	view.draw_rect(Rect2(r.position, Vector2(r.size.x, 28)), tint); view.draw_rect(Rect2(r.position.x, r.end.y - 28, r.size.x, 28), tint)
	view.draw_rect(Rect2(r.position, Vector2(14, r.size.y)), tint); view.draw_rect(Rect2(r.end.x - 14, r.position.y, 14, r.size.y), tint)
	for i in int(r.size.x / 30.0): for y: float in [r.position.y + 7, r.end.y - 21]: view.draw_rect(Rect2(r.position.x + 9 + i * 30, y, 14, 14), Color(0.75, 0.9, 0.92, 0.55))

func draw_view() -> void:
	if phase == FLASH: view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(1, 1, 0.95, clampf(1.0 - t * 1.6, 0.0, 1.0)))
	if phase == UP or phase == FLASH:
		var r := frame()
		var inside := Rect2(r.position + Vector2(14, 28), r.size - Vector2(28, 56))
		view.draw_rect(inside, Color(0.95, 0.62, 0.3, 0.13))
		for i in 5:                                       # scratches that jump about
			var x := inside.position.x + SideRoom.dice(i, floorf(clock * 6.0)) * inside.size.x
			view.draw_rect(Rect2(roundf(x), inside.position.y + SideRoom.dice(i, 5.0) * 80.0, 2, 40 + i * 14), Color(1, 0.95, 0.8, 0.2))
		for k in int(inside.size.x / 12.0):               # the burnt part
			var u := (k + 0.5) * 12.0 / inside.size.x
			if u > left_over.x and u < left_over.y: continue
			var edge := minf(absf(u - left_over.x), absf(u - left_over.y)) < 0.05
			for j in 18: if not edge or SideRoom.dice(k, j) > 0.4: view.draw_rect(Rect2(inside.position.x + k * 12, inside.position.y + j * 11.5, 12, 12), Color8(58, 36, 34, 238) if not edge else Color8(150, 76, 40, 220))
		strip(r, Color8(44, 32, 36))
		for i in 3:
			var at := Vector2(view.size.x / 2.0 - 45.0 + i * 36.0, r.end.y + 12)
			view.draw_rect(Rect2(at, Vector2(20, 12)), Color8(20, 24, 34)); view.draw_rect(Rect2(at + Vector2(2, 2), Vector2(16, 8)), PixelUI.GOLD if fits[i] else Color(1, 1, 1, 0.16))
		var good: bool = fits[0] and fits[1] and fits[2]
		words_at(view.size.y - 44.0, "STAND STILL ..." if good else "WALK UNTIL THE HILLS LIE ON THEIR LINES      T  TURN THE FILM OVER      G  PUT IT AWAY", PixelUI.GOLD if good else PixelUI.TEXT)
	if phase == SHOWN: draw_photo()

# ---------------------------------------------------------------- what is on the three bits of film
const SAID := ["TWO OF THEM, WAVING. ASTRA-4, THE FIRST SUMMER", "THE CAMP BY THE FALLS. THREE TENTS, ONE FIRE", "SNOW, AND A SHADOW ON IT. A BIRD'S. NOBODY HAD BIRDS THEN"]
func draw_photo() -> void:
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(0.02, 0.03, 0.06, minf(t * 3.0, 0.72)))
	var r := Rect2(((view.size - Vector2(720, 380)) / 2.0 + Vector2(0, maxf(0.0, 0.4 - t) * 700.0 - 20.0)).round(), Vector2(720, 380))
	var i := Rect2(r.position + Vector2(14, 28), r.size - Vector2(28, 56))
	for k in 12: view.draw_rect(Rect2(i.position.x, i.position.y + k * 27, i.size.x, 27), Color8(246, 214, 160).lerp(Color8(214, 146, 104), k / 11.0))
	for ridge in 3:                                       # the hills behind, dark on light, in old film's brown
		for k in int(i.size.x / 8.0):
			var x := k * 8.0
			var h := 150.0 - ridge * 40.0 + 34.0 * sin(x * 0.011 * (1.0 + ridge * 0.5) + ridge * 2.0 + picture) + 16.0 * absf(fposmod(x * 0.02 + ridge, 2.0) - 1.0) * (3.0 - ridge)
			h = snappedf(h, 4.0)
			view.draw_rect(Rect2(i.position.x + x, i.end.y - 40.0 - h, 8, h + 40.0), [Color8(206, 150, 112), Color8(170, 110, 88), Color8(122, 74, 68)][ridge])
			if ridge == 0: view.draw_rect(Rect2(i.position.x + x, i.end.y - 40.0 - h, 8, 8), Color8(250, 232, 196))
	var snow := picture == 2
	view.draw_rect(Rect2(i.position.x, i.end.y - 76, i.size.x, 76), Color8(240, 216, 178) if snow else Color8(84, 50, 52))
	view.draw_rect(Rect2(i.position.x, i.end.y - 76, i.size.x, 6), Color8(255, 240, 210) if snow else Color8(132, 80, 66))
	var foot := i.end.y - 74.0
	if picture == 0: for m in 2:
		var x := i.position.x + 270.0 + m * 110.0
		for q: Array in [[-16, -76, 32, 28, 0], [-10, -70, 22, 16, 1], [-18, -48, 36, 32, 0], [-14, -16, 12, 20, 0], [4, -16, 12, 20, 0], [18 if m else -28, -84, 10, 40, 0], [-24, -44, 8, 24, 2], [-6, -40, 12, 6, 2]]: view.draw_rect(Rect2(x + q[0], foot + q[1], q[2], q[3]), [Color8(250, 226, 190), Color8(70, 42, 50), Color8(190, 104, 70)][q[4]])
	if picture == 1:
		for m in 3: for k in 9: view.draw_rect(Rect2(i.position.x + 120.0 + m * 150.0 - k * 7.0, foot - 64.0 + k * 8.0, 14.0 + k * 14.0, 8), Color8(236, 196, 150).darkened(0.05 * (k % 2) + 0.1 * m))
		for m in 3: view.draw_rect(Rect2(i.position.x + 121.0 + m * 150.0, foot - 30.0, 12, 38), Color8(76, 44, 50))
		for k in 5: view.draw_rect(Rect2(i.position.x + 560.0 - 14.0 + k * 6.0, foot - 10.0 - [10, 24, 38, 22, 8][k], 6, [16, 30, 44, 28, 14][k]), Color8(255, 236, 170) if k == 2 else Color8(238, 150, 82))
		for k in 22: view.draw_rect(Rect2(i.position.x + 566.0 + sin(k * 0.6 + t) * 10.0 + k * 2.0, foot - 60.0 - k * 9.0, 10, 8), Color(1.0, 0.92, 0.78, 0.35 * (1.0 - k / 22.0)))
	if snow:
		var c := Vector2(i.position.x + 360.0, i.end.y - 38.0)
		for k in 16: for s: float in [-1.0, 1.0]: view.draw_rect(Rect2(c + Vector2(s * k * 9.0 - 5.0, -absf(k - 8.0) * 1.5 + 4.0).snapped(Vector2(2, 2)), Vector2(10, 16 - k * 0.7)), Color8(112, 70, 78))
		view.draw_rect(Rect2(c + Vector2(-10, -12), Vector2(20, 44)), Color8(112, 70, 78)); view.draw_rect(Rect2(c + Vector2(-20, 24), Vector2(40, 8)), Color8(112, 70, 78))
		for k in 7: view.draw_rect(Rect2(i.position.x + 70.0 + k * 26.0, foot + 20.0 + (k % 2) * 10.0, 10, 5), Color8(186, 146, 126))
	for k in 6: view.draw_rect(Rect2(i.position.x + SideRoom.dice(k, floorf(t * 7.0)) * i.size.x, i.position.y, 2, i.size.y * (0.3 + 0.1 * k)), Color(1, 0.96, 0.85, 0.25))
	strip(r, Color8(44, 32, 36))
	words_at(r.end.y + 40.0, SAID[picture], PixelUI.GOLD)
