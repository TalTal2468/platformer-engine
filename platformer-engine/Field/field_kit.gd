extends CanvasLayer
@warning_ignore_start("integer_division", "shadowed_variable_base_class")
## J: which drones to take along. Two slots: the MAIN drone is the one X is for, the SUPPORT one helps by itself. Also the
## drones' strip on the HUD, and the one line of news under the top of the screen.
@onready var hud = $"../RpgHud"
@onready var player: Player = $"../Player"
var screen := Control.new()
var strip := Control.new()
var message := PixelUI.label("", 20, PixelUI.GOLD)
var queue: Array[String] = []
var left := 0.0
var result := ""
var buttons: Array[Button] = []
var owns_pause := false
var off: Array[Button] = []  # the two slots' own buttons
var pointed := -1            # the row under the mouse: it says what X does
var clock := 0.0

func _ready() -> void:
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	message.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 39
	add_child(strip)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect(draw_strip)
	Field.notice.connect(enqueue)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(message)
	var bar := PixelUI.box(PixelUI.BG, PixelUI.GOLD, 0, 6)
	bar.border_width_left = 3
	bar.content_margin_left = 12
	bar.content_margin_right = 12
	message.add_theme_stylebox_override("normal", bar)
	add_child(screen)
	screen.hide()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02,0.03,0.06,0.7)
	screen.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := Control.new()
	screen.add_child(page)
	page.size = Vector2(1010,556)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page.bind(page))
	for i in Field.DRONES.size() * 2:                                             # a row of two for each drone
		var btn := make_button(page, Vector2(772 + (i % 2) * 112, 74 + 56 * (i / 2)), Vector2(106, 32))
		btn.pressed.connect(act.bind(i / 2, i % 2))
		btn.mouse_entered.connect(func() -> void: pointed = i / 2; page.queue_redraw())
		buttons.append(btn)
	for i in 2:
		var btn := make_button(page, Vector2(44, 192 + 186 * i), Vector2(200, 28))
		btn.text = "TAKE OFF"
		btn.pressed.connect(take_off.bind(i))
		off.append(btn)

func make_button(page: Control, at: Vector2, big: Vector2) -> Button:
	var btn := Button.new()
	btn.size = big
	btn.position = at
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font",PixelUI.font())
	btn.add_theme_font_size_override("font_size",20)
	for state in ["normal","hover","pressed"]:
		btn.add_theme_stylebox_override(state,PixelUI.box(PixelUI.BG_BTN,PixelUI.BORDER_DIM if state == "normal" else PixelUI.BORDER,2,3))
	btn.add_theme_stylebox_override("disabled",PixelUI.box(PixelUI.BG,PixelUI.BG_BTN,2,3))
	page.add_child(btn)
	return btn

func enqueue(text: String) -> void:
	if text not in queue: queue.append(text)

## The drone that is out: its name, how much power it has, and whether the shield is ready.
func draw_strip() -> void:
	var id := Field.active
	if id == "":
		strip.draw_rect(Rect2(56,0,134,32),PixelUI.BG)
		strip.draw_rect(Rect2(56,0,3,32),PixelUI.BORDER)
		strip.draw_string(PixelUI.font(),Vector2(70,22),"J  DRONES",HORIZONTAL_ALIGNMENT_LEFT,-1,20,PixelUI.TEAL)
	else:
		var card: Dictionary = Field.CARD[id]
		var ready: bool = Field.power >= Field.cost(id)
		strip.draw_rect(Rect2(0,0,190,66),PixelUI.BG)
		strip.draw_rect(Rect2(0,0,3,66),card.color)
		DroneArt.paint(strip,Vector2(38,26),id,Upgrades.get_level(id),0.0,2.0)
		strip.draw_string(PixelUI.font(),Vector2(80,22),card.title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,PixelUI.TEXT)
		strip.draw_string(PixelUI.font(),Vector2(80,42),"X " + card.power,HORIZONTAL_ALIGNMENT_LEFT,-1,20,PixelUI.TEAL if ready else PixelUI.TEXT_DIM)
		var full := Field.max_power()
		var n := int(full / 12.5)
		var w := 170.0 / n
		for i in n: strip.draw_rect(Rect2(12+roundf(i*w),52,roundf(w)-2,6),(card.color if ready else PixelUI.TEXT_DIM) if Field.power / full * n > i else PixelUI.BORDER_DIM)
	if Field.support != "":                                    # and the one that helps
		var other: Dictionary = Field.CARD[Field.support]
		strip.draw_rect(Rect2(0,70,190,30),PixelUI.BG)
		strip.draw_rect(Rect2(0,70,3,30),other.color)
		DroneArt.paint(strip,Vector2(38,84),Field.support,Upgrades.get_level(Field.support),0.0,1.0)
		strip.draw_string(PixelUI.font(),Vector2(80,92),other.title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,PixelUI.TEXT_DIM)
		strip.draw_string(PixelUI.font(),Vector2(168,92),"V",HORIZONTAL_ALIGNMENT_LEFT,-1,20,PixelUI.TEAL)
	var suit := player.get_node_or_null("SuitPower")
	if suit: suit.draw_strip(strip, 36.0 if id == "" and Field.support == "" else (70.0 if Field.support == "" else 104.0))
	if Field.has_shield():
		var at := Vector2(-34 if id != "" else 22,4)
		var up := Field.shield_left <= 0.0
		for q: Array in [[0,0,24,12],[2,12,20,6],[6,18,12,4],[10,22,4,2]]: strip.draw_rect(Rect2(at+Vector2(q[0],q[1]),Vector2(q[2],q[3])),PixelUI.TEAL if up else PixelUI.BORDER_DIM)
		strip.draw_rect(Rect2(at+Vector2(4,3),Vector2(4,10)),Color(1,1,1,0.7 if up else 0.15))

func line(page: Control, x: int, y: int, text: String, tint := PixelUI.TEXT) -> void:
	page.draw_string(PixelUI.font(),Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,20,tint)

func draw_page(page: Control) -> void:
	var bounds := Rect2(Vector2.ZERO,page.size)
	page.draw_rect(bounds, Color("0d1520"))
	page.draw_rect(bounds,PixelUI.BORDER,false,2)
	page.draw_rect(Rect2(0,0,5,page.size.y),PixelUI.BORDER)
	for y in [54,480]:
		page.draw_rect(Rect2(24,y,962,2),PixelUI.BORDER_DIM)
	page.draw_string(PixelUI.font(),Vector2(24,37),"EQUIP DRONES",HORIZONTAL_ALIGNMENT_LEFT,-1,30,PixelUI.TEXT)
	line(page,700,35,"BUY THEM IN RETRANIA, TERRA",PixelUI.TEXT_DIM)
	for i in 2: draw_slot(page, Rect2(24, 66 + 178 * i + 8 * i, 240, 172), i)
	for i in Field.DRONES.size():
		var y := 90 + i*56
		var id: String = Field.DRONES[i]
		var rank := Upgrades.get_level(id)
		var card: Dictionary = Field.CARD[id]
		page.draw_rect(Rect2(280,y-20,706,50),PixelUI.BG_ROW if not Field.equipped(id) else PixelUI.BG_ROW_HOVER)
		if Field.equipped(id): page.draw_rect(Rect2(280,y-20,3,50),card.color)
		DroneArt.paint(page,Vector2(322,y+4),id,rank,0,2.0,Color.WHITE if rank else Color(0.35,0.42,0.55))
		line(page,366,y,card.title,PixelUI.GOLD if Field.equipped(id) else (PixelUI.TEXT if rank else PixelUI.TEXT_DIM))
		line(page,466,y,card.role,card.color)
		if rank: line(page,602,y,"MK %d" % rank,PixelUI.TEAL)
		elif Upgrades.get_def(id).has("badge"): line(page,602,y,"BUY HIM FIRST",PixelUI.GOLD)
		line(page,366,y+22,card.job,PixelUI.TEXT_DIM)
	if pointed>=0 and pointed<Field.DRONES.size():
		var id=Field.DRONES[pointed]
		line(page,24,500,"FLIGHT  /  "+Field.FLIGHT_EFFECTS[id]+"     X  /  "+Field.CARD[id].power+"     COST  "+str(ceili(Field.cost(id))),PixelUI.GOLD)
		page.draw_string(PixelUI.font(),Vector2(24,519),Field.CARD[id].act,0,-1,10,PixelUI.TEXT)
	else:line(page,24,506,result if result else "MAIN uses X. SUPPORT assists. Both improve manual flight. V swaps them.",PixelUI.GOLD)
	line(page,24,536,"J / ESC  CLOSE",PixelUI.TEAL)
	line(page,280,536,"1-7  MAIN     SHIFT + 1-7  SUPPORT     TAB  CATALOG",PixelUI.TEXT_DIM)

func draw_slot(page: Control, box: Rect2, slot: int) -> void:
	var id := Field.active if slot == 0 else Field.support
	page.draw_rect(box,PixelUI.BG_ROW)
	page.draw_rect(box,Field.CARD[id].color if id else PixelUI.BORDER_DIM,false,2)
	line(page,int(box.position.x)+14,int(box.position.y)+24,"MAIN" if slot == 0 else "SUPPORT",PixelUI.TEXT)
	line(page,int(box.end.x)-34,int(box.position.y)+24,"X" if slot == 0 else "V",PixelUI.TEAL)
	var mid := Vector2(box.get_center().x, box.position.y + 58)
	for k in 3: page.draw_rect(Rect2(mid.x-44+k*8,mid.y+34-k*2,88-k*16,2),PixelUI.BORDER_DIM)
	if id == "":
		if slot == 0: page.draw_texture(preload("res://Assets/ui/drone.png"),mid - Vector2(10,8))
		line(page,int(box.position.x)+14,int(box.position.y)+116,"SCOUT ONLY" if slot == 0 else "EMPTY",PixelUI.TEXT_DIM)
		return
	var card: Dictionary = Field.CARD[id]
	DroneArt.paint(page,mid + Vector2(0,2.0*roundf(sin(clock*2.4+slot))),id,Upgrades.get_level(id),clock,3.0)
	line(page,int(box.position.x)+14,int(box.position.y)+116,"%s  /  %s" % [card.title, card.power if slot == 0 else card.role],card.color)

	var points=Field.bond(id)
	page.draw_string(PixelUI.font(),box.position+Vector2(14,133),"BOND %d/12   COST -%d%%"%[points,8*floori(points/4.0)],0,-1,10,PixelUI.TEAL)

func refresh() -> void:
	for i in buttons.size():
		var id: String = Field.DRONES[i / 2]
		var here := Field.active == id if i % 2 == 0 else Field.support == id
		buttons[i].text = "LOCKED" if not Field.owned(id) else ("ON" if here else ("MAIN" if i % 2 == 0 else "SUPPORT"))
		buttons[i].disabled = here or not Field.owned(id)
		buttons[i].visible = Field.owned(id) or i % 2 == 0
	for i in 2: off[i].visible = (Field.active if i == 0 else Field.support) != ""
	off[0].get_parent().queue_redraw()

func act(i: int, slot := 0) -> void:
	if not owns_pause: return
	var id: String = Field.DRONES[i]
	if Field.equip(id, slot): result = "%s IS YOUR %s DRONE" % [Field.CARD[id].title, "MAIN" if Field.active == id else "SUPPORT"]
	else: result = "BUY %s AT THE DRONE HANGAR IN RETRANIA FIRST." % Field.CARD[id].title
	refresh()

func take_off(slot: int) -> void:
	if not owns_pause: return
	Field.equip("", slot)
	result = ""
	refresh()

func open() -> void:
	if get_tree().paused or Letterbox.busy(self) or player.is_dead or player.has_flashed_red: return
	owns_pause = true
	Alive.pause(get_tree())
	result = ""
	pointed = -1
	screen.show()
	refresh()

func close() -> void:
	if not owns_pause: return
	screen.hide()
	owns_pause = false
	Alive.resume(get_tree())

func _exit_tree() -> void:
	close()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("field_kit"):
		if owns_pause: close()
		else: open()
	elif owns_pause and event.is_action_pressed("ui_cancel"):
		close()
	elif owns_pause and event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_7:
		act(event.keycode - KEY_1, 1 if event.shift_pressed else 0)
	else: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	clock += delta
	if owns_pause: off[0].get_parent().queue_redraw()
	var view := get_viewport().get_visible_rect().size
	var active := not get_tree().paused and not Letterbox.busy(self) and not player.is_dead
	strip.visible = active
	message.visible = active
	if active: strip.queue_redraw()
	if not active: return
	strip.position = Vector2(view.x - 206,82 if hud.align_right else 16)
	left -= delta
	if left <= 0:
		message.text = "" if queue.is_empty() else queue.pop_front()
		if message.text: left = 3.0
	message.visible = not message.text.is_empty()
	message.reset_size()
	message.position = Vector2(roundf((view.x-message.size.x)*0.5),20)
