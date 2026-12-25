extends Node2D
## The bridge-building / tree-felling test level. The RPG HUD lives on the RpgHud node
## (rpg_hud.gd) and the shop on the UpgradeShop node, so both also work in level_1 and planet_1.

@onready var tree_collectable: Node2D = $TreeCollectable
@onready var player: Node2D = $Player
@onready var tutorial_ui: CanvasLayer = $TutorialUI
@onready var tree_prompt: Label = $TutorialUI/TreePrompt


func _ready() -> void:
	tutorial_ui.layer = 10

	setup_tutorial_prompt()

	tree_collectable.tutorial_prompt_changed.connect(
		_on_tutorial_prompt_changed
	)

	tree_collectable.tree_felled.connect(
		_on_tree_felled
	)


func setup_tutorial_prompt() -> void:
	tree_prompt.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tree_prompt.size = Vector2(260, 40)

	PixelUI.apply_label(tree_prompt, 20, PixelUI.TEXT)
	tree_prompt.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06))
	tree_prompt.add_theme_constant_override("outline_size", 5)

	tree_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tree_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	tree_prompt.hide()


func _on_tree_felled(amount: int) -> void:
	GameState.add_wood(amount)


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
