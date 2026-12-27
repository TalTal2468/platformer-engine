extends Node2D
## Short-lived cosmetic impressions on the exposed beach and summit snow.
var player
var previous := Vector2.ZERO
var distance := 0.0
var marks: Array[Dictionary] = []
var alternate := false
var snow_surfaces: Array[Polygon2D] = []
const LIFE := 5.5

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	if player: previous = player.global_position
	# Use the real snow art as the surface mask, not every piece of peak rock.
	var decor := get_parent().get_node_or_null("Decor")
	if decor:
		for n in decor.get_children():
			if n is Polygon2D and n.color.r > 0.85 and n.color.g > 0.88 and n.color.b > 0.94:
				snow_surfaces.append(n)

func surface(at: Vector2) -> int:
	if at.x >= 24960 and at.x < 25906 and at.y >= -36 and at.y < 134: return 1
	if at.x >= 47360 and at.x < 55114 and at.y < 1160:
		for snow in snow_surfaces:
			for dy in [0,4,8]:
				if Geometry2D.is_point_in_polygon(snow.to_local(at+Vector2(0,dy)),snow.polygon): return 2
	return 0

func _physics_process(delta: float) -> void:
	for m in marks: m.age += delta
	while not marks.is_empty() and marks[0].age >= LIFE: marks.pop_front()
	if not is_instance_valid(player): return
	var at: Vector2 = player.global_position
	var step := at.distance_to(previous)
	previous = at
	var kind := 0
	if step > 100 or not player.is_on_floor() or player.in_water or player.is_dead or not player.normal_gravity or player.is_dashing or not player.can_move:
		distance = 0
	elif absf(player.velocity.x) > 30 and player.get_floor_normal().y < -0.75:
		distance += step
		if distance >= 28:
			distance = 0
			kind = surface(at)
			if kind == 0:
				queue_redraw()
				return
			alternate = not alternate
			var loc := (at+Vector2(-signf(player.velocity.x)*6,0)).snapped(Vector2(2,2))
			marks.append({"p":loc,"n":player.get_floor_normal(),"age":0.0,"type":kind,"alt":alternate})
			if marks.size()>40: marks.pop_front()
	queue_redraw()

func _draw() -> void:
	for m in marks:
		var alpha := 0.8*clampf((LIFE-m.age)/1.2,0.0,1.0)
		var color := Color("938362") if m.type == 1 else Color("6f91a4")
		var edge := Color("e2d0a4") if m.type == 1 else Color("d4e7ea")
		draw_set_transform(m.p,Vector2.UP.angle_to(m.n))
		var off := -2 if m.alt else 1
		draw_rect(Rect2(-7+off,-2,12,3),Color(color,alpha))
		draw_rect(Rect2(-5+off,1,8,2),Color(color,alpha))
		draw_rect(Rect2(-5+off,-4,8,2),Color(edge,alpha))
	draw_set_transform(Vector2.ZERO)
