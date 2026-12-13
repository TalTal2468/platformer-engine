class_name Narrator extends AudioStreamPlayer
## Plays voice lines one after another. Put one in a level; PlayVoiceLineEvent finds it by group.
## A SubtitleBox and VoiceLineCues listen to the signals below.
## A line without audio is shown as a subtitle only, for as long as it takes to read.

signal line_started(line: VoiceLine)
signal line_finished(line: VoiceLine)
signal queue_finished

var queue: Array[VoiceLine] = []
var current: VoiceLine
## The cadet's passing remarks that have waited longer than this (seconds) are dropped: the moment has gone.
@export var stale_after := 9.0
## Lines by these speakers can go stale; scripted lines (Mission Control) always play.
@export var stale_speakers: PackedStringArray = ["CADET"]
var gen := 0             # bumped by clear(), so an old line's timer can't end a newer one

func _ready() -> void:
	add_to_group("narrator")
	finished.connect(_on_finished)

func say(line: VoiceLine) -> void:
	if line == null or (line.audio == null and line.text == ""): return
	line.set_meta("queued_at", Time.get_ticks_msec())
	queue.append(line)
	if current == null: play_next()

## Drop everything waiting and cut the line playing now (for a cutscene that needs the floor).
func clear() -> void:
	queue.clear()
	if current == null: return
	gen += 1
	stop()
	line_finished.emit(current)
	current = null
	queue_finished.emit()

func _on_finished() -> void:
	if current: line_finished.emit(current)
	play_next()

func play_next() -> void:
	while not queue.is_empty() and stale_speakers.has(queue[0].speaker) and Time.get_ticks_msec() - int(queue[0].get_meta("queued_at", 0)) > stale_after * 1000.0:
		queue.pop_front()
	if queue.is_empty():
		current = null
		queue_finished.emit()
		return
	current = queue.pop_front()
	if current.audio:
		stream = current.audio
		play()
	else:
		var g := gen
		get_tree().create_timer(current.get_length(), false).timeout.connect(func() -> void:
			if g == gen: _on_finished())
	line_started.emit(current)
