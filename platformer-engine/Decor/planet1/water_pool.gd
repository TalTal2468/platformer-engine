@tool
class_name WaterPool extends Node2D
## Water filling the bottom of a gap. Put the node at the top-left of the water surface.
## Splashes when the player falls in (killing is done by a KillPlayerEvent trigger just under the surface).

@export var width := 256.0:
	set(v): width = v; build()
@export var depth := 512.0:
	set(v): depth = v; build()

## surface, shallow, deep colours for this pool (empty: the shader's own)
@export var colors: PackedColorArray = PackedColorArray()

const SHADER := preload("res://Decor/planet1/water.gdshader")
var rect: ColorRect
var splash: CPUParticles2D
var was_above := true

func _ready() -> void:
	build()

func build() -> void:
	if not is_inside_tree(): return
	if rect: rect.queue_free()
	if splash: splash.queue_free()
	rect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(0, -6)       # the shader's surface line sits a few pixels down
	rect.size = Vector2(width, depth)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("size", rect.size)
	if colors.size() == 3:
		for i in 3: mat.set_shader_parameter(["surface_color", "shallow_color", "deep_color"][i], colors[i])
	rect.material = mat
	add_child(rect, false, Node.INTERNAL_MODE_FRONT)
	splash = CPUParticles2D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 24
	splash.lifetime = 0.8
	splash.explosiveness = 1.0
	splash.direction = Vector2(0, -1)
	splash.spread = 30.0
	splash.initial_velocity_min = 110.0
	splash.initial_velocity_max = 260.0
	splash.gravity = Vector2(0, 600)
	splash.scale_amount_min = 2.0
	splash.scale_amount_max = 4.0
	splash.color = Color(0.82, 0.96, 0.95)
	add_child(splash, false, Node.INTERNAL_MODE_FRONT)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null: return
	var local := player.global_position - global_position
	var above := local.y < 0.0
	if was_above and not above and local.x > -16.0 and local.x < width + 16.0 and local.y < 80.0:
		splash.position = Vector2(clampf(local.x, 0.0, width), -2)
		splash.restart()
	was_above = above
