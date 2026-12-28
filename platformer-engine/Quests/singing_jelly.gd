class_name SingingJelly extends QuestThing
## SOFT LIGHTS: one of the three big jellies that sing. Four bells of light hang round it, one for each way. It lights them
## one after another; the cadet gives the song back with W, A, S and D. It starts with two notes and adds one every time,
## up to four: that is its whole song (SONGS), which the suit remembers for the TIDE ORGAN.

@export var which := 0
## Each song as ways: 0 up, 1 left, 2 down, 3 right.
const SONGS := [[0, 1, 0, 3], [2, 1, 3, 0], [3, 3, 2, 1]]
const TINTS := [Color(1.0, 0.86, 0.62), Color(0.62, 1.0, 0.92), Color(0.86, 0.66, 1.0)]
const NOTE := [Color("ffd76a"), Color("6af0d4"), Color("b58cff"), Color("ff8f7a")]
const WAY := [Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)]
const KEYS := ["W", "A", "S", "D"]
enum {OFF, SHOWS, HEARS, WRONG, RIGHT}
var phase := OFF
var t := 0.0
var long := 2                      # how many notes this time
var at := 0
var lit := [0.0, 0.0, 0.0, 0.0]
var joy := 0.0
var home := Vector2.ZERO

func _ready() -> void:
	super()
	home = position
	material = SideRoom.unshaded()
	z_index = 4
	joy = 1.0 if gone() else 0.0

static func note(i: int) -> AudioStreamWAV:
	var f: float = [523.25, 392.0, 293.66, 440.0][i]
	return ShipSfx.tone("jelly%d" % i, 0.9, func(s: float) -> float: return (sin(TAU * f * s + 0.6 * sin(TAU * 5.0 * s)) + 0.4 * sin(TAU * f * 2.0 * s) * exp(-s * 5.0) + 0.2 * sin(TAU * f * 0.5 * s)) * minf(s * 30.0, 1.0) * exp(-s * 3.4))

func use() -> void:
	hold(true)
	long = 2
	shows()

func shows() -> void:
	phase = SHOWS
	t = -0.6
	at = 0

func dropped() -> void: phase = OFF
func leave() -> void:
	phase = OFF
	hold(false)

func ring(i: int) -> void:
	lit[i] = 1.0
	Sfx.play(self, note(i), -12.0)

func live(delta: float) -> void:
	if player.global_position.distance_to(global_position) < 420.0: Wildlife.meet("jelly")
	position = home + Vector2(sin(clock * 0.3) * 10.0, sin(clock * 0.5) * 14.0) * (0.25 if busy else 1.0)
	for i in 4: lit[i] = move_toward(lit[i], 0.0, delta * 2.2)
	joy = move_toward(joy, 1.0 if gone() else 0.0, delta * 0.5)
	if not busy: return
	t += delta
	player.global_position = player.global_position.lerp(global_position + Vector2(-236, 70), minf(delta * 4.0, 1.0))      # beside it, looking on
	player.player_visuals.scale.x = absf(player.player_visuals.scale.x)
	player.velocity = Vector2.ZERO
	match phase:
		SHOWS:
			if t >= 0.62:
				t = 0.0
				if at < long:
					ring(SONGS[which][at])
					at += 1
				else:
					phase = HEARS
					at = 0
		WRONG: if t > 1.1: shows()
		RIGHT:
			if t < 1.0: return
			if long < 4:
				long += 1
				shows()
			else:
				Quests.collect(quest, name)
				Sfx.play_part(self, "start_chime", -14.0)
				Puff.burst(get_parent(), global_position, Vector2(40, 40), 26, TINTS[which], 1.6, Vector2(30, 120), 180.0, -30.0, Vector2(2, 4), 0.9)
				if Quests.ready_to_hand_in(quest): Wildlife.befriend("jelly")
				leave()

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"): leave()
	elif phase == HEARS:
		var i := [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT].find(QuestConsole.way(event.physical_keycode))
		if i < 0: return
		ring(i)
		if i != SONGS[which][at]:
			phase = WRONG
			t = 0.0
			Sfx.play(self, TritusSfx.sound("wrong"), -18.0)
			return
		at += 1
		if at >= long:
			phase = RIGHT
			t = 0.0

func _draw() -> void:
	var c: Color = TINTS[which]
	var shy := 0.55 if phase == WRONG else 1.0
	var glow := (0.2 + 0.16 * joy + 0.1 * sin(clock * 1.7)) * shy
	draw_texture_rect(preload("res://Assets/Planet1/cave_halo.png"), Rect2(-220, -220, 440, 440), false, Color(c, glow))
	for arm in 8:
		for k in 24:
			var sway := sin(clock * 1.3 - k * 0.28 + arm * 0.8) * k * 0.32
			draw_rect(Rect2(Vector2((arm - 3.5) * 8.0 + sway * 2.0, 16.0 + k * (5.0 + arm % 3)).snapped(Vector2(2, 2)), Vector2(6, 6) if k % 5 == 0 else Vector2(4, 6)), Color(c.lerp(Color(0.8, 0.6, 1.0), k / 24.0), (0.85 - k * 0.032) * shy))
	var frame := [0, 1, 2, 1][int(clock * 1.8) % 4] as int
	draw_texture_rect_region(preload("res://Assets/Planet2/jelly.png"), Rect2(-56, -40, 112, 80), Rect2(frame * 28, 0, 28, 20), Color(c.r * shy, c.g * shy, c.b * shy))
	if not busy and joy < 0.5 and not (wanted() and near()): return
	for i in 4:                                              # the bells
		var p: Vector2 = (WAY[i] * Vector2(112, 96)).round() + Vector2(0, roundf(sin(clock * 2.0 + i * 1.6) * 2.0) * 2.0)
		var a: float = maxf(lit[i], joy * (0.35 + 0.3 * sin(clock * 1.5 + i)))
		var n: Color = NOTE[i]
		if a > 0.0: for k in 3: Pix.disc(self, p, 40.0 - k * 9.0, Color(n, 0.16 * a), 2.0)
		Pix.disc(self, p, 16.0, n.darkened(0.6).lerp(n, a), 2.0)
		Pix.disc(self, p, 11.0, n.darkened(0.45).lerp(n.lightened(0.5), a), 2.0)
		draw_rect(Rect2(p + Vector2(-7, -9), Vector2(4, 4)), Color(1, 1, 1, 0.35 + 0.6 * a))
		if phase == HEARS: draw_string(PixelUI.font(), p + Vector2(-5, 7), KEYS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.06, 0.08, 0.16))
	if not busy: return
	var said: String = {SHOWS: "IT SINGS.  WATCH", HEARS: "SING IT BACK", WRONG: "NOT QUITE.  LISTEN AGAIN", RIGHT: "YES"}.get(phase, "")
	var w := TalkBox.wide_of(said, 20)
	draw_rect(Rect2(-w / 2.0 - 12, -178, w + 24, 32), PixelUI.BG)
	draw_rect(Rect2(-w / 2.0 - 12, -178, 4, 32), PixelUI.BAD if phase == WRONG else (PixelUI.GOOD if phase == RIGHT else PixelUI.TEAL))
	draw_string(PixelUI.font(), Vector2(-roundf(w / 2.0), -155), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEXT)
	for i in long: draw_rect(Rect2(-long * 9.0 + i * 18.0, -140, 12, 6), (NOTE[SONGS[which][i]] as Color) if (phase == HEARS and i < at) or phase == RIGHT or (phase == SHOWS and i < at) else Color(1, 1, 1, 0.2))
	draw_string(PixelUI.font(), Vector2(-34, 172), "ESC  LEAVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT_DIM)
