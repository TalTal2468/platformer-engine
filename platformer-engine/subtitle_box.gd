class_name SubtitleBox extends CanvasLayer
## On-screen subtitles for the Narrator: speaker name on top, the line typed out below
## while the audio plays. Builds its own UI, so just drop one into a level.

@export var speaker_color := Color(0.36, 0.86, 1.0)
@export var text_color := Color(0.95, 0.97, 1.0)
@export var panel_color := Color(0.03, 0.05, 0.08, 0.86)
## Pixel font (10 px line). Keep the sizes multiples of 10 so the pixels stay crisp.
@export var font: Font = preload("res://Assets/Fonts/arro_pixel.fnt")
@export var speaker_font_size := 20
@export var text_font_size := 20
@export var box_width := 860.0
@export var bottom_margin := 24.0
## How fast the text types out (characters per second).
@export var chars_per_second := 28.0
## Never type slower than this share of the line's audio length.
@export var max_typing_share := 0.75
@export var uppercase := true
## Lines by these speakers are the player thinking out loud: plain white text low on the screen, no box, no name.
@export var thought_speakers: PackedStringArray = ["CADET"]
@export var thought_font_size := 20
@export var thought_margin := 46.0

var panel: PanelContainer
var speaker_label: Label
var text_label: Label
var type_tween: Tween
var fade_tween: Tween
var thought_label: Label
var thought_tween: Tween

func _ready() -> void:
	layer = 10
	build_ui()
	panel.modulate.a = 0.0
	connect_narrator.call_deferred()

func connect_narrator() -> void:
	var narrator = get_tree().get_first_node_in_group("narrator")
	if narrator == null: return
	narrator.line_started.connect(show_line)
	narrator.queue_finished.connect(hide_box)
	if narrator.current: show_line(narrator.current)

func make_font(spacing: int) -> Font:
	var variation := FontVariation.new()
	variation.base_font = font
	variation.spacing_glyph = spacing
	return variation

func build_ui() -> void:
	var root := Control.new()
	root.name = "SubtitleRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # crisp pixels
	add_child(root)

	panel = PanelContainer.new()
	panel.name = "SubtitlePanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	style.border_color = speaker_color
	style.border_width_left = 4
	style.set_corner_radius_all(6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	# bottom-centre, growing upwards with the text
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -box_width / 2.0
	panel.offset_right = box_width / 2.0
	panel.offset_top = -bottom_margin
	panel.offset_bottom = -bottom_margin
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	speaker_label = Label.new()
	speaker_label.name = "Speaker"
	speaker_label.add_theme_font_override("font", make_font(2))
	speaker_label.add_theme_font_size_override("font_size", speaker_font_size)
	speaker_label.add_theme_color_override("font_color", speaker_color)
	box.add_child(speaker_label)

	text_label = Label.new()
	text_label.name = "Text"
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_override("font", make_font(0))
	text_label.add_theme_constant_override("line_spacing", 4)
	text_label.add_theme_font_size_override("font_size", text_font_size)
	text_label.add_theme_color_override("font_color", text_color)
	text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	text_label.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(text_label)

	thought_label = Label.new()
	thought_label.name = "Thought"
	thought_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thought_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thought_label.add_theme_font_override("font", make_font(0))
	thought_label.add_theme_font_size_override("font_size", thought_font_size)
	thought_label.add_theme_color_override("font_color", Color.WHITE)
	thought_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	thought_label.add_theme_constant_override("outline_size", 6)
	thought_label.anchor_left = 0.5
	thought_label.anchor_right = 0.5
	thought_label.anchor_top = 1.0
	thought_label.anchor_bottom = 1.0
	thought_label.offset_left = -box_width / 2.0
	thought_label.offset_right = box_width / 2.0
	thought_label.offset_top = -thought_margin
	thought_label.offset_bottom = -thought_margin
	thought_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	thought_label.modulate.a = 0.0
	root.add_child(thought_label)

func show_line(line: VoiceLine) -> void:
	if line.speaker.to_upper() in thought_speakers:
		show_thought(line)
		return
	if thought_tween: thought_tween.kill()
	thought_label.modulate.a = 0.0
	speaker_label.text = line.speaker.to_upper()
	text_label.text = line.text.to_upper() if uppercase else line.text
	text_label.visible_ratio = 0.0
	# wait out the silence at the start of the recording before showing anything
	var delay := maxf(line.speech_delay, 0.0)
	if fade_tween: fade_tween.kill()
	fade_tween = create_tween()
	if delay > 0.0: fade_tween.tween_interval(delay)
	fade_tween.tween_property(panel, "modulate:a", 1.0, 0.2)
	if type_tween: type_tween.kill()
	type_tween = create_tween()
	var length := line.get_length()
	var duration := minf(line.text.length() / chars_per_second, (length - delay) * max_typing_share)
	if delay > 0.0: type_tween.tween_interval(delay)
	type_tween.tween_property(text_label, "visible_ratio", 1.0, maxf(duration, 0.2))

func hide_box() -> void:
	if fade_tween: fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_interval(0.6)
	fade_tween.tween_property(panel, "modulate:a", 0.0, 0.4)

## The player thinking out loud: the box (if showing) gets out of the way, the words type out in plain white low
## on the screen, stay while they are read, and fade away.
func show_thought(line: VoiceLine) -> void:
	if fade_tween: fade_tween.kill()
	panel.modulate.a = 0.0
	thought_label.text = line.text.to_upper() if uppercase else line.text
	thought_label.visible_ratio = 0.0
	var delay := maxf(line.speech_delay, 0.0)
	var length := line.get_length()
	if thought_tween: thought_tween.kill()
	thought_tween = create_tween()
	if delay > 0.0: thought_tween.tween_interval(delay)
	thought_tween.tween_property(thought_label, "modulate:a", 1.0, 0.25)
	thought_tween.parallel().tween_property(thought_label, "visible_ratio", 1.0, maxf(minf(line.text.length() / chars_per_second, length * max_typing_share), 0.2))
	thought_tween.tween_interval(maxf(length - delay - 1.2, 0.6))
	thought_tween.tween_property(thought_label, "modulate:a", 0.0, 1.0)
