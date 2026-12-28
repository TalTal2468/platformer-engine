class_name EmberCrystal extends QuestThing
## SPARE PARTS: a crystal to drill out whole. A needle swings across the drill's gauge: press F while it is in the green,
## three times. Each time it swings faster and the green is smaller; a miss loses one step. ESC puts the drill away.

const WIDTH := 132.0
const ZONES := [44.0, 34.0, 26.0]
const SPEEDS := [0.95, 1.2, 1.5]          # swings across, a second

var hits := 0
var zone := 0.0                    # where the green starts
var needle := 0.0
var way := 1.0
var shake := 0.0
var flash := 0.0
var bad := false
var gauge: Node2D

func _ready() -> void:
	super()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	gauge = Node2D.new()
	gauge.draw.connect(draw_gauge)
	gauge.z_index = 8
	var holder := get_node_or_null(prompt_layer) if not prompt_layer.is_empty() else null
	(holder if holder else self).add_child.call_deferred(gauge)

func use() -> void:
	hold(true)
	hits = 0
	needle = 0.0
	way = 1.0
	aim()
	Sfx.play_part(self, "activate", -14.0)

func aim() -> void: zone = roundf(randf_range(10.0, WIDTH - ZONES[hits] - 10.0))

func live(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * 4.0)
	flash = move_toward(flash, 0.0, delta * 3.0)
	gauge.global_position = global_position + Vector2(-WIDTH / 2.0, -118.0)
	gauge.visible = busy
	if not busy: return
	needle += way * SPEEDS[hits] * WIDTH * delta
	if needle > WIDTH or needle < 0.0:
		way = -way
		needle = clampf(needle, 0.0, WIDTH)
	gauge.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not busy: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hold(false)
	elif event.is_action_pressed("interact") and not event.is_echo() and clock > 0.0:
		get_viewport().set_input_as_handled()
		strike()

func strike() -> void:
	flash = 1.0
	shake = 1.0
	bad = needle < zone - 2.0 or needle > zone + ZONES[hits] + 2.0
	if bad:
		hits = maxi(hits - 1, 0)
		Sfx.play_part(self, "pickaxe", -14.0, 0.0, 0.5, 0.6)
		aim()
		return
	hits += 1
	Sfx.play_part(self, "pickaxe", -8.0, 0.0, 0.7, 1.0 + 0.15 * hits)
	Puff.burst(get_parent(), global_position + Vector2(0, -20), Vector2(10, 8), 10, Color8(255, 160, 70), 0.6, Vector2(60, 170), 70.0, 400.0, Vector2(2, 4), 0.9)
	if hits < 3:
		aim()
		return
	hold(false)
	Quests.collect(quest, name)
	MiningState.pop(self, prompt_layer, global_position + Vector2(0, -60), "+1 EMBER CRYSTAL", Color8(255, 190, 110))

func draw_gauge() -> void:
	var box := Rect2(-10, -12, WIDTH + 20.0, 50)
	gauge.draw_rect(box, PixelUI.BG)
	gauge.draw_rect(box, (PixelUI.BAD if bad else PixelUI.GOOD) if flash > 0.0 else PixelUI.BORDER, false, 2.0)
	gauge.draw_rect(Rect2(0, 0, WIDTH, 12), PixelUI.BORDER_DIM)
	gauge.draw_rect(Rect2(zone, 0, ZONES[mini(hits, 2)], 12), PixelUI.GOOD)
	gauge.draw_rect(Rect2(roundf(needle / 2.0) * 2.0 - 2.0, -4, 4, 20), PixelUI.TEXT)
	for i in 3: gauge.draw_rect(Rect2(i * 14, 22, 10, 8), PixelUI.GOLD if i < hits else PixelUI.BORDER_DIM)
	gauge.draw_string(PixelUI.font(), Vector2(56, 31), "F  DRILL", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT)

func _draw() -> void:
	var off := roundf(sin(clock * 70.0) * shake) * 2.0
	if not gone():
		var a := 0.05 + 0.03 * sin(clock * 2.0)
		for q: Array in [[68, 40], [52, 56], [36, 66]]: draw_rect(Rect2(-q[0] / 2.0, -26 - q[1] / 2.0, q[0], q[1]), Color(1.0, 0.5, 0.2, a))
	part(Vector2(-26 + off, -54), Rect2(26 if gone() else 0, 0, 26, 28))
	if not gone() and fmod(clock + position.x, 2.6) < 0.22: draw_rect(Rect2(-4 + off, -44, 2, 8), Color(1, 1, 0.9))
