class_name TornNote extends QuestThing
## THE LAST DAY: a page somebody of ASTRA-4 wrote on the last day, still lying where they put it. F reads it.

enum Spot {CHAIR, CAMP, ROPE, HELMET}
@export var spot := Spot.CHAIR
const PAGES := {
	"NoteMori": ["M.", "I'm not leaving this chair. If the ones who flew ahead answer, somebody has to be here to hear it. I've got my own box with me: plasters, pills, needles. Go."],
	"NoteCamp": ["H.", "Checked the packs. Vex has the lamp, and won't lend it. And for the last time: don't send Vex to the water. Vex can't swim."],
	"NoteRope": ["O.", "The ladder's gone. Whoever goes down to the rig today takes the rope, or doesn't come up again."],
	"NoteFlare": ["H.", "Okonjo asked for the flare. I said no. The flare goes where the sky is open and the water gives the light back twice."]}
var t := 0.0
var layer: CanvasLayer
var view: Control
var lamp: PointLight2D

func _ready() -> void:
	super()
	if spot == Spot.CAMP: z_index = 6                       # (in front of the trees on the slope)
	if spot >= Spot.ROPE:                                # (in the caves: somebody left a lamp on)
		material = SideRoom.unshaded()
		lamp = TimeOfDay.glow_light(Color(1.0, 0.78, 0.46), 130.0)
		lamp.position = Vector2(-26, -30)
		add_child(lamp)

func use() -> void:
	hold(true)
	t = 0.0
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.draw.connect(draw_view)
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.play_part(self, "leaves", -20.0, 0.0, 0.5, 1.5)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null

func live(delta: float) -> void:
	if lamp: lamp.energy = 0.75 + 0.1 * sin(clock * 9.0) + 0.06 * sin(clock * 23.0)
	if not busy: return
	t += delta
	if view: view.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not busy or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if t > 0.5 and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		dropped()
		hold(false)
		Quests.collect(quest, name)

## A torn page with its words on it, at `at`.
static func page(c: CanvasItem, r: Rect2, words_on_it: String, by: String, fs := 20, seed_ := 1.0) -> void:
	c.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.35))
	c.draw_rect(r, Color8(226, 212, 180))
	for k in int(r.size.x / 8.0):                        # torn along the foot, stained
		var h := 4.0 + floorf(SideRoom.dice(k, seed_) * 4.0) * 4.0
		c.draw_rect(Rect2(r.position.x + k * 8, r.end.y, 8, h), Color8(226, 212, 180)); c.draw_rect(Rect2(r.position.x + k * 8, r.end.y + h - 2, 8, 2), Color8(180, 156, 122))
	for k in 6: c.draw_rect(Rect2((r.position + Vector2(SideRoom.dice(k, seed_ + 3.0) * (r.size.x - 60.0), SideRoom.dice(k, seed_ + 5.0) * (r.size.y - 20.0))).snapped(Vector2(4, 4)), Vector2(20 + k * 7, 8 + k % 3 * 4)), Color(0.62, 0.46, 0.3, 0.13))
	for y in int(r.size.y / 30.0): c.draw_rect(Rect2(r.position.x, r.position.y + 34 + y * 30.0, r.size.x, 2), Color(0.35, 0.5, 0.66, 0.2))
	c.draw_rect(Rect2(r.position.x + 26, r.position.y, 2, r.size.y), Color(0.8, 0.3, 0.3, 0.35)); c.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color8(250, 240, 214))
	c.draw_multiline_string(PixelUI.font(), r.position + Vector2(40, 32 if fs == 20 else 20), words_on_it, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60.0, fs, -1, Color8(52, 44, 66))
	c.draw_string(PixelUI.font(), Vector2(r.end.x - 40, r.end.y - 8), by, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color8(140, 50, 56))

func draw_view() -> void:
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(0.02, 0.03, 0.06, minf(t * 3.0, 0.6)))
	var r := Rect2(((view.size - Vector2(560, 230)) / 2.0 + Vector2(0, maxf(0.0, 0.35 - t) * 700.0)).round(), Vector2(560, 230))
	page(view, r, PAGES[String(name)][1], PAGES[String(name)][0], 20, spot + 1.0)
	view.draw_rect(Rect2(r.position + Vector2(240, -12), Vector2(80, 24)), Color(0.95, 0.9, 0.7, 0.55))
	view.draw_string(PixelUI.font(), Vector2(roundf(view.size.x / 2.0) - 60, r.end.y + 62), "F  KEEP IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)

func q(list: Array) -> void: for e: Array in list: draw_rect(Rect2(e[0], e[1], e[2], e[3]), Color8(e[4], e[5], e[6]))

func _draw() -> void:
	draw_rect(Rect2(-46, -3, 92, 5), Color(0, 0, 0, 0.25))
	match spot:
		Spot.CHAIR:                                      # a pilot's seat, pulled out onto the sand, a radio beside it
			q([[-22, -62, 14, 46, 28, 32, 44], [-20, -60, 10, 42, 96, 106, 124], [-20, -60, 4, 42, 150, 160, 172], [-22, -72, 14, 12, 28, 32, 44], [-20, -70, 10, 8, 214, 122, 70], [-22, -24, 40, 12, 28, 32, 44], [-20, -22, 36, 8, 96, 106, 124], [-20, -22, 36, 2, 160, 170, 180], [-8, -12, 6, 10, 60, 66, 82], [-20, -2, 32, 4, 28, 32, 44], [-10, -40, 26, 4, 28, 32, 44],
				[28, -30, 30, 30, 28, 32, 44], [30, -28, 26, 26, 196, 196, 184], [30, -28, 26, 4, 236, 236, 222], [34, -20, 10, 8, 38, 62, 66], [48, -20, 4, 4, 214, 122, 70], [48, -12, 4, 4, 90, 100, 110], [52, -64, 2, 36, 150, 160, 172]])
			if fmod(clock, 2.4) < 0.3: draw_rect(Rect2(36, -18, 6, 4), Color8(120, 240, 190))
			for k in 8: draw_rect(Rect2((Vector2(-14 + k * 6, -44 + sin(k * 0.8) * 8.0 + k * 2)).snapped(Vector2(2, 2)), Vector2(6, 2)), Color8(40, 44, 56))
		Spot.CAMP:                                       # a tent, half down, and a cold fire
			for k in 11: draw_rect(Rect2(-66 + k * 5, -6 - k * 5, 88 - k * 8, 6), Color8(196, 104, 62).darkened(0.08 * (k % 2))); draw_rect(Rect2(-66 + k * 5, -6 - k * 5, 6, 6), Color8(236, 154, 96))
			q([[-34, -34, 18, 34, 48, 28, 36], [-30, -28, 10, 28, 30, 18, 26], [-16, -62, 4, 10, 90, 80, 84], [22, -2, 14, 3, 90, 80, 84]])
			q([[36, -8, 10, 8, 110, 112, 124], [44, -6, 10, 6, 140, 142, 150], [64, -8, 10, 8, 110, 112, 124], [52, -12, 14, 4, 60, 44, 44], [48, -8, 20, 4, 38, 30, 34], [56, -16, 4, 8, 80, 58, 50], [80, -20, 16, 20, 60, 66, 82], [82, -18, 12, 16, 126, 134, 148], [82, -22, 12, 4, 60, 66, 82]])
		Spot.ROPE:                                       # a coil of rope on a crate, a lamp that never went out
			q([[4, -30, 44, 30, 28, 22, 26], [6, -28, 40, 26, 126, 88, 58], [6, -28, 40, 4, 176, 130, 86], [6, -16, 40, 2, 86, 58, 44], [12, -40, 28, 12, 60, 44, 36], [14, -38, 24, 8, 204, 172, 112], [14, -34, 24, 2, 150, 118, 74], [20, -44, 14, 4, 204, 172, 112], [38, -34, 4, 26, 204, 172, 112]])
			lantern()
		Spot.HELMET:                                     # a helmet, set down neatly on folded gloves
			q([[2, -10, 40, 10, 44, 48, 62], [4, -8, 36, 6, 150, 156, 164], [6, -40, 32, 30, 28, 32, 44], [8, -38, 28, 26, 226, 226, 214], [8, -38, 28, 4, 250, 250, 240], [14, -32, 24, 16, 28, 32, 44], [16, -30, 20, 12, 52, 78, 96], [18, -28, 6, 4, 150, 200, 210], [8, -18, 6, 4, 214, 122, 70], [44, -4, 10, 4, 150, 156, 164]])
			lantern()
	if not gone():
		var at := {Spot.CHAIR: Vector2(-4, -34), Spot.CAMP: Vector2(86, -34), Spot.ROPE: Vector2(20, -58), Spot.HELMET: Vector2(16, -56)}[spot] as Vector2 + Vector2(0, roundf(sin(clock * 1.7) * 1.5) * 2.0)
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(18, 16)), Color8(60, 48, 56)); draw_rect(Rect2(at, Vector2(14, 12)), Color8(236, 224, 192)); for k in 3: draw_rect(Rect2(at + Vector2(2, 2 + k * 3), Vector2(10 - k * 3, 1)), Color8(90, 80, 100))

func lantern() -> void:
	q([[-34, -8, 18, 8, 60, 52, 56], [-32, -30, 14, 22, 28, 26, 32], [-30, -28, 10, 18, 255, 206, 120], [-27, -26, 4, 14, 255, 246, 214], [-34, -34, 18, 4, 60, 52, 56], [-28, -42, 6, 8, 90, 80, 84]])
	for k in 4: Pix.disc(self, Vector2(-25, -20), 18.0 + k * 14.0, Color(1.0, 0.74, 0.4, 0.09 + 0.01 * sin(clock * 9.0)), 4.0)
