class_name LostParcel extends QuestThing
## LOST ON THE LINE: one of the parcels that fell off the train.
const ART2 := preload("res://Quests/quest_art2.png")

func use() -> void:
	Puff.burst(get_parent(), global_position + Vector2(0, -18), Vector2(14, 10), 9, Color8(232, 216, 176), 0.6, Vector2(40, 120), 180.0, 60.0, Vector2(2, 4), 0.9)
	Sfx.play(self, ShipSfx.blip(880.0), -16.0)
	Quests.collect(quest, name)

func _draw() -> void:
	if gone(): return
	draw_texture_rect_region(ART2, Rect2(-20, -36, 40, 36), Rect2(0, 0, 20, 18))
	if wanted() and fmod(clock, 2.2) < 0.25: draw_rect(Rect2(8, -30, 4, 4), Color.WHITE)
