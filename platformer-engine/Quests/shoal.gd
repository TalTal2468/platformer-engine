class_name Shoal extends QuestThing
## LOST SHOALS: silver fish that swim away from the cadet, all together. Get behind them and push them into the coral ring
## (`ring`, in the level). Gently: rushed, they scatter for a moment and dart off sideways.

@export var ring := Vector2.ZERO
const HOW_MANY := 9
const FEELS := 250.0
const WIDE := 84.0                 # how near the ring's middle counts
const TOP := 150.0                 # it stays this deep, so one can always get above it
var fish_at := PackedVector2Array()
var fish_way := PackedFloat32Array()
var speed := Vector2.ZERO
var fright := 0.0
var inside := 0.0
var side := 1.0
var ground: SeaFloor
var cheer := 0.0
var start := Vector2.ZERO

func _ready() -> void:
	super()
	for i in HOW_MANY:
		fish_at.append(spot(i))
		fish_way.append(1.0)
	start = global_position
	if gone(): global_position = ring
	add_to_group("shoals")

func spot(i: int) -> Vector2:
	var wide := 1.0 + fright * 1.2
	return Vector2(sin(i * 2.4 + clock * 0.35) * 42.0, cos(i * 1.7 + clock * 0.6) * 20.0) * wide
func near() -> bool: return false                # nothing to press: it is done by swimming
func awake() -> float: return 2600.0

func live(delta: float) -> void:
	if ground == null: ground = get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	var me := player.global_position + Vector2(0, -25)
	var off := global_position - me
	var d := off.length()
	if d < 420.0: Wildlife.meet("shoal")
	var want := Vector2(sin(clock * 0.4) * 16.0, cos(clock * 0.7) * 8.0)
	if gone():
		want = (ring - global_position) * 1.2 + Vector2(sin(clock * 0.9) * 34.0, 0)
		cheer = move_toward(cheer, 0.0, delta * 0.5)
	elif d < FEELS and player.in_water:
		var push := 1.0 - d / FEELS
		if d < 130.0 and player.velocity.length() > 300.0 and fright <= 0.05:
			fright = 1.0
			side = 1.0 if randf() < 0.5 else -1.0
			Sfx.play_part(self, "fish_splash", -20.0, 0.0, 0.4, 1.7)
		var way := off.normalized()
		way = way.rotated(side * 0.9 if fright > 0.4 else sin(clock * 1.3) * 0.55)      # never quite straight ahead
		want += way * (90.0 + 300.0 * push)
	if not gone() and ring.distance_to(global_position) < 210.0 and fright <= 0.4: want += (ring - global_position).normalized() * 110.0      # it sees the ring
	if not gone() and d > 560.0: want += (start - global_position).limit_length(90.0)                  # left alone, it drifts back
	if not gone() and global_position.distance_to(ring) > 860.0: want = want * 0.3 + (ring - global_position).normalized() * 300.0      # it doesn't leave its water
	if not gone() and ring.distance_to(global_position) < WIDE:      # it likes it there: it lets itself be stopped
		want = want * 0.35 + (ring - global_position) * 1.6
		inside += delta
		if inside > 0.7 and wanted():
			Quests.collect(quest, name)
			cheer = 1.0
			Sfx.play_part(self, "start_chime", -18.0, 0.0, 1.2, 1.3)
			Puff.burst(get_parent(), ring, Vector2(60, 40), 18, Color(0.8, 1.0, 1.0), 1.2, Vector2(20, 80), 180.0, -90.0, Vector2(2, 4), 0.8)
			if Quests.ready_to_hand_in(quest): Wildlife.befriend("shoal")
	else: inside = 0.0
	fright = move_toward(fright, 0.0, delta * 0.8)
	speed = speed.lerp(want, 1.0 - exp(-4.0 * delta))
	if not wanted() and not gone(): speed = speed.limit_length(110.0)             # without the quest it only makes room
	var to := global_position + speed * delta
	var low := (ground.height_at(to.x) if ground else 9999.0) - 60.0
	to.y = clampf(to.y, TOP, maxf(low, TOP))
	var hit := PhysicsPointQueryParameters2D.new()                                  # not into the rocks
	hit.exclude = [player.get_rid()]
	hit.position = to + speed.normalized() * 40.0
	if get_world_2d().direct_space_state.intersect_point(hit, 1).is_empty(): global_position = to
	else:
		hit.position = Vector2(global_position.x, to.y - 50.0)
		global_position.y = maxf(global_position.y - 120.0 * delta, TOP) if get_world_2d().direct_space_state.intersect_point(hit, 1).is_empty() else global_position.y
		speed.x = 0.0
	for i in fish_at.size():
		var goal := spot(i) + speed * 0.12
		var step := (goal - fish_at[i]) * minf(delta * (2.4 + i % 3), 1.0)
		fish_at[i] += step
		var face := signf(speed.x + step.x * 20.0) if absf(speed.x + step.x * 20.0) > 14.0 else fish_way[i]
		fish_way[i] = face

static func fish(c: CanvasItem, at: Vector2, k: float, tint: Color, right: bool) -> void:
	var s := 1.0 if right else -1.0
	var p := at.snapped(Vector2(k, k))
	for q: Array in [[-3, -1, 6, 2, tint], [-2, -2, 4, 1, tint.lightened(0.4)], [-1, 1, 3, 1, tint.darkened(0.35)], [-5, -2, 2, 1, tint.darkened(0.2)], [-5, 1, 2, 1, tint.darkened(0.2)], [2, -1, 1, 1, Color(0.08, 0.1, 0.2)]]:
		c.draw_rect(Rect2(p + Vector2(float(q[0]) if s > 0.0 else -float(q[0]) - float(q[2]), q[1]) * k, Vector2(q[2], q[3]) * k), q[4])

func _draw() -> void:
	var r := ring - global_position
	var on := wanted()
	var base := r.y + ((ground.height_at(ring.x) - ring.y) if ground else 60.0)
	var pink := Color8(226, 108, 128) if not gone() else Color8(250, 146, 142)
	for coat in 3:                                             # the coral ring: two horns that nearly meet over the middle
		for side: float in [-1.0, 1.0]: for i in 30:
			var u := i / 29.0
			var a := PI * 0.5 + side * (0.12 + u * 2.72)
			var p := (r + Vector2(cos(a) * 94.0, sin(a) * 80.0)).snapped(Vector2(2, 2))
			var w := roundf((22.0 - u * 14.0 + sin(i * 1.7) * 2.0) / 2.0) * 2.0
			match coat:
				0: draw_rect(Rect2(p - Vector2(w, w) / 2.0 - Vector2(2, 2), Vector2(w + 4, w + 4)), pink.darkened(0.62))
				1:
					draw_rect(Rect2(p - Vector2(w, w) / 2.0, Vector2(w, w)), pink.darkened(0.22))
					if i % 4 == 1 and u > 0.12:                 # buds, all the way along its back
						var out := Vector2(cos(a), sin(a))
						for k in 4: draw_rect(Rect2((p + out * (w / 2.0 + k * 4.0) - Vector2(3, 3)).snapped(Vector2(2, 2)), Vector2(6, 6)), pink.darkened(0.3 - k * 0.12))
				2:
					draw_rect(Rect2(p - Vector2(w, w) / 2.0, Vector2(w - 4.0, w / 2.0)), pink.lightened(0.12))
					if i % 3 == 0: draw_rect(Rect2(p + Vector2(-2, 2), Vector2(4, 2)), pink.darkened(0.45))
	draw_rect(Rect2(roundf(r.x) - 34, base - 8.0, 68, 12), Color8(74, 66, 84)); draw_rect(Rect2(roundf(r.x) - 30, base - 8.0, 60, 4), Color8(118, 106, 122))
	if on:                                                    # where they should go
		for i in 20:
			var q := (r + Vector2.from_angle(i * TAU / 20.0 + clock * 0.4) * (58.0 + sin(clock * 2.0) * 4.0)).snapped(Vector2(4, 4))
			draw_rect(Rect2(q, Vector2(4, 4)), Color(PixelUI.GOLD, 0.35 + 0.35 * sin(clock * 3.0 + i)))
	for i in fish_at.size():
		var p := fish_at[i]
		fish(self, p, 2.0, Color8(176, 206, 224).lerp(Color.WHITE, cheer), fish_way[i] > 0.0)
	if on and player and player.global_position.distance_to(global_position) < 520.0:       # how frightened they are
		if fright > 0.05: draw_string(PixelUI.font(), Vector2(-4, -52), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.BAD)
func pointed() -> bool: return false
