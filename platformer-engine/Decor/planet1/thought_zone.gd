class_name ThoughtZone extends Node2D
## A spot where the cadet thinks out loud (a subtitle line, no voice) when the player tries something there that
## they can't do yet: walking into it, pushing against it, or clinging to a wall in it.

enum When { ENTER, PUSH_LEFT, ON_WALL }

## The zone, in world pixels.
@export var area := Rect2()
@export var when := When.ENTER
@export_multiline var text := ""
## Seconds before it can be said again.
@export var cooldown := 15.0
## How long the player has to keep trying (pushing, clinging) before the line comes.
@export var hold := 0.35
## Not said once the cadet has the aquatics upgrade (for lines about needing it).
@export var not_if_aquatic := false

var wait := 0.0
var trying := 0.0

func _physics_process(delta: float) -> void:
	wait -= delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or not area.has_point(p.global_position) or (not_if_aquatic and p.aquatic):
		trying = 0.0
		return
	var hit := false
	match when:
		When.ENTER: hit = true
		When.PUSH_LEFT: hit = p.can_move and Input.is_action_pressed("left") and not Input.is_action_pressed("right")
		When.ON_WALL: hit = p.can_move and p.is_on_wall() and not p.is_on_floor()
	trying = trying + delta if hit else 0.0
	if wait > 0.0 or (when != When.ENTER and trying < hold) or not hit: return
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null or narrator.current: return        # don't talk over Mission Control; try again later
	wait = cooldown
	var line := VoiceLine.new()
	line.speaker = "CADET"
	line.text = text
	narrator.say(line)
