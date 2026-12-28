class_name DevWarp extends Node
## Playtesting shortcuts, only in debug runs (never in an exported game). Hold Ctrl and press a number:
##   Ctrl+1..9  jump to a section (it also becomes your respawn point)
##   Ctrl+F1..  jump to one of the places in `more`
##   Ctrl+G     god mode: no deaths, suit heat stays full
##   Ctrl+Q     jump to the lake on the hidden trail (swimming)
##   Ctrl+P     drop on the summit pad, clear the snow and call the ship
## Jumping to the rig hands you the ore it needs and a pickaxe; jumping to the geyser sets it off.

@export var points: Array[Vector2] = []
@export var names: PackedStringArray = []
@export var more: Array[Vector2] = []
@export var more_names: PackedStringArray = []
@export var intro: NodePath
@export var peaks: NodePath
@export var geyser: NodePath
@export var rig_index := 3          # which point gets the ore
@export var geyser_index := 4       # which point sets the geyser off
@export var lake := Vector2.ZERO     # the shore of the swimming lake
@export var lake_name := "LAKE"
@export var pad: NodePath            # the SnowField on the summit

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")

var god := false
var hint: Label
var flash := 0.0

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	hint = Label.new()
	hint.add_theme_font_override("font", FONT)
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position = Vector2(-660, -26)
	layer.add_child(hint)
	show_hint()

func show_hint(extra := "") -> void:
	hint.text = "DEV  CTRL+M PANEL  CTRL+1-%d WARP  CTRL+Q %s%s%s  CTRL+G GOD %s  CTRL+T TRIPLE DASH %s  %s" % [points.size(), lake_name, "  CTRL+F1-F%d MORE" % more.size() if more.size() > 0 else "", "  CTRL+P PAD+SHIP" if not pad.is_empty() else "", "ON" if god else "OFF", "ON" if triple() else "OFF", extra]

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or not event.ctrl_pressed: return
	var k: int = event.keycode
	if k == KEY_Q and lake != Vector2.ZERO:
		go(lake)
		show_hint("-> " + lake_name)
	elif k == KEY_G:
		god = not god
		var player := get_tree().get_first_node_in_group("player") as Player
		if player: player.can_die = not god
		show_hint()
	elif k == KEY_P and not pad.is_empty():
		pad_and_call()
	elif k == KEY_T:
		var player := get_tree().get_first_node_in_group("player") as Player
		if player: player.triple_dash = not player.triple_dash
		show_hint()
	elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < points.size():
		warp(k - KEY_1)
	elif k >= KEY_F1 and k <= KEY_F12 and k - KEY_F1 < more.size():
		go(more[k - KEY_F1])
		show_hint("-> " + more_names[k - KEY_F1])
	else:
		return
	get_viewport().set_input_as_handled()

func triple() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player if is_inside_tree() else null
	return player != null and player.triple_dash

func warp(i: int) -> void:
	go(points[i])
	special(i)
	show_hint("-> " + (names[i] if i < names.size() else str(i + 1)))

## Put the cadet at `at` (feet), free to move, and make it the respawn point.
func go(at: Vector2) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var g0 := get_node_or_null(geyser) as GeyserEscape
	if g0: g0.cancel()
	var cut := get_node_or_null(intro)
	if cut and cut.get("visible"): cut.call("finish", true)
	player.visible = true
	player.modulate.a = 1.0
	player.can_move = true
	player.velocity = Vector2.ZERO
	player.global_position = at + Vector2(0, -4)
	player.get_node("PlayerSpawnPoint").global_position = at + Vector2(0, -4)
	if player.camera: player.camera.reset_smoothing()
	var region := get_node_or_null(peaks) as PeakRegion
	if region: region.heat = 100.0

## Dev: drop the cadet on the summit pad, clear every block off it and call the ship.
func pad_and_call() -> void:
	var field := get_node_or_null(pad) as SnowField
	if field == null: return
	if field.called:
		show_hint("-> PAD ALREADY CALLED")
		return
	go(field.global_position + Vector2(field.cols * SnowField.CELL * 0.5, field.rows * SnowField.CELL))
	field.clear_for_dev()
	show_hint("-> PAD CLEARED, SHIP CALLED")

func special(i: int) -> void:
	if i == rig_index:
		var st := get_tree().get_first_node_in_group("mining") as MiningState
		if st:
			st.carried = {"crystal": 3, "copper": 4, "iron": 2}
			if st.swings <= 0: st.add_pickaxe()
	if i == geyser_index:
		var g := get_node_or_null(geyser) as GeyserEscape
		if g: g.start.call_deferred()

func _process(_delta: float) -> void:
	hint.visible = not Letterbox.cutscene(self)
	if not god: return
	var region := get_node_or_null(peaks) as PeakRegion
	if region: region.heat = 100.0
