extends Node2D
## Physical, local-only interactions; no changes to the player's controller.
@export var role := "mira"
@export var title := "MIRA"
@export var outdoor := false
var player
var prompt: WallSign
var panel
var clock := 0.0
var was_down := true

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	panel = get_tree().current_scene.get_node_or_null("CrewPanel") if get_tree().current_scene else null
	var sign_node := WallSign.new()
	sign_node.text = title
	sign_node.font_size = 20
	sign_node.position = Vector2(-PixelUI.font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x/2-10,-156 if outdoor else (-126 if role in ["mira","ivo"] else -276))
	add_child(sign_node)
	prompt = WallSign.new()
	prompt.text = "F - TALK" if role in ["mira","ivo"] else "F - USE"
	prompt.font_size = 10
	prompt.position = Vector2(-40,-87)
	prompt.hide()
	add_child(prompt)

func _process(delta: float) -> void:
	if not is_instance_valid(player): return
	clock += delta
	var near: bool = player.global_position.distance_to(global_position) < 90 and player.can_move and not player.is_dead and not Letterbox.busy(self)
	prompt.visible = near
	var down := Input.is_action_pressed("interact")
	if near and down and not was_down: activate()
	was_down = down
	if role in ["mira","ivo"]: queue_redraw()

func activate() -> void:
	match role:
		"map":
			Crew.from_deck = true
			get_tree().change_scene_to_file.call_deferred("res://Ship/ship.tscn")
		"drones":
			get_tree().current_scene.get_node("FieldKit").open()
		_:
			if not is_instance_valid(panel): panel = get_tree().current_scene.get_node("CrewPanel")
			panel.open(role)

func _draw() -> void:
	if role not in ["mira","ivo"]: return
	var uniform := Color("d6b990") if role == "mira" else Color("648b9f")
	var ink := Color("283544")
	var metal := Color("dce1dc")
	# Hand-plotted two-pixel suit sprites with the same chunky silhouette
	# and visor language as the cadet. Tool belt vs. field recorder.
	draw_set_transform(Vector2(-27,-68),0,Vector2(2,2))
	var step := func(x:int,y:int,w:int,h:int,c:Color):
		draw_rect(Rect2(x,y,w,h),c)
	var shade := uniform.darkened(0.28)
	# Helmet outline, rounded top, dark visor, frame and collar.
	step.call(6,1,16,2,ink)
	step.call(3,3,22,3,ink)
	step.call(2,6,24,10,ink)
	step.call(5,16,19,3,ink)
	step.call(6,3,13,2,metal)
	step.call(4,5,17,10,metal)
	step.call(4,8,4,7,uniform)
	step.call(5,15,17,2,shade)
	step.call(13,5,10,10,ink)
	step.call(15,6,9,8,Color("233945"))
	step.call(16,7,2,4,Color("80bfc5"))
	step.call(21,7,1,4,Color("80bfc5"))
	step.call(8,5,3,2,Color("f2f3eb"))
	# Backpack and suit, contrasted shoulders, gauntlets, boots.
	step.call(1,18,5,10,ink)
	step.call(2,19,3,7,shade)
	step.call(5,18,18,11,ink)
	step.call(6,18,16,9,uniform)
	step.call(6,18,12,2,metal)
	step.call(8,20,3,6,shade)
	step.call(12,21,6,3,ink)
	step.call(13,21,4,1,Color("94cdd0"))
	step.call(21,19,4,9,shade)
	step.call(22,24,3,4,metal)
	step.call(7,27,7,5,metal)
	step.call(17,27,5,5,metal)
	step.call(6,31,9,3,ink)
	step.call(16,31,8,3,ink)
	step.call(7,31,6,1,Color("899ba3"))
	step.call(17,31,5,1,Color("899ba3"))
	if role == "mira":
		step.call(24,24,8,8,ink)
		step.call(25,26,6,5,Color("aa7d51"))
		step.call(26,25,4,1,metal)
		step.call(27,24,2,2,ink)
	else:
		step.call(23,19,8,10,ink)
		step.call(24,20,6,7,Color("73a6ad"))
		step.call(25,21,4,1,Color("b4d5d2"))
		step.call(25,24,3,1,Color("335967"))
		step.call(8,0,2,4,Color("d9dcd5"))
	draw_set_transform(Vector2.ZERO)
