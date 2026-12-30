class_name ShopScreen extends Control
@warning_ignore_start("integer_division")
## What a shop looks like when it is open: whoever runs it on the left, what they sell on cards beside them. In a shop
## (buying) things can be bought and one can talk to them; away from TERRA (Tab) it is a catalogue of all eight shops.
## upgrade_shop.gd opens it and closes it. What the shopkeepers say is in Keepers, the pictures in ShopIcons.

const PAGE := Vector2(1120, 580)
const STAGE := Rect2(24, 70, 300, 262)
const CARDS := Rect2(344, 70, 752, 352)
const GAP := 12.0
## Each shop's colour.
const TINTS := {"Drones": Color("a88af0"), "Utility": Color("f0a050"), "Suit": Color("5a9cf0"), "Jump": Color("f06a98"), "Wall": Color("e8b04c"), "Tools": Color("e0605c"), "Movement": Color("86d46c"), "Dash": Color("3cc8c8")}

signal leave

var category := "Drones"
var buying := false
var ids: Array = []
var at := 0
var clock := 0.0
var page := Control.new()
var stage := Control.new()
var cards: Array[Button] = []
var buy_btn: Button
var talk_btn: Button
var before_btn: Button
var after_btn: Button
var talk: TalkBox
var said := ""                 # what they are saying, and how much of it is out
var shown := 0.0
var mood := ""
var joy := 0.0                 # something was bought: a hop, and coins
var no := 0.0                  # they had to shake their head
var fresh := 0.0               # the page has just been turned
var coins := 0.0               # the number at the top, counting down
var last := {}                 # the line each thing got last time

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	page.size = PAGE
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page)
	stage.position = STAGE.position
	stage.size = STAGE.size
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(draw_stage)
	page.add_child(stage)
	for i in 8:
		var b := button(Rect2(), true)
		b.pressed.connect(tapped.bind(i))
		b.mouse_entered.connect(choose.bind(i))
		cards.append(b)
	buy_btn = button(Rect2(896, 486, 200, 42))
	buy_btn.pressed.connect(buy)
	talk_btn = button(Rect2(24, 490, 300, 38))
	talk_btn.text = "T  -  TALK"
	talk_btn.pressed.connect(chat)
	before_btn = button(Rect2(700, 12, 34, 32))
	before_btn.text = "Q"
	before_btn.pressed.connect(turn.bind(-1))
	after_btn = button(Rect2(890, 12, 34, 32))
	after_btn.text = "E"
	after_btn.pressed.connect(turn.bind(1))

func button(where: Rect2, bare := false) -> Button:
	var b := Button.new()
	b.position = where.position
	b.size = where.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", PixelUI.font())
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_disabled_color", PixelUI.TEXT_DIM)
	for look in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(look, StyleBoxEmpty.new() if bare else PixelUI.box(PixelUI.BG if look == "disabled" else (PixelUI.BG_BTN_HOVER if look == "hover" else PixelUI.BG_BTN), PixelUI.BORDER_DIM if look == "disabled" else (PixelUI.GOLD if look == "hover" else PixelUI.BORDER), 2, 4))
	page.add_child(b)
	return b

# ---------------------------------------------------------------- opening, turning the page
func open(what: String, can_buy: bool) -> void:
	buying = can_buy
	coins = GameState.coins
	show_shop(what if what != "" else category)
	page.show()
	if not buying: return
	if Crew.meet("shop_" + keeper().who): meet()
	else: say((keeper().hello as Array).pick_random())

func keeper() -> Dictionary: return Keepers.SHOPS[category]
func tint() -> Color: return TINTS[category]

func show_shop(what: String) -> void:
	category = what
	ids = Upgrades.get_ids().filter(func(id: String) -> bool: return Upgrades.get_def(id).category == what)
	at = 0
	for i in ids.size():                                         # the first one there is money for
		if Upgrades.can_buy(ids[i]):
			at = i
			break
	fresh = 0.25
	mood = ""
	var n := ids.size()
	var across := n if n <= 5 else 4
	var down := ceili(float(n) / across)
	var one := Vector2(floorf((CARDS.size.x - GAP * (across - 1)) / across), floorf((CARDS.size.y - GAP * (down - 1)) / down))
	for i in cards.size():
		cards[i].visible = i < n
		cards[i].size = one
		cards[i].position = CARDS.position + Vector2((i % across) * (one.x + GAP), (i / across) * (one.y + GAP))
	talk_btn.visible = buying
	before_btn.visible = not buying
	after_btn.visible = not buying
	if not buying: say("Come and see me! %s, in %s. You can't miss it." % [keeper().shop, keeper().home])
	elif ids.all(Upgrades.is_maxed): say(keeper().full)
	refresh()

func turn(by: int) -> void:
	if buying: return
	var all := Keepers.SHOPS.keys()
	Sfx.play(self, ShipSfx.blip(520.0), -20.0)
	show_shop(all[posmod(all.find(category) + by, all.size())])

func refresh() -> void:
	var some := at < ids.size()
	var cost := Upgrades.get_cost(ids[at]) if some else -1
	buy_btn.visible = buying
	buy_btn.disabled = cost < 0
	buy_btn.text = "ALL YOURS" if cost < 0 else "BUY  -  %d" % cost
	page.queue_redraw()

func choose(i: int) -> void:
	if i >= ids.size() or i == at or talk != null: return
	at = i
	Sfx.play(self, ShipSfx.blip(660.0), -22.0)
	if buying: say(keeper().items.get(ids[at], ""))
	refresh()

func tapped(i: int) -> void:
	if i == at and buying: say(keeper().items.get(ids[at], ""))
	choose(i)

func buy() -> void:
	if not buying or at >= ids.size() or talk != null: return
	var id: String = ids[at]
	if Upgrades.is_maxed(id): return
	if not Upgrades.buy(id):
		no = 0.5
		say((keeper().poor as Array).pick_random(), "wide")
		Sfx.play(self, ShipSfx.deny(), -18.0)
		return
	joy = 0.9
	say(keeper().full if ids.all(Upgrades.is_maxed) else (keeper().sold as Array).pick_random(), "happy")
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -16.0)
	Sfx.play(self, ShipSfx.blip(988.0), -16.0)
	if id in Field.DRONES:
		Field.notice.emit("%s MK %d   /   %s" % [id.to_upper(), Upgrades.get_level(id), "MAIN DRONE, X USES ITS POWER" if Field.active == id else ("SUPPORT DRONE, V SWAPS" if Field.support == id else "J TO EQUIP IT")])
	refresh()

# ---------------------------------------------------------------- talking
func say(text: String, how := "") -> void:
	said = TalkBox.plain(text).to_upper()
	shown = 0.0
	mood = how

func speak(text: String, how := "") -> void:
	if talk != null:
		remove_child(talk)
		talk.queue_free()
	talk = TalkBox.new()
	talk.who = keeper().who
	talk.mood = how
	talk.say(text)
	page.hide()
	add_child(talk)

func meet() -> void:
	speak(keeper().first, "happy")
	talk.add_choice("SHOW ME WHAT YOU HAVE", back_to_counter)
	talk.add_choice("LET'S TALK", chat)
	talk.add_choice("ANOTHER TIME", func() -> void: leave.emit())

func chat() -> void:
	if not buying: return
	speak(["Ask away.", "For you? Always.", "What's on your mind?"].pick_random(), "happy")
	for topic: Array in keeper().ask: talk.add_choice(topic[0], answer.bind(topic[1]))
	talk.add_choice("BACK TO THE SHOP", back_to_counter)

func answer(text: String) -> void:
	speak(text)
	talk.add_choice("ASK SOMETHING ELSE", chat)
	talk.add_choice("BACK TO THE SHOP", back_to_counter)

func back_to_counter() -> void:
	hush()
	say((keeper().hello as Array).pick_random())
	refresh()

func hush() -> void:
	if talk != null:
		remove_child(talk)
		talk.queue_free()
		talk = null
	page.show()

## A key while it is open; true if it was for the shop.
func key(event: InputEventKey) -> bool:
	if talk != null:
		if event.physical_keycode != KEY_ESCAPE: return false
		back_to_counter()
		return true
	var n := maxi(ids.size(), 1)
	var across := n if n <= 5 else 4
	match event.physical_keycode:
		KEY_LEFT, KEY_A: choose(posmod(at - 1, n))
		KEY_RIGHT, KEY_D: choose(posmod(at + 1, n))
		KEY_UP, KEY_W: if at >= across: choose(at - across)
		KEY_DOWN, KEY_S: if n > across: choose(mini(at + across, n - 1))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: buy()
		KEY_T: if buying: chat()
		KEY_Q: turn(-1)
		KEY_E: turn(1)
		KEY_ESCAPE: leave.emit()
		_:
			var i := event.physical_keycode - KEY_1
			if i < 0 or i >= ids.size(): return false
			choose(i)
	return true

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	clock += delta
	joy = maxf(joy - delta, 0.0)
	no = maxf(no - delta, 0.0)
	fresh = maxf(fresh - delta, 0.0)
	coins = move_toward(coins, GameState.coins, maxf(absf(coins - GameState.coins) * 8.0, 12.0) * delta)
	if talk != null: return
	var was := int(shown)
	shown = minf(shown + 52.0 * delta, said.length())
	if int(shown) / 4 != was / 4 and buying: Sfx.play(self, ShipSfx.blip(float(TalkBox.VOICE[keeper().who][1]) * [1.0, 1.06, 0.94, 1.12, 0.98][int(shown) / 4 % 5]), -32.0)
	page.queue_redraw()
	stage.queue_redraw()

# ---------------------------------------------------------------- drawing
static func wide(text: String, fs: int) -> float: return PixelUI.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func words(where: Vector2, text: String, fs := 20, col := PixelUI.TEXT, centred := false) -> void:
	if centred: where.x -= wide(text, fs) / 2.0
	page.draw_string(PixelUI.font(), where.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

static func broken(text: String, room: float, fs := 20) -> PackedStringArray:
	var out := PackedStringArray()
	var now := ""
	for w in text.split(" ", false):
		if now != "" and wide(now + " " + w, fs) > room:
			out.append(now)
			now = w
		else: now = w if now == "" else now + " " + w
	if now != "": out.append(now)
	return out

func draw_page() -> void:
	var c := tint()
	page.draw_rect(Rect2(Vector2(6, 6), PAGE), Color(0, 0, 0, 0.4))
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), Color("0c121e"))
	page.draw_rect(Rect2(0, 0, PAGE.x, 54), c.darkened(0.72))
	for i in 40: page.draw_rect(Rect2(i * 28 + 4, 50, 14, 4), Color(c, 0.35))
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), c.darkened(0.25), false, 2.0)
	page.draw_rect(Rect2(0, 0, 5, PAGE.y), c)
	words(Vector2(24, 37), keeper().shop, 30)
	words(Vector2(24 + wide(keeper().shop, 30) + 18, 35), keeper().home, 20, c.lightened(0.3))
	if not buying:
		var now := "SHOP %d OF %d" % [Keepers.SHOPS.keys().find(category) + 1, Keepers.SHOPS.size()]
		words(Vector2(812, 35), now, 20, PixelUI.TEXT_DIM, true)
	var purse := str(roundi(coins))
	words(Vector2(PAGE.x - 24 - wide(purse, 30), 38), purse, 30, PixelUI.GOLD)
	page.draw_texture_rect(preload("res://Assets/ui/coin.png"), Rect2(PAGE.x - 62 - wide(purse, 30), 13, 28, 28), false)
	speech()
	for i in ids.size(): card(i, Rect2(cards[i].position, cards[i].size))
	if category == "Drones":                                       # the free place beside the last one
		var r := Rect2(cards[3].position.x, cards[4].position.y, cards[3].size.x, cards[3].size.y)
		page.draw_rect(r, tint().darkened(0.7), false, 2.0)
		for q: Array in [["TWO FLY", 44], ["WITH YOU", 66], ["J  EQUIP", 108], ["V  SWAP", 130]]: words(Vector2(r.get_center().x, r.position.y + q[1]), q[0], 20, PixelUI.TEXT_DIM if q[1] > 100 else tint().lightened(0.2), true)
	if at < ids.size(): detail(ids[at])
	page.draw_rect(Rect2(24, 540, PAGE.x - 48.0, 2), c.darkened(0.6))
	words(Vector2(24, 566), "A / D  CHOOSE     ENTER  BUY     T  TALK     ESC  GOODBYE" if buying else "Q / E  NEXT SHOP     A / D  LOOK     TAB  CLOSE     BUY THEM ON TERRA", 20, PixelUI.TEXT_DIM)

## Who runs the place, and what they have to say.
func speech() -> void:
	var c := tint()
	var r := Rect2(24, 340, 300, 142 if buying else 188)
	page.draw_rect(r, c.darkened(0.78))
	page.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), c)
	page.draw_rect(Rect2(74, 332, 16, 8), c)                     # its tail, up to them
	page.draw_rect(Rect2(78, 326, 8, 6), c)
	words(r.position + Vector2(12, 25), keeper().name, 20, c.lightened(0.4))
	words(r.position + Vector2(20 + wide(keeper().name, 20), 24), keeper().job, 10, PixelUI.TEXT_DIM)
	var y := 50.0
	var left := int(shown)
	for line in broken(said, 278.0):
		words(r.position + Vector2(12, y), line.left(left), 20, PixelUI.TEXT)
		left -= line.length() + 1
		if left <= 0: break
		y += 22.0

func card(i: int, box: Rect2) -> void:
	var id: String = ids[i]
	var c := tint()
	var on := i == at
	var lv := Upgrades.get_level(id)
	var top := Upgrades.get_max_level(id)
	var cost := Upgrades.get_cost(id)
	var late := clampf(fresh * 8.0 - (ids.size() - i) * 0.12, 0.0, 1.0)       # they come up one after another
	box.position.y += roundf(late * 12.0) * 2.0
	var tall := box.size.y > 200.0
	page.draw_rect(box, Color("1c2840") if on else Color("131c2e"))
	var sill := box.position.y + (212.0 if tall else 92.0)
	var mid := Vector2(box.get_center().x, box.position.y + (118.0 if tall else 50.0)).round()
	for k in 5:                                                    # a lamp over it
		var w := (box.size.x - 16.0) * (0.36 + k * 0.16)
		page.draw_rect(Rect2(roundf(mid.x - w / 2.0), box.position.y + 6 + k * (sill - box.position.y - 6.0) / 5.0, w, (sill - box.position.y - 6.0) / 5.0), Color(c, 0.09 if on else 0.045))
	page.draw_rect(Rect2(box.position.x + 8, sill, box.size.x - 16, 6), c.darkened(0.35))
	page.draw_rect(Rect2(box.position.x + 8, sill, box.size.x - 16, 2), c.lightened(0.2) if on else c)
	var lift := roundf(sin(clock * 2.6) * 1.6) * 2.0 if on else 0.0
	if id in Field.DRONES: DroneArt.paint(page, mid + Vector2(0, lift), id, maxi(lv, 1), clock, 2.0)
	else:
		page.draw_rect(Rect2(mid.x - 30, sill - 4, 60, 4), Color(0, 0, 0, 0.3))
		ShopIcons.paint(page, id, mid + Vector2(0, lift), 9.0 if box.size.x > 170.0 else 8.0, c)
	if joy > 0.0 and on: for k in 14:                               # it is theirs
		var a := TAU * k / 14.0
		var far := 30.0 + (0.9 - joy) * 120.0
		page.draw_rect(Rect2((mid + Vector2.from_angle(a) * far).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(PixelUI.GOLD if k % 2 else Color.WHITE, minf(joy * 2.0, 1.0)))
	var y := sill + (32.0 if tall else 27.0)
	var title := String(Upgrades.get_def(id).name).get_slice("   /   ", 0).to_upper()
	for line in broken(title, box.size.x - 12.0): 
		words(Vector2(box.get_center().x, y), line, 20, Color.WHITE if on else PixelUI.TEXT, true)
		y += 21.0
	if id in Field.DRONES: words(Vector2(box.get_center().x, y - 7.0), String(Field.CARD[id].role), 10, PixelUI.TEXT_DIM, true)
	var foot := box.end.y - (44.0 if tall else 30.0)
	var x := box.get_center().x - (top * 14.0 - 4.0) / 2.0 if tall else box.position.x + 10.0
	for j in top: page.draw_rect(Rect2(roundf(x + j * 14.0), foot - (14.0 if tall else -10.0), 10, 8), c.lightened(0.25) if j < lv else Color("2c3a54"))
	if cost < 0: words(Vector2(box.get_center().x if tall else box.end.x - 10.0 - wide("ALL YOURS", 10), box.end.y - (14.0 if tall else 12.0)), "ALL YOURS", 20 if tall else 10, PixelUI.GOOD, tall)
	else:
		var price := str(cost)
		var w := wide(price, 20) + 24.0
		var px := roundf(box.get_center().x - w / 2.0) if tall else box.end.x - 10.0 - w
		page.draw_texture_rect(preload("res://Assets/ui/coin.png"), Rect2(px, box.end.y - (30.0 if tall else 27.0), 20, 20), false)
		words(Vector2(px + 24, box.end.y - (13.0 if tall else 10.0)), price, 20, PixelUI.GOLD if GameState.coins >= cost else PixelUI.BAD)
	page.draw_rect(box, (PixelUI.GOLD if on else c.darkened(0.55)), false, 2.0)
	if buying and on and cost >= 0 and GameState.coins >= cost and fmod(clock, 1.0) < 0.5: for s: float in [0.0, 1.0]: page.draw_rect(Rect2(box.position.x + s * (box.size.x - 10), box.position.y, 10, 10), PixelUI.GOLD)

## The one that is picked: what it does, now and one step on.
func detail(id: String) -> void:
	var lines := broken(String(Upgrades.get_def(id).description).to_upper(), 540.0)
	for i in lines.size(): words(Vector2(344, 456 + i * 23), lines[i], 20, PixelUI.TEXT)
	var y := 526.0
	var lv := Upgrades.get_level(id)
	var now := effect(id, lv)
	words(Vector2(344, y + 1), "NOW", 20, PixelUI.TEXT_DIM)
	words(Vector2(396, y + 1), now, 20, PixelUI.TEXT if lv > 0 else PixelUI.TEXT_DIM)
	if Upgrades.is_maxed(id): return
	var x := 396.0 + wide(now, 20) + 18.0
	for k in 5: page.draw_rect(Rect2(x + 14 + k * 2, y - 11 + k, 2, 10 - k * 2), PixelUI.GOLD)
	page.draw_rect(Rect2(x, y - 7, 14, 2), PixelUI.GOLD)
	words(Vector2(x + 40, y + 1), effect(id, lv + 1), 20, PixelUI.GOLD)
	var short := Upgrades.get_cost(id) - GameState.coins
	if buying and short > 0: words(Vector2(996, 472), "%d MORE NEEDED" % short, 20, PixelUI.BAD, true)
	elif not buying: words(Vector2(1096 - wide("SOLD IN " + keeper().home, 20), 490), "SOLD IN " + keeper().home, 20, tint().lightened(0.3))

## What an upgrade does at that level, in a word or two.
static func effect(id: String, lv: int) -> String:
	if id in Field.DRONES: return "MARK %d" % lv if lv > 0 else "NOT YET YOURS"
	if lv == 0: return "NOTHING YET"
	var def := Upgrades.get_def(id)
	var by := float(def.per_level) * lv
	match id:
		"power_cell": return "+%d POWER" % roundi(by)
		"shield": return "BACK IN %d S" % int(Field.SHIELD_WAIT[lv - 1])
		"air_jumps": return "+%d JUMP%s" % [lv, "" if lv == 1 else "S"]
		"wall_master": return "+%d WALL JUMPS" % roundi(by)
		"salvager": return "+%d AND +%d COINS" % [lv, lv * 2]
	match String(def.unit):
		"percent": return "%s%d%%" % ["+" if by > 0.0 else "", roundi(by * 100.0)]
		"seconds": return "+%.2f S" % by
		"px": return "+%d PX" % roundi(by)
	return "YOURS" if int(def.max_level) == 1 else "LEVEL %d" % lv

# ---------------------------------------------------------------- the shopkeeper in their shop
func block(x: float, y: float, w: float, h: float, c: Color) -> void: stage.draw_rect(Rect2(roundf(x / 2.0) * 2.0, roundf(y / 2.0) * 2.0, w, h), c)

func draw_stage() -> void:
	var c := tint()
	var w := STAGE.size.x
	match keeper().home:
		"RETRANIA": retrania(c)
		"CAPE MERIDIAN": cape(c)
		"ALTO CUSCO": cusco(c)
		"NORDHAVN": nordhavn(c)
		_: solhara(c)
	var who: String = keeper().who
	var hop := absf(sin(joy * 10.0)) * 16.0 if joy > 0.2 else 0.0
	var sway := roundf(sin(no * 26.0) * 3.0) * 2.0 if no > 0.0 else 0.0
	var foot := Vector2((84 if who == "utility" else 104) + sway, 224 - roundf(hop / 2.0) * 2.0)
	for k in 3: block(foot.x - 60 - k * 14, foot.y - 160 - k * 10, 120 + k * 28, 170 + k * 20, Color(1.0, 0.85, 0.6, 0.035))
	Explorer.paint(stage, foot, who, "idle", clock, 5.0)
	var look := 1 if buying and fmod(clock, 5.0) < 3.6 else 0
	Explorer.eyes(stage, foot, who, "idle", clock, 5.0, false, look, mood if mood != "" else ("happy" if clock < 1.0 else ""), clock)
	if who == "suit":                                              # Dex, in the tube
		for k in 3: block(48 + k * 10, 18, 4, 200, Color(1, 1, 1, 0.12 - k * 0.03))
		block(30, 10, 6, 210, Color("96b4ca"))
		block(172, 10, 6, 210, Color("96b4ca"))
		block(24, 4, 160, 14, Color("96b4ca"))
		var y := 24.0 + 180.0 * (0.5 + 0.5 * sin(clock * 0.9))
		block(36, y, 136, 2, Color(0.6, 1.0, 1.0, 0.8))
		block(36, y + 2, 136, 12, Color(0.4, 0.9, 1.0, 0.1))
	block(0, 204, w, 58, c.darkened(0.62))                        # the counter
	for i in 8: block(8 + i * 38, 216, 28, 40, c.darkened(0.72))
	block(0, 196, w, 10, c.darkened(0.3))
	block(0, 196, w, 2, c.lightened(0.25))
	if who == "utility":                                          # Interest, waving
		var paw := -8.0 * absf(sin(clock * 2.6))
		for q: Array in [[158, 164, 30, 32, "fff6d6"], [154, 140, 38, 28, "fff6d6"], [154, 132, 10, 10, "fff6d6"], [182, 132, 10, 10, "fff6d6"], [162, 150, 6, 4, "120e26"], [178, 150, 6, 4, "120e26"], [170, 156, 6, 4, "ec4a3e"], [156, 166, 34, 4, "ec4a3e"], [168, 168, 10, 10, "ffd46c"]]:
			block(q[0], q[1], q[2], q[3], Color(q[4]))
		block(188, 150 + paw, 10, 26, Color("fff6d6"))
	if at < ids.size():                                          # with what is picked on it
		var id: String = ids[at]
		var up := roundf(sin(clock * 2.0) * 1.5) * 2.0
		block(206, 188, 72, 8, c.darkened(0.45))
		block(206, 188, 72, 2, c)
		for k in 3: block(212 - k * 6, 116 - k * 8, 60 + k * 12, 72 + k * 8, Color(c, 0.07))
		if id in Field.DRONES: DroneArt.paint(stage, Vector2(242, 146 + up), id, maxi(Upgrades.get_level(id), 1), clock, 2.0)
		else: ShopIcons.paint(stage, id, Vector2(242, 150 + up), 6.0, c)
	if joy > 0.0: for k in 10:                                      # coins, into the till
		var t := clampf((0.9 - joy) * 1.8 - k * 0.06, 0.0, 1.0)
		if t > 0.0 and t < 1.0: block(290 - 130 * t, 150 - 90 * sin(PI * t) + 46 * t, 8, 8, PixelUI.GOLD)
	stage.draw_rect(Rect2(Vector2.ZERO, STAGE.size), c.darkened(0.3), false, 2.0)

func wall(from: Color, to: Color) -> void: for i in 10: block(0, i * 26, 300, 26, from.lerp(to, i / 9.0))
func shelf(x: float, y: float, w: float, wood: Color, things: Array) -> void:
	for i in things.size():
		var h := 10.0 + (i * 7 + int(y)) % 3 * 6.0
		block(x + 4 + i * 16, y - h, 12, h, things[i])
		block(x + 4 + i * 16, y - h, 12, 2, (things[i] as Color).lightened(0.4))
	block(x, y, w, 6, wood)
	block(x, y, w, 2, wood.lightened(0.3))

func retrania(c: Color) -> void:
	wall(Color("22285a") if category == "Drones" else Color("5a2a3a"), Color("140f2c"))
	for i in 13: for j in 5:                                       # the city, through the back
		if (i * 7 + j * 5) % 3: block(174 + i * 10, 20 + j * 14, 6, 8, Color([Color("ffd890"), Color("6ae0ff"), Color("ff80c0")][(i + j) % 3], 0.35 if (int(clock * 1.4) + i * 3 + j) % 11 else 0.1))
	block(168, 10, 132, 4, c)
	block(168, 92, 132, 4, c.darkened(0.3))
	for i in 3: 
		var x := 20.0 + i * 128.0 + roundf(sin(clock * 1.2 + i)) * 2.0
		block(x + 8, 0, 2, 10, Color("e87060"))
		block(x, 10, 18, 20, Color("ec4a3e"))
		block(x + 4, 14, 10, 12, Color("ffbe6e"))
		for k in 2: block(x - 6 - k * 6, 4 - k * 6, 30 + k * 12, 32 + k * 12, Color(1.0, 0.45, 0.3, 0.07))
	if category == "Drones": for i in 3: DroneArt.paint(stage, Vector2(fposmod(clock * (18.0 + i * 7.0) + i * 120.0, 380.0) - 40.0, 46 + i * 12 + roundf(sin(clock * 2.0 + i) * 2.0) * 2.0), Field.DRONES[(i * 2 + 1) % 7], 1, clock, 1.0, Color(0.7, 0.7, 0.9, 0.7))
	else:
		for j in 2: shelf(180, 128 + j * 34, 112, Color("8a4636"), [Color("ffd46c"), Color("d68c30"), Color("ffd46c"), Color("ffd46c"), Color("d68c30"), Color("ffd46c")])

func cape(c: Color) -> void:
	wall(Color("2a2a58"), Color("8a4a6c"))
	for i in 6: block(190 + i * 4, 120 + i * 6, 110, 8, Color(1.0, 0.6, 0.4, 0.12))
	block(236, 40, 18, 110, Color("e8e8f4"))                       # the rocket on its pad
	block(248, 40, 6, 110, Color("b0b4cc"))
	for i in 5: block(238 + i, 40 - i * 4, 14 - i * 2, 4, Color("f08040"))
	block(228, 130, 8, 24, Color("f08040"))
	block(254, 130, 8, 24, Color("c85e2c"))
	block(268, 50, 6, 110, Color("4a4a70"))
	for i in 7: block(262, 56 + i * 14, 8, 2, Color("6a6a90"))
	block(270, 44, 4, 4, Color("ff5a5a") if fmod(clock, 1.4) < 0.7 else Color("5a2030"))
	block(180, 154, 120, 44, Color("2a2448"))
	for i in 5: block(i * 74, 0, 4, 200, Color("5a78b0", 0.4))     # the dome
	for i in 3: block(0, 40 + i * 60, 300, 2, Color("5a78b0", 0.4))
	block(182, 172, 112, 6, c.darkened(0.2))

func cusco(c: Color) -> void:
	wall(Color("8a5a6c"), Color("33244a"))
	block(178, 26, 108, 84, Color("120e26"))                       # a window, and the mountains
	block(182, 30, 100, 76, Color("4a78b8"))
	for i in 6: block(182, 30 + i * 8, 100, 8, Color("f0c890", 0.06 * i))
	for q: Array in [[206, 46, 30], [250, 58, 24], [186, 66, 20]]: for k in int(q[2] / 2.0): 
		var y := float(q[1]) + k * 4.0
		if y < 104.0: 
			var x0 := maxf(q[0] - k * 3.0, 182.0)
			block(x0, y, minf(q[0] + k * 3.0 + 4.0, 282.0) - x0, 4, Color("f0f0fa") if k < 4 else Color("5a5088"))
	block(228, 30, 4, 76, Color("120e26"))
	var cloth := [Color("d63c60"), Color("fab840"), Color("30a0a4"), Color("ec7038"), Color("7650a8")]
	for i in 19: block(i * 16, 0, 16, 16 + roundf(sin(i * 0.9 + clock * 1.6)) * 2.0, cloth[(i / 2) % 5])
	shelf(182, 144, 104, Color("96684a"), [cloth[0], cloth[2], cloth[1], cloth[4], cloth[3], cloth[2]])
	shelf(182, 178, 104, Color("96684a"), [cloth[1], cloth[3], cloth[0], cloth[2], cloth[4], cloth[1]])
	if category == "Wall": for i in 14: block(14 + (i * 37) % 130, 26 + (i * 53) % 150, 14, 10, cloth[i % 5].darkened(0.1))      # holds, to climb by
	else: for i in 3: for k in 7: block(10 + i * 12 + (k % 2) * 6, 180 - k * 6 - i * 10, 14, 4, c.darkened(0.15 * i))              # springs in a corner

func nordhavn(c: Color) -> void:
	for i in 25: block(i * 12, 0, 12, 200, Color("5e2a34") if i % 2 else Color("4c2030"))      # inside a container
	block(176, 24, 112, 80, Color("120e26"))
	block(180, 28, 104, 72, Color("14284c"))
	for i in 4: block(180 + i * 26, 60 - (i * 13) % 20, 20, 40 + (i * 13) % 20, Color("0c1830"))
	for i in 9: if (int(clock * 0.7) + i) % 7: block(184 + (i * 23) % 92, 60 + (i * 17) % 34, 4, 4, Color("ffd890"))
	for i in 5: block(180, 30 + i * 4, 104, 4, Color(0.3, 0.95, 0.7, 0.16 * absf(sin(clock * 0.5 + i))))
	for i in 16: block(180 + fposmod(i * 41.0 + clock * 9.0, 100.0), 28 + fposmod(i * 29.0 + clock * (14.0 + i % 4 * 4.0), 70.0), 2, 2, Color(1, 1, 1, 0.8))
	block(230, 28, 4, 72, Color("120e26"))
	shelf(180, 140, 108, Color("7c8498"), [Color("ffcc48"), Color("70828e"), Color("c4d0e2"), Color("cc4a48"), Color("70828e"), Color("ffcc48")])
	for i in 4:                                                    # hung on the wall
		block(14 + i * 40, 28, 4, 34 + i % 2 * 10, Color("b07448"))
		block(4 + i * 40, 24, 24, 8, Color("c4d0e2"))
		block(4 + i * 40, 24, 24, 2, Color("f0f4fa"))
	block(272, 180, 16, 16, Color("e8ece8"))                     # coffee
	for i in 3: block(276 + roundf(sin(clock * 2.0 + i)) * 2.0, 172 - i * 8 - fmod(clock * 6.0, 8.0), 4, 6, Color(1, 1, 1, 0.24 - i * 0.07))
	block(0, 0, 300, 6, c.darkened(0.2))

func solhara(c: Color) -> void:
	wall(Color("2a4a72") if category == "Movement" else Color("6a3474"), Color("2a1838"))
	for i in 7: block(178, 30 + i * 12, 112, 12, Color("532469").lerp(Color("f98e57"), i / 6.0))
	Pix.disc(stage, Vector2(236, 92), 20.0, Color("ffe6a0"), 2.0)
	for i in 28: block(178 + i * 4, 100 - roundf(6.0 * sin(i * 0.34) + 4.0), 4, 30, Color("a85a44"))
	block(178, 114, 112, 82, Color("2a1838"))
	for s: float in [0.0, 1.0]: for j in 14:                         # the arch over it
		var w := roundf(56.0 * pow(1.0 - j / 14.0, 2.2) / 2.0) * 2.0
		block(178 if s == 0.0 else 290 - w, 28 + j * 3, w, 3, Color("3a2450"))
	for q: Array in [[172, 24, 6, 92], [290, 24, 6, 92], [172, 112, 124, 6]]: block(q[0], q[1], q[2], q[3], Color("d69878"))
	for i in 12: block(4 + i * 25, 6, 14, 8, Color("54f0e2") if (i + int(clock * 3.0)) % 7 else Color.WHITE)
	for i in 4: for j in 2:
		block(20 + i * 36, 40 + j * 40, 8, 12, Color(1.0, 0.8, 0.5, 0.18))
		block(18 + i * 36, 42 + j * 40, 12, 8, Color(1.0, 0.8, 0.5, 0.18))
	if category == "Movement": for i in 26: block(186 + i * 4, 186 - absf(sin(clock * 3.0 + i * 0.6)) * 44.0, 2, absf(sin(clock * 3.0 + i * 0.6)) * 44.0, c)
	else: for y in range(-30, 32, 4): for s: float in [-1.0, 1.0]: block(238 + s * roundf(sqrt(1.0 - pow(y / 34.0, 2.0)) * 9.0) * 2.0, 156 + y, 6, 4, PixelUI.GOLD if fmod(clock, 2.0) > 0.2 else Color.WHITE)
