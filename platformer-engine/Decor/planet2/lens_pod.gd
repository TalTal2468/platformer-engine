class_name LensPod extends Pushable
## A caged block of glass with a half-silvered pane across it: pushed like any box, along its rail. It clicks into the
## rail's marks and stops there a moment; keep pushing and it goes on. Light coming at it from the side goes on through
## and also straight up out of its top (LanternRoom casts the light).

var marks := PackedFloat32Array()  # where it clicks in
var rail := Vector2(-INF, INF)     # how far it goes, left and right
var caught := 0.0                  # seconds it stays put yet
var last := INF                    # the mark it clicked into last
var lit := false:
	set(v):
		if v == lit: return
		lit = v
		$Art.frame = 1 if lit else 0
var locked := false

func _ready() -> void:
	setup.call_deferred()

func setup() -> void:                    # (the cadet comes later in the level than the map)
	player = get_tree().get_first_node_in_group("player")
	if player: super._ready()

func _physics_process(delta: float) -> void:
	if locked or player_dying or player == null: return
	caught -= delta
	if not pushed_this_frame:
		var d := held_to(velocity.x * delta)
		if caught > 0.0 or d != velocity.x * delta:      # sliding on, it reaches a mark or the rail's end
			move_and_collide(Vector2(d, 0))
			velocity.x = 0.0
	super._physics_process(delta)
	for i in get_slide_collision_count():              # it never settles on the cadet's head
		var c := get_slide_collision(i)
		if c.get_collider() is Player and c.get_normal().y < -0.5:
			var side := signf(global_position.x - (c.get_collider() as Player).global_position.x)
			move_and_collide(Vector2((side if side != 0.0 else 1.0) * 200.0 * delta, 0.0))

## How much of a move of `d` it makes: only up to the next mark, or the rail's end.
func held_to(d: float) -> float:
	if caught > 0.0: return 0.0
	if absf(global_position.x - last) > 12.0: last = INF
	for x in marks:
		var to := x - global_position.x
		if x != last and d != 0.0 and (absf(to) < 0.6 or (to * d > 0.0 and absf(to) <= absf(d))):
			caught = 0.45
			last = x
			Sfx.play(self, TritusSfx.sound("tick"), -12.0)
			return to
	return clampf(d, minf(rail.x - global_position.x, 0.0), maxf(rail.y - global_position.x, 0.0))

func push(velocity_x: float, delta: float) -> float:
	if locked: return 0.0
	var d := held_to(velocity_x * delta)
	if absf(d) < 0.01:
		velocity.x = 0.0
		return 0.0
	var moved := super.push(d / delta, delta)
	if caught > 0.0: velocity.x = 0.0
	return moved

func reset_box() -> void:
	if locked: return
	caught = 0.0
	super.reset_box()
