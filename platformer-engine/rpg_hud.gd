extends CanvasLayer
## The RPG HUD — scene: res://rpg_hud.tscn.
## Log icon + wood count, coin icon + coin count, and the shop hint. Drop the scene into any
## level that should show the RPG counters (main_world, level_1, planet_1).
## Edit the look in rpg_hud.tscn; the script only fills in the numbers.
## A bare CanvasLayer with this script still works: it builds the same HUD in code
## (no level needs that now; they all use the scene).

@export var show_wood := true
@export var show_hint := true
## Put the panel in the top-right corner instead (planet_1 keeps the top-left for the mining HUD).
@export var align_right := false

var panel: PanelContainer
var wood_cell: HBoxContainer
var coin_cell: HBoxContainer
var wood_label: Label
var coin_label: Label
var hint: Label

var current_wood_amount: int = 0
var current_coin_amount: int = 0


func _ready() -> void:
	layer = 10

	if has_node("HudPanel"):
		_wire_scene()
	else:
		_build()

	wood_cell.visible = show_wood
	hint.visible = show_hint

	GameState.wood_changed.connect(_on_wood_changed)
	GameState.coins_changed.connect(_on_coins_changed)

	_on_wood_changed(GameState.wood_count)
	_on_coins_changed(GameState.coins)

	if align_right:
		call_deferred("_place_right")
		get_viewport().size_changed.connect(_place_right)
		panel.resized.connect(_place_right)
		hint.resized.connect(_place_right)


## Hook up the nodes that live in rpg_hud.tscn (edit the HUD there).
func _wire_scene() -> void:
	panel = $HudPanel
	wood_cell = $HudPanel/Row/WoodCell
	coin_cell = $HudPanel/Row/CoinCell
	wood_label = $HudPanel/Row/WoodCell/Value
	coin_label = $HudPanel/Row/CoinCell/Value
	hint = $ShopHint


## Fallback for a bare CanvasLayer: builds the same HUD in code.
func _build() -> void:
	panel = PanelContainer.new()
	panel.name = "HudPanel"
	panel.position = Vector2(16, 16)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := PixelUI.box(PixelUI.BG, PixelUI.BORDER, 2, 8)
	style.border_width_left = 4
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)

	wood_cell = _cell(row, PixelUI.WOOD_ICON, Vector2(112, 24), PixelUI.TEXT)
	wood_label = wood_cell.get_node("Value")

	coin_cell = _cell(row, PixelUI.COIN_ICON, Vector2(28, 28), PixelUI.GOLD)
	coin_label = coin_cell.get_node("Value")

	hint = Label.new()
	hint.name = "ShopHint"
	hint.position = Vector2(18, 62)
	hint.text = "TAB - UPGRADES"
	PixelUI.apply_label(hint, 14, Color(PixelUI.TEXT_DIM, 0.85))
	hint.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06))
	hint.add_theme_constant_override("outline_size", 4)
	add_child(hint)


## Out of the way during cutscenes.
func _process(_delta: float) -> void:
	visible = not Letterbox.cutscene(self)


func _place_right() -> void:
	if not is_instance_valid(panel):
		return

	var view: Vector2 = get_viewport().get_visible_rect().size
	panel.position = Vector2(view.x - panel.size.x - 16, 16)
	hint.position = Vector2(view.x - hint.size.x - 18, 62)


func _cell(parent: HBoxContainer, icon_path: String, icon_size: Vector2, color: Color) -> HBoxContainer:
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


func _on_wood_changed(new_amount: int) -> void:
	if not is_instance_valid(wood_label):
		return

	var increased := new_amount > current_wood_amount
	current_wood_amount = new_amount
	wood_label.text = str(new_amount)

	if increased:
		_pop(wood_cell)


func _on_coins_changed(new_amount: int) -> void:
	if not is_instance_valid(coin_label):
		return

	var increased := new_amount > current_coin_amount
	current_coin_amount = new_amount
	coin_label.text = str(new_amount)

	if increased:
		_pop(coin_cell)


func _pop(cell: Control) -> void:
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
