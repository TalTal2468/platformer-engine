class_name SeaCurrent extends Node2D
## A current too strong to swim against. A dash isn't carried back by it, but one alone doesn't get far enough: it
## takes a triple dash, or a pack whose dash has been made a good deal stronger (Dash Reach, Dash Engine).

@export var area := Rect2()
@export var push := Vector2(-640, 0)
@export var line := "It pushes harder than I can swim. Three dashes in one breath might get me through. Or a stronger pack."

var clock := 0.0
var step := 0.0
var held := 0.0
var told := false
var player: Player

func _ready() -> void:
	process_physics_priority = -5
	z_index = 4
	z_as_relative = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func _physics_process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null or player.is_dead or not player.can_move or not player.in_water: return
	if not area.has_point(player.global_position + Vector2(0, -25)) or player.is_dashing: return
	player.move_and_collide(push * delta)
	held += delta
	if held > 1.4 and not told:
		told = true
		MiningState.say(self, line)

func _process(delta: float) -> void:
	clock += delta
	step += delta
	if step > 1.0 / 30.0 and player and player.global_position.distance_to(area.get_center()) < 1200.0:
		step = 0.0
		queue_redraw()

func _draw() -> void:
	var n := int(area.size.x * area.size.y / 900.0)
	for k in n:
		var s := 0.6 + 0.8 * fposmod(k * 0.377, 1.0)
		var x := fposmod(k * 71.0 + signf(push.x) * clock * 520.0 * s, area.size.x + 60.0) - 30.0
		var p := area.position + Vector2(x, fposmod(k * 37.0, area.size.y - 6.0) + 3.0 + sin(clock * 5.0 + k) * 2.0)
		var a := 0.5 * clampf(minf(x + 20.0, area.size.x + 20.0 - x) / 40.0, 0.0, 1.0)
		draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(10.0 + 14.0 * s, 2)), Color(0.72, 0.94, 0.98, a * s))
