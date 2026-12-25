class_name PlayVoiceLineEvent extends Event
## Queues its voice lines on the level's Narrator (they never overlap; subtitles show automatically).

@export var lines: Array[VoiceLine] = []
@export var play_once := true
var played := false

func activate() -> void:
	if played and play_once: return
	played = true
	var narrator = get_tree().get_first_node_in_group("narrator")
	if narrator:
		for line in lines: narrator.say(line)
