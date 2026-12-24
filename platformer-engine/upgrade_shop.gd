extends CanvasLayer
## Upgrade shop overlay.
## Press Tab (or U) to open. The game pauses while the shop is open.
## Every row is one upgrade from Upgrades.DEFS; BUY spends GameState.coins.

const SHOP_ACTION := "shop"

const COLOR_PANEL := Color(0.055, 0.09, 0.075, 0.97)
const COLOR_ROW := Color(0.09, 0.13, 0.11, 0.95)
const COLOR_BORDER := Color(0.35, 0.55, 0.40, 0.9)
const COLOR_ROW_BORDER := Color(0.22, 0.34, 0.26, 0.9)
const COLOR_TEXT := Color(0.90, 0.94, 0.85)
const COLOR_MUTED := Color(0.65, 0.82, 0.62)
const COLOR_DESCRIPTION := Color(0.72, 0.78, 0.72)
const COLOR_GOLD := Color(1.0, 0.82, 0.35)
const COLOR_WARN := Color(1.0, 0.35, 0.28)

var is_open := false
var paused_by_shop := false

var root: Control
var coin_label: Label
var rows := {}  # upgrade id -> {panel, level, effect, cost, button}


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


#region UI construction
func _build_ui() -> void:
	root = Control.new()
	root.name = "ShopRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ShopPanel"
	panel.custom_minimum_size = Vector2(880, 0)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = COLOR_PANEL
	panel_style.border_color = COLOR_BORDER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)

	# Header row: title + coin balance.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	layout.add_child(header)

	var title := Label.new()
	title.text = "UPGRADE FORGE"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	coin_label = Label.new()
	coin_label.name = "CoinBalance"
	coin_label.text = "COINS  0"
	coin_label.add_theme_font_size_override("font_size", 22)
	coin_label.add_theme_color_override("font_color", COLOR_GOLD)
	coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(coin_label)

	var hint := Label.new()
	hint.text = "Spend coins on permanent upgrades. Tab or Esc closes the shop. Arrow keys + Enter work too."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	layout.add_child(hint)

	# Scrollable upgrade list.
	var scroll := ScrollContainer.new()
	scroll.name = "UpgradeScroll"
	scroll.custom_minimum_size = Vector2(0, 480)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	layout.add_child(scroll)

	var list := VBoxContainer.new()
	list.name = "UpgradeList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for category in Upgrades.CATEGORIES:
		var ids: Array = []
		for id in Upgrades.get_ids():
			if Upgrades.get_def(id).get("category", "") == category:
				ids.append(id)

		if ids.is_empty():
			continue

		var category_label := Label.new()
		category_label.text = category.to_upper()
		category_label.add_theme_font_size_override("font_size", 15)
		category_label.add_theme_color_override("font_color", COLOR_MUTED)
		list.add_child(category_label)

		for id in ids:
			_add_row(list, id)


func _add_row(parent: VBoxContainer, id: String) -> void:
	var def: Dictionary = Upgrades.get_def(id)

	var row_panel := PanelContainer.new()
	row_panel.name = "Row_" + id

	var row_style := StyleBoxFlat.new()
	row_style.bg_color = COLOR_ROW
	row_style.border_color = COLOR_ROW_BORDER
	row_style.set_border_width_all(1)
	row_style.set_corner_radius_all(8)
	row_style.content_margin_left = 12
	row_style.content_margin_right = 12
	row_style.content_margin_top = 8
	row_style.content_margin_bottom = 8
	row_panel.add_theme_stylebox_override("panel", row_style)
	parent.add_child(row_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row_panel.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)

	var top := HBoxContainer.new()
	info.add_child(top)

	var name_label := Label.new()
	name_label.text = def.get("name", id)
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)

	var level_label := Label.new()
	level_label.add_theme_font_size_override("font_size", 15)
	level_label.add_theme_color_override("font_color", COLOR_MUTED)
	top.add_child(level_label)

	var description := Label.new()
	description.text = def.get("description", "")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", COLOR_DESCRIPTION)
	info.add_child(description)

	var effect_label := Label.new()
	effect_label.add_theme_font_size_override("font_size", 13)
	effect_label.add_theme_color_override("font_color", COLOR_GOLD)
	info.add_child(effect_label)

	var buy_box := VBoxContainer.new()
	buy_box.custom_minimum_size = Vector2(130, 0)
	buy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(buy_box)

	var cost_label := Label.new()
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_size_override("font_size", 15)
	buy_box.add_child(cost_label)

	var button := Button.new()
	button.text = "BUY"
	button.custom_minimum_size = Vector2(130, 40)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(_on_buy_pressed.bind(id))
	buy_box.add_child(button)

	rows[id] = {
		"panel": row_panel,
		"level": level_label,
		"effect": effect_label,
		"cost": cost_label,
		"button": button,
	}
#endregion


func _refresh() -> void:
	if not is_instance_valid(coin_label):
		return

	coin_label.text = "COINS  %d" % GameState.coins

	for id in rows:
		var row: Dictionary = rows[id]
		var level_label: Label = row["level"]
		var effect_label: Label = row["effect"]
		var cost_label: Label = row["cost"]
		var button: Button = row["button"]

		var cost: int = Upgrades.get_cost(id)
		var max_level: int = Upgrades.get_max_level(id)

		level_label.text = "Lv %d / %d" % [Upgrades.get_level(id), max_level]
		effect_label.text = Upgrades.get_effect_text(id)

		if cost < 0:
			cost_label.text = "MAXED"
			cost_label.add_theme_color_override("font_color", COLOR_MUTED)
			button.text = "MAX"
			button.disabled = true
		else:
			var affordable: bool = GameState.coins >= cost
			cost_label.text = "%d coins" % cost
			cost_label.add_theme_color_override(
				"font_color",
				COLOR_GOLD if affordable else COLOR_WARN
			)
			button.text = "BUY"
			button.disabled = not affordable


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
