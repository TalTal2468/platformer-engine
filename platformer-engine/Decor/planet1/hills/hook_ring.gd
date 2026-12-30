class_name HookRing extends Node2D
## An iron ring for a grappling hook (the Hook Suit, see SuitPower). C with a direction pulls the cadet to it. Let go of C at once and
## they fly on the way the keys point; keep it down and they hang there, and fly when it comes up. And the hook is ready again.
## No hook holds for ever: after GRIP seconds it slips off, and that ring has to be left alone for a moment.
## loose: it only takes one pull, and tears off whoever hangs on for too long. (It is mended by whatever it belongs to.)

signal caught
signal torn_off
@export var loose := false
@export var chain := 60.0             ## how long it hangs down from what holds it (0: hammered into the rock)
@export var tag := false              ## an orange marker of ASTRA-4's on it

const HOLDS := 1.7                    # seconds a loose one takes
const GRIP := 5.0                     # ... and the others, before the hook slips
const IRON := Color8(92, 92, 108)
const LIGHT := Color8(176, 178, 190)
const INK := Color8(44, 40, 52)
const RUST := Color8(176, 100, 64)
var shut := false                     # out of reach for now
var weak := false                     # gives way the moment there is weight on it
var torn := false
var strain := 0.0
var tired := false                    # the hook slipped off: not again before it has cooled down
var bearing := false
var speed := Vector2.ZERO             # when it is carried along
var aimed := 0.0
var sway := 0.0
var fall := 0.0
var clock := 0.0
var ring_k := 1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("hook_rings")
	clock = global_position.x * 0.01

func open() -> bool: return is_visible_in_tree() and not torn and not shut and not tired
func on_catch() -> void:
	sway = 1.0
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -15.0)
	caught.emit()
	if weak: tear()

## Every moment somebody hangs on it. False: it is off.
func bear(delta: float) -> bool:
	if not open(): return false
	if not loose and strain < GRIP - 1.5 and strain + delta >= GRIP - 1.5: Sfx.play_part(self, "train_screech", -30.0, 0.4, 0.35, 1.9)
	strain += delta
	bearing = true
	sway = maxf(sway, 0.5)
	if not loose and strain > GRIP:
		tired = true
		Sfx.play(self, Sfx.knock(), -14.0)
		Puff.burst(get_parent(), get_parent().to_local(global_position), Vector2(4, 4), 6, Color8(255, 220, 140), 0.4, Vector2(60, 160), 180.0, 500.0, Vector2(2, 4), 0.95)
		return false
	if loose and strain > HOLDS: tear()
	return not torn

func let_go() -> void:
	sway = 1.0
	bearing = false
	if loose and not torn: tear()

func tear() -> void:
	torn = true
	fall = 0.0
	Sfx.play_part(self, "stones_falling", -16.0, randf_range(0.0, 0.8), 0.5, 1.7)
	Puff.burst(get_parent(), get_parent().to_local(global_position), Vector2(6, 6), 9, LIGHT, 0.6, Vector2(40, 150), 180.0, 420.0, Vector2(2, 4), 0.9)
	torn_off.emit()

func mend() -> void:
	torn = false
	tired = false
	strain = 0.0

func _process(delta: float) -> void:
	clock += delta
	aimed = move_toward(aimed, 0.0, delta * 5.0)
	sway = move_toward(sway, 0.12, delta * 0.7)
	if not bearing: strain = maxf(strain - delta * 2.0, 0.0)
	if strain == 0.0: tired = false
	if torn: fall += delta
	ring_k = move_toward(ring_k, 0.0 if torn else 1.0, delta * 3.0)
	queue_redraw()

func box(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(snappedf(x, 2.0), snappedf(y, 2.0), w, h), c)

func _draw() -> void:
	var push := sin(clock * 3.0) * 5.0 * sway
	var shake := (2.0 if fmod(clock, 0.12) < 0.06 else -2.0) if loose and strain > HOLDS * 0.45 or bearing and not loose and strain > GRIP - 1.5 else 0.0
	var n := int(chain / 10.0)
	for i in n:                                                      # the chain, from the top down; a torn one is drawn up a little
		var y := -chain + i * 10.0
		if torn and i > n * 0.55 + 2.0 * sin(clock): break
		var x := push * float(i) / maxf(n, 1.0) + shake
		if i % 2 == 0:
			box(x - 3, y, 6, 10, INK); box(x - 1, y + 2, 2, 6, IRON.lightened(0.2))
		else: box(x - 1, y, 2, 10, LIGHT if not loose else RUST)
	if chain <= 0.0:                                                 # hammered in: a bolt, and its shadow on the rock
		box(-8, -14, 16, 12, INK); box(-6, -12, 12, 8, IRON); box(-6, -12, 12, 2, LIGHT)
	if torn:
		if fall < 1.2: ring(Vector2(push, 900.0 * fall * fall), RUST, 1.0 - fall * 0.8)
		return
	if ring_k < 1.0: return
	var at := Vector2(push + shake, 0)
	if aimed > 0.0: for r: float in [30.0, 22.0]: draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Color(1.0, 0.9, 0.6, 0.10 * aimed))
	ring(at, RUST if loose else LIGHT, 0.45 if tired else 1.0)
	if not loose and strain > 0.0:                                   # how much longer the hook holds: a mark for every second
		for i in int(GRIP):
			var full := clampf(GRIP - strain - i, 0.0, 1.0) if not tired else 0.0
			var c := Color8(255, 150, 70) if strain > GRIP - 1.5 else Color(0.45, 0.98, 0.86)      # (no kits in here: tests load this class early)
			draw_rect(Rect2(at.x - 38, at.y + 16 - i * 9, 10, 7), INK)
			draw_rect(Rect2(at.x - 36, at.y + 18 - i * 9, 6, 3), Color(c, 0.18 + 0.82 * full))
	if tag: for i in 5: box(at.x + 10 + i * 5, at.y - 6 + 3.0 * sin(clock * 5.0 - i * 0.8), 5, 12 - i, Color8(232, 122, 58) if i % 4 != 1 else Color8(250, 226, 190))

func ring(at: Vector2, c: Color, a: float) -> void:
	for q: Array in [[-6, -12, 12, 4], [-10, -8, 4, 4], [6, -8, 4, 4], [-12, -4, 4, 8], [8, -4, 4, 8], [-10, 4, 4, 4], [6, 4, 4, 4], [-6, 8, 12, 4]]:
		draw_rect(Rect2((at + Vector2(q[0] - 2, q[1] - 2)).snapped(Vector2(2, 2)), Vector2(q[2] + 4, q[3] + 4)), Color(INK, a))
	for q: Array in [[-6, -12, 12, 4], [-10, -8, 4, 4], [6, -8, 4, 4], [-12, -4, 4, 8], [8, -4, 4, 8], [-10, 4, 4, 4], [6, 4, 4, 4], [-6, 8, 12, 4]]:
		draw_rect(Rect2((at + Vector2(q[0], q[1])).snapped(Vector2(2, 2)), Vector2(q[2], q[3])), Color(c if q[1] < 4 else c.darkened(0.3), a))
