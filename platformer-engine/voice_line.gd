class_name VoiceLine extends Resource
## One narrated line: the audio plus the subtitle shown while it plays.

@export var audio: AudioStream
@export var speaker := "MISSION CONTROL"
@export_multiline var text := ""
## Silence at the start of the audio before the speaker talks. Subtitles (and
## VoiceLineCues set to "Speech Starts") wait this long.
@export var speech_delay := 0.0
