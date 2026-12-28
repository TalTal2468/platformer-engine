class_name Stowaway extends QuestThing
## THE STOWAWAY: a lantern crab from TRITUS that lives behind something warm in a city. It hides from anything that moves.
## Stand still near it and it comes out, step by step, right up to the cadet's boots, and climbs into the bag.

const SEES := 360.0
var out := 0.0                      # 0 in its hole .. 1 out
var still := 0.0                    # how long the cadet has stood still
var home := Vector2.ZERO
var way := 1.0
var walks := false

func _ready() -> void:
	super()
	home = global_position
	z_index = 3

func near() -> bool: return false                         # nothing to press: that is the point
func pointed() -> bool: return false

func live(delta: float) -> void:
	if not wanted(): return
	var off := player.global_position - global_position
	var by := absf(off.x) < SEES and absf(off.y) < 90.0
	var calm := player.velocity.length() < 8.0 and player.can_move
	still = still + delta if by and calm else 0.0
	walks = false
	if by and not calm and out > 0.0 and absf(off.x) < 230.0:            # startled: straight back
		if out >= 1.0 and global_position.distance_to(home) > 30.0 and clock > 0.0: Sfx.play(self, ShipSfx.blip(300.0), -22.0)
		scuttle(home, 420.0, delta)
		if global_position.distance_to(home) < 4.0: out = move_toward(out, 0.0, delta * 5.0)
		return
	if not by: out = move_toward(out, 0.45, delta)                          # it peeps out when nobody is about
	elif still > 0.5:
		out = move_toward(out, 1.0, delta * 1.4)
		if out >= 1.0 and still > 1.0:
			if fmod(clock, 2.1) < 1.5: scuttle(player.global_position, 74.0, delta)      # a few steps, and a look
			if absf(off.x) < 22.0: caught()

func scuttle(to: Vector2, fast: float, delta: float) -> void:
	var was := global_position.x
	global_position.x = move_toward(global_position.x, to.x, fast * delta)
	walks = absf(global_position.x - was) > 0.01
	if walks: way = signf(global_position.x - was)

func caught() -> void:
	Sfx.play(self, ShipSfx.blip(990.0), -14.0)
	Puff.burst(get_parent(), global_position + Vector2(0, -12), Vector2(12, 8), 14, Color(1.0, 0.85, 0.5), 0.8, Vector2(30, 90), 180.0, 60.0, Vector2(2, 4), 0.9)
	Quests.collect(quest, name)
	Wildlife.meet("crab")
	if Quests.ready_to_hand_in(quest): Wildlife.befriend("crab")

## Its feet's middle at `at`, k px to an art pixel.
static func crab(c: CanvasItem, at: Vector2, k: float, clock: float, way: float, tint := Color.WHITE, dark := false, moving := false) -> void:
	at = at.snapped(Vector2(k, k))
	var shell := Color8(214, 92, 84) if not dark else tint
	var edge := Color8(110, 40, 58) if not dark else tint
	var glow := Color8(255, 214, 120) if not dark else tint
	var r := func(x: float, y: float, w: float, h: float, t: Color) -> void: c.draw_rect(Rect2(at + Vector2(x if way > 0.0 else -x - w, y) * k, Vector2(w, h) * k), t)
	if not dark: c.draw_texture_rect(preload("res://Assets/Planet1/cave_halo.png"), Rect2(at + Vector2(-16, -22) * k, Vector2(32, 32) * k), false, Color(1.0, 0.78, 0.4, 0.3 + 0.08 * sin(clock * 3.0)))
	for i in 3:                                                    # legs, in turn
		var up := 1.0 if moving and int(clock * 14.0 + i) % 2 else 0.0
		r.call(-8.0 + i * 2.0, -3.0 - up, 1.0, 3.0, edge)
		r.call(7.0 - i * 2.0, -3.0 - (1.0 - up if moving else 0.0), 1.0, 3.0, edge)
	r.call(-6.0, -8.0, 12.0, 6.0, edge)
	r.call(-5.0, -9.0, 10.0, 6.0, shell)
	r.call(-4.0, -9.0, 8.0, 1.0, shell.lightened(0.35) if not dark else tint)
	r.call(-3.0, -13.0, 6.0, 4.0, edge)                            # the lantern on its back
	r.call(-2.0, -12.0, 4.0, 3.0, glow)
	r.call(-1.0, -12.0, 1.0, 1.0, Color.WHITE if not dark else tint)
	var snip := 1.0 if fmod(clock, 1.7) < 0.2 else 0.0
	r.call(6.0, -9.0, 4.0, 3.0, shell); r.call(8.0, -11.0 - snip, 3.0, 2.0, shell); r.call(9.0, -9.0, 1.0, 1.0, edge)
	r.call(-9.0, -8.0, 3.0, 3.0, shell.darkened(0.15) if not dark else tint)
	if dark: return
	for x: float in [1.0, 4.0]:
		r.call(x, -11.0, 1.0, 2.0, edge)
		r.call(x - 0.5, -12.0, 2.0, 2.0, Color(0.98, 0.98, 1.0) if fmod(clock, 3.3) > 0.14 else shell)
		if fmod(clock, 3.3) > 0.14: r.call(x + 0.5, -12.0, 1.0, 1.0, Color(0.1, 0.08, 0.16))

func _draw() -> void:
	if not wanted(): return
	var h := home - global_position                              # its hole: a crate with a corner bitten out
	for q: Array in [[-26, -40, 52, 40, Color8(62, 44, 50)], [-24, -38, 48, 36, Color8(150, 108, 78)], [-24, -38, 48, 4, Color8(198, 152, 108)], [-24, -22, 48, 2, Color8(100, 70, 60)], [-10, -18, 24, 18, Color8(30, 22, 34)], [-6, -22, 14, 6, Color8(30, 22, 34)]]: draw_rect(Rect2(h + Vector2(q[0], q[1]), Vector2(q[2], q[3])), q[4])
	for q: Array in [[-20, -4, 6, 2], [18, -2, 8, 2], [28, -4, 6, 2], [-34, -2, 6, 2]]: draw_rect(Rect2(h + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(236, 230, 210))      # chewed paper
	if out < 1.0 and global_position.distance_to(home) < 6.0:   # only its eyes and its light
		draw_texture_rect(preload("res://Assets/Planet1/cave_halo.png"), Rect2(h + Vector2(-34, -44), Vector2(72, 72)), false, Color(1.0, 0.78, 0.4, 0.16 + 0.3 * out))
		if out > 0.2 and fmod(clock, 3.3) > 0.16: for x: float in [-3.0, 5.0]: draw_rect(Rect2(h + Vector2(x, -12), Vector2(4, 4)), Color(1.0, 0.94, 0.75))
		return
	crab(self, Vector2.ZERO, 2.0, clock, way, Color.WHITE, false, walks)
	if still > 1.0 and not walks: draw_string(PixelUI.font(), Vector2(-4, -34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)
