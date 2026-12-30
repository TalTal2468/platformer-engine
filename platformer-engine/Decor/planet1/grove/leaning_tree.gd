class_name LeaningTree extends GrovePuzzle
## A dead giant that only stands because three old roots still hold it. It leans to whichever side the cadet stands on, and swings
## like a pendulum: change sides in time with it, and it swings further. Each root tears a little later than the one before.
## With the last one gone it goes over, and lies against the cliff: a way up. The node is its foot.

const ART := preload("res://Assets/Planet1/grove/leaner.png")
const STIFF := 4.7                           ## a full swing takes 2.9 s
const DRAG := 0.4
const ARM := 235.0                            ## standing this far out leans it by 1
const ANGLE := 0.054                         ## ... which is this much (rad)
const DOWN := 0.938                          ## how it lies in the end
const TALL := 990.0
@export var tears: PackedFloat32Array = [1.0, 1.9, 2.7]      ## how far it has to swing for each root
@export var post := Vector2(-330, -420)                       ## where the roots are fast, the lowest one

var lean := 0.0
var speed := 0.0
var torn := 0
var going := false                             # over it goes
var angle := 0.0
var limbs: Array = []
var ramp: CollisionShape2D
var step: CollisionPolygon2D                  # the foot of it is solid, so one can just walk on
var stood: RootLimb = null
var since := 9.0                               # since the last root tore
var most := 0.0                                # how far it swung lately

func set_up() -> void:
	limbs = parts(RootLimb)
	for l: RootLimb in limbs: l.set_meta("rest", l.position)
	var body := StaticBody2D.new()
	ramp = CollisionShape2D.new()
	var s := SegmentShape2D.new()
	s.a = Vector2(-4, -46)                          # (below that, the solid foot)
	s.b = Vector2(-32, -TALL).rotated(DOWN) + Vector2(0, 3)
	ramp.shape = s
	ramp.one_way_collision = true
	ramp.disabled = true
	body.add_child(ramp)
	step = CollisionPolygon2D.new()
	step.polygon = PackedVector2Array([Vector2(-76, 2), Vector2(40, -81), Vector2(40, 2)])
	step.disabled = true
	body.add_child(step)
	add_child(body)

func restore() -> void:
	torn = tears.size()
	angle = DOWN
	ramp.set_deferred("disabled", false)
	step.set_deferred("disabled", false)
	for l: RootLimb in limbs: drop_limb(l)

func drop_limb(l: RootLimb) -> void:
	l.visible = false
	for c in l.get_children(): if c is CollisionShape2D: c.set_deferred("disabled", true)

func work(delta: float) -> void:
	since += delta
	if solved: return
	if going:
		speed += 2.4 * sin(angle) * delta
		angle += speed * delta
		if angle >= DOWN: land()
		return
	var on: RootLimb = null
	for l: RootLimb in limbs:
		if player.is_on_floor() and absf(player.global_position.y - l.global_position.y) < 12.0 and absf(player.global_position.x - l.global_position.x) < l.wide / 2.0 + 14.0: on = l
	var push := (player.global_position.x - global_position.x) / ARM if on else 0.0
	if on and stood == null:                          # landing on it gives it a knock
		speed += push * 0.35
		Sfx.play_part(self, "tree_fall", -30.0, 0.2, 0.7, 1.5)
	stood = on
	speed += (STIFF * (push - lean) - DRAG * speed) * delta
	lean += speed * delta
	most = maxf(most * (1.0 - delta * 0.25), lean)
	angle = lean * ANGLE
	for l: RootLimb in limbs: l.position = (l.get_meta("rest") as Vector2).rotated(angle)
	if torn < tears.size() and lean >= tears[torn] and speed > 0.0: tear()

func tear() -> void:
	torn += 1
	since = 0.0
	Sfx.play_part(self, "tree_fall", -13.0, 0.3, 1.1, 1.25)
	Puff.burst(self, hold(torn - 1), Vector2(12, 12), 16, Color8(126, 62, 62), 0.7, Vector2(40, 150), 180.0, 300.0, Vector2(2, 4), 1.0)
	if torn < tears.size():
		if torn == 1: MiningState.say(self, "One of the roots tore! It swings further now.")
		return
	going = true
	speed = maxf(speed * ANGLE, 0.12)
	for l: RootLimb in limbs: drop_limb(l)
	MiningState.say(self, "It's going!")
	Sfx.play_part(self, "tree_fall", -8.0, 0.0, 3.4, 0.7)

func land() -> void:
	angle = DOWN
	going = false
	var me := to_local(player.global_position)
	var foot := Vector2(-44, 0).rotated(DOWN)
	var top := Vector2(-32, -TALL).rotated(DOWN)
	var line := lerpf(foot.y, top.y, clampf((me.x - foot.x) / (top.x - foot.x), 0.0, 1.0))
	if me.x > foot.x and me.x < top.x and me.y > line - 6.0 and me.y < line + 70.0: player.global_position.y = to_global(Vector2(0, line)).y - 4.0
	ramp.set_deferred("disabled", false)
	step.set_deferred("disabled", false)
	Sfx.play_part(self, "stones_falling", -11.0, 0.0, 2.0, 0.7)
	for u: float in [0.0, 0.5, 0.95]: Puff.burst(self, Vector2(0, -TALL * u).rotated(DOWN), Vector2(70, 20), 26, Color8(168, 152, 138), 1.0, Vector2(40, 170), 180.0, 60.0, Vector2(4, 6), 0.8)
	finish()

func hold(i: int) -> Vector2: return Vector2(-34, -300.0 - i * 160.0).rotated(angle)

func _draw() -> void:
	for i in tears.size():
		var from := post + Vector2(0, -i * 170.0)
		if i >= torn:
			var tight := clampf(lean / tears[i], 0.0, 1.0)
			var shake := 2.0 * sin(clock * 50.0 + i) * smoothstep(0.7, 1.0, tight)
			for q: Array in [[10.0, Color8(62, 34, 34)], [6.0, Color8(126, 62, 62)], [2.0, Color8(176, 104, 92)]]: GroveKit.cord(self, from, hold(i) + Vector2(0, shake), 40.0 * (1.0 - tight), q[1], q[0])
		else:
			for q: Array in [[10.0, Color8(62, 34, 34)], [6.0, Color8(126, 62, 62)]]: GroveKit.cord(self, from, from + Vector2(16.0 * sin(clock * 1.6 + i) + 6.0, 170.0), 0.0, q[1], q[0])
	draw_rect(Rect2(-64, -10, 128, 18), Color8(62, 34, 34))
	draw_set_transform(Vector2.ZERO, angle)
	draw_texture_rect(ART, Rect2(-120, -1012, 240, 1024), false)
	draw_set_transform(Vector2.ZERO)

func draw_glow() -> void:
	if solved or going or absf(player.global_position.x - global_position.x) > 1100.0: return
	var r := 500.0                                       # a knot in the wood that glows, and the marks it has to swing to
	for i in tears.size():
		var at := Vector2(0, -r).rotated(tears[i] * ANGLE * 1.6)
		var c := GroveKit.GLOW if i < torn else GroveKit.SAP
		for k in 8: glow.draw_rect(Rect2((at + Vector2.from_angle(TAU * k / 8.0) * 12.0 - Vector2(2, 2)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(c, 0.9 if i <= torn else 0.35))
	var top := Vector2(0, -r).rotated(maxf(most, 0.0) * ANGLE * 1.6)
	glow.draw_rect(Rect2(top - Vector2(2, 10), Vector2(4, 20)), Color(GroveKit.PALE, 0.4))                # how far it got just now
	var now := Vector2(0, -r).rotated(lean * ANGLE * 1.6)
	glow.draw_rect(Rect2(now - Vector2(8, 8), Vector2(16, 16)), Color(GroveKit.PALE, 0.25))
	glow.draw_rect(Rect2(now - Vector2(4, 4), Vector2(8, 8)), GroveKit.PALE)

func eye() -> Dictionary:
	var to_right := speed > 0.0 or absf(lean) < 0.15
	var best: RootLimb = null
	for l: RootLimb in limbs: if (l.position.x > 0.0) == to_right and (best == null or absf(l.position.x) > absf(best.position.x)): best = l
	return {"title": title, "goal": goal, "pieces": limbs.map(func(l: RootLimb) -> Array: return [l.global_position, "BRANCH"]), "steps": [[best.global_position + Vector2(0, -40), "GO WHERE IT IS SWINGING"]], "done": torn, "of": tears.size()}
