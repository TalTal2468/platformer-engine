class_name Downdraft extends Node2D
## Wind that comes down over a cliff's edge like a wall of water: inside it nothing goes up, whatever the cadet wears or has
## bought. It keeps a puzzle the way up. With `until`, it dies away once that node is `solved`.

@export var area := Rect2()
@export var until: NodePath
@export_multiline var line := "The wind's pouring down off that edge. Nothing I own gets me up through that."
@export_multiline var over_line := "The wind's dropped. The tree's taking all of it."

const FALL := 260.0                  # how fast it carries the cadet down
const NEAR := 1100.0

var strength := 1.0
var clock := 0.0
var step := 0.0
var inside := 0.0
var told := false
var player: Player
var puzzle: Node
var sound: AudioStreamPlayer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 6
	z_as_relative = false
	process_physics_priority = 20                      # after everything that moves the cadet
	puzzle = get_node_or_null(until) if not until.is_empty() else null
	if calm(): strength = 0.0
	sound = AudioStreamPlayer.new()
	sound.stream = Sfx.looped("wind")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -80.0
	add_child(sound)

func calm() -> bool: return puzzle != null and puzzle.get("solved") == true

func _physics_process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	if calm() and strength > 0.0:
		strength = move_toward(strength, 0.0, delta / 5.0)
		if strength == 0.0 and told and over_line != "": MiningState.say(self, over_line)
	if strength < 0.4 or player.is_dead or not player.can_move: return
	if not area.has_point(player.global_position + Vector2(0, -25)):
		inside = 0.0
		return
	player.velocity.y = maxf(player.velocity.y, FALL)
	inside += delta
	if inside > 0.12 and not told:
		told = true
		MiningState.say(self, line)

func _process(delta: float) -> void:
	if player == null: return
	var far := (player.global_position - player.global_position.clamp(area.position, area.end)).length()
	if strength <= 0.0 or far > NEAR:
		if sound.playing:
			sound.stop()
			queue_redraw()
		return
	if not sound.playing: sound.play()
	sound.volume_db = lerpf(-24.0, -52.0, clampf(far / NEAR, 0.0, 1.0)) + linear_to_db(maxf(strength, 0.01))
	clock += delta
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		queue_redraw()

## Long pale strands coming over the edge, and what they tear off up there.
func _draw() -> void:
	if strength <= 0.0: return
	var n := int(area.size.x * area.size.y / 4200.0)
	for k in n:
		var s := 0.7 + 0.7 * fposmod(k * 0.377, 1.0)
		var tall := 40.0 + 70.0 * fposmod(k * 0.618, 1.0)
		var y := fposmod(k * 97.0 + clock * 900.0 * s, area.size.y + tall) - tall
		var x := fposmod(k * 53.0, area.size.x) + sin(clock * 1.7 + k) * 6.0
		var edge := minf(minf(x, area.size.x - x) / 90.0, 1.0)
		var a := strength * maxf(edge, 0.0) * (0.5 if k % 3 else 0.8) * minf(minf((y + tall) / 160.0, (area.size.y - y) / 220.0), 1.0)
		var at := (area.position + Vector2(x, y)).snapped(Vector2(2, 2))
		draw_rect(Rect2(at, Vector2(2, roundf(tall / 2.0) * 2.0)), Color(0.88, 0.97, 1.0, a * 0.6))
		draw_rect(Rect2(at + Vector2(0, roundf(tall / 2.0) * 2.0), Vector2(2, 14)), Color(1, 1, 1, a))
	for k in 14:                                          # leaves and grit
		var y := fposmod(k * 131.0 + clock * (380.0 + k * 21.0), area.size.y)
		var x := fposmod(k * 71.0 + sin(clock * 2.0 + k * 1.3) * 40.0, area.size.x)
		var at := (area.position + Vector2(x, y)).snapped(Vector2(2, 2))
		draw_rect(Rect2(at, Vector2(4, 2) if int(clock * 9.0 + k) % 2 else Vector2(2, 4)), Color([Color8(74, 150, 110), Color8(150, 116, 74), Color8(200, 214, 190)][k % 3], strength * 0.9 * minf((area.size.y - y) / 160.0, 1.0)))
