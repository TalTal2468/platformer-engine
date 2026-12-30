class_name HillGale extends Node2D
## The wind off the mountain. In here nothing gets on against it, whatever the cadet wears, has bought or has built for them, unless
## their hook has held on to something since they last stood on the ground: then the rope steadies them. The way back is free.
## So a room for the hook stays one.

@export var area := Rect2()                   ## (in the world) where nobody gets through
@export var blow := Vector2.LEFT              ## which way it blows
@export var sock := Vector2.ZERO              ## where ASTRA-4 put up a windsock, at the edge of it (none: zero)
@export var always := false                   ## a rope is no help against this one
@export var until: NodePath                   ## it drops once this puzzle is solved
@export_multiline var line := "That wind comes straight off the mountain. It throws back whatever isn't on a rope, me included. I need my hook in something first."

const PUSH := 240.0
const WIDER := 110.0                          # it can be seen a little before it is felt
const NEAR := 900.0
static var told := false

var player: Player
var power: Node
var roped := false
var last := Vector2.INF
var puzzle: Node
var calm := false
var held := 0.0
var clock := 0.0
var step := 0.0
var sound: AudioStreamPlayer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 6
	z_as_relative = false
	process_physics_priority = 20               # after everything that moves the cadet
	sound = AudioStreamPlayer.new()
	sound.stream = Sfx.looped("wind")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -80.0
	add_child(sound)

func _physics_process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
		if player == null: return
		power = player.get_node_or_null("SuitPower")
	if not until.is_empty() and puzzle == null: puzzle = get_node_or_null(until)
	if puzzle and puzzle.get("solved") == true:
		calm = true
		last = Vector2.INF
		return
	if always: roped = false
	elif power and (power.hung != null or power.catching != null or power.pulling > 0.0): roped = true
	elif player.is_on_floor() and not HardLight.holding(player): roped = false
	var now := player.global_position
	var was := last
	last = now
	if player.is_dead or not player.can_move or roped or was == Vector2.INF or was.distance_to(now) > 220.0 or not area.grow(24.0).has_point(now + Vector2(0, -25)):
		held = 0.0
		return
	var on := (now - was).dot(-blow)
	if on > 0.0:                                 # nothing won
		player.global_position += blow * on
		held += delta
	var against := player.velocity.dot(-blow)
	if against > 0.0: player.velocity += blow * against
	player.move_and_collide(blow * PUSH * delta)
	last = player.global_position
	if held > 0.15 and not told:
		told = true
		MiningState.say(self, line)

func _process(delta: float) -> void:
	if player == null: return
	var far := (player.global_position - player.global_position.clamp(area.position, area.end)).length()
	if sock != Vector2.ZERO: far = minf(far, player.global_position.distance_to(sock))
	if far > NEAR or calm:
		if sound.playing:
			sound.stop()
			queue_redraw()
		return
	if not sound.playing: sound.play()
	sound.volume_db = lerpf(-27.0, -54.0, clampf(far / NEAR, 0.0, 1.0))
	clock += delta
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		queue_redraw()

## Pale strands in gusts, and grass and grit that goes along. Only what is in the picture.
func _draw() -> void:
	if player == null or not sound.playing: return
	if sock != Vector2.ZERO: windsock(sock - global_position)
	var side := blow.x != 0.0
	var room := area.grow_individual(WIDER, 0, WIDER, 0) if side else area.grow_individual(0, WIDER, 0, WIDER)
	room = room.intersection(Rect2(player.global_position - Vector2(1000, 640), Vector2(2000, 1280)))
	if not room.has_area(): return
	var long := room.size.x if side else room.size.y          # along the wind
	var wide := room.size.y if side else room.size.x
	var from := room.position - global_position
	var base := floorf((room.position.y if side else room.position.x) / 22.0)      # (they stay where they are when the picture moves)
	for k in int(wide / 22.0):
		var id := base + k
		var s := 0.7 + 0.6 * fposmod(id * 0.377, 1.0)
		var size := 34.0 + 60.0 * fposmod(id * 0.618, 1.0)
		var u := fposmod(id * 0.271 + clock * 560.0 * s / (long + size), 1.0)
		var gust := 0.55 + 0.45 * sin(clock * 1.3 + id * 0.31)
		var a := sin(u * PI) * gust * (1.0 if fposmod(id, 3.0) == 0.0 else 0.7)
		var along := u * (long + size) - size
		var across := (id - base) * 22.0 + sin(u * 5.0 + id) * 5.0 + fposmod(-room.position.y if side else -room.position.x, 22.0)
		if side:
			if blow.x < 0.0: along = long - along - size
			draw_rect(Rect2((from + Vector2(along, across)).snapped(Vector2(2, 2)), Vector2(roundf(size / 2.0) * 2.0, 4 if fposmod(id, 3.0) == 0.0 else 2)), Color(0.94, 1.0, 1.0, a))
			draw_rect(Rect2((from + Vector2(along + size * 0.2, across + 2.0)).snapped(Vector2(2, 2)), Vector2(roundf(size * 0.25) * 2.0, 2)), Color(1, 1, 1, a * 0.45))
		else: draw_rect(Rect2((from + Vector2(across, along if blow.y > 0.0 else long - along - size)).snapped(Vector2(2, 2)), Vector2(2, roundf(size / 2.0) * 2.0)), Color(0.9, 0.98, 1.0, a))
		if fposmod(id, 4.0) == 1.0:
			var v := fposmod(u * 1.6 + id * 0.13, 1.0)
			var at := Vector2((1.0 - v if blow.x < 0.0 else v) * long, across + sin(clock * 4.0 + id) * 16.0) if side else Vector2(across + sin(clock * 4.0 + id) * 16.0, (v if blow.y > 0.0 else 1.0 - v) * long)
			draw_rect(Rect2((from + at).snapped(Vector2(2, 2)), Vector2(4, 2) if int(clock * 9.0 + id) % 2 else Vector2(2, 4)), Color([Color8(150, 164, 74), Color8(150, 116, 74), Color8(206, 214, 170)][posmod(int(id), 3)], sin(v * PI) * 0.9))

## A pole and a striped sock. It never hangs still up here.
func windsock(at: Vector2) -> void:
	var ink := Color8(44, 40, 52)
	draw_rect(Rect2(at + Vector2(-4, -98), Vector2(8, 98)), ink)
	draw_rect(Rect2(at + Vector2(-2, -96), Vector2(4, 96)), Color8(176, 178, 190))
	draw_rect(Rect2(at + Vector2(0, -96), Vector2(2, 96)), Color8(120, 122, 138))
	for k in 16:
		var x := -6.0 - k * 4.0
		var y := roundf((-92.0 + sin(clock * 7.0 - k * 0.42) * k * 0.55 + k * 0.35) / 2.0) * 2.0
		var high := 20.0 - floorf(k / 4.0) * 2.0
		var c := Color8(238, 126, 52) if int(k / 4.0) % 2 == 0 else Color8(250, 246, 238)
		draw_rect(Rect2(at + Vector2(x - 2, y - 2), Vector2(6, high + 4)), ink)
		draw_rect(Rect2(at + Vector2(x, y), Vector2(4, high)), c)
		draw_rect(Rect2(at + Vector2(x, y + high - 4), Vector2(4, 4)), c.darkened(0.22))
	draw_rect(Rect2(at + Vector2(-6, -94), Vector2(4, 24)), Color8(92, 92, 108))
