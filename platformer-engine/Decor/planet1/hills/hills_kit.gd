class_name HillsKit extends RefCounted
## What the foothills share: their pictures, and ASTRA-4's cables and posts.

const DIR := "res://Assets/Planet1/hills/"
const PROPS := preload(DIR + "props.png")
const CAMP := preload(DIR + "camp.png")
const TENT := Rect2(0, 0, 144, 80)
const TENT_LIT := Rect2(0, 80, 144, 80)
const FIRE := Rect2(152, 0, 40, 26)
const FIRE_LIT := Rect2(152, 26, 40, 26)
const CRATES := Rect2(200, 0, 72, 48)
const PACK := Rect2(272, 2, 32, 34)
const SIGN := Rect2(146, 58, 62, 52)
const FLAGS := [Rect2(209, 54, 35, 58), Rect2(245, 54, 35, 58), Rect2(281, 54, 34, 58)]
const INK := Color8(44, 40, 52)
const WOOD := Color8(134, 82, 62)
const STEEL := Color8(150, 154, 168)
const AMBER := Color8(232, 122, 58)

static func in_scene(n: Node) -> HillsView:
	return n.get_tree().get_first_node_in_group("hills_view") as HillsView

## A steel cable between posts: how high it hangs at x (sag: how far down in the middle of each stretch).
static func cable_y(pts: PackedVector2Array, sag: float, x: float) -> float:
	for i in pts.size() - 1:
		if x <= pts[i + 1].x or i == pts.size() - 2:
			var u := clampf((x - pts[i].x) / (pts[i + 1].x - pts[i].x), 0.0, 1.0)
			return lerpf(pts[i].y, pts[i + 1].y, u) + sag * 4.0 * u * (1.0 - u)
	return 0.0

static func cable(on: CanvasItem, pts: PackedVector2Array, sag: float) -> void:
	var x := pts[0].x
	while x < pts[-1].x:
		var y := snappedf(cable_y(pts, sag, x), 2.0)
		on.draw_rect(Rect2(x, y - 2, 8, 6), INK)
		on.draw_rect(Rect2(x, y, 8, 2), STEEL if int(x / 8.0) % 3 != 0 else STEEL.darkened(0.25))
		x += 8.0

## A post of logs with a wheel on top: `at` is where the cable runs over it, `foot` how far down the ground is.
static func post(on: CanvasItem, at: Vector2, foot: float) -> void:
	for s: float in [-1.0, 1.0]:
		var y := 0.0
		while y < foot + 8.0:
			var x := snappedf(at.x + s * (6.0 + 26.0 * y / maxf(foot, 1.0)), 2.0)
			on.draw_rect(Rect2(x - 7, at.y + y, 14, 8), INK)
			on.draw_rect(Rect2(x - 5, at.y + y, 10, 8), WOOD if int(y / 8.0) % 5 != 0 else WOOD.darkened(0.2))
			on.draw_rect(Rect2(x - 5, at.y + y, 2, 8), WOOD.lightened(0.18))
			y += 8.0
	var k := 70.0
	while k < foot - 20.0:
		var w := 6.0 + 26.0 * k / maxf(foot, 1.0)
		on.draw_rect(Rect2(at.x - w - 8, at.y + k, w * 2.0 + 16, 12), INK)
		on.draw_rect(Rect2(at.x - w - 6, at.y + k + 2, w * 2.0 + 12, 8), WOOD.lightened(0.08))
		k += 90.0
	for q: Array in [[-16, -20, 32, 32], [-20, -14, 40, 20]]: on.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), INK)
	for q: Array in [[-14, -18, 28, 28], [-18, -12, 36, 16]]: on.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), STEEL.darkened(0.2))
	on.draw_rect(Rect2(at + Vector2(-6, -10), Vector2(12, 12)), INK)
	on.draw_rect(Rect2(at + Vector2(-14, -18), Vector2(28, 2)), STEEL.lightened(0.2))

static func picture(on: CanvasItem, from: Rect2, at: Vector2, flip := false, c := Color.WHITE) -> void:
	var s := from.size * 2.0
	on.draw_texture_rect_region(PROPS, Rect2((at - Vector2(s.x / 2.0, s.y)).round(), Vector2(-s.x if flip else s.x, s.y)), from, c)

## Something out of the camp's picture, standing on `at`.
static func camp(on: CanvasItem, from: Rect2, at: Vector2, c := Color.WHITE, k := 2.0) -> void:
	var s := from.size * k
	on.draw_texture_rect_region(CAMP, Rect2((at - Vector2(s.x / 2.0, s.y)).round(), s), from, c)
