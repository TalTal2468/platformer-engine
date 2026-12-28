class_name SongBird extends QuestThing
## THE BIRDS NOBODY SEES: a bird that hides in a tree and sings half a tune. The cadet works out how it goes on, whistles the
## rest, and the bird comes out. The node stands at the tree's foot. Three have a rule of their own; the old one asks for all
## three songs, and only once they have been learned.

@export_range(0, 3) var which := 0
## Where it sits, from the tree's foot.
@export var perch := Vector2(40, -190)

## What is sung, and what has to be whistled (0 low .. 4 high).
const SONGS := [[0, 1, 3, 4, 3, 1, 0], [0, 2, 1, 1, 3, 2, 2, 4, 3], [4, 0, 3, 0, 2, 0, 1, 0]]
const GIVEN := [4, 6, 5]
const TITLES := ["THE EMBER TIT", "THE REED LARK", "THE DUSK THRUSH", "THE OLD ONE"]
const RULES := ["It went up. How does it get home?", "It says one thing, then says it again a little higher.", "Two voices. One never moves.", "It starts each song, and waits for the last note."]
const FREQ := [523.25, 587.33, 659.26, 783.99, 880.0]
const LEAF := [Color8(38, 128, 96), Color8(58, 164, 112), Color8(150, 74, 62)]
enum {REST, SINGS, ASKS, WRONG, OUT}
var phase := REST
var t := 0.0
var at := 0                  # which note it is at
var answer: Array[int] = []
var slot := 0
var idle_song := 4.0
var hop := 0.0
var flight := -1.0
var layer: CanvasLayer
var view: Control
var leaves := []             # [where, speed, turn, colour]
var plume := -1.0
var title: String:
	get: return TITLES[which]
var hint: String:
	get: return RULES[which]

func advice() -> String:
	var s := song()
	return "NEXT NOTE: %s" % ["LOWEST", "LOW", "MIDDLE", "HIGH", "HIGHEST"][s[given() + (slot if busy else 0)]]

func _ready() -> void:
	super()
	z_index = 4
	add_to_group("song_birds")

func key_of() -> String: return "Bird%d" % which
func gone() -> bool: return Quests.has(quest, name) if which < 3 else Quests.flags.has("oldbird")
func wanted() -> bool: return Quests.active(quest) and not gone() and (which < 3 or Quests.step(quest, 0)[0] >= 3)
func pointed() -> bool: return false                          # (one has to listen for it)

## The whole tune. The old one's: the first notes of each song and its last.
func song() -> Array:
	if which < 3: return SONGS[which]
	return [SONGS[2][0], SONGS[2][1], SONGS[0][0], SONGS[0][1], SONGS[1][0], SONGS[1][1], SONGS[2][7], SONGS[0][6], SONGS[1][8]]
func given() -> int: return GIVEN[which] if which < 3 else 6
## The old one's notes are in the colours of the birds they came from.
func tint_of(i: int) -> Color: return Color(BirdArt.COATS[which][0]).lightened(0.15) if which < 3 else Color(BirdArt.COATS[[2, 2, 0, 0, 1, 1, 2, 0, 1][i]][0]).lightened(0.15)

## A bird's voice, and the cadet's whistle (an octave down).
static func voice(note: int, bird := true) -> AudioStreamWAV:
	var f: float = FREQ[note] * (4.0 if bird else 2.0)
	if bird: return ShipSfx.tone("bird%d" % note, 0.34, func(s: float) -> float:
		var bend := 1.0 + 0.09 * exp(-s * 26.0) - 0.05 * s
		return (sin(TAU * f * bend * s + 1.1 * sin(TAU * 31.0 * s)) + 0.22 * sin(TAU * f * 2.0 * s)) * minf(s * 90.0, 1.0) * exp(-s * 10.0))
	return ShipSfx.tone("whistle%d" % note, 0.42, func(s: float) -> float: return sin(TAU * f * (1.0 - 0.05 * exp(-s * 30.0)) * s + 0.25 * sin(TAU * 5.5 * s)) * minf(s * 40.0, 1.0) * exp(-s * 5.0))

func sing(note: int, loud := -17.0) -> void:
	hop = 1.0
	Sfx.play(self, voice(note), loud)

func shake(n: int, from: Vector2) -> void:
	for i in n: leaves.append([from + Vector2(randf_range(-34, 34), randf_range(-26, 20)), Vector2(randf_range(-16, 16), randf_range(22, 52)), randf() * 6.0, LEAF.pick_random()])

# ---------------------------------------------------------------- the film, the first time one comes by
func film() -> void:
	Quests.flag("birds_film")
	var up := global_position + perch
	var other: SongBird = null
	for b: SongBird in get_tree().get_nodes_in_group("song_birds"): if b.which == 1: other = b
	var over := up + Vector2(330, 60)
	var zoom := player.camera.zoom.x
	var cues := []
	for i in 4: cues.append([1.5 + i * 0.32, sing.bind(SONGS[0][i], -13.0)])
	cues.append([3.3, func() -> void: MiningState.say(self, "Everything's gone quiet... There! Did you hear that?")])
	for i in 3: cues.append([5.2 + i * 0.32, func() -> void: Sfx.play(self, voice(SONGS[0][4 + i]), -17.0)])
	cues.append([5.2, shake.bind(8, perch + Vector2(330, 60))])
	cues.append([6.4, func() -> void: plume = 0.0])
	cues.append([7.6, func() -> void: MiningState.say(self, "One starts the tune, and another one finishes it. They're answering each other.")])
	SmallFilm.play(self, [[up + Vector2(0, 40), zoom * 1.3, 1.6], [up + Vector2(0, 30), zoom * 1.36, 1.9], [over, zoom * 1.3, 1.6], [over + Vector2(0, 60), zoom * 1.3, 2.6]], cues)

# ---------------------------------------------------------------- singing together
func use() -> void:
	hold(true)
	answer.assign(range(song().size() - given()).map(func(_i: int) -> int: return 2))
	slot = 0
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.size = Vector2(760, 252)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	layer.add_child(view)
	begin_song()

func begin_song() -> void:
	phase = SINGS
	t = -0.5
	at = 0

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	phase = REST

func leave() -> void:
	dropped()
	hold(false)

func live(delta: float) -> void:
	hop = move_toward(hop, 0.0, delta * 5.0)
	if plume >= 0.0: plume += delta
	if plume > 9.0: plume = -1.0
	if flight >= 0.0:
		flight += delta
		if flight > 3.2: flight = -1.0
	for l: Array in leaves:
		l[0] += (l[1] + Vector2(sin(clock * 3.0 + l[2]) * 26.0, 0)) * delta
	leaves = leaves.filter(func(l: Array) -> bool: return l[0].y < 0.0)
	var d := player.global_position.distance_to(global_position)
	if which == 0 and wanted() and d < 380.0 and player.is_on_floor() and player.can_move and not Quests.flags.has("birds_film"): film()
	if not busy:
		idle_song -= delta
		if idle_song <= 0.0 and phase == REST and d < 1100.0 and (wanted() or gone()) and player.can_move:      # it can be heard from afar
			phase = SINGS
			t = 0.0
			at = 0
		if phase == SINGS:
			t += delta
			if t >= 0.3:
				t = 0.0
				if at < given() or gone() and at < song().size():
					sing(song()[at], lerpf(-17.0, -34.0, clampf(d / 1100.0, 0.0, 1.0)))
					if not gone(): shake(1, perch)
					at += 1
				else:
					phase = REST
					idle_song = randf_range(5.0, 8.0) if wanted() else randf_range(14.0, 26.0)
		return
	view.position = Vector2(roundf((get_viewport_rect().size.x - view.size.x) / 2.0), 64)
	view.queue_redraw()
	t += delta
	match phase:
		SINGS:
			if t >= 0.36:
				t = 0.0
				if at < given():
					sing(song()[at])
					shake(1, perch)
					at += 1
				else: phase = ASKS
		WRONG: if t > 1.5: begin_song()
		OUT:
			var all := song()
			if at < all.size() and t >= 0.24:
				t = 0.0
				sing(all[at], -15.0)
				at += 1
			elif at >= all.size() and t > 1.6: leave()

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed: return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		if phase != OUT: leave()
		return
	if phase != ASKS: return
	var code: Key = event.physical_keycode
	var w := QuestConsole.way(code)
	if w.y != 0:
		answer[slot] = clampi(answer[slot] - w.y, 0, 4)
		Sfx.play(self, voice(answer[slot], false), -15.0)
	elif w.x < 0: slot = maxi(slot - 1, 0)
	elif code == KEY_T and not event.echo: begin_song()
	elif (w.x > 0 or code in [KEY_F, KEY_SPACE, KEY_ENTER]) and not event.echo:
		Sfx.play(self, voice(answer[slot], false), -13.0)
		if slot < answer.size() - 1: slot += 1
		elif w.x == 0: judge()

func judge() -> void:
	t = 0.0
	if answer == song().slice(given()):
		phase = OUT
		at = 0
		flight = 0.0
		shake(16, perch)
		Sfx.play_part(self, "leaves", -14.0)
		if which < 3: Quests.collect(quest, name)
		else: Quests.flag("oldbird")
	else:
		phase = WRONG
		slot = 0
		shake(5, perch)
		Sfx.play_part(self, "leaves", -20.0, 0.0, 0.7)

# ---------------------------------------------------------------- how it looks
const SHOWN := [Vector2(24, 4), Vector2(24, 4), Vector2(24, 4), Vector2(0, 0)]        # where it sits once it is out, from its hiding place
func _draw() -> void:
	for l: Array in leaves:
		var p := (l[0] as Vector2).snapped(Vector2(2, 2))
		draw_rect(Rect2(p, Vector2(6, 2) if int(clock * 5.0 + l[2]) % 2 else Vector2(4, 4)), l[3])
	if plume >= 0.0:                                     # a feather comes down, from side to side
		var p := (perch + Vector2(330.0 + sin(plume * 2.2) * 26.0, 40.0 + plume * 30.0)).snapped(Vector2(2, 2))
		if p.y < 0.0: for k in 6: draw_rect(Rect2(p + Vector2(k * 2 - 6, absi(k - 3) - (k if sin(plume * 2.2) > 0.0 else 6 - k)), Vector2(2, 4)), Color(BirdArt.COATS[0][0]).lightened(0.1 * (k % 3)))
	var out := gone()
	if which == 3: draw_old(out)
	elif out:
		var seat: Vector2 = perch + SHOWN[which]
		var side := -1.0 if SHOWN[which].x < 0.0 else 1.0
		for k in 10: draw_rect(Rect2((seat + Vector2(-side * (62.0 - k * 9.0) - 6.0, 1.0 + (9 - k) * 1.6)).snapped(Vector2(2, 2)), Vector2(12, 6 if k < 5 else 4)), Color8(104, 52, 50) if k % 2 else Color8(132, 66, 58))      # its branch
		if flight >= 0.0 and flight < 2.6:
			var u := flight / 2.6
			var from := perch
			var p := from.lerp(seat, smoothstep(0.55, 1.0, u)) + Vector2(sin(u * TAU) * 130.0, -absf(sin(u * PI)) * 90.0) * (1.0 - smoothstep(0.7, 1.0, u))
			BirdArt.paint(self, which, 2 + int(clock * 11.0) % 2, p.snapped(Vector2(2, 2)), cos(u * TAU) < 0.0)
		else:
			var bounce := roundf(hop * 2.0) * 2.0 + (2.0 if fposmod(clock + which, 4.3) < 0.14 else 0.0)
			BirdArt.paint(self, which, 1 if hop > 0.35 else 0, (seat - Vector2(0, bounce)).snapped(Vector2(2, 2)), int(clock * 0.4 + which) % 3 == 0)
	else:
		var p := perch.snapped(Vector2(2, 2)) - Vector2(0, roundf(hop) * 2.0)
		var near_by := player != null and player.global_position.distance_to(global_position) < 420.0
		draw_rect(Rect2(p + Vector2(-10, -8), Vector2(20, 12)), Color8(10, 34, 34)); draw_rect(Rect2(p + Vector2(-6, -12), Vector2(14, 20)), Color8(10, 34, 34))      # a dark place in the leaves
		if fposmod(clock + which * 1.7, 3.4) > 0.16 and near_by: for x in [-5, 3]: draw_rect(Rect2(p + Vector2(x, -4), Vector2(4, 4)), Color(1.0, 0.93, 0.6)); draw_rect(Rect2(p + Vector2(x + 1, -3), Vector2(2, 2)), Color8(20, 18, 28))
		if hop > 0.3: for k in 3: draw_rect(Rect2(p + Vector2(-16 + k * 14, -18 - k % 2 * 4), Vector2(8, 4)), LEAF[k])
	if (phase == SINGS or phase == OUT) and hop > 0.0 and at > 0:             # the note goes up from it
		var rise := (1.0 - hop) * 34.0
		note(self, (perch + Vector2(26.0 + rise * 0.5, -26.0 - rise)).snapped(Vector2(2, 2)), Color(tint_of(at - 1), hop))

func draw_old(awake: bool) -> void:
	var p := perch - Vector2(0, roundf(hop) * 2.0)
	for k in 9: draw_rect(Rect2((p + Vector2(-36.0 + k * 8.0, 0.0 + absf(k - 4.0) * 0.6)).snapped(Vector2(2, 2)), Vector2(10, 6)), Color8(86, 46, 48) if k % 2 else Color8(112, 58, 54))
	var peeks := wanted() and fposmod(clock, 5.0) > 4.5
	BirdArt.paint(self, 3, 1 if awake or busy or peeks else 0, p, false, Color.WHITE if awake or busy else Color(0.72, 0.72, 0.74))
	if awake: for i in 3:                                    # the three small ones come and sit with it
		var seat := p + [Vector2(-52, 2), Vector2(50, 0), Vector2(-26, -54)][i] as Vector2
		var u := clampf((flight - 0.4 - i * 0.3) / 1.6, 0.0, 1.0) if flight >= 0.0 else 1.0
		if u < 1.0: BirdArt.paint(self, i, 2 + int(clock * 11.0 + i) % 2, ((seat + Vector2(-420.0 + i * 260.0, -260.0)).lerp(seat, smoothstep(0.0, 1.0, u))).snapped(Vector2(2, 2)), i == 1)
		else: BirdArt.paint(self, i, 1 if fposmod(clock + i * 0.7, 6.0) < 0.5 else 0, seat - Vector2(0, 2.0 if fposmod(clock + i, 3.1) < 0.12 else 0.0), i == 1)

static func note(c: CanvasItem, p: Vector2, tone: Color, big := 1.0) -> void:
	c.draw_rect(Rect2(p + Vector2(-6, -4) * big, Vector2(10, 8) * big), tone); c.draw_rect(Rect2(p + Vector2(-4, -6) * big, Vector2(6, 12) * big), tone)
	c.draw_rect(Rect2(p + Vector2(4, -24) * big, Vector2(2, 24) * big), tone); c.draw_rect(Rect2(p + Vector2(6, -24) * big, Vector2(6, 4) * big), tone); c.draw_rect(Rect2(p + Vector2(8, -20) * big, Vector2(4, 4) * big), tone)
	c.draw_rect(Rect2(p + Vector2(-4, -3) * big, Vector2(2, 2) * big), Color(1, 1, 1, tone.a * 0.8))

## The tune, on five wires between two branches; the bird's hollow on the left.
func draw_view() -> void:
	var v := view
	var c := Color(BirdArt.COATS[which][0])
	v.draw_rect(Rect2(6, 6, v.size.x, v.size.y), Color(0, 0, 0, 0.4))
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color8(12, 26, 32))
	for i in 9: v.draw_rect(Rect2(0, 34 + i * 19, v.size.x, 19), Color8(16, 40, 44).lerp(Color8(24, 66, 60), i / 9.0))
	for i in 46:                                         # the forest behind it
		var x := i * 17.0
		var h := 26.0 + SideRoom.dice(i, 3.0) * 44.0
		for k in int(h / 8.0): v.draw_rect(Rect2(x + k * 1.0, v.size.y - 46 - k * 8.0, maxf(18.0 - k * 2.4, 4.0), 8), Color8(14, 44, 46))
	v.draw_rect(Rect2(0, v.size.y - 46, v.size.x, 46), Color8(10, 20, 28)); v.draw_rect(Rect2(0, v.size.y - 46, v.size.x, 2), Color(c, 0.6))
	v.draw_rect(Rect2(0, 0, v.size.x, 34), c.darkened(0.55)); v.draw_rect(Rect2(0, 0, v.size.x, 3), c.lightened(0.2)); v.draw_rect(Rect2(0, 34, v.size.x, 2), Color8(8, 14, 20))
	v.draw_string(PixelUI.font(), Vector2(18, 26), TITLES[which] if gone() or which == 3 else "SOMEBODY IN THE LEAVES", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var said: String = {SINGS: "LISTEN", ASKS: "HOW DOES IT GO ON?", WRONG: "THE LEAVES RUSTLE.  NOT THAT", OUT: "IT COMES OUT!"}.get(phase, "")
	v.draw_string(PixelUI.font(), Vector2(v.size.x - 18 - TalkBox.wide_of(said, 20), 26), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOOD if phase == OUT else (PixelUI.BAD if phase == WRONG else PixelUI.GOLD))
	var hole := Vector2(82, 124)
	for k in 14:                                         # its hollow, in leaves
		var way := Vector2.from_angle(k * TAU / 14.0 + 0.1 * sin(clock + k)) * 58.0
		v.draw_rect(Rect2((hole + way).snapped(Vector2(4, 4)) - Vector2(16, 12), Vector2(32, 24)), LEAF[k % 2].darkened(0.25 + 0.1 * (k % 3)))
	Pix.disc(v, hole, 52.0, Color8(8, 26, 28), 4.0)
	if which == 3 or phase == OUT: BirdArt.paint(v, which, 1 if hop > 0.3 or which == 3 else 0, hole + Vector2(0, 40.0 if which < 3 else 46.0) - Vector2(0, roundf(hop) * 4.0), false, Color.WHITE, 5.0 if which < 3 else 4.0)
	elif fposmod(clock, 3.0) > 0.14: for x in [-20, 8]: v.draw_rect(Rect2(hole + Vector2(x, -8.0 - roundf(hop) * 4.0), Vector2(12, 12)), Color(1.0, 0.92, 0.6)); v.draw_rect(Rect2(hole + Vector2(x + 4, -4.0 - roundf(hop) * 4.0), Vector2(6, 6)), Color8(18, 16, 26))
	for k in 5: v.draw_rect(Rect2((hole + Vector2(-50.0 + k * 24.0, 44.0 - absf(k - 2.0) * 7.0)).snapped(Vector2(4, 4)), Vector2(24, 12)), LEAF[(k + 1) % 2])
	var all := song()
	var left := 170.0
	var wide := (v.size.x - left - 40.0) / all.size()
	for i in 5:                                          # five wires
		var y := 184.0 - i * 26.0
		v.draw_rect(Rect2(left - 10, y - 1, v.size.x - left - 6, 2), Color(0.75, 0.95, 0.88, 0.2))
	for x in [left - 14, v.size.x - 18]: v.draw_rect(Rect2(x, 52, 6, 144), Color8(92, 48, 48)); v.draw_rect(Rect2(x, 52, 2, 144), Color8(148, 82, 66))
	for i in all.size():
		var x := left + 14.0 + (i + 0.5) * wide
		var tone := tint_of(i)
		if i < given():
			if (phase == SINGS and i >= at) or (phase == OUT and i >= at and at < all.size()): v.draw_rect(Rect2(x - 3, 122, 6, 4), Color(1, 1, 1, 0.12))
			else:
				var up := roundf(hop * 3.0) * 2.0 if i == at - 1 else 0.0
				note(v, Vector2(x, 184.0 - all[i] * 26.0 - up).snapped(Vector2(2, 2)), tone, 1.25)
			continue
		var k := i - given()
		var mine := phase == ASKS and k == slot
		v.draw_rect(Rect2(x - wide * 0.42, 52, wide * 0.84, 144), Color(tone if which == 3 else PixelUI.TEAL, 0.2 if mine else 0.08))
		if mine: v.draw_rect(Rect2(x - wide * 0.42, 52, wide * 0.84, 144), PixelUI.GOLD, false, 2.0)
		if phase == ASKS or phase == OUT or phase == WRONG: note(v, Vector2(x, 184.0 - answer[k] * 26.0).snapped(Vector2(2, 2)), Color(tone if which == 3 else Color(0.72, 1.0, 0.94), 1.0 if k <= slot or phase == OUT else 0.45), 1.25)
		else: v.draw_string(PixelUI.font(), Vector2(x - 5, 132), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.5))
	var foot := v.size.y - 17.0
	if which == 3:                                       # what the three have taught
		v.draw_string(PixelUI.font(), Vector2(18, foot), "YOU KNOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT_DIM)
		for b in 3: for i in SONGS[b].size(): v.draw_rect(Rect2(88 + b * 116 + i * 11, foot - SONGS[b][i] * 4.0 - 2.0, 8, 4), Color(BirdArt.COATS[b][0]).lightened(0.15))
		v.draw_string(PixelUI.font(), Vector2(450, foot), "W S  NOTE    F  NEXT    A  BACK    T  AGAIN    ESC", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEAL)
	else: v.draw_string(PixelUI.font(), Vector2(18, foot), "W S  HIGHER, LOWER      F  NEXT NOTE      A  BACK      T  LISTEN AGAIN      ESC  LEAVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEAL)
