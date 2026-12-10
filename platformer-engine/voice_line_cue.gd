class_name VoiceLineCue extends Node
## Activates its child Events when the Narrator reaches a moment in a voice line,
## e.g. open a door as the speaker starts talking, or once the line has finished.

enum Moment { SPEECH_STARTS, LINE_STARTS, LINE_FINISHES }

@export var line: VoiceLine
@export var moment := Moment.SPEECH_STARTS
## Extra seconds to wait after the moment.
@export var extra_delay := 0.0
@export var one_shot := true
var fired := false

func _ready() -> void:
	var narrator = get_tree().get_first_node_in_group("narrator")
	if narrator: hook(narrator)
	else: hook_later.call_deferred()

func hook_later() -> void:
	var narrator = get_tree().get_first_node_in_group("narrator")
	if narrator: hook(narrator)

func hook(narrator: Node) -> void:
	narrator.line_started.connect(_on_line_started)
	narrator.line_finished.connect(_on_line_finished)

func is_my_line(other: VoiceLine) -> bool:
	return other == line or (line and other and line.resource_path != "" and other.resource_path == line.resource_path)

func _on_line_started(other: VoiceLine) -> void:
	if not is_my_line(other): return
	if moment == Moment.SPEECH_STARTS: fire_after(other.speech_delay + extra_delay)
	elif moment == Moment.LINE_STARTS: fire_after(extra_delay)

func _on_line_finished(other: VoiceLine) -> void:
	if is_my_line(other) and moment == Moment.LINE_FINISHES: fire_after(extra_delay)

func fire_after(delay: float) -> void:
	if fired and one_shot: return
	fired = true
	if delay > 0.0: await get_tree().create_timer(delay).timeout
	for child in get_children():
		if child is Event: child.activate()
