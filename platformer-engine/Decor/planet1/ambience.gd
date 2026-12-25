class_name Ambience extends Node
## The level's background sound: birds in the forest by day, the hollow air of the caves, the wind on the peaks
## (the peaks make their own), and the cadet's footsteps - grass outside, snow on the peaks, stone underground.

@export var caves: NodePath
@export var peaks: NodePath
@export var birds_db := -18.0
@export var cave_db := -12.0

var player: Player
var birds: AudioStreamPlayer
var cave_air: AudioStreamPlayer
var step_timer := 0.0
var step: AudioStream
var hush := 0.0               # 0 .. 1 while a cutscene plays: the world's sounds dip right down

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null: player = get_node_or_null("../../Player") as Player
	birds = make(Sfx.looped("birds_forest"))
	cave_air = make(Sfx.looped("cave_air"))
	step = Sfx.file("walk_grass")

func make(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = Sfx.nature_bus()
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p

func region_inside(path: NodePath) -> bool:
	var n := get_node_or_null(path)
	return n != null and bool(n.get("inside"))

func _process(delta: float) -> void:
	var in_cave := region_inside(caves)
	var on_peaks := region_inside(peaks)
	hush = move_toward(hush, 1.0 if Letterbox.showing(self) else 0.0, delta * 1.5)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(Sfx.nature_bus()), linear_to_db(maxf(1.0 - hush * 0.92, 0.001)))
	fade(birds, birds_db if not in_cave and not on_peaks else -60.0, delta)
	fade(cave_air, cave_db if in_cave else -60.0, delta)
	# footsteps
	if player == null or not player.can_move: return
	var walking := player.is_on_floor() and absf(player.velocity.x) > 60.0 and not player.in_water
	step_timer -= delta
	if walking and step_timer <= 0.0:
		step_timer = 0.34
		var p := AudioStreamPlayer.new()
		p.stream = step
		p.volume_db = -16.0 if not in_cave else -20.0
		p.pitch_scale = randf_range(0.9, 1.1) * (0.6 if in_cave else (0.78 if on_peaks else 1.0))
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()

func fade(p: AudioStreamPlayer, to: float, delta: float) -> void:
	p.volume_db = move_toward(p.volume_db, to, delta * 20.0)
