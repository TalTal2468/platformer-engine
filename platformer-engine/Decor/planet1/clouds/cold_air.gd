class_name ColdAir extends RefCounted
## The air above the clouds: it falls. Whoever jumps gets as high as an ordinary jump goes and as far as the next ledge, whatever they wear
## and have bought, and Mason's light goes out in it. So up here a way has to be made, it can't be flown.
const RISE := 178.0
const FAR := 330.0
var foot := Vector2.ZERO                # where the cadet last stood (from the room)
var stood := 0                          # for how long they have been standing on something real
var warned := false

## me: where the cadet is, seen from the room. True while they stand on something.
func hold(room: GrovePuzzle, me: Vector2) -> bool:
	var player := room.player
	for n in player.get_parent().get_children(): if n is HardLight and n.left > 0.12 and room.room.grow(200.0).has_point(room.to_local(n.global_position)):
		n.left = 0.12
		Puff.burst(room, room.to_local(n.global_position), Vector2(50, 6), 10, Color8(200, 244, 255), 0.5, Vector2(20, 90), 180.0, 300.0, Vector2(2, 5), 0.9)
		if not warned:
			warned = true
			MiningState.say(room, "Mason's light goes out up here. The air just falls through it.", true)
	stood = stood + 1 if player.is_on_floor() and not HardLight.holding(player) else 0
	if stood > 4 or stood > 0 and firm(player):                                                    # (Mason's light may go out right under them)
		foot = me
		return true
	if absf(me.x - foot.x) > FAR: player.velocity.y = maxf(player.velocity.y, 520.0)
	if me.y < foot.y - RISE:                                       # (on a rope, too)
		player.velocity.y = maxf(player.velocity.y, 0.0)
		player.global_position.y = room.to_global(Vector2(0, foot.y - RISE)).y
	return false

## Something real right under their feet, this very frame.
func firm(player: Player) -> bool:
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		if is_instance_valid(hit.get_collider()) and not hit.get_collider() is HardLight and hit.get_normal().y < -0.6: return true
	return false
