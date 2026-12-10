@tool
class_name PipeRun extends Node2D
## A pipe drawn along straight horizontal/vertical segments, with joints, paint bands
## and valve wheels. Edit `points` in the Inspector to route it; ends can tuck into walls.

@export var points := PackedVector2Array([Vector2.ZERO, Vector2(128, 0)]):
	set(v): points = v; queue_redraw()
## Positions (same space as points) where a valve wheel sits on the pipe.
@export var valves := PackedVector2Array():
	set(v): valves = v; queue_redraw()
## Thin electrical conduit instead of a full pipe.
@export var thin := false:
	set(v): thin = v; queue_redraw()
## Distance between paint bands along each segment.
@export var fitting_spacing := 192.0:
	set(v): fitting_spacing = v; queue_redraw()
@export var band_color := Color(0.56, 0.58, 0.62):
	set(v): band_color = v; queue_redraw()
@export var tint := Color.WHITE:
	set(v): tint = v; queue_redraw()
## Size of one texture pixel in the world (2 matches the player sprite).
@export var pixel_scale := 2.0:
	set(v): pixel_scale = maxf(v, 0.25); queue_redraw()

const TEX_DIR := "res://Decor/textures/"
var _tex := {}

func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load(TEX_DIR + n + ".png")
	return _tex[n]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	if points.size() < 2: return
	# draw in texture-pixel space so the art scales up crisply
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel_scale, pixel_scale))
	var pts := PackedVector2Array()
	for q in points: pts.append(q / pixel_scale)
	var spacing := fitting_spacing / pixel_scale
	var w := 6.0 if thin else 10.0
	var h_tex := tex("conduit_h" if thin else "pipe_h")
	var v_tex := tex("conduit_v" if thin else "pipe_v")
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		# overlap half a width into the corners so segments meet cleanly
		if absf(a.y - b.y) < 0.5:
			var x0 := minf(a.x, b.x) - w / 2.0
			var length := absf(a.x - b.x) + w
			draw_texture_rect(h_tex, Rect2(x0, a.y - w / 2.0, length, w), true, tint)
			if not thin: draw_fittings(Vector2(minf(a.x, b.x), a.y), Vector2(1, 0), absf(a.x - b.x), spacing)
		else:
			var y0 := minf(a.y, b.y) - w / 2.0
			var length := absf(a.y - b.y) + w
			draw_texture_rect(v_tex, Rect2(a.x - w / 2.0, y0, w, length), true, tint)
			if not thin: draw_fittings(Vector2(a.x, minf(a.y, b.y)), Vector2(0, 1), absf(a.y - b.y), spacing)
	if not thin:
		for p in pts: draw_centered(tex("pipe_joint"), p, tint)
	for v in valves: draw_centered(tex("valve"), v / pixel_scale, Color.WHITE)

func draw_fittings(start: Vector2, dir: Vector2, length: float, spacing: float) -> void:
	# flat style: just a painted band every `spacing`
	var d := spacing / 2.0
	while d < length - 16.0:
		if d > 16.0: draw_centered(tex("band_h" if dir.x > 0 else "band_v"), start + dir * d, band_color)
		d += spacing

func draw_centered(t: Texture2D, p: Vector2, color: Color) -> void:
	var s := t.get_size()
	draw_texture(t, (p - s / 2.0).floor(), color)
