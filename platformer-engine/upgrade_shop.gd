extends CanvasLayer
## Upgrade shop. Tab / U opens it; the game pauses while it is open.
## Colours and flat borders follow the Industrial Tileset so the window sits in
## the same world as the level.

const SHOP_ACTION := "shop"

const COL_WINDOW := Color("17141d")
const COL_ROW := Color("1d1a26")
const COL_ROW_HOVER := Color("262232")
const COL_BORDER := Color("4b485b")
const COL_BORDER_HI := Color("747b8b")
const COL_TEXT := Color("d7e2e6")
const COL_DIM := Color("747b8b")
const COL_GOLD := Color("e0b84a")
const COL_OWNED := Color("7fbf6a")
const COL_BAD := Color("d96a5c")
const COL_BTN := Color("2d2937")
const COL_BTN_HOVER := Color("3b3648")
const COL_BTN_DOWN := Color("232030")


class CoinDot extends Control:
	var tint := Color("e0b84a")

	func _draw() -> void:
		var centre := size * 0.5
		var radius: float = minf(size.x, size.y) * 0.42
		draw_circle(centre, radius, tint)
		draw_arc(centre, radius - 1.5, 0.0, TAU, 14, Color("8a6a1f"), 2.0, true)


var is_open := false
var paused_by_shop := false

var root: Control
var coin_label: Label
var rows := {}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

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
	if event.is_action_pressed(SHOP_ACTION):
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
		_open()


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
		if not button.disabled:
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
func _box(bg: Color, border: Color, border_width: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(0)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box


func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(COL_BTN, COL_BORDER_HI, 2, 2))
	button.add_theme_stylebox_override("hover", _box(COL_BTN_HOVER, COL_BORDER_HI, 2, 2))
	button.add_theme_stylebox_override("pressed", _box(COL_BTN_DOWN, COL_BORDER_HI, 2, 2))
	button.add_theme_stylebox_override("disabled", _box(COL_WINDOW, COL_BORDER, 2, 2))
	button.add_theme_stylebox_override("focus", _box(COL_BTN, COL_GOLD, 2, 2))
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", COL_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", COL_TEXT)
	button.add_theme_color_override("font_disabled_color", COL_DIM)


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = COL_BORDER
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line
#endregion


#region UI construction
func _build_ui() -> void:
	root = Control.new()
	root.name = "ShopRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(centre)

	var frame := PanelContainer.new()
	frame.name = "ShopFrame"
	frame.custom_minimum_size = Vector2(760, 0)
	frame.add_theme_stylebox_override("panel", _box(COL_WINDOW, COL_BORDER, 2, 3))
	centre.add_child(frame)

	var body := PanelContainer.new()
	body.name = "ShopBody"
	body.add_theme_stylebox_override("panel", _box(COL_WINDOW, COL_BORDER_HI, 1, 0))
	frame.add_child(body)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	body.add_child(pad)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	pad.add_child(layout)

	# Header: title on the left, coin balance on the right.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	layout.add_child(header)

	var title := Label.new()
	title.text = "UPGRADES"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COL_TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var coin_dot := CoinDot.new()
	coin_dot.custom_minimum_size = Vector2(14, 14)
	coin_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(coin_dot)

	coin_label = Label.new()
	coin_label.name = "CoinBalance"
	coin_label.text = "0"
	coin_label.add_theme_font_size_override("font_size", 18)
	coin_label.add_theme_color_override("font_color", COL_GOLD)
	header.add_child(coin_label)

	layout.add_child(_divider())

	# Scrollable upgrade list.
	var scroll := ScrollContainer.new()
	scroll.name = "UpgradeScroll"
	scroll.custom_minimum_size = Vector2(0, 430)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	layout.add_child(scroll)

	var list := VBoxContainer.new()
	list.name = "UpgradeList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)

	for category in Upgrades.CATEGORIES:
		var ids: Array = []
		for id in Upgrades.get_ids():
			if Upgrades.get_def(id).get("category", "") == category:
				ids.append(id)

		if ids.is_empty():
			continue

		_add_category(list, category)
		for id in ids:
			_add_row(list, id)

	var end_spacer := Control.new()
	end_spacer.custom_minimum_size = Vector2(0, 8)
	list.add_child(end_spacer)

	layout.add_child(_divider())

	var footer := Label.new()
	footer.text = "Tab to close"
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", COL_DIM)
	layout.add_child(footer)

	# Flat scrollbar so it matches the window.
	var vbar := scroll.get_v_scroll_bar()
	vbar.custom_minimum_size = Vector2(8, 0)
	vbar.add_theme_stylebox_override("scroll", _box(COL_WINDOW, COL_WINDOW, 0, 0))
	vbar.add_theme_stylebox_override("grabber", _box(COL_BORDER, COL_BORDER, 0, 0))
	vbar.add_theme_stylebox_override("grabber_highlight", _box(COL_BORDER_HI, COL_BORDER_HI, 0, 0))
	vbar.add_theme_stylebox_override("grabber_pressed", _box(COL_BORDER_HI, COL_BORDER_HI, 0, 0))


func _add_category(list: VBoxContainer, text: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	list.add_child(spacer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)

	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COL_DIM)
	row.add_child(label)

	var line := _divider()
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)


func _add_row(list: VBoxContainer, id: String) -> void:
	var def: Dictionary = Upgrades.get_def(id)

	var rest_box := _box(COL_ROW, COL_ROW, 0, 6)
	var hover_box := _box(COL_ROW_HOVER, COL_ROW_HOVER, 0, 6)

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

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)

	var name_label := Label.new()
	name_label.text = def.get("name", id)
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", COL_TEXT)
	info.add_child(name_label)

	var description := Label.new()
	description.text = def.get("description", "")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 12)
	description.add_theme_color_override("font_color", COL_DIM)
	info.add_child(description)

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
		pip.color = COL_BORDER
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pips.add_child(pip)
		pip_nodes.append(pip)

	var price_box := HBoxContainer.new()
	price_box.alignment = BoxContainer.ALIGNMENT_END
	price_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_box.custom_minimum_size = Vector2(56, 0)
	price_box.add_theme_constant_override("separation", 4)
	row.add_child(price_box)

	var cost_dot := CoinDot.new()
	cost_dot.custom_minimum_size = Vector2(10, 10)
	cost_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_box.add_child(cost_dot)

	var cost_label := Label.new()
	cost_label.add_theme_font_size_override("font_size", 15)
	price_box.add_child(cost_label)

	var button := Button.new()
	button.text = "BUY"
	button.custom_minimum_size = Vector2(62, 28)
	button.focus_mode = Control.FOCUS_ALL
	_style_button(button)
	button.pressed.connect(_on_buy_pressed.bind(id))
	row.add_child(button)

	rows[id] = {
		"panel": row_panel,
		"rest_box": rest_box,
		"hover_box": hover_box,
		"pips": pip_nodes,
		"cost": cost_label,
		"cost_dot": cost_dot,
		"button": button,
	}
#endregion


func _on_row_hover(id: String, hovered: bool) -> void:
	if not rows.has(id):
		return
	var row: Dictionary = rows[id]
	var panel: PanelContainer = row["panel"]
	panel.add_theme_stylebox_override("panel", row["hover_box"] if hovered else row["rest_box"])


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
			pip.color = COL_OWNED if i < level else COL_BORDER

		var cost_label: Label = row["cost"]
		var cost_dot: CoinDot = row["cost_dot"]
		var button: Button = row["button"]

		if cost < 0:
			cost_label.text = "maxed"
			cost_label.add_theme_color_override("font_color", COL_DIM)
			cost_dot.visible = false
			button.text = "MAX"
			button.disabled = true
		else:
			var affordable: bool = GameState.coins >= cost
			cost_label.text = str(cost)
			cost_label.add_theme_color_override("font_color", COL_GOLD if affordable else COL_BAD)
			cost_dot.visible = true
			cost_dot.tint = COL_GOLD if affordable else COL_BAD
			cost_dot.queue_redraw()
			button.text = "BUY"
			button.disabled = not affordable

	# Do not leave the focus ring on a button that just became disabled.
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is Button and (focus_owner as Button).disabled:
		focus_owner.release_focus()


func _on_buy_pressed(id: String) -> void:
	if Upgrades.buy(id):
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
