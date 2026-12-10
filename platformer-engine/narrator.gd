class_name Narrator extends AudioStreamPlayer
## Plays voice lines one after another. Put one in a level; PlayVoiceLineEvent finds it by group.
## A SubtitleBox and VoiceLineCues listen to the signals below.

signal line_started(line: VoiceLine)
signal line_finished(line: VoiceLine)
signal queue_finished

var queue: Array[VoiceLine] = []
var current: VoiceLine

func _ready() -> void:
	add_to_group("narrator")
	finished.connect(_on_finished)

func say(line: VoiceLine) -> void:
	if line == null or line.audio == null: return
	queue.append(line)
	if not playing: play_next()

func _on_finished() -> void:
	if current: line_finished.emit(current)
	play_next()

func play_next() -> void:
	if queue.is_empty():
		current = null
		queue_finished.emit()
		return
	current = queue.pop_front()
	stream = current.audio
	play()
	line_started.emit(current)
