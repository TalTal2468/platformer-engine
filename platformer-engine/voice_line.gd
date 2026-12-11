class_name VoiceLine extends Resource
## One narrated line: the audio plus the subtitle shown while it plays.

@export var audio: AudioStream
@export var speaker := "MISSION CONTROL"
@export_multiline var text := ""
## Silence at the start of the audio before the speaker talks. Subtitles (and
## VoiceLineCues set to "Speech Starts") wait this long.
@export var speech_delay := 0.0

## Seconds the line lasts: its audio, or a comfortable reading time when it has none.
func get_length() -> float:
	return audio.get_length() if audio else maxf(3.0, 1.5 + text.length() / 16.0)
