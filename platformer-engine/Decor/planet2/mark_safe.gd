class_name MarkSafe extends WorksRoom
## The safe with the ship's voice in it: three dials, each under a mark. The same marks are painted in the other three
## rooms, with strokes beside them: that many.

const DIALS := [Vector2(24700, 4090), Vector2(24800, 4090), Vector2(24900, 4090)]
const NAMES := ["SHELL", "RAY", "EYE"]
const DOOR_X := 25010.0
const VOICE := Vector2(25150, 4070)

var set_to := [1, 1, 1]
var turning := [0.0, 0.0, 0.0]
var open := false
var gap := 0.0
var taken := false
var wall: StaticBody2D

func _ready() -> void:
	super()
	wall = LabArt.solid(self, [Rect2(DOOR_X - 16.0, 3980, 32, 160)])

func _process(delta: float) -> void:
	if not begin(delta): return
	for i in 3:
		turning[i] = move_toward(turning[i], 0.0, delta * 4.0)
		if not open and ask("F - TURN THE DIAL", DIALS[i], 46.0):
			set_to[i] = int(set_to[i]) % 5 + 1
			turning[i] = 1.0
			Sfx.play(self, TritusSfx.sound("tick"), -4.0)
			if range(3).all(func(k: int) -> bool: return set_to[k] == works.MARKS[NAMES[k]]):
				open = true
				wall.queue_free()
				Sfx.play_part(self, "activate", -10.0)
	if open: gap = move_toward(gap, 1.0, delta * 0.9)
	if open and not taken and me.distance_to(VOICE) < 46.0:
		taken = true
		works.give("voice")
	end(delta)

func draw_glow() -> void:
	for i in 3:
		var p: Vector2 = DIALS[i]
		glow.draw_rect(Rect2(p - Vector2(26, 26), Vector2(52, 60)), Color(0.05, 0.08, 0.11))
		glow.draw_rect(Rect2(p - Vector2(24, 24), Vector2(48, 56)), Color(0.13, 0.19, 0.24))
		for k in 5:
			var q := p + Vector2.from_angle(-PI / 2.0 + TAU * k / 5.0 + turning[i] * 0.4) * 17.0
			glow.draw_rect(Rect2(q.snapped(Vector2(2, 2)) - Vector2(3, 3), Vector2(6, 6)), LabArt.GLOW if k < int(set_to[i]) else Color(0.24, 0.34, 0.4))
		works.draw_glyph(glow, NAMES[i], p + Vector2(0, -52), Color(LabArt.GLOW, 0.9))
	var h := roundf(80.0 * (1.0 - gap * 0.94) / 2.0) * 2.0
	for y: float in [3980.0, 4140.0 - h]:
		glow.draw_rect(Rect2(DOOR_X - 16.0, y, 32, h), Color(0.07, 0.1, 0.14))
		glow.draw_rect(Rect2(DOOR_X - 13.0, y + 2.0, 26, maxf(h - 4.0, 0.0)), Color(0.26, 0.34, 0.4))
		glow.draw_rect(Rect2(DOOR_X - 13.0, y + 2.0, 4, maxf(h - 4.0, 0.0)), Color(0.42, 0.53, 0.57))
	if not taken and gap > 0.3: works.draw_part(glow, "voice", VOICE + Vector2(0, sin(clock * 1.4) * 3.0), clock)
