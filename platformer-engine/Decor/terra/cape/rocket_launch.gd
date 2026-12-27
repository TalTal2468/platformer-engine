class_name RocketLaunch extends Node2D
## A rocket on its pad (this node: the middle of its foot, drawn in art pixels - scale the node). ignite() sends it off:
## smoke both ways, the climb, a trail that hangs in the wind for a while. Then the next one is rolled out.

const ROCKET := preload("res://Assets/earth/cape/rocket.png")
const PUFFS := preload("res://Assets/earth/cape/puffs.png")
const HOLD := 2.4                         # the engines burn this long before it moves
const GAP := 0.085                        # a puff every so often
const TRAIL_FOR := 34.0
const NEXT := 46.0                        # after this the next one comes along the crawler way
const ROLL := 16.0

@export var hall := -470.0                # where the next one comes from (art px)
@export var every := 95.0                 # one goes by itself this often (0: never)
@export var volume := -16.0

var t := -1.0                             # seconds since ignition; under 0: standing
var wait := 40.0
var light: Node2D

func _ready() -> void:
	add_to_group("rocket_launch")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	light = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = m
	light.draw.connect(draw_light)
	add_child(light)

func ready_to_go() -> bool: return t < 0.0

func ignite() -> bool:
	if t >= 0.0: return false
	t = 0.0
	if volume > -60.0: Sfx.play_part(self, "rocket_rumble", volume, 0.0, 14.0, 0.8, Sfx.nature_bus())
	return true

func _process(delta: float) -> void:
	if t >= 0.0:
		t += delta
		if t > NEXT + ROLL:
			t = -1.0
			wait = every
	elif every > 0.0 and not Letterbox.cutscene(self):
		wait -= delta
		if wait <= 0.0: ignite()
	queue_redraw()
	light.queue_redraw()

## Where it is, `s` seconds after ignition.
static func at(s: float) -> Vector2:
	var u := maxf(s - HOLD, 0.0)
	var h := 6.0 * pow(u, 2.25)
	return Vector2(pow(maxf(h - 200.0, 0.0), 1.18) * 0.09, -h)

static func lean(s: float) -> float: return (at(s + 0.05) - at(s)).angle() + PI / 2.0 if s > HOLD + 0.1 else 0.0

func puff(i: int, pos: Vector2, big: float, a: float) -> void:
	if a <= 0.01: return
	draw_texture_rect_region(PUFFS, Rect2((pos - Vector2(big, big) / 2.0).round(), Vector2(big, big).round()), Rect2((i % 4) * 40, 0, 40, 40), Color(1, 1, 1, a))

func _draw() -> void:
	if t < 0.0 or t > NEXT:                                   # standing there, or on its way out of the hall
		var x := 0.0 if t < 0.0 else roundf(lerpf(hall, 0.0, smoothstep(0.0, 1.0, (t - NEXT) / ROLL)))
		draw_texture(ROCKET, Vector2(x - 32.0, -196.0))
		if t < 0.0:                                            # it breathes: cold vapour off its side
			var s := Time.get_ticks_msec() / 1000.0
			for i in 5:
				var u := fposmod(s * 0.35 + i * 0.2, 1.0)
				puff(i, Vector2(-20.0 - u * 26.0, -96.0 + u * 22.0 + i), 4.0 + u * 12.0, 0.5 * (1.0 - u))
		return
	var fade := clampf((TRAIL_FOR - t) / 10.0, 0.0, 1.0)
	# the trail, oldest first
	var n := int(minf((t - HOLD) / GAP, 110.0))
	for i in n:
		var born := HOLD + i * GAP
		var age := t - born
		var from := at(born)
		if from.y < -1500.0: break
		var big := minf(11.0 + age * 5.0, 46.0) * (0.8 + 0.4 * fposmod(i * 0.37, 1.0))
		puff(i, from + Vector2(sin(i * 2.4) * minf(age * 2.0, 9.0) + age * age * 0.035 * (1.0 + sin(from.y * 0.01)), 10.0 + minf(age, 3.0) * 2.0), big, fade * 0.95)
	# off its foot, both ways
	for i in 64:
		var age := t - i * 0.075
		if age < 0.0: break
		var side := 1.0 if i % 2 else -1.0
		var out := (40.0 + 95.0 * fposmod(i * 0.618, 1.0)) * (1.0 - exp(-age * 0.75))
		puff(i, Vector2(side * out, -4.0 - 26.0 * fposmod(i * 0.29, 1.0) * (1.0 - exp(-age * 0.5))), minf(9.0 + age * 9.0, 44.0), fade)
	var pos := at(t)
	if pos.y > -2600.0:
		draw_set_transform(pos, lean(t))
		var on := minf(t * 1.5, 1.0)
		for q: Array in [[0.0, 1.0, 9.0], [-17.0, 1.3, 5.0], [17.0, 1.3, 5.0]]:              # the fire under it, in steps
			var long := (30.0 + 26.0 * clampf((t - HOLD) * 0.6, 0.0, 1.0)) * float(q[1]) * on * (0.88 + 0.12 * sin(t * 47.0 + float(q[0])))
			for k in 4: draw_rect(Rect2(roundf(float(q[0]) - float(q[2]) * (1.0 - k * 0.22) / 2.0), -6.0, roundf(float(q[2]) * (1.0 - k * 0.22)), roundf(long * (1.0 - k * 0.2))), [Color8(255, 120, 60), Color8(255, 176, 80), Color8(255, 230, 150), Color8(255, 255, 240)][k])
		draw_texture(ROCKET, Vector2(-32, -196))
		draw_set_transform(Vector2.ZERO)

func draw_light() -> void:
	if t < 0.0 or t > 16.0: return
	var k := minf(t * 1.2, 1.0) * clampf((16.0 - t) / 6.0, 0.0, 1.0) * (0.93 + 0.07 * sin(t * 39.0))
	var foot := at(t) + Vector2(0, 14).rotated(lean(t))
	for i in 5: Pix.disc(light, foot, 74.0 - i * 14.0, Color(1.0, 0.68, 0.36, 0.09 * k), 2.0)
