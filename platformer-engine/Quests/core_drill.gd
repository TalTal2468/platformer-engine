class_name CoreDrill extends QuestConsole
## KEEP IT WARM: ASTRA-4's core drill in the Trunks. With hot sap in its burner it runs once more and pushes out the core that was
## still inside it. Then a glass over it, from the bark to the heart: the rings are all alike, and they stop long before the bark.

const RUNS := 4.6
const RINGS := 44
const BARE := 0.27                     ## how much of it, from the bark inwards, has no rings at all
var pan_: SapPan
var ran := -1.0
var glass := 0.5
var been := Vector2(0.5, 0.5)
var push := 0.0

func _ready() -> void:
	super()
	look = Look.NONE
	bright = false
	material = null
	title = "THE LAST CORE"
	how = "A AND D MOVE THE GLASS. LOOK AT ALL OF IT, FROM THE BARK TO THE HEART."
	won_line = "Every ring as wide as the next. And then, out here, no more rings at all. It stopped."

func hot() -> bool: return Quests.flags.has("coredrill")
func pan() -> SapPan:
	if pan_ == null: pan_ = get_tree().get_first_node_in_group("sap_pan") as SapPan
	return pan_
func about() -> String: return "It needs hot sap from the Hollow. The old roots on the way are still warm."
func advice() -> String: return "LOOK AT THE CORE" if hot() else ("POUR IT IN" if pan() and pan().enough() else "IT NEEDS HOT SAP")

func use() -> void:
	if hot():
		if ran < 0.0 or ran > RUNS: super()
		return
	if pan() == null or not pan().carrying: MiningState.say(self, "The burner's stone cold. Hot sap, Mira said. From the tap in the Hollow.")
	elif not pan().enough(): MiningState.say(self, "That's not enough to light it. Six drops, at least.")
	else:
		pan().pour()
		ran = 0.0
		Quests.flag("coredrill")
		Sfx.play_part(self, "rocket_rumble", -24.0, 1.0, RUNS, 1.7)

func begin() -> void:
	glass = 0.5
	been = Vector2(0.5, 0.5)
	push = 0.0

func run(delta: float) -> void:
	var d := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	push = move_toward(push, d, delta * 6.0)
	glass = clampf(glass + push * delta * 0.42, 0.0, 1.0)
	been = Vector2(minf(been.x, glass), maxf(been.y, glass))
	if been.x < 0.03 and been.y > 0.97: win()

func live(delta: float) -> void:
	super(delta)
	var say := "F - LOOK AT THE CORE" if hot() else "F - POUR IT IN" if pan() and pan().carrying else "F - LOOK AT THE DRILL"
	if say != words:
		words = say
		prompt.text = say
	if ran >= 0.0 and ran <= RUNS:
		ran += delta
		if int(ran * 10.0) != int((ran - delta) * 10.0): Puff.burst(self, Vector2(-34, -172), Vector2(6, 2), 3, Color8(214, 222, 218), 1.1, Vector2(30, 90), 20.0, -40.0, Vector2(4, 8), 0.7, Vector2.UP)
		if ran > RUNS:
			Sfx.play(self, Sfx.knock(), -10.0)
			MiningState.say(self, "It runs! And there's a core coming out. They never got to look at this one.")

## The core lying on its side: bark on the left, the heart of the tree on the right.
func shade(u: float, v: float, grain: float) -> Color:
	var c := Color8(206, 146, 88)
	if u < 0.03: c = Color8(92, 48, 46) if grain > 0.24 else Color8(64, 34, 34)
	elif u < 0.045: c = Color8(140, 82, 62)
	elif u > BARE:
		var ring := (u - BARE) / (1.0 - BARE) * RINGS
		var part := fposmod(ring, 1.0)
		c = (Color8(98, 52, 40) if int(ring) % 11 == 0 else Color8(150, 92, 52)) if part < 0.24 else Color8(206, 146, 88) if part < 0.7 else Color8(222, 168, 108)
	if grain > 0.93: c = c.darkened(0.16)
	elif grain < 0.06: c = c.lightened(0.12)
	return c.darkened(0.3 * v * v)

## bend: the rings are pieces of circles, seen up close.
func wood(at: Rect2, from: float, to: float, k: float, bend := 0.0) -> void:
	var rows := int(at.size.y / (k * 2.0))
	for q in rows:
		var v := (q + 0.5) / rows * 2.0 - 1.0
		for x in range(0, int(at.size.x), int(k)):
			var u := lerpf(from, to, x / at.size.x) + bend * v * v
			if u < 0.0 or u > 1.0: continue
			box(Rect2(at.position.x + x, at.position.y + at.size.y * q / rows, k, at.size.y / rows + 1.0), shade(u, v, TrackPrints.rnd(floorf(u * 1100.0 / k) * 1.7 + q * 31.0)))

func paint() -> void:
	var all := Rect2(40, 306, 660, 44)
	box(all.grow(4.0), Color8(40, 26, 26))
	wood(all, 0.0, 1.0, 4.0)
	write(Vector2(40, 372), "BARK", 10, PixelUI.TEXT_DIM); write(Vector2(664, 372), "HEART", 10, PixelUI.TEXT_DIM)
	var x := all.position.x + all.size.x * glass
	view.draw_rect(Rect2(x - 40, all.position.y - 8, 80, all.size.y + 16), Color(0.45, 0.95, 0.85), false, 2.0)
	var big := Rect2(70, 78, 600, 190)                               # what the glass shows
	box(big.grow(6.0), Color8(112, 124, 144)); box(big.grow(2.0), Color8(18, 22, 36))
	wood(big, glass - 0.06, glass + 0.06, 5.0, 0.006)
	box(Rect2(big.position + Vector2(8, 8), Vector2(120, 6)), Color(1, 1, 1, 0.16)); box(Rect2(big.position + Vector2(8, 18), Vector2(48, 6)), Color(1, 1, 1, 0.12))

func _draw() -> void:
	var on := hot()
	var shake := Vector2(roundf(sin(clock * 60.0)), 0) * 2.0 if ran >= 0.0 and ran < RUNS else Vector2.ZERO
	var r := func(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(Vector2(x, y) + shake, Vector2(w, h)), c)
	var ink := Color8(40, 26, 26)
	var steel := Color8(124, 132, 148)
	var pale := Color8(214, 214, 202)
	for s: float in [-1.0, 1.0]:                                      # four legs, pegged into the moss
		for k in 12:
			r.call(s * (30 + k * 3) - 5, -76 + k * 7, 10, 8, ink)
			r.call(s * (30 + k * 3) - 3, -76 + k * 7, 6, 8, steel.darkened(0.25))
		r.call(s * 66 - 12, -2, 24, 6, ink)
	r.call(-74, -82, 148, 12, ink); r.call(-72, -80, 144, 8, Color8(176, 100, 66)); r.call(-72, -80, 144, 2, Color8(208, 136, 96))        # the deck
	r.call(-62, -138, 66, 58, ink); r.call(-60, -136, 62, 54, pale); r.call(-60, -136, 62, 4, Color.WHITE); r.call(-60, -98, 62, 5, Color8(70, 104, 178)); r.call(-60, -88, 62, 6, pale.darkened(0.25))         # the engine
	draw_string(PixelUI.font(), Vector2(-56, -112) + shake, "ASTRA-4", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color8(44, 52, 74))
	r.call(-42, -168, 16, 32, ink); r.call(-40, -166, 12, 30, steel.darkened(0.2)); r.call(-46, -172, 24, 6, ink)
	r.call(-14, -156, 26, 20, ink); r.call(-12, -154, 22, 16, Color8(84, 62, 58)); r.call(-10, -152, 18, 6, SapPan.HOT if on else Color8(52, 40, 42))      # its burner
	if on: for k in 3: r.call(-8 + k * 6, -160 - 2 * int(fposmod(clock * 7.0 + k * 1.3, 4.0)), 4, 8, Color(1.0, 0.8, 0.4, 0.85))
	r.call(16, -206, 30, 128, ink); r.call(18, -204, 26, 124, steel); r.call(18, -204, 6, 124, steel.lightened(0.25)); r.call(38, -204, 6, 124, steel.darkened(0.25))       # the mast
	for k in 9: r.call(20, -198 + k * 13, 22, 2, steel.darkened(0.45))
	var turn := int(clock * 14.0) % 3 if ran >= 0.0 and ran < RUNS else 0
	r.call(23, -78, 16, 80, ink); r.call(25, -78, 12, 78, Color8(176, 138, 78)); r.call(25, -78, 4, 78, Color8(222, 188, 118))        # and the bit, with its thread
	for k in 13:
		var y := -78 + (k * 6 + turn * 2)
		if y < -4: r.call(21, y, 6, 3, ink); r.call(25, y + 2, 6, 3, Color8(110, 80, 48)); r.call(31, y + 4, 6, 3, Color8(110, 80, 48)); r.call(35, y + 5, 6, 3, ink)
	for k in 5: r.call(12 + k * 8, -2 - 2 * (k % 2), 10, 6, Color8(150, 92, 52) if k % 2 else Color8(206, 146, 88))        # shavings
	r.call(10, -212, 42, 10, ink); r.call(12, -210, 38, 6, Color8(176, 100, 66))
	var out := clampf(ran / RUNS, 0.0, 1.0) if ran >= 0.0 else float(on)       # the core, out at the side on its tray
	if out > 0.0:
		r.call(44, -100, 10 + 74 * out, 16, ink)
		for k in int(36.0 * out): r.call(46 + k * 2, -98, 2, 12, Color8(150, 92, 52) if k % 4 == 0 and k < 26 else Color8(206, 146, 88) if k < 34 else Color8(92, 48, 46))
	for k in 8: r.call(-72 + k * 20, -2, 8, 6, Color8(25, 152, 124))                       # moss has got to it
	r.call(-66, -84, 20, 4, Color8(25, 152, 124)); r.call(30, -84, 34, 4, Color8(58, 176, 130))
	if on and not gone() and fmod(clock, 1.2) < 0.6: r.call(84, -120, 8, 4, PixelUI.GOLD)
