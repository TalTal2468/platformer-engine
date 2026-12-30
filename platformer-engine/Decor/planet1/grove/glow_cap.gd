@tool
class_name GlowCap extends Node2D
## A cap that throws the cadet up when they land on it, and then goes dark. The node is the top of the cap.

@export var gold := false              ## throws twice as high
@export var stalk := 90.0              ## how far down to the ground
@export var arm := 0.0                 ## grows from a trunk that far to the side instead
@export var starts_lit := true
@export var tied: NodePath             ## the cap that switches along with it

const POWER := 900.0
const GOLD_POWER := 1250.0
const HALF := 52.0

var lit := true
var press := 0.0
var bright := 1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lit = starts_lit
	bright = 1.0 if lit else 0.0

func power() -> float: return GOLD_POWER if gold else POWER

func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	press = move_toward(press, 0.0, delta * 3.4)
	var was := bright
	bright = move_toward(bright, 1.0 if lit else 0.0, delta * 5.0)
	if press > 0.0 or bright != was: queue_redraw()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h).abs(), c)

func _draw() -> void:
	var dip := roundf(14.0 * sin(press * PI * 2.0) * press / 2.0) * 2.0
	var stem := [Color8(120, 140, 156), Color8(200, 220, 230), Color8(236, 246, 250)]
	if arm != 0.0:
		var n := int(absf(arm) / 8.0)
		for i in n:
			var u := float(i) / n
			var y := snappedf(14.0 + dip * (1.0 - u) + 26.0 * u * u, 2.0)
			var t := 8.0 + 14.0 * u
			b(signf(arm) * i * 8.0, y, signf(arm) * 8.0, t, stem[0])
			b(signf(arm) * i * 8.0, y + 2, signf(arm) * 8.0, t * 0.5, stem[1])
			b(signf(arm) * i * 8.0, y, signf(arm) * 8.0, 2, stem[2])
	else:
		var y := 12.0
		while y < stalk:
			var x := snappedf(3.0 * sin(y * 0.06 + position.x), 2.0) * (1.0 if y < stalk - 30.0 else 0.4)
			var w := 14.0 + 12.0 * exp((y - stalk) / 14.0)
			b(x - w / 2.0 - 2, y + (dip if y < stalk * 0.5 else 0.0), w + 4, 6, stem[0])
			b(x - w / 2.0, y + (dip if y < stalk * 0.5 else 0.0), w, 6, stem[1])
			b(x - w / 2.0, y + (dip if y < stalk * 0.5 else 0.0), 4, 6, stem[2])
			y += 6.0
	# the cap, like the small ones in ARCADIA's caves: flat, in two or three blues. Wide while it is lit, folded down when it is dark
	var on: Array = [Color8(196, 118, 44), Color8(255, 190, 84), Color8(255, 232, 164)] if gold else [Color8(62, 146, 200), Color8(110, 200, 255), Color8(180, 236, 255)]
	var off := [Color8(52, 74, 92), Color8(74, 104, 122), Color8(100, 132, 146)]
	var w := snappedf(lerpf(30.0, HALF, bright) + dip * 0.5, 2.0)
	var h := snappedf(lerpf(30.0, 22.0, bright) - dip * 0.4, 2.0)
	for q: Array in [[0.56, 0.0, 0.3, 2], [0.82, 0.24, 0.3, 2], [1.0, 0.5, 0.32, 1], [0.92, 0.78, 0.22, 0]]:
		var half := snappedf(w * q[0], 2.0)
		b(-half, snappedf(dip + h * q[1], 2.0), half * 2.0, snappedf(h * q[2] + 1.0, 2.0), (off[q[3]] as Color).lerp(on[q[3]], bright))
	for s: float in [-0.44, 0.1, 0.5]: b(snappedf(s * w, 2.0), snappedf(dip + h * 0.3, 2.0), 10, 4, (off[1] as Color).lerp(on[1], bright))
