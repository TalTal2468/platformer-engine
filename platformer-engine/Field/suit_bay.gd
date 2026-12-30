extends Node2D
## The Suit Works: ARRO's newest suit in a glass tube, and whoever volunteered to wear it, arms going over it, gauges for what has been fitted.
var clock := 0.0
var keeper: Keeper

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	keeper = Keeper.new(self, "Suit")

func _process(delta: float) -> void:
	if get_viewport().get_camera_2d() and absf(get_viewport().get_camera_2d().get_screen_center_position().x-global_position.x) > 950: return
	clock += delta
	keeper.tick(delta)
	queue_redraw()

func _draw() -> void:
	var dark := Color("101b31")
	var frame := Color("426281")
	var trim := Color("96b4ca")
	var blue := Color("54d9eb")
	var warm := Color("ff9a52")
	for i in 4:                                                                # the suits in the windows: the one after the cadet's rank, still dark, and those around it
		var id: String = Suits.ids()[clampi(Quests.rank() - 2, 0, Suits.LIST.size() - 4) + i]
		SuitArt.paint(self, Vector2([-304, -196, 196, 304][i], -16), id, {}, 0.0, 1.5, i > 1, Color.WHITE if Suits.open(id) else Color(0.3, 0.36, 0.5))
	draw_rect(Rect2(-126,-176,252,176),dark)                                   # the back wall
	draw_rect(Rect2(-120,-170,240,162),Color("22394f"))
	for i in 9: draw_rect(Rect2(-116+i*27,-170,3,162),Color("2b465f"))
	draw_rect(Rect2(-44,-158,88,146),dark)                                     # the tube
	draw_rect(Rect2(-40,-154,80,138),Color("173a55"))
	for i in 6: draw_rect(Rect2(-36+i*3,-30-i*20,72-i*6,20),Color(0.4,0.9,1.0,0.05))
	keeper.paint(self, Vector2(0, -20))
	var sweep := -150.0 + 126.0 * (0.5 + 0.5 * sin(clock * 0.9))
	draw_rect(Rect2(-40,roundf(sweep/2.0)*2.0,80,2),Color(0.6,1.0,1.0,0.8))      # a light going over it
	draw_rect(Rect2(-40,roundf(sweep/2.0)*2.0+2,80,10),Color(0.4,0.9,1.0,0.12))
	draw_rect(Rect2(-34,-150,4,130),Color(1,1,1,0.16))
	draw_rect(Rect2(-50,-166,100,12),trim)
	draw_rect(Rect2(-50,-20,100,12),trim)
	draw_rect(Rect2(-46,-16,92,3),blue)
	for side: float in [-1.0,1.0]:                                              # the arms
		var y := roundf((-96.0 + 22.0 * sin(clock * 1.1 + side)) / 2.0) * 2.0
		draw_rect(Rect2(side*98-4,-150,8,132),frame)
		draw_rect(Rect2(minf(side*98,side*52),y,46,6),trim)
		draw_rect(Rect2(side*50-4,y-4,8,14),warm)
		if fposmod(clock*0.8+side*0.3,1.0) < 0.25: for k in 5: draw_rect(Rect2(side*44+sin(clock*40.0+k*2.0)*8.0,y+4+k*3,2,2),Color(1.0,0.9,0.6))
	var ids := ["suit_reserve","quick_recharge","power_cell","shield"]
	for i in 4:                                                                # what has been fitted
		var x := -116 if i < 2 else 78
		var y := -52 + (i % 2) * 22
		draw_rect(Rect2(x,y,38,16),dark)
		var n := Upgrades.get_max_level(ids[i])
		for j in n: draw_rect(Rect2(x+4+j*8,y+4,6,8),(blue if i < 2 else warm) if j < Upgrades.get_level(ids[i]) else frame)
	draw_rect(Rect2(-134,-188,268,20),dark)
	draw_rect(Rect2(-130,-184,260,8),trim)
	draw_rect(Rect2(-118,-174,236,3),warm)
	draw_rect(Rect2(-133,-10,266,10),dark)
	draw_rect(Rect2(-130,-9,260,4),trim)
