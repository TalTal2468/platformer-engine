class_name WarmEgg extends QuestThing
## SMALL HILLS: one of the hillback's eggs. F picks it up; it cools as it is carried, and warms at an air vent. Gone cold it
## falls asleep and drifts back to where it lay. At `nest` it is home. The first one (`draws_nest`) also draws the nest.

@export var nest := Vector2.ZERO
@export var draws_nest := false
const LASTS := 11.0                 # seconds of warmth
enum {LIES, CARRIED, BACK}
static var one: WarmEgg             # only one at a time
var phase := LIES
var warm := 1.0
var home := Vector2.ZERO
var told := false

func _ready() -> void:
	super()
	home = global_position
	z_index = 4
	one = null
	settle.call_deferred()

## Down on the seabed, wherever that is.
func settle() -> void:
	var ground := get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	if ground: home.y = ground.height_at(home.x) + 2.0
	global_position = home

func awake() -> float: return 1400.0 if phase == LIES else 1.0e6
func near() -> bool: return super() and phase == LIES and (one == null or not is_instance_valid(one))
func use() -> void:
	phase = CARRIED
	one = self
	warm = 1.0
	Sfx.play_part(self, "fish_splash", -16.0, 0.0, 0.5, 0.8)
	if not told:
		told = true
		MiningState.say(self, "It's warm. I can feel it through the gloves. From vent to vent, then, and don't dawdle.")

func dropped() -> void: pass
func live(delta: float) -> void:
	match phase:
		CARRIED:
			var facing := signf(player.player_visuals.scale.x) if player.player_visuals.scale.x != 0.0 else 1.0
			global_position = global_position.lerp(player.global_position + Vector2(facing * 24.0, -14), minf(delta * 16.0, 1.0))
			var heat := false
			for v: AirVent in get_tree().get_nodes_in_group("air_vents"): if v.global_position.distance_to(player.global_position) < 170.0: heat = true
			warm = clampf(warm + (delta * 0.75 if heat else -delta / LASTS), 0.0, 1.0)
			if player.is_dead or warm <= 0.0: sleep()
			elif player.global_position.distance_to(nest) < 110.0: arrive()
		BACK:
			global_position = global_position.move_toward(home, delta * maxf(260.0, global_position.distance_to(home) * 1.5))
			if global_position.distance_to(home) < 4.0: phase = LIES

func sleep() -> void:
	phase = BACK
	one = null
	Sfx.play(self, ShipSfx.blip(260.0), -16.0)
	MiningState.say(self, "It's gone cold, and gone to sleep. It's drifting back to where I found it." if not player.is_dead else "")

func arrive() -> void:
	one = null
	phase = LIES
	Quests.collect(quest, name)
	Sfx.play_part(self, "start_chime", -14.0)
	Puff.burst(get_parent(), nest + Vector2(0, -20), Vector2(20, 10), 16, Color(1.0, 0.9, 0.6), 1.2, Vector2(20, 80), 180.0, -60.0, Vector2(2, 4), 0.9)
	if Quests.ready_to_hand_in(quest):
		Sfx.play(self, Hillback.hum(), -8.0)
		MiningState.say(self, "All three. And there's movement in there. Look at that. Three very small hills.")

static func egg(c: CanvasItem, at: Vector2, heat: float, clock: float) -> void:
	at = at.snapped(Vector2(2, 2))
	var shell := Color8(96, 128, 160).lerp(Color8(240, 214, 160), heat)
	for k in 3: Pix.disc(c, at, 30.0 - k * 7.0, Color(1.0, 0.72, 0.36, 0.13 * heat * (0.8 + 0.2 * sin(clock * 5.0))), 2.0)
	for j in range(-9, 10):
		var half := floorf(sqrt(maxf(1.0 - pow(j / 9.6, 2.0), 0.0)) * (7.0 - j * -0.12) + 0.4)
		c.draw_rect(Rect2(at + Vector2(-half * 2.0, j * 2.0), Vector2(half * 4.0 + 2.0, 2)), shell.darkened(0.45))
		if half > 1.0 and absi(j) < 9: c.draw_rect(Rect2(at + Vector2(-half * 2.0 + 2.0, j * 2.0), Vector2(half * 4.0 - 4.0, 2)), shell.darkened(clampf((j + 4) * 0.03, 0.0, 0.3)))
	for q: Array in [[-6, -8, 4, 4], [4, -2, 6, 4], [-8, 4, 4, 4], [2, 10, 4, 2], [0, -14, 4, 2]]: c.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color8(74, 148, 118))
	c.draw_rect(Rect2(at + Vector2(-8, -12), Vector2(4, 4)), Color(1, 1, 1, 0.55))

func _draw() -> void:
	if draws_nest and (Quests.active(quest) or Quests.done(quest)):
		var n := nest - global_position
		for i in 21: draw_rect(Rect2((n + Vector2(-64 + i * 6, -8.0 - 12.0 * pow(absf(i - 10.0) / 10.0, 2.0) + (i * 5) % 4)).snapped(Vector2(2, 2)), Vector2(12, 18)), [Color8(92, 74, 78), Color8(120, 98, 92), Color8(70, 96, 88)][i % 3])
		if not Quests.done(quest):
			for i in Quests.progress(quest)[0]: egg(self, n + Vector2(-26 + i * 26, -20), 1.0, clock + i)
			if one != null: Hillback.mark(self, n + Vector2(0, -78), clock)
	if gone() or not (Quests.active(quest)): return
	egg(self, Vector2(0, -16) if phase == LIES else Vector2.ZERO, warm if phase != BACK else 0.0, clock)
	if phase != CARRIED: return
	var tint := PixelUI.BAD.lerp(PixelUI.GOLD, clampf(warm * 1.6, 0.0, 1.0))
	draw_rect(Rect2(-34, -66, 68, 12), PixelUI.BG)
	draw_rect(Rect2(-32, -64, roundf(64.0 * warm / 2.0) * 2.0, 8), tint if warm > 0.3 or fmod(clock, 0.3) < 0.18 else Color.WHITE)
	draw_string(PixelUI.font(), Vector2(-20, -72), "WARMTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT)
