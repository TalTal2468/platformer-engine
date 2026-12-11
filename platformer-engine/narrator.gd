class_name Narrator extends AudioStreamPlayer
## Plays voice lines one after another. Put one in a level; PlayVoiceLineEvent finds it by group.
## A SubtitleBox and VoiceLineCues listen to the signals below.
## A line without audio is shown as a subtitle only, for as long as it takes to read.

signal line_started(line: VoiceLine)
signal line_finished(line: VoiceLine)
signal queue_finished

var queue: Array[VoiceLine] = []
var current: VoiceLine

func _ready() -> void:
	add_to_group("narrator")
	finished.connect(_on_finished)

func say(line: VoiceLine) -> void:
	if line == null or (line.audio == null and line.text == ""): return
	queue.append(line)
	if current == null: play_next()

func _on_finished() -> void:
	if current: line_finished.emit(current)
	play_next()

func play_next() -> void:
	if queue.is_empty():
		current = null
		queue_finished.emit()
		return
	current = queue.pop_front()
	if current.audio:
		stream = current.audio
		play()
	else:
		get_tree().create_timer(current.get_length(), false).timeout.connect(_on_finished)
	line_started.emit(current)
