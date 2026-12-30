class_name Grove extends Node2D
## ARCADIA's second path: the wood the builders grew, reached through the falls at the storm canyon once the planet's story is done.
## Seven areas one after another; what is solved, and the last camp, are kept (GameState.grove).

@export var areas: Array[Rect2] = []
@export var names: PackedStringArray = ["THE WAY IN", "THE FLOOR", "THE TRUNKS", "THE BREAK", "THE HOLLOW", "THE CANOPY", "THE HEART"]
## Below this height (world) the cadet has fallen out of an area; 0: nothing to fall into.
@export var deep: PackedFloat32Array = []
@export var view: NodePath
@export var locks: Array[NodePath] = []             ## the Heart's puzzle

static var from_heart := false                         ## came by the root road

var area := 0
var film_on := false
var player: Player
var sky: GroveView
var title := ""
var title_t := 9.0
var paper: Node2D
var seen := {}
var birds: AudioStreamPlayer
var cave: AudioStreamPlayer
var step := 0.0

var finished: bool:
	get: return GameState.grove.get("done", false)

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	sky = get_node(view) as GroveView
	var camp := get_node_or_null(NodePath(str(GameState.grove.get("camp", "")))) as GroveCamp
	if camp:
		player.global_position = camp.global_position + Vector2(0, -2)
		player.get_node("PlayerSpawnPoint").global_position = player.global_position
	area = area_at(player.global_position)
	sky.share[area] = 1.0
	sky.awake = 1.0 if film_seen("wake") else 0.0
	sky.heart = 1.0 if finished else 0.0
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	paper = Node2D.new()
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.draw.connect(draw_title)
	layer.add_child(paper)
	birds = loop("birds_forest")
	cave = loop("cave_air")
	enter(area)
	story()

func loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.looped(n)
	p.bus = Sfx.nature_bus()
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p

func area_at(p: Vector2) -> int:
	for i in areas.size(): if areas[i].has_point(p): return i if i < names.size() else [GroveView.Area.HOLLOW, GroveView.Area.FLOOR][i - names.size()]      # the hollow tree's top; the ledge over the way in
	return area

func enter(i: int) -> void:
	if i == GroveView.Area.CANOPY and not seen.has(i) and not (GroveKit.solved("Canopy1") and GroveKit.solved("LongFlight")): sky.hour = 0.2       # one comes out into the evening
	if not seen.has(i):
		title = names[i]
		title_t = 0.0
	seen[i] = true

func film_seen(id: String) -> bool: return GameState.grove.get("films", {}).has(id)

## Plays a film once and for all, then goes on.
func film(id: String, then := Callable()) -> void:
	if film_seen(id):
		if then.is_valid(): then.call()
		return
	GroveKit.keep("films", id)
	story()
	GroveFilm.play(self, id, then)

func _physics_process(delta: float) -> void:
	if player == null: return
	var p := player.global_position
	var now := area_at(p)
	if now != area and not player.is_dead:
		area = now
		enter(now)
	sky.way_out = clampf(p.x / maxf(areas[0].end.x, 1.0), 0.0, 1.0) if area == 0 else 1.0
	if area < deep.size() and deep[area] != 0.0 and p.y > deep[area] and not player.is_dead and player.can_die:
		player.has_flashed_red = true
		player.die()
	var open := area in [GroveView.Area.BREAK, GroveView.Area.CANOPY, GroveView.Area.TRUNKS]
	var hush := 1.0 if film_on else 0.0
	birds.volume_db = lerpf(birds.volume_db, (-20.0 if open else -29.0 if area == 1 or area == 6 else -60.0) - 14.0 * hush, 1.0 - exp(-delta * 2.0))
	cave.volume_db = lerpf(cave.volume_db, (-14.0 if area in [0, 4] else -23.0 if area in [1, 6] else -60.0) - 10.0 * hush, 1.0 - exp(-delta * 2.0))
	if area != GroveView.Area.CANOPY and area != GroveView.Area.HEART: GroveView.breeze = move_toward(GroveView.breeze, 0.3, delta)
	step -= delta
	if step <= 0.0 and player.can_move and player.is_on_floor() and absf(player.velocity.x) > 60.0:
		step = 0.34
		Sfx.play_part(self, "wheel_gravel" if area == 0 else "walk_grass", -24.0, randf_range(0.0, 0.6), 0.24, randf_range(0.9, 1.1))

func _process(delta: float) -> void:
	title_t += delta if not film_on else 0.0
	paper.queue_redraw()

func draw_title() -> void:
	if title_t > 4.6 or film_on: return
	var a := smoothstep(0.3, 1.1, title_t) * (1.0 - smoothstep(3.6, 4.5, title_t))
	var size := paper.get_viewport_rect().size
	var c := GroveKit.SAP if area == GroveView.Area.HOLLOW else GroveKit.PALE
	GroveKit.text(paper, title, Vector2(size.x / 2.0, size.y * 0.27), Color(c, a), 40)
	var w := roundf(170.0 * smoothstep(0.4, 1.6, title_t))
	paper.draw_rect(Rect2(roundf(size.x / 2.0) - w, roundf(size.y * 0.27) + 16, w * 2.0, 2), Color(c, a * 0.8))
	for k in 11: paper.draw_rect(Rect2(roundf(size.x / 2.0) - 75 + k * 14, roundf(size.y * 0.27) + 26, 6, 6), Color(c, a * (0.9 if title_t > 0.8 + k * 0.08 else 0.2)))

func all_locks() -> bool: return locks.all(func(l: NodePath) -> bool: return (get_node(l) as GrovePuzzle).solved)

## How far the story quest has come.
func story() -> void:
	Quests.flag("grove_in")
	if film_seen("wake"): Quests.flag("grove_hollow")
	if finished:
		Quests.flag("grove_heart")
		Quests.finish("grove")

func done() -> void:
	GameState.grove["done"] = true
	story()
	Progress.touch()
