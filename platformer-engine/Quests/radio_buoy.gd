class_name RadioBuoy extends Node2D
## ARRO's radio buoy, where the cadet lands on TRITUS: F calls the people who have work here (Quests.on_the_air), so quests
## can be taken and handed in without flying home. The cadet can also rest on it until it gets dark, or light.

const LOOKS := {"red": Color8(222, 82, 66), "pale": Color8(236, 232, 220), "edge": Color8(56, 38, 58)}
var prompt: WallSign
var player: Player
var ocean: Ocean
var panel: CanvasLayer
var clock := 0.0
var was_down := true
var light: Node2D
## What a FieldRadio changes: what it is called, what it says, how near the cadet has to be, how high its prompt is.
var relay := "RADIO BUOY"
var hello := "ARRO relay four. The signal is *good*. Who do you want to call?"
var reach := 105.0
var high := 168.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 3
	z_as_relative = false
	prompt = MiningState.prompt(self, "F - RADIO", NodePath(), Color(0.45, 0.95, 0.85))
	light = Node2D.new()
	light.material = SideRoom.unshaded()
	light.draw.connect(draw_light)
	add_child(light)
	player = get_tree().get_first_node_in_group("player") as Player

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player      # (it can stand in the scene before the cadet does)
	if player == null or absf(player.global_position.x - global_position.x) > 1300.0: return
	clock += delta
	var near := player.can_move and not player.is_dead and player.global_position.distance_to(global_position + Vector2(0, 10)) < reach and not Letterbox.busy(self)
	var down := Input.is_action_pressed("interact")
	if near and down and not was_down: call_up()
	was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-56, -high)).round()
	queue_redraw()
	light.queue_redraw()

func call_up() -> void:
	if not is_instance_valid(panel):
		panel = preload("res://Crew/crew_panel.gd").new()
		panel.name = "CrewPanel"
		get_tree().current_scene.add_child(panel)
	panel.radio = true
	panel.buoy = self
	Sfx.play(self, ShipSfx.blip(520.0), -16.0)
	panel.open("radio")

func sea() -> Ocean:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	return ocean
func dark() -> bool: return sea() != null and ocean.hour > Ocean.NIGHT - 10.0 and ocean.hour < Ocean.DAWN + 10.0

func sleep() -> void:
	if sea() == null or not player.can_move: return
	var to := Ocean.DAWN + 26.0 if dark() else Ocean.NIGHT
	player.can_move = false
	player.velocity = Vector2.ZERO
	var layer := CanvasLayer.new()
	layer.layer = 20
	var black := ColorRect.new()
	black.color = Color(0.01, 0.02, 0.05, 0.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)
	var t := create_tween()
	t.tween_property(black, "color:a", 1.0, 0.8)
	t.tween_callback(func() -> void: ocean.hour = to)
	t.tween_interval(0.5)
	t.tween_property(black, "color:a", 0.0, 1.0)
	t.tween_callback(func() -> void:
		layer.queue_free()
		player.can_move = true
		if dark(): MiningState.say(self, "Dark already. The whole sea looks different."))

func lean() -> float: return sin(clock * 1.1) * 0.05
func bob() -> Vector2: return Vector2(0, roundf(sin(clock * 1.5) * 2.0) * 2.0)

func _draw() -> void:
	draw_set_transform(bob(), lean())
	var red: Color = LOOKS.red
	var pale: Color = LOOKS.pale
	var edge: Color = LOOKS.edge
	for i in 9: draw_rect(Rect2(-2 + roundf(sin(clock + i * 0.5) * 1.5) * 2.0, 26 + i * 10, 4, 8), Color8(70, 66, 84))                  # its chain, going down
	for j in 11:                                                   # the float
		var w: float = [60, 68, 72, 72, 72, 70, 66, 60, 50, 36, 20][j]
		draw_rect(Rect2(-w / 2.0 - 2, -14 + j * 4, w + 4, 4), edge)
		draw_rect(Rect2(-w / 2.0, -14 + j * 4, w, 4), (pale if j in [3, 4] else red).darkened(j * 0.03))
		draw_rect(Rect2(-w / 2.0 + 4, -14 + j * 4, 8, 4), (pale if j in [3, 4] else red).lightened(0.3))
	for s: float in [-1.0, 1.0]: for i in 15: draw_rect(Rect2(s * (24.0 - i * 1.2) - 2.0, -18 - i * 5, 4, 6), edge.lightened(0.12))     # the mast
	for i in 3: draw_rect(Rect2(-22 + i * 4, -30 - i * 20, 44 - i * 8, 4), edge.lightened(0.2))
	draw_rect(Rect2(-18, -58, 36, 28), edge); draw_rect(Rect2(-16, -56, 32, 24), Color8(84, 104, 124)); draw_rect(Rect2(-16, -56, 32, 4), Color8(140, 162, 180)); draw_rect(Rect2(-12, -50, 14, 14), Color8(24, 34, 48))
	draw_rect(Rect2(-14, -92, 28, 6), edge); draw_rect(Rect2(-6, -106, 12, 14), edge)
	draw_rect(Rect2(16, -112, 2, 30), edge); for i in 5: draw_rect(Rect2(20 + absf(i - 2.0) * 2.0, -112 + i * 4, 4, 4), pale)
	draw_string(PixelUI.font(), Vector2(-14, 10), "ARRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, edge)

func draw_light() -> void:
	light.draw_set_transform(bob(), lean())
	var beat := 1.0 if fmod(clock, 2.0) < 0.25 else 0.25
	light.draw_rect(Rect2(-4, -104, 8, 10), Color(1.0, 0.75, 0.35, 0.35 + 0.65 * beat))
	light.draw_texture_rect(LabArt.HALO, Rect2(-70, -170, 140, 140), false, Color(1.0, 0.7, 0.35, 0.5 * beat))
	for i in 3: light.draw_rect(Rect2(-10 + i * 4, -40 - int(4.0 + 4.0 * sin(clock * 5.0 + i * 1.7)), 2, 4 + int(4.0 + 4.0 * sin(clock * 5.0 + i * 1.7))), Color(0.4, 1.0, 0.8))
	light.draw_rect(Rect2(6, -48, 4, 4), Color(0.4, 1.0, 0.6) if fmod(clock, 1.0) < 0.6 else Color(0.12, 0.3, 0.26))
	for i in 3:                                                    # calling
		var u := fposmod(clock * 0.6 + i / 3.0, 1.0)
		for s: float in [-1.0, 1.0]: for k in 5: light.draw_rect(Rect2((Vector2(17, -100) + Vector2.from_angle((0.0 if s > 0.0 else PI) + (k - 2) * 0.28) * (12.0 + u * 34.0)).snapped(Vector2(2, 2)), Vector2(2, 4)), Color(0.6, 1.0, 0.95, 0.5 * (1.0 - u)))
	light.draw_set_transform(Vector2.ZERO)
	draw_badge(-152.0)

## Somebody has something new, or is waiting to hear how it went.
func draw_badge(y: float) -> void:
	var badge := ""
	for who: String in Quests.on_the_air(): if Quests.badge(who) != "": badge = Quests.badge(who) if badge != "?" else badge
	if badge != "" and prompt.modulate.a < 0.5 and not Letterbox.busy(self):
		var at := Vector2(-11, y + roundf(sin(clock * 3.0) * 2.0) * 2.0)
		light.draw_rect(Rect2(at, Vector2(22, 26)), PixelUI.BG)
		light.draw_rect(Rect2(at, Vector2(22, 26)), PixelUI.GOLD, false, 2.0)
		light.draw_string(PixelUI.font(), at + Vector2(7, 20), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)
