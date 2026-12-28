class_name SeaRoom extends SideRoom
@warning_ignore_start("integer_division", "narrowing_conversion")
## TRITUS's hidden rooms (reached by SeaDoors): the organ under the arch, the rays' nursery, what the hillback lay on, and the
## long bones. As the other SideRooms, but their own pictures; the wet ones are full of water. There is air in all of them.

enum Kind {ORGAN, NURSERY, HATCH, BONES}
@export var kind := Kind.ORGAN
## How deep the suit says it is.
@export var metres := 130
var light: Color
var ocean: Ocean
const STONE := [Color8(30, 44, 58), Color8(44, 62, 76), Color8(62, 84, 98), Color8(88, 114, 124), Color8(126, 154, 158)]
const TEAL := Color(0.4, 1.0, 0.86)
const GOLD := Color(1.0, 0.8, 0.45)

func wet() -> bool: return kind in [Kind.NURSERY, Kind.BONES]

func _ready() -> void:
	super()
	light = [Color(0.86, 0.96, 1.0), Color(0.78, 0.96, 1.0), Color(0.92, 0.96, 1.0), Color(0.72, 0.84, 1.0)][kind]
	if wet():
		var water := SwimWater.new()
		water.size = size + Vector2(200, 300)
		water.position = Vector2(-100, -size.y - 200)
		add_child(water)

func enter(on: bool) -> void:
	super(on)
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean: ocean.room = self if on else (null if ocean.room == self else ocean.room)
	if on and kind == Kind.NURSERY: Wildlife.meet("ray")

func _draw() -> void:
	b(-AROUND, -AROUND, size.x + AROUND * 2.0, AROUND * 2.0, Color8(16, 24, 36))
	for i in 420: b(snappedf(-AROUND + dice(i, 1.0) * (size.x + AROUND * 2.0), 4.0), snappedf(-AROUND + dice(i, 2.0) * AROUND * 2.0, 4.0), 12 + int(dice(i, 3.0) * 5.0) * 8, 8 if i % 3 else 4, Color8(22, 33, 47))
	match kind:
		Kind.ORGAN: organ()
		Kind.NURSERY: nursery()
		Kind.HATCH: under_the_hill()
		Kind.BONES: bones()

## Big old blocks, darker towards the top.
func blocks(from: Color, to: Color, tall := 40.0) -> void:
	b(0, -size.y, size.x, size.y, from.darkened(0.5))
	for row in int(size.y / tall) + 1:
		var y := -size.y + row * tall
		var x := -dice(row, 5.0) * 60.0
		var i := 0
		while x < size.x:
			var w := 56.0 + int(dice(i, row) * 5.0) * 14.0
			var c := to.lerp(from, clampf(-y / size.y, 0.0, 1.0)).darkened(dice(row, i) * 0.16)
			var r := Rect2(x + 2, y + 2, w - 4, tall - 4).intersection(Rect2(0, -size.y, size.x, size.y))
			if r.size.x > 4.0 and r.size.y > 4.0:
				draw_rect(r, c)
				b(r.position.x, r.position.y, r.size.x, 2, c.lightened(0.14))
				b(r.position.x, r.end.y - 2, r.size.x, 2, c.darkened(0.25))
				if dice(i, row + 9.0) > 0.7: b(snappedf(r.position.x + dice(i, 2.0) * r.size.x * 0.7, 2.0), r.position.y + 10, 10, 2, c.darkened(0.2))
			x += w
			i += 1

func slab(y := 0.0) -> void:                      # the floor
	b(0, y - 6, size.x, 130, STONE[0]); b(0, y - 6, size.x, 4, STONE[4]); b(0, y - 2, size.x, 8, STONE[2])
	for i in int(size.x / 74.0) + 1: b(i * 74.0, y + 6, 70, 26, STONE[1]); b(i * 74.0, y + 6, 70, 2, STONE[2])

func pillar(x: float, w := 44.0) -> void:
	b(x - w / 2.0 - 4, -size.y, w + 8, size.y, STONE[0])
	for i in int(size.y / 48.0) + 1:
		var y := -size.y + i * 48.0
		var h := minf(44.0, -y)
		if h <= 0.0: continue
		b(x - w / 2.0, y, w, h, STONE[2]); b(x - w / 2.0, y, 6, h, STONE[4]); b(x + w / 2.0 - 12, y, 12, h, STONE[1]); b(x - w / 2.0, y, w, 2, STONE[3])
	b(x - w / 2.0 - 12, -22, w + 24, 18, STONE[0]); b(x - w / 2.0 - 10, -20, w + 20, 14, STONE[3]); b(x - w / 2.0 - 10, -20, w + 20, 3, STONE[4])
	b(x - w / 2.0 - 12, -size.y, w + 24, 26, STONE[0]); b(x - w / 2.0 - 10, -size.y, w + 20, 22, STONE[3]); b(x - w / 2.0 - 10, -size.y + 18, w + 20, 4, STONE[1])

## A carved picture's strokes, sunk into the wall: dark, with a light lower edge.
func carve(x: float, y: float, w: float, h: float) -> void:
	b(x, y, w, h, Color8(24, 38, 52)); b(x, y + h, w, 2, STONE[3])

func organ() -> void:
	blocks(STONE[1], STONE[2].darkened(0.1))
	for i in 3:                                      # the wall's picture: three jellies, each at its own height, and a line to its number
		var x := 150.0 + i * 118.0
		var y: float = [-392.0, -300.0, -208.0][i]
		b(x - 50, -440, 100, 330, Color8(36, 54, 68)); b(x - 50, -440, 100, 4, STONE[4]); b(x - 50, -114, 100, 4, STONE[0]); b(x - 50, -440, 4, 330, STONE[3])
		for j in 9: carve(x - [8, 14, 18, 20, 22, 22, 22, 20, 16][j], y - 24 + j * 4, [16, 28, 36, 40, 44, 44, 44, 40, 32][j], 3)
		for k in 4: for s in 6: b(x - 15 + k * 9 + int(s % 2) * 2, y + 16 + s * 6, 3, 5, Color8(24, 38, 52))
		for s in int((-140.0 - y - 56.0) / 12.0): b(x - 1, y + 60 + s * 12, 2, 6, STONE[3])
		for k in i + 1: carve(x - 4 - i * 6 + k * 12, -140, 6, 18)
	var mid := 760.0                                 # the organ itself: pipes up into the roof, tallest in the middle
	b(mid - 260, -470, 520, 470, Color8(24, 36, 48))
	for i in 17:
		var off := i - 8
		var x := mid + off * 29.0
		var top := -470.0 + absf(off) * 17.0 + (12.0 if i % 2 else 0.0)
		var c := Color8(96, 136, 136).darkened(0.18 if i % 2 else 0.0)
		b(x - 13, top - 4, 26, -top - 60, Color8(18, 28, 40)); b(x - 11, top, 22, -top - 68, c); b(x - 11, top, 5, -top - 68, c.lightened(0.35)); b(x + 5, top, 6, -top - 68, c.darkened(0.35))
		b(x - 13, top, 26, 6, c.lightened(0.25)); b(x - 7, -146, 14, 24, Color8(14, 22, 32)); b(x - 7, -122, 14, 3, c.lightened(0.3))
		for k in 3: if dice(i, k) > 0.5: b(x - 11, top + 40 + dice(k, i) * 180.0, 22, 3, Color8(70, 150, 122))
	b(mid - 276, -78, 552, 74, STONE[0]); b(mid - 272, -74, 544, 70, STONE[2]); b(mid - 272, -74, 544, 5, STONE[4]); for i in 14: b(mid - 262 + i * 39, -58, 30, 40, STONE[1]); b(mid - 262 + i * 39, -58, 30, 2, STONE[0])
	for x: float in [54.0, 470.0, 1050.0, 1160.0]: pillar(x)
	slab()
	b(20, 2, size.x - 40, 14, Color8(12, 30, 42))

func nursery() -> void:
	for i in 26: b(0, -size.y + i * size.y / 26.0, size.x, size.y / 26.0 + 1, Color8(52, 128, 146).lerp(Color8(20, 56, 88), i / 25.0))
	for layer in 3:                                 # rock walls standing behind each other, pale to dark
		var c: Color = [Color8(38, 96, 118), Color8(28, 72, 98), Color8(20, 50, 74)][layer]
		for i in int(size.x / 8.0):
			var x := i * 8.0
			var side := pow(absf(x / size.x - 0.5) * 2.0, 2.6 - layer * 0.5)
			var h := (0.2 + 0.1 * layer * 0.0 + side * (1.05 - layer * 0.12)) * size.y * 0.74 + sin(x * 0.013 + layer * 2.0) * 30.0 + sin(x * 0.041 + layer) * 14.0 - layer * 34.0
			h = snappedf(h, 4.0)
			b(x, -h, 8, h, c); b(x, -h, 8, 4, c.lightened(0.18))
			var roof := snappedf((46.0 + side * 120.0 + sin(x * 0.02 + layer * 3.0) * 26.0 + sin(x * 0.07) * 10.0) * (1.0 - layer * 0.24), 4.0)
			if absf(x - size.x * 0.52) > 150.0 + layer * 14.0: b(x, -size.y, 8, roof, c.darkened(0.12)); b(x, -size.y + roof, 8, 4, c.darkened(0.3))
	for q: Array in [[240, 1.0, 0], [610, 0.8, 1], [1010, 1.1, 2], [1430, 0.9, 0]]:          # round corals the young ones sleep between
		var r: float = 44.0 * q[1]
		var c: Color = [Color8(226, 116, 128), Color8(240, 176, 104), Color8(170, 128, 214)][q[2]]
		Pix.disc(self, Vector2(q[0], -14), r + 4.0, c.darkened(0.55), 4.0); Pix.disc(self, Vector2(q[0], -14), r, c.darkened(0.12), 4.0); Pix.disc(self, Vector2(q[0] - 8, -22), r * 0.62, c.lightened(0.12), 4.0)
		for k in 26: b(snappedf(q[0] + (dice(k, 1.0) - 0.5) * r * 1.6, 4.0), snappedf(-14.0 + (dice(k, 2.0) - 0.7) * r * 1.2, 4.0), 8, 4, c.darkened(0.35))
	sand(Color8(214, 190, 142), Color8(150, 128, 108))
	for i in 22:                                    # sea grass, in tufts
		var x := 90.0 + dice(i, 3.0) * (size.x - 180.0)
		for k in 7: b(x + k * 6, -10 - (12.0 + int(dice(i, k) * 9.0) * 4.0), 4, 14.0 + int(dice(i, k) * 9.0) * 4.0, Color8(72, 164, 120).darkened(dice(k, i) * 0.4))

func sand(top: Color, low: Color) -> void:
	for i in int(size.x / 4.0):
		var x := i * 4.0
		var h := snappedf(9.0 + sin(x * 0.02) * 5.0 + sin(x * 0.063) * 3.0, 2.0)
		b(x, -h, 4, h + 124, low); b(x, -h, 4, 12, top.darkened(0.12)); b(x, -h, 4, 4, top)
	for i in 150: b(snappedf(dice(i, 7.0) * size.x, 4.0), snappedf(10.0 + dice(i, 8.0) * 100.0, 4.0), 8, 4, low.lightened(0.12) if i % 2 else low.darkened(0.15))

func under_the_hill() -> void:
	blocks(Color8(40, 44, 70), Color8(74, 82, 110), 46.0)
	b(0, -size.y, size.x, 150, Color8(14, 16, 34))                      # the ceiling, a sky of stone
	for i in int(size.x / 8.0):
		var arch := snappedf(46.0 * pow(absf(i * 8.0 / size.x - 0.5) * 2.0, 2.0), 4.0)
		b(i * 8.0, -size.y + 150.0, 8, arch + 6.0, Color8(14, 16, 34)); b(i * 8.0, -size.y + 156.0 + arch, 8, 6, STONE[4]); b(i * 8.0, -size.y + 162.0 + arch, 8, 8, STONE[1])
	for i in 4:                                                        # it, through the ages: an egg, small, bigger, a hill with a forest on it
		var x: float = [130.0, 262.0, 432.0, 1010.0][i]
		var k: float = [0.12, 0.26, 0.5, 0.92][i]
		b(x - 118.0 * k - 22, -96 - 128.0 * k, 236.0 * k + 44, 128.0 * k + 40, Color8(46, 52, 80)); b(x - 118.0 * k - 22, -96 - 128.0 * k, 236.0 * k + 44, 3, STONE[4])
		if i == 0: for j in 7: carve(x - [6, 10, 12, 12, 12, 10, 6][j], -106 + j * 4, [12, 20, 24, 24, 24, 20, 12][j], 3)
		else: Hillback.whole(self, Vector2(x - 8.0 * k, -74), k * 0.8, 1.0, 0.4, 2, 1.0, Color(0.5, 0.58, 0.74))
	for x: float in [44.0, 560.0, 860.0, 1206.0]: pillar(x, 40.0)
	slab()

func bones() -> void:
	for i in 22: b(0, -size.y + i * size.y / 22.0, size.x, size.y / 22.0 + 1, Color8(22, 48, 82).lerp(Color8(12, 24, 48), i / 21.0))
	for layer in 2:
		var c: Color = [Color8(20, 40, 70), Color8(15, 30, 54)][layer]
		for i in int(size.x / 8.0):
			var x := i * 8.0
			var h := snappedf(120.0 - layer * 46.0 + sin(x * 0.006 + layer * 2.0) * 60.0 + sin(x * 0.031 + layer) * 16.0 + pow(absf(x / size.x - 0.5) * 2.0, 8.0) * 460.0, 4.0)
			b(x, -h, 8, h, c); b(x, -h, 8, 4, c.lightened(0.12))
			var roof := snappedf(50.0 - layer * 16.0 + sin(x * 0.017) * 22.0 + sin(x * 0.05 + 1.0) * 9.0 + pow(absf(x / size.x - 0.5) * 2.0, 6.0) * 90.0, 4.0)
			b(x, -size.y, 8, roof, c.darkened(0.15))
	var bone := Color8(206, 204, 186)
	var dim := Color8(120, 134, 146)
	for side in 2:                                                     # ribs behind the spine first, then the near ones
		for i in 15:
			var x := 520.0 + i * 66.0
			var big := sin(clampf((i + 1.6) / 17.0, 0.0, 1.0) * PI)
			var c := dim.darkened(0.25) if side == 0 else bone.darkened(0.05 * (i % 3))
			for k in 34:
				var u := k / 33.0
				var p := Vector2(x + (22.0 if side == 0 else 0.0) - sin(u * PI) * 44.0 * big, -(74.0 + 190.0 * big) * cos(u * PI * 0.5) - 6.0 + 0.0)
				p.x -= u * 26.0
				b(snappedf(p.x, 4.0), snappedf(p.y, 4.0), 12.0 - u * 4.0, 12, c.darkened(0.5)); b(snappedf(p.x, 4.0) + 2, snappedf(p.y, 4.0), 7.0 - u * 3.0, 10, c)
		if side == 0:
			for i in 44:                                               # the spine, down to a tail lying in the sand
				var u := i / 43.0
				var x := 1560.0 - i * 33.0
				var y := -272.0 * sin(clampf(1.06 - u * 1.02, 0.0, 1.0) * PI * 0.92 + 0.12) - 20.0
				var s := snappedf(lerpf(30.0, 8.0, u), 2.0)
				b(x - s / 2.0 - 2, y - s / 2.0 - 2, s + 4, s + 4, dim.darkened(0.6)); b(x - s / 2.0, y - s / 2.0, s, s, bone.darkened(0.08)); b(x - s / 2.0, y - s / 2.0, s, 4, bone.lightened(0.3)); b(x - 3, y - s / 2.0 - s * 0.7, 6, s * 0.7, bone.darkened(0.2))
	skull(Vector2(1690, -96), bone)
	sand(Color8(120, 134, 150), Color8(62, 74, 98))
	for row in 5: for i in 70:                                         # raked, all the way along it
		var x := 430.0 + i * 20.0
		b(x, 14 + row * 11 + roundf(sin(i * 0.5) * 1.5) * 2.0, 18, 3, Color8(88, 102, 124))
	for i in 9: lamp(470.0 + i * 145.0)

func skull(at: Vector2, c: Color) -> void:
	for j in 34:                                                       # a long head on its jaw, the mouth a little open
		var y := j * 4.0 - 74.0
		var u := (y + 74.0) / 136.0
		var from := -120.0 + 46.0 * pow(absf(u - 0.35) * 2.0, 2.0)
		var to := 236.0 * sqrt(clampf(1.0 - pow((u - 0.52) / 0.56, 2.0), 0.0, 1.0)) - 20.0
		if u > 0.62 and u < 0.74: to = minf(to, 10.0)
		b(at.x + snappedf(from, 4.0) - 4, at.y + y, snappedf(to - from, 4.0) + 8, 4, c.darkened(0.55))
		b(at.x + snappedf(from, 4.0), at.y + y, snappedf(to - from, 4.0), 4, c.darkened(0.04 + maxf(u - 0.4, 0.0) * 0.5) if j % 5 else c.darkened(0.16))
	Pix.disc(self, at + Vector2(16, -26), 30.0, c.darkened(0.55), 4.0); Pix.disc(self, at + Vector2(18, -24), 24.0, Color8(10, 18, 34), 4.0)
	for i in 10: b(at.x + 26 + i * 17, at.y + 8 + i % 2, 10, 6 + (i * 3) % 5, Color8(236, 232, 206)); b(at.x + 34 + i * 16, at.y + 24, 10, 5, Color8(236, 232, 206))      # its teeth, worn to stumps
	for i in 5: b(at.x - 90 + i * 14, at.y - 40 + (i * 7) % 11, 16, 2, c.darkened(0.35))

func lamp(x: float) -> void:
	b(x - 10, -18, 20, 14, Color8(26, 34, 50)); b(x - 8, -16, 16, 10, STONE[2]); b(x - 8, -16, 16, 3, STONE[4])
	b(x - 7, -40, 14, 24, Color8(26, 34, 50)); b(x - 5, -38, 10, 20, Color8(150, 116, 74)); b(x - 9, -44, 18, 6, STONE[3])

# ---------------------------------------------------------------- what moves in them
func m(x: float, y: float, w: float, h: float, c: Color) -> void: live.draw_rect(Rect2(x, y, w, h), c)
func halo(at: Vector2, r: float, c: Color) -> void: live.draw_texture_rect(LabArt.HALO, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func shaft(x: float, wide: float, c: Color) -> void:
	for i in 16:
		var a := (1.0 - i / 16.0) * (0.8 + 0.2 * sin(clock * 0.7 + x))
		m(snappedf(x - i * 9.0 - wide / 2.0, 2.0), -size.y + i * size.y / 16.0, wide + i * 10.0, size.y / 16.0, Color(c, c.a * a))

func motes(n: int, c: Color, up := 12.0) -> void:
	for i in n: m(snappedf(fposmod(dice(i, 1.0) * size.x + sin(clock * 0.4 + i) * 20.0, size.x), 2.0), snappedf(-fposmod(dice(i, 2.0) * size.y + clock * up * (0.5 + dice(i, 3.0)), size.y), 2.0), 4 if i % 4 == 0 else 2, 4 if i % 4 == 0 else 2, Color(c, c.a * (0.5 + 0.5 * sin(clock + i * 2.0))))

func draw_live() -> void:
	match kind:
		Kind.ORGAN:
			var y := 4.0                                           # the channel in the floor, and its light on the wall
			for i in int((size.x - 40.0) / 16.0): m(20 + i * 16, y + roundf(sin(clock * 1.6 + i * 0.6) * 1.2) * 2.0, 16, 4, Color(TEAL, 0.5 + 0.2 * sin(clock + i * 0.4)))
			for i in 30: m(snappedf(30 + i * 40 + sin(clock * 0.8 + i) * 14.0, 2.0), -30.0 - (i * 37) % 90, 26, 3, Color(TEAL, 0.05 + 0.04 * sin(clock * 1.3 + i * 1.9)))
			for i in 3:
				var at := Vector2(150.0 + i * 118.0, [-392.0, -300.0, -208.0][i])
				halo(at, 80.0, Color(SingingJelly.TINTS[i], 0.16 + 0.05 * sin(clock * 1.4 + i) + 0.3 * lit))
				m(at.x - 6, at.y - 10, 12, 10, Color(SingingJelly.TINTS[i], 0.5 + 0.2 * sin(clock * 1.4 + i)))
			halo(Vector2(760, -240), 420.0, Color(TEAL, 0.12 + 0.2 * lit))
			for i in 17:
				var a := 0.22 + 0.12 * sin(clock * 1.1 + i * 0.7) + lit * (0.4 + 0.3 * sin(clock * 3.0 - absf(i - 8.0) * 0.6))
				m(760 + (i - 8) * 29 - 5, -142, 10, 16, Color(TEAL if lit < 0.5 else SingingJelly.NOTE[i % 4], a))
				if lit > 0.0: for k in 3: m(snappedf(760 + (i - 8) * 29 + sin(clock + k * 2.0 + i) * 6.0, 2.0), -490.0 + absf(i - 8.0) * 17.0 - fposmod(clock * 26.0 + k * 21.0 + i * 13.0, 60.0) + 60.0, 4, 4, Color(SingingJelly.NOTE[(i + k) % 4], lit * 0.6))
			motes(34, Color(TEAL, 0.35), 9.0)
		Kind.NURSERY:
			for q: Array in [[size.x * 0.5, 110.0], [size.x * 0.58, 60.0], [size.x * 0.44, 50.0]]: shaft(q[0], q[1], Color(0.75, 1.0, 0.95, 0.085))
			motes(70, Color(0.85, 1.0, 0.98, 0.4), -8.0)
			var me := player.global_position - global_position + Vector2(0, -25)
			for i in 11:                                           # the young ones: round and round, and out of the cadet's way
				var u := clock * (0.32 + 0.05 * (i % 4)) + i * 1.9
				var p := Vector2(size.x * 0.5 + cos(u) * (210.0 + 46.0 * (i % 6)), -size.y * 0.5 + sin(u * 1.6 + i) * (70.0 + 16.0 * (i % 5)))
				var off := p - me
				if off.length() < 260.0: p += (off.normalized() if off.length() > 1.0 else Vector2.UP) * (260.0 - off.length()) * 0.8
				p = p.clamp(Vector2(60, -size.y + 90.0), Vector2(size.x - 60.0, -50))
				baby(p, 1.0 if -sin(u) * (1.0 if i % 3 else 0.8) > 0.0 else -1.0, i)
			for i in 4:                                            # and four asleep in the sand
				var x: float = [330.0, 720.0, 1130.0, 1540.0][i]
				live.draw_texture_rect_region(HurtRay.RAY, Rect2(x - 36, -40, 72, 48), Rect2(8 * 72, 0, 72, 48), Color(1.0, 0.95, 0.9))
				for k in 2: if fposmod(clock * 0.5 + i * 0.4 + k * 0.5, 1.0) < 0.8: m(x + 22 + k * 4, snappedf(-34.0 - fposmod(clock * 0.5 + i * 0.4 + k * 0.5, 1.0) * 50.0, 2.0), 4, 4, Color(0.85, 1.0, 1.0, 0.6))
		Kind.HATCH:
			for i in 130:                                          # the stars in the ceiling: a few, and all of them once the plates are lit
				var on := 0.22 if i % 5 == 0 else lit
				var tw := 0.65 + 0.35 * sin(clock * (1.0 + dice(i, 5.0)) + i)
				var s := 4.0 if i % 9 == 0 else 2.0
				m(snappedf(dice(i, 1.0) * size.x, 2.0), snappedf(-size.y + 8.0 + dice(i, 2.0) * 146.0, 2.0), s, s, Color([Color.WHITE, TEAL, GOLD][i % 3], on * tw))
			if lit > 0.0:                                          # and one of them is it, in stars
				for i in 11:
					var p: Vector2 = Vector2(size.x / 2.0 - 180.0, -size.y + 4.0) + PlateStone.SEEDS[i] * Vector2(1.4, 1.25)
					halo(p, 16.0, Color(TEAL, 0.5 * lit)); m(p.x - 3, p.y - 3, 6, 6, Color(1, 1, 1, lit))
					if i > 0: live.draw_dashed_line(p, Vector2(size.x / 2.0 - 180.0, -size.y + 4.0) + PlateStone.SEEDS[i - 1] * Vector2(1.4, 1.25), Color(TEAL, 0.3 * lit), 2.0, 6.0)
			for x: float in [44.0, 560.0, 860.0, 1206.0]: halo(Vector2(x, -150), 90.0, Color(GOLD, 0.28 + 0.05 * sin(clock * 5.0 + x))); m(x - 5, -160, 10, 16, Color(GOLD, 0.9))
			halo(Vector2(710, -60), 220.0, Color(TEAL, 0.12 + 0.16 * lit))
			motes(30, Color(GOLD, 0.3), 6.0)
		Kind.BONES:
			shaft(1650.0, 170.0, Color(0.6, 0.85, 1.0, 0.06))
			shaft(900.0, 90.0, Color(0.6, 0.85, 1.0, 0.045))
			for i in 9:
				var x := 470.0 + i * 145.0
				halo(Vector2(x, -30), 110.0, Color(GOLD, 0.34 + 0.06 * sin(clock * 3.0 + i * 1.7)))
				m(x - 4, -36, 8, 16, Color(1.0, 0.86, 0.55, 0.85 + 0.15 * sin(clock * 6.0 + i)))
			motes(80, Color(0.8, 0.92, 1.0, 0.35), -7.0)

func baby(p: Vector2, way: float, i: int) -> void:
	live.draw_set_transform(p.snapped(Vector2(2, 2)), sin(clock * 1.2 + i) * 0.2 * way, Vector2(way, 1))
	for k in 9: m(-18 - k * 4, snappedf(sin(clock * 5.0 - k * 0.6 + i) * k * 0.6, 2.0), 4, 2, Color8(146, 131, 131))
	live.draw_texture_rect_region(HurtRay.RAY, Rect2(-27, -18, 54, 36), Rect2(int(clock * 9.0 + i * 3) % 8 * 72, 0, 72, 48), Color(1.05, 1.0, 0.95) if i % 2 else Color(0.92, 0.98, 1.08))
	live.draw_set_transform(Vector2.ZERO)
