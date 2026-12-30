class_name ColdShade extends GrovePuzzle
## COLD SHADE: a bridge of nine slabs of ice, and a sun that melts it every day. Five sails of ASTRA-4's tents hang on poles over it. Each throws
## a shadow as wide as itself, to the right in the morning, to the left in the evening, and further away the higher it hangs. Every slab has
## to lie in the shade both times. (Of the 3125 ways to hoist five sails only one does it.) Nobody gets that far before Illari is there.
## The node is the near edge.
@export var sails := PackedVector2Array()             ## first slab, how many wide
@export var way := PackedInt32Array()                 ## how high they have to hang
@export var slabs := 9
@export var board := Vector2(-230, 0)
const STEP := 160.0
const HIGH := 130.0
const TOP := 5
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
var highs := PackedInt32Array()
var shown: Array[float] = []
var pick := 0
var morning := true
var looking := false
var day := -1.0
var gone := PackedByteArray()                         # slabs that have melted in this try
var lies: Array[float] = []                           # how much of each there is, drawn
var here := false                                     # Illari
var arriving := -1.0
var said := 0
var bridge: CollisionShape2D
var help: Node2D
var front: Node2D
var black: ColorRect
var was := {}

func set_up() -> void:
	add_to_group("own_sun")
	gone.resize(slabs)
	for i in slabs: lies.append(1.0)
	for q in sails:
		highs.append(1)
		shown.append(1.0)
	var b := StaticBody2D.new()
	bridge = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(slabs * STEP + 20.0, 50)
	bridge.shape = r
	bridge.position = Vector2(slabs * STEP / 2.0, 25)
	bridge.disabled = true
	b.add_child(bridge)
	add_child(b)
	front = Node2D.new()
	front.z_index = 3
	front.draw.connect(draw_front)
	add_child(front)
	var layer := CanvasLayer.new()
	layer.layer = 8
	help = Node2D.new()
	help.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	help.draw.connect(draw_help)
	layer.add_child(help)
	black = ColorRect.new()
	black.color = Color(0.02, 0.03, 0.06, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)
	here = Quests.flags.has("shade_illari") and not GroveKit.solved(name)

func restore() -> void:
	bridge.disabled = false
	for i in sails.size():
		highs[i] = way[i]
		shown[i] = float(way[i])

func voice(text: String, cut := true) -> void:
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null: return
	if cut: narrator.clear()
	var line := VoiceLine.new()
	line.speaker = "ILLARI"
	line.text = text
	narrator.say(line)

func safe(i: int, early: bool) -> bool: return ShadeKit.safe(sails, highs, i, 0, early)

func work(delta: float) -> void:
	help.queue_redraw()
	front.queue_redraw()
	for i in shown.size(): shown[i] = move_toward(shown[i], float(highs[i]), delta * 6.0)
	for i in slabs: lies[i] = move_toward(lies[i], 0.0 if gone[i] else 1.0, delta * 1.6)
	if arriving >= 0.0: arrive(delta)
	if not here and arriving < 0.0 and not solved and Quests.flags.has("shade_illari") and player.can_move: arriving = 0.0
	if looking:
		player.camera.zoom = player.camera.zoom.lerp(Vector2.ONE * player.base_zoom, minf(delta * 6.0, 1.0))
		look(delta)
		return
	var me := to_local(player.global_position)
	if not Quests.flags.has("climb_melts") and not solved and me.x > board.x - 600.0 and me.x < 60.0 and absf(me.y) < 60.0 and player.is_on_floor():
		Quests.flag("climb_melts")
		MiningState.say(self, "A bridge of ice, and it's running off in the sun. There were sails over it once. I don't know the first thing about light. But I know who does.")
	if me.distance_to(board) > 80.0 or not player.is_on_floor(): return
	if solved:
		if here and ask("TALK", to_global(board) + Vector2(0, -130)):
			voice(["Go on. I'm staying until the stars come out. Four hundred years we've looked up at this one, and nobody ever looked back.", "From here you can see our sun. It's the small one. Say hello to it for me.", "The dark between the stars is a different shape up here. I'll have to give it new names."][said % 3])
			said += 1
		return
	if here:
		if ask("HOIST THE SAILS WITH ILLARI", to_global(board) + Vector2(0, -130)): start()
	elif ask("LOOK AT THE ICE", to_global(board) + Vector2(0, -130)): MiningState.say(self, stage(), true)

func stage() -> String:
	if not Quests.flags.has("shade_called"): return "It melts as fast as it freezes. Illari knows more about light than anybody. There's a radio back there."
	if not Quests.flags.has("shade_board"): return "Illari wants to see whether I can read a shadow, first. The light board is up in Alto Cusco."
	if not Quests.flags.has("shade_cord"): return "I've read the light board. Illari's waiting for me in Alto Cusco."
	return "I've got the shadow cord. Time to call Illari again."

func arrive(delta: float) -> void:
	arriving += delta
	if arriving < 1.0: black.color.a = arriving
	elif arriving < 1.8:
		black.color.a = 1.0
		if not here:
			here = true
			Sfx.play_part(self, "rocket_rumble", -24.0, 0.5, 2.0, 1.2)
	elif arriving < 2.8: black.color.a = 2.8 - arriving
	else:
		black.color.a = 0.0
		arriving = -1.0
		voice("So this is what it looks like from the other side. Give me a moment. ...All right. That was the moment.")
		voice("Your ice is fine. It's the sun that is in the wrong place, twice a day. Come here, take the other end of the cord.", false)

func start() -> void:
	looking = true
	was = {}
	player.can_move = false
	player.velocity = Vector2.ZERO
	Letterbox.set_on(self, true)
	view_to(true)
	if said == 0:
		said = 1
		voice("In the morning a shadow falls to the right, in the evening to the left. The higher the sail, the further it goes. Every slab wants shade both times.")

func stop() -> void:
	looking = false
	player.can_move = true
	Letterbox.set_on(self, false)
	view_to(false)

func view_to(on: bool) -> void:
	var c := player.camera as Camera2D
	if near_zoom == 0.0: near_zoom = player.base_zoom
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "base_zoom", minf(get_viewport_rect().size.y / 1330.0, get_viewport_rect().size.x / 2560.0) if on else near_zoom, 0.8)
	tw.tween_property(c, "offset", Vector2(slabs * STEP / 2.0 - board.x, -110.0) if on else Vector2.ZERO, 0.8)
	if not on: tw.chain().tween_callback(func() -> void: near_zoom = 0.0)

func pressed(code: Key, other: Key = KEY_NONE) -> bool:
	var now := Input.is_physical_key_pressed(code) or other != KEY_NONE and Input.is_physical_key_pressed(other)
	var fresh: bool = now and not was.get(code, true)
	was[code] = now
	return fresh

func look(delta: float) -> void:
	if player.is_dead:
		stop()
		return
	if day >= 0.0:
		pass_day(delta)
		return
	var left := pressed(KEY_A, KEY_LEFT)
	var right := pressed(KEY_D, KEY_RIGHT)
	var up := pressed(KEY_W, KEY_UP)
	var down := pressed(KEY_S, KEY_DOWN)
	if left or right:
		pick = posmod(pick + (1 if right else -1), sails.size())
		Sfx.play(self, ShipSfx.blip(480.0), -26.0)
	if up or down:
		var h := clampi(highs[pick] + (1 if up else -1), 1, TOP)
		if h != highs[pick]: Sfx.play_part(self, "train_screech", -32.0, 0.4, 0.2, 1.7)
		highs[pick] = h
	if pressed(KEY_F) or pressed(KEY_Q): morning = not morning
	if pressed(KEY_SPACE):
		day = 0.0
		morning = true

func pass_day(delta: float) -> void:
	var before := day
	day += delta
	for q: Array in [[1.2, true], [3.4, false]]: if before < q[0] and day >= q[0]:
		morning = q[1]
		for i in slabs: if not safe(i, morning) and not gone[i]:
			gone[i] = 1
			Puff.burst(self, Vector2((i + 0.5) * STEP, 30), Vector2(STEP / 2.0, 12), 22, Color8(150, 206, 240), 0.9, Vector2(10, 60), 40.0, 800.0, Vector2(2, 6), 0.9, Vector2(0, 1))
		if gone.has(1): Sfx.play_part(self, "sand", -14.0, 0.0, 0.8, 1.3)
	if day > 2.3 and before <= 2.3: morning = false
	if day < 4.8: return
	day = -1.0
	var lost := gone.count(1)
	if lost == 0:
		stop()
		bridge.set_deferred("disabled", false)
		finish()
		voice("It holds. Morning and evening. ...You know, at the observatory they'd have built a roof.")
		return
	voice(["%s gone. Look at both: the morning, and the evening. Not one after the other.", "%s gone. The widest sails first. They have the fewest places where they fit.", "%s gone. At the edge there's only ever one sail that gets there in the morning. Start with that."][fails % 3] % ("One slab is" if lost == 1 else "%d slabs are" % lost))
	failed()
	gone.fill(0)

func _unhandled_input(event: InputEvent) -> void:
	if looking and day < 0.0 and (event.is_action_pressed("ui_cancel") or event is InputEventKey and event.pressed and event.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		stop()

# ---------------------------------------------------------------- pictures
func sail_at(i: int) -> Vector2: return Vector2(sails[i].x * STEP, -shown[i] * HIGH)

func _draw() -> void:
	for i in sails.size(): ShadeKit.sail(self, sail_at(i), sails[i].y * STEP, (0.0 if sails[i].x < 0.0 or sails[i].x + sails[i].y > slabs else 620.0) + shown[i] * HIGH, clock + i, looking and pick == i and day < 0.0)
	var firm := solved
	for i in slabs:
		var g := lies[i] if firm or here else 0.55 + 0.25 * sin(clock * 0.8 + i * 1.7)
		if g > 0.03: slab(i, g)
		if not firm and not here: for k in 2:                                # it drips
			var u := fposmod(clock * 0.8 + i * 0.37 + k * 0.5, 1.0)
			draw_rect(Rect2(Vector2(i * STEP + 40 + k * 70, 40 + u * u * 420.0).snapped(Vector2(2, 2)), Vector2(4, 10)), Color(0.6, 0.84, 1.0, 1.0 - u))
	if looking: for i in sails.size(): ShadeKit.shadow(self, sail_at(i), sails[i].y * STEP, shown[i] * HIGH, STEP, HIGH, morning, 0.24)

func slab(i: int, g: float) -> void:
	var x := i * STEP
	var h := roundf(44.0 * g / 2.0) * 2.0
	var w := STEP - 4.0
	draw_rect(Rect2(x, 0, STEP, h + 4), Color8(38, 62, 104))
	var p := PackedVector2Array([Vector2(x + 2, 0), Vector2(x + 2 + w, 0), Vector2(x + 2 + w, h), Vector2(x + 2, h)])
	var uv := PackedVector2Array()
	for q in p: uv.append((q + Vector2(i * 57.0, 0)) / 192.0)
	draw_colored_polygon(p, Color(0.9, 0.96, 1.0), uv, ICE)
	draw_rect(Rect2(x + 4, 6, 12, maxf(h - 8, 0.0)), Color(1, 1, 1, 0.5))
	for k in 5: draw_texture_rect_region(SNOW, Rect2(x + k * 32, -14, 32, 14 + 30.0 * g), Rect2(fposmod(k * 16.0 + i * 48.0, 112.0), 2, 16, 7 + 15.0 * g))
	if looking: draw_rect(Rect2(x + 6, 2, w - 8, 8), Color(0.24, 0.32, 0.7, 0.8) if safe(i, morning) else Color(1.0, 0.86, 0.45, 0.95))      # in the shade, or in the sun

func draw_front() -> void:
	if looking or day >= 0.0:
		var u := clampf(day / 4.8, 0.0, 1.0) if day >= 0.0 else (0.1 if morning else 0.9)
		ShadeKit.sun(front, Vector2(lerpf(-300.0, slabs * STEP + 300.0, u), -760.0 - sin(u * PI) * 60.0).snapped(Vector2(2, 2)))
	if not here: return
	var at := board + Vector2(54, 0)
	var left := player != null and player.global_position.x < to_global(at).x
	Explorer.paint(front, at, "illari", "idle", clock, 1.5, left)
	Explorer.eyes(front, at, "illari", "idle", clock, 1.5, left, 0, "happy" if solved else ("up" if looking else ""), clock)

func draw_help() -> void:
	if not looking or day >= 0.0: return
	ShadeKit.keys(help, [["A D", "WHICH SAIL"], ["W S", "HOIST AND LOWER"], ["F", "EVENING" if morning else "MORNING"], ["SPACE", "LET THE DAY PASS"], ["E", "DONE"]])
	ShadeKit.rules(help, ["MORNING: SHADOWS FALL TO THE RIGHT", "EVENING: SHADOWS FALL TO THE LEFT", "ONE STEP HIGHER: ONE SLAB FURTHER", "EVERY SLAB NEEDS SHADE BOTH TIMES"])

func eye() -> Dictionary:
	var near := [[to_global(board)], [to_global(Vector2(slabs * STEP / 2.0, 0))]]
	if not here: return {"title": title, "goal": stage().to_upper(), "pieces": [], "spots": near, "steps": [[to_global(board) + Vector2(0, -60), "LOOK FROM HERE"]], "done": 0, "of": sails.size()}
	var n := 0
	var step := [to_global(board) + Vector2(0, -60), "LET THE DAY PASS"]
	for i in range(sails.size() - 1, -1, -1):
		if highs[i] == way[i]: n += 1
		else: step = [to_global(sail_at(i) + Vector2(sails[i].y * STEP / 2.0, 0)), "HOIST THIS ONE TO %d" % way[i]]
	return {"title": title, "goal": goal, "pieces": [], "spots": near, "steps": [step], "done": n, "of": sails.size()}
