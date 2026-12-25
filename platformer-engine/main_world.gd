extends Node2D

@onready var tree_collectable: Node2D = $TreeCollectable
@onready var player: Node2D = $Player
@onready var tutorial_ui: CanvasLayer = $TutorialUI
@onready var tree_prompt: Label = $TutorialUI/TreePrompt

var hud_panel: PanelContainer
var wood_cell: HBoxContainer
var coin_cell: HBoxContainer
var wood_label: Label
var coin_label: Label
var shop_hint: Label

var current_wood_amount: int = 0
var current_coin_amount: int = 0


func _ready() -> void:
	tutorial_ui.layer = 10

	setup_tutorial_prompt()
	build_hud()
	setup_shop_hint()

	tree_collectable.tutorial_prompt_changed.connect(
		_on_tutorial_prompt_changed
	)

	tree_collectable.tree_felled.connect(
		_on_tree_felled
	)

	GameState.wood_changed.connect(_on_wood_changed)
	GameState.coins_changed.connect(_on_coins_changed)

	_on_wood_changed(GameState.wood_count)
	_on_coins_changed(GameState.coins)


func setup_tutorial_prompt() -> void:
	tree_prompt.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tree_prompt.size = Vector2(260, 40)

	PixelUI.apply_label(tree_prompt, 20, PixelUI.TEXT)
	tree_prompt.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06))
	tree_prompt.add_theme_constant_override("outline_size", 5)

	tree_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tree_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	tree_prompt.hide()


## One pixel panel in the top-left corner: log icon + wood count, coin icon + coin count.
func build_hud() -> void:
	hud_panel = PanelContainer.new()
	hud_panel.name = "HudPanel"
	hud_panel.position = Vector2(16, 16)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := PixelUI.box(PixelUI.BG, PixelUI.BORDER, 2, 8)
	style.border_width_left = 4
	hud_panel.add_theme_stylebox_override("panel", style)
	tutorial_ui.add_child(hud_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	hud_panel.add_child(row)

	wood_cell = _hud_cell(row, PixelUI.WOOD_ICON, Vector2(112, 24), PixelUI.TEXT)
	wood_label = wood_cell.get_node("Value")

	coin_cell = _hud_cell(row, PixelUI.COIN_ICON, Vector2(28, 28), PixelUI.GOLD)
	coin_label = coin_cell.get_node("Value")


func _hud_cell(parent: HBoxContainer, icon_path: String, icon_size: Vector2, color: Color) -> HBoxContainer:
	var cell := HBoxContainer.new()
	cell.add_theme_constant_override("separation", 6)
	parent.add_child(cell)

	cell.add_child(PixelUI.icon(icon_path, icon_size))

	var value := Label.new()
	value.name = "Value"
	value.text = "0"
	PixelUI.apply_label(value, 20, color)
	cell.add_child(value)

	return cell


func setup_shop_hint() -> void:
	shop_hint = Label.new()
	shop_hint.name = "ShopHint"
	shop_hint.position = Vector2(18, 62)
	shop_hint.text = "TAB: UPGRADES"
	PixelUI.apply_label(shop_hint, 20, PixelUI.TEXT_DIM)
	shop_hint.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06))
	shop_hint.add_theme_constant_override("outline_size", 5)
	tutorial_ui.add_child(shop_hint)


func _on_tree_felled(amount: int) -> void:
	GameState.add_wood(amount)


func _on_wood_changed(new_amount: int) -> void:
	if not is_instance_valid(wood_label):
		return

	var increased := new_amount > current_wood_amount

	current_wood_amount = new_amount
	wood_label.text = str(new_amount)

	if increased:
		animate_wood_counter()


func _on_coins_changed(new_amount: int) -> void:
	if not is_instance_valid(coin_label):
		return

	var increased := new_amount > current_coin_amount

	current_coin_amount = new_amount
	coin_label.text = str(new_amount)

	if increased:
		animate_coin_counter()


func animate_wood_counter() -> void:
	animate_panel(wood_cell)


func animate_coin_counter() -> void:
	animate_panel(coin_cell)


func animate_panel(cell: Control) -> void:
	if not is_instance_valid(cell):
		return

	cell.pivot_offset = cell.size / 2.0
	var tween := create_tween()

	tween.tween_property(
		cell,
		"scale",
		Vector2(1.15, 1.15),
		0.08
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		cell,
		"scale",
		Vector2.ONE,
		0.16
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_tutorial_prompt_changed(
	message: String,
	should_be_visible: bool
) -> void:
	tree_prompt.text = message.to_upper()

	if should_be_visible:
		position_tree_prompt()
		tree_prompt.show()
	else:
		tree_prompt.hide()


func position_tree_prompt() -> void:
	var tree_screen_position: Vector2 = (
		get_viewport().get_canvas_transform()
		* tree_collectable.global_position
	)

	var player_is_right: bool = (
		player.global_position.x > tree_collectable.global_position.x
	)

	if player_is_right:
		tree_prompt.position = tree_screen_position + Vector2(-280, -70)
	else:
		tree_prompt.position = tree_screen_position + Vector2(50, -70)
