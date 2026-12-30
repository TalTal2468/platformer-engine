class_name GustGarden extends GrovePuzzle
## A stretch of the treetops and its wind: it blows right, then left, by itself every `period` seconds, or (period 0) as the
## WindVanes are turned. Leaves lie flat or stand up with it, seeds drift with it, and SunBuds open to it. Solved with all buds lit.

@export var period := 0.0
@export var wind := 1.0
const WARN := 0.9

var since := 99.0
var pads: Array = []
var buds: Array = []
var vanes: Array = []
var sound: AudioStreamPlayer

func set_up() -> void:
	pads = parts(LeafPad)
	buds = parts(SunBud)
	vanes = parts(WindVane)
	for v: WindVane in vanes: v.way = wind
	sound = AudioStreamPlayer.new()
	sound.stream = Sfx.looped("wind")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -60.0
	add_child(sound)
	sound.play()

func restore() -> void: for b: SunBud in buds: b.lit = true

func work(delta: float) -> void:
	since += delta
	var here := inside()
	if period > 0.0 and since >= period: turn()
	var warn := period > 0.0 and since > period - WARN
	for p: LeafPad in pads: p.blow(wind, delta, warn)
	for b: SunBud in buds:
		b.blow(wind, since, delta)
		if not b.lit and b.open > 0.6 and player.global_position.distance_to(b.global_position + Vector2(0, 25)) < 58.0 and not player.is_dead: light_up(b)
	for v: WindVane in vanes: v.way = move_toward(v.way, wind, delta * 6.0)
	if here: GroveView.breeze = move_toward(GroveView.breeze, wind * (1.0 if since < 1.6 else 0.45), delta * 2.4)
	sound.volume_db = lerpf(sound.volume_db, (-15.0 if since < 1.6 else -24.0) if here else -60.0, 1.0 - exp(-delta * 4.0))
	if not here: return
	var me := to_local(player.global_position)
	for v: WindVane in vanes:
		if absf(v.position.x - me.x) < 60.0 and absf(v.position.y - me.y) < 70.0:
			if ask("TURN THE WIND", to_global(v.position) + Vector2(0, -170)): turn()

func turn() -> void:
	wind = -wind
	since = 0.0
	if inside(): Sfx.play_part(self, "leaves", -14.0, 0.0, 1.4, 1.1)

func light_up(b: SunBud) -> void:
	b.lit = true
	GroveKit.chime(self, -15.0, 0.9 + 0.1 * buds.filter(func(q: SunBud) -> bool: return q.lit).size())
	Puff.burst(self, b.position, Vector2(16, 16), 22, Color(1.0, 0.9, 0.55), 0.7, Vector2(40, 140), 180.0, 0.0, Vector2(2, 4), 0.85)
	if buds.all(func(q: SunBud) -> bool: return q.lit): finish()

func draw_glow() -> void:
	if not inside(): return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()       # the wind itself: streaks, faster just after it turns
	var hard := 1.0 if since < 1.4 else 0.4
	for i in 26:
		var k := fposmod(sin(i * 12.9) * 43758.5, 1.0)
		var span := view.size.x + 300.0
		var x := fposmod(k * 7000.0 + GroveView.gone * (1.4 + k), span)
		var at := view.position + Vector2(x - 150.0, fposmod(k * 9173.0, view.size.y) + 14.0 * sin(clock * 2.0 + i))
		glow.draw_rect(Rect2(to_local(at).snapped(Vector2(2, 2)), Vector2(snappedf(30.0 + 90.0 * k * hard, 2.0), 2)), Color(1, 1, 1, (0.1 + 0.25 * k) * (0.4 + hard * 0.6)))
	if not solved: GroveKit.text(glow, "%d / %d" % [buds.filter(func(q: SunBud) -> bool: return q.lit).size(), buds.size()], to_local(player.global_position) + Vector2(0, -78), Color(1.0, 0.94, 0.7, 0.85))

func eye() -> Dictionary:
	var left := buds.filter(func(b: SunBud) -> bool: return not b.lit)
	if left.is_empty(): return {}
	return {"title": title, "goal": goal, "pieces": buds.map(func(b: SunBud) -> Array: return [b.global_position, "BUD"]),
		"steps": left.map(func(b: SunBud) -> Array: return [b.global_position, "OPENS WHEN THE WIND TURNS " + ("LEFT" if b.side == LeafPad.Side.LEFT else "RIGHT")]), "done": buds.size() - left.size(), "of": buds.size()}
