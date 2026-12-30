class_name Keeper extends RefCounted
## A shopkeeper in their shop: painted by the shop itself, behind its counter. They see the cadet coming, hop, call something
## out, turn to them and watch what they do. Who they are: Keepers.
const SEES := 250.0

var who := ""
var card := {}
var shop: Node2D
var player: Player
var clock := 0.0
var near := false
var side := 1.0                  # where the cadet is, from them
var greet := 0.0
var bark := ""
var calling := 0.0
var head := Vector2.ZERO         # over it: where their words go
var turn := 0
var bubble: Node2D

func _init(owner: Node2D, category: String) -> void:
	shop = owner
	card = Keepers.SHOPS[category]
	who = card.who
	turn = randi() % 3
	clock = owner.global_position.x * 0.013
	bubble = Node2D.new()
	bubble.name = "Words"
	bubble.z_as_relative = false
	bubble.z_index = 7
	bubble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bubble.draw.connect(draw_words)
	owner.add_child(bubble)

func tick(delta: float) -> void:
	clock += delta
	if not is_instance_valid(player): player = shop.get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var way := player.global_position - shop.global_position
	var was := near
	near = absf(way.x) < (SEES if not near else SEES + 50.0) and absf(way.y) < 170.0
	side = way.x - head.x
	greet = maxf(greet - delta, 0.0)
	if near and not was and not Letterbox.busy(shop):
		greet = 1.3
		calling = 3.4
		bark = card.bark[turn % card.bark.size()]
		turn += 1
	if calling > 0.0:
		calling = maxf(calling - delta, 0.0)
		bubble.queue_redraw()

## at: under their feet. left: the way they face when nobody is there (or when they have to).
func paint(on: CanvasItem, at: Vector2, pose := "idle", beat := -1.0, left := false, follow := true) -> void:
	var hop := absf(sin(greet * 9.6)) * 10.0 if greet > 0.65 and pose == "idle" else 0.0
	var t := beat if beat >= 0.0 else clock
	if follow and near and absf(side) > 16.0: left = side < 0.0
	at.y -= hop
	head = at + Vector2(0, -78)
	Explorer.paint(on, at, who, pose, t, 1.5, left)
	var mood := "happy" if greet > 0.0 else ("up" if near and player != null and player.global_position.y < shop.global_position.y - 90.0 else "")
	Explorer.eyes(on, at, who, pose, t, 1.5, left, 0 if near else [0, 0, 1, 1, 0, -1, -1, 0][int(clock * 0.9) % 8], mood, clock)

func draw_words() -> void:
	if calling <= 0.0 or bark == "": return
	var font := PixelUI.font()
	var w := font.get_string_size(bark, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 24.0
	var a := minf(calling / 0.25, 1.0)
	var up := roundf(clampf((calling - 3.2) / 0.2, 0.0, 1.0) * 5.0) * 2.0
	var r := Rect2((head + Vector2(-w * 0.35, -36.0 + up)).snapped(Vector2(2, 2)), Vector2(roundf(w / 2.0) * 2.0, 32))
	var tint: Color = ShopScreen.TINTS[Keepers.cat_of(who)]
	bubble.draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Color(0, 0, 0, 0.3 * a))
	bubble.draw_rect(r, Color(Color("fff8ea"), a))
	bubble.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4), Vector2(r.size.x, 4)), Color(tint, a))
	for i in 3: bubble.draw_rect(Rect2(snappedf(head.x, 2.0) - 4 + i * 2, r.end.y + i * 4, 12 - i * 4, 4), Color(tint, a))
	bubble.draw_string(font, r.position + Vector2(12, 22), bark, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Color("2a2038"), a))
