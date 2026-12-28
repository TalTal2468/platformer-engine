extends Node2D
## The deck is optional. All travel remains in the original star map.
## The ship cut open: deck.png is all that stands still (art pixels of 2, holes for the windows), deck_trim.png the
## painted stripes in greys. Drawn here: space outside, screens, drones, the archive, and what has been put on board.
const ART := preload("res://Ship/deck.png")
const TRIM := preload("res://Ship/deck_trim.png")
const ITEMS := preload("res://Ship/deck_items.png")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const NEBULA := preload("res://Ship/nebula.png")
const SPHERE := preload("res://Decor/planet1/planet_sphere.gdshader")
const CLOUDS := preload("res://Assets/Planet1/arcadia_clouds.png")
const NO_CLOUDS := preload("res://Ship/no_clouds.png")
const TOP := 240                                     # art pixels above the floor
const HOLO := Color(0.42, 0.86, 0.95)
const PALE := Color(0.88, 0.96, 1.0)
const DIM := Color(0.5, 0.62, 0.76)
const ORANGE := Color(1.0, 0.6, 0.3)
const GREEN := Color(0.45, 0.92, 0.6)
const INK := Color("0c0e18")
const GALAXY := preload("res://Ship/galaxy_soft.png")
const GLASS := Rect2(64, 76, 224, 126)               # the bridge's window: the same bridge as in the films, bridge.png, from (16, 60)
const HELM := 352.0                                  # where one stands to use the star map
const ALONG := 112.0                                 # how far the other rooms are along from where they are counted from
const SCREENS := [Rect2(503, 210, 20, 4), Rect2(523, 193, 22, 9), Rect2(761, 210, 18, 4), Rect2(999, 201, 12, 7)]
var clock := 0.0
var stars: Array[Vector3] = []
var space: Node2D
var globe: ColorRect
var map: Node2D
var worlds := {}                                     # planet id -> its globe on the map in the window
var ox := 0.0
var helm := false                                    # the cadet is at the console, back to us
var cover: ColorRect
var stones := {}                                   # the tablets' pictures, kept while they are drawn
var hum: AudioStreamPlayer

func _ready() -> void:
	Crew.changed.connect(queue_redraw)
	Upgrades.changed.connect(queue_redraw)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 800: stars.append(Vector3(r.randf(), r.randf(), pow(r.randf(), 2.0)))
	space = Node2D.new()
	space.z_index = -3
	space.draw.connect(draw_space)
	add_child(space)
	make_globe()
	make_map()
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	cover = ColorRect.new()
	cover.color = Color.BLACK
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	create_tween().tween_property(cover, "color:a", 0.0, 0.35)
	hum = Sfx.engine(self)
	if Crew.from_map: arrive()
	Crew.from_map = false

## The planet picked on the star map is out there, past the lounge.
func make_globe() -> void:
	var pl := StarSystem.find("earth" if Crew.map_pick == "system" else Crew.map_pick)
	globe = ColorRect.new()
	globe.z_index = -2
	globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SPHERE
	m.set_shader_parameter("surface", load(pl.map))
	m.set_shader_parameter("clouds", CLOUDS if pl.clouds else NO_CLOUDS)
	m.set_shader_parameter("atmosphere", pl.air)
	m.set_shader_parameter("pixels", 96.0)
	m.set_shader_parameter("air", 3.0)
	m.set_shader_parameter("room", 1.0 + 6.0 / 96.0)
	m.set_shader_parameter("sun", Vector3(-0.5, -0.6, 0.55))
	globe.material = m
	globe.size = Vector2(192, 192)
	globe.position = Vector2(806, -268)
	add_child(globe)

func _process(delta: float) -> void:
	clock += delta
	Sfx.engine_to(hum, 0.2, delta, -22.0)
	globe.material.set_shader_parameter("spin", clock * 0.05)
	space.queue_redraw()
	map.queue_redraw()
	queue_redraw()

func draw_space() -> void:
	space.draw_rect(Rect2(-1200, -1300, 4640, 2400), Color8(8, 10, 22))
	for i in 3: space.draw_texture_rect(NEBULA, Rect2(-300 + i * 1100, -560, 1100, 760), false, Color(1.5, 1.6, 1.8))
	for s in stars:                                  # going by, the near ones faster
		var at := Vector2(fposmod(s.x * 3200.0 - clock * (3.0 + 26.0 * s.z), 3200.0) - 480.0, -860.0 + s.y * 1400.0).snapped(Vector2(2, 2))
		space.draw_rect(Rect2(at, Vector2(4, 2) if s.z > 0.6 else Vector2(2, 2)), Color(PALE, 0.5 + 0.5 * s.z))

# ---- in art pixels, like the pictures
func rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2((x + ox) * 2.0, (y - TOP) * 2.0, w * 2.0, h * 2.0), c)

func item(at: Vector2, from: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(ITEMS, Rect2((at.x + ox) * 2.0, (at.y - TOP) * 2.0, from.size.x * 2.0, from.size.y * 2.0), from, tint)

func words(x: float, y: float, s: String, c: Color, centred := false, px := 10) -> void:
	var at := Vector2(x + ox, y - TOP) * 2.0
	if centred: at.x -= roundf(FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2.0)
	draw_string(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

func _draw() -> void:
	draw_texture_rect(ART, Rect2(0, -TOP * 2, ART.get_width() * 2, ART.get_height() * 2), false)
	draw_texture_rect(TRIM, Rect2(0, -TOP * 2, TRIM.get_width() * 2, TRIM.get_height() * 2), false, Crew.PALETTES[Crew.trim])
	draw_helm()
	ox = ALONG
	for s in SCREENS.size():
		var b: Rect2 = SCREENS[s]
		for i in int(b.size.x / 3.0):
			var h := roundf(1.0 + (b.size.y - 1.0) * (0.5 + 0.5 * sin(floorf(clock * 5.0) * 0.7 + i * 1.9 + s * 2.3)))
			rect(b.position.x + i * 3, b.end.y - h, 2, h, HOLO if (i + s) % 4 == 0 else Color("2f8ea6"))
	draw_shelf()
	draw_archive()
	draw_drones()
	draw_quarters()
	if Quests.done("shrimp"): draw_shrimps()
	ox = 0.0

# ---------------------------------------------------------------- the bridge
## The star map in the big window, as the films show it.
func make_map() -> void:
	map = Node2D.new()
	map.z_index = -1
	map.position = Vector2(GLASS.position.x, GLASS.position.y - TOP) * 2.0
	map.draw.connect(draw_map)
	add_child(map)
	for pl: Dictionary in StarSystem.PLANETS:
		var cells := maxf(9.0, roundf(pl.size * 252.0 * 1.5 / 2.0))
		var g := ColorRect.new()
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = SPHERE
		m.set_shader_parameter("surface", load(pl.map))
		m.set_shader_parameter("clouds", CLOUDS if pl.clouds else NO_CLOUDS)
		m.set_shader_parameter("atmosphere", pl.air)
		m.set_shader_parameter("pixels", cells)
		m.set_shader_parameter("air", 1.0)
		m.set_shader_parameter("room", 1.0 + 2.0 / cells)
		m.set_shader_parameter("locked", 0.0 if GameState.planet_unlocked(pl.id) else 1.0)
		var at := spot(pl)
		var d := (spot({}) - at).normalized()
		m.set_shader_parameter("sun", Vector3(0.7, -0.35, 0.6) if pl.id == "earth" else Vector3(d.x, d.y, 0.55))
		g.material = m
		g.size = Vector2(cells, cells) * 2.0
		g.position = ((at - g.size / 2.0) / 2.0).round() * 2.0
		map.add_child(g)
		worlds[pl.id] = g
	for behind: bool in [true, false]:                 # the giant's ring, behind it and in front
		var ring := Node2D.new()
		ring.draw.connect(draw_ring.bind(ring, behind))
		map.add_child(ring)
		if behind: map.move_child(ring, 0)

## Where a planet hangs in the window; nothing asked: the star.
func spot(pl: Dictionary) -> Vector2:
	var big := GLASS.size * 2.0
	if pl.is_empty(): return big * Vector2(0.6, 0.5)
	if pl.orbit == 0.0: return big * Vector2(0.11, 0.78)
	return big * Vector2(0.6, 0.5) + on_orbit(pl.orbit * 0.62, deg_to_rad(pl.angle))

func on_orbit(radius: float, angle: float) -> Vector2:
	return (Vector2(cos(angle), sin(angle) * 0.46) * radius * GLASS.size.y * 2.0).rotated(deg_to_rad(-9.0))

func draw_ring(ring: Node2D, behind: bool) -> void:
	for pl: Dictionary in StarSystem.PLANETS:
		if not pl.has("ring"): continue
		for band in 2:
			var rx: float = worlds[pl.id].size.x * (0.72 + band * 0.14)
			var col := Color(0.93, 0.83, 0.62) if GameState.planet_unlocked(pl.id) else Color(0.24, 0.34, 0.46)
			for i in int(rx * 2.4):
				var a := PI * i / (rx * 2.4) + (PI if behind else 0.0)
				ring.draw_rect(Rect2((spot(pl) + Vector2(cos(a) * rx, sin(a) * rx * 0.26).rotated(-0.32)).snapped(Vector2(2, 2)), Vector2(2, 2)), col.darkened(band * 0.25))

func draw_map() -> void:
	var big := GLASS.size * 2.0
	map.draw_rect(Rect2(Vector2.ZERO, big), Color8(8, 10, 22))
	map.draw_texture_rect_region(NEBULA, Rect2(Vector2.ZERO, big), Rect2(NEBULA.get_size() * 0.15, NEBULA.get_size() * 0.7), Color(1.3, 1.35, 1.5))
	for i in 120:
		var s := stars[i]
		var tw := 0.55 + 0.45 * sin(clock * (0.8 + s.z * 2.5) + s.x * 50.0)
		map.draw_rect(Rect2((Vector2(s.x, s.y) * (big - Vector2(4, 4))).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.85, 0.93, 1.0, (0.35 + 0.65 * s.z) * tw))
	map.draw_texture_rect(GALAXY, Rect2(Vector2(372, 6), Vector2(66, 66) * Vector2(1.0, float(GALAXY.get_height()) / GALAXY.get_width())), false, Color(0.8, 0.85, 1.0, 0.7))
	for x in range(22, int(big.x), 42): map.draw_rect(Rect2(x, 0, 2, big.y), Color(HOLO, 0.06))
	for y in range(18, int(big.y), 42): map.draw_rect(Rect2(0, y, big.x, 2), Color(HOLO, 0.06))
	var c := spot({})
	var from := {}
	for pl: Dictionary in StarSystem.PLANETS:
		(worlds[pl.id].material as ShaderMaterial).set_shader_parameter("spin", clock * 0.12 + pl.id.length())
		var open := GameState.planet_unlocked(pl.id)
		if pl.orbit > 0.0:
			var n := int(pl.orbit * 130.0)
			for i in n: map.draw_rect(Rect2((c + on_orbit(pl.orbit * 0.62, TAU * i / n)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(HOLO if open else DIM, 0.55 if open else 0.3))
		if not from.is_empty() and open:                                          # the course, as far as the story has come
			var a := spot(from)
			var b := spot(pl)
			var way := (b - a).normalized()
			a += way * (worlds[from.id].size.x / 2.0 + 4.0)
			b -= way * (worlds[pl.id].size.x / 2.0 + 4.0)
			var steps := int(a.distance_to(b) / 8.0)
			for i in steps: map.draw_rect(Rect2(a.lerp(b, float(i) / steps).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(GREEN if GameState.planets_done.has(pl.id) else ORANGE, 1.0 if posmod(i - int(clock * 12.0), 12) < 2 else 0.55))
		if open: from = pl
	for i in 3: Pix.disc(map, c, 34.0 - i * 6.0 + sin(clock * 1.7 + i), Color(1.0, 0.62, 0.25, 0.08 + i * 0.04), 2.0)
	for i in 14:
		var d := Vector2.from_angle(TAU * i / 14.0 + clock * 0.06)
		for k in 3: map.draw_rect(Rect2((c + d * (21.0 + (k + sin(clock * 2.0 + i * 1.9)) * 2.0)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(1.0, 0.75, 0.35, 0.6 - k * 0.15))
	Pix.disc(map, c, 16.0, Color(1.0, 0.66, 0.26), 2.0)
	Pix.disc(map, c, 13.0, Color(1.0, 0.8, 0.4), 2.0)
	Pix.disc(map, c - Vector2(2, 2), 9.0, Color(1.0, 0.92, 0.66), 2.0)

## The console: its lamps, the window's light on it, and the cadet standing at it.
func draw_helm() -> void:
	for i in 9:
		if fmod(clock * (0.7 + i * 0.13) + i * 0.37, 1.0) < 0.5: continue
		var x := 106.0 + (i * 3 % 8) * 5.0
		rect(16.0 + (x if i % 2 == 0 else 317.0 - x), 208 + i % 3 * 3, 3, 2, [ORANGE, HOLO, GREEN][i % 3])
	rect(16, 202, 320, 36, Color(HOLO, 0.05 + 0.015 * sin(clock * 1.3)))
	if helm:
		rect(166, 236, 20, 2, Color(0, 0, 0, 0.35))
		SuitArt.back(self, Vector2(164, 208 + roundf(sin(clock * 2.0) * 0.5 + 0.4) - TOP) * 2.0, 2.0, clock)

## Off the star map: from the window back into the room.
func arrive() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	p.camera.zoom = Vector2(2.5, 2.5)
	p.camera.offset = Vector2(HELM - p.position.x, -202)
	p.camera.reset_smoothing()
	create_tween().tween_property(p.camera, "offset", Vector2(0, -150), 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## To the star map: up to the console, and into the window, as in the films.
func take_helm() -> void:
	if helm: return
	helm = true
	Sfx.play(self, ShipSfx.blip(), -14.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	p.can_move = false
	p.velocity = Vector2.ZERO
	p.visible = false
	p.base_zoom = 2.6
	var tw := create_tween()
	tw.tween_property(p.camera, "offset", Vector2(HELM - p.position.x, -202), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(p.camera, "zoom", Vector2(2.6, 2.6), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(cover, "color:a", 1.0, 0.15)
	tw.tween_callback(func() -> void:
		Crew.from_deck = true
		get_tree().change_scene_to_file.call_deferred("res://Ship/ship.tscn"))

## Something from every city the bullet line has taken the cadet to.
func draw_shelf() -> void:
	for i in 5:
		if Crew.cities.has(i): item(Vector2(257 + i * 24, 152), Rect2(i * 24 + (1 if i == 2 else 0), 70, 24, 28))

func draw_archive() -> void:
	for s in 2:
		var planet: String = ["arcadia", "tritus"][s]
		var y := 94 + s * 45
		var rows := Crew.on_planet(planet)
		var all := Crew.found(planet)
		words(470, y - 3, StarSystem.find(planet).name, GREEN if s == 0 else HOLO)
		var n := "%d / %d" % [all, rows.size()]
		words(664 - FONT.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x / 2.0, y - 3, n, ORANGE if all == rows.size() else DIM)
		for i in rows.size():
			var x := 468 + i * 33
			if not Crew.archive.has(rows[i][0]):
				words(x + 17, y + 19, "?", Color("3a4163"), true, 20)
				continue
			rect(x + 5, y + 1, 23, 1, HOLO)
			if rows[i][3] is Rect2: item(Vector2(x + 3, y + 1), rows[i][3])
			else:                                     # a stone, standing in its slot
				if not stones.has(rows[i][0]): stones[rows[i][0]] = Crew.picture(rows[i])
				var tex: Texture2D = stones[rows[i][0]]
				var part := Vector2(minf(tex.get_width(), 28.0), 27.0)
				draw_texture_rect_region(tex, Rect2((x + ox + 16.5 - part.x / 2.0) * 2.0, (y + 2 - TOP) * 2.0, part.x * 2.0, part.y * 2.0), Rect2(Vector2.ZERO, part))

## A bay for every drone, and the scout's. Whoever flies with the cadet is not at home.
func draw_drones() -> void:
	for i in 8:
		var at := Vector2(690 + (i % 4) * 51, 80 + (i / 4) * 51)
		var id: String = Field.DRONES[i] if i < Field.DRONES.size() else "scout"
		var out := id == "scout" or Field.active == id or Field.support == id
		var rank := Upgrades.get_level(id) if id != "scout" else 1
		if rank <= 0: words(at.x + 24.5, at.y + 22, "EMPTY", Color("3f4a6e"), true)
		elif out:
			words(at.x + 24.5, at.y + 18, "OUT WITH", HOLO, true)
			words(at.x + 24.5, at.y + 26, "YOU", HOLO, true)
		else:
			rect(at.x + 16, at.y + 34, 17, 1, PALE if sin(clock * 4.0 + i) > 0.0 else HOLO)
			DroneArt.paint(self, Vector2(at.x + ox + 24.5, at.y + 19 - TOP + roundf(sin(clock * 2.0 + i))) * 2.0, id, rank, clock + i)
		words(at.x + 24.5, at.y + 46, id.to_upper(), PALE if rank > 0 else DIM, true)
		if rank > 0 and id != "scout":
			for k in 3: rect(at.x + 4 + k * 3, at.y + 5, 2, 2, ORANGE if k < rank else Color("2f3553"))

## Ivo's three ratlia shrimp, on the crate by his desk (once they have been caught for him): a tank with kelp from home. They
## only light up when they feel safe, so now and then one of them does, and the glass with it.
func draw_shrimps() -> void:
	var at := Vector2(626, 197)
	rect(at.x - 1, at.y + 25, 42, 4, INK); rect(at.x, at.y + 25, 40, 3, Color("4a5378")); rect(at.x, at.y + 25, 40, 1, Color("7d89b4"))
	rect(at.x, at.y, 40, 26, INK); rect(at.x + 1, at.y + 3, 38, 22, Color("12384e"))
	for i in 4: rect(at.x + 1, at.y + 4 + i * 5, 38, 5, Color("1d5a70").lerp(Color("12384e"), i / 3.0))
	rect(at.x + 1, at.y + 3, 38, 1, Color("8fe0e6"))
	for i in 38: rect(at.x + 1 + i, at.y + 23 - int(1.5 + 1.3 * sin(i * 0.4)), 1, 2 + int(1.5 + 1.3 * sin(i * 0.4)), Color("c9a26a") if i % 5 else Color("a37c50"))
	for i in 5:                                       # kelp, moving a little
		var x: float = at.x + [4, 9, 21, 31, 35][i]
		for k in [11, 8, 14, 9, 13][i]: rect(x + roundf(sin(clock * 1.1 + k * 0.4 + i) * k * 0.12), at.y + 22 - k, 1 + int(k % 3 == 0), 1, Color("2f8a62") if k % 4 else Color("66c48a"))
	rect(at.x + 14, at.y + 19, 6, 4, Color("5a5f80")); rect(at.x + 15, at.y + 18, 4, 1, Color("8a90b4"))
	for i in 3: var u := fposmod(clock * 0.35 + i / 3.0, 1.0); rect(at.x + 26 + roundf(sin(clock * 3.0 + i)), at.y + 20 - u * 16, 1, 1, Color("bff4f4"))
	for i in 3:
		var t := clock * (0.32 + i * 0.09) + i * 2.3
		var safe := smoothstep(0.35, 0.9, sin(clock * 0.45 + i * 2.1))
		var p := Vector2(at.x + 20.0 + sin(t) * 11.0, at.y + [9, 13, 18][i] + roundf(sin(clock * 1.7 + i) * 1.2))
		var spot := Vector2(p.x + ox, p.y - TOP) * 2.0
		for k in 3: draw_rect(Rect2((spot - Vector2(12 - k * 3, 10 - k * 3)).snapped(Vector2(2, 2)), Vector2(24 - k * 6, 20 - k * 6)), Color(1.0, 0.72, 0.6, 0.13 * safe))
		draw_set_transform(spot.snapped(Vector2(2, 2)), 0.0, Vector2(-1.0 if cos(t) < 0.0 else 1.0, 1.0))
		draw_texture_rect_region(preload("res://Quests/quest_art.png"), Rect2(-10, -6, 20, 12), Rect2(80 + int(clock * 4.0 + i) % 2 * 20, 0, 20, 12), Color(0.8, 0.8, 0.9).lerp(Color(1.35, 1.25, 1.2), safe))
		draw_set_transform(Vector2.ZERO)
	rect(at.x - 1, at.y - 1, 42, 4, INK); rect(at.x, at.y, 40, 2, Color("5d6890")); rect(at.x + 14, at.y, 12, 1, HOLO)
	rect(at.x + 3, at.y + 5, 1, 12, Color(1, 1, 1, 0.35)); rect(at.x + 5, at.y + 5, 1, 6, Color(1, 1, 1, 0.2))
	for k in 3: draw_rect(Rect2((at.x + ox - 3 * k) * 2.0, (at.y - TOP - 2 * k) * 2.0, (40 + 6 * k) * 2.0, (26 + 4 * k) * 2.0), Color(0.4, 0.9, 0.95, 0.03))

func draw_quarters() -> void:
	if Crew.installed.get("garden", false): item(Vector2(1020, 178), Rect2(0, 0, 32, 62))
	if Crew.installed.get("nook", false):
		item(Vector2(1061, 178), Rect2(40, 0, 40, 62))
		item(Vector2(1062, 168), Rect2(84, 0, 37, 14))
	if Crew.installed.get("tank", false):
		for x in [1059, 1090]:
			rect(x, 136, 4, 8, INK)
			rect(x + 1, 136, 2, 7, Color("4a5378"))
		item(Vector2(1053, 100), Rect2(84, 20, 46, 36))
		for i in 3:                                   # little kelp fish
			var t := clock * (0.5 + i * 0.13) + i * 2.0
			var x := roundf(1075.0 + sin(t) * 13.0)
			var y: float = 109 + i * 5
			var way := 1.0 if cos(t) > 0.0 else -1.0
			rect(x - 2, y, 5, 2, [Color("ffb84e"), Color("9fb0c8"), Color("ff8fb4")][i])
			rect(x - 4 if way > 0.0 else x + 3, y - 1 + int(clock * 6.0 + i) % 2, 2, 2, [Color("d9713a"), Color("6a75a0"), Color("c0567a")][i])
			rect(x + 2 if way > 0.0 else x - 2, y, 1, 1, INK)
