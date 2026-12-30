class_name Ridges extends Hills
## THE ICY RIDGES: the third part of ARCADIA's third path, over the gap and up to where the mountain goes into the clouds. Every wall in
## here is iced over: the cadet can neither slide down it nor jump off it (wall_mechanics_enabled is off on the Player of this scene).
@export var floors := PackedVector2Array()         ## from this x on, whoever is below this y has fallen
@export var over_x := 99999.0                      ## past this, and above over_y, the ridges are crossed
@export var over_y := 0.0
var slips := 0.0

func _ready() -> void:
	Quests.flag("climb_ridges_in")
	super()
	wind.stream = Sfx.looped("winter_wind")
	wind.volume_db = -24.0
	wind.play()
	birds.stop()

func _physics_process(delta: float) -> void:
	if player:
		for f in floors: if player.global_position.x >= f.x: deep = f.y
		if player.global_position.x > over_x and player.global_position.y < over_y and player.is_on_floor(): Quests.flag("climb_ridges")
		for r: Array in [["Whiteout", "climb_field"], ["Cornice", "climb_slide"], ["Shelf", "climb_shelf"]]: if GroveKit.solved(r[0]): Quests.flag(r[1])
		glass(delta)
	super(delta)

## Pressed against a wall of ice: it squeaks, and that is all.
func glass(delta: float) -> void:
	slips = maxf(slips - delta, 0.0)
	if not player.can_move or player.is_on_floor() or not player.pushing_against_wall_only or player.velocity.y < 60.0 or slips > 0.0: return
	slips = 0.22
	Puff.burst(self, to_local(player.global_position + Vector2(-player.get_wall_normal().x * 16.0, -24)), Vector2(3, 14), 5, Color8(226, 246, 255), 0.4, Vector2(20, 90), 60.0, 400.0, Vector2(2, 4), 0.9, Vector2(player.get_wall_normal().x, -0.4))
	Sfx.play_part(self, "sand", -26.0, randf_range(0.0, 0.4), 0.2, 2.1)
	if GameState.grove.get("seen", {}).has("glass"): return
	GroveKit.keep("seen", "glass")
	MiningState.say(self, "It's like glass, and my gloves are frozen stiff. I can't hold on to any wall up here. Only the hook.", true)
