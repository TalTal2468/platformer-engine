class_name OrreryRoom extends SecretRoom
## Behind a stretch of the storm canyon's far wall that isn't there (walk into it at the bottom): a passage up into a
## builders' room under the ruins, and in it an orrery: ARCADIA's sun, the planet, its moons, on stone arms. Turn it
## (F) and the arms swing round... and the sky outside turns with them: dawn, day, dusk, night (TimeOfDay). It's not a
## model of the sky. It's the controls.

@export var time_of_day: NodePath
@export var orrery := Vector2.ZERO
@export var reach := 120.0
@export_multiline var turn_line := "Night, day, night... and right back where it started. Only the dial outside really sets the time."

var tod: TimeOfDay
var prompt: WallSign
var angle := 0.0
var target := 0.0
var key_was_down := true
var turned := false

func setup() -> void:
	tod = get_node_or_null(time_of_day) as TimeOfDay
	prompt = MiningState.prompt(self, "F - TURN THE ORRERY", NodePath(), GLOW)

func tick(delta: float) -> void:
	angle = move_toward(angle, target, delta * 2.9)
	var near := player != null and player.can_move and player.global_position.distance_to(orrery) < reach
	var down := Input.is_action_pressed("interact")
	if near and down and not key_was_down and absf(angle - target) < 0.01 and (tod == null or not tod.turning()):
		target += TAU * 2.0          # it spins right round, twice, and the sky with it, and settles back
		if tod: tod.whirl(2, 4.4)
		Sfx.play(self, Sfx.boom(), -24.0)
		if not turned:
			turned = true
			MiningState.say(self, turn_line)
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = orrery + Vector2(-110, -230)

const BASE := preload("res://Assets/Planet1/orrery_base.png")
const SUN := preload("res://Assets/Planet1/orrery_sun.png")
const WORLD := preload("res://Assets/Planet1/orrery_world.png")
const DEAD := preload("res://Assets/Planet1/orrery_dead.png")

func sprite(tex: Texture2D, centre: Vector2) -> void:
	var size := tex.get_size() * 2.0
	draw_texture_rect(tex, Rect2((centre - size / 2.0).snapped(Vector2(2, 2)), size), false)

func draw_inside() -> void:
	# the plinth and its column (88x120 world), the sun on top
	draw_texture_rect(BASE, Rect2(orrery - Vector2(44, 120), Vector2(88, 120)), false)
	var c := orrery + Vector2(0, -128)
	# orbits: rings of dots, flattened, as if seen a little from the side
	for rad in [46.0, 80.0]:
		for k in 40:
			var a := TAU * k / 40.0
			if k % 2 == 0: draw_rect(Rect2((c + Vector2(cos(a) * rad, sin(a) * rad * 0.35)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(GLOW, 0.45))
	var inner := c + Vector2(cos(angle * 1.6 + 1.0) * 46.0, sin(angle * 1.6 + 1.0) * 46.0 * 0.35)
	var outer := c + Vector2(cos(angle) * 80.0, sin(angle) * 80.0 * 0.35)
	# the arms: stone rods, a pixel line each
	for end in [inner, outer]:
		var n := int(c.distance_to(end) / 2.0)
		for k in n: draw_rect(Rect2(c.lerp(end, float(k) / n).snapped(Vector2(2, 2)), Vector2(2, 2)), Color8(120, 116, 126))
	# behind the sun or in front of it, depending which side of the ring each is on
	var behind := [inner, outer].filter(func(p: Vector2) -> bool: return p.y < c.y)
	var glow := 0.5 + 0.5 * sin(clock * 2.0)
	for p in behind: sprite(WORLD if p == outer else DEAD, p)
	for k in 3: draw_rect(Rect2(c - Vector2(20 + k * 6, 20 + k * 6), Vector2(40 + k * 12, 40 + k * 12)), Color(1.0, 0.8, 0.45, 0.05 + 0.02 * glow))
	sprite(SUN, c)
	for p in [inner, outer]:
		if not p in behind: sprite(WORLD if p == outer else DEAD, p)
	# ARCADIA's two moons
	for m in 2:
		var a := angle * (4.0 + m * 3.0) + m * 2.0
		draw_rect(Rect2((outer + Vector2(cos(a), sin(a) * 0.5) * (18.0 + m * 6.0)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color(0.85, 0.9, 0.95))
