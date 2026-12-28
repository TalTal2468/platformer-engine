class_name SmallFilm extends Node2D
## A few seconds of film in the middle of a level: the camera leaves the cadet, looks at something, and comes back. ESC or F
## skips it. SmallFilm.play(host, [[where, zoom, seconds], ...], [[when, what to do], ...], what to do after).

const BACK := 0.9
var shots := []
var cues := []
var after := Callable()
var player: Player
var cam: Camera2D
var home := Vector2.ZERO
var home_zoom := 1.0
var t := 0.0
var over := false

static func play(host: Node2D, the_shots: Array, the_cues := [], then := Callable()) -> SmallFilm:
	var f := SmallFilm.new()
	f.shots = the_shots
	f.cues = the_cues.duplicate()
	f.after = then
	f.top_level = true
	host.add_child(f)
	return f

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null or player.camera == null:
		queue_free()
		return
	player.freeze_player()
	player.anim.play("idle")
	Letterbox.set_on(self, true)
	home = player.camera.get_screen_center_position()
	home_zoom = player.camera.zoom.x
	cam = Camera2D.new()
	cam.zoom = player.camera.zoom
	add_child(cam)
	cam.global_position = home
	cam.make_current()

func length() -> float: return shots.reduce(func(sum: float, s: Array) -> float: return sum + s[2], 0.0)

func _process(delta: float) -> void:
	if over: return
	t += delta
	while not cues.is_empty() and t >= cues[0][0]: (cues.pop_front()[1] as Callable).call()
	var at := home
	var zoom := home_zoom
	var left := t
	for s: Array in shots + [[home, home_zoom, BACK]]:
		var u := smoothstep(0.0, 1.0, clampf(left / float(s[2]), 0.0, 1.0))
		at = at.lerp(s[0], u)
		zoom = lerpf(zoom, s[1], u)
		left -= s[2]
		if left <= 0.0: break
	cam.global_position = at
	cam.zoom = Vector2(zoom, zoom)
	if t > length(): Letterbox.set_on(self, false)
	if t >= length() + BACK: finish()

func _unhandled_input(event: InputEvent) -> void:
	if over or t < 0.5 or not (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")) or event.is_echo(): return
	get_viewport().set_input_as_handled()
	for c in cues: if c.size() > 2: (c[1] as Callable).call()           # (what has to have happened, skipped or not)
	finish()

func finish() -> void:
	if over: return
	over = true
	Letterbox.set_on(self, false)
	if player.camera: player.camera.make_current()
	player.can_move = not player.is_dead
	if after.is_valid(): after.call()
	queue_free()
