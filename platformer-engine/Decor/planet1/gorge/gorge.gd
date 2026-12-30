class_name Gorge extends Hills
## THE GORGE: the second part of ARCADIA's third path, down off the first wall, through the fog and up again to the edge of the gap. How the
## foothills work, with a name, a camp and an abyss of its own (its floor lies lower the further down the way goes).
@export var floors := PackedVector2Array()         ## from this x on, whoever is below this y has fallen

@export var over_x := 11150.0                      ## past this the gap is crossed

func _ready() -> void:
	Quests.flag("climb_gorge_in")
	super()
	wind.stream = Sfx.looped("winter_wind")
	wind.volume_db = -26.0
	wind.play()
	birds.stop()

func _physics_process(delta: float) -> void:
	if player and player.global_position.x > over_x and player.is_on_floor(): Quests.flag("climb_gorge")
	if player:
		for f in floors: if player.global_position.x >= f.x: deep = f.y
	super(delta)
