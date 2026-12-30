class_name Clouds extends Hills
## ABOVE THE CLOUDS: the fourth part of ARCADIA's third path. The weather is below. It ends at a door in the mountain.
@export var floors := PackedVector2Array()         ## from this x on, whoever is below this y has fallen
const STEPS := [["Rime", "climb_rime"], ["Shade", "climb_shade"], ["Notes", "climb_notes"], ["CatWait", "climb_cat"], ["SkyDoor", "climb_door"]]

func _ready() -> void:
	Quests.flag("climb_sky_in")
	super()
	wind.stream = Sfx.looped("winter_wind")
	wind.volume_db = -33.0
	wind.play()
	birds.stop()

func _physics_process(delta: float) -> void:
	if player:
		for f in floors: if player.global_position.x >= f.x: deep = f.y
		for r: Array in STEPS: if GroveKit.solved(r[0]): Quests.flag(r[1])
	super(delta)
