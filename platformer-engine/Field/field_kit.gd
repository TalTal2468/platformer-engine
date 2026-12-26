extends CanvasLayer
@onready var trail = get_node_or_null("../Expedition")
@onready var player: Player = $"../Player"
var context := ""
var screen := Control.new()
var strip := Control.new()
var message := PixelUI.label("", 20, PixelUI.GOLD)
var tip := PixelUI.label("", 20, PixelUI.TEXT)
var queue: Array[String] = []
var left := 0.0
var result := ""
var buttons: Array[Button] = []
var owns_pause := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 39
	add_child(strip)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect(draw_strip)
	Field.notice.connect(enqueue)
	for label in [message,tip]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		var bar := PixelUI.box(PixelUI.BG, PixelUI.GOLD if label == message else PixelUI.TEAL, 0, 6)
		bar.border_width_left = 3
		bar.content_margin_left = 12
		bar.content_margin_right = 12
		label.add_theme_stylebox_override("normal", bar)
	add_child(screen)
	screen.hide()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02,0.03,0.06,0.7)
	screen.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := Control.new()
	screen.add_child(page)
	page.size = Vector2(768,288)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	page.draw.connect(draw_page.bind(page))
	for i in 4:
		var btn := Button.new()
		btn.size = Vector2(148,30)
		btn.position = Vector2(594,78+36*i)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font",PixelUI.font())
		btn.add_theme_font_size_override("font_size",20)
		for state in ["normal","hover","pressed"]:
			btn.add_theme_stylebox_override(state,PixelUI.box(PixelUI.BG_BTN,PixelUI.BORDER_DIM if state == "normal" else PixelUI.BORDER,2,3))
		btn.pressed.connect(act.bind(i))
		buttons.append(btn)
		page.add_child(btn)

func enqueue(text: String) -> void:
	if text not in queue: queue.append(text)

func draw_strip() -> void:
	strip.draw_rect(Rect2(0,0,134,32),PixelUI.BG)
	strip.draw_rect(Rect2(0,0,3,32),PixelUI.BORDER)
	strip.draw_string(PixelUI.font(),Vector2(14,22),"J  DRONES",HORIZONTAL_ALIGNMENT_LEFT,-1,20,PixelUI.TEAL)

func line(page: Control, x: int, y: int, text: String, tint := PixelUI.TEXT) -> void:
	page.draw_string(PixelUI.font(),Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,20,tint)

func draw_page(page: Control) -> void:
	var bounds := Rect2(Vector2.ZERO,page.size)
	page.draw_rect(bounds, Color("0d1520"))
	page.draw_rect(bounds,PixelUI.BORDER,false,2)
	page.draw_rect(Rect2(0,0,5,page.size.y),PixelUI.BORDER)
	for y in [54,220]:
		page.draw_rect(Rect2(24,y,718,2),PixelUI.BORDER_DIM)
	page.draw_string(PixelUI.font(),Vector2(24,37),"COMPANIONS",HORIZONTAL_ALIGNMENT_LEFT,-1,30,PixelUI.TEXT)
	line(page,513,35,"TERRA  /  DRONE BAY",PixelUI.TEXT_DIM)
	for i in 4:
		var y := 99 + i*36
		var id: String = Field.DRONES[i] if i < 3 else ""
		var rank := Upgrades.get_level(id)
		if i < 3:
			DroneArt.paint(page,Vector2(49,y-7),id,rank,0)
		else:
			page.draw_texture(preload("res://Assets/ui/drone.png"),Vector2(39,y-14))
		line(page,83,y,id if id else "Scout",PixelUI.GOLD if Field.active == id else PixelUI.TEXT)
		var stats := Field.drone_stat(id,rank)
		var role: String = ["Coins  %d px","Ore  %d px","Reel speed  +%d%%"][i] % stats if i < 3 else "Original companion"
		line(page,183,y,role,PixelUI.TEXT_DIM)
		if rank: line(page,510,y,"MK %d" % rank,PixelUI.TEAL)
	line(page,24,247,result if result else "Buy and upgrade drones past Terra's Utility Kiosk.",PixelUI.GOLD)
	line(page,24,272,"J / ESC  CLOSE",PixelUI.TEAL)
	line(page,286,272,"TAB  CATALOG    BUY AT TERRA STATIONS",PixelUI.TEXT_DIM)

func refresh() -> void:
	for i in 4:
		var id: String = Field.DRONES[i] if i < 3 else ""
		var locked := id != "" and Upgrades.get_level(id) == 0
		var action := "LOCKED" if locked else ("ACTIVE" if Field.active == id else "DEPLOY")
		buttons[i].text = "%d  %s" % [i+1,action]
		buttons[i].disabled = locked or Field.active == id
	buttons[0].get_parent().queue_redraw()

func act(i: int) -> void:
	if not owns_pause: return
	var id: String = Field.DRONES[i] if i < 3 else ""
	if Field.deploy(id):
		result = (id if id else "Scout") + " deployed"
	else:
		result = "Visit the Drone Bay on Terra."
	refresh()

func open() -> void:
	if get_tree().paused or Letterbox.busy(self) or player.is_dead or player.has_flashed_red: return
	owns_pause = true
	get_tree().paused = true
	result = ""
	screen.show()
	refresh()

func close() -> void:
	if not owns_pause: return
	screen.hide()
	owns_pause = false
	get_tree().paused = false

func _exit_tree() -> void:
	close()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("field_kit"):
		if owns_pause: close()
		else: open()
	elif owns_pause and event.is_action_pressed("ui_cancel"):
		close()
	elif owns_pause and event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		act(event.keycode - KEY_1)
	else: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var active := not get_tree().paused and not Letterbox.busy(self) and not player.is_dead
	strip.visible = active
	tip.visible = active
	message.visible = active
	if not active: return
	strip.position = Vector2(view.x - 150,82 if trail else 16)
	left -= delta
	if left <= 0:
		message.text = "" if queue.is_empty() else queue.pop_front()
		if message.text: left = 3.0
	tip.text = context
	for label in [message,tip]:
		label.visible = not label.text.is_empty()
		label.reset_size()
		label.position = Vector2(roundf((view.x-label.size.x)*0.5),20 if label == message else 64)
