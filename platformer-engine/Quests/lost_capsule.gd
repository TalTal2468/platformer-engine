class_name LostCapsule extends QuestThing
## LOST CAPSULES: half buried in TRITUS's seabed. The suit's sonar finds them: the closer the nearest one is, the faster it
## pings, and the ring it sends out turns from blue to gold.
const ART2 := preload("res://Quests/quest_art2.png")
const HEARS := 1300.0
var ping := 0.0
var ring := -1.0
var near_by := 0.0
var air: Node2D

func _ready() -> void:
	super()
	add_to_group("lost_capsule")
	air = Node2D.new()
	air.top_level = true
	air.z_index = 8
	air.material = SideRoom.unshaded()
	air.draw.connect(draw_ring)
	add_child(air)

func use() -> void:
	Puff.burst(get_parent(), global_position + Vector2(0, -14), Vector2(26, 8), 16, Color8(185, 174, 134), 1.0, Vector2(30, 110), 90.0, 40.0, Vector2(3, 6), 0.8)
	Sfx.play_part(self, "sand", -10.0, 0.0, 0.8)
	Quests.collect(quest, name)

func nearest() -> bool:
	var mine := player.global_position.distance_to(global_position)
	for c: LostCapsule in get_tree().get_nodes_in_group("lost_capsule"): if c != self and c.wanted() and player.global_position.distance_to(c.global_position) < mine: return false
	return true

func live(delta: float) -> void:
	air.queue_redraw()
	if ring >= 0.0: ring = ring + delta * 1.8 if ring < 1.0 else -1.0
	if not wanted() or not player.in_water or not player.can_move: return
	var d := player.global_position.distance_to(global_position)
	if d > HEARS or not nearest(): return
	near_by = 1.0 - d / HEARS
	ping -= delta
	if ping > 0.0: return
	ping = lerpf(2.4, 0.4, near_by)
	ring = 0.0
	Sfx.play(self, ShipSfx.blip(420.0 + 520.0 * near_by), -24.0 + 6.0 * near_by)

func draw_ring() -> void:
	if ring < 0.0 or player == null: return
	var c := player.global_position + Vector2(0, -24)
	var r := 30.0 + ring * 90.0
	var tint := Color(0.4, 0.85, 1.0).lerp(Color(1.0, 0.85, 0.4), near_by * near_by)
	for i in 28: air.draw_rect(Rect2((c + Vector2.from_angle(i * TAU / 28.0) * r).snapped(Vector2(4, 4)), Vector2(4, 4)), Color(tint, 0.85 * (1.0 - ring)))

func _draw() -> void:
	if not gone(): draw_texture_rect_region(ART2, Rect2(-32, -34, 64, 40), Rect2(40, 0, 32, 20))
	else: for i in 6: draw_rect(Rect2(-26 + i * 9, -4 + (i * 5) % 6, 8, 4), Color8(150, 140, 106))
	if wanted() and fmod(clock, 1.6) < 0.2: draw_rect(Rect2(-20, -34, 6, 4), Color(1.0, 0.5, 0.4))
