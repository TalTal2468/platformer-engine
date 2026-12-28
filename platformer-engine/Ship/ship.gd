class_name ShipScene extends Node2D
@warning_ignore_start("int_as_enum_without_cast", "shadowed_variable", "shadowed_variable_base_class")
## Aboard the ship, between planets:
##   CRUISE - the ship leaving Earth behind (the first time only);
##   BRIDGE - the cadet at the controls; the big window lights up as the star map and we move in on it;
##   MAP    - first the stars round home; click the new system and we fly in, its planets appearing one by one. Pick a
##            planet with the mouse (or the arrow keys and Enter); locked ones say what they need;
##   WARP   - back to the bridge, the stars stretch, the ship tears through, the planet drops out of warp in front
##            of us and its level loads (its own arrival cutscene takes over from there).
## Escape skips the cutscenes. The planets are listed in star_system.gd; progress is kept in GameState.

enum { CRUISE, BRIDGE, MAP, WARP }

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const SPHERE := preload("res://Decor/planet1/planet_sphere.gdshader")
const CLOUDS := preload("res://Assets/Planet1/arcadia_clouds.png")
const NO_CLOUDS := preload("res://Ship/no_clouds.png")
const NEBULA := preload("res://Ship/nebula.png")
const GALAXY := preload("res://Ship/galaxy_soft.png")
const BRIDGE_ART := preload("res://Ship/bridge.png")
const SIDE_SHIP := preload("res://Assets/Planet1/ship_tilt_0.png")
const TOP_SHIP := preload("res://Assets/Planet1/ship_top.png")
const SIDE_MAINS := [Vector2(-95, -1), Vector2(-87, 14), Vector2(-78, -20)]    # nozzles, from SIDE_C
const SIDE_C := Vector2(110, 46)
const TOP_NOZZLES := [Vector2(59, 118), Vector2(3, 60), Vector2(29, 98), Vector2(19, 87)]
const HEADING := Vector2(0.884, -0.468)          # the way the ship points in TOP_SHIP
const WINDOW := Rect2(48, 16, 224, 126)          # the hole in the bridge picture (320 x 180)
const SPACE := Color8(8, 10, 22)
const THRUST := Color(0.55, 0.88, 1.0)
const ORANGE := Color(1.0, 0.6, 0.3)
const HOLO := Color(0.42, 0.86, 0.95)
const PALE := Color(0.88, 0.96, 1.0)
const DIM := Color(0.5, 0.62, 0.76)
const GREEN := Color(0.45, 0.92, 0.6)
const SUN_AT := Vector2(0.62, 0.52)              # share of the screen
const TILT := deg_to_rad(-9.0)
const FLAT := 0.46                               # how squashed the orbits are

const SYSTEM := "system"                         # the whole new system, as something to pick
const SYSTEM_FROM := Vector2(0.64, 0.42)         # where it hangs among the stars, before we go in
const EARTH_FROM := Vector2(0.22, 0.66)
const FLY_IN := 1.5                              # seconds

const CRUISE_END := 6.5
const BRIDGE_END := 6.0          # first time; later visits are quicker
const BACK_END := 3.4
const W_BRIDGE := 2.6            # warp: on the bridge until here
const W_TUNNEL := 5.0            # outside in the tunnel until here
const W_HOLD := 7.0              # the planet hangs in front of us until here

var phase := MAP
var t := 0.0                     # seconds into the phase
var clock := 0.0
var size := Vector2.ZERO
var p := 3.0                     # one art pixel, on screen
var zoom := 1.0                  # 0 the whole bridge .. 1 the window fills the screen
var reveal := 0.0                # the star map switching on, 0..1
var inside := 0.0                # 0 the stars round home .. 1 in the new system
var go_in := false
var keyed := false               # picking with the keys, not the mouse
var grow := {}                   # id -> 0 its true size .. 1 enlarged, picked
var stretch := 0.0               # how stretched the stars are (warp)
var travel := 0.0
var quake := 0.0
var bridge_end := BRIDGE_END
var stars: Array[Vector3] = []
var shift := Vector2.ZERO        # the map leaning with the mouse

var map: Node2D                  # everything seen through the window
var map_back: Node2D
var map_front: Node2D
var bridge: Node2D
var outside: Node2D              # shots from outside the ship, over everything
var outside_front: Node2D
var globe: ColorRect             # Earth in the first shot, the planet at the end of the warp
var cover: ColorRect
var words: Node2D
var globes := {}                 # id -> ColorRect
var locks := {}                  # id -> 1 locked .. 0 open (eased while one unlocks)
var picked := "arcadia"
var hovering := false
var shake_id := ""
var shake_time := 0.0
var notice := ""
var notice_time := 0.0
var unlock_from := ""
var unlock_to := ""
var unlock_t := -1.0
var target := {}
var leaving := false
var engine_snd: AudioStreamPlayer
@onready var narrator: Narrator = $Narrator

func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 150: stars.append(Vector3(r.randf(), r.randf(), pow(r.randf(), 2.0)))
	map = layer_node(self)
	map_back = layer_node(map, draw_map_back)
	for pl: Dictionary in StarSystem.PLANETS:
		globes[pl.id] = make_globe(map, pl)
		grow[pl.id] = 0.0
		locks[pl.id] = 0.0 if GameState.planet_unlocked(pl.id) else 1.0
	map_front = layer_node(map, draw_map_front)
	bridge = layer_node(self, draw_bridge)
	outside = layer_node(self, draw_outside)
	globe = make_globe(self, StarSystem.find("earth"))
	outside_front = layer_node(self, draw_outside_front)
	cover = ColorRect.new()
	cover.color = Color.BLACK
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	words = layer_node(self, draw_words)
	engine_snd = Sfx.engine(self)
	if GameState.news != "":
		for pl: Dictionary in StarSystem.PLANETS:
			if pl.needs == GameState.news:
				unlock_from = GameState.news
				unlock_to = pl.id
				locks[pl.id] = 1.0
	picked = SYSTEM
	if Crew.from_deck:
		Crew.from_deck = false
		go_in = Crew.map_inside
		inside = 1.0 if go_in else 0.0
		picked = Crew.map_pick
		enter(MAP)
	elif GameState.ship_seen:
		bridge_end = BACK_END
		enter(BRIDGE)
	else:
		GameState.ship_seen = true
		enter(CRUISE)

func layer_node(parent: Node, painter := Callable()) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if painter.is_valid(): n.draw.connect(painter)
	parent.add_child(n)
	return n

func make_globe(parent: Node, pl: Dictionary) -> ColorRect:
	var g := ColorRect.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.material = ShaderMaterial.new()
	g.material.shader = SPHERE
	dress(g, pl)
	parent.add_child(g)
	return g

func dress(g: ColorRect, pl: Dictionary) -> void:
	var m := g.material as ShaderMaterial
	m.set_shader_parameter("surface", load(pl.map))
	m.set_shader_parameter("clouds", CLOUDS if pl.clouds else NO_CLOUDS)
	m.set_shader_parameter("atmosphere", pl.air)

func enter(what: int) -> void:
	phase = what
	t = 0.0
	if what == BRIDGE:
		zoom = 0.0
		reveal = 0.0
		if bridge_end == BRIDGE_END: think(0.7, "Earth's behind us now. Let's see what this new system looks like.")
	elif what == MAP:
		zoom = 1.0
		reveal = 1.0
		if unlock_to != "": go_in = true          # straight in, to see the new planet open up

func think(after: float, text: String) -> void:
	get_tree().create_timer(after).timeout.connect(func() -> void:
		if not is_inside_tree() or phase == WARP: return
		var l := VoiceLine.new()
		l.speaker = "CADET"
		l.text = text
		narrator.say(l))

## The planet the story wants next: the first open one that isn't finished yet.
func next_goal() -> String:
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.id != "earth" and GameState.planet_unlocked(pl.id) and not GameState.planets_done.has(pl.id): return pl.id
	return "arcadia"

# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if phase != MAP:
		if event.is_action_pressed("ui_cancel"): skip()
		return
	if unlock_to == "" and ((event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and deck_button().has_point(event.position))):
		Crew.from_map = true
		Crew.map_inside = go_in
		Crew.map_pick = picked
		get_tree().change_scene_to_file.call_deferred("res://Ship/crew_deck.tscn")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var over := planet_at(event.position)
		keyed = false
		if over != "" and (over != picked or not hovering): pick(over)
		hovering = over != ""
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := planet_at(event.position)
		if hit != "":
			if hit != picked: pick(hit)
			choose()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT): back_out()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("right"): step(1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("left"): step(-1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"): choose()
	elif OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_U and event.ctrl_pressed:
		finish_goal()

## Developers only (Ctrl+U): finish the planet the story is on, to see the next one unlock.
func finish_goal() -> void:
	var goal := next_goal()
	if GameState.planets_done.has(goal) or unlock_to != "": return
	GameState.finish_planet(goal)
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.needs == goal:
			unlock_from = goal
			unlock_to = pl.id
			go_in = true

func skip() -> void:
	narrator.clear()
	if phase == WARP:
		t = maxf(t, W_HOLD)
	else:
		enter(MAP)

## Left to right as they hang on the map.
func step(way: int) -> void:
	keyed = true
	var ids := globes.keys() if inside > 0.5 else ["earth", SYSTEM]
	ids.sort_custom(func(a: String, b: String) -> bool: return spot(a).x < spot(b).x)
	pick(ids[posmod(ids.find(picked) + way, ids.size())])

func pick(id: String) -> void:
	picked = id
	Sfx.play(self, ShipSfx.blip(660.0 if locks.get(id, 0.0) > 0.5 else 880.0), -20.0)

func planet_at(at: Vector2) -> String:
	if inside > 0.0 and inside < 1.0: return ""
	if inside <= 0.0:
		if at.distance_to(spot(SYSTEM)) < width(SYSTEM) * 0.7: return SYSTEM
		return "earth" if at.distance_to(spot("earth")) < maxf(width("earth") * 0.62, 30.0) else ""
	for id: String in globes:
		if at.distance_to(spot(id)) < maxf(width(id) * 0.62, 26.0): return id
	return ""

## Fly into the new system, or back out to the stars round home.
func fly_in() -> void:
	if go_in: return
	go_in = true
	hovering = false
	Sfx.play_part(self, "activate", -12.0)

## Nothing is playing and there is nothing to go back out of: ESC opens the menu (Title/menu.gd).
func at_rest() -> bool: return phase == MAP and not go_in and unlock_to == "" and not leaving

func back_out() -> void:
	if not go_in or unlock_to != "": return
	go_in = false
	hovering = false
	keyed = false
	picked = SYSTEM
	notice_time = 0.0
	Sfx.play(self, ShipSfx.blip(520.0), -20.0)

func choose() -> void:
	if unlock_to != "" or (inside > 0.0 and inside < 1.0): return
	if picked == SYSTEM:
		fly_in()
		return
	var pl := StarSystem.find(picked)
	if not GameState.planet_unlocked(picked): refuse("LOCKED - " + needs_text(pl))
	elif pl.scene == "": refuse(pl.soon)
	else: launch(pl)

func needs_text(pl: Dictionary) -> String:
	var before := StarSystem.find(pl.needs)
	return "FINISH %s FIRST" % before.name if before.name != "UNCHARTED" else "FINISH THE ONE BEFORE IT"

func refuse(why: String) -> void:
	notice = why
	notice_time = 2.4
	shake_id = picked
	shake_time = 0.4
	Sfx.play(self, ShipSfx.deny(), -16.0)

func launch(pl: Dictionary) -> void:
	target = pl
	hovering = false
	narrator.clear()
	ResourceLoader.load_threaded_request(pl.scene)
	dress(globe, pl)
	Sfx.play(self, ShipSfx.warp(), -9.0)
	enter(WARP)

# ---------------------------------------------------------------- every frame
func _process(delta: float) -> void:
	clock += delta
	t += delta
	size = get_viewport().get_visible_rect().size
	p = maxf(2.0, roundf(size.y / 250.0))
	quake = 0.0
	var dark := 0.0
	var burn := 0.0
	match phase:
		CRUISE:
			burn = 0.8
			dark = maxf(1.0 - t / 1.2, (t - CRUISE_END + 0.6) / 0.6)
			if t >= CRUISE_END: enter(BRIDGE)
		BRIDGE:
			burn = 0.25
			dark = 1.0 - t / 0.6
			var on := bridge_end - 2.4                      # the map comes on, then we move in
			reveal = clampf((t - on) / 2.0, 0.0, 1.0)
			if t >= on and t - delta < on: Sfx.play_part(self, "activate", -12.0)
			zoom = smoothstep(0.0, 1.0, (t - bridge_end + 1.3) / 1.3)
			if t >= bridge_end: enter(MAP)
		MAP:
			var was := inside
			inside = move_toward(inside, 1.0 if go_in else 0.0, delta / FLY_IN)
			if inside >= 1.0 and unlock_to != "" and unlock_t < 0.0: unlock_t = 0.0
			elif inside >= 1.0 and was < 1.0: picked = next_goal()
			run_unlock(delta)
			for id: String in grow:
				var up := id == picked and (hovering or keyed or unlock_t >= 0.0)
				grow[id] = lerpf(grow[id], 1.0 if up else 0.0, 1.0 - exp(-delta * 11.0))
		WARP:
			burn = clampf(t / W_BRIDGE, 0.3, 1.0) if t < W_TUNNEL else 0.2
			warp_step(delta)
	if phase != WARP:
		stretch = 0.0
		cover.color = Color(0, 0, 0, clampf(dark, 0.0, 1.0))
	Sfx.engine_to(engine_snd, burn, delta)
	notice_time -= delta
	shake_time -= delta
	var lean := (get_viewport().get_mouse_position() - size / 2.0) / size if phase == MAP else Vector2.ZERO
	shift = shift.lerp(-lean.clampf(-0.5, 0.5) * size.y * 0.035, 1.0 - exp(-delta * 5.0))
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if phase == MAP and hovering else Input.CURSOR_ARROW)
	place()
	for n: Node2D in [map_back, map_front, bridge, outside, outside_front, words]: n.queue_redraw()

func warp_step(delta: float) -> void:
	# still loading: the planet just hangs there until its level is ready
	if t > W_HOLD and cover.color.a < 0.05 and ResourceLoader.load_threaded_get_status(target.scene) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: t = W_HOLD
	zoom = 1.0 - smoothstep(0.0, 1.0, t / 0.9)
	reveal = clampf(1.0 - t / 0.6, 0.0, 1.0)
	stretch = pow(clampf((t - 0.7) / (W_BRIDGE - 0.7), 0.0, 1.0), 2.0)
	travel += stretch * delta * 1.6
	quake = stretch * 2.0 if t < W_BRIDGE else (1.5 if t < W_TUNNEL else 3.0 * clampf(1.0 - (t - W_TUNNEL) / 0.5, 0.0, 1.0))
	var white := clampf(1.0 - absf(t - W_BRIDGE) / 0.22, 0.0, 1.0)
	white = maxf(white, clampf(1.0 - absf(t - W_TUNNEL) / 0.3, 0.0, 1.0))
	cover.color = Color(1, 1, 1, white)
	if t > W_HOLD: cover.color = Color(0, 0, 0, clampf((t - W_HOLD) / 0.6, 0.0, 1.0))
	if t < W_HOLD + 0.7 or leaving: return
	var state := ResourceLoader.load_threaded_get_status(target.scene)
	if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	leaving = true
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if state == ResourceLoader.THREAD_LOAD_LOADED: get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(target.scene))
	else: get_tree().change_scene_to_file(target.scene)

const UNLOCK_LINE := 1.2         # the route reaches the new planet
const UNLOCK_END := 2.8
func run_unlock(delta: float) -> void:
	if unlock_t < 0.0: return
	var was := unlock_t
	unlock_t += delta
	picked = unlock_to
	if was < UNLOCK_LINE and unlock_t >= UNLOCK_LINE: Sfx.play_part(self, "activate", -8.0)
	locks[unlock_to] = clampf(1.0 - (unlock_t - UNLOCK_LINE) / 1.0, 0.0, 1.0)
	if unlock_t < UNLOCK_END: return
	unlock_t = -1.0
	GameState.news = ""
	if unlock_to == "tritus": think(0.0, "Tritus. Nothing but water, all the way round.")
	unlock_to = ""

## Puts the bridge, the map seen through its window, and every planet where they belong.
func place() -> void:
	var unit := size / Vector2(320, 180) * lerpf(1.0, 320.0 / WINDOW.size.x, zoom)
	var jolt := (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * quake).round() * p
	bridge.scale = unit
	bridge.position = (size / 2.0 - WINDOW.get_center() * unit).lerp(Vector2.ZERO, 1.0 - zoom) + jolt
	map.scale = WINDOW.size * unit / size
	map.position = bridge.position + WINDOW.position * unit
	var out := phase == CRUISE or (phase == WARP and t >= W_BRIDGE)
	bridge.visible = not out and zoom < 1.0
	map.visible = not out
	outside.visible = out
	outside_front.visible = out
	outside.position = jolt
	outside_front.position = jolt
	cover.size = size
	$SubtitleBox.offset.y = -roundf(size.y * 0.15 * (1.0 - zoom))      # clear of the cadet, over the window
	for id: String in globes:
		var g: ColorRect = globes[id]
		var k := pop(id)
		g.visible = k > 0.0
		set_globe(g, spot(id), width(id) * k, clock * 0.12 + id.length(), 2.0)
		if id == picked and g.get_index() != map_front.get_index() - 1: map.move_child(g, map_front.get_index() - 1)    # over the others
		g.material.set_shader_parameter("sun", Vector3(0.7, -0.35, 0.6) if id == "earth" else sun_on(id))
		g.material.set_shader_parameter("locked", locks[id])
	globe.visible = out and (phase == CRUISE or t >= W_TUNNEL)
	if phase == CRUISE:
		set_globe(globe, Vector2(size.x * (0.2 - t * 0.018), size.y * 0.98), size.y * (1.25 - t * 0.02), clock * 0.05)
		globe.material.set_shader_parameter("sun", Vector3(0.6, -0.6, 0.45))
	elif globe.visible:
		var u := clampf((t - W_TUNNEL) / 0.55, 0.0, 1.0)
		var near := 1.0 - pow(1.0 - u, 3.0) + maxf(t - W_TUNNEL, 0.0) * 0.015
		set_globe(globe, Vector2(size.x * 0.6, size.y * lerpf(0.42, 0.52, u)), size.y * 0.78 * near, clock * 0.05)
		globe.material.set_shader_parameter("sun", Vector3(-0.5, -0.6, 0.55))

func set_globe(g: ColorRect, at: Vector2, d: float, spin: float, px := p) -> void:
	var cells := maxf(4.0, roundf(d / px))
	g.size = Vector2(cells, cells) * px
	g.position = ((at - g.size / 2.0) / px).round() * px
	g.material.set_shader_parameter("pixels", cells)
	var air := 1.0 if cells < 80.0 else 3.0
	g.material.set_shader_parameter("air", air)
	g.material.set_shader_parameter("room", 1.0 + 2.0 * air / cells)
	g.material.set_shader_parameter("spin", spin)
	g.material.set_shader_parameter("flow", Vector2(1, 0))

## How far a planet has popped up, with a little bounce: Earth as the map switches on, the others as we fly in,
## from the innermost out.
func pop(id: String) -> float:
	var out: float = StarSystem.find(id).orbit
	var u := clampf(reveal * 2.6 - 0.5, 0.0, 1.0)
	if out > 0.0: u = clampf((inside - 0.35 - out * 0.5) / 0.26, 0.0, 1.0) * clampf(reveal * 2.0, 0.0, 1.0)
	return u if u >= 1.0 or u <= 0.0 else 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)

## How far the flight into the system has come, eased.
func deep() -> float:
	return smoothstep(0.0, 1.0, inside)

func sun_spot() -> Vector2:
	return SYSTEM_FROM.lerp(SUN_AT, deep()) * size + shift * 0.5

func on_orbit(radius: float, angle: float) -> Vector2:
	return Vector2(cos(angle), sin(angle) * FLAT).rotated(TILT) * radius * size.y * lerpf(0.13, 1.0, deep())

func spot(id: String) -> Vector2:
	if id == SYSTEM: return sun_spot()
	var pl := StarSystem.find(id)
	var at: Vector2 = EARTH_FROM.lerp(pl.get("at", Vector2.ZERO), deep()) * size + shift * 1.6
	if pl.orbit > 0.0: at = sun_spot() + shift * (0.5 + pl.orbit) * deep() + on_orbit(pl.orbit, deg_to_rad(pl.angle))
	if id == shake_id and shake_time > 0.0: at.x += roundf(sin(shake_time * 60.0) * 2.0) * p
	return at

func width(id: String) -> float:
	if id == SYSTEM: return size.y * 0.24
	var pl := StarSystem.find(id)
	return lerpf(pl.size, pl.big, grow[id]) * size.y

## The light on a planet comes from the star in the middle of the map.
func sun_on(id: String) -> Vector3:
	var d := (sun_spot() - spot(id)).normalized()
	return Vector3(d.x, d.y, 0.55)

# ---------------------------------------------------------------- drawing: the map
func cell(at: Vector2) -> Vector2:
	return (at / p).floor() * p

func dot(ci: CanvasItem, at: Vector2, col: Color, n := 1.0) -> void:
	ci.draw_rect(Rect2(cell(at), Vector2(n, n) * p), col)

func text(ci: CanvasItem, s: String, at: Vector2, px_size: int, col: Color, centred := false) -> void:
	if centred: at.x -= FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x / 2.0
	ci.draw_string(FONT, at.round() + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size, Color(0, 0, 0, 0.6 * col.a))
	ci.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size, col)

func draw_sky(ci: CanvasItem, drift: Vector2, neb := 1.0) -> void:
	ci.draw_rect(Rect2(-size * 0.05, size * 1.1), SPACE)
	var k := maxf(size.x / NEBULA.get_width(), size.y / NEBULA.get_height()) * 1.1
	ci.draw_texture_rect(NEBULA, Rect2(-size * 0.05 + drift * 0.4, NEBULA.get_size() * k), false, Color(1, 1, 1, neb))
	for s in stars:
		var at := Vector2(fposmod(s.x * size.x + drift.x * (0.4 + s.z), size.x), fposmod(s.y * size.y + drift.y * (0.4 + s.z), size.y))
		var tw := 0.55 + 0.45 * sin(clock * (0.8 + s.z * 2.5) + s.x * 50.0)
		dot(ci, at, Color(0.85, 0.93, 1.0, (0.25 + 0.75 * s.z) * tw))
		if s.z > 0.88:                                  # the brightest have a little cross
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: dot(ci, at + d * p, Color(0.7, 0.85, 1.0, 0.35 * tw))

## The stars rushing out from the middle, longer and longer.
func draw_rush(ci: CanvasItem, far: Vector2) -> void:
	ci.draw_rect(Rect2(-size * 0.05, size * 1.1), SPACE.lerp(Color8(20, 34, 74), stretch * 0.6))
	for s in stars:
		var dir := Vector2.from_angle(s.x * TAU)
		var r := fposmod(s.y + travel * (0.4 + s.z), 1.0)
		var reach := size.length() * 0.6
		var a := far + dir * r * r * reach
		var tail := maxf(0.0, r - stretch * 0.22)
		streak(ci, a, far + dir * tail * tail * reach, Color(0.75, 0.92, 1.0).lerp(Color(0.6, 0.55, 1.0), s.x), 0.35 + 0.65 * r)

func streak(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, alpha: float) -> void:
	var n := clampi(int(maxf(absf(a.x - b.x), absf(a.y - b.y)) / p), 1, 70)
	for i in n: dot(ci, a.lerp(b, float(i) / n), Color(col, alpha * (1.0 - float(i) / n)))

func draw_map_back() -> void:
	if phase == WARP and t > 0.7:
		draw_rush(map_back, size * Vector2(0.5, 0.5))
		return
	draw_sky(map_back, shift * 0.3 - Vector2(size.x * 0.12, 0) * deep())
	if reveal <= 0.0: return
	var on := clampf(reveal * 2.0, 0.0, 1.0)
	var far := on * clampf(1.0 - inside * 2.0, 0.0, 1.0)      # what shows only from out among the stars
	# our galaxy, a long way off
	if far > 0.0:
		var gs := GALAXY.get_size() * p * 0.9
		map_back.draw_texture_rect(GALAXY, Rect2(cell(size * Vector2(0.86, 0.2) - gs / 2.0 + shift * 0.2), gs), false, Color(0.8, 0.85, 1.0, 0.55 * far))
	# the hologram's grid
	var gap := roundf(size.y / 12.0 / p) * p
	for x in int(size.x / gap) + 1: map_back.draw_rect(Rect2(x * gap, 0, 1, size.y), Color(HOLO, 0.05 * on))
	for y in int(size.y / gap) + 1: map_back.draw_rect(Rect2(0, y * gap, size.x, 1), Color(HOLO, 0.05 * on))
	# the orbits, dotted: tiny rings round a far star, opening out as we fly in
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.orbit == 0.0: continue
		var n := int(pl.orbit * lerpf(60.0, 260.0, deep()))
		var lit: bool = locks[pl.id] < 0.5
		for i in int(n * on):
			var bit: Vector2 = sun_spot() + shift * pl.orbit * deep() + on_orbit(pl.orbit, TAU * i / n + deg_to_rad(pl.angle))
			map_back.draw_rect(Rect2((bit / 2.0).floor() * 2.0, Vector2(2, 2)), Color(HOLO if lit else DIM, 0.5 if lit else 0.28))
		if far > 0.0: dot(map_back, sun_spot() + on_orbit(pl.orbit, deg_to_rad(pl.angle) + clock * 0.12 / pl.orbit), Color(pl.air, far))
	draw_routes(on)
	draw_sun(on)
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.has("ring"): draw_ring(map_back, pl, true)

## The course: Earth to the new system; once inside, Earth to the first planet and on from planet to planet, as far as
## the story has come.
func draw_routes(on: float) -> void:
	var from := "earth"
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.id == "earth": continue
		if not GameState.planet_unlocked(pl.id): break
		var upto := on
		if pl.id == unlock_to: upto = clampf(unlock_t / UNLOCK_LINE, 0.0, 1.0)
		elif from != "earth": upto = on * clampf(inside * 4.0 - 3.0, 0.0, 1.0)
		var a := spot(from)
		var b := spot(pl.id)
		var dir := (b - a).normalized()
		a += dir * (width(from) * 0.5 + p * 4.0)
		b -= dir * (lerpf(width(SYSTEM) * 0.55, width(pl.id) * 0.5, deep()) + p * 4.0)
		var n := int(a.distance_to(b) / (p * 4.0))
		var done := GameState.planets_done.has(pl.id)
		for i in int(n * upto):
			var pulse := 1.0 if posmod(i - int(clock * 12.0), 12) < 2 else 0.5
			dot(map_back, a.lerp(b, float(i) / n), Color(GREEN if done else ORANGE, pulse), 1.0)
		from = pl.id

func draw_sun(on: float) -> void:
	var c := sun_spot()
	var r := size.y * lerpf(0.016, 0.076, deep()) * on
	if r < p: return
	for i in 3: Pix.disc(map_back, c, r * (2.1 - i * 0.35 + 0.05 * sin(clock * 1.7 + i)), Color(1.0, 0.62, 0.25, 0.06 + i * 0.03), p)
	for i in 14:                                        # short rays, turning slowly
		var d := Vector2.from_angle(TAU * i / 14.0 + clock * 0.06)
		for k in 3: dot(map_back, c + d * (r * 1.3 + (k + 1.0 + sin(clock * 2.0 + i * 1.9)) * p), Color(1.0, 0.75, 0.35, 0.6 - k * 0.15))
	Pix.disc(map_back, c, r, Color(1.0, 0.66, 0.26), p)
	Pix.disc(map_back, c, r * 0.84, Color(1.0, 0.8, 0.4), p)
	Pix.disc(map_back, c - Vector2(1, 1) * p, r * 0.6, Color(1.0, 0.92, 0.66), p)
	if r > p * 8.0:                                     # sunspots drifting across, near enough to see them
		for i in 4:
			var u := fposmod(clock * 0.02 + i * 0.27, 1.0) * 2.0 - 1.0
			var y := (i - 1.5) * 0.3
			var w := sqrt(1.0 - y * y) * 0.82
			dot(map_back, c + Vector2(u * w, y) * r, Color(0.95, 0.6, 0.28, 0.8 * (1.0 - absf(u))), 2.0 if i % 2 else 1.0)

func draw_ring(ci: CanvasItem, pl: Dictionary, behind: bool) -> void:
	var w := width(pl.id) * pop(pl.id)
	if w < 8.0: return
	var px := 2.0                                       # the same fine pixels as the planet
	var c := spot(pl.id)
	var dull: float = locks[pl.id]
	for band in 4:
		var rx := w * (0.72 + band * 0.075)
		if band == 2: continue                          # the gap
		var col := Color(0.93, 0.83, 0.62).lerp(Color(0.72, 0.58, 0.42), band / 3.0).lerp(Color(0.17, 0.26, 0.37), dull)
		var n := int(rx * PI / px * 1.3)
		for i in n:
			var a := PI * i / n + (PI if behind else 0.0)
			var q := c + Vector2(cos(a) * rx, sin(a) * rx * 0.26).rotated(-0.32)
			ci.draw_rect(Rect2((q / px).floor() * px, Vector2(px, px)), Color(col, 0.95))

func draw_map_front() -> void:
	if reveal <= 0.0: return
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.has("ring"): draw_ring(map_front, pl, false)
	# the edge of the map sweeping across as it comes on
	if reveal < 1.0 and phase == BRIDGE:
		var x := size.x * clampf(reveal * 2.0, 0.0, 1.0)
		if x < size.x:
			map_front.draw_rect(Rect2(cell(Vector2(x, 0)), Vector2(p, size.y)), Color(HOLO, 0.9))
			map_front.draw_rect(Rect2(x - size.x * 0.06, 0, size.x * 0.06, size.y), Color(HOLO, 0.12))
	var a := clampf(reveal * 3.0 - 2.0, 0.0, 1.0)
	if a <= 0.0: return
	for pl: Dictionary in StarSystem.PLANETS:
		if pl.id != picked: draw_label(pl, a * (clampf(inside * 5.0 - 4.0, 0.0, 1.0) if pl.orbit > 0.0 else 1.0))
	if picked != SYSTEM and (picked == "earth" or inside >= 1.0): draw_label(StarSystem.find(picked), a)
	var far := a * clampf(1.0 - inside * 4.0, 0.0, 1.0)
	if far > 0.0:
		var at := spot(SYSTEM) + Vector2(0, width(SYSTEM) * 0.5 + 16.0)
		text(map_front, "NEW SYSTEM", at, 20, Color(PALE, far), true)
		text(map_front, "CLICK TO FLY IN", at + Vector2(0, 14), 10, Color(ORANGE, far * (0.7 + 0.3 * sin(clock * 5.0))), true)
	if inside <= 0.0 or inside >= 1.0: draw_reticle(a)
	draw_unlock()
	draw_frame(a)
	draw_panel(a)
	if notice_time > 0.0:
		var fade := clampf(notice_time * 3.0, 0.0, 1.0)
		var w := FONT.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
		var box := Rect2(Vector2(size.x / 2.0 - w / 2.0, size.y * 0.86).round(), Vector2(w, 32))
		map_front.draw_rect(box, Color(0.16, 0.05, 0.05, 0.9 * fade))
		map_front.draw_rect(Rect2(box.position, Vector2(4, 32)), Color(0.95, 0.4, 0.3, fade))
		text(map_front, notice, Vector2(size.x / 2.0, box.position.y + 23.0), 20, Color(1.0, 0.8, 0.72, fade), true)

func status(pl: Dictionary) -> Array:
	if pl.id == "earth": return ["HOME", HOLO]
	if locks[pl.id] > 0.0: return ["LOCKED", DIM]
	if GameState.planets_done.has(pl.id): return ["COMPLETE", GREEN]
	return ["NEXT STOP" if pl.scene != "" else "UNLOCKED", ORANGE]

func draw_label(pl: Dictionary, a: float) -> void:
	var at := spot(pl.id) + Vector2(0, width(pl.id) * 0.64 + 27.0)       # (just under the corner brackets)
	var st := status(pl)
	text(map_front, pl.name, at, 20, Color(PALE if locks[pl.id] < 0.5 else DIM, a), true)
	text(map_front, st[0], at + Vector2(0, 14), 10, Color(st[1], a), true)
	if locks[pl.id] > 0.0: draw_lock(spot(pl.id), a * locks[pl.id], lerpf(1.5, p, grow[pl.id]))

## A padlock, 9 x 11 art pixels.
func draw_lock(at: Vector2, a: float, px: float) -> void:
	var o := (at - Vector2(4.5, 5.5) * px).round()
	var draw := func(x: float, y: float, w: float, h: float, col: Color) -> void: map_front.draw_rect(Rect2(o + Vector2(x, y) * px, Vector2(w, h) * px), Color(col, a))
	draw.call(-1.0, 4.0, 11.0, 8.0, Color8(10, 14, 28))
	draw.call(1.0, -1.0, 7.0, 6.0, Color8(10, 14, 28))
	draw.call(2.0, 0.0, 5.0, 1.0, PALE)
	draw.call(2.0, 1.0, 1.0, 4.0, PALE)
	draw.call(6.0, 1.0, 1.0, 4.0, PALE.darkened(0.25))
	draw.call(0.0, 5.0, 9.0, 6.0, ORANGE)
	draw.call(0.0, 5.0, 9.0, 1.0, ORANGE.lightened(0.35))
	draw.call(0.0, 10.0, 9.0, 1.0, ORANGE.darkened(0.35))
	draw.call(4.0, 7.0, 1.0, 2.0, Color8(60, 26, 18))

## Corner brackets round the picked planet, breathing.
func draw_reticle(a: float) -> void:
	var c := spot(picked)
	var wide := 0.5 if picked == SYSTEM else (0.86 if StarSystem.find(picked).has("ring") else 0.64)
	var r := width(picked) * wide + (p if sin(clock * 5.0) > 0.0 else 0.0) + p
	var col := Color(ORANGE if locks.get(picked, 0.0) < 0.5 else DIM, a)
	var arm := clampf(roundf(r / p * 0.35), 3.0, 6.0) * p
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var q := cell(c + Vector2(sx, sy) * r)
			map_front.draw_rect(Rect2(q - Vector2(arm - p if sx > 0.0 else 0.0, 0), Vector2(arm, p)), col)
			map_front.draw_rect(Rect2(q - Vector2(0, arm - p if sy > 0.0 else 0.0), Vector2(p, arm)), col)

## The new planet's lock breaking: a flash and a ring of sparks.
func draw_unlock() -> void:
	if unlock_t < UNLOCK_LINE: return
	var u := clampf((unlock_t - UNLOCK_LINE) / 1.1, 0.0, 1.0)
	var c := spot(unlock_to)
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0 + 0.1)
		var far := width(unlock_to) * (0.45 + (0.5 + 0.3 * float(i * 7 % 5) / 4.0) * (1.0 - pow(1.0 - u, 3.0)))
		dot(map_front, c + d * far, Color(ORANGE if i % 3 else PALE, 1.0 - u), 2.0 if i % 4 == 0 else 1.0)
	if u < 0.25: Pix.disc(map_front, c, width(unlock_to) * 0.52, Color(1, 1, 1, 0.8 * (1.0 - u * 4.0)), p)
	text(map_front, "NEW PLANET UNLOCKED", Vector2(size.x / 2.0, size.y * 0.14), 30, Color(ORANGE, clampf(u * 4.0, 0.0, 1.0)), true)

func draw_frame(a: float) -> void:
	var m := 14.0
	text(map_front, "STAR MAP" if inside < 0.5 else "NEW SYSTEM", Vector2(m + 14.0, m + 32.0), 30, Color(PALE, a))
	map_front.draw_rect(Rect2(m + 14.0, m + 42.0, 150.0, 2.0), Color(ORANGE, a))
	for sx in 2:
		for sy in 2:
			var q := Vector2(m if sx == 0 else size.x - m, m if sy == 0 else size.y - m)
			map_front.draw_rect(Rect2(q - Vector2(0 if sx == 0 else 26, 0 if sy == 0 else 2), Vector2(26, 2)), Color(HOLO, 0.7 * a))
			map_front.draw_rect(Rect2(q - Vector2(0 if sx == 0 else 2, 0 if sy == 0 else 26), Vector2(2, 26)), Color(HOLO, 0.7 * a))
	text(map_front, "CLICK THE NEW SYSTEM TO FLY IN   -   ARROW KEYS AND ENTER WORK TOO   -   ESC MENU" if inside < 0.5 else "CLICK A PLANET TO WARP   -   ESC OR RIGHT CLICK TO GO BACK OUT", Vector2(size.x / 2.0, size.y - m - 6.0), 10, Color(DIM, a), true)

## What we know about the picked planet.
func draw_panel(a: float) -> void:
	if inside > 0.0 and inside < 1.0: return
	var all := StarSystem.PLANETS.filter(func(o: Dictionary) -> bool: return o.orbit > 0.0)
	var pl := {"id": SYSTEM, "name": "NEW SYSTEM", "kind": "%d PLANETS  -  %d COMPLETE" % [all.size(), GameState.planets_done.size()], "about": "An unexplored star, one warp away from home."} if picked == SYSTEM else StarSystem.find(picked)
	var st := ["", ORANGE] if picked == SYSTEM else status(pl)
	var box := Rect2(28, 78, 340, 204)
	map_front.draw_rect(box, Color(0.04, 0.08, 0.15, 0.82 * a))
	map_front.draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color(HOLO, 0.6 * a))
	map_front.draw_rect(Rect2(box.position, Vector2(4, box.size.y)), Color(st[1], a))
	var at := box.position + Vector2(18, 28)
	text(map_front, pl.name, at, 20, Color(PALE, a))
	text(map_front, pl.kind, at + Vector2(0, 17), 10, Color(HOLO, a))
	map_front.draw_multiline_string(FONT, at + Vector2(0, 48), pl.about, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 34.0, 20, 4, Color(0.78, 0.87, 0.95, a))
	var last := box.end.y - 14.0
	var line: String = "CLICK TO WARP"
	var col := ORANGE
	if picked == SYSTEM: line = "CLICK TO FLY IN"
	elif locks[pl.id] > 0.0:
		line = needs_text(pl)
		col = DIM
	elif pl.scene == "":
		line = pl.soon
		col = DIM
	elif GameState.planets_done.has(pl.id): line = "CLICK TO GO BACK"
	text(map_front, line, Vector2(at.x, last), 20, Color(col, a * (1.0 if col == DIM else 0.75 + 0.25 * sin(clock * 5.0))))

# ---------------------------------------------------------------- drawing: the bridge
func draw_bridge() -> void:
	if not bridge.visible: return
	# the glow of whatever is in the window, on the console and the floor
	bridge.draw_texture(BRIDGE_ART, Vector2.ZERO)
	var glow := maxf(reveal * 0.10, stretch * 0.22)
	if glow > 0.0:
		bridge.draw_rect(Rect2(0, 142, 320, 38), Color(HOLO, glow))
		bridge.draw_rect(Rect2(0, 0, 48, 142), Color(HOLO, glow * 0.5))
		bridge.draw_rect(Rect2(272, 0, 48, 142), Color(HOLO, glow * 0.5))
	for i in 9:                                         # lamps blinking on the console
		if fmod(clock * (0.7 + i * 0.13) + i * 0.37, 1.0) < 0.5: continue
		var x := 106.0 + (i * 3 % 8) * 5.0
		bridge.draw_rect(Rect2(x if i % 2 == 0 else 317.0 - x, 148 + i % 3 * 3, 3, 2), [ORANGE, HOLO, GREEN][i % 3])
	# the cadet: walks up to the console the first time, then stands there breathing
	var y := 146.0
	if phase == BRIDGE and bridge_end == BRIDGE_END and t < 1.8:
		y += roundf((1.0 - t / 1.8) * 26.0) - absf(roundf(sin(t * 9.0)))
	else: y += roundf(sin(clock * 2.0) * 0.5 + 0.4)
	bridge.draw_rect(Rect2(150, 174 + maxf(0.0, y - 147.0), 20, 2), Color(0, 0, 0, 0.35))
	SuitArt.back(bridge, Vector2(148, y), 1.0, clock)

# ---------------------------------------------------------------- drawing: outside the ship
func draw_outside() -> void:
	if phase == CRUISE:
		draw_sky(outside, Vector2(-t * size.y * 0.05, 0))
	elif t < W_TUNNEL: draw_tunnel()
	else: draw_sky(outside, Vector2(-(t - W_TUNNEL) * size.y * 0.01, 0), 0.6)

## Tearing along: long streaks of light sweeping past the ship, in the ship's own two-across, one-down steps.
func draw_tunnel() -> void:
	outside.draw_rect(Rect2(-size * 0.05, size * 1.1), Color8(12, 16, 46))
	var across := Vector2(0.468, 0.884)
	for i in stars.size() * 2:
		var s := stars[i % stars.size()]
		if i >= stars.size(): s = Vector3(s.y, 1.0 - s.x, s.z * 0.7)      # a second, fainter lot
		var speed := (1.6 + s.z * 2.6) * size.x
		var along := fposmod(s.x * 2.0 * size.x - (t - W_BRIDGE) * speed, 2.0 * size.x) - size.x
		var at := size / 2.0 + HEADING * along + across * (s.y * 2.0 - 1.0) * size.x * 0.62
		var n := int(14 + s.z * 30.0)
		var col := Color(0.45, 0.85, 1.0).lerp(Color(0.72, 0.5, 1.0), s.x)
		var thick := 2.0 if s.z > 0.6 else 1.0
		for k in n:
			outside.draw_rect(Rect2(cell(at) + Vector2(k * 2, -k) * p, Vector2(2, thick) * p), Color(col, (0.25 + 0.75 * s.z) * (1.0 - float(k) / n)))

func draw_outside_front() -> void:
	if phase == CRUISE:
		var u := t / CRUISE_END
		var at := Vector2(size.x * lerpf(-0.05, 0.62, 1.0 - pow(1.0 - u, 1.6)), size.y * (0.42 + 0.008 * sin(t * 1.3)))
		outside_front.draw_set_transform(cell(at), 0.0, Vector2(p, p) * 0.75)
		for i in SIDE_MAINS.size():
			plume(SIDE_MAINS[i] + SIDE_C - SIDE_SHIP.get_size() / 2.0, Vector2.LEFT, 26.0 + 5.0 * sin(clock * 41.0 + i * 2.0), 7.0 if i == 0 else 5.0)
		outside_front.draw_texture(SIDE_SHIP, -SIDE_SHIP.get_size() / 2.0)
		outside_front.draw_set_transform(Vector2.ZERO)
		var bar := roundf(size.y * 0.1)
		outside_front.draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
		outside_front.draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
	elif t < W_TUNNEL:
		var into := (t - W_BRIDGE) / (W_TUNNEL - W_BRIDGE)
		var at2 := size / 2.0 + HEADING * size.y * (0.25 * smoothstep(0.0, 1.0, into) - 0.15 + 1.6 * pow(clampf((into - 0.8) / 0.2, 0.0, 1.0), 2.0))
		outside_front.draw_set_transform(cell(at2), 0.0, Vector2(p, p))
		for i in TOP_NOZZLES.size():
			plume(TOP_NOZZLES[i] - TOP_SHIP.get_size() / 2.0, -HEADING, 46.0 + 8.0 * sin(clock * 37.0 + i * 1.7), 9.0 if i >= 2 else 6.0)
		outside_front.draw_texture(TOP_SHIP, -TOP_SHIP.get_size() / 2.0)
		outside_front.draw_set_transform(Vector2.ZERO)

func plume(from: Vector2, dir: Vector2, length: float, w: float) -> void:
	for k in int(length):
		var f := k / length
		var s := roundf(w * (1.0 - f * 0.75))
		outside_front.draw_rect(Rect2((from + dir * k).round() - Vector2(s, s) / 2.0, Vector2(s, s)), Color(Color(0.95, 1.0, 1.0).lerp(THRUST, minf(f * 4.0, 1.0)).lerp(Color(0.3, 0.45, 1.0), f), 0.8 * (1.0 - f)))

func deck_button() -> Rect2:
	return Rect2(size.x - 218, 30, 190, 40)

func draw_words() -> void:
	if leaving: return
	if phase == MAP:
		if unlock_to == "":
			var b := deck_button()
			var over := b.has_point(get_viewport().get_mouse_position())
			var a := clampf(reveal * 3.0 - 2.0, 0.0, 1.0)
			words.draw_rect(b, Color(0.08, 0.16, 0.26, 0.95 * a) if over else Color(0.04, 0.08, 0.15, 0.82 * a))
			words.draw_rect(Rect2(b.position, Vector2(b.size.x, 2)), Color(HOLO, (1.0 if over else 0.6) * a))
			words.draw_rect(Rect2(b.position, Vector2(4, b.size.y)), Color(ORANGE, a))
			text(words, "C - CREW DECK", b.get_center() + Vector2(2, 7), 20, Color(PALE, a), true)
		return
	text(words, "ESC - SKIP", Vector2(size.x - 78.0, size.y - 12.0), 10, Color(1, 1, 1, 0.45))
