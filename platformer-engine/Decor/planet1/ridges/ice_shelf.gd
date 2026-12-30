class_name IceShelf extends GrovePuzzle
## THE ICE SHELF: a wall of ice nobody can hold on to. Great icicles hang on it, and somebody drove a ring into the tip of each. Whatever the
## cadet hangs on comes down when they let go, and stays where it lands, as a pillar to stand on. So the way up is built out of the way up.
## The wall is six columns wide. Icicles: column, height of the tip over the foot, length. (The layout was found with a search: seven
## pulls and the lip, for a perfect cadet too; three icicles are traps, and always taking the lowest, highest or longest one never works.)
## After a pull the rope is iced over until the cadet stands on something: one icicle at a time, so that no suit flies past the thinking.
const WIDE := 210.0
const SINK := 30.0                       # that much of an icicle breaks off, or goes into the snow
const RISE := 185.0                      # so high one gets without a rope: the cold air off the ice pushes everything else down
const OVER := 100.0                      # and that much over a ring one has let go of
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
const INK := Color8(38, 62, 104)
@export var ics := PackedVector3Array()
@export var base := PackedFloat32Array()              ## how high the snow lies in each column to begin with
@export var way := PackedInt32Array()                 ## the way that does it, for Ojos: an icicle each, -1 the ring at the lip
@export var top := Rect2(1060, -1760, 700, 322)       ## up here it is climbed
@export var rope := 60.0                              ## where the cadet's own rope hangs down afterwards
enum {HANGS, FALLS, DOWN, BURIED}
var rings: Array = []
var ice: Array = []                                   # {at, col, tip, long, body, shape, v, wait}
var high := PackedFloat32Array()                      # how high the pillars are by now
var tops: Array = []                                  # their bodies
var foot := 0.0                                       # how high the cadet last stood, or hung
var stood := 0.0
var pulls := 0
var glazed := false                      # the rope is iced over
var warned := false
var black: ColorRect
var busy := false
var frost := 1.0
var lifted := 0.0

func cols() -> int: return base.size()
func mid(c: int) -> float: return WIDE * (c + 0.5)

func set_up() -> void:
	high = base.duplicate()
	for i in ics.size():
		var q := ics[i]
		var r := HookRing.new()
		r.name = "Ring%d" % (i + 1)
		r.loose = true
		r.chain = 22.0
		r.position = Vector2(mid(int(q.x)), -q.y + 26.0)
		r.z_index = 1
		add_child(r)
		rings.append(r)
		var b := StaticBody2D.new()
		var s := CollisionPolygon2D.new()
		s.polygon = outline(q.z)
		b.add_child(s)
		b.position = Vector2(mid(int(q.x)), -q.y)
		add_child(b)
		ice.append({"at": HANGS, "col": int(q.x), "tip": q.y, "long": q.z, "body": b, "shape": s, "v": 0.0, "wait": 0.0, "from": q.y})
		r.torn_off.connect(func() -> void: comes_down(i))
	for c in cols():
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		b.add_child(s)
		add_child(b)
		tops.append(s)
		stand(c)
	var layer := CanvasLayer.new()
	layer.layer = 8
	black = ColorRect.new()
	black.color = Color(0.02, 0.03, 0.07, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)

## The rope ices over with every pull, and thaws as soon as one stands.
func glaze(on: bool) -> void:
	glazed = on
	for i in rings.size():
		rings[i].shut = on or ice[i].at != HANGS
		rings[i].modulate = Color(0.62, 0.84, 1.0, 0.6) if on else Color.WHITE
	for n: String in ["Lip", "Upper"]:
		get_node(n).shut = on
		get_node(n).modulate = Color(0.62, 0.84, 1.0, 0.6) if on else Color.WHITE

## An icicle from its tip upwards.
func outline(long: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-16, 0), Vector2(16, 0), Vector2(54, -long * 0.45), Vector2(84, -long + 26.0), Vector2(84, -long), Vector2(-84, -long), Vector2(-84, -long + 26.0), Vector2(-54, -long * 0.45)])

## The block of a pillar as high as it is now.
func stand(c: int) -> void:
	var h := maxf(high[c], 0.0)
	var s := tops[c] as CollisionShape2D
	(s.shape as RectangleShape2D).size = Vector2(WIDE, h + 40.0)
	s.position = Vector2(mid(c), 20.0 - h / 2.0)

func comes_down(i: int) -> void:
	if solved: return
	pulls += 1
	glaze(true)
	var c: int = ice[i].col
	for k in ice.size():                                 # whatever hangs below it goes along
		var o: Dictionary = ice[k]
		if o.at != HANGS or o.col != c or o.tip > ice[i].tip: continue
		o.at = FALLS
		o.wait = 0.22
		o.shape.set_deferred("disabled", true)
		if k != i: rings[k].shut = true
	Sfx.play_part(self, "stones_falling", -9.0, 0.2, 1.2, 0.75)
	Puff.burst(self, Vector2(mid(c), -ice[i].tip - ice[i].long), Vector2(80, 8), 22, Color8(232, 246, 255), 0.8, Vector2(40, 200), 180.0, 700.0, Vector2(2, 8), 0.9)
	if not GameState.grove.get("seen", {}).has("shelf_pull"):
		GroveKit.keep("seen", "shelf_pull")
		MiningState.say(self, "It comes down when I hang on it. And then it stands there. I can work with that.", true)

func fall(o: Dictionary, delta: float) -> void:
	o.wait -= delta
	if o.wait > 0.0: return
	o.v = minf(o.v + 2300.0 * delta, 1500.0)
	o.tip -= o.v * delta
	var me := to_local(player.global_position)
	if absf(me.x - mid(o.col)) < 24.0 + 34.0 * clampf((50.0 - me.y - o.tip) / (o.long * 0.45), 0.0, 1.0) and -me.y > o.tip - 24.0 and -me.y < o.tip + 90.0 and not player.is_dead and player.can_die and o.tip > high[o.col] - 20.0:
		player.has_flashed_red = true
		player.die()
	if o.tip > high[o.col] - SINK: return
	o.at = DOWN
	high[o.col] += o.long - SINK
	stand(o.col)
	if absf(me.x - mid(o.col)) < WIDE / 2.0 + 8.0 and -me.y < high[o.col] and -me.y > high[o.col] - 46.0: player.global_position.y = to_global(Vector2(0, -high[o.col] - 2.0)).y
	for k in ice.size():                                 # one that stands in it now won't fall any more
		var q: Dictionary = ice[k]
		if q.at == HANGS and q.col == o.col and q.tip < high[o.col] + 60.0:
			q.at = BURIED
			rings[k].shut = true
			rings[k].visible = false
	Sfx.play_part(self, "thunder_loud", -17.0, 0.0, 0.9, 1.5)
	Sfx.play(self, Sfx.knock(), -9.0)
	for s: float in [-1.0, 1.0]: Puff.burst(self, Vector2(mid(o.col) + s * 70.0, -high[o.col] + o.long * 0.8), Vector2(30, 20), 20, Color8(240, 250, 255), 0.9, Vector2(60, 260), 70.0, 500.0, Vector2(4, 12), 0.9, Vector2(s, -0.6))

func work(delta: float) -> void:
	for o: Dictionary in ice: if o.at == FALLS: fall(o, delta)
	frost = move_toward(frost, 1.0, delta * 1.4)
	widen(inside(), 0.44, delta)
	if inside() or lifted > 0.0:
		lifted = move_toward(lifted, 1.0 if inside() else 0.0, delta)
		player.camera.offset.y = -150.0 * smoothstep(0.0, 1.0, lifted)
	if player.is_dead and pulls > 0 and not solved and not busy:      # by the time one is back, it has all grown again
		failed()
		fresh()
	if player.is_dead or busy: return
	var me := to_local(player.global_position)
	if top.has_point(me) and player.is_on_floor() and not solved: finish()
	if solved:
		if player.is_on_floor() and absf(me.x - rope) < 60.0 and absf(me.y) < 30.0 and ask("UP YOUR ROPE", to_global(Vector2(rope, -150))): over(func() -> void: player.global_position = to_global(Vector2(top.position.x + 260.0, top.end.y - 4.0)))
		return
	if glazed and stands(me):
		glaze(false)
		Sfx.play(self, Sfx.knock(), -22.0)
		Puff.burst(self, me + Vector2(0, -50), Vector2(16, 20), 9, Color8(214, 242, 255), 0.5, Vector2(30, 120), 180.0, 500.0, Vector2(2, 6), 0.9)
		if pulls == 2 and not GameState.grove.get("seen", {}).has("shelf_rope"):
			GroveKit.keep("seen", "shelf_rope")
			MiningState.say(self, "The rope ices over every time one breaks off. I have to stand somewhere before I can throw it again.", true)
	if not inside(): return
	cold(me)
	var still := player.is_on_floor() and player.velocity.length() < 20.0
	stood = stood + delta if still else 0.0
	if pulls > 0 and stood > 0.9 and not ice.any(func(o: Dictionary) -> bool: return o.at == FALLS):
		if ask("WAIT FOR THE FROST, AND START AGAIN", player.global_position + Vector2(0, -150)):
			failed()
			over(again)

## On the ground or on a pillar. The top of an icicle that still hangs is no footing, nor is Mason's light.
func stands(me: Vector2) -> bool:
	if not player.is_on_floor() or HardLight.holding(player): return false
	if me.x < 24.0 or -me.y > 1400.0: return true
	for x: float in [me.x - 24.0, me.x, me.x + 24.0]:
		var c := clampi(int(x / WIDE), 0, cols() - 1)
		if absf(-me.y - maxf(high[c], 0.0)) < 14.0: return true
	return false

## Nothing of Mason's light lasts in here, and the air that falls off the ice keeps down whoever isn't on a rope.
func cold(me: Vector2) -> void:
	for n in player.get_parent().get_children(): if n is HardLight and n.left > 0.12 and room.grow(200.0).has_point(to_local(n.global_position)):
		n.left = 0.12
		Puff.burst(self, to_local(n.global_position), Vector2(50, 6), 10, Color8(200, 244, 255), 0.5, Vector2(20, 90), 180.0, 300.0, Vector2(2, 5), 0.9)
		if not warned:
			warned = true
			MiningState.say(self, "The cold goes right through Mason's light. It doesn't hold in here.", true)
	var power := player.get_node_or_null("SuitPower")
	if stands(me): foot = -me.y
	elif power and power.hung != null: foot = -to_local(power.hung.global_position).y + OVER - RISE
	if power and (power.hung != null or power.catching != null): return
	if -me.y < foot + RISE or player.velocity.y >= 0.0: return
	player.velocity.y = 0.0
	player.global_position.y = to_global(Vector2(0, -foot - RISE)).y
	if clock > 6.0 and not GameState.grove.get("seen", {}).has("shelf_cold"):
		GroveKit.keep("seen", "shelf_cold")
		MiningState.say(self, "The cold air comes down off that ice like water. Without a rope it just pushes me back.", true)

func again() -> void:
	fresh()
	player.global_position = to_global(Vector2(-60, -2))

func fresh() -> void:
	pulls = 0
	high = base.duplicate()
	frost = 0.0
	for i in ice.size():
		var o: Dictionary = ice[i]
		o.at = HANGS
		o.tip = o.from
		o.v = 0.0
		o.shape.set_deferred("disabled", false)
		rings[i].shut = false
		rings[i].visible = true
		rings[i].mend()
	glaze(false)
	for c in cols(): stand(c)

## It gets dark, something happens, and it gets light again.
func over(what: Callable) -> void:
	busy = true
	player.freeze_player()
	var t := create_tween()
	t.tween_property(black, "color:a", 1.0, 0.35)
	t.tween_callback(func() -> void:
		what.call()
		player.velocity = Vector2.ZERO
		player.camera.reset_smoothing())
	t.tween_interval(0.35)
	t.tween_property(black, "color:a", 0.0, 0.5)
	t.tween_callback(func() -> void:
		busy = false
		player.can_move = true)

func restore() -> void:
	for i: int in way:
		if i < 0: continue
		var o: Dictionary = ice[i]
		o.at = DOWN
		o.shape.disabled = true
		high[o.col] += o.long - SINK
		rings[i].visible = false
	for c in cols(): stand(c)
	for i in ice.size(): if ice[i].at == HANGS: rings[i].shut = true

# ---------------------------------------------------------------- the picture
func r_(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	var wide := cols() * WIDE
	for c in cols(): if high[c] > 0.0: pillar(c)
	for i in ice.size():
		var o: Dictionary = ice[i]
		if o.at == DOWN: continue
		hanging(Vector2(mid(o.col), -o.tip), o.long, i, Color(1, 1, 1, frost), o.at == HANGS)
	if solved:                                             # the cadet's own rope
		for k in 40: draw_rect(Rect2(rope + roundf(sin(k * 0.6 + clock) * 1.2) * 2.0, -k * 38.0 - 38.0, 4, 38), Color8(232, 122, 58) if k % 2 else Color8(250, 214, 170))
	if not inside() or solved: return
	for k in 26:                                           # the air that comes down
		var u := fposmod(clock * (0.32 + 0.3 * r_(k)) + r_(k + 40.0), 1.0)
		var x := r_(floorf(clock * 0.3 + k) + k * 3.0) * wide
		draw_rect(Rect2(Vector2(x, -1500.0 + u * 1500.0).snapped(Vector2(2, 2)), Vector2(2, 40 + 50 * r_(k * 2.0))), Color(0.92, 0.98, 1.0, 0.34 * sin(u * PI)))

func iced(p: PackedVector2Array, shift: Vector2, c: Color) -> void:
	var uv := PackedVector2Array()
	for q in p: uv.append((q + shift) / 192.0)
	draw_colored_polygon(p, c, uv, ICE)

func hanging(at: Vector2, long: float, i: int, c: Color, alive: bool) -> void:
	var p := outline(long)
	var body := PackedVector2Array()
	for q in p: body.append(at + q)
	var big := PackedVector2Array()
	for q in p: big.append(at + Vector2(q.x + signf(q.x) * 6.0, q.y + (6.0 if q.y == 0.0 else 0.0)))
	draw_colored_polygon(big, Color(INK, c.a))
	iced(body, Vector2(i * 57.0, -at.y), c)
	draw_colored_polygon(PackedVector2Array([body[7], body[7] + Vector2(18, 0), body[0] + Vector2(12, 0), body[0]]), Color(0.93, 0.99, 1.0, 0.75 * c.a))                # light on the left, shade on the right
	draw_colored_polygon(PackedVector2Array([body[6], body[6] + Vector2(20, 0), body[7] + Vector2(18, 0), body[7]]), Color(0.93, 0.99, 1.0, 0.75 * c.a))
	draw_colored_polygon(PackedVector2Array([body[3] - Vector2(30, 0), body[3], body[2], body[1], body[2] - Vector2(20, 0)]), Color(0.24, 0.46, 0.72, 0.42 * c.a))
	if alive:                                              # it cracks along here
		for k in 7: draw_rect(Rect2(at + Vector2(-78 + k * 23, -long + 22 + 8 * (k % 2)), Vector2(14, 4)), Color(INK, 0.75 * c.a))
		if i < rings.size() and rings[i].bearing: for k in 5: draw_rect(Rect2(at + Vector2(-70 + r_(k + floorf(clock * 20.0)) * 140.0, -long + 26 + r_(k * 3.0 + floorf(clock * 20.0)) * 50.0), Vector2(4, 4)), Color.WHITE)
	var y := at.y - long
	for k in 6: draw_texture_rect_region(SNOW, Rect2(at.x - 96 + k * 32, y - 22, 32, 68), Rect2(fposmod(k * 16.0 + i * 37.0, 112.0), 0, 16, 34), c)

func pillar(c: int) -> void:
	var x := mid(c) - WIDE / 2.0
	var h := high[c]
	draw_rect(Rect2(x, -h, WIDE, h), INK)
	iced(PackedVector2Array([Vector2(x + 4, -h), Vector2(x + WIDE - 4, -h), Vector2(x + WIDE - 4, 0), Vector2(x + 4, 0)]), Vector2(c * 71.0, 0), Color(0.86, 0.93, 1.0))
	draw_rect(Rect2(x + 4, -h, 14, h), Color(0.93, 0.99, 1.0, 0.6))
	draw_rect(Rect2(x + WIDE - 30, -h, 26, h), Color(0.22, 0.42, 0.68, 0.4))
	var y := -base[c]
	for o: Dictionary in ice:                              # where one stands on another: a crooked seam full of snow
		if o.at != DOWN or o.col != c or y <= -h + 8.0: continue
		y -= o.long - SINK
		if y > -h + 8.0: for k in 13: draw_rect(Rect2(x + 4 + k * 15.6, y + 6.0 * (k % 2), 16, 8), Color8(236, 247, 255))
	for k in 5: draw_rect(Rect2(x + 30 + r_(k + c * 7.0) * 130.0, -h + 60 + r_(k * 2.0 + c) * maxf(h - 90.0, 0.0), 4, 26), Color(0.95, 1.0, 1.0, 0.6))
	for k in 7: draw_texture_rect_region(SNOW, Rect2(x + k * 30, -h - 18, 30, 68), Rect2(fposmod(k * 15.0 + c * 105.0, 112.0), 0, 15, 34))

func draw_glow() -> void:
	if solved or glazed: return
	for i in rings.size(): if ice[i].at == HANGS: for k: float in [26.0, 18.0]: glow.draw_rect(Rect2(rings[i].position - Vector2(k, k), Vector2(k, k) * 2.0), Color(HillsKit.AMBER, 0.07))

func eye() -> Dictionary:
	var n := 0
	while n < way.size() and way[n] >= 0 and ice[way[n]].at != HANGS: n += 1
	var lost := pulls > n
	var s: Array = [player.global_position, "THIS WON'T GO UP ANY MORE. WAIT FOR THE FROST"] if lost else [(rings[way[n]] as HookRing).global_position, "PULL THIS ONE DOWN NEXT"] if way[n] >= 0 else [(get_node("Lip") as Node2D).global_position, "NOTHING IN THE WAY NOW. THE LIP"]
	return {"title": title, "goal": goal, "pieces": [], "spots": [[global_position], [to_global(Vector2(cols() * WIDE / 2.0, -300))]], "steps": [s], "done": n, "of": way.size()}
