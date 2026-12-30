extends CanvasLayer
@warning_ignore_start("integer_division")
## The merchant's shop: four things on cards, one of them cheaper, and a drone skin on a fifth, tried on before they are bought. Opened by the TraderStop.
const PAGE := Vector2(1120, 580)
const HELLO := ["YOU HAVE THE LOOK OF SOMEONE WHO FINISHES THINGS.", "I NEVER ASK WHERE IT CAME FROM. NEITHER SHOULD YOU.", "NEXT WEEK, ANOTHER CITY. OR WAS IT ANOTHER WORLD?",
	"TOUCH EVERYTHING. BUY WHAT TOUCHES BACK.", "THAT ONE? SOMEBODY CRIED WHEN I LEFT WITH IT.", "OLD THINGS KNOW THEIR OWNER. I ONLY CARRY THEM."]
var screen := Control.new()
var page := Control.new()
var cards: Array[Button] = []
var buy_btn: Button
var at := 0
var owns_pause := false
var said := ""
var hello := ""
var clock := 0.0
var fresh := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	add_child(screen)
	screen.hide()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.07, 0.74)
	screen.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(page)
	page.size = PAGE
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page)
	for i in Trader.STOCK + 1:
		var b := button(Rect2(290 + i * 159 + (16 if i == Trader.STOCK else 0), 78, 153, 316), true)
		b.pressed.connect(choose.bind(i))
		cards.append(b)
	buy_btn = button(Rect2(290, 490, 280, 38))
	buy_btn.pressed.connect(buy)

func button(where: Rect2, bare := false) -> Button:
	var b := Button.new()
	b.position = where.position
	b.size = where.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", PixelUI.font())
	b.add_theme_font_size_override("font_size", 20)
	for look in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(look, StyleBoxEmpty.new() if bare else PixelUI.box(PixelUI.BG if look == "disabled" else PixelUI.BG_BTN, PixelUI.BORDER_DIM if look == "disabled" else PixelUI.GOLD, 2, 4))
	page.add_child(b)
	return b

func open() -> void:
	if owns_pause or get_tree().paused: return
	owns_pause = true
	Alive.pause(get_tree())
	at = clampi(Trader.deal, 0, maxi(Trader.stock.size() - 1, 0))
	said = ""
	hello = HELLO.pick_random()
	Sfx.play(self, ShipSfx.blip(), -18.0)
	screen.show()
	refresh()

func close() -> void:
	if not owns_pause: return
	owns_pause = false
	screen.hide()
	Alive.resume(get_tree())

func _exit_tree() -> void: close()

func _input(event: InputEvent) -> void:
	if not owns_pause or not (event is InputEventKey) or not event.pressed or event.echo or event.ctrl_pressed: return
	var n := Trader.stock.size()
	match event.physical_keycode:
		KEY_ESCAPE: close()
		KEY_LEFT, KEY_A: choose(posmod(at - 1, maxi(n, 1)))
		KEY_RIGHT, KEY_D: choose(posmod(at + 1, maxi(n, 1)))
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: choose(event.physical_keycode - KEY_1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: buy()
		_: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not owns_pause: return
	clock += delta
	fresh = maxf(fresh - delta, 0.0)
	page.queue_redraw()

func choose(i: int) -> void:
	if i >= Trader.stock.size(): return
	at = i
	said = ""
	Sfx.play(self, ShipSfx.blip(660.0), -20.0)
	refresh()

func kind(i: int) -> String: return Trader.stock[i].get_slice(":", 0)
func id(i: int) -> String: return Trader.stock[i].get_slice(":", 1)

func buy() -> void:
	if at >= Trader.stock.size() or Trader.sold(at): return
	var cost := Trader.price(at)
	if not Trader.buy(at):
		said = "%d MORE STYLE COINS NEEDED. PUZZLES AND QUESTS PAY THEM" % (cost - GameState.style_coins)
		Sfx.play(self, ShipSfx.deny(), -18.0)
		return
	fresh = 0.4
	said = "YOURS:  " + Goods.title(kind(at), id(at))
	if kind(at) == "skin": said += ".  IT GOES ON THE " + Suits.name_of(Goods.SETS[id(at)].suit)
	elif kind(at) == "drone": said += ".  %s" % ("IT IS ON" if Upgrades.get_level(Goods.whose(id(at))) > 0 else "IT WAITS FOR WHEN YOU HAVE ONE")
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -16.0)
	Sfx.play(self, ShipSfx.blip(988.0), -16.0)
	refresh()

func refresh() -> void:
	var some := at < Trader.stock.size()
	buy_btn.disabled = not some or Trader.sold(at)
	buy_btn.text = "SOLD" if buy_btn.disabled else "BUY  -  %d STYLE" % Trader.price(at)
	page.queue_redraw()

func wide(text: String, fs: int) -> float: return PixelUI.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func words(where: Vector2, text: String, fs := 20, tint := PixelUI.TEXT, centred := false) -> void:
	if centred: where.x -= roundf(wide(text, fs) / 2.0)
	page.draw_string(PixelUI.font(), where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tint)

func draw_page() -> void:
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), Color("150f22"))
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), PixelUI.GOLD, false, 2.0)
	page.draw_rect(Rect2(0, 0, 5, PAGE.y), PixelUI.GOLD)
	words(Vector2(24, 37), "MERCHANT", 30)
	words(Vector2(200, 35), "AT " + Trader.city_name(), 20, PixelUI.GOLD)
	words(Vector2(480, 35), "FLIES ON AFTER %d MORE PUZZLES OR QUESTS" % Trader.to_go() if Trader.to_go() > 1 else ("FLIES ON AFTER ONE MORE PUZZLE OR QUEST" if Trader.to_go() == 1 else "FLIES ON WHEN YOU LEAVE"), 10, PixelUI.TEXT_DIM)
	var coins := "%d STYLE" % GameState.style_coins
	words(Vector2(PAGE.x - 24 - wide(coins, 20), 35), coins, 20, PixelUI.TEAL)
	page.draw_rect(Rect2(24, 54, PAGE.x - 48.0, 2), Color("4a3a5e"))
	page.draw_rect(Rect2(24, 540, PAGE.x - 48.0, 2), Color("4a3a5e"))
	niche()
	for i in Trader.stock.size(): card(i, Rect2(cards[i].position, cards[i].size))
	if at < Trader.stock.size():
		words(Vector2(290, 430), Goods.title(kind(at), id(at)), 30)
		words(Vector2(290, 460), Goods.says(kind(at), id(at)).to_upper(), 20, PixelUI.TEXT_DIM)
		var short := Trader.price(at) - GameState.style_coins
		if Trader.sold(at): words(Vector2(590, 516), "YOURS. CHANGE IT AT A WARDROBE, UNDER %s" % ("SETS" if Goods.SETS.has(id(at)) else "TREASURES"), 20, PixelUI.GOOD)
		elif short > 0: words(Vector2(590, 516), "%d MORE STYLE COINS NEEDED" % short, 20, PixelUI.BAD)
		else: words(Vector2(590, 516), "YOU HAVE %d" % GameState.style_coins, 20, PixelUI.GOOD)
	else: words(Vector2(640, 240), "YOU HAVE BOUGHT ALL HE HAS", 20, PixelUI.TEXT_DIM, true)
	words(Vector2(24, 566), said if said != "" else "A / D  CHOOSE     ENTER  BUY     ESC  GOODBYE", 20, PixelUI.GOLD if said != "" else PixelUI.TEXT_DIM)

## The cadet, wearing what is picked, and the merchant's opinion.
func niche() -> void:
	var box := Rect2(24, 78, 248, 366)
	page.draw_rect(box, Color("221836"))
	for i in 5: page.draw_rect(Rect2(box.position + Vector2(48 - i * 10, 8 + i * 64), Vector2(152 + i * 20, 64)), Color(1.0, 0.78, 0.42, 0.04))
	page.draw_rect(Rect2(box.position.x + 30, box.end.y - 30, 188, 12), Color("8a5c40"))
	page.draw_rect(Rect2(box.position.x + 30, box.end.y - 30, 188, 3), Color("e0ac74"))
	page.draw_rect(box, Color("4a3a5e"), false, 2.0)
	var look: Dictionary = Suits.look.duplicate()
	var suit := Suits.shown(Suits.worn)
	if at < Trader.stock.size():
		if kind(at) == "skin": suit = id(at)
		elif kind(at) == "drone": pass
		else: look[kind(at)] = id(at)
	var hop := roundf(sin((0.4 - fresh) / 0.4 * PI) * 9.0) * 2.0 if fresh > 0.0 else 0.0
	SuitArt.paint(page, Vector2(box.get_center().x - 4, box.end.y - 30 - hop), suit, look, clock, 4.0, false, Color.WHITE, 0.5 - 0.5 * cos(clock * 1.3))
	var pet: String = Field.active if Field.active != "" else Field.DRONES[0]
	var coat := "*"
	if at < Trader.stock.size() and kind(at) == "drone":
		pet = Goods.whose(id(at))
		coat = Goods.coat(id(at))
	DroneArt.paint(page, box.position + Vector2(66, 66 + roundf(sin(clock * 2.0) * 3.0) * 2.0), pet, maxi(Upgrades.get_level(pet), 1), clock, 3.0, Color.WHITE, coat)
	page.draw_multiline_string(PixelUI.font(), Vector2(94, 464), hello, HORIZONTAL_ALIGNMENT_LEFT, 184, 10, 5, Color("d8c4f0"))
	TraderArt.merchant(page, Vector2(54, 526), clock, 2.0, false, false, fresh > 0.0, said.begins_with("YOURS"))

func card(i: int, box: Rect2) -> void:
	var tier := Goods.tier(kind(i), id(i))
	var tint: Color = Goods.shine(tier, clock)
	var on := i == at
	var gone := Trader.sold(i)
	page.draw_rect(box, Color("2c2044") if on else Color("1e1630"))
	for k in 6: page.draw_rect(Rect2(box.position + Vector2(4 + k * 6, 236 - k * 30), Vector2(box.size.x - 8 - k * 12, 30)), Color(tint, 0.1 - k * 0.013))
	if tier >= Goods.LEGENDARY and not gone:                               # sparks, going up
		for k in 9:
			var u := fposmod(clock * 0.35 + k * 0.37, 1.0)
			page.draw_rect(Rect2((box.position + Vector2(14 + (k * 53) % 126, 240 - u * 180)).snapped(Vector2(2, 2)), Vector2(3, 3)), Color(tint, 0.8 * (1.0 - u)))
	page.draw_rect(Rect2(box.position, Vector2(box.size.x, 28)), tint.darkened(0.55))
	words(box.position + Vector2(box.size.x / 2.0, 21), Goods.TIERS[tier], 20, tint, true)
	var mid := box.position + Vector2(box.size.x / 2.0, 142)
	if kind(i) == "skin": Goods.paint(page, "skin", id(i), mid + Vector2(-2, 8), 1.6, clock, Color.WHITE if not gone else Color(0.4, 0.36, 0.5))
	else: Goods.paint(page, kind(i), id(i), mid, 2.0 if kind(i) != "face" else 1.6, clock, Color.WHITE if not gone else Color(0.4, 0.36, 0.5))
	words(box.position + Vector2(box.size.x / 2.0, 252), Goods.KIND_NAMES[kind(i)], 20, PixelUI.TEXT_DIM, true)
	words(box.position + Vector2(box.size.x / 2.0, 270), "FOR " + Goods.fits(kind(i), id(i)), 10, PixelUI.TEXT_DIM, true)
	if gone: words(box.position + Vector2(box.size.x / 2.0, 302), "SOLD", 20, PixelUI.GOOD, true)
	elif i == Trader.deal:
		var old := str(Trader.full_price(i))
		var now := "%d STYLE" % Trader.price(i)
		var x := box.position.x + roundf((box.size.x - wide(old, 20) - 12 - wide(now, 20)) / 2.0)
		words(Vector2(x, box.position.y + 302), old, 20, PixelUI.TEXT_DIM)
		page.draw_rect(Rect2(x - 2, box.position.y + 294, wide(old, 20) + 4, 2), PixelUI.BAD)
		words(Vector2(x + wide(old, 20) + 12, box.position.y + 302), now, 20, PixelUI.GOLD)
		page.draw_rect(Rect2(box.position + Vector2(box.size.x - 62, 34), Vector2(58, 24)), Color("d8485a"))
		words(box.position + Vector2(box.size.x - 33, 52), "-%d%%" % int(Trader.DEAL * 100.0), 20, Color.WHITE, true)
	else: words(box.position + Vector2(box.size.x / 2.0, 302), "%d STYLE" % Trader.price(i), 20, PixelUI.TEAL, true)
	page.draw_rect(box, Color.WHITE if on else tint.darkened(0.3), false, 2.0)
