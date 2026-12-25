class_name TimeTotem extends Node2D
## A totem that wakes only at its own time of day (TimeOfDay): the sun totem by day, the blood totem at dusk,
## the moon totem at night. Awake, its symbol glows and F lights it; a lit totem keeps burning, a beam of its
## colour going up from it, unless the TimePuzzle (its parent) puts it out for being lit out of order.

## 0 moon, 1 sun, 2 blood (as Totem).
@export_range(0, 2) var index := 1

const WAKES_AT := [TimeOfDay.NIGHT, TimeOfDay.DAY, TimeOfDay.DUSK]
const REACH := 64.0

var totem: Totem
var lit := false
var beam := 0.0
var prompt: WallSign
var player: Player
var key_was_down := false
var light: PointLight2D
var fizz: CPUParticles2D
var clock := 0.0

func _ready() -> void:
	totem = Totem.new()
	totem.index = index
	totem.show_behind_parent = true
	add_child(totem, false, Node.INTERNAL_MODE_FRONT)
	var col: Color = Totem.COLORS[index]
	prompt = WallSign.new()
	prompt.text = "F - LIGHT"
	prompt.accent = col
	prompt.modulate.a = 0.0
	prompt.z_index = 7
	prompt.z_as_relative = false
	prompt.top_level = true
	add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	light = TimeOfDay.glow_light(col, 150.0)
	light.position = Vector2(0, -70)
	add_child(light, false, Node.INTERNAL_MODE_FRONT)
	fizz = CPUParticles2D.new()
	fizz.emitting = false
	fizz.one_shot = true
	fizz.explosiveness = 0.9
	fizz.amount = 24
	fizz.lifetime = 0.9
	fizz.position = Vector2(0, -70)
	fizz.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	fizz.emission_sphere_radius = 14.0
	fizz.direction = Vector2.UP
	fizz.spread = 70.0
	fizz.initial_velocity_min = 30.0
	fizz.initial_velocity_max = 110.0
	fizz.gravity = Vector2(0, 120)
	fizz.scale_amount_min = 2.0
	fizz.scale_amount_max = 3.0
	fizz.color = col
	add_child(fizz, false, Node.INTERNAL_MODE_FRONT)
	player = get_tree().get_first_node_in_group("player") as Player

func time() -> TimeOfDay:
	return get_tree().get_first_node_in_group("time_of_day") as TimeOfDay

func awake() -> bool:
	var t := time()
	return t != null and not t.turning() and t.phase == WAKES_AT[index]

func near() -> bool:
	return player != null and (player.global_position + Vector2(0, -30)).distance_to(global_position + Vector2(0, -50)) < REACH

func _process(delta: float) -> void:
	clock += delta
	var up := awake()
	totem.lit = lit or up
	beam = move_toward(beam, 1.0 if lit else 0.0, delta * 2.0)
	var can := up and not lit and near()
	var down := InputMap.has_action("interact") and Input.is_action_pressed("interact")
	if can and down and not key_was_down:
		var puzzle := get_parent() as TimePuzzle
		if puzzle: puzzle.light(self)
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if can else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-44, -176)
	var t := time()
	var dark := t.amount(TimeOfDay.NIGHT) + t.amount(TimeOfDay.DUSK) * 0.5 if t else 0.0
	var glow := 1.0 if lit else ((0.55 + 0.25 * sin(clock * 3.0)) if up else 0.0)
	light.energy = glow * (0.35 + 0.9 * dark)
	queue_redraw()

## Put out (lit in the wrong order).
func put_out() -> void:
	lit = false
	fizz.restart()

## The beam of light going up from a lit totem.
func _draw() -> void:
	if beam <= 0.0: return
	var col: Color = Totem.COLORS[index]
	var h := 520.0 * beam
	var flick := 0.85 + 0.15 * sin(clock * 9.0)
	draw_rect(Rect2(-9, -124 - h, 18, h), Color(col, 0.16 * beam * flick))
	draw_rect(Rect2(-4, -124 - h, 8, h), Color(col, 0.3 * beam * flick))
	draw_rect(Rect2(-1, -124 - h, 2, h), Color(1, 1, 1, 0.6 * beam * flick))
