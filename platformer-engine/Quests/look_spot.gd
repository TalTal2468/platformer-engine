class_name LookSpot extends QuestThing
## Something to look at closely: F, and the cadet says what they see. With a quest it counts for it.

@export_multiline var says := ""
## Without a quest: can be looked at by anyone, again and again.
@export var always := false
## Raised to clear what stands there.
@export var mark_at := Vector2(0, -56)

func _ready() -> void:
	super()
	material = SideRoom.unshaded()

func gone() -> bool: return not always and super()
func wanted() -> bool: return grumbled <= 0.0 if always else super()
func use() -> void:
	MiningState.say(self, says, true)
	Sfx.play(self, ShipSfx.blip(620.0), -18.0)
	if always: grumbled = 4.0
	else: Quests.collect(quest, name)

func _draw() -> void:
	if not always and wanted(): Hillback.mark(self, mark_at, clock)
func pointed() -> bool: return false
