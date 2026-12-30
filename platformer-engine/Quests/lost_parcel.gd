class_name LostParcel extends QuestConsole
## LOST ON THE LINE: one of the parcels that fell off the train, its label washed off. The cadet looks inside, and takes it
## along; whose it is, they have to work out themselves (ParcelOwner).

## What is in each: its owner, the things, and the card with them.
const GOODS := {
	"Parcel1": {"to": "artist", "what": "SIX THIN BRUSHES, FOUR TUBES OF BLUE", "card": "\"You always said it's never the same blue twice.\""},
	"Parcel2": {"to": "painter", "what": "A ROLLER AS WIDE AS A HAND, A SAFETY HOOK", "card": "\"For the big letters. And this time, clip on first.\""},
	"Parcel3": {"to": "weaver", "what": "THREE BALLS OF WOOL: RED, GOLD AND TEAL", "card": "\"The last of the old colours. Make it a long one.\""},
	"Parcel4": {"to": "child", "what": "A TOY PROPELLER, A TIN OF CANDLES", "card": "\"So the cap flies again. Stay where your mother can see you.\""},
}
var age := 0.0

func _ready() -> void:
	super()
	look = Look.NONE
	title = "THE LABEL HAS WASHED OFF"
	won_line = "It says who it's from. Not who it's for."

func shy() -> bool: return true
func about() -> String: return "Look inside. Then think of somebody who could use it."
func advice() -> String: return "OPEN IT"
func begin() -> void:
	age = 0.0
	won_line = GOODS[name].card
	Puff.burst(get_parent(), global_position + Vector2(0, -18), Vector2(14, 10), 9, Color8(232, 216, 176), 0.6, Vector2(40, 120), 180.0, 60.0, Vector2(2, 4), 0.9)
	Sfx.play_part(self, "sand", -20.0, 0.0, 0.4)
func run(delta: float) -> void:
	age += delta
	if age > 0.5:
		won = true
		blip(880.0)

func paint() -> void:
	box(Rect2(20, 60, 700, 280), Color(0.05, 0.09, 0.12))
	for i in 24: box(Rect2(20 + i * 30, 60, 1, 280), Color(0.4, 0.8, 0.8, 0.04))
	goods(view, name, Vector2(370, 316), 6.0, clampf(age * 3.0, 0.0, 1.0))
	var s: String = GOODS[name].what
	var w := PixelUI.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	write(Vector2((view.size.x - w) / 2.0, 372), s, 20, PixelUI.TEXT)

func _draw() -> void:
	if gone(): return
	draw_texture_rect_region(ART2, Rect2(-20, -36, 40, 36), Rect2(0, 0, 20, 18))
	if wanted() and fmod(clock, 2.2) < 0.25: draw_rect(Rect2(8, -30, 4, 4), Color.WHITE)

## The open box and what is in it. at: the middle of its foot; k: how big a pixel is; up: 0 all still inside .. 1 to be seen
static func goods(c: CanvasItem, which: String, at: Vector2, k: float, up := 1.0) -> void:
	var r := func(x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2((at + Vector2(x, y) * k).round(), Vector2(w, h) * k), col)
	var card := Color8(206, 160, 108)
	r.call(-20.0, -17.0, 40.0, 5.0, card.darkened(0.5))                          # its back, and the flaps
	r.call(-26.0, -19.0, 7.0, 3.0, card.lightened(0.12))
	r.call(19.0, -19.0, 7.0, 3.0, card.lightened(0.12))
	var o := roundf((1.0 - up) * 16.0)
	match which:
		"Parcel1":
			for i in 6:
				var x := -15.0 + i * 3.0
				var y := -33.0 + (i * 5) % 7 + o
				r.call(x, y + 5.0, 1.0, 18.0, Color8(196, 146, 96))
				r.call(x, y + 3.0, 1.0, 3.0, Color8(200, 208, 226))
				r.call(x, y, 1.0, 3.0, Color8(60, 48, 60) if i % 2 else Color8(150, 100, 70))
			for i in 4:
				var x := 4.0 + i * 4.0
				var blue := [Color8(60, 110, 200), Color8(84, 170, 226), Color8(44, 76, 150), Color8(110, 210, 220)][i] as Color
				r.call(x, -26.0 + i % 2 * 2.0 + o, 3.0, 12.0, Color8(226, 230, 240))
				r.call(x, -22.0 + i % 2 * 2.0 + o, 3.0, 6.0, blue)
				r.call(x + 1.0, -28.0 + i % 2 * 2.0 + o, 1.0, 2.0, Color8(70, 74, 100))
		"Parcel2":
			r.call(-15.0, -31.0 + o, 17.0, 7.0, Color8(236, 240, 250))
			r.call(-15.0, -26.0 + o, 17.0, 2.0, Color8(176, 186, 216))
			r.call(-15.0, -31.0 + o, 2.0, 7.0, Color8(150, 160, 196))
			r.call(2.0, -28.0 + o, 3.0, 1.0, Color8(150, 156, 180))
			r.call(4.0, -28.0 + o, 1.0, 6.0, Color8(150, 156, 180))
			r.call(-6.0, -22.0 + o, 11.0, 1.0, Color8(150, 156, 180))
			r.call(-7.0, -22.0 + o, 2.0, 10.0, Color8(255, 134, 54))
			r.call(9.0, -29.0 + o, 7.0, 1.0, Color8(210, 218, 236))                  # the hook
			r.call(8.0, -28.0 + o, 1.0, 11.0, Color8(210, 218, 236))
			r.call(16.0, -28.0 + o, 1.0, 11.0, Color8(150, 160, 190))
			r.call(9.0, -17.0 + o, 7.0, 1.0, Color8(150, 160, 190))
			r.call(15.0, -25.0 + o, 3.0, 4.0, Color8(255, 206, 70))
			r.call(10.0, -16.0 + o, 5.0, 5.0, Color8(232, 84, 72))
		"Parcel3":
			var i := 0
			for q: Array in [[-10.0, -20.0, Color8(216, 62, 92)], [9.0, -20.0, Color8(44, 158, 152)], [0.0, -25.0, Color8(250, 200, 84)]]:
				for row in 13:
					var half := floorf(sqrt(maxf(42.0 - (row - 6.0) * (row - 6.0), 0.0)))
					r.call(q[0] - half, q[1] - 6.0 + row + o, half * 2.0 + 1.0, 1.0, (q[2] as Color).darkened(0.03 * row))
					r.call(q[0] - half + fposmod(row * 2.0, maxf(half * 2.0, 1.0)), q[1] - 6.0 + row + o, minf(3.0, half * 2.0 + 1.0), 1.0, (q[2] as Color).lightened(0.3))
				i += 1
		"Parcel4":
			r.call(-15.0, -30.0 + o, 9.0, 3.0, Color8(236, 84, 96))
			r.call(-4.0, -30.0 + o, 9.0, 3.0, Color8(236, 84, 96))
			r.call(-15.0, -30.0 + o, 9.0, 1.0, Color8(255, 150, 150))
			r.call(-4.0, -30.0 + o, 9.0, 1.0, Color8(255, 150, 150))
			r.call(-6.0, -31.0 + o, 2.0, 5.0, Color8(250, 250, 255))
			r.call(-6.0, -26.0 + o, 2.0, 12.0, Color8(84, 88, 116))
			r.call(6.0, -23.0 + o, 11.0, 11.0, Color8(84, 150, 190))
			r.call(6.0, -23.0 + o, 11.0, 2.0, Color8(150, 210, 230))
			r.call(9.0, -18.0 + o, 5.0, 4.0, Color8(250, 240, 214))
			for i in 4:
				r.call(7.0 + i * 2.5, -28.0 + i % 2 + o, 2.0, 6.0, Color8(250, 240, 220))
				r.call(7.5 + i * 2.5, -29.0 + i % 2 + o, 1.0, 1.0, Color8(80, 70, 80))
	r.call(-20.0, -12.0, 40.0, 12.0, card)
	r.call(-20.0, -12.0, 40.0, 1.0, card.lightened(0.3))
	r.call(-20.0, -2.0, 40.0, 2.0, card.darkened(0.25))
	r.call(17.0, -11.0, 3.0, 11.0, card.darkened(0.15))
	r.call(-9.0, -9.0, 18.0, 6.0, Color8(240, 230, 206))                         # where the address was
	for i in 3: r.call(-7.0 + i * 5.0, -7.0 + i % 2, 4.0, 1.0, Color8(130, 160, 196, 150))
	r.call(-6.0, -5.0, 9.0, 1.0, Color8(130, 160, 196, 90))
