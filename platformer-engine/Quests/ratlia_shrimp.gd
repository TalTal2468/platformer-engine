class_name RatliaShrimp extends QuestThing
## RATLIA SHRIMP: it sits on its perch, and feels the water move. The faster the cadet is near it, the more nervous it
## gets; then it shoots off to the perch farthest from them. Drift in slowly: once calm it glows, and F puts it in the jar.

## The places it rests at, in the level.
@export var perches: Array[Vector2] = []

const FEELS := 210.0             # how far off it feels the cadet
const GENTLE := 105.0            # px a second: slower than this is calm
var fear := 0.0
var perch := 0
var left := false
var spare := 0.0                 # just fled: it doesn't start again at once

func _ready() -> void:
	super()
	if not perches.is_empty(): global_position = perches[0]
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func away() -> float: return player.global_position.distance_to(global_position + Vector2(0, 25))
func near() -> bool: return super() and fear < 0.6 and arrived()
func arrived() -> bool: return perches.is_empty() or global_position.distance_to(perches[perch]) < 4.0

func use() -> void:
	Sfx.play_part(self, "fish_splash", -16.0, 0.0, 0.6, 1.4)
	Puff.burst(get_parent(), global_position, Vector2(8, 6), 9, Color(0.75, 1.0, 1.0), 0.9, Vector2(20, 70), 180.0, -60.0, Vector2(2, 4), 0.8)
	MiningState.pop(self, prompt_layer, global_position + Vector2(0, -40), "+1 RATLIA SHRIMP", Color8(255, 190, 170))
	Quests.collect(quest, name)

func live(delta: float) -> void:
	if gone(): return
	spare -= delta
	if not arrived():
		var to := perches[perch] - global_position
		left = to.x < 0.0
		global_position += to.limit_length(minf(to.length(), (190.0 + to.length() * 1.2) * delta))
		return
	var d := away()
	if d < FEELS and spare <= 0.0:
		var fast := player.velocity.length() / GENTLE
		fear = clampf(fear + (fast - 1.0) * (1.6 - d / FEELS) * delta * 1.3 if fast > 1.0 else fear - delta * 0.7, 0.0, 1.0)
		left = player.global_position.x > global_position.x
	else: fear = move_toward(fear, 0.0, delta * 0.4)
	if fear >= 1.0: flee()

func flee() -> void:
	fear = 0.0
	spare = 1.5
	Puff.burst(get_parent(), global_position, Vector2(6, 4), 5, Color(0.75, 1.0, 1.0), 0.7, Vector2(20, 60), 180.0, -60.0, Vector2(2, 3), 0.8)
	var best := perch
	for i in perches.size(): if i != perch and (best == perch or perches[i].distance_to(player.global_position) > perches[best].distance_to(player.global_position)): best = i
	perch = best

func _draw() -> void:
	if gone(): return
	var bob := roundf(sin(clock * 2.2 + position.x) * 1.5) * 2.0 if arrived() else 0.0
	var beat := int(clock * (4.0 if arrived() else 14.0)) % 2
	var tremble := roundf(sin(clock * 60.0) * fear) * 2.0
	var calm := 1.0 - fear
	if arrived(): for q: Array in [[56, 28], [44, 40]]: draw_rect(Rect2(-q[0] / 2.0, bob - q[1] / 2.0, q[0], q[1]), Color(1.0, 0.75, 0.6, 0.13 * calm))
	part(Vector2(-20 + tremble, -12 + bob), Rect2(80 + beat * 20, 0, 20, 12), left)
	if Quests.active(quest) and arrived() and player and away() < FEELS + 60.0:          # how nervous it is
		draw_rect(Rect2(-21, -30 + bob, 42, 6), PixelUI.BG)
		draw_rect(Rect2(-19, -28 + bob, roundf(38.0 * fear / 2.0) * 2.0, 2), PixelUI.BAD if fear > 0.6 else PixelUI.GOLD)
