class_name MiningState extends Node
## What the cadet carries in the caves: pickaxe swings left (every pickaxe found is good for SWINGS more) and the ore
## dug out for Rig M-7. Shows it in a small panel at the top left while in the caves. Also the helpers the mining
## pieces share: their prompts, the cadet's remarks.

const KINDS := ["crystal", "copper", "iron"]
const NAMES := {"crystal": "ENERGY CRYSTAL", "copper": "COPPER ORE", "iron": "IRON ORE"}
const SWINGS := 4
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const ART := "res://Assets/Planet1/"

var swings := 0
var picks_found := 0
var carried := {"crystal": 0, "copper": 0, "iron": 0}
var hud: CanvasLayer
var labels := {}
var task: Label
## Set once the cadet has checked Rig M-7 and knows what it needs: no digging before that.
var briefed := false

func _ready() -> void:
	add_to_group("mining")
	hud = CanvasLayer.new()
	hud.layer = 12
	hud.visible = false
	add_child(hud)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.03, 0.06, 0.72)
	style.border_color = Color(0.55, 0.42, 0.42)
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(16, 16)
	hud.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	for key in ["pickaxe"] + KINDS:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		var icon := TextureRect.new()
		icon.texture = load(ART + ("pickaxe.png" if key == "pickaxe" else "icon_%s.png" % key))
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(24, 24)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.add_child(icon)
		var label := Label.new()
		label.add_theme_font_override("font", FONT)
		label.add_theme_font_size_override("font_size", 16)
		cell.add_child(label)
		labels[key] = label
		row.add_child(cell)
	task = Label.new()
	task.add_theme_font_override("font", FONT)
	task.add_theme_font_size_override("font_size", 16)
	task.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	task.add_theme_color_override("font_outline_color", Color.BLACK)
	task.add_theme_constant_override("outline_size", 4)
	task.position = Vector2(18, 70)
	task.visible = false
	hud.add_child(task)

func _process(_delta: float) -> void:
	var inside: bool = get_parent().get("inside") == true
	hud.visible = inside and (briefed or picks_found > 0) and not Letterbox.showing(self)
	if not hud.visible: return
	labels["pickaxe"].text = "%d SWINGS" % swings if swings > 0 else "NONE"
	var rig := get_tree().get_first_node_in_group("rig") as MiningRig
	for k in KINDS:
		if briefed and rig: labels[k].text = "%d/%d" % [mini(carried[k] + rig.stored[k], rig.needs[k]), rig.needs[k]]
		else: labels[k].text = "x%d" % carried[k]
	task.visible = briefed and rig != null and not rig.online
	if task.visible:
		task.text = "TASK: KEY IN M-7'S OVERRIDE CODE" if rig.ready_systems() else ("TASK: DIG ORE FOR RIG M-7" if total() == 0 or not enough() else "TASK: BRING THE ORE TO RIG M-7")

## Carrying all the rig still needs?
func enough() -> bool:
	for k in KINDS:
		if still_needed(k) > 0: return false
	return true

## How much more of `kind` the rig needs beyond what it has and what's carried.
func still_needed(kind: String) -> int:
	var rig := get_tree().get_first_node_in_group("rig") as MiningRig
	if rig == null: return 1
	return int(rig.needs[kind]) - int(rig.stored[kind]) - int(carried[kind])

func total() -> int:
	var n := 0
	for k in KINDS: n += carried[k]
	return n

func add_pickaxe() -> void:
	picks_found += 1
	swings += SWINGS

## One swing of the pick; false if there's no pick to swing.
func swing() -> bool:
	if swings <= 0: return false
	swings -= 1
	if swings == 0: MiningState.say(self, "...and the pick's snapped. I'll need another one.")
	return true

static func say(node: Node, text: String, cut := false) -> void:
	var narrator := node.get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null: return
	if cut: narrator.clear()
	var line := VoiceLine.new()
	line.speaker = "CADET"
	line.text = text
	narrator.say(line)

## A prompt over a thing; put on `layer` (the caves' glow layer, so the dark doesn't swallow it) when there is one.
static func prompt(host: Node2D, text: String, layer: NodePath, accent := Color(0.95, 0.7, 0.35)) -> WallSign:
	var p := WallSign.new()
	p.text = text
	p.accent = accent
	p.modulate.a = 0.0
	p.z_index = 7
	p.z_as_relative = false
	var holder := host.get_node_or_null(layer) if not layer.is_empty() else null
	if holder:
		holder.add_child.call_deferred(p)
	else:
		p.top_level = true
		host.add_child(p, false, Node.INTERNAL_MODE_FRONT)
	return p

static func state(node: Node) -> MiningState:
	return node.get_tree().get_first_node_in_group("mining") as MiningState

## A word floating up from a spot and fading (e.g. "+1 COPPER ORE").
static func pop(host: Node2D, layer: NodePath, at: Vector2, text: String, color: Color) -> void:
	var holder := host.get_node_or_null(layer) if not layer.is_empty() else host
	if holder == null: holder = host
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.position = at - Vector2(60, 0)
	l.size = Vector2(120, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 8
	holder.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", at.y - 50.0, 1.2)
	t.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	t.tween_callback(l.queue_free)
