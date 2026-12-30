extends Node
## What the dev panel switches on and leaves on while one plays: flying, a free camera, the frozen world, the clock, the
## numbers and outlines over the picture. It belongs to dev_panel.gd and is only there in debug runs. Nothing here is saved.
signal said(text: String)

const Cell := preload("res://Dev/dev_cell.gd")
const EYE_SPEED := 900.0
const SOLID := Color(0.36, 0.86, 1.0, 0.34)
const TOUCH := Color(0.95, 0.80, 0.44, 0.22)
const DEADLY := Color(0.96, 0.30, 0.30, 0.34)
const MOVES := Color(0.50, 0.88, 0.62, 0.34)

var player: Player
var level: Node
var shortcuts: DevWarp          # the level's own dev keys (CTRL+1 .. 9, CTRL+G)
# the cadet
var safe := false
var fly := false
var endless := false            # air, warmth, drone power
var hops := false               # jumps without end
var blink := false              # the middle mouse button brings the cadet there
var speed := 1.0
var jump := 1.0
var fall := 1.0
var base := {}                  # what this cadet had before the dials: as it was in the scene
# the world
var frozen := false
var pace := 1.0
var held_hour := -1.0           # the time of day it is kept at (-1: it goes on)
var skip_films := false
var mute := false
# the picture
var numbers := false
var outlines := false
var names := false
var no_hud := false
var eye: Camera2D
var eye_zoom := 1.0
var under := []                 # what is under the mouse: [node, text]
var fps := PackedFloat32Array()
var shapes := []
var whole := {}                 # polygons that can be filled
var look_again := 0.0
var peek := 0.0

var world_layer := CanvasLayer.new()
var world_art := Node2D.new()
var top_layer := CanvasLayer.new()
var top_art := Control.new()
var note := ""
var note_left := 0.0

func _ready() -> void:
	name = "Tools"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 200                                  # (after the level: a clock that is held stays held)
	world_layer.layer = 60
	world_layer.follow_viewport_enabled = true
	add_child(world_layer)
	world_layer.add_child(world_art)
	world_art.draw.connect(draw_outlines)
	top_layer.layer = 69
	add_child(top_layer)
	top_layer.add_child(top_art)
	top_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_art.draw.connect(draw_top)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func tell(text: String) -> void:
	note = text
	note_left = 2.5
	said.emit(text)

# ---------------------------------------------------------------- every frame
func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	note_left = maxf(note_left - real, 0.0)
	if get_tree().current_scene != level: new_level()
	if not is_instance_valid(player): player = null
	if is_instance_valid(shortcuts) and shortcuts.god != safe: set_safe(shortcuts.god)       # (CTRL+G)
	var film := Letterbox.cutscene(self)
	if player != null:
		if player.is_physics_processing() == held(): player.set_physics_process(not held())
		if fly and eye == null and not film and not get_tree().paused:
			player.velocity = Vector2.ZERO
			player.global_position += steer() * (2400.0 if Input.is_key_pressed(KEY_SHIFT) else 900.0) * real
		if hops and player.jumps < 5: player.jumps = 5
	if endless and not get_tree().paused:
		Field.power = Field.max_power()
		for n in get_tree().get_nodes_in_group("suit_reserve"): n.call("suit_refill", 1.0)
	if held_hour >= 0.0 and not film: set_hour(held_hour)
	if eye != null and is_instance_valid(eye):
		eye.position += steer() * (3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0) * EYE_SPEED / eye.zoom.x * real
		eye.zoom = eye.zoom.lerp(Vector2.ONE * eye_zoom, minf(real * 10.0, 1.0))
	if numbers:
		fps.append(real * 1000.0)
		if fps.size() > 120: fps.remove_at(0)
	look_again -= real
	if outlines and look_again <= 0.0:
		look_again = 0.4
		gather()
	peek -= real
	if names and peek <= 0.0:
		peek = 0.12
		look_under()
	get_viewport().canvas_cull_mask = 0xFFFFFFFF & ~2 if no_hud and (not get_tree().paused or frozen) else 0xFFFFFFFF
	world_art.visible = outlines
	if outlines: world_art.queue_redraw()
	top_art.queue_redraw()

func held() -> bool: return fly or eye != null

func steer() -> Vector2:
	if get_tree().paused and not frozen: return Vector2.ZERO
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_ALT): return v
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1.0
	return v.normalized()

## Another scene: what was on stays on, for the cadet that is in it.
func new_level() -> void:
	level = get_tree().current_scene
	eye = null
	shapes.clear()
	whole.clear()
	under.clear()
	look_again = 0.0
	base = {}
	player = get_tree().get_first_node_in_group("player") as Player if level != null else null
	shortcuts = warp()
	if player != null: apply()
	if shortcuts != null and shortcuts.god != safe: set_safe(safe)
	if no_hud: mark_hud()

# ---------------------------------------------------------------- the cadet
func set_safe(yes: bool) -> void:
	safe = yes
	var w := warp()
	if w != null and w.god != yes:
		w.god = yes
		w.show_hint()
	if player != null: player.can_die = not yes and base.get("can_die", true)      # (aboard the ship nobody can die anyway)

func is_safe() -> bool: return safe

func set_fly(yes: bool) -> void:
	fly = yes
	if yes and not is_safe(): set_safe(true)
	if player == null: return
	player.is_dashing = false
	player.velocity = Vector2.ZERO
	player.set_physics_process(not held())

## The dials: the cadet's own numbers times ours. Upgrades and suits come on top of them as always.
func apply() -> void:
	if player == null: return
	if base.is_empty():
		base = {"can_die": player.can_die, "jumps": player.base_max_jumps, "dash": player.base_triple_dash, "sea": player.base_aquatic}
		for k in ["base_speed", "base_acceleration", "base_max_speedX", "base_jump_force", "gravity", "base_max_speedY"]: base[k] = player.get(k)
		if safe: player.can_die = false
	for k in ["base_speed", "base_acceleration", "base_max_speedX"]: player.set(k, base[k] * speed)
	player.base_jump_force = base.base_jump_force * jump
	player.gravity = base.gravity * fall
	player.update_movement_stats()

func fill() -> String:
	Field.power = Field.max_power()
	Field.shield_left = 0.0
	return "FULL AGAIN" if Field.suit_refill(1.0) else "DRONE POWER IS FULL. NOTHING ELSE TO FILL HERE"

func warp() -> DevWarp:
	if level == null: return null
	for n in level.find_children("*", "DevWarp", true, false): return n as DevWarp
	return null

## Put the cadet there: the nearest place to it with room for them. Ends a film that is running.
func put(at: Vector2) -> void:
	if player == null: return
	at = room_near(at)
	var w := warp()
	if w != null: w.go(at + Vector2(0, 4))
	else:
		end_film()
		player.visible = true
		player.modulate.a = 1.0
		player.can_move = true
		player.velocity = Vector2.ZERO
		player.global_position = at
		player.get_node("PlayerSpawnPoint").global_position = at
		if player.camera: player.camera.reset_smoothing()

func room_near(at: Vector2) -> Vector2:
	var hitbox := player.get_node("PlayerHitbox") as CollisionShape2D
	var space := player.get_world_2d().direct_space_state
	var ask := PhysicsShapeQueryParameters2D.new()
	ask.shape = hitbox.shape
	ask.collision_mask = player.collision_mask
	ask.exclude = [player.get_rid()]
	var off := hitbox.global_transform
	off.origin -= player.global_position
	for ring in 24:
		for k in (1 if ring == 0 else 12):
			var to := at + Vector2.UP.rotated(TAU * ((k + 1) / 2) * (1 if k % 2 == 0 else -1) / 12.0) * ring * 24.0       # (up first)
			ask.transform = Transform2D(0.0, to) * off
			if space.intersect_shape(ask, 1).is_empty(): return to
	return at

# ---------------------------------------------------------------- films
func films() -> Array:
	if level == null: return []
	return level.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		if not n.has_method("finish") or n.get_script() == null: return false
		var from: String = n.get_script().resource_path.get_file()
		return "intro" in from or "homecoming" in from or "small_film" in from or "grove_film" in from or "cutscene" in from)

func end_film() -> bool:
	var any := false
	for n: Node in films():
		if n.get("visible") != true: continue
		any = true
		if n.get_method_argument_count("finish") > 0: n.call("finish", true)
		else: n.call("finish")
	return any

# ---------------------------------------------------------------- the world
func set_pace(v: float) -> void:
	pace = v
	Engine.time_scale = v

func set_frozen(yes: bool) -> void:
	frozen = yes
	get_tree().paused = yes

## One frame of the frozen world.
func step() -> void:
	if not frozen: return
	get_tree().paused = false
	await get_tree().physics_frame
	await get_tree().process_frame
	if frozen: get_tree().paused = true

func ocean() -> Ocean: return get_tree().get_first_node_in_group("ocean") as Ocean
func day_long() -> float: return Ocean.DAY_LENGTH if ocean() != null else CityDay.LONG
func has_day() -> bool: return ocean() != null or (level != null and level.get_node_or_null("CityDay") != null)
func hour() -> float: return ocean().hour if ocean() != null else maxf(CityDay.hour, 0.0)

func set_hour(h: float) -> void:
	if ocean() != null: ocean().hour = h
	elif has_day(): CityDay.hour = h
	if held_hour >= 0.0: held_hour = h

func set_mute(yes: bool) -> void:
	mute = yes
	AudioServer.set_bus_mute(0, yes)

# ---------------------------------------------------------------- the picture
func set_eye(yes: bool) -> void:
	if yes == (eye != null): return
	if not yes:
		eye.queue_free()
		eye = null
		if player != null and player.camera != null: player.camera.make_current()
	elif level != null:
		var from := get_viewport().get_camera_2d()
		eye = Camera2D.new()
		eye.process_mode = Node.PROCESS_MODE_ALWAYS
		eye.name = "DevEye"
		level.add_child(eye)
		eye.position = from.get_screen_center_position() if from != null else Vector2.ZERO
		eye.zoom = from.zoom if from != null else Vector2.ONE
		eye_zoom = eye.zoom.x
		eye.make_current()
	if player != null: player.set_physics_process(not held())

func set_hud(gone: bool) -> void:
	no_hud = gone
	if gone: mark_hud()

## The HUD is put on a layer of its own that the picture can leave out: nothing in it is touched.
func mark_hud() -> void:
	var todo: Array[Node] = [get_tree().root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == get_parent() or n is Letterbox or n.is_in_group("cutscene"): continue
		if n is CanvasLayer and n.layer >= 1:
			for c in n.get_children(): if c is CanvasItem: c.visibility_layer = 2
		else: todo.append_array(n.get_children())

func set_outlines(yes: bool) -> void:
	outlines = yes
	look_again = 0.0
	if not yes: shapes.clear()

func view() -> Rect2: return get_viewport().canvas_transform.affine_inverse() * get_viewport().get_visible_rect()

func gather() -> void:
	shapes.clear()
	if level == null: return
	var see := view().grow(500.0)
	for n in level.find_children("*", "CollisionShape2D", true, false) + level.find_children("*", "CollisionPolygon2D", true, false):
		var s := n as Node2D
		var size := Rect2()
		if s is CollisionShape2D and s.shape != null: size = s.shape.get_rect()
		elif s is CollisionPolygon2D and not s.polygon.is_empty():
			size.position = s.polygon[0]
			for q: Vector2 in s.polygon: size = size.expand(q)
		if not (s.global_transform * size).intersects(see): continue
		if s is CollisionPolygon2D and not whole.has(s.get_instance_id()): whole[s.get_instance_id()] = not Geometry2D.triangulate_polygon(s.polygon).is_empty()
		shapes.append(s)

func tint(s: Node) -> Color:
	if s.get("disabled") == true: return Color(1, 1, 1, 0.12)
	var on := s.get_parent()
	if on is Spike or on.get_children().any(func(c: Node) -> bool: return c is KillPlayerEvent): return DEADLY
	if on is Area2D: return TOUCH
	return SOLID if on is StaticBody2D else MOVES

func draw_outlines() -> void:
	for s: Variant in shapes:
		if not is_instance_valid(s): continue
		var c := tint(s)
		world_art.draw_set_transform_matrix((s as Node2D).global_transform)
		if s is CollisionShape2D and s.shape != null: s.shape.draw(world_art.get_canvas_item(), c)
		elif s is CollisionPolygon2D and s.polygon.size() > 2:
			if whole.get(s.get_instance_id(), false): world_art.draw_colored_polygon(s.polygon, c)
			world_art.draw_polyline(s.polygon + PackedVector2Array([s.polygon[0]]), Color(c, 0.8), 2.0)
	world_art.draw_set_transform_matrix(Transform2D.IDENTITY)

## Everything under the mouse with a picture, a script or a body of its own, the smallest first.
func look_under() -> void:
	under.clear()
	if level == null: return
	var at := get_viewport().canvas_transform.affine_inverse() * get_viewport().get_mouse_position()
	var found := []
	for n in level.find_children("*", "Node2D", true, false):
		var it := n as Node2D
		if not it.is_visible_in_tree(): continue
		var size := Rect2()
		if it is Sprite2D and it.texture != null: size = it.get_rect()
		elif it is CollisionShape2D and it.shape != null: size = it.shape.get_rect()
		elif it.get_script() != null: size = Rect2(-24, -24, 48, 48)
		if size.has_area() and size.has_point(it.to_local(at)): found.append([it, size.get_area() * absf(it.global_scale.x * it.global_scale.y)])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for f: Array in found.slice(0, 7):
		var kind := PuzzleEye.name_of(f[0])
		under.append([f[0], "%s   %s   %d, %d" % [f[0].name, kind if kind != "" else f[0].get_class(), f[0].global_position.x, f[0].global_position.y]])

func copy_path() -> String:
	if under.is_empty() or not is_instance_valid(under[0][0]): return "NOTHING UNDER THE MOUSE"
	var path := str(level.get_path_to(under[0][0]))
	DisplayServer.clipboard_set(path)
	return "COPIED: " + path

func write(at: Vector2, text: String, c := PixelUI.TEXT, fs := 10) -> void:
	top_art.draw_string(Cell.font(), at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
	top_art.draw_string(Cell.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

## What is switched on, in a few words, so that nobody wonders tomorrow why the cadet can fly.
func badges() -> Array:
	var out := []
	for b: Array in [[is_safe(), "CAN'T DIE"], [fly, "FLY"], [endless, "ENDLESS AIR AND POWER"], [hops, "ENDLESS JUMPS"], [blink, "MIDDLE CLICK MOVES YOU"], [speed != 1.0, "SPEED X%.2f" % speed],
			[jump != 1.0, "JUMP X%.2f" % jump], [fall != 1.0, "GRAVITY X%.2f" % fall], [pace != 1.0, "TIME X%.2f" % pace], [frozen, "FROZEN"], [held_hour >= 0.0, "CLOCK STOPPED"],
			[eye != null, "FREE CAMERA"], [no_hud, "NO HUD"], [mute, "MUTED"], [skip_films, "NO FILMS"]]: if b[0]: out.append(b[1])
	return out

func draw_top() -> void:
	var wide := top_art.size.x
	var on := badges()
	if not (no_hud and note_left <= 0.0) and (note_left > 0.0 or not on.is_empty()) and not Letterbox.cutscene(self):
		var text: String = note if note_left > 0.0 else "DEV:  " + ",  ".join(on)
		var long := Cell.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var at := Vector2(roundf((wide - long) / 2.0), 6)
		top_art.draw_rect(Rect2(at - Vector2(10, 0), Vector2(long + 20, 18)), Color(0.04, 0.05, 0.09, 0.78))
		write(at + Vector2(0, 13), text, PixelUI.GOOD if note_left > 0.0 else PixelUI.GOLD)
	if numbers: draw_numbers(Vector2(12, 176))
	if names and not (get_tree().paused and not frozen):
		var at := top_art.get_local_mouse_position() + Vector2(18, 18)
		if not under.is_empty():
			var long := 0.0
			for u: Array in under: long = maxf(long, Cell.font().get_string_size(u[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
			at = at.min(top_art.size - Vector2(long + 20, under.size() * 15 + 30)).round()
			top_art.draw_rect(Rect2(at, Vector2(long + 16, under.size() * 15 + 22)), PixelUI.BG)
			top_art.draw_rect(Rect2(at, Vector2(long + 16, under.size() * 15 + 22)), PixelUI.BORDER_DIM, false, 2.0)
			for i in under.size(): write(at + Vector2(8, 14 + i * 15), under[i][1], PixelUI.GOLD if i == 0 else PixelUI.TEXT)
			write(at + Vector2(8, 15 + under.size() * 15), "CTRL+C  COPY THE PATH", PixelUI.TEXT_DIM)

func facts() -> Array:
	var out := [["LEVEL", level.scene_file_path.get_file().get_basename().to_upper() if level != null else "NONE"],
		["PICTURE", "%d FPS   %d DRAWS" % [int(Engine.get_frames_per_second()), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]],
		["SCRIPTS", "%.1f + %.1f MS" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]],
		["NODES", "%d" % int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))],
		["MEMORY", "%d MB   %d MB PICTURES" % [int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)]]]
	if player != null:
		out.append(["CADET", "%d, %d" % [player.global_position.x, player.global_position.y]])
		out.append(["MOVING", "%d, %d" % [player.velocity.x, player.velocity.y]])
		out.append(["STATE", ", ".join([["WATER", player.in_water], ["FLOOR", player.is_on_floor()], ["WALL", player.is_on_wall()], ["DASH", player.is_dashing], ["HELD", not player.can_move]].filter(func(s: Array) -> bool: return s[1]).map(func(s: Array) -> String: return s[0]))])
	if has_day(): out.append(["HOUR", "%d OF %d" % [hour(), day_long()]])
	return out

func draw_numbers(at: Vector2) -> void:
	var rows := facts()
	var box := Rect2(at, Vector2(262, rows.size() * 15 + 62))
	top_art.draw_rect(box, Color(0.04, 0.05, 0.09, 0.82))
	top_art.draw_rect(box, PixelUI.BORDER_DIM, false, 2.0)
	for i in rows.size():
		write(at + Vector2(10, 17 + i * 15), rows[i][0], PixelUI.TEXT_DIM)
		write(at + Vector2(84, 17 + i * 15), rows[i][1])
	var foot := at.y + box.size.y - 8.0
	for i in fps.size():                                    # a bar for every frame: green in time, gold late, red very late
		var ms := fps[i]
		var high := clampf(ms * 1.2, 2.0, 40.0)
		top_art.draw_rect(Rect2(at.x + 10 + i * 2, foot - roundf(high / 2.0) * 2.0, 2, roundf(high / 2.0) * 2.0), PixelUI.GOOD if ms < 18.0 else (PixelUI.GOLD if ms < 34.0 else PixelUI.BAD))
	top_art.draw_rect(Rect2(at.x + 10, foot - 20, 240, 1), Color(1, 1, 1, 0.25))
