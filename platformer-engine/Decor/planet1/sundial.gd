class_name Sundial extends Node2D
## The builders' sundial. F turns the sky on to the next time of day (TimeOfDay): a glowing marker goes round the
## disc to the time it is turning to (dawn left, day at the top, dusk right, night at the bottom). Stands on its
## node.

@export var texture: Texture2D = preload("res://Assets/Planet1/sundial.png")

const DISC := Vector2(0, -120)        # the disc's centre (2x art pixels, from the foot)
const RIM := 30.0                     # how far out the marker runs
const REACH := 70.0
const MARK := Color(0.62, 1.0, 1.0)

var prompt: WallSign
var player: Player
var key_was_down := false
var light: PointLight2D
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt = WallSign.new()
	prompt.text = "F - TURN THE SKY"
	prompt.accent = Totem.COLORS[0]
	prompt.modulate.a = 0.0
	prompt.z_index = 7
	prompt.z_as_relative = false
	prompt.top_level = true
	add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	light = TimeOfDay.glow_light(MARK, 70.0)
	add_child(light, false, Node.INTERNAL_MODE_FRONT)
	player = get_tree().get_first_node_in_group("player") as Player

func time() -> TimeOfDay:
	return get_tree().get_first_node_in_group("time_of_day") as TimeOfDay

func marker() -> Vector2:
	var t := time()
	var a := ((t.pos if t else 1.0) - 1.0) * PI / 2.0
	return DISC + Vector2(sin(a), -cos(a)) * RIM

func _process(delta: float) -> void:
	clock += delta
	var t := time()
	var near := player != null and (player.global_position + Vector2(0, -24)).distance_to(global_position + Vector2(0, -60)) < REACH
	var can := near and t != null and not t.turning()
	var down := InputMap.has_action("interact") and Input.is_action_pressed("interact")
	if can and down and not key_was_down: t.turn()
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if can else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-80, -200)
	light.position = marker()
	light.energy = 0.3 + 0.9 * (t.amount(TimeOfDay.NIGHT) if t else 0.0) + (0.5 if t and t.turning() else 0.0)
	queue_redraw()

func _draw() -> void:
	var size := texture.get_size() * 2.0
	draw_texture_rect(texture, Rect2(Vector2(-size.x / 2.0, -size.y), size), false)
	var m := marker().round()
	var pulse := 0.7 + 0.3 * sin(clock * 4.0)
	draw_circle(m, 9.0, Color(MARK, 0.25 * pulse))
	draw_rect(Rect2(m - Vector2(3, 3), Vector2(6, 6)), MARK)
	draw_rect(Rect2(m - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
