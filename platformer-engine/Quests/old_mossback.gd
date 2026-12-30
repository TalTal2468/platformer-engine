class_name OldMossback extends QuestThing
## THE ELEVENTH: an old, lame mossback that left its herd and stands by the twelfth tree, the one nobody planted. It can be come
## near to, not caught: whoever moves while its head is up, or hurries while it grazes, only sees it go. It is never touched.

enum {GRAZES, LISTENS, LOOKS, OFF}
const KEEPS := 100.0                    ## as near as it lets anybody
const LEVEL := 90.0                    ## the ledge: whoever is that much below doesn't bother it
var phase := GRAZES
var t := 0.0
var long := 2.4
var noise := 0.0
var still := 0.0
var fled := 0
var fade := 1.0
var off := 0.0
var shone := 0.0

func _ready() -> void:
	super()
	z_index = 1
	fade = 0.0

func found_all() -> bool: return Quests.done(quest) or gone() or Quests.active(quest) and Quests.found.get(quest, []).filter(func(k: String) -> bool: return k.begins_with("Prints")).size() >= 3
func wanted() -> bool: return super() and found_all()
func near() -> bool: return false                                       # (F does nothing here)
func pointed() -> bool: return false

func live(delta: float) -> void:
	var there := found_all() and phase != OFF
	if absf(player.global_position.x - global_position.x) > 1200.0: fade = float(there)
	fade = move_toward(fade, 1.0 if there else 0.0, delta * 2.0)
	modulate.a = fade * clampf((1.0 if player.global_position.x > 1610.0 or player.global_position.y < -430.0 else 0.0) + 0.0, 0.0, 1.0)       # not from inside the cave
	shone = move_toward(shone, 1.0 if gone() else 0.0, delta)
	if not found_all(): return
	t += delta
	var d := player.global_position - global_position
	if phase == OFF:
		off = move_toward(off, 1.0, delta * 1.6)
		if t > 4.0 and (absf(d.x) > 420.0 or d.y > LEVEL):
			phase = GRAZES
			t = 0.0
			noise = 0.0
			off = 0.0
		return
	if t > long:
		t = 0.0
		phase = [LISTENS, LOOKS, GRAZES][phase]
		long = [randf_range(1.5, 2.6), 0.5, randf_range(1.2, 1.9)][phase]
	if gone(): return
	if not wanted() or d.y > LEVEL or absf(d.x) > 460.0 or not player.can_move:
		noise = 0.0
		still = 0.0
		return
	var v := player.velocity.length()
	if not player.is_on_floor(): v = maxf(v, 300.0)
	var ear := remap(clampf(absf(d.x), 120.0, 320.0), 120.0, 320.0, 1.0, 0.25)              # from far off it hears less
	noise = maxf(noise + delta * (v / 400.0 * ear * (10.0 if phase == LOOKS else 4.5) - (0.0 if v > 30.0 else 0.55)), 0.0)
	if noise > 1.0 or absf(d.x) < 52.0:
		flee()
		return
	still = still + delta if absf(d.x) < KEEPS + 34.0 and v < 20.0 else 0.0
	if still > 2.4:
		Quests.collect(quest, name)
		Wildlife.meet("mossback")
		GroveKit.chime(self, -16.0, 0.8)
		MiningState.say(self, "There you are. Eleven.")
		MiningState.say(self, "It isn't lost. It's standing by the only tree in here that's younger than it is.")

func flee() -> void:
	phase = OFF
	t = 0.0
	still = 0.0
	fled += 1
	Sfx.play_part(self, "walk_grass", -13.0, 0.0, 0.8, 1.4)
	Puff.burst(self, Vector2(0, -20), Vector2(40, 14), 14, Color8(58, 176, 130), 0.9, Vector2(30, 120), 180.0, 200.0, Vector2(2, 6), 1.0)
	if fled == 1: MiningState.say(self, "Gone. It heard me. Slowly, and only while its head's down. I'll step back and let it come out again.")
	elif fled == 3: MiningState.say(self, "First its ears, then its head. When the ears go up, I stand still.")

func _draw() -> void:
	var c := Color(0.8, 0.9, 0.88)
	var pose := 1 if phase == LOOKS else 0
	var at := Vector2(-90.0 * off, 2)
	if phase == OFF: pose = 2 + int(t * 12.0) % 4
	GroveLife.paint(self, pose, at, phase == OFF, c, 2.0)
	if phase != OFF:                                               # moss hanging from it, long as a beard: it is old
		for k in 9:
			var h := 6.0 + 2.0 * floorf(4.0 * TrackPrints.rnd(k * 3.0))
			draw_rect(Rect2(-30 + k * 6, -46 + 2 * (k % 2), 4, h + 2.0 * roundf(sin(clock * 1.3 + k * 0.6))), Color8(25, 152, 124) if k % 2 else Color8(58, 176, 130))
		if phase == LISTENS: ear(Vector2(29.0, -24.5 - 3.0 * (int(t * 9.0) % 2)), c)
	if noise > 0.05 and phase != OFF and not gone(): for i in 5: draw_rect(Rect2(-22 + i * 9, -104, 7, 7), Color(1.0, 0.72, 0.4) if noise * 5.0 > i else Color(1, 1, 1, 0.25))
	if still > 0.1 and not gone(): draw_rect(Rect2(-22, -114, 43.0 * minf(still / 2.4, 1.0), 3), GroveKit.PALE)

## The one ear it has on this side, up and turning. In pixels as large as its own.
func ear(at: Vector2, c: Color) -> void:
	for q: Array in [[-3, -15, 4, 3, 0], [-5, -12, 7, 5, 0], [-5, -7, 8, 7, 0], [-2, -14, 2, 2, 1], [-4, -11, 5, 4, 1], [-4, -7, 6, 8, 1], [-1, -12, 2, 9, 2]]:
		draw_rect(Rect2(at + Vector2(q[0], q[1]) * 1.5, Vector2(q[2], q[3]) * 1.5), [Color8(56, 32, 32), Color8(200, 140, 90), Color8(236, 170, 150)][q[4]] * c)
