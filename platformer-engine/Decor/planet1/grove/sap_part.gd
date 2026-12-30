class_name SapPart extends Node2D
## One piece of the sap's way down the tree (see SapWorks): the TAP it is poured from, a FORK that sends it left or right, a BASIN
## where it sets into a block of amber one can stand on.

enum Kind {TAP, FORK, BASIN}
@export var kind := Kind.BASIN
@export var left: NodePath               ## a fork's two ways; a tap's only one
@export var right: NodePath
@export var over: NodePath               ## where a full basin's sap runs on to
@export var needed := false              ## this basin has to be full
@export var wide := 130.0
@export var high := 90.0                 ## how high its amber stands
@export var handle := 0.0                ## a fork's root to pull hangs that far down
@export var to_right := false

var full := false
var level := 0.0                         # how far it has set (0..1)
var turn := 0.0
var body: StaticBody2D
var shape: CollisionShape2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	turn = 1.0 if to_right else -1.0
	if kind != Kind.BASIN: return
	body = StaticBody2D.new()
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(wide - 8.0, high)
	shape.shape = r
	shape.position = Vector2(0, -high / 2.0)
	shape.disabled = true
	body.add_child(shape)
	add_child(body)

## Solid only once it is all there and nobody stands in it: whoever does is lifted up on top.
func set_solid(p: Player, delta: float) -> void:
	level = move_toward(level, 1.0 if full else 0.0, delta * (1.1 if full else 2.2))
	var d := p.global_position - global_position
	var within := absf(d.x) < wide / 2.0 + 14.0 and d.y > -high + 1.0 and d.y < 40.0
	if full and within and shape.disabled and absf(d.x) < wide / 2.0 - 4.0:
		p.global_position.y = minf(p.global_position.y, global_position.y - high * level - 1.0)
		p.velocity.y = minf(p.velocity.y, 0.0)
	if full and level >= 1.0 and shape.disabled and not within: shape.set_deferred("disabled", false)
	if not full and not shape.disabled: shape.set_deferred("disabled", true)

func _process(delta: float) -> void:
	if kind == Kind.FORK:
		turn = move_toward(turn, 1.0 if to_right else -1.0, delta * 6.0)
	queue_redraw()

func _draw() -> void:
	var ink := Color8(52, 28, 26)
	match kind:
		Kind.BASIN:
			var h := snappedf(high * smoothstep(0.0, 1.0, level), 2.0)
			if h > 0.0:
				var w := wide - 8.0
				draw_rect(Rect2(-w / 2.0, -h, w, h), Color(0.86, 0.5, 0.14, 0.86))
				draw_rect(Rect2(-w / 2.0 + 6, -h + 6, w - 12, maxf(h - 12, 0)), Color(0.98, 0.7, 0.26, 0.75))
				draw_rect(Rect2(-w / 2.0, -h, w, 4), Color(1.0, 0.95, 0.7))
				draw_rect(Rect2(-w / 2.0, -h, 4, h), Color(1.0, 0.9, 0.6, 0.8))
				for k in 7:                                 # bubbles and an old leaf in it
					var p := Vector2(fposmod(sin(k * 9.1 + position.x) * 57.0, 1.0) - 0.5, fposmod(sin(k * 4.7) * 31.0, 1.0))
					if p.y * high < h - 14.0: draw_rect(Rect2(snappedf(p.x * (w - 24), 2.0), snappedf(-p.y * high - 8, 2.0), 4, 4), Color(1, 0.97, 0.8, 0.8))
				for k in 3: draw_rect(Rect2(-w * 0.3 + k * 12, -h + 14, 6, maxf(h - 30.0 - k * 14, 0)), Color(1, 1, 0.9, 0.22))
			for s: float in [-1.0, 1.0]:                      # the lip of the basin
				draw_rect(Rect2(s * wide / 2.0 - 10, -14, 20, 18), ink)
				draw_rect(Rect2(s * wide / 2.0 - 8, -12, 16, 14), Color8(150, 90, 46))
				draw_rect(Rect2(s * wide / 2.0 - 8, -12, 16, 4), Color8(214, 150, 84))
			draw_rect(Rect2(-wide / 2.0, 0, wide, 6), ink)
		Kind.TAP, Kind.FORK:
			if kind == Kind.TAP or handle > 0.0:
				var y := 0.0
				while y < handle:                          # the root to pull
					draw_rect(Rect2(snappedf(3.0 * sin(y * 0.04 + position.x), 2.0) - 3, y, 8, 8), ink)
					draw_rect(Rect2(snappedf(3.0 * sin(y * 0.04 + position.x), 2.0) - 1, y, 4, 8), Color8(178, 118, 66))
					y += 8.0
				draw_rect(Rect2(-10, handle - 4, 22, 14), ink)
				draw_rect(Rect2(-8, handle - 2, 18, 10), Color8(224, 160, 88))
			if kind == Kind.TAP:
				draw_rect(Rect2(-34, -44, 68, 50), ink)
				draw_rect(Rect2(-30, -40, 60, 42), Color8(120, 68, 38))
				draw_rect(Rect2(-30, -40, 60, 6), Color8(196, 130, 72))
				draw_rect(Rect2(-12, -6, 24, 14), ink)
			else:                                            # a wooden tongue that leans one way
				for i in 9:
					var u := i / 8.0
					draw_rect(Rect2(snappedf(turn * (u - 0.5) * 72.0 - 6, 2.0), snappedf((u - 0.5) * 34.0 - 6, 2.0), 14, 14), ink)
				for i in 9:
					var u := i / 8.0
					draw_rect(Rect2(snappedf(turn * (u - 0.5) * 72.0 - 4, 2.0), snappedf((u - 0.5) * 34.0 - 4, 2.0), 10, 8), Color8(214, 146, 78))
				draw_rect(Rect2(-8, -8, 16, 16), Color8(90, 48, 30))
				draw_rect(Rect2(-4, -4, 8, 8), Color8(255, 214, 130))
