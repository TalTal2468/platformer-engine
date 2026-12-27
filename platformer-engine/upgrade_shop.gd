extends CanvasLayer
## Upgrade shop. Tab / U shows the list; buying only works at a station on Earth (open_category).
## The game pauses while it is open.
## Built from the same palette, pixel font and icons as the Planet 1 HUD (see pixel_ui.gd).

const SHOP_ACTION := "shop"

var is_open := false
var paused_by_shop := false

var root: Control
var coin_label: Label
var detail_label: Label
var rows := {}
var category_headers := {}
var filter_category := ""
var can_shop := false   # true only when opened from a station
var title_label: Label
var detail_id := ""


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("upgrade_shop")

	# The scene (upgrade_shop.tscn) already holds the window. A bare CanvasLayer with this
	# script still works: it builds the same window in code (levels use the scene).
	if has_node("ShopRoot"):
		_wire_scene()
	else:
		_build_ui()
	root.visible = false

	Upgrades.changed.connect(_refresh)
	GameState.coins_changed.connect(_on_coins_changed)


func _on_coins_changed(_new_amount: int) -> void:
	_refresh()


func _exit_tree() -> void:
	if paused_by_shop:
		get_tree().paused = false
		paused_by_shop = false


func _input(event: InputEvent) -> void:
	if not is_open and get_tree().paused: return
	if event.is_action_pressed(SHOP_ACTION):
		# never opens over a cutscene or another screen (closing always works)
		if not is_open and Letterbox.busy(self):
			return
		_toggle()
		get_viewport().set_input_as_handled()
		return

	if is_open and event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _toggle() -> void:
	if is_open:
		_close()
	else:
		can_shop = false
		_set_filter("")
		_open()


## Open the shop showing only one category (used by the vendor booths on Terra).
func open_category(category: String) -> void:
	can_shop = true
	_set_filter(category)
	if not is_open:
		_open()
	else:
		_refresh()


func _set_filter(category: String) -> void:
	filter_category = category
	if title_label:
		title_label.text = category.to_upper() if category != "" else "UPGRADES - BUY ON TERRA"
	for cat in category_headers:
		(category_headers[cat] as Control).visible = category == "" or cat == category
	for id in rows:
		var def: Dictionary = Upgrades.get_def(id)
		var panel: Control = rows[id]["panel"]
		panel.visible = category == "" or def.get("category", "") == category


func _open() -> void:
	is_open = true
	root.visible = true
	_refresh()

	if not get_tree().paused:
		get_tree().paused = true
		paused_by_shop = true

	# Put keyboard focus on the first affordable upgrade so arrows + Enter work.
	for id in rows:
		var button: Button = rows[id]["button"]
		if not button.disabled and (rows[id]["panel"] as Control).visible:
			button.grab_focus()
			break


func _close() -> void:
	is_open = false
	root.visible = false

	if paused_by_shop:
		get_tree().paused = false
		paused_by_shop = false

	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner:
		focus_owner.release_focus()


#region Style helpers
func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", PixelUI.box(PixelUI.BG_BTN, PixelUI.BORDER_DIM, 2, 2))
	button.add_theme_stylebox_override("hover", PixelUI.box(PixelUI.BG_BTN_HOVER, PixelUI.BORDER, 2, 2))
	button.add_theme_stylebox_override("pressed", PixelUI.box(PixelUI.BG_BTN_DOWN, PixelUI.BORDER, 2, 2))
	button.add_theme_stylebox_override("disabled", PixelUI.box(PixelUI.BG, PixelUI.BG, 2, 2))
	button.add_theme_stylebox_override("focus", PixelUI.box(PixelUI.BG_BTN_HOVER, PixelUI.BORDER, 2, 2))
	var pixel_font := PixelUI.font()
	if pixel_font:
		button.add_theme_font_override("font", pixel_font)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", PixelUI.TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", PixelUI.BORDER_DIM)


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = PixelUI.BORDER_DIM
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line
#endregion


#region UI construction
## Hook up the nodes that live in upgrade_shop.tscn (edit the window there).
func _wire_scene() -> void:
	root = $ShopRoot
	title_label = $ShopRoot/Centre/Frame/Layout/Header/Title
	coin_label = $ShopRoot/Centre/Frame/Layout/Header/CoinBalance
	detail_label = $ShopRoot/Centre/Frame/Layout/Footer/DetailLine

	var close_button := $ShopRoot/Centre/Frame/Layout/Header/CloseButton as Button
	close_button.pressed.connect(_close)

	var scroll := $ShopRoot/Centre/Frame/Layout/Scroll as ScrollContainer
	_build_list($ShopRoot/Centre/Frame/Layout/Scroll/List)
	_style_scrollbar(scroll)


## The rows come from Upgrades, so they are built at runtime in both paths.
func _build_list(list: VBoxContainer) -> void:
	for category in Upgrades.CATEGORIES:
		var ids: Array = []
		for id in Upgrades.get_ids():
			if Upgrades.get_def(id).get("category", "") == category:
				ids.append(id)

		if ids.is_empty():
			continue

		category_headers[category] = _add_category(list, category)
		for id in ids:
			_add_row(list, id)

	var end_spacer := Control.new()
	end_spacer.custom_minimum_size = Vector2(0, 8)
	list.add_child(end_spacer)


## Flat scrollbar so it matches the window.
func _style_scrollbar(scroll: ScrollContainer) -> void:
	var vbar := scroll.get_v_scroll_bar()
	vbar.custom_minimum_size = Vector2(8, 0)
	vbar.add_theme_stylebox_override("scroll", PixelUI.box(PixelUI.BG, PixelUI.BG, 0, 0))
	vbar.add_theme_stylebox_override("grabber", PixelUI.box(PixelUI.BORDER_DIM, PixelUI.BORDER_DIM, 0, 0))
	vbar.add_theme_stylebox_override("grabber_hover", PixelUI.box(PixelUI.BORDER, PixelUI.BORDER, 0, 0))
	vbar.add_theme_stylebox_override("grabber_pressed", PixelUI.box(PixelUI.BORDER, PixelUI.BORDER, 0, 0))


func _build_ui() -> void:
	root = Control.new()
	root.name = "ShopRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(centre)

	# Same window as the wall signs: flat, square corners, a thick accent on the left.
	var frame := PanelContainer.new()
	frame.name = "ShopFrame"
	frame.custom_minimum_size = Vector2(700, 0)
	var frame_style := PixelUI.box(PixelUI.BG, PixelUI.BORDER, 2, 14)
	frame_style.border_width_left = 4
	frame.add_theme_stylebox_override("panel", frame_style)
	centre.add_child(frame)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	frame.add_child(layout)

	# Header: title on the left, coin balance on the right.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	layout.add_child(header)

	title_label = PixelUI.label("UPGRADES", 30, PixelUI.TEXT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)

	header.add_child(PixelUI.icon(PixelUI.COIN_ICON, Vector2(28, 28)))

	coin_label = PixelUI.label("0", 20, PixelUI.GOLD)
	coin_label.name = "CoinBalance"
	header.add_child(coin_label)

	# Click-to-close X so the window does not depend on knowing the Esc key.
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "X"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(28, 28)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_button(close_button)
	close_button.pressed.connect(_close)
	header.add_child(close_button)

	layout.add_child(_divider())

	# Scrollable upgrade list.
	var scroll := ScrollContainer.new()
	scroll.name = "UpgradeScroll"
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	layout.add_child(scroll)

	var list := VBoxContainer.new()
	list.name = "UpgradeList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)

	_build_list(list)

	layout.add_child(_divider())

	# One line for the upgrade under the cursor / keyboard focus, plus the close key.
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	layout.add_child(footer)

	detail_label = PixelUI.label("", 20, PixelUI.TEXT_DIM)
	detail_label.name = "DetailLine"
	detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_label.custom_minimum_size = Vector2(0, 22)
	footer.add_child(detail_label)

	var close_hint := PixelUI.label("ESC - CLOSE", 14, PixelUI.TEXT_DIM)
	close_hint.name = "CloseHint"
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(close_hint)

	_style_scrollbar(scroll)


func _add_category(list: VBoxContainer, text: String) -> HBoxContainer:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	list.add_child(spacer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	row.visibility_changed.connect(func() -> void: spacer.visible = row.visible)      # (a hidden category takes no room)

	var label := PixelUI.label(text.to_upper(), 10, PixelUI.BORDER)
	row.add_child(label)

	var line := _divider()
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row


func _add_row(list: VBoxContainer, id: String) -> void:
	var def: Dictionary = Upgrades.get_def(id)

	var rest_box := PixelUI.box(PixelUI.BG_ROW, PixelUI.BG_ROW, 0, 5)
	var hover_box := PixelUI.box(PixelUI.BG_ROW_HOVER, PixelUI.BG_ROW_HOVER, 0, 5)

	if def.has("badge"):
		for box: StyleBoxFlat in [rest_box, hover_box]:
			box.border_width_left = 4
			box.border_color = PixelUI.GOLD

	var row_panel := PanelContainer.new()
	row_panel.name = "Row_" + id
	row_panel.add_theme_stylebox_override("panel", rest_box)
	row_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	row_panel.mouse_entered.connect(_on_row_hover.bind(id, true))
	row_panel.mouse_exited.connect(_on_row_hover.bind(id, false))
	list.add_child(row_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row_panel.add_child(row)

	if id in Field.DRONES:
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(76,60)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(_paint_drone.bind(icon,id))
		row.add_child(icon)
	var name_label := PixelUI.label(def.get("name", id), 20, PixelUI.TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if def.has("badge"):                                       # the one to buy first
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(name_label)
		words.add_child(PixelUI.label(def.badge, 20, PixelUI.GOLD))
		row.add_child(words)
	else: row.add_child(name_label)

	# One square per level: filled when bought.
	var pips := HBoxContainer.new()
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.custom_minimum_size = Vector2(62, 0)
	pips.add_theme_constant_override("separation", 3)
	row.add_child(pips)

	var pip_nodes: Array = []
	for i in range(Upgrades.get_max_level(id)):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(8, 8)
		pip.color = PixelUI.BORDER_DIM
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pips.add_child(pip)
		pip_nodes.append(pip)

	var price_box := HBoxContainer.new()
	price_box.alignment = BoxContainer.ALIGNMENT_END
	price_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_box.custom_minimum_size = Vector2(56, 0)
	price_box.add_theme_constant_override("separation", 4)
	row.add_child(price_box)

	var cost_icon := PixelUI.icon(PixelUI.COIN_ICON, Vector2(20, 20))
	price_box.add_child(cost_icon)

	var cost_label := PixelUI.label("", 20, PixelUI.GOLD)
	price_box.add_child(cost_label)

	var button := Button.new()
	button.text = "BUY"
	button.custom_minimum_size = Vector2(62, 28)
	button.focus_mode = Control.FOCUS_ALL
	_style_button(button)
	button.pressed.connect(_on_buy_pressed.bind(id))
	button.focus_entered.connect(_set_detail.bind(id))
	button.mouse_entered.connect(_set_detail.bind(id))
	row.add_child(button)

	rows[id] = {
		"panel": row_panel,
		"rest_box": rest_box,
		"hover_box": hover_box,
		"pips": pip_nodes,
		"cost": cost_label,
		"cost_icon": cost_icon,
		"button": button,
	}
#endregion


func _paint_drone(icon: Control, id: String) -> void:
	DroneArt.paint(icon, Vector2(38,30), id, 0, 0.0)


func _on_row_hover(id: String, hovered: bool) -> void:
	if not rows.has(id):
		return
	var row: Dictionary = rows[id]
	var panel: PanelContainer = row["panel"]
	panel.add_theme_stylebox_override("panel", row["hover_box"] if hovered else row["rest_box"])
	if hovered:
		_set_detail(id)


func _set_detail(id: String) -> void:
	if not rows.has(id) or detail_id == id:
		return
	detail_id = id
	var def: Dictionary = Upgrades.get_def(id)
	if detail_label:
		detail_label.text = def.get("description", "")


func _refresh() -> void:
	if not is_instance_valid(coin_label):
		return

	coin_label.text = str(GameState.coins)

	for id in rows:
		var row: Dictionary = rows[id]
		var cost: int = Upgrades.get_cost(id)
		var level: int = Upgrades.get_level(id)

		var pips: Array = row["pips"]
		for i in range(pips.size()):
			var pip: ColorRect = pips[i]
			pip.color = PixelUI.TEAL if i < level else PixelUI.BORDER_DIM

		var cost_label: Label = row["cost"]
		var cost_icon: TextureRect = row["cost_icon"]
		var button: Button = row["button"]

		if cost < 0:
			cost_label.text = "MAX"
			cost_label.add_theme_color_override("font_color", PixelUI.TEXT_DIM)
			cost_icon.visible = false
			button.text = "MAX"
			button.disabled = true
		else:
			var affordable: bool = GameState.coins >= cost
			cost_label.text = str(cost)
			cost_label.add_theme_color_override("font_color", PixelUI.GOLD if affordable else PixelUI.BAD)
			cost_icon.visible = true
			cost_icon.modulate = Color.WHITE if affordable else Color(1.0, 0.55, 0.5)
			button.text = "BUY" if can_shop else "VIEW"
			if can_shop and id in Field.DRONES and level > 0:
				button.text = "MK %d" % (level+1)
			button.disabled = not (can_shop and affordable)

	# Do not leave the focus ring on a button that just became disabled.
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is Button and (focus_owner as Button).disabled:
		focus_owner.release_focus()


func _on_buy_pressed(id: String) -> void:
	if is_open and can_shop and rows[id].panel.visible and Upgrades.buy(id):
		if id in Field.DRONES:
			Field.notice.emit("%s MK %d   /   %s" % [id.to_upper(), Upgrades.get_level(id), "MAIN DRONE, X USES ITS POWER" if Field.active == id else ("SUPPORT DRONE, V SWAPS" if Field.support == id else "J TO EQUIP IT")])
		_flash_row(id)


func _flash_row(id: String) -> void:
	if not rows.has(id):
		return

	var row_panel: PanelContainer = rows[id]["panel"]
	if not is_instance_valid(row_panel):
		return

	row_panel.modulate = Color(1.45, 1.35, 0.85)
	var tween := create_tween()
	tween.tween_property(row_panel, "modulate", Color.WHITE, 0.3)
