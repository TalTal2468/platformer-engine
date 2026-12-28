class_name FieldRadio extends RadioBuoy
## ARRO's field radio on ARCADIA: a mast on three legs, a dish and a solar panel. F calls people, as at the buoy on TRITUS
## (RadioBuoy). There is one where the cadet lands, one by ASTRA-4's wreck and one at the foot of the peaks.

const HULL := Color8(228, 226, 218)
const DARK := Color8(46, 44, 58)
const STEEL := Color8(124, 132, 148)
const AMBER := Color8(232, 132, 62)
@export var flip := false

func _ready() -> void:
	super()
	reach = 74.0
	relay = "FIELD RADIO"
	hello = "ARRO field radio. The signal is *good*. Who do you want to call?"
	high = 172.0

func bob() -> Vector2: return Vector2.ZERO
func lean() -> float: return 0.0

func r(c: CanvasItem, x: float, y: float, w: float, h: float, tint: Color) -> void: c.draw_rect(Rect2(-x - w if flip else x, y, w, h), tint)

func bar(from: Vector2, to: Vector2, w: float, tint: Color) -> void:
	var n := int(maxf(absf(to.x - from.x), absf(to.y - from.y)) / 2.0)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n).snapped(Vector2(2, 2))
		r(self, p.x - w / 2.0, p.y, w, 2, tint)

func _draw() -> void:
	for x: float in [-26.0, 26.0]:                                   # three legs, pegged down
		bar(Vector2(0, -58), Vector2(x, 2), 6, DARK)
		bar(Vector2(0, -58), Vector2(x, 0), 2, STEEL)
		r(self, x - 6, 0, 12, 4, DARK)
	r(self, -4, -150, 8, 154, DARK); r(self, -2, -148, 4, 150, STEEL); r(self, -2, -148, 2, 150, STEEL.lightened(0.3))
	for y: float in [-126.0, -92.0]: r(self, -6, y, 12, 6, DARK); r(self, -4, y + 2, 8, 2, AMBER)
	# the set: a box on the mast, with a hand microphone on its wire
	r(self, -20, -62, 40, 34, DARK); r(self, -18, -60, 36, 30, HULL); r(self, -18, -60, 36, 4, Color.WHITE); r(self, -18, -34, 36, 4, HULL.darkened(0.25))
	r(self, -18, -52, 36, 4, AMBER)
	r(self, -14, -46, 18, 10, Color8(20, 32, 44))
	for i in 3: r(self, 8, -46 + i * 4, 8, 2, HULL.darkened(0.4))
	for i in 7: r(self, 20 + roundf(sin(i * 0.9) * 2.0) * 2.0, -46 + i * 4, 2, 4, DARK)
	r(self, 18, -20, 8, 10, DARK); r(self, 20, -18, 4, 4, STEEL)
	# the dish, looking up at the ship; it nods a little, after the signal
	var nod := roundf(sin(clock * 0.5)) * 2.0
	for i in 9:
		var u := i / 8.0
		var p := Vector2(12.0 + u * 30.0, -150.0 + u * 34.0 + nod)
		var deep := sin(u * PI) * 14.0
		r(self, snappedf(p.x - deep - 2.0, 2.0), snappedf(p.y, 2.0) - 2.0, deep + 8.0, 8, DARK)
	for i in 9:
		var u := i / 8.0
		var p := Vector2(12.0 + u * 30.0, -150.0 + u * 34.0 + nod)
		var deep := sin(u * PI) * 14.0
		r(self, snappedf(p.x - deep, 2.0), snappedf(p.y, 2.0), deep + 4.0, 4, HULL if i < 5 else HULL.darkened(0.18))
	bar(Vector2(24, -132 + nod), Vector2(42, -148 + nod), 2, STEEL)
	r(self, 40, -152 + nod, 6, 6, AMBER)
	# the solar panel, on the other side
	for i in 6: r(self, -46 + i * 6, -92 - i * 4, 8, 22, DARK)
	for i in 5: r(self, -42 + i * 6, -91 - i * 4, 4, 8, Color8(58, 98, 168)); r(self, -42 + i * 6, -81 - i * 4, 4, 8, Color8(44, 76, 140)); r(self, -42 + i * 6, -91 - i * 4, 4, 2, Color8(132, 178, 230))
	r(self, -12, -92, 10, 4, DARK)

func draw_light() -> void:
	var beat := 1.0 if fmod(clock, 2.0) < 0.25 else 0.25
	r(light, -4, -158, 8, 8, Color(1.0, 0.6, 0.3, 0.35 + 0.65 * beat))
	light.draw_texture_rect(LabArt.HALO, Rect2(-50, -204, 100, 100), false, Color(1.0, 0.62, 0.35, 0.45 * beat))
	for i in 4:
		var h := 2.0 + 2.0 * roundf(1.5 + 1.5 * sin(clock * 5.0 + i * 1.7))
		r(light, -12 + i * 4, -36 - h, 2, h, Color(0.4, 1.0, 0.8))
	for i in 3:                                                    # calling
		var u := fposmod(clock * 0.6 + i / 3.0, 1.0)
		for k in 5:
			var p := (Vector2(43, -150) + Vector2.from_angle(-PI / 4.0 + (k - 2) * 0.26) * (10.0 + u * 34.0)).snapped(Vector2(2, 2))
			r(light, p.x, p.y, 2, 2, Color(0.7, 1.0, 0.95, 0.6 * (1.0 - u)))
	draw_badge(-210.0)
