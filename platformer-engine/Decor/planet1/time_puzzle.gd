class_name TimePuzzle extends Node2D
## The puzzle of the times of day. Its children are the TimeTotems; each wakes only at its own time of day, and
## they must be lit in the order carved on the slab beside them. Lighting one out of order puts them all out
## again. When the last one is lit, the puzzle is solved (and the river is let loose: RiverFalls).

## The order to light them in (totem indexes: 0 moon, 1 sun, 2 blood).
@export var order := PackedInt32Array([2, 1, 0])
@export var solved := false
@export_multiline var wrong_line := "They all went dark... The slab must show the order to light them in."

signal lit_one(index: int)
signal put_out_all
signal puzzle_solved

var count := 0
var warned := false

func totems() -> Array[TimeTotem]:
	var out: Array[TimeTotem] = []
	for c in get_children():
		if c is TimeTotem: out.append(c)
	return out

func light(t: TimeTotem) -> void:
	if solved or t.lit: return
	t.lit = true
	if t.index == order[count]:
		count += 1
		lit_one.emit(t.index)
		if count == order.size():
			solved = true
			puzzle_solved.emit()
		return
	# the wrong one: it flares, then they all go out
	await get_tree().create_timer(0.7, false).timeout
	for o in totems():
		if o.lit: o.put_out()
	count = 0
	put_out_all.emit()
	var cam := get_viewport().get_camera_2d()
	if cam:
		var tw := create_tween()
		for i in 6: tw.tween_property(cam, "offset", Vector2(randf_range(-4, 4), randf_range(-3, 3)), 0.04)
		tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)
	if not warned:
		warned = true
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator:
			var line := VoiceLine.new()
			line.speaker = "CADET"
			line.text = wrong_line
			narrator.say(line)
