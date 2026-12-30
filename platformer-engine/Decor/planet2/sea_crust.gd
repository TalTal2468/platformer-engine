class_name SeaCrust extends Node2D
## A crust of shell grown over a way in. Too thick for an ordinary dash (it only chips); a triple dash, or a dash made a
## good deal stronger, goes straight through it.

@export var area := Rect2()

const STRENGTH := 205.0            # how far (px) a dash has to carry to break it
var broken := false
var told := false
var shake := 0.0
var body: StaticBody2D
var player: Player

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4
	z_as_relative = false
	body = LabArt.solid(self, [area])

static func reach(pl: Player) -> float:
	return float(pl.dash_speed) * pl.dash_duration * (3.0 if pl.triple_dash else 1.0) * (1.0 + 0.12 * Upgrades.get_level("field_tools"))

func _physics_process(delta: float) -> void:
	if broken: return
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	if shake > 0.0:
		shake = maxf(shake - delta * 3.0, 0.0)
		position.x = roundf(sin(shake * 40.0) * shake * 2.0) * 2.0
	var me := player.global_position + Vector2(0, -25)
	if not player.is_dashing or shake > 0.4: return
	if not area.grow_individual(66, 20, 66, 20).has_point(me) or signf(area.get_center().x - me.x) != signf(player.dash_direction.x): return
	if reach(player) >= STRENGTH:
		broken = true
		body.queue_free()
		Sfx.play(self, Sfx.boom(), -18.0)
		Puff.burst(self, area.get_center(), area.size / 2.0, 46, Color8(196, 176, 150), 1.1, Vector2(80, 380), 180.0, 160.0, Vector2(4, 12), 0.7)
		queue_redraw()
	else:
		shake = 1.0
		Sfx.play(self, Sfx.knock(), -10.0)
		Puff.burst(self, Vector2(area.get_center().x, me.y), Vector2(6, 20), 8, Color8(196, 176, 150), 0.6, Vector2(30, 120), 180.0, 160.0, Vector2(2, 6), 0.7)
		if not told:
			told = true
			MiningState.say(self, "It chipped. One dash isn't enough; three at once might be.")

func _draw() -> void:
	if broken: return
	draw_rect(area.grow(2.0), Color8(40, 34, 40))
	var n := int(area.size.x * area.size.y / 90.0)
	for k in n:                                             # shells, one over the other
		var p := area.position + Vector2(fposmod(k * 53.7, area.size.x), fposmod(k * 29.3 + floorf(k / 9.0) * 7.0, area.size.y))
		var s := 6.0 + 2.0 * (k % 4)
		var c: Color = [Color8(186, 164, 140), Color8(150, 128, 118), Color8(206, 190, 168), Color8(120, 106, 108)][k % 4]
		var r := Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)).intersection(area)
		if not r.has_area(): continue
		draw_rect(r, c.darkened(0.45))
		draw_rect(Rect2(r.position, (r.size - Vector2(2, 2)).max(Vector2.ONE)), c)
		if r.size.x > 5.0 and r.size.y > 5.0: draw_rect(Rect2(r.get_center() - Vector2(1, 1), Vector2(2, 2)), Color8(50, 42, 48))
