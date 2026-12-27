class_name SkyRoad extends Node2D
## A road in the air over Retrania: lanes of hover cars that drive the way cars do. Each keeps its distance from the one
## in front, brakes when that one brakes (its tail lights flare), pulls away again, and waits in line at a red gate.
## The top lane of each pair runs left, the lower one right. Tune it in the Inspector.

const CARS := preload("res://Assets/earth/city/cars.png")
const CELL := Vector2(52, 22)
## half length of each of the 12 cars, art px
const HALF := [17, 17, 17, 17, 17, 18, 24, 17, 18, 24, 11, 18]
const MIX := [0, 0, 1, 2, 2, 3, 3, 4, 4, 4, 5, 6, 7, 8, 9, 10, 10, 11]      # what is on the road, how often

@export var from_x := -2600.0
@export var to_x := 4400.0
@export var lanes := 2
@export var lane_gap := 46.0
@export var cars := 13                 # in each lane
@export var speed := 230.0             # what they like to do, px a second
@export var size := 2.0                # screen px of an art px
@export var gates: Array[float] = []    # where traffic is held now and then (x)
@export var shade := Color.WHITE        # the haze it is seen through
@export var markers := true

class Car:
	var x := 0.0          # along its lane, always growing the way it drives
	var v := 0.0
	var a := 0.0
	var like := 1.0       # how fast this driver drives
	var kind := 0
	var tip := 0.0
	var brake := 0.0
	var ride := 0.0

var road: Array = []                   # lane -> its cars, the first one ahead
var clock := 0.0
var glow: Node2D
var length := 1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	length = to_x - from_x
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.y) + 5
	for l in lanes:
		var lane: Array[Car] = []
		for i in cars:
			var c := Car.new()
			c.x = length - i * length / cars - rng.randf_range(0.0, 0.4) * length / cars
			c.like = rng.randf_range(0.8, 1.2)
			c.v = speed * c.like
			c.kind = MIX[rng.randi() % MIX.size()]
			if c.kind in [6, 9]: c.like *= 0.82
			if c.kind == 8: c.like *= 1.25
			c.ride = rng.randf() * TAU
			lane.append(c)
		road.append(lane)
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

func half(c: Car) -> float: return HALF[c.kind] * size

## Red now? The gates take turns.
func red(i: int) -> bool: return fposmod(clock + i * 7.3, 19.0) < 5.5

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	clock += delta
	for l in road.size():
		var lane: Array = road[l]
		for i in lane.size():
			var c: Car = lane[i]
			var ahead: Car = lane[(i - 1 + lane.size()) % lane.size()]
			var room := fposmod(ahead.x - c.x, length) - half(ahead) - half(c)
			var dv := c.v - ahead.v
			for g in gates.size():
				if not red(g): continue
				var gx := gates[g] - from_x if l % 2 == 0 else to_x - gates[g]
				var d := gx - 30.0 - c.x - half(c)
				if d > -4.0 and d < room and d > c.v * c.v / 700.0:                # (too late to stop: through it goes)
					room = d
					dv = c.v
			# the driver: up to the speed they like, but never so near that they couldn't stop
			var want := 16.0 * size + maxf(0.0, c.v * 0.75 + c.v * dv / (2.0 * sqrt(170.0 * 240.0)))
			var pull := 170.0 * (1.0 - pow(c.v / (speed * c.like), 4.0) - pow(want / maxf(room, 1.0), 2.0))
			c.a = clampf(pull, -520.0, 170.0)
			c.v = maxf(c.v + c.a * delta, 0.0)
			c.x = fposmod(c.x + c.v * delta, length)
			c.brake = move_toward(c.brake, 1.0 if c.a < -45.0 or c.v < 6.0 else 0.0, delta * 7.0)
			c.tip = lerpf(c.tip, clampf(-c.a / 2600.0, -0.07, 0.12), 1.0 - exp(-6.0 * delta))
	queue_redraw()
	glow.queue_redraw()

## What the camera sees of this road, as x (only that is drawn).
func seen() -> Vector2:
	var t := get_global_transform_with_canvas().affine_inverse()
	return Vector2((t * Vector2.ZERO).x - 200.0, (t * get_viewport_rect().size).x + 200.0)

func spot(l: int, c: Car) -> Vector2:
	return Vector2(from_x + c.x if l % 2 == 0 else to_x - c.x, -l * lane_gap + roundf(sin(clock * 1.7 + c.ride) * 1.2) * 2.0)

func _draw() -> void:
	var view := seen()
	if markers:
		for l in lanes:                                        # the lane itself: lights hung in the air, running with the traffic
			var y := -l * lane_gap + 15.0 * size
			for i in range(maxi(int((view.x - from_x) / 120.0), 0), mini(int((view.y - from_x) / 120.0), int(length / 120.0))):
				var x := from_x + i * 120.0
				var lit := fposmod((i if l % 2 == 0 else -i) * 0.17 - clock * 0.9, 1.0)
				draw_rect(Rect2(x, y, 9.0 * size, size), Color(0.35, 0.9, 1.0, 0.16 + 0.5 * lit * lit) * shade)
	for g in gates.size():
		var c := Color(1.0, 0.22, 0.25) if red(g) else Color(0.25, 1.0, 0.6)
		var top := -(lanes - 1) * lane_gap - 20.0 * size
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(gates[g] + side * 5.0 * size - size, top, 2.0 * size, 38.0 * size + (lanes - 1) * lane_gap), Color8(58, 64, 104) * shade)
		draw_rect(Rect2(gates[g] - 8.0 * size, top - 4.0 * size, 16.0 * size, 5.0 * size), Color8(38, 42, 76) * shade)
		draw_rect(Rect2(gates[g] - 6.0 * size, top - 3.0 * size, 12.0 * size, 3.0 * size), c * shade)
	for l in road.size():
		for c: Car in road[l]:
			var way := 1.0 if l % 2 == 0 else -1.0
			var at := spot(l, c)
			if at.x < view.x or at.x > view.y: continue
			draw_set_transform(at, c.tip * way, Vector2(size * way, size))
			draw_texture_rect_region(CARS, Rect2(-CELL / 2.0, CELL), Rect2(Vector2(c.kind * CELL.x, 0), CELL), shade)
	draw_set_transform(Vector2.ZERO)

## All the light on the road comes out of one small picture (a white patch, a soft disc, a headlamp's beam), so that a
## whole road of it is drawn in one go.
static var lamp: ImageTexture
const DOT := Rect2(2, 2, 4, 4)
const DISC := Rect2(8, 0, 32, 32)
const BEAM := Rect2(0, 32, 60, 24)

static func lamps() -> ImageTexture:
	if lamp: return lamp
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	img.fill_rect(Rect2i(0, 0, 8, 8), Color.WHITE)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(8 + x, y, Color(1, 1, 1, floorf(clampf(1.0 - d, 0.0, 1.0) * 4.0) / 4.0))
	for x in 60:
		for y in 24:
			var spread := 2.0 + x * 0.15
			if absf(y - 10.0 - x * 0.03) <= spread: img.set_pixel(x, 32 + y, Color(1, 1, 1, pow(1.0 - x / 60.0, 1.3)))
	lamp = ImageTexture.create_from_image(img)
	return lamp

func spark(r: Rect2, c: Color, kind := DOT) -> void:
	glow.draw_texture_rect_region(lamp, r, kind, c * shade)

func halo(at: Vector2, r: float, c: Color) -> void:
	spark(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), c, DISC)

func draw_glow() -> void:
	lamps()
	var view := seen()
	for g in gates.size(): halo(Vector2(gates[g], -(lanes - 1) * lane_gap - 22.0 * size), 26.0 * size, Color(1.0, 0.2, 0.25, 0.5) if red(g) else Color(0.2, 1.0, 0.6, 0.35))
	var close := size > 1.5
	for l in road.size():
		var way := 1.0 if l % 2 == 0 else -1.0
		for c: Car in road[l]:
			var at := spot(l, c)
			if at.x < view.x or at.x > view.y: continue
			var h: float = HALF[c.kind]
			glow.draw_set_transform(at, c.tip * way, Vector2(size * way, size))
			spark(Rect2(h, -7.0, 60.0, 24.0), Color(1.0, 0.95, 0.78, 0.2), BEAM)                       # headlamps, reaching out ahead
			spark(Rect2(h - 2.0, 2.0, 3.0, 2.0), Color(1.0, 0.96, 0.85, 0.95))
			spark(Rect2(-h - 1.0, 2.0, 3.0, 2.0), Color(1.0, 0.12, 0.16, 0.7 + 0.3 * c.brake))
			halo(Vector2(-h, 3.0), 6.0 + 7.0 * c.brake, Color(1.0, 0.1, 0.15, 0.35 + 0.4 * c.brake))      # and the tail lamps, flaring as it brakes
			spark(Rect2(-h * 0.75, 7.0, h * 1.5, 1.0), Color(0.3, 0.85, 1.0, 0.45))                     # the air it rides on
			if not close: continue
			spark(Rect2(-h * 0.6, 8.0, h * 1.2, 2.0), Color(0.3, 0.85, 1.0, 0.16))
			for k in int(c.v / 26.0): spark(Rect2(-h - 4.0 - k * 3.0, 3.0, 3.0, 1.0), Color(1.0, 0.25, 0.3, 0.35 * (1.0 - k * 26.0 / maxf(c.v, 1.0))))
			if c.kind == 7:
				var blue := fposmod(clock * 2.4, 1.0) < 0.5
				halo(Vector2(2.0 if blue else -3.0, -7.0), 9.0, Color(0.25, 0.45, 1.0, 0.8) if blue else Color(1.0, 0.2, 0.25, 0.7))
	glow.draw_set_transform(Vector2.ZERO)
