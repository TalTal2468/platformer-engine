class_name SpoolRing extends HookRing
## A ring under one of ASTRA-4's winches. Hang on (C held), and S lets the line out, W takes it in, A and D swing. Let go of C, and one flies
## the way one swung. Its brake is slow to give way: it holds twice as long as a plain ring.
@export var line := 600.0                     ## how much of it there is
const DRIVE := 950.0
const PULL := 1800.0
const REEL := 330.0
static var told := false
var out := 40.0
var going := Vector2.ZERO
var want := Vector2.ZERO
var was := Vector2.INF
var turn := 0.0

func bear(delta: float) -> bool: return super(delta * 0.5)

func swing(player: Player, chest: Vector2, delta: float) -> void:
	var from := chest - global_position
	if was == Vector2.INF:                                       # just caught
		out = clampf(from.length(), 40.0, line)
		going = player.velocity * 0.25
		if not told:
			told = true
			Field.notice.emit("S  LET THE LINE OUT   /   W  TAKE IT IN   /   A D  SWING   /   LET GO OF C TO FLY")
	else:
		var real := (chest - was) / maxf(delta, 0.001)
		if real.distance_to(want) > 90.0: going = real * 0.4      # against the rock
	var reel := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	var before := out
	out = clampf(out + reel * REEL * delta, 40.0, line)
	if out != before:
		if int(turn) != int(turn + absf(out - before) / 26.0): Sfx.play(self, ShipSfx.blip(150.0 + out * 0.1), -30.0)
		turn += absf(out - before) / 26.0
	going += Vector2(Input.get_axis("left", "right") * DRIVE * clampf(1.2 - absf(from.x) / maxf(out, 1.0), 0.2, 1.0), PULL) * delta
	going *= 1.0 - 0.35 * delta
	var to := from + going * delta
	to = to.normalized() * out
	want = (to - from) / delta
	var along := to.normalized()
	going -= along * going.dot(along)                            # the rope takes the rest
	was = chest
	player.velocity = want.limit_length(1100.0) - Vector2(0, player.gravity * delta * player.gravity_direction)

## Where to, and how fast, once C comes up.
func thrown(keys: Vector2) -> Vector2:
	var v := going * 1.05 + Vector2(keys.x * 120.0, -240.0 if going.y < 120.0 else -120.0)
	was = Vector2.INF
	return v.limit_length(980.0)

func _draw() -> void:
	super()
	var up := -chain - 6.0                                      # the drum above it, that turns as the line runs
	box(-20, up - 22, 40, 26, INK)
	box(-18, up - 20, 36, 22, Color8(232, 122, 58).darkened(0.12))
	box(-18, up - 20, 36, 4, Color8(250, 176, 110))
	for k in 4: box(-14 + k * 8, up - 14, 4, 14, IRON if (k + int(turn)) % 2 else LIGHT)
	box(20, up - 12 + 4.0 * sin(turn), 8, 6, INK)
