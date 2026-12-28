extends CanvasLayer
## A shared, optional dialogue / journal / interior fitting UI.
var mode := ""
var owns_pause := false
var page: Control
var box: VBoxContainer

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS

func open(id: String) -> void:
	if get_tree().paused or Letterbox.busy(self): return
	mode = id
	owns_pause = true
	get_tree().paused = true
	rebuild()

func _exit_tree() -> void:
	if owns_pause: get_tree().paused = false

func close() -> void:
	if not owns_pause: return
	owns_pause = false
	if is_instance_valid(page): page.queue_free()
	page = null
	get_tree().paused = false

func _input(event: InputEvent) -> void:
	if owns_pause and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func line(content: String, tint: Color = PixelUI.TEXT, font_size: int = 20) -> void:
	var label := PixelUI.label(content, font_size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)

func action(content: String, callback: Callable, disabled := false) -> void:
	var btn := Button.new()
	btn.text = content
	btn.disabled = disabled
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font",PixelUI.font())
	btn.add_theme_font_size_override("font_size",20)
	for style in ["normal","hover","pressed","disabled"]:
		btn.add_theme_stylebox_override(style,PixelUI.box(PixelUI.BG_ROW if style == "normal" else PixelUI.BG_BTN,PixelUI.BORDER_DIM,2,6))
	btn.pressed.connect(callback)
	box.add_child(btn)

func rebuild() -> void:
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02,0.03,0.06,0.76)
	page.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	page.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(740,get_viewport().get_visible_rect().size.x-32),0)
	panel.add_theme_stylebox_override("panel",PixelUI.box(Color("111b27"),PixelUI.BORDER,2,22))
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",12)
	panel.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(380,get_viewport().get_visible_rect().size.y-140)
	outer.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",12)
	scroll.add_child(box)
	match mode:
		"archive":
			line("EXPEDITION ARCHIVE   %d / %d" % [Crew.archive.size(),Crew.EVIDENCE.size()],PixelUI.TEAL,30)
			line(Crew.theory(),PixelUI.GOLD)
			for row in Crew.EVIDENCE:
				if Crew.archive.has(row[0]):
					action(row[1] + "   /   READ",read_entry.bind(row[0]))
				else: line("UNRECORDED  /  "+row[2],PixelUI.TEXT_DIM)
		"outfit":
			line("SHIP FITTINGS",PixelUI.TEAL,30)
			line("Personalize your quarters. Fittings are decorative and never affect movement.",PixelUI.TEXT_DIM)
			line("COINS: %d" % GameState.coins,PixelUI.GOLD)
			action("HULL TRIM   /   "+["AMBER","TEAL","SILVER"][Crew.trim],func(): Crew.cycle_trim(); rebuild())
			for id in Crew.FITTINGS:
				var cost: int = Crew.FITTINGS[id]
				var title := "BOTANY RACK" if id == "garden" else "READING NOOK"
				var label := "STOW" if Crew.installed.get(id,false) else "INSTALL"
				if not Crew.owned.has(id): label = "%d COINS" % cost
				action(title+"   /   "+label,fit.bind(id),not Crew.owned.has(id) and GameState.coins < cost)
		"mira", "ivo":
			var first := Crew.meet(mode)
			line("MIRA  /  FLIGHT ENGINEER" if mode == "mira" else "IVO  /  FIELD ANALYST",PixelUI.TEAL,30)
			var aboard := get_tree().current_scene.scene_file_path.ends_with("crew_deck.tscn")
			if mode == "mira":
				if Crew.archive.has("v_six"): line("Senn still flies the relief run. I sent her the drone footage. She asked if the little one still rides on your sleeve.")
				elif first: line("Cadet! I'm Mira. I maintain ARRO's expedition ships. Drop by the crew deck whenever you're between worlds.")
				elif GameState.planets_done.has("arcadia"): line("You made it off Arcadia. I'll keep the ship ready while you find out what's next. The drone dock is yours to use.")
				elif aboard: line("The outfitting terminal controls the crew deck trim and furnishings. No need to spend your upgrade money if you'd rather leave it as it is.")
				else: line("The drone bay is just down the walkway. Take a scout if you're exploring unfamiliar ground.")
			else:
				if Crew.archive.has("v_six"): line("I put the six flashes beside the rescue signal. The brood copied even the pause where Senn changed batteries. You can read the flight report here.")
				elif first: line("I'm Ivo. We keep a record of unusual discoveries aboard the ship. Read the old writings out in the field and the archive will retain a copy.")
				elif Crew.archive.size() > 0: line(Crew.theory())
				else: line("If a carving or terminal survived out there, read it. Even a fragment can tell us something about the builders.")
			if mode == "ivo": action("OPEN ARCHIVE",func(): mode="archive"; rebuild())
		_:
			var id := mode.trim_prefix("entry:")
			for row in Crew.EVIDENCE:
				if row[0] == id:
					line(row[1],PixelUI.TEAL,30)
					var image := PixelUI.icon(("res://Assets/Planet1/"+row[3]).simplify_path(),Vector2(100,80))
					image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					box.add_child(image)
					line(Crew.archive.get(id,""))
			action("BACK TO ARCHIVE",func(): mode="archive"; rebuild())
	var done := Button.new()
	done.text = "ESC  /  CLOSE"
	done.add_theme_font_override("font",PixelUI.font())
	done.add_theme_font_size_override("font_size",20)
	done.add_theme_stylebox_override("normal",PixelUI.box(PixelUI.BG_BTN,PixelUI.BORDER,2,6))
	done.pressed.connect(close)
	outer.add_child(done)

func read_entry(id: String) -> void:
	mode = "entry:"+id
	rebuild()

func fit(id: String) -> void:
	Crew.toggle_fitting(id)
	rebuild()
