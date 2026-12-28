class_name NightRoad extends QuestThing
## THE ROAD AT NIGHT: eleven lights on TRITUS's seabed, seen only while it is dark. Touch one and the next wakes. At the last
## one, `door` comes up out of the sand. If it gets light first, the road is gone until the next night.

@export var spots: PackedFloat32Array = []          # where along the seabed (x)
@export var door: NodePath
var at := 0
var glow := 0.0
var lit := PackedFloat32Array()
var ground: SeaFloor
var ocean: Ocean

func _ready() -> void:
	super()
	material = SideRoom.unshaded()
	z_index = 5
	lit.resize(spots.size())

func near() -> bool: return false
func awake() -> float: return 1.0e6
func place(i: int) -> Vector2: return Vector2(spots[i], (ground.height_at(spots[i]) if ground else 0.0) - 34.0)
func dark() -> bool: return ocean != null and ocean.hour > Ocean.NIGHT - 14.0 and ocean.hour < Ocean.DAWN + 6.0

func live(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ground == null: ground = get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	if ocean == null or ground == null: return
	var there := dark() and (wanted() or gone())
	glow = move_toward(glow, 1.0 if there else 0.0, delta * 0.4)
	for i in lit.size(): lit[i] = move_toward(lit[i], 1.0 if i < at or gone() else 0.0, delta * 1.5)
	if not wanted(): return
	if not there:
		if at > 0 and glow <= 0.0:
			at = 0
			MiningState.say(self, "It's getting light. The road's gone. Tomorrow night, then.")
		return
	if at < spots.size() and player.can_move and (player.global_position + Vector2(0, -25)).distance_to(place(at)) < 74.0:
		var f := 330.0 * pow(1.0595, [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24][at])
		Sfx.play(self, ShipSfx.tone("road%d" % at, 1.4, func(s: float) -> float: return (sin(TAU * f * s) + 0.3 * sin(TAU * f * 2.0 * s) * exp(-s * 4.0)) * minf(s * 40.0, 1.0) * exp(-s * 2.6)), -14.0)
		Puff.burst(get_parent(), place(at), Vector2(20, 12), 14, Color(0.6, 1.0, 0.95), 1.4, Vector2(20, 70), 180.0, -40.0, Vector2(2, 4), 0.9)
		at += 1
		if at == 1: MiningState.say(self, "It woke up when I touched it. And there's another one, further out.")
		if at == spots.size():
			Quests.collect(quest, name)
			var gate := get_node_or_null(door)
			if gate: gate.rise()

func _draw() -> void:
	if glow <= 0.0 or ground == null: return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	for i in spots.size():
		if i > at and not gone(): break
		var p := place(i)
		if not view.grow(200.0).has_point(p): continue
		p -= global_position
		var now := i == at and not gone()
		var beat := 0.75 + 0.25 * sin(clock * 3.0 + i)
		var a := glow * (beat if now else 0.35 + 0.35 * lit[i])
		draw_texture_rect(LabArt.HALO, Rect2(p - Vector2(120, 120), Vector2(240, 240)), false, Color(0.35, 0.95, 1.0, 0.42 * a))
		for k in 7:                                            # a little bed of light, opening like a flower
			var way := Vector2.from_angle(-PI / 2.0 + (k - 3) * 0.42)
			for s in 7 + (3 if now else 0): draw_rect(Rect2((p + Vector2(0, 26) + way * (s * 5.0) + Vector2(sin(clock * 1.4 + k + s * 0.4) * s * 0.5, 0)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(Color(0.2, 0.62, 0.8).lerp(Color(0.8, 1.0, 0.95), s / 9.0), a))
		for k in 8:
			var u := fposmod(clock * 0.3 + k * 0.37, 1.0)
			draw_rect(Rect2((p + Vector2(sin(k * 2.3 + clock) * 30.0, 20.0 - u * 90.0)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.7, 1.0, 1.0, a * (1.0 - u)))
		if now and at > 0 and player and absf(player.global_position.x - spots[i]) > 260.0:      # sparks running on towards it
			var from := place(i - 1) - global_position
			for k in 14:
				var u := fposmod(clock * 0.35 + k / 14.0, 1.0)
				var q := from.lerp(p, u) + Vector2(0, -sin(u * PI) * 50.0 + sin(clock * 2.0 + k) * 6.0)
				draw_rect(Rect2(q.snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.6, 1.0, 0.95, 0.55 * glow * sin(u * PI)))
func pointed() -> bool: return false
