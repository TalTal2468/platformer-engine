class_name FeatherRun extends QuestThing
## AS THE FALCON FLIES: a feather that starts a trail. Catch every light on it, one after another, before it goes out.
const ART2 := preload("res://Quests/quest_art2.png")
## The lights, from the feather.
@export var trail: Array[Vector2] = []
@export var limit := 8.0
var on := -1               # the next light (-1: not running)
var left := 0.0
var lost := 0.0

func shy() -> bool: return true

func use() -> void:
	on = 0
	left = limit
	Sfx.play(self, ShipSfx.blip(660.0), -16.0)
	Sfx.play_part(self, "eagle", -15.0)

func near() -> bool: return super() and on < 0
func awake() -> float: return 1400.0 if on < 0 else 1.0e6             # (a trail can be long)

func live(delta: float) -> void:
	lost = maxf(lost - delta, 0.0)
	if on < 0: return
	left -= delta
	var me := player.global_position + Vector2(0, -25)
	if me.distance_to(global_position + trail[on]) < 58.0:
		Puff.burst(get_parent(), global_position + trail[on], Vector2(8, 8), 10, Color8(255, 216, 140), 0.7, Vector2(40, 140), 180.0, 0.0, Vector2(2, 4), 0.9)
		on += 1
		Sfx.play(self, ShipSfx.blip(660.0 + on * 60.0), -16.0)
		if on >= trail.size():
			on = -1
			Quests.collect(quest, name)
			return
	if left <= 0.0 or player.is_dead:
		on = -1
		lost = 2.0
		Sfx.play(self, ShipSfx.blip(240.0), -16.0)
		Field.notice.emit("THE TRAIL WENT OUT   /   BACK TO THE FEATHER")

func plume(at: Vector2, a := 1.0) -> void: draw_texture_rect_region(ART2, Rect2(at - Vector2(14, 20), Vector2(28, 40)), Rect2(24, 0, 14, 20), Color(1, 1, 1, a))

func _draw() -> void:
	if gone(): return
	if on < 0: plume(Vector2(0, -46 + roundf(sin(clock * 2.0) * 3.0) * 2.0))
	else:
		for i in range(on, trail.size()):
			var p := trail[i]
			var next := i == on
			var big := 14.0 + 3.0 * sin(clock * 8.0) if next else 7.0
			for k in 3: draw_rect(Rect2((p - Vector2.ONE * big * (1.0 + k * 0.7)).round(), (Vector2.ONE * big * (2.0 + k * 1.4)).round()), Color(1.0, 0.84, 0.45, ([0.9, 0.3, 0.12] if next else [0.5, 0.14, 0.05])[k]))
			if next: plume(p + Vector2(0, -34))
		var me := player.global_position - global_position + Vector2(-32, -82)
		draw_rect(Rect2(me, Vector2(64, 8)), PixelUI.BG)
		draw_rect(Rect2(me + Vector2(2, 2), Vector2(roundf(60.0 * left / limit), 4)), PixelUI.GOLD if left > limit * 0.3 else PixelUI.BAD)
