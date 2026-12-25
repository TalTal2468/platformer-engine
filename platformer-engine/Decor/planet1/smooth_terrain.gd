@tool
class_name SmoothTerrain extends Node2D
## Ground with curving hills instead of square tiles. Each segment is a run of ground: a list of points
## (in tiles: x = column, y = row, row 0 = start height, negative = higher) joined by a smooth curve.
## Between segments there is either a gap or a step; wherever one side is much lower, the higher side
## gets a cliff face drawn from the cliff edge tile. The grass and dirt come from the terrain atlas and follow the curve one
## pixel column at a time, so the pixel art stays crisp.

const T := 32.0

## Runs of ground. Each is a list of points in tiles, left to right; the first and last x are its edges.
@export var segments: Array[PackedVector2Array] = []:
	set(v): segments = v; dirty()
## Rectangles carved out of the ground (in tiles), e.g. a tunnel into a hill.
@export var holes: Array[Rect2] = []:
	set(v): holes = v; dirty()
## The ground goes down to this row.
@export var bottom_row := 19.0:
	set(v): bottom_row = v; dirty()
## Terrain atlas: row 0 grass, 5 second grass row, 1 dirt, 3 deep dirt; columns 0 and 1 are the two variants.
@export var atlas: Texture2D = preload("res://Assets/Planet1/terrain.png"):
	set(v): atlas = v; dirty()
## The cliff edge tile (64x64, a right-hand edge: grass on top, dirt below). Its right-hand columns make
## every cliff face, mirrored for faces turned left.
@export var cliff: Texture2D = preload("res://Assets/Planet1/cliff_edge.png"):
	set(v): cliff = v; dirty()
## Solid ground the player stands on (off for background scenery).
@export var solid := true:
	set(v): solid = v; dirty()
## Draw cliff faces at the ends of segments (off for a bit of ground that only rises out of other ground).
@export var cliff_faces := true:
	set(v): cliff_faces = v; dirty()

const CHUNK := 512                 # the picture is cut into strips this wide
const MARGIN := 24                 # and each strip overlaps its neighbours by this much
const GRASS_DEPTH := 64            # two tiles of grass
const BAND := 96                   # grass and the dirt row under it
const OUTLINE := Color8(40, 26, 22)

var _cache: Array = []             # per segment: {x0, x1, h: PackedFloat32Array (surface y per pixel column)}
var _dirt: Array = []              # variations of the cliff tile's dirt half (see dirt_variants)
var _built := false
var _pending := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rebuild()

func dirty() -> void:
	_cache.clear()
	if is_inside_tree() and not _pending:
		_pending = true
		rebuild.call_deferred()

# ---------------------------------------------------------------- the shape

## Surface y (pixels, in this node's space) at local x, or INF where there is no ground.
func height_at(x: float) -> float:
	compute()
	for s in _cache:
		if x >= s.x0 and x < s.x1:
			return s.h[int(x) - s.x0]
	return INF

func compute() -> void:
	if not _cache.is_empty() or segments.is_empty(): return
	for seg in segments:
		if seg.size() < 2: continue
		var x0 := int(roundf(seg[0].x * T))
		var x1 := int(roundf(seg[seg.size() - 1].x * T))
		var xs := PackedFloat32Array()
		var ys := PackedFloat32Array()
		for p in seg:
			xs.append(p.x * T)
			ys.append(p.y * T)
		var h := PackedFloat32Array()
		h.resize(x1 - x0)
		for i in x1 - x0:
			h[i] = roundf(monotone(xs, ys, x0 + i + 0.5))
		_cache.append({x0 = x0, x1 = x1, h = h})

## Smooth curve through the points that never overshoots them (flat stretches stay flat).
static func monotone(xs: PackedFloat32Array, ys: PackedFloat32Array, x: float) -> float:
	var n := xs.size()
	if x <= xs[0]: return ys[0]
	if x >= xs[n - 1]: return ys[n - 1]
	var d := PackedFloat32Array()
	for k in n - 1: d.append((ys[k + 1] - ys[k]) / maxf(xs[k + 1] - xs[k], 0.001))
	var m := PackedFloat32Array()
	m.resize(n)
	m[0] = d[0]
	m[n - 1] = d[n - 2]
	for k in range(1, n - 1): m[k] = 0.0 if d[k - 1] * d[k] <= 0.0 else (d[k - 1] + d[k]) / 2.0
	for k in n - 1:
		if d[k] == 0.0:
			m[k] = 0.0; m[k + 1] = 0.0
		else:
			var a := m[k] / d[k]
			var b := m[k + 1] / d[k]
			var s := a * a + b * b
			if s > 9.0:
				var sc := 3.0 / sqrt(s)
				m[k] = sc * a * d[k]; m[k + 1] = sc * b * d[k]
	var k := 0
	while x > xs[k + 1]: k += 1
	var hseg := xs[k + 1] - xs[k]
	var t := (x - xs[k]) / hseg
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * ys[k] + (t3 - 2 * t2 + t) * hseg * m[k] + (-2 * t3 + 3 * t2) * ys[k + 1] + (t3 - t2) * hseg * m[k + 1]

func in_hole(x: float, y: float) -> bool:
	for r in holes:
		if Rect2(r.position * T, r.size * T).has_point(Vector2(x, y)): return true
	return false

static func hash1(n: float) -> float: return fposmod(sin(n * 12.9898 + 4.1) * 43758.5453, 1.0)

## Wobbly value between 0 and 1 that changes smoothly along y, with a new bump every `step` pixels.
static func smooth_noise(y: float, step: float, sd: float) -> float:
	var k := floorf(y / step)
	var f := y / step - k
	return lerpf(hash1(k + sd), hash1(k + 1.0 + sd), f * f * (3.0 - 2.0 * f))

# ---------------------------------------------------------------- building the picture and the collision

func rebuild() -> void:
	_pending = false
	if not is_inside_tree(): return
	for c in get_children(true):
		if c.has_meta("terrain_part"): c.queue_free()
	_cache.clear()
	compute()
	if _cache.is_empty() or atlas == null: return
	var atlas_img := atlas.get_image()
	if atlas_img.is_compressed(): atlas_img.decompress()
	atlas_img.convert(Image.FORMAT_RGBA8)
	var cliff_img := rgba(cliff)
	_dirt = dirt_variants(cliff_img) if cliff_img else []
	# the band under the surface, for each of the two variants side by side: grass, second grass, dirt
	var band := Image.create(64, BAND, false, Image.FORMAT_RGBA8)
	for v in 2:
		band.blit_rect(atlas_img, Rect2i(v * 32, 0, 32, 32), Vector2i(v * 32, 0))
		band.blit_rect(atlas_img, Rect2i(v * 32, 5 * 32, 32, 32), Vector2i(v * 32, 32))
		band.blit_rect(atlas_img, Rect2i(v * 32, 32, 32, 32), Vector2i(v * 32, 64))
	var bottom := int(bottom_row * T)
	var lo := 1 << 30
	var hi := -(1 << 30)
	var top_y := 1 << 30
	for s in _cache:
		lo = mini(lo, s.x0); hi = maxi(hi, s.x1)
		for y in s.h: top_y = mini(top_y, int(y))
	var deep := Image.create(64, bottom - top_y + 32, false, Image.FORMAT_RGBA8)
	for y in range(0, deep.get_height(), 32):
		for v in 2: deep.blit_rect(atlas_img, Rect2i(v * 32, 3 * 32, 32, 32), Vector2i(v * 32, y))
	var cx := lo - posmod(lo, CHUNK)
	while cx < hi:
		build_chunk(cx, band, deep, cliff_img, bottom)
		cx += CHUNK
	if solid: build_collision(bottom)
	_built = true

func build_chunk(chunk_x: int, band: Image, deep: Image, cliff_img: Image, bottom: int) -> void:
	# each strip reaches MARGIN px into its neighbours, so lips and strands hanging past a cliff edge are never cut off
	var cx := chunk_x - MARGIN
	var right := chunk_x + CHUNK + MARGIN
	var top := 1 << 30
	for s in _cache:
		for x in range(maxi(cx, s.x0), mini(right, s.x1)): top = mini(top, int(s.h[x - s.x0]))
	if top == 1 << 30: return
	top -= 4
	var img := Image.create(right - cx, bottom - top, false, Image.FORMAT_RGBA8)
	for s in _cache:
		for x in range(maxi(cx, s.x0), mini(right, s.x1)):
			var sy := int(s.h[x - s.x0])
			var v := posmod(floori(x / T), 2) * 32 + posmod(x, 32)
			img.blit_rect(band, Rect2i(v, 0, 1, BAND), Vector2i(x - cx, sy - top))
			if bottom - sy - BAND > 0: img.blit_rect(deep, Rect2i(v, 0, 1, bottom - sy - BAND), Vector2i(x - cx, sy - top + BAND))
	if cliff_faces:
		for s in _cache: faces(img, s, cx, top, cliff_img)
	for r in holes:
		var hole_px := Rect2i(Rect2(r.position * T, r.size * T))
		hole_px.position -= Vector2i(cx, top)
		img.fill_rect(hole_px.intersection(Rect2i(Vector2i.ZERO, img.get_size())), Color(0, 0, 0, 0))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.centered = false
	sprite.use_parent_material = true      # (a material on the terrain, e.g. rock near the canyon, colours its strips)
	sprite.position = Vector2(cx, top)
	sprite.set_meta("terrain_part", true)
	add_child(sprite, false, Node.INTERNAL_MODE_FRONT)

## Cliff faces on the sides of a segment where the ground beside it is lower (or missing). They are drawn from
## the cliff tile: its right-hand columns give the ragged edge, the grass bulging over it and the grey stones in
## the dirt. Mirrored for faces turned left; its dirt half repeats down tall cliffs (some repeats flipped, so it
## doesn't look stamped).
func faces(img: Image, s: Dictionary, cx: int, top: int, cliff_img: Image) -> void:
	if cliff_img == null: return
	var cw := cliff_img.get_width()
	@warning_ignore("integer_division")
	var half := cliff_img.get_height() / 2                   # top half grass, bottom half dirt
	var bottom := top + img.get_height()
	for side: int in [-1, 1]:
		var edge_x: int = s.x0 if side == -1 else s.x1 - 1
		var outside: int = edge_x + side
		var my_y: float = s.h[edge_x - s.x0]
		var other := height_at(outside)
		if other != INF and other - my_y < 20.0: continue          # level with the neighbour: no cliff
		var face_end := int(other) if other != INF else bottom        # a drop into a gap goes all the way down
		var sd := float(edge_x) * 0.37
		# a cliff outside this strip: nothing to paint, so don't walk down its whole height
		if maxi(edge_x, edge_x - side * STRIP) < cx or mini(edge_x, edge_x - side * STRIP) >= cx + img.get_width(): continue
		for y in range(int(my_y), mini(face_end + 4, bottom)):
			var iy := y - top
			if iy < 0 or iy >= img.get_height(): continue
			var below_neighbour := other != INF and y > face_end - 3     # beside lower ground: no holes cut
			for e in STRIP + 1:
				var x: int = edge_x - side * e
				if x < s.x0 or x >= s.x1: break
				var ix := x - cx
				if ix < 0 or ix >= img.get_width(): continue
				var d := y - int(s.h[x - s.x0])
				if d < 0: continue
				if d < GRASS_DEPTH:
					# grass: keep the ground's own grass, cut to the tile's rounded, ragged edge
					var gc := cliff_img.get_pixel(cw - 1 - e, mini(d, half - 1))
					if gc.a < 0.5 and not below_neighbour: img.set_pixel(ix, iy, Color(0, 0, 0, 0))
					continue
				# dirt: the tile's own pixels near the edge (grey stones and all), blending into the ground's dirt
				var jag := int(smooth_noise(y, 14.0, sd) * 4.0)                # the edge wanders by up to 3 px
				var ee := e - jag
				if ee < 0:
					if not below_neighbour: img.set_pixel(ix, iy, Color(0, 0, 0, 0))
					continue
				var dd := d - GRASS_DEPTH
				@warning_ignore("integer_division")
				var block := dd / half
				var row := posmod(dd, half)
				if hash1(sd + block * 7.1) < 0.5: row = half - 1 - row       # every other repeat or so, flipped
				var c: Color = (_dirt[pick_dirt(hash1(sd + block * 3.7 + 0.5))] as Image).get_pixel(cw - 1 - ee, row)
				if c.a < 0.5:
					if not below_neighbour: img.set_pixel(ix, iy, Color(0, 0, 0, 0))
				elif ee < 20 or hash1(float(x * 31 + y)) < float(STRIP - ee) / float(STRIP - 20):
					img.set_pixel(ix, iy, c)
		overhang(img, edge_x, side, int(my_y), cx, top, sd)

const STRIP := 28                  # how far in from a cliff edge the cliff tile's dirt shows

## Grass, fern and root strands hanging down the face from under the grass at the top of a cliff.
func overhang(img: Image, edge_x: int, side: int, my_y: int, cx: int, top: int, sd: float) -> void:
	# hanging strands: grass and fern fronds, and a few roots, at different lengths
	var greens := [Color8(25, 146, 122), Color8(20, 112, 92), Color8(14, 92, 74)]
	var roots := [Color8(120, 70, 62), Color8(92, 54, 48)]
	for i in 9:
		var off := int(hash1(sd + i * 3.1) * 7.0) + 1                     # from just under the grass edge, 1-7 px in
		var is_root := hash1(sd + i * 5.7) < 0.3
		var length := (8 if is_root else 12) + int(hash1(sd + i * 1.9) * (16.0 if is_root else 30.0))
		var x := edge_x + side * off
		var y0 := my_y + GRASS_DEPTH - 3 - int(hash1(sd + i * 4.3) * 6.0)
		for j in length:
			if j > 0 and hash1(sd + i * 7.3 + j) < 0.18: x += side if hash1(sd + j) < 0.5 else -side   # wiggle
			var t := float(j) / length
			var c: Color = roots[0 if t < 0.6 else 1] if is_root else greens[0 if t < 0.35 else (1 if t < 0.75 else 2)]
			px(img, x, y0 + j, cx, top, c)
			if not is_root and t < 0.7: px(img, x + side, y0 + j, cx, top, greens[2])   # two pixels thick near the top
			if not is_root and j % 3 == 2 and t < 0.9:
				px(img, x - 1, y0 + j, cx, top, greens[0]); px(img, x + 2, y0 + j - 1, cx, top, greens[1])   # little leaves

func px(img: Image, x: int, y: int, cx: int, top: int, c: Color) -> void:
	var ix := x - cx
	var iy := y - top
	if ix >= 0 and ix < img.get_width() and iy >= 0 and iy < img.get_height(): img.set_pixel(ix, iy, c)

## Which dirt variation a stretch of cliff gets: mostly plain or with a few small stones, sometimes the tile as drawn.
func pick_dirt(h: float) -> int:
	if h < 0.35: return 1          # no stones
	if h < 0.65: return 2          # a few small stones
	if h < 0.82: return 0          # the tile as drawn
	return 3                       # just its biggest stone

## Variations of the cliff tile's dirt half (its bottom 32 rows), so tall cliffs don't repeat one pattern:
## 0 as drawn, 1 with the embedded grey stones taken out, 2 with only a few small pebbles, 3 with only the biggest stone.
## A stone taken out is filled with the dirt beside it in the same row, so the dirt's stripes carry on through.
func dirt_variants(tile: Image) -> Array:
	var w := tile.get_width()
	@warning_ignore("integer_division")
	var half := tile.get_height() / 2
	var src := tile.get_region(Rect2i(0, half, w, half))
	for y in 4:                                   # grass hanging into the dirt's top rows: dirt there instead, as
		for x in w:                               # it repeats down tall cliffs
			var g := src.get_pixel(x, y)
			if g.a > 0.5 and g.g > g.r: src.set_pixel(x, y, src.get_pixel(x, y + 4))
	# find the stones: grey pixels, grouped into connected clusters
	var cluster := PackedInt32Array()
	cluster.resize(w * half)
	cluster.fill(-1)
	var sizes: Array[int] = []
	for y in half:
		for x in w:
			if cluster[y * w + x] != -1 or not is_stone(src.get_pixel(x, y)): continue
			var id := sizes.size()
			sizes.append(0)
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			cluster[y * w + x] = id
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				sizes[id] += 1
				for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := p + n
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= half or cluster[q.y * w + q.x] != -1: continue
					if not is_stone(src.get_pixel(q.x, q.y)): continue
					cluster[q.y * w + q.x] = id
					todo.append(q)
	var biggest := -1
	for i in sizes.size():
		if biggest == -1 or sizes[i] > sizes[biggest]: biggest = i
	var plain := src.duplicate() as Image
	for y in half:
		for x in w:
			if cluster[y * w + x] == -1: continue
			var k := x - 1
			while k > 0 and (cluster[y * w + k] != -1 or src.get_pixel(k, y).a < 0.5): k -= 1
			plain.set_pixel(x, y, src.get_pixel(maxi(k, 0), y))
	var pebbles := plain.duplicate() as Image
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 3:                                                  # a few 2-3 px pebbles near the edge
		var bx := r.randi_range(w - 26, w - 10)
		var py := r.randi_range(3, half - 4)
		var pw := r.randi_range(2, 3)
		for dx in pw:
			if pebbles.get_pixel(bx + dx, py).a < 0.5 or pebbles.get_pixel(bx + dx, py + 1).a < 0.5: continue
			pebbles.set_pixel(bx + dx, py, Color8(149, 152, 151))
			pebbles.set_pixel(bx + dx, py + 1, Color8(117, 131, 128))
	var big := plain.duplicate() as Image
	for y in half:
		for x in w:
			if biggest != -1 and cluster[y * w + x] == biggest: big.set_pixel(x, y, src.get_pixel(x, y))
	return [src, plain, pebbles, big]

func is_stone(c: Color) -> bool:
	return c.a > 0.5 and c.s < 0.16 and c.v > 0.4

func rgba(tex: Texture2D) -> Image:
	if tex == null: return null
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img

func build_collision(bottom: int) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 255
	body.collision_mask = 255
	body.set_meta("terrain_part", true)
	add_child(body, false, Node.INTERNAL_MODE_FRONT)
	for s in _cache:
		var poly := PackedVector2Array()
		var x: int = s.x0
		while x < s.x1:
			poly.append(Vector2(x, s.h[x - s.x0]))
			x += 8
		poly.append(Vector2(s.x1, s.h[s.x1 - 1 - s.x0]))
		poly.append(Vector2(s.x1, bottom))
		poly.append(Vector2(s.x0, bottom))
		var outer_cw := Geometry2D.is_polygon_clockwise(poly)
		var parts := [poly]
		for r in holes:
			var hole := PackedVector2Array([r.position * T, Vector2(r.end.x, r.position.y) * T, r.end * T, Vector2(r.position.x, r.end.y) * T])
			var next := []
			for p in parts: next.append_array(Geometry2D.clip_polygons(p, hole))
			parts = next
		for p in parts:
			if Geometry2D.is_polygon_clockwise(p) != outer_cw: continue   # the outline of a hole inside: skip
			var shape := CollisionPolygon2D.new()
			shape.polygon = p
			body.add_child(shape)

## Wears a ragged opening into the ground while the game runs (water eroding a cliff, say): the picture loses the
## pixels inside `outline` (a polygon, in this node's pixels), with a dark rim of shadow round the edge, and when
## `rect` (in tiles) has a size, the collision loses it too. Only the strips it touches are redrawn.
func carve(outline: PackedVector2Array, rect := Rect2()) -> void:
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline: box = box.expand(p)
	box = box.grow(4.0)
	for c in get_children(true):
		var spr := c as Sprite2D
		if spr == null or not spr.has_meta("terrain_part"): continue
		var area := Rect2(spr.position, spr.texture.get_size())
		if not area.intersects(box): continue
		var img := spr.texture.get_image()
		var part := Rect2i(box.intersection(area))
		part.position -= Vector2i(spr.position)
		var cut := {}
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				if Geometry2D.is_point_in_polygon(spr.position + Vector2(x + 0.5, y + 0.5), outline):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					cut[Vector2i(x, y)] = true
		# the shadowed rim: earth next to the opening is darker, more so right at the edge
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				if cut.has(Vector2i(x, y)): continue
				var c2 := img.get_pixel(x, y)
				if c2.a < 0.5: continue
				var near := 9
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
					if cut.has(Vector2i(x, y) + d): near = mini(near, absi(d.x) + absi(d.y))
				if near < 9: img.set_pixel(x, y, c2.darkened(0.55 if near == 1 else (0.35 if near == 2 else 0.18)))
		(spr.texture as ImageTexture).update(img)
	if rect.has_area():
		holes.append(rect)                    # (append, not assign: assigning would redraw everything)
		for c in get_children(true):
			if c is StaticBody2D and c.has_meta("terrain_part"): c.free()
		if solid: build_collision(int(bottom_row * T))
