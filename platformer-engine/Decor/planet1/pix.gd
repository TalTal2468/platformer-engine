class_name Pix
## Drawing in chunky pixels, to match the hand-made art: every shape snapped to a grid of `px` world pixels, edges
## stepped like pixel art, no smooth curves or thin hairlines.

const PX := 4.0

## A polygon's outline as pixel steps: each edge walked cell by cell, with a square corner at every step.
static func steps(pts: PackedVector2Array, px := PX) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	if n < 3: return pts
	for i in n:
		var a := (pts[i] / px).round()
		var b := (pts[(i + 1) % n] / px).round()
		var d := b - a
		var m := int(maxf(absf(d.x), absf(d.y)))
		var prev := a
		add_pt(out, a * px)
		for s in range(1, m + 1):
			var q := (a + d * float(s) / m).round()
			if q.x != prev.x and q.y != prev.y: add_pt(out, Vector2(q.x, prev.y) * px)
			add_pt(out, q * px)
			prev = q
	# drop points in the middle of straight runs
	var clean := PackedVector2Array()
	var k := out.size()
	for i in k:
		var p0 := out[(i - 1 + k) % k]
		var p1 := out[i]
		var p2 := out[(i + 1) % k]
		if (p0.x == p1.x and p1.x == p2.x) or (p0.y == p1.y and p1.y == p2.y): continue
		clean.append(p1)
	if clean.size() > 1 and clean[0] == clean[clean.size() - 1]: clean.remove_at(clean.size() - 1)
	return clean if clean.size() >= 3 else pts

static func add_pt(out: PackedVector2Array, p: Vector2) -> void:
	if out.is_empty() or out[out.size() - 1] != p: out.append(p)

static func snap(p: Vector2, px := PX) -> Vector2:
	return (p / px).floor() * px

## A filled circle, as rows of pixels.
static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color, px := PX) -> void:
	var cc := snap(c, px)
	var rr := maxf(roundf(r / px), 1.0)
	for j in range(-int(rr), int(rr) + 1):
		var half := floorf(sqrt(maxf(rr * rr - j * j, 0.0)) + 0.35)
		ci.draw_rect(Rect2(cc + Vector2(-half * px, j * px), Vector2((half * 2.0 + 1.0) * px, px)), col)

## A line of square pixels (2 px grid for hairlines, else 4).
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1.0, _aa := false) -> void:
	var px := 2.0 if w <= 2.0 else PX
	var s := maxf(roundf(w / px), 1.0) * px
	var d := b - a
	var m := int(maxf(absf(d.x), absf(d.y)) / px)
	var last := Vector2(INF, INF)
	for k in m + 1:
		var q := snap(a + d * (float(k) / maxf(m, 1)), px)
		if q == last: continue
		last = q
		ci.draw_rect(Rect2(q - Vector2(s, s) / 2.0, Vector2(s, s)), col)

static func path(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 1.0, _aa := false) -> void:
	for i in range(1, pts.size()): line(ci, pts[i - 1], pts[i], col, w)

static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, _n: int, col: Color, w := 1.0, _aa := false) -> void:
	var pts := PackedVector2Array()
	for k in 13: pts.append(c + Vector2.from_angle(lerpf(a0, a1, k / 12.0)) * r)
	path(ci, pts, col, w)

static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, _uvs := PackedVector2Array(), _tex: Texture2D = null) -> void:
	var s := steps(pts)
	if Geometry2D.triangulate_polygon(s).is_empty():
		if Geometry2D.triangulate_polygon(pts).is_empty(): return
		s = pts
	ci.draw_colored_polygon(s, col)
