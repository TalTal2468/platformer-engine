class_name YardCell extends LensPod
## The power cell in the floating yard: pushed like any box, far too heavy to swim with. In the water it sinks, and the
## yard's crane brings it back to where it stood.

const STEP := 10

var sunk := 0.0
var surface := INF

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if locked or player == null: return
	sunk = sunk + delta if global_position.y - 6.0 > surface else 0.0
	if sunk > 0.9:
		sunk = 0.0
		reset_box()
		Puff.burst(get_parent(), global_position, Vector2(24, 24), 18, SeaLab.GLOW, 0.7, Vector2(20, 90), 180.0, 0.0, Vector2(2, 5), 0.8)
		MiningState.say(self, "Too heavy for that. It'll need more float under it.")

## Its runners take a small step (a raft never lies quite level with the quay).
func push(velocity_x: float, delta: float) -> float:
	if not locked and velocity_x != 0.0:
		var on := Vector2(signf(velocity_x) * 3.0, 0.0)
		if test_move(global_transform, on):
			for k in range(2, STEP + 1, 2):
				if test_move(global_transform, Vector2(0, -k)): break
				if not test_move(global_transform.translated(Vector2(0, -k)), on):
					global_position.y -= k
					break
	return super.push(velocity_x, delta)
