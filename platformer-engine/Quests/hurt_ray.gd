class_name HurtRay extends QuestThing
## THE SPLINTER: a ray with ASTRA-4's cable round its tail. Hold F to pull it out, but only while the ray is easy; let go
## when it tenses (it turns red). Free, it bolts: a wild animal, and it stays one. It goes home along `way`, over the drop,
## fast when the cadet is close and slowly when they aren't, so it can be followed (it never waits for anybody: it only
## stops hurrying). Where the young rays are, it goes under the sand, and `door` comes up there.

@export var way: Array[Vector2] = []
@export var door: NodePath
const RAY := preload("res://Assets/Planet2/stingray.png")
const BOLT := 430.0                 # px a second, with the cadet right behind it
const CRUISE := 250.0               # and when it feels safe: a cadet can keep up with that
const CLOSE := 240.0
const FAR := 640.0                  # nobody after it: it glides round where it is
const SHY := 190.0
enum {CAUGHT, PULLING, LEAVING, HOME}
var phase := CAUGHT
var out := 0.0                      # how far the cable is out
var t := 0.0
var tense := 0.0                    # 0 easy, up to 1: it is about to flinch
var easy_for := 2.0
var flinch := 0.0
var along := 0.0
var fast := 0.0
var rest := Vector2.INF              # where it lies, once it is home
var slope := 0.0                     # of the ground there
var lies := 0.0                     # 0 swimming .. 1 flat in the sand
var path := Curve2D.new()
var face := 1.0
var lean := 0.0
var start := Vector2.ZERO
var was_down := true

func _ready() -> void:
	super()
	start = global_position
	z_index = 4
	for i in way.size():
		var a := way[maxi(i - 1, 0)]
		var b := way[mini(i + 1, way.size() - 1)]
		path.add_point(way[i], -(b - a) / 6.0, (b - a) / 6.0)
	if not freed() and not Quests.done(quest): return
	if Quests.done(quest) or Quests.flags.has("nursery") or Quests.flags.has("door:" + String(door.get_name(door.get_name_count() - 1))):
		phase = HOME
		global_position = way[-1]
		along = path.get_baked_length()
	else: phase = LEAVING

func gone() -> bool: return false                                   # (it is still there when it has been freed)
func freed() -> bool: return Quests.has(quest, name)
func wanted() -> bool: return Quests.active(quest) or freed()
func near() -> bool: return super() and phase == CAUGHT               # nobody touches a wild one
func pointed() -> bool: return phase in [CAUGHT, LEAVING]

func use() -> void:
	t = 0.0
	was_down = true
	if phase == CAUGHT:
		hold(true)
		phase = PULLING
		easy_for = 1.4

func dropped() -> void:
	if phase == PULLING: phase = CAUGHT

func _input(event: InputEvent) -> void:
	if not busy or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	if phase == PULLING:
		phase = CAUGHT
		hold(false)

func live(delta: float) -> void:
	t += delta
	if player.global_position.distance_to(global_position) < 380.0: Wildlife.meet("ray")
	match phase:
		CAUGHT: global_position = start + Vector2(sin(clock * 9.0) * 1.0 if fmod(clock, 3.0) < 0.4 else 0.0, sin(clock * 1.1) * 4.0)
		PULLING: pull(delta)
		LEAVING: leave(delta)
		HOME: settle(delta)

func pull(delta: float) -> void:
	player.velocity = Vector2.ZERO
	player.global_position = player.global_position.lerp(start + Vector2(-132, -44), minf(delta * 6.0, 1.0))
	flinch = move_toward(flinch, 0.0, delta * 2.0)
	var down := Input.is_action_pressed("interact")
	if t > easy_for: tense = move_toward(tense, 1.0, delta / 0.5)
	else: tense = move_toward(tense, 0.0, delta * 3.0)
	if t > easy_for + 1.5:
		t = 0.0
		easy_for = randf_range(1.3, 2.3)
	if was_down and not down: was_down = false                     # (the press that began it doesn't count)
	if down and not was_down:
		if tense >= 1.0:
			if flinch <= 0.0:
				flinch = 1.0
				out = maxf(out - 0.34, 0.0)
				Sfx.play(self, TritusSfx.sting(), -14.0)
				Puff.burst(get_parent(), global_position + Vector2(-60, 0), Vector2(8, 8), 10, Color8(200, 232, 255), 0.8, Vector2(40, 120), 180.0, -120.0, Vector2(2, 4), 0.7)
		else:
			out = minf(out + delta * 0.27, 1.0)
			if int(clock * 5.0) != int((clock - delta) * 5.0): Sfx.play(self, TritusSfx.sound("tick"), -18.0)
	global_position = start + Vector2(roundf(sin(clock * 50.0) * (flinch * 6.0 + (2.0 if tense >= 1.0 else 0.0))), sin(clock * 1.1) * 4.0)
	if out >= 1.0:
		phase = LEAVING
		t = 0.0
		fast = BOLT * 1.5
		hold(false)
		Quests.collect(quest, name)
		Sfx.play_part(self, "start_chime", -14.0)
		Sfx.play_part(self, "sand", -8.0, 0.0, 1.0, 0.8)
		Puff.burst(get_parent(), global_position + Vector2(-50, 0), Vector2(20, 10), 20, Color8(200, 232, 255), 1.0, Vector2(40, 140), 180.0, -120.0, Vector2(2, 5), 0.8)
		MiningState.say(self, "It's out! ... And gone. I'd run from me too. It isn't bleeding, and it's swimming straight. Let's see where it goes. Not too close.")

func leave(delta: float) -> void:
	var whole := path.get_baked_length()
	var gap := player.global_position.distance_to(global_position)
	var want := BOLT if gap < CLOSE else lerpf(CRUISE, 0.0, clampf((gap - 420.0) / (FAR - 420.0), 0.0, 1.0))
	fast = move_toward(fast, want, delta * (900.0 if want > fast else 420.0))
	along = minf(along + fast * delta, whole)
	var to := path.sample_baked(along)
	var ahead := path.sample_baked(minf(along + 40.0, whole))
	var idle := clampf(1.0 - fast / 120.0, 0.0, 1.0)                    # round and round, slowly
	var spot := to + Vector2(sin(clock * 0.7) * 70.0 * idle, sin(clock * 1.9) * 10.0)
	if idle < 0.5: face = signf(ahead.x - to.x) if ahead.x != to.x else face
	else: face = 1.0 if cos(clock * 0.7) > 0.0 else -1.0
	global_position = global_position.lerp(spot, minf(delta * 6.0, 1.0))
	lean = lerp_angle(lean, clampf((ahead - to).angle(), -0.6, 0.6) * (1.0 - idle), minf(delta * 5.0, 1.0))
	if fast > 300.0 and randf() < delta * 18.0: Puff.burst(get_parent(), global_position + Vector2(-70, randf_range(-14, 14)), Vector2(4, 6), 2, Color8(200, 232, 255), 0.9, Vector2(10, 40), 180.0, -80.0, Vector2(2, 4), 0.6)
	if along < whole: return
	phase = HOME
	t = 0.0
	var gate := get_node_or_null(door)
	if gate: gate.rise()
	MiningState.say(self, "Under the sand, and it's as if there never was a ray. ... There's something else under there.")

## Home: flat in the sand with its eyes out. Come too close and it goes and lies down somewhere else.
func settle(delta: float) -> void:
	if rest == Vector2.INF: rest = bed(way[-1].x - 40.0)
	var off := player.global_position - global_position
	if lies >= 1.0 and off.length() < SHY and player.in_water:
		var side := -signf(off.x) if off.x != 0.0 else 1.0
		if absf(rest.x + side * 260.0 - way[-1].x) > 330.0: side = -side
		rest = bed(rest.x + side * 260.0)
		lies = 0.0
		t = 0.0
		stir()
	var to := rest - global_position
	if t < 0.5: to.y = -160.0                                          # up first, then away
	if to.length() > 5.0 and lies <= 0.0:
		if absf(to.x) > 6.0: face = signf(to.x)
		global_position += to.limit_length(minf(260.0, 40.0 + to.length() * 2.2) * delta)
		lean = lerp_angle(lean, 0.0, minf(delta * 5.0, 1.0))
		if t >= 0.5 and global_position.distance_to(rest) <= 5.0: stir()
	else:
		lies = move_toward(lies, 1.0, delta * 2.0)
		lean = lerp_angle(lean, slope * face, minf(delta * 8.0, 1.0))
		global_position = global_position.lerp(rest, minf(delta * 8.0, 1.0))

func stir() -> void:
	Sfx.play_part(self, "sand", -12.0, 0.0, 1.0, 0.9)
	Puff.burst(get_parent(), rest, Vector2(60, 6), 26, Color8(176, 160, 132), 1.3, Vector2(20, 110), 80.0, 40.0, Vector2(2, 6), 0.75)

## The bottom under there.
func bed(x: float) -> Vector2:
	var ask := PhysicsRayQueryParameters2D.create(Vector2(x, way[-1].y - 60.0), Vector2(x, way[-1].y + 420.0))
	ask.exclude = [player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(ask)
	slope = clampf(Vector2(hit.normal).angle() + PI / 2.0, -0.7, 0.7) if hit else 0.0
	return hit.position + Vector2(0, -8) if hit else Vector2(x, way[-1].y)

func _draw() -> void:
	if phase == CAUGHT and Quests.done(quest): return
	var frame := int(clock * (3.0 if phase in [CAUGHT, PULLING] else (5.0 + fast * 0.012 if phase == LEAVING else 5.0))) % 8
	if lies > 0.0: frame = 9 if fposmod(clock, 3.7) < 0.14 else 8
	var c := Color.WHITE.lerp(Color(1.5, 0.62, 0.55), maxf(tense if phase == PULLING else 0.0, flinch))
	draw_set_transform(Vector2.ZERO, lean * face, Vector2(face, 1))
	tail_of(Vector2.ZERO, 1.0, 1.0 if phase in [CAUGHT, PULLING] else (0.2 if lies > 0.0 else 2.2))
	draw_texture_rect_region(RAY, Rect2(-72, -48, 144, 96), Rect2(frame * 72, 0, 72, 48), c)
	draw_set_transform(Vector2.ZERO)
	if phase in [CAUGHT, PULLING]: cable()
	if phase == PULLING: meter()

func tail_of(at: Vector2, k: float, loose: float) -> void:
	var p := at + Vector2(-40, 2) * k
	for i in 26:
		var q := p + Vector2(-6.0 * k, sin(clock * 2.6 - i * 0.4) * (0.4 + i * 0.09) * loose * 0.5)
		var w := (8.0 if i < 5 else (6.0 if i < 12 else (4.0 if i < 20 else 2.0))) * k
		draw_rect(Rect2((q - Vector2(w, w) / 2.0).snapped(Vector2(2, 2)), Vector2(7, w)), Color8(146, 131, 131) if i % 4 < 2 else Color8(116, 97, 97))
		p = q
	draw_rect(Rect2((p - Vector2(6, 2)).snapped(Vector2(2, 2)), Vector2(8, 4)), Color8(212, 202, 198))

func cable() -> void:
	var red := Color8(232, 122, 60)
	var left := 1.0 - out
	for i in 5:                                              # its turns round the tail, fewer and fewer
		if i / 5.0 > left: continue
		var x := -70.0 - i * 17.0
		var y := sin(clock * 2.6 - i * 1.2) * (1.0 + i * 0.5)
		for k in 6: draw_rect(Rect2(Vector2(x + k * 2.0, y - 9.0 + k * 3.4).snapped(Vector2(2, 2)), Vector2(4, 4)), red if k % 2 else red.darkened(0.35))
	var from := Vector2(-74, 6)
	var to := Vector2(-122.0, -62) if phase == PULLING else Vector2(-196, -8)
	for i in 30:
		var u := i / 29.0
		var q := from.lerp(to, u) + Vector2(0, sin(u * PI) * (26.0 * (1.0 - out) + 4.0))
		draw_rect(Rect2(q.snapped(Vector2(2, 2)), Vector2(4, 4)), red if i % 6 < 4 else Color8(236, 230, 214))

func meter() -> void:
	var tint := PixelUI.TEAL.lerp(PixelUI.BAD, tense)
	var said := "LET GO" if tense >= 1.0 else ("CAREFUL" if tense > 0.0 else "HOLD F  -  PULL GENTLY")
	var w := maxf(TalkBox.wide_of(said, 20) + 28.0, 210.0)
	draw_rect(Rect2(-w / 2.0, -132, w, 48), PixelUI.BG)
	draw_rect(Rect2(-w / 2.0, -132, 4, 48), tint)
	draw_string(PixelUI.font(), Vector2(-w / 2.0 + 16, -110), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint if tense > 0.0 else PixelUI.TEXT)
	draw_rect(Rect2(-w / 2.0 + 16, -100, w - 30, 8), PixelUI.BORDER_DIM)
	draw_rect(Rect2(-w / 2.0 + 16, -100, roundf((w - 30) * out / 2.0) * 2.0, 8), PixelUI.GOLD)
