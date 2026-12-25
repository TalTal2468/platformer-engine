class_name Rain extends Node2D
## Rain that comes and goes: dry spells and showers of random length, fading in and out. While it rains the
## view dims, the clouds turn dark and stormy, streaks fall (rain.gdshader), drops splash on the ground and ripple
## on the water, and the trees sway harder. Put one anywhere in the level; it covers whatever the camera sees.

## The ground the drops splash on.
@export var terrain: NodePath
## Water surfaces (world pixels: x, y of the surface, width; height unused). Drops there make ripples.
@export var pools: Array[Rect2] = []
## How long a dry spell lasts, in seconds (shortest, longest).
@export var dry_seconds := Vector2(50.0, 110.0)
## How long a shower lasts, in seconds (shortest, longest).
@export var rain_seconds := Vector2(25.0, 55.0)
## Seconds to fade in or out.
@export var fade_seconds := 6.0
## How heavy the heaviest shower is (0-1).
@export var max_intensity := 1.0
## Start in a shower (for testing it).
@export var start_raining := false
## The cloud layer, which turns dark; a layer of heavy storm clouds, which fades in; and the sky, which turns grey.
@export var clouds: NodePath
@export var storm: NodePath
@export var sky: NodePath

const SPLASH_COLOR := Color(0.82, 0.9, 0.95, 0.75)

var intensity := 0.0
var target := 0.0
var timer := 0.0
var rect: ColorRect
var mat: ShaderMaterial
var ground: SmoothTerrain
var splashes: Array = []        # [position, age, on water]
var to_spawn := 0.0
var rng := RandomNumberGenerator.new()
var sky_mat: ShaderMaterial
var sky_top := Color.WHITE
var sky_horizon := Color.WHITE
var next_strength := 0.0          # the least the next shower will be (rain_soon)
var held := false                 # a storm that never ends (hold)
var sky_flash := 0.0               # lightning lighting up the clouds and sky for a moment (0..1)
const STORM_TOP := Color(0.24, 0.29, 0.35)
const STORM_HORIZON := Color(0.5, 0.56, 0.58)
const DARK_CLOUD := Color(0.42, 0.45, 0.52)

func _ready() -> void:
	z_index = 20
	z_as_relative = false
	rng.randomize()
	mat = ShaderMaterial.new()
	mat.shader = load("res://Decor/planet1/rain.gdshader")
	rect = ColorRect.new()
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	add_child(rect, false, Node.INTERNAL_MODE_FRONT)
	ground = get_node_or_null(terrain) as SmoothTerrain
	var s := get_node_or_null(sky) as CanvasItem
	if s and s.material is ShaderMaterial:
		sky_mat = s.material
		sky_top = shader_color("top_color")
		sky_horizon = shader_color("horizon_color")
	if start_raining:
		target = rng.randf_range(0.6, 1.0) * max_intensity
		intensity = target
		timer = rng.randf_range(rain_seconds.x, rain_seconds.y)
	else:
		timer = rng.randf_range(dry_seconds.x, dry_seconds.y) * 0.4   # the first shower comes a bit sooner

func _exit_tree() -> void:
	SwayTree.storm = 0.0
	if sky_mat:                                        # the sky material is shared: put it back
		sky_mat.set_shader_parameter("top_color", sky_top)
		sky_mat.set_shader_parameter("horizon_color", sky_horizon)

func _process(delta: float) -> void:
	if not held: timer -= delta
	if timer <= 0.0 and not held:
		if target > 0.0:
			target = 0.0
			timer = rng.randf_range(dry_seconds.x, dry_seconds.y)
		else:
			target = maxf(rng.randf_range(0.55, 1.0) * max_intensity, next_strength)
			next_strength = 0.0
			timer = rng.randf_range(rain_seconds.x, rain_seconds.y)
	intensity = move_toward(intensity, target, delta / fade_seconds)
	sky_flash = move_toward(sky_flash, 0.0, delta * 3.5)
	SwayTree.storm = intensity
	darken_sky()

	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	rect.visible = intensity > 0.005
	if rect.visible:
		rect.position = (view.position - global_position).floor() - Vector2(2, 2)
		rect.size = view.size.ceil() + Vector2(4, 4)
		mat.set_shader_parameter("intensity", minf(intensity, 1.05))   # a held storm is darker, not denser
		mat.set_shader_parameter("origin", global_position + rect.position)
		mat.set_shader_parameter("size", rect.size)
	update_splashes(delta, view)

## Makes it rain within this many seconds, at least this hard (or harder, if it is already raining).
func rain_soon(seconds: float, strength := 0.8) -> void:
	if target > 0.0:
		target = maxf(target, strength)
		timer = maxf(timer, 20.0)
	else:
		timer = minf(timer, seconds)
		next_strength = strength

## Rain from now on, never stopping, this hard (over 1 is a storm heavier than any shower).
func hold(strength: float, fade := 4.0) -> void:
	held = true
	target = strength
	fade_seconds = fade

## A colour on the sky: the one set on its material, else the shader's own default.
func shader_color(param: String) -> Color:
	var v = sky_mat.get_shader_parameter(param)
	if v == null: v = RenderingServer.shader_get_parameter_default(sky_mat.shader.get_rid(), param)
	return v if v is Color else Color.WHITE

## Clouds darken, storm clouds roll in and the sky greys, all with the rain's strength; past 1 (a held storm)
## everything goes darker still.
func darken_sky() -> void:
	var k := minf(intensity, 1.0)
	var fury := clampf(intensity - 1.0, 0.0, 1.0)
	var c := get_node_or_null(clouds) as CanvasItem
	var lit := sky_flash * (0.6 if sky_flash < 0.7 or fmod(sky_flash * 10.0, 2.0) < 1.0 else 0.25)   # a flicker
	if c: c.modulate = Color.WHITE.lerp(DARK_CLOUD, k).darkened(fury).lightened(lit)
	var st := get_node_or_null(storm) as CanvasItem
	if st:
		st.modulate = Color(1, 1, 1, k).darkened(fury * 0.9).lightened(lit)
		st.visible = intensity > 0.005
	if sky_mat:
		sky_mat.set_shader_parameter("top_color", sky_top.lerp(STORM_TOP, k).darkened(fury * 1.2).lightened(lit * 0.5))
		sky_mat.set_shader_parameter("horizon_color", sky_horizon.lerp(STORM_HORIZON, k).darkened(fury).lightened(lit * 0.7))

## Drops landing in view: little crowns on the ground, widening rings on the water.
func update_splashes(delta: float, view: Rect2) -> void:
	for s in splashes: s[1] += delta
	splashes = splashes.filter(func(s: Array) -> bool: return s[1] < (0.45 if s[2] else 0.24))
	if intensity > 0.05:
		to_spawn += delta * intensity * 70.0 * view.size.x / 1000.0
		while to_spawn >= 1.0:
			to_spawn -= 1.0
			var x := rng.randf_range(view.position.x, view.end.x)
			var y := INF
			var water := false
			for p in pools:
				if x >= p.position.x and x < p.end.x: y = p.position.y; water = true
			if not water and ground:
				y = ground.height_at(x - ground.global_position.x) + ground.global_position.y
			if y == INF or y < view.position.y or y > view.end.y: continue
			splashes.append([Vector2(roundf(x / 2.0) * 2.0, y) - global_position, 0.0, water])
	queue_redraw()

func _draw() -> void:
	for s in splashes:
		var p: Vector2 = s[0]
		var age: float = s[1]
		if s[2]:
			var w := 2.0 + age * 22.0
			var c := Color(SPLASH_COLOR, SPLASH_COLOR.a * (1.0 - age / 0.45))
			draw_rect(Rect2(p.x - w, p.y, 2, 2), c)
			draw_rect(Rect2(p.x + w - 2, p.y, 2, 2), c)
		elif age < 0.08:
			draw_rect(Rect2(p.x, p.y - 2, 2, 2), SPLASH_COLOR)
		elif age < 0.16:
			draw_rect(Rect2(p.x - 3, p.y - 5, 2, 2), SPLASH_COLOR)
			draw_rect(Rect2(p.x + 3, p.y - 5, 2, 2), SPLASH_COLOR)
		else:
			draw_rect(Rect2(p.x - 5, p.y - 3, 2, 2), SPLASH_COLOR)
			draw_rect(Rect2(p.x + 5, p.y - 3, 2, 2), SPLASH_COLOR)

## Ends a held storm: the rain eases off over this many seconds, and the weather goes back to coming and going.
func release(fade := 5.0) -> void:
	held = false
	target = 0.0
	fade_seconds = fade
	timer = rng.randf_range(dry_seconds.x, dry_seconds.y)
