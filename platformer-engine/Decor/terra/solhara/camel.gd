class_name Camel extends Node2D
## A camel of Solhara. It walks `roam` px either way of where it was put, both legs of one side together, looks for something
## in the sand, chews, folds down to rest and gets up again; in the noon heat and at night it mostly rests. When the
## cadet comes near it only stops, looks, and goes on chewing. A calf stays by its mother (`mother`).

const SHEET := preload("res://Assets/earth/solhara/camel.png")
const CELL := Vector2(80, 64)
const FOOT := Vector2(32, 62)
enum {STAND, WALK, GRAZE, DOWN, SIT, UP}
const SPEED := 34.0

@export_enum("Sand", "Brown", "Pale", "Calf") var coat := 0
@export var roam := 200.0
@export var resting := false               # lying down when the cadet arrives
@export var mother: NodePath

var state := STAND
var left := false
var clock := 0.0
var step := 0.0
var wait := 2.0
var home := 0.0
var goal := 0.0
var player: Player
var mum: Camel
var rng := RandomNumberGenerator.new()
var dust: Array[Vector3] = []              # where, and how old

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	home = position.x
	goal = home
	rng.seed = int(absf(home)) + 7
	clock = rng.randf() * 10.0
	left = rng.randf() < 0.5
	wait = rng.randf_range(1.0, 5.0)
	if resting:
		state = SIT
		wait = rng.randf_range(25.0, 45.0)
	if not mother.is_empty(): mum = get_node_or_null(mother) as Camel

func _process(delta: float) -> void:
	clock += delta
	wait -= delta
	for i in range(dust.size() - 1, -1, -1):
		dust[i].z += delta
		if dust[i].z > 0.6: dust.remove_at(i)
	if state == WALK: walk(delta)
	elif wait <= 0.0: next()
	elif state in [STAND, SIT] and close(): look()
	queue_redraw()

func close() -> bool:
	if not is_instance_valid(player): player = get_tree().get_first_node_in_group("player") as Player
	return player != null and absf(player.global_position.x - global_position.x) < 170.0 and absf(player.global_position.y - global_position.y) < 160.0

func look() -> void:
	var way := player.global_position.x - global_position.x
	if state == STAND and absf(way) > 50.0: left = way < 0.0

func walk(delta: float) -> void:
	if absf(goal - position.x) < 2.0 or (close() and mum == null and absf(player.global_position.x - global_position.x) < 110.0 and (player.global_position.x < global_position.x) == left):
		state = STAND                                                     # there, or somebody is in the way
		wait = rng.randf_range(2.0, 6.0)
		return
	left = goal < position.x
	var fast := SPEED * (1.5 if mum != null and absf(goal - position.x) > 60.0 else 1.0)
	position.x = move_toward(position.x, goal, delta * fast)
	var was := int(step * 2.0)
	step += delta * fast / 44.0                                            # one round of the legs for 44 px
	if int(step * 2.0) != was: dust.append(Vector3(position.x + (-26.0 if left else 26.0) * (0.6 if coat == 3 else 1.0), rng.randf(), 0.0))

func next() -> void:
	match state:
		DOWN:
			state = SIT
			wait = rng.randf_range(14.0, 34.0)
		SIT:
			if close() and rng.randf() < 0.7: wait = 6.0
			elif mum != null and mum.state == SIT: wait = 3.0
			else:
				state = UP
				wait = 0.7
		UP:
			state = STAND
			wait = rng.randf_range(2.0, 4.0)
		GRAZE:
			state = STAND
			wait = rng.randf_range(2.0, 5.0)
		_:
			if mum != null: follow()
			else:
				var u := rng.randf()
				if u < lazy(): sit()
				elif u < lazy() + 0.2 and not close():
					state = GRAZE
					wait = rng.randf_range(3.0, 6.0)
				else: go(home + rng.randf_range(-roam, roam))

func follow() -> void:
	var to := mum.position.x + (74.0 if mum.left else -74.0)
	if absf(to - position.x) > 46.0: go(to)
	elif mum.state in [SIT, DOWN]: sit()
	else: wait = 0.6

func sit() -> void:
	state = DOWN
	wait = 0.7

func go(to: float) -> void:
	goal = to
	if absf(goal - position.x) < 30.0:
		wait = 1.5
		return
	state = WALK

func lazy() -> float: return 0.18 + 0.4 * CityDay.amount(CityDay.DAY) + 0.45 * CityDay.amount(CityDay.NIGHT)

func picture() -> int:
	var chew := 1 if fmod(clock, 9.0) < 5.5 and fmod(clock, 0.62) < 0.31 else 0
	match state:
		WALK: return int(step * 8.0) % 8
		GRAZE: return 10
		DOWN, UP: return 11
		SIT: return 14 if CityDay.amount(CityDay.NIGHT) > 0.7 and not close() else 12 + chew
	return 8 + chew

func _draw() -> void:
	var small := 0.62 if coat == 3 else 1.0
	for i in 3: draw_rect(Rect2(roundf((-44.0 + i * 6.0) * small / 2.0) * 2.0, -2 + i * 2, roundf((88.0 - i * 12.0) * small / 2.0) * 2.0, 2), Color(0.16, 0.05, 0.16, 0.22))
	for d in dust:
		var u := d.z / 0.6
		for k in 3: draw_rect(Rect2(((Vector2(d.x - position.x + (k - 1) * (4.0 + u * 8.0), -2.0 - u * (6.0 + k % 2 * 6.0) * (0.6 + d.y))) / 2.0).round() * 2.0, Vector2(4, 4) if u < 0.5 else Vector2(2, 2)), Color(1.0, 0.8, 0.58, 0.5 * (1.0 - u)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-2 if left else 2, 2))
	draw_texture_rect_region(SHEET, Rect2(-FOOT, CELL), Rect2(Vector2(picture(), coat) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)
