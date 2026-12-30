class_name StreetShop extends Node2D
@warning_ignore_start("integer_division", "shadowed_variable_base_class")
## The two shops of Upgrade Street, behind a VendorStation (this node: the middle of the floor): 0 the Drone Hangar, 1 the
## Coin Exchange. Lacquer and tiles outside, light inside, and an explorer of ARRO behind each counter.


const IDS := ["magnet", "greed", "crit_coins", "haggler"]
const INK := Color8(18, 14, 38)
const WOOD := [Color8(66, 26, 52), Color8(116, 40, 66), Color8(170, 62, 80), Color8(232, 112, 96)]
const TILE := [Color8(26, 40, 78), Color8(40, 70, 118), Color8(66, 112, 160)]

@export_range(0, 1) var kind := 0
var clock := 0.0
var step := 0.0
var half := 230.0
var tall := 226.0
var neon := Color(0.36, 0.92, 1.0)
var neon_2 := Color(1.0, 0.4, 0.72)
var keeper: Keeper

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == 1:
		half = 176.0
		tall = 206.0
		neon = Color(1.0, 0.78, 0.34)
		neon_2 = Color(1.0, 0.36, 0.4)
	keeper = Keeper.new(self, "Drones" if kind == 0 else "Utility")

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and absf(cam.get_screen_center_position().x - global_position.x) > 1200.0: return
	clock += delta
	keeper.tick(delta)
	step += delta
	if step < 1.0 / 30.0: return
	step = 0.0
	queue_redraw()

func block(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(roundf(x / 2.0) * 2.0, roundf(y / 2.0) * 2.0, w, h), c)

func bar(x: float, y: float, w: float, h: float, c: Color) -> void:      # a neon tube, and what it does to the air
	for k in 3: block(x - 4 - k * 6, y - 4 - k * 6, w + 8 + k * 12, h + 8 + k * 12, Color(c, 0.07))
	block(x, y, w, h, c)
	block(x, y, w if w > h else 2.0, 2.0 if w > h else h, c.lightened(0.6))

func _draw() -> void:
	block(-half, -tall, half * 2.0, tall, INK)
	for i in 6: block(-half + 12, -tall + i * tall / 6.0, half * 2.0 - 24, tall / 6.0 + 2.0, (Color8(44, 58, 108) if kind == 0 else Color8(122, 58, 62)).lerp(Color8(20, 20, 50), i / 6.0))
	if kind == 0: hangar()
	else: exchange()
	for s: float in [-1.0, 1.0]:                                               # lacquered posts, with a lantern on each
		block(s * (half - 8) - 10, -tall, 20, tall, WOOD[1])
		block(s * (half - 8) - 10, -tall, 6, tall, WOOD[2])
		block(s * (half - 8) + 6, -tall, 4, tall, WOOD[0])
		block(s * (half - 8) - 14, -12, 28, 12, TILE[0])
		block(s * (half - 8) - 14, -12, 28, 4, TILE[2])
		var x := s * (half + 22.0) + 2.0 * roundf(sin(clock * 1.3 + s))
		block(x - 1, -tall + 6, 2, 22, WOOD[3])
		for k in 3: block(x - 20 - k * 8, -tall + 20 - k * 8, 40 + k * 16, 42 + k * 16, Color(1.0, 0.4, 0.25, 0.06))
		for q: Array in [[-8, 28, 16], [-14, 32, 28], [-16, 38, 32], [-14, 50, 28], [-8, 54, 16]]: block(x + q[0], -tall + q[1], q[2], 12.0 if q[1] == 38 else 4.0, Color8(236, 74, 62))
		block(x - 6, -tall + 34, 12, 18, Color8(255, 190, 110))
		block(x - 1, -tall + 58, 2, 14, Color8(250, 210, 100))
	roof()

## Tiles, and corners that turn up.
func roof() -> void:
	var y := -tall
	for j in 9:
		var w := half + 40.0 - j * 9.0
		block(-w, y - 4 - j * 6, w * 2.0, 6, TILE[1] if j % 2 else TILE[0])
		block(-w, y - 4 - j * 6, w * 2.0, 2, TILE[2] if j % 2 else TILE[1])
	for x in range(-int(half) - 24, int(half) + 26, 14): block(x, y - 2, 8, 6, TILE[2])
	for s: float in [-1.0, 1.0]:
		for k in 7: block(s * (half + 34.0 + k * 5.0) - 5.0, y - 6 - k * k, 12, 8, TILE[1])
		block(s * (half + 66.0) - 4.0, y - 52, 8, 8, neon_2)
	bar(-half - 34, y + 4, half * 2.0 + 68, 4, neon)
	block(-half + 44, y - 62, half * 2.0 - 88, 8, WOOD[2])
	block(-half + 44, y - 62, half * 2.0 - 88, 2, WOOD[3])

func counter(x: float, w: float) -> void:
	block(x, -44, w, 44, WOOD[1])
	for i in int(w / 22.0): block(x + 5 + i * 22, -34, 14, 26, WOOD[0])
	block(x - 4, -50, w + 8, 8, WOOD[2])
	block(x - 4, -50, w + 8, 2, WOOD[3])
	block(x, -8, w, 4, neon)

func hangar() -> void:
	for x in range(-200, 210, 34): block(x, -tall + 10, 2, tall - 20, Color(0.5, 0.7, 1.0, 0.1))
	var others := Field.DRONES.slice(1)                                         # over the counter: the one to begin with
	var gold := Color8(255, 212, 108)
	block(-208, -tall + 20, 116, 98, INK)
	block(-204, -tall + 24, 108, 90, Color8(30, 66, 74))
	for k in 5: block(-198 + k * 9, -tall + 94 - k * 14, 96 - k * 18, 14, Color(0.7, 1.0, 0.5, 0.08))
	DroneArt.paint(self, Vector2(-150, -tall + 58 + 2.0 * roundf(sin(clock * 2.0))), Field.DRONES[0], maxi(Upgrades.get_level(Field.DRONES[0]), 1), clock)
	for k in 6: block(-202 + (k % 2) * 100, -tall + 28 + (k / 2) * 26, 4, 4, gold if (int(clock * 3.0) + k) % 3 else Color.WHITE)
	block(-204, -tall + 94, 108, 20, gold)
	draw_string(preload("res://Assets/Fonts/arro_pixel.fnt"), Vector2(-204, -tall + 111), "TOP PICK", HORIZONTAL_ALIGNMENT_CENTER, 108, 20, INK)
	for j in 3: block(-166 + j * 11, -tall + 88, 8, 4, Color8(158, 230, 104) if j < Upgrades.get_level(Field.DRONES[0]) else Color8(58, 66, 104))
	keeper.paint(self, Vector2(-150, -32))
	counter(-206, 112)
	for k in 3: block(-120 + k * 7, -58 - k * 2, 5, 8, [neon_2, neon, Color8(255, 212, 108)][k])
	for i in others.size():                                                    # their bays
		var id: String = others[i]
		var rank := Upgrades.get_level(id)
		var tint: Color = Field.CARD[id].color
		var x := -40.0 + (i % 3) * 92.0
		var y := -100.0 + (i / 3) * 92.0
		block(x - 42, y - 86, 84, 88, INK)
		block(x - 38, y - 82, 76, 78, Color8(26, 44, 84))
		for k in 4: block(x - 34 + k * 5, y - 14 - k * 16, 68 - k * 10, 16, Color(tint, 0.07))
		for k in 3: block(x - 34 + k * 26, y - 82, 2, 78, Color(0.6, 0.8, 1.0, 0.1))
		DroneArt.paint(self, Vector2(x, y - 46 + 2.0 * roundf(sin(clock * 2.0 + i))), id, rank, clock + i * 0.13)
		block(x - 28, y - 14, 56, 6, TILE[2])
		block(x - 22, y - 8, 44, 4, tint)
		if Field.equipped(id): bar(x - 38, y - 82, 76, 2, Color8(255, 212, 108))
		for j in 3: block(x - 15 + j * 11, y - 2, 8, 4, tint if j < rank else Color8(58, 66, 104))
	var top := -tall - 62.0                                                    # on the roof: a pad, and one just coming in
	block(-70, top - 8, 140, 8, TILE[1])
	block(-70, top - 8, 140, 2, TILE[2])
	for i in 6: block(-62 + i * 23, top - 12, 10, 4, neon if (int(clock * 6.0) + i) % 6 else Color.WHITE)
	var u := fposmod(clock * 0.16, 1.0)
	var fly := Vector2(-260.0 * pow(1.0 - minf(u * 2.5, 1.0), 2.0) + 300.0 * pow(maxf(u * 2.5 - 1.5, 0.0), 2.0), top - 44.0 - 110.0 * pow(1.0 - minf(u * 2.5, 1.0), 2.0) - 120.0 * pow(maxf(u * 2.5 - 1.5, 0.0), 2.0) + 2.0 * roundf(sin(clock * 3.0)))
	if u < 0.95: DroneArt.paint(self, fly, Field.DRONES[int(clock * 0.16) % Field.DRONES.size()], 3, clock, 2.0)

func exchange() -> void:
	for j in 3:                                                                # shelves of coins, in rolls and piles
		var y := -tall + 58.0 + j * 40.0
		for s: float in [-1.0, 1.0]:
			var x0 := -150.0 if s < 0.0 else 74.0
			block(x0, y, 76, 6, WOOD[2])
			block(x0, y + 4, 76, 2, WOOD[0])
			for k in 7:
				var n := 1 + (k * 5 + j * 3 + int(s)) % 5
				for q in n:
					block(x0 + 4 + k * 10, y - 4 - q * 4, 8, 4, Color8(214, 140, 48))
					block(x0 + 4 + k * 10, y - 4 - q * 4, 8, 2, Color8(255, 214, 110))
	keeper.paint(self, Vector2(-72, -32))
	counter(-120, 240)
	var paw := -86.0 - 10.0 * absf(sin(clock * 2.6))                              # the lucky cat, waving them in
	var gold := [Color8(255, 246, 214), Color8(236, 214, 190), Color8(236, 74, 62), Color8(255, 212, 108)]
	block(74, -84, 34, 34, gold[0])
	block(70, -112, 42, 32, gold[0])
	for x: float in [70.0, 100.0]:
		block(x, -120, 12, 10, gold[0])
		block(x + 4, -116, 4, 6, gold[2])
	for x: float in [78.0, 98.0]: block(x, -102, 6, 4, INK)
	block(88, -96, 6, 4, gold[2])
	block(70, -82, 42, 4, gold[2])
	block(86, -80, 10, 10, gold[3])
	block(104, paw - 16, 12, 30, gold[0])
	block(104, paw - 16, 12, 4, gold[1])
	block(82, -66, 18, 14, gold[3])
	for i in 7:                                                                # a belt of coins going through
		var x := -112.0 + fposmod(clock * 26.0 + i * 24.0, 168.0)
		block(x, -58, 10, 8, Color8(255, 212, 108))
		block(x + 2, -56, 6, 4, Color8(214, 140, 48))
	for i in IDS.size():                                                       # what has been bought
		for j in Upgrades.get_max_level(IDS[i]): block(-150 + (i / 2) * 260 + j * 11, -26 + (i % 2) * 12, 8, 6, neon if j < Upgrades.get_level(IDS[i]) else Color8(84, 56, 72))
	var c := Vector2(0, -tall - 118.0 + 2.0 * roundf(sin(clock * 1.6) * 2.0))      # over the roof: a coin of light, turning
	var w := absf(cos(clock * 1.2))
	for k in 5: block(-14 - k * 6, -tall - 64 - k * 10, 28 + k * 12, 10, Color(neon, 0.13 - k * 0.02))
	for y in range(-44, 45, 4):
		var h := sqrt(maxf(44.0 * 44.0 - y * y, 0.0)) * w
		var edge := 6.0
		block(c.x - h, c.y + y, h * 2.0, 2, Color(neon, 0.34))
		block(c.x - h, c.y + y, edge, 4, neon)
		block(c.x + h - edge, c.y + y, edge, 4, neon)
		if absf(y) < 18.0 and h > 20.0: block(c.x - 14.0 * w, c.y + y, 28.0 * w, 4, Color(neon.lightened(0.5), 0.9))
