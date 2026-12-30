class_name GroveKit extends RefCounted
## What everything in the grown wood shares: its pictures, its colours, and what it remembers.

const BOUGHS := preload("res://Assets/Planet1/tree_huge.png")
const SAP := Color(0.96, 0.74, 0.32)
const GLOW := Color(0.45, 0.98, 0.86)
const PALE := Color(0.86, 1.0, 0.94)
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")

static func solved(id: String) -> bool: return GameState.grove.get("solved", {}).has(id)

## Keeps `id` under `kind` ("solved", "seen") for good.
static func keep(kind: String, id: String) -> void:
	if not GameState.grove.has(kind): GameState.grove[kind] = {}
	GameState.grove[kind][id] = true
	Progress.touch()

## A bough of ARCADIA's big trees, growing from `at` to the right or the left.
static func bough(on: CanvasItem, at: Vector2, right := true, c := Color.WHITE) -> void:
	on.draw_texture_rect_region(BOUGHS, Rect2(at, Vector2(100, 92)) if right else Rect2(at - Vector2(100, 0), Vector2(100, 92)), Rect2(74, 88, 50, 46) if right else Rect2(0, 88, 50, 46), c)

static func chime(host: Node, db := -10.0, pitch := 1.0) -> void: Sfx.play_part(host, "start_chime", db, 0.0, 2.2, pitch)

## A line of roots (or light) between two places: it hangs a little, and is made of square pixels.
static func cord(on: CanvasItem, a: Vector2, b: Vector2, sag: float, c: Color, thick := 4.0, from := 0.0, to := 1.0) -> void:
	var n := maxi(int(a.distance_to(b) / 6.0), 2)
	for i in range(int(n * from), int(n * to) + 1):
		var u := float(i) / n
		var p := (a.lerp(b, u) + Vector2(3.0 * sin(u * 17.0 + a.x), sag * 4.0 * u * (1.0 - u))).snapped(Vector2(2, 2))
		on.draw_rect(Rect2(p - Vector2(thick, thick) / 2.0, Vector2(maxf(thick, 6.0), thick)), c)

static func text(on: CanvasItem, s: String, at: Vector2, c: Color, size := 10) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	on.draw_string(FONT, (at - Vector2(w / 2.0 - 1.0, -1)).round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.75 * c.a))
	on.draw_string(FONT, (at - Vector2(w / 2.0, 0)).round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

static func light() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m
