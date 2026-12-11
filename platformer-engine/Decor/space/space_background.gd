class_name SpaceBackground extends CanvasLayer
## Endless parallax space built from a star tile. Drop space_background.tscn into any level: it follows
## whatever camera is active, always fills the screen and never runs out.

## The star tile: one flat background colour with square stars on it. Swap or repaint it freely.
@export var texture: Texture2D
## Constant slow motion, in pixels per second, so space feels alive while standing still.
@export var drift_speed := Vector2(5.0, 1.5)
## How quickly the sky catches up with the camera. Evens out uneven camera steps; higher = tighter.
@export var follow_speed := 20.0
## Camera jumps longer than this (respawns) snap instead of sweeping across the sky.
@export var snap_distance := 500.0
## Draw space at this zoom instead of following the camera zoom (0 = follow the camera).
@export var fixed_zoom := 0.0
## Shortest and longest wait between shooting stars, in seconds. Set both to 0 for none.
@export var shooting_star_wait := Vector2(3.0, 8.0)

@onready var view: Node2D = $View
@onready var sky: ColorRect = $View/Sky
var mat: ShaderMaterial
var clock := 0.0
var drift := Vector2.ZERO
var follow := Vector2.INF
var comet_wait := 2.0
var comet_age := -1.0
var comet_life := 0.8
var comet_from := Vector2.ZERO
var comet_velocity := Vector2.ZERO

func _ready() -> void:
	process_priority = 1000   # after the player and camera have moved
	mat = sky.material
	read_star_tile()

## Finds the background colour and every star in the tile, and hands them to the shader.
func read_star_tile() -> void:
	var img := texture.get_image()
	if img.is_compressed(): img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var counts := {}
	for y in h:
		for x in w: counts[img.get_pixel(x, y)] = counts.get(img.get_pixel(x, y), 0) + 1
	var back: Color = img.get_pixel(0, 0)
	for c in counts:
		if counts[c] > counts[back]: back = c
	var star_color := Color.WHITE
	var stars: Array[Vector4] = []   # centre x, centre y, half size, random id
	var seen := {}
	for y in h:
		for x in w:
			if seen.has(Vector2i(x, y)) or img.get_pixel(x, y) == back: continue
			star_color = img.get_pixel(x, y)
			var area := Rect2i(x, y, 1, 1)
			var open: Array[Vector2i] = [Vector2i(x, y)]
			seen[open[0]] = true
			while not open.is_empty():
				var p: Vector2i = open.pop_back()
				area = area.expand(p).expand(p + Vector2i.ONE)
				for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q: Vector2i = p + step
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen.has(q) or img.get_pixelv(q) == back: continue
					seen[q] = true
					open.append(q)
			var mid := Vector2(area.position) + Vector2(area.size) / 2.0
			stars.append(Vector4(mid.x, mid.y, maxi(area.size.x, area.size.y) / 2.0, fposmod(stars.size() * 0.618034, 1.0)))
	var map := Image.create(w, h, false, Image.FORMAT_RGBAF)
	for y in h:
		for x in w:
			var best := Vector4(-99, -99, 0, 0)
			for s in stars:
				if Vector2(s.x - x - 0.5, s.y - y - 0.5).length_squared() < Vector2(best.x - x - 0.5, best.y - y - 0.5).length_squared(): best = s
			map.set_pixel(x, y, Color(best.x, best.y, best.z, best.w))
	mat.set_shader_parameter("star_map", ImageTexture.create_from_image(map))
	mat.set_shader_parameter("tile", float(w))
	mat.set_shader_parameter("space_color", Vector3(back.r, back.g, back.b))
	mat.set_shader_parameter("star_color", Vector3(star_color.r, star_color.g, star_color.b))

func _process(delta: float) -> void:
	clock += delta
	drift += drift_speed * delta
	var viewport := get_viewport()
	var screen := viewport.get_visible_rect().size
	var canvas := viewport.get_canvas_transform()
	var target := canvas.affine_inverse() * (screen / 2.0)
	if follow == Vector2.INF or follow.distance_to(target) > snap_distance: follow = target
	else: follow = follow.lerp(target, 1.0 - exp(-follow_speed * delta))

	var zoom := fixed_zoom if fixed_zoom > 0.0 else maxf(canvas.get_scale().x, 0.01)
	view.position = screen / 2.0
	view.rotation = canvas.get_rotation()
	view.scale = Vector2(zoom, zoom)
	# square big enough to fill the screen at any camera rotation
	var half := Vector2.ONE * (screen.length() / 2.0 / zoom + 4.0)
	sky.position = -half
	sky.size = half * 2.0
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("scroll", follow)
	mat.set_shader_parameter("drift", drift)
	mat.set_shader_parameter("clock", clock)
	update_shooting_star(delta, screen / zoom)

func update_shooting_star(delta: float, area: Vector2) -> void:
	if comet_age < 0.0:
		if shooting_star_wait == Vector2.ZERO: return
		comet_wait -= delta
		if comet_wait > 0.0: return
		comet_age = 0.0
		comet_life = randf_range(0.6, 1.0)
		var side := 1.0 if randf() < 0.5 else -1.0
		comet_velocity = Vector2(side, randf_range(0.35, 0.7)).normalized() * randf_range(420.0, 620.0)
		comet_from = Vector2(randf_range(-0.45, 0.45), randf_range(-0.5, 0.35)) * area - comet_velocity * comet_life / 2.0
		mat.set_shader_parameter("comet_dir", comet_velocity.normalized())
		mat.set_shader_parameter("comet_tail", randf_range(40.0, 80.0))
	comet_age += delta
	var t := comet_age / comet_life
	mat.set_shader_parameter("comet_head", comet_from + comet_velocity * comet_age)
	mat.set_shader_parameter("comet_light", sin(PI * minf(t, 1.0)))
	if t >= 1.0:
		comet_age = -1.0
		comet_wait = randf_range(shooting_star_wait.x, shooting_star_wait.y)
