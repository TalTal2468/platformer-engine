class_name CloudNote extends HillsProp
## One of the four notes by the cornice: a tag of tent cloth on a stick, in the hand of whoever wrote it.
const SHORT := ["HALE: FIRST AND LAST, THE SAME HEIGHT", "OKONJO: THE LAST WAS HIGHER THAN THE FIRST", "VEX: THE SECOND WAS LOWER THAN THE FIRST", "MORI: THE THIRD WAS LOWER THAN THE SECOND"]
const FULL := ["\"HALE. I went over the first gap and the last one at the same height. I'm sure of it.\"", "\"OKONJO. I came out higher than I went in. The last ledge was higher than the first. My knees remember.\"",
	"\"VEX. Second gap: lower than the first. Easy.\"", "\"MORI. The third one lay lower than the second. I counted, the others were singing.\""]
const TINT := [Color8(222, 172, 78), Color8(216, 110, 74), Color8(106, 196, 146), Color8(122, 164, 230)]
@export var who := 0

func _ready() -> void:
	words = FULL[who]
	super()

func _process(delta: float) -> void:
	var was := before
	super(delta)
	if before and not was and player and player.can_move and player.global_position.distance_to(global_position) < 64.0: GroveKit.keep("seen", "note%d" % who)

func _draw() -> void:
	var ink := HillsKit.INK
	draw_rect(Rect2(-5, -74, 10, 76), ink); draw_rect(Rect2(-3, -72, 6, 74), Color8(128, 92, 70)); draw_rect(Rect2(-3, -72, 2, 74), Color8(176, 132, 96))
	draw_rect(Rect2(-24, -84, 48, 38), ink); draw_rect(Rect2(-22, -82, 44, 34), Color8(250, 240, 220)); draw_rect(Rect2(-22, -82, 44, 8), TINT[who])
	for k in 3: draw_rect(Rect2(-16, -68 + k * 7, [32, 26, 18][k], 3), Color8(120, 104, 96))
	draw_rect(Rect2(-22, -50, 44, 2), Color8(214, 198, 172))
