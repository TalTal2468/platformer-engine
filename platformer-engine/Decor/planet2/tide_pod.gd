class_name TidePod extends Pushable
## A sealed float with a sea creature's sign on it: pushed like any box, and it floats when the chamber floods
## (TideChamber sets `surface`), so the tide can carry it over what it can't be pushed up. It belongs in the socket
## with the same sign.

## 0 shell, 1 jelly, 2 fish.
@export_range(0, 2) var symbol := 0:
	set(v):
		symbol = v
		if is_node_ready(): $Art.frame = symbol
const HALF := 25.0
const DRAUGHT := 34.0              # how much of it is under the water when it floats
var home := Vector2.INF            # its socket (its middle, on the floor)
var surface := INF                 # where the water is (world y)
var floating := false
var locked := false
var lit := false:
	set(v):
		if v == lit: return
		lit = v
		$Art.frame = symbol + (3 if lit else 0)
var clock := 0.0
var badge: Sprite2D

func _ready() -> void:
	$Art.frame = symbol
	clock = symbol * 1.7
	badge = Sprite2D.new()                       # its sign, lit from inside: seen in the dark and under water
	badge.texture = $Art.texture
	badge.region_enabled = true
	badge.region_rect = Rect2(symbol * 25 + 8, 25 + 7, 9, 9)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	badge.material = m
	badge.position = Vector2(0, -1)
	$Art.add_child(badge)
	setup.call_deferred()

func setup() -> void:                    # (the cadet comes later in the level than the map)
	player = get_tree().get_first_node_in_group("player")
	if player: super._ready()

func _physics_process(delta: float) -> void:
	clock += delta
	badge.modulate.a = 1.0 if lit else 0.7 + 0.15 * sin(clock * 2.0)
	if locked or player_dying or player == null: return
	var was := floating
	floating = global_position.y + HALF - surface > 6.0
	if floating != was and absf(velocity.y) > 40.0: Sfx.play_part(self, "wave", -22.0, 0.0, 0.6, 1.6)
	$Art.rotation = lerp_angle($Art.rotation, sin(clock * 1.6) * 0.05 + clampf(velocity.x / 2600.0, -0.08, 0.08) if floating else 0.0, 0.15)
	if not floating:
		super._physics_process(delta)
	else:
		update_stats()
		var want := surface + DRAUGHT - HALF + sin(clock * 1.9) * 2.0
		velocity.y = move_toward(velocity.y, clampf((want - global_position.y) * 6.0, -170.0, 170.0), 1300.0 * delta)
		var x := move_toward(velocity.x, 0.0, 420.0 * delta)          # it drifts on a little
		var over := home.y - global_position.y - HALF
		if absf(home.x - global_position.x) < 96.0 and over > -4.0 and over < 32.0:       # just over its own socket: drawn in
			x = move_toward(velocity.x, clampf((home.x - global_position.x) * 3.0, -70.0, 70.0), 500.0 * delta)
		velocity.x = 0.0 if pushed_this_frame else clampf(x, -240.0, 240.0)
		pushed_this_frame = false
		move_and_slide()
		velocity.x = x if not is_on_wall() else 0.0
	# it never settles on the cadet's head: it slides off to one side
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider() is Player and c.get_normal().y < -0.5:
			var p := c.get_collider() as Player
			var side := signf(global_position.x - p.global_position.x)
			if side == 0.0: side = 1.0
			velocity.x = side * 200.0
			move_and_collide(Vector2(side * 200.0 * delta, 0.0))
