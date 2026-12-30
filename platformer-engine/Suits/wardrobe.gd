extends CanvasLayer
@warning_ignore_start("integer_division")
## The wardrobe, in four pages (TAB). SUITS: the path of ranks with the suit each one opens, what the picked suit can do,
## which to wear and which to pack. STYLE SHOP: hats, faces, visor trims, paint and eyes for style coins, tried on first. SETS: what the merchant has sold you, and what he still has somewhere. TREASURES: his drone skins and single things. Opened at a CrewStation with the role "wardrobe" (the ship, the Suit Works in Cape Meridian).
const PAGE := Vector2(1010, 580)
const STEP := 118.0                      # from one rank on the path to the next
const X0 := 92.0
## The shelves of the shop: where the first thing is, how far apart they are, and how big.
const ROWS := {"hat": Rect2(290, 82, 58, 54), "face": Rect2(290, 170, 58, 54), "trim": Rect2(290, 258, 58, 54), "paint": Rect2(290, 346, 52, 46), "eyes": Rect2(744, 346, 40, 36)}
const TITLES := {"hat": "HATS", "face": "FACES", "trim": "VISOR TRIMS", "paint": "PAINT", "eyes": "EYE LIGHT"}
const GEMS := {"drone": Vector2(290, 112), "hat": Vector2(290, 262), "trim": Vector2(524, 262), "face": Vector2(758, 262)}
const Y0 := 138.0                        # where the suits on the path stand
var screen := Control.new()
var page := Control.new()
var stops: Array[Button] = []
var tabs: Array[Button] = []
var goods := {}                          # the shop's buttons: kind -> id -> button
var buy_btn: Button
var at := ["hat", ""]                    # what is picked in the shop: kind, id
var view := 0                            # SUITS, STYLE SHOP, SETS or TREASURES
var shop: bool:                          # one of the pages where things are tried on
	get: return view > 0
var rare := {}                           # the buttons of the merchant's sets: kind -> set -> button
var gems := {}                           # the same for the treasures: kind -> id -> button
var pet := "ojos"                        # whose skins TREASURES shows
var pets: Array[Button] = []
var wear_btn: Button
var pack_btn: Button
var picked := "field"
var owns_pause := false
var said := ""
var clock := 0.0
var fresh := 0.0                         # just changed: a hop

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	add_child(screen)
	screen.hide()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	screen.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(page)
	page.size = PAGE
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page)
	for i in Suits.LIST.size():
		var b := button(Rect2(X0 + i * STEP - 54, 66, 108, 122), true)
		b.pressed.connect(pick.bind(Suits.ids()[i]))
		stops.append(b)
	wear_btn = button(Rect2(24, 496, 118, 34))
	wear_btn.pressed.connect(wear)
	pack_btn = button(Rect2(150, 496, 118, 34))
	pack_btn.pressed.connect(take)
	for i in 4:
		var b := button(Rect2([192, 268, 404, 480][i], 14, [70, 130, 70, 122][i], 32), true)
		b.pressed.connect(show_page.bind(i))
		tabs.append(b)
	buy_btn = button(Rect2(290, 496, 250, 34))
	buy_btn.pressed.connect(buy)
	for kind: String in Suits.STYLE:
		goods[kind] = {}
		var n := 0
		for id: String in Suits.STYLE[kind]:
			var row: Rect2 = ROWS[kind]
			var b := button(Rect2(row.position + Vector2(n * row.size.x, 0), Vector2(row.size.y, row.size.y)), true)
			b.pressed.connect(choose.bind(kind, id))
			goods[kind][id] = b
			n += 1
	for j in Goods.KINDS.size():
		var kind: String = Goods.KINDS[j]
		rare[kind] = {}
		for i in Goods.SETS.size():
			var id: String = Goods.SETS.keys()[i]
			rare[kind][id] = button(Rect2(290 + i * 78, 100 + j * 77, 72, 71), true)
			rare[kind][id].pressed.connect(choose.bind(kind, id))
	for kind: String in GEMS:
		gems[kind] = {}
		for id: String in Goods.keys([kind]).filter(func(k: String) -> bool: return not Goods.SETS.has(k.get_slice(":", 1))).map(func(k: String) -> String: return k.get_slice(":", 1)):
			gems[kind][id] = button(Rect2(GEMS[kind] + Vector2(gems[kind].size() % 9 * 78, 0), Vector2(72, 104)) if kind == "drone" else Rect2(GEMS[kind] + Vector2(gems[kind].size() % 3 * 78, gems[kind].size() / 3 * 74), Vector2(72, 68)), true)
			gems[kind][id].pressed.connect(choose.bind(kind, id))
	for i in Field.DRONES.size():
		var b := button(Rect2(440 + i * 78, 78, 74, 28), true)
		b.pressed.connect(show_pet.bind(i))
		pets.append(b)

func button(at: Rect2, bare := false) -> Button:
	var b := Button.new()
	b.position = at.position
	b.size = at.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", PixelUI.font())
	b.add_theme_font_size_override("font_size", 20)
	for look in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(look, StyleBoxEmpty.new() if bare else PixelUI.box(PixelUI.BG if look == "disabled" else PixelUI.BG_BTN, PixelUI.BORDER_DIM if look in ["normal", "disabled"] else PixelUI.BORDER, 2, 3))
	page.add_child(b)
	return b

# ---------------------------------------------------------------- opening and closing
func open() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if owns_pause or get_tree().paused or Letterbox.busy(self) or player == null or player.is_dead: return
	owns_pause = true
	Alive.pause(get_tree())
	picked = Suits.worn
	view = 0
	said = ""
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
	if not owns_pause or not (event is InputEventKey) or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_ESCAPE: close()
		KEY_TAB: show_page((view + 1) % 4)
		KEY_LEFT, KEY_A when shop: along(-1)
		KEY_RIGHT, KEY_D when shop: along(1)
		KEY_UP, KEY_W when shop: shelf(-1)
		KEY_DOWN, KEY_S when shop: shelf(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE when shop: buy()
		KEY_Z when shop: pass
		KEY_Q when view == 3: show_pet(Field.DRONES.find(pet) - 1)
		KEY_E when view == 3: show_pet(Field.DRONES.find(pet) + 1)
		KEY_LEFT, KEY_A: pick(Suits.ids()[posmod(Suits.rank_of(picked) - 1, Suits.LIST.size())])
		KEY_RIGHT, KEY_D: pick(Suits.ids()[posmod(Suits.rank_of(picked) + 1, Suits.LIST.size())])
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: wear()
		KEY_Z: take()
		_: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not owns_pause: return
	clock += delta
	fresh = maxf(fresh - delta, 0.0)
	page.queue_redraw()

func pick(id: String) -> void:
	if id != picked: Sfx.play(self, ShipSfx.blip(660.0), -20.0)
	picked = id
	said = ""
	refresh()

func wear() -> void:
	if not Suits.wear(picked): return
	fresh = 0.4
	said = "YOU ARE WEARING THE " + Suits.name_of(picked)
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -16.0)
	refresh()

func take() -> void:
	if not Suits.pack_suit(picked): return
	said = "%s PACKED. Z CHANGES INTO IT, ON THE GROUND OR IN WATER" % Suits.name_of(picked) if Suits.packed == picked else "LEFT HERE"
	Sfx.play(self, ShipSfx.blip(760.0), -18.0)
	refresh()

func show_shop(on: bool) -> void: show_page(int(on))

func show_page(i: int) -> void:
	if i == view: return
	view = i
	said = ""
	picked = Suits.worn
	if view == 1: at = ["hat", Suits.look.hat if Suits.STYLE.hat.has(Suits.look.hat) else ""]
	elif view == 2: at = ["skin", Suits.skins.get(Suits.worn, "spartan")]
	elif view == 3: 
		pet = Field.active if Field.active != "" else Field.DRONES[0]
		at = ["drone", Suits.coats.get(pet, "northwind") + "@" + pet]
	Sfx.play(self, ShipSfx.blip(700.0), -18.0)
	refresh()

## The skins of another drone.
func show_pet(i: int) -> void:
	pet = Field.DRONES[posmod(i, Field.DRONES.size())]
	choose("drone", Suits.coats.get(pet, "northwind") + "@" + pet)

## What there is of a kind on this page.
func all_of(kind: String) -> Array:
	if view == 2: return Goods.SETS.keys()
	if view == 3: return gems[kind].keys().filter(func(id: String) -> bool: return kind != "drone" or Goods.whose(id) == pet)
	return Suits.STYLE[kind].keys()

## Try something on.
func choose(kind: String, id: String) -> void:
	at = [kind, id]
	said = ""
	Sfx.play(self, ShipSfx.blip(660.0), -20.0)
	refresh()

func along(way: int) -> void:
	var all := all_of(at[0])
	choose(at[0], all[posmod(all.find(at[1]) + way, all.size())])

func shelf(way: int) -> void:
	var all: Array = Goods.KINDS if view == 2 else (gems.keys() if view == 3 else Suits.STYLE.keys())
	var kind: String = all[posmod(all.find(at[0]) + way, all.size())]
	choose(kind, at[1] if view == 2 else all_of(kind)[0] if view == 3 else (Suits.look[kind] if Suits.STYLE[kind].has(Suits.look[kind]) else ""))

func buy() -> void:
	var cost := Suits.price(at[0], at[1])
	var called: String = name_of(at)
	if Suits.wears(at[0], at[1]):
		if view == 1: return
		Suits.take_off(at[0], at[1])
		said = "OFF:  " + called
		Sfx.play(self, ShipSfx.blip(520.0), -18.0)
		refresh()
		return
	if not Suits.style(at[0], at[1]):
		said = Suits.missing(at[0], at[1])
		if said == "": said = "%s COSTS %d STYLE COINS. PUZZLES AND QUESTS PAY THEM" % [called, cost]
		Sfx.play(self, ShipSfx.deny(), -18.0)
		return
	fresh = 0.4
	said = ("BOUGHT:  " if cost > 0 else "ON:  ") + called
	Sfx.play(self, ShipSfx.blip(880.0), -18.0)
	refresh()

func refresh() -> void:
	for b: Button in stops + [wear_btn, pack_btn]: b.visible = not shop
	buy_btn.visible = shop
	for kind: String in goods: for id: String in goods[kind]: goods[kind][id].visible = view == 1
	for kind: String in rare: for id: String in rare[kind]: rare[kind][id].visible = view == 2
	for kind: String in gems: for id: String in gems[kind]: gems[kind][id].visible = view == 3 and (kind != "drone" or Goods.whose(id) == pet)
	for b in pets: b.visible = view == 3
	if shop:
		var cost := Suits.price(at[0], at[1])
		var on := Suits.wears(at[0], at[1])
		buy_btn.disabled = on and view == 1 or Suits.missing(at[0], at[1]) != "" and cost > 0
		buy_btn.text = ("ON" if view == 1 else "TAKE OFF") if on else ("PUT ON" if cost == 0 else ("LOCKED" if buy_btn.disabled else "BUY  -  %d STYLE" % cost))
	var can := Suits.open(picked)
	wear_btn.disabled = not can or Suits.worn == picked
	wear_btn.text = "LOCKED" if not can else ("WORN" if Suits.worn == picked else "WEAR")
	pack_btn.disabled = wear_btn.disabled
	pack_btn.text = "UNPACK" if Suits.packed == picked else "PACK"
	page.queue_redraw()

# ---------------------------------------------------------------- the page
func words(at: Vector2, text: String, fs := 20, tint := PixelUI.TEXT, centred := false) -> void:
	if centred: at.x -= roundf(PixelUI.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0)
	page.draw_string(PixelUI.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tint)

## As many lines as it takes; gives back how far down that went.
func block(at: Vector2, wide: float, text: String, tint := PixelUI.TEXT) -> float:
	page.draw_multiline_string(PixelUI.font(), at, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, wide, 20, -1, tint)
	return at.y + PixelUI.font().get_multiline_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, wide, 20).y

## The ranks in a row, a line of XP that fills up between them, and on each the suit it opens.
func draw_path(r: int) -> void:
	for i in Suits.LIST.size():
		var x := X0 + i * STEP
		if i + 1 < Suits.LIST.size():
			var low: int = Quests.RANKS[i][1]
			var share := clampf(float(Quests.xp - low) / (int(Quests.RANKS[i + 1][1]) - low), 0.0, 1.0)
			page.draw_rect(Rect2(x, 150, STEP, 4), PixelUI.BORDER_DIM)
			page.draw_rect(Rect2(x, 150, roundf(STEP * share), 4), PixelUI.GOOD)
	for i in Suits.LIST.size():
		var x := X0 + i * STEP
		var id: String = Suits.ids()[i]
		var can := Suits.open(id)
		if id == picked:
			page.draw_rect(Rect2(x - 54, 62, 108, 132), PixelUI.BG_ROW_HOVER)
			page.draw_rect(Rect2(x - 54, 62, 108, 132), PixelUI.BORDER, false, 2.0)
			page.draw_rect(Rect2(x - 52, 150, 104, 4), PixelUI.GOOD if can and i < r else PixelUI.BORDER_DIM)
		SuitArt.paint(page, Vector2(x, Y0), id, {}, clock if id == picked and can else 0.0, 1.5 if id != picked else 2.0, false, Color.WHITE if can else Color(0.2, 0.26, 0.36))
		page.draw_rect(Rect2(x - 6, 146, 12, 12), Color("0d1520"))
		page.draw_rect(Rect2(x - 6, 146, 12, 12), PixelUI.GOOD if can else PixelUI.BORDER_DIM, false, 2.0)
		if can: page.draw_rect(Rect2(x - 2, 150, 4, 4), PixelUI.GOOD)
		words(Vector2(x, 173), Quests.RANKS[i][0], 10, PixelUI.GOLD if i == r else (PixelUI.TEXT if can else PixelUI.TEXT_DIM), true)
		words(Vector2(x, 187), "WORN" if id == Suits.worn else ("PACKED" if id == Suits.packed else ("%d XP" % Quests.RANKS[i][1])), 10, PixelUI.TEAL if id in [Suits.worn, Suits.packed] else PixelUI.TEXT_DIM, true)

func draw_suit() -> void:
	var can := Suits.open(picked)
	var s: Dictionary = Suits.LIST[picked]
	niche(216.0, 268.0, Suits.look, can, Suits.shown(picked))
	words(Vector2(290, 240), s.name, 30, PixelUI.TEXT if can else PixelUI.TEXT_DIM)
	var y := block(Vector2(290, 268), (690.0), s.say, PixelUI.TEXT_DIM) + 10.0
	if s.power != "":
		page.draw_rect(Rect2(290, y - 17, 24, 24), PixelUI.BG_BTN)
		page.draw_rect(Rect2(290, y - 17, 24, 24), PixelUI.TEAL, false, 2.0)
		words(Vector2(302, y + 2), "C", 20, PixelUI.TEAL, true)
		words(Vector2(326, y + 2), Suits.POWER_NAMES[s.power] + (" + GLIDE" if picked == "pioneer" else ""), 20, PixelUI.GOLD)
		y = block(Vector2(290, y + 30), (690.0), s.does) + 10.0
	for good: String in s.good:
		words(Vector2(290, y), "+", 20, PixelUI.GOOD)
		y = block(Vector2(312, y), 670, good) + 2.0
	for bad: String in s.bad:
		words(Vector2(290, y), "-", 20, PixelUI.BAD)
		y = block(Vector2(312, y), 670, bad) + 2.0
	if not can: words(Vector2(290, 520), "%d MORE XP:   OPENS AT %s,  %d XP" % [int(Quests.RANKS[Suits.rank_of(picked)][1]) - Quests.xp, Quests.RANKS[Suits.rank_of(picked)][0], Quests.RANKS[Suits.rank_of(picked)][1]], 20, PixelUI.GOLD)
	elif Suits.packed != "": words(Vector2(290, 520), "PACKED:  " + Suits.name_of(Suits.packed), 20, PixelUI.TEAL)
	else: words(Vector2(290, 520), "NOTHING PACKED. TAKE A SECOND SUIT ALONG", 20, PixelUI.TEAL)

## The picked suit in a lit niche, in a look.
func niche(y: float, tall: float, look: Dictionary, can: bool, suit := picked) -> void:
	var box := Rect2(24, y, 244, tall)
	page.draw_rect(box, Color("141c2c"))
	for i in 4: page.draw_rect(Rect2(box.position.x + 40 - i * 8, box.position.y + 6 + i * (tall - 30) / 4.0, 164 + i * 16, (tall - 30) / 4.0), Color(0.4, 0.8, 1.0, 0.035))
	page.draw_rect(Rect2(box.position.x + 40, box.position.y + 4, 164, 4), PixelUI.TEAL if can else PixelUI.BORDER_DIM)
	page.draw_rect(Rect2(box.position.x + 26, box.end.y - 26, 192, 10), Color("2c3a52"))
	page.draw_rect(Rect2(box.position.x + 26, box.end.y - 26, 192, 3), PixelUI.TEXT_DIM)
	page.draw_rect(box, PixelUI.BORDER_DIM, false, 2.0)
	var hop := roundf(sin((0.4 - fresh) / 0.4 * PI) * 9.0) * 2.0 if fresh > 0.0 else 0.0
	SuitArt.paint(page, Vector2(box.get_center().x - 6, box.end.y - 26 - hop), suit, look, clock, 5.0 if not SkinArt.has(suit) else 4.0, false, Color.WHITE if can else Color(0.16, 0.21, 0.3), 0.5 - 0.5 * cos(clock * 1.3))

func draw_page() -> void:
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), Color("0d1520"))
	page.draw_rect(Rect2(Vector2.ZERO, PAGE), PixelUI.BORDER, false, 2.0)
	page.draw_rect(Rect2(0, 0, 5, PAGE.y), PixelUI.BORDER)
	words(Vector2(24, 37), "WARDROBE", 30)
	for i in 4:
		var tab := Rect2(tabs[i].position, tabs[i].size)
		var on := view == i
		page.draw_rect(tab, PixelUI.BG_BTN_HOVER if on else PixelUI.BG)
		page.draw_rect(tab, PixelUI.GOLD if on else PixelUI.BORDER_DIM, false, 2.0)
		words(tab.get_center() + Vector2(0, 6), ["SUITS", "STYLE SHOP", "SETS", "TREASURES"][i], 20, PixelUI.TEXT if on else PixelUI.TEXT_DIM, true)
	var r := Quests.rank()
	words(Vector2(622, 35), Quests.rank_name(), 20, PixelUI.GOLD)
	words(Vector2(768, 35), "%d XP" % Quests.xp, 20, PixelUI.TEXT_DIM)
	words(Vector2(870, 35), "%d STYLE" % GameState.style_coins, 20, PixelUI.TEAL)
	page.draw_rect(Rect2(24, 54, 962, 2), PixelUI.BORDER_DIM)
	page.draw_rect(Rect2(24, 540, 962, 2), PixelUI.BORDER_DIM)
	if view == 1: draw_shop()
	elif view == 2: draw_sets()
	elif view == 3: draw_gems()
	else:
		page.draw_rect(Rect2(24, 200, 962, 2), PixelUI.BORDER_DIM)
		draw_path(r)
		draw_suit()
	var help := "W A S D  CHOOSE     ENTER  BUY, PUT ON     TAB  %s     ESC  CLOSE" % ["", "SETS", "TREASURES", "SUITS"][view] if shop else "A / D  CHOOSE     ENTER  WEAR     Z  PACK     TAB  STYLE SHOP     ESC  CLOSE"
	if view == 3: help = "W A S D  CHOOSE     ENTER  PUT ON     Q / E  DRONE     TAB  SUITS     ESC  CLOSE"
	words(Vector2(24, 566), said if said != "" else help, 20, PixelUI.GOLD if said != "" else PixelUI.TEXT_DIM)

func draw_shop() -> void:
	var look: Dictionary = Suits.look.duplicate()
	look[at[0]] = at[1]
	niche(82.0, 448.0, look, true, Suits.shown(picked))
	for kind: String in goods:
		var row: Rect2 = ROWS[kind]
		words(row.position - Vector2(0, 9), TITLES[kind], 20, PixelUI.TEAL if kind == at[0] else PixelUI.TEXT_DIM)
		for id: String in goods[kind]: draw_good(kind, id, Rect2(goods[kind][id].position, goods[kind][id].size))
	page.draw_rect(Rect2(290, 412, 696, 2), PixelUI.BORDER_DIM)
	var cost := Suits.price(at[0], at[1])
	var why := Suits.missing(at[0], at[1]) if cost > 0 else ""
	words(Vector2(290, 446), name_of(at), 30)
	words(Vector2(290, 474), (StyleArt.SAYS[at[0]][at[1]] as String).to_upper() if at[0] in StyleArt.SAYS else "GOES ON EVERY SUIT.", 20, PixelUI.TEXT_DIM)
	if why != "": words(Vector2(556, 520), why, 20, PixelUI.GOLD)
	elif cost > GameState.style_coins: words(Vector2(556, 520), "%d MORE STYLE COINS NEEDED" % (cost - GameState.style_coins), 20, PixelUI.BAD)
	elif cost > 0: words(Vector2(556, 520), "YOU HAVE %d" % GameState.style_coins, 20, PixelUI.GOOD)
	else: words(Vector2(556, 520), "YOURS. GOES ON EVERY SUIT", 20, PixelUI.GOOD)

func draw_good(kind: String, id: String, box: Rect2) -> void:
	page.draw_rect(box, PixelUI.BG_BTN if at != [kind, id] else PixelUI.BG_BTN_HOVER)
	page.draw_rect(box, PixelUI.GOLD if Suits.wears(kind, id) else (PixelUI.BORDER if at == [kind, id] else PixelUI.BORDER_DIM), false, 2.0)
	var mid := box.get_center()
	var cost := Suits.price(kind, id)
	match kind:
		"hat":
			if id == "": cross(mid)
			else:
				var t := StyleArt.hat_picture(id)
				var k := 2.0 if t.get_width() <= 24 else 1.5
				page.draw_texture_rect(t, Rect2((mid - t.get_size() * k / 2.0 - Vector2(0, 3)).round(), t.get_size() * k), false, Color.WHITE if Suits.missing(kind, id) == "" or cost == 0 else Color(0.3, 0.36, 0.5))
		"face":
			page.draw_rect(Rect2(mid - Vector2(20, 18), Vector2(40, 32)), Color("0a0a10"))
			page.draw_set_transform(mid - Vector2(0, 2), 0.0, Vector2(3, 3))
			var col := Color(SuitArt.EYES[Suits.look.eyes])
			if id == "": for i in 2: page.draw_rect(Rect2(-2 + i * 4, -3, 1, 6), col)
			else: StyleArt.face(page, id, Vector2.ZERO, col, clock)
			page.draw_set_transform(Vector2.ZERO)
		"trim":
			for y in 13: for x in 13:
				var edge := x == 0 or y == 0 or x == 12 or y == 12
				if (x in [0, 12] and y in [0, 12]) or not (edge or x in [1, 11] or y in [1, 11]): continue
				var c: Color = SuitArt.palette(Suits.worn, Suits.look.paint)[2] if id == "" else StyleArt.rim_colour(id, Vector2(23 + x, 18 + y), clock)
				page.draw_rect(Rect2(mid + Vector2(x * 3 - 20, y * 3 - 21), Vector2(3, 3)), c if edge else c.darkened(0.45))
		"paint":
			var pal := SuitArt.palette(Suits.worn, id)
			page.draw_rect(Rect2(box.position + Vector2(6, 6), Vector2(34, 34)), pal[1])
			page.draw_rect(Rect2(box.position + Vector2(6, 6), Vector2(34, 22)), pal[0])
			page.draw_rect(Rect2(box.position + Vector2(6, 28), Vector2(34, 6)), pal[2])
			if id == "": words(box.position + Vector2(23, 23), "OWN", 10, pal[4], true)
		"eyes":
			page.draw_rect(Rect2(box.position + Vector2(6, 6), Vector2(24, 24)), Color("0a0a10"))
			for i in 2: page.draw_rect(Rect2(box.position + Vector2(11 + i * 10, 11), Vector2(4, 14)), Color(SuitArt.EYES[id]))
	if cost > 0:                                            # its price, in the corner
		var s := str(cost)
		var w := PixelUI.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		page.draw_rect(Rect2(box.end - Vector2(w + 7, 13), Vector2(w + 5, 11)), Color("0d1520"))
		words(box.end - Vector2(w + 4, 4), s, 10, PixelUI.GOLD if GameState.style_coins >= cost else PixelUI.TEXT_DIM)

func cross(mid: Vector2) -> void:
	for i in range(-5, 6): for s: float in [-1.0, 1.0]: page.draw_rect(Rect2(mid + Vector2(i * 2, i * 2 * s) - Vector2(1, 1), Vector2(2, 2)), PixelUI.TEXT_DIM)

func name_of(thing: Array) -> String:
	if Goods.has(thing[0], thing[1]): return Goods.title(thing[0], thing[1])
	match thing[0]:
		"paint": return SuitArt.PAINT_NAMES[thing[1]]
		"eyes": return SuitArt.EYE_NAMES[thing[1]]
	return StyleArt.NAMES[thing[0]][thing[1]]

## The merchant's sets, side by side: dark is what he still has.
func draw_sets() -> void:
	var kind: String = at[0]
	var id: String = at[1]
	var look: Dictionary = Suits.look.duplicate()
	if kind != "skin": look[kind] = id
	niche(82.0, 448.0, look, true, id if kind == "skin" else Suits.shown(picked))
	for i in Goods.SETS.size():
		var one: String = Goods.SETS.keys()[i]
		words(Vector2(326 + i * 78, 90), Goods.SETS[one].name, 10, Goods.shine(Goods.SETS[one].tier, clock), true)
		for k: String in Goods.KINDS:
			var box := Rect2(rare[k][one].position, rare[k][one].size)
			var got := Suits.has_got(k, one)
			var tint: Color = Goods.shine(Goods.tier(k, one), clock)
			page.draw_rect(box, PixelUI.BG_BTN_HOVER if at == [k, one] else PixelUI.BG_BTN)
			if got: page.draw_rect(box, Color(tint, 0.12))
			Goods.paint(page, k, one, box.get_center() + Vector2(0, 4 if k == "skin" else 0), 0.95, clock, Color.WHITE if got else Color(0.13, 0.17, 0.26))
			page.draw_rect(box, PixelUI.TEXT if at == [k, one] else (tint if got else PixelUI.BORDER_DIM), false, 2.0)
			if Suits.wears(k, one): page.draw_rect(Rect2(box.position + Vector2(6, 6), Vector2(8, 8)), PixelUI.GOOD)
	about(kind, id)

## What it is called, how rare it is, and whose.
func about(kind: String, id: String) -> void:
	page.draw_rect(Rect2(290, 412, 696, 2), PixelUI.BORDER_DIM)
	var rank := Goods.tier(kind, id)
	words(Vector2(290, 446), Goods.title(kind, id), 30)
	words(Vector2(984 - PixelUI.font().get_string_size(Goods.TIERS[rank] + " " + Goods.KIND_NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, 444), Goods.TIERS[rank] + " " + Goods.KIND_NAMES[kind], 20, Goods.COLORS[rank])
	words(Vector2(290, 474), Goods.says(kind, id).to_upper(), 20, PixelUI.TEXT_DIM)
	var fits := "GOES ON " + Goods.fits(kind, id)
	if Suits.has_got(kind, id): words(Vector2(556, 520), "YOURS. " + fits, 20, PixelUI.GOOD)
	else: words(Vector2(556, 520), "ONLY THE MERCHANT SELLS THIS", 20, PixelUI.GOLD)

## The drone skins, and the single treasures under them: dark is what he still has.
func draw_gems() -> void:
	var kind: String = at[0]
	var look: Dictionary = Suits.look.duplicate()
	if kind != "drone": look[kind] = at[1]
	niche(82.0, 448.0, look, true, Suits.shown(picked))
	DroneArt.paint(page, Vector2(98, 170 + roundf(sin(clock * 2.0) * 3.0) * 2.0), pet, maxi(Upgrades.get_level(pet), 1), clock, 4.0, Color.WHITE, Goods.coat(at[1]) if kind == "drone" else Suits.coats.get(pet, ""))
	for i in pets.size():
		var tab := Rect2(pets[i].position, pets[i].size)
		var on: bool = Field.DRONES[i] == pet
		page.draw_rect(tab, PixelUI.BG_BTN_HOVER if on else PixelUI.BG)
		page.draw_rect(tab, PixelUI.GOLD if on else PixelUI.BORDER_DIM, false, 2.0)
		words(tab.get_center() + Vector2(0, 5), Field.DRONES[i].to_upper(), 10, PixelUI.TEXT if Upgrades.get_level(Field.DRONES[i]) > 0 else PixelUI.TEXT_DIM, true)
		if Suits.coats.has(Field.DRONES[i]): page.draw_rect(Rect2(tab.position + Vector2(5, 5), Vector2(4, 4)), PixelUI.GOOD)
	for k: String in gems:
		words(GEMS[k] - Vector2(0, 10), {"drone": "DRONE SKINS", "hat": "HATS", "trim": "VISOR TRIMS", "face": "FACES"}[k], 20, PixelUI.TEAL if k == kind else PixelUI.TEXT_DIM)
		for one: String in all_of(k):
			var box := Rect2(gems[k][one].position, gems[k][one].size)
			var got := Suits.has_got(k, one)
			var tint: Color = Goods.shine(Goods.tier(k, one), clock)
			page.draw_rect(box, PixelUI.BG_BTN_HOVER if at == [k, one] else PixelUI.BG_BTN)
			if got: page.draw_rect(box, Color(tint, 0.12))
			page.draw_rect(Rect2(box.position, Vector2(box.size.x, 6)), tint.darkened(0.2 if got else 0.6))
			Goods.paint(page, k, one, box.get_center() + Vector2(0, 4), 0.95 if k != "face" else 1.1, clock, Color.WHITE if got else Color(0.13, 0.17, 0.26))
			page.draw_rect(box, PixelUI.TEXT if at == [k, one] else (tint if got else PixelUI.BORDER_DIM), false, 2.0)
			if Suits.wears(k, one): page.draw_rect(Rect2(box.position + Vector2(6, 12), Vector2(8, 8)), PixelUI.GOOD)
	about(kind, at[1])
