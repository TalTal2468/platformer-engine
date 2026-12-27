class_name FloatBuilder extends "res://bridge_builder.gd"
## The bridge builder, building with floats: the same keys (B, click), but what is placed lands on the water in the
## floating yard and stays afloat (FloatYard does that). Right click takes one back. Costs no wood: the yard has a stock.

var yard: FloatYard

func set_build_mode(enabled: bool) -> void:
	super.set_build_mode(enabled and yard != null and yard.ready_to_build())

func _input(event: InputEvent) -> void:
	super._input(event)
	if build_mode and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and not Letterbox.busy(self):
		yard.take(get_global_mouse_position())
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	super._process(delta)
	if build_mode and not yard.ready_to_build(): set_build_mode(false)

func update_preview() -> void:
	var spot := yard.landing(get_global_mouse_position())
	can_place = spot != Vector2.INF and is_instance_valid(player) and player.global_position.distance_to(spot) < building_range
	placement_position = spot if spot != Vector2.INF else get_global_mouse_position()
	preview.global_position = placement_position.round()
	preview.modulate = Color(PixelUI.GOOD if can_place else PixelUI.BAD, 0.6)

func place_block() -> void:
	if not can_place: return
	if yard.stock <= 0:
		warning_label.text = "NO FLOATS LEFT"
		show_no_wood_warning()
		return
	if yard.place(placement_position): blocks_placed += 1
