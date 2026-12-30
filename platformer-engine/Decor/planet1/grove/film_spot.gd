class_name FilmSpot extends Node2D
## Plays one of the wood's films the first time the cadet comes by here, or once `after` is solved.
@export var film := "first"
@export var after: NodePath
@export var reach := 60.0

func _physics_process(_delta: float) -> void:
	var g := owner as Grove
	if g == null or g.player == null: return
	if g.film_seen(film):
		set_physics_process(false)
		return
	if not after.is_empty():
		if (get_node(after) as GrovePuzzle).solved and g.player.is_on_floor() and g.area == g.area_at(global_position): g.film(film)
	elif absf(g.player.global_position.x - global_position.x) < reach and g.player.is_on_floor(): g.film(film)
