class_name DriftRam extends Node2D
## A log swept along the flooded canyon by the current. It bursts up out of the water ahead of the player, rides
## the surface fast, rocking and throwing spray, and knocks the player back if it hits them: jump over it. At the
## end of the canyon (end_x) it dives nose first under the cliff and is gone. Made by StormCanyon.

@export var texture: Texture2D = preload("res://Assets/Planet1/log.png")
@export var speed := 280.0
@export var dir := -1.0

var canyon: StormCanyon
var clock := 0.0
var hit_cooldown := 0.0
## Where it dives under (world x).
var end_x := -INF
var emerge := 0.0                  # 0 under .. 1 riding the surface
var diving := false
var dive := 0.0                    # 0 riding .. 1 gone
var spray: CPUParticles2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4                       # under the water's top while it breaches; over it once it rides the surface
	z_as_relative = false
	self_modulate = Color(0.72, 0.66, 0.66)   # dark and waterlogged, unlike the logs you stand on
	spray = CPUParticles2D.new()
	spray.amount = 44
	spray.lifetime = 0.5
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(4, 4)
	spray.direction = Vector2(-dir, -1.4).normalized()
	spray.spread = 30.0
	spray.initial_velocity_min = 60.0
	spray.initial_velocity_max = 160.0
	spray.gravity = Vector2(0, 600)
	spray.scale_amount_min = 2.0
	spray.scale_amount_max = 3.0
	spray.color = FloatingDebris.SPLASH
	spray.position = Vector2(dir * size().x / 2.0, 4)
	add_child(spray, false, Node.INTERNAL_MODE_FRONT)
	spray.emitting = false

func size() -> Vector2:
	return Vector2(texture.get_size()) * 2.0

func _physics_process(delta: float) -> void:
	if clock == 0.0: canyon.splash_at(Vector2(global_position.x, canyon.surface_y))   # breaking the surface
	clock += delta
	hit_cooldown -= delta
	emerge = minf(emerge + delta / 0.7, 1.0)
	if not diving and global_position.x <= end_x: sink_now()
	if diving:
		dive = minf(dive + delta / 0.9, 1.0)
		if dive >= 1.0:
			queue_free()
			return
	var ride := canyon.surface_at(global_position.x) - 8.0 + sin(clock * 5.0) * 2.0
	var under := 1.0 - ease(emerge, 0.4)                      # bursts up fast, then settles onto the surface
	var hop := sin(emerge * PI) * 22.0                       # it leaps a little clear as it breaches
	global_position.x += dir * speed * delta * (0.4 + 0.6 * emerge)
	global_position.y = ride + under * 46.0 - hop + dive * dive * 70.0
	# nose up as it breaches, nose down as it dives
	rotation = sin(clock * 3.0) * 0.06 + dir * (-0.55 * under) + dir * 0.7 * dive
	z_index = 6 if emerge > 0.55 and dive <= 0.0 else (0 if diving else 4)   # diving: behind the cliff rock, under the water
	spray.emitting = emerge > 0.5 and dive < 0.6
	queue_redraw()
	var p := canyon.player
	if p and hit_cooldown <= 0.0 and emerge > 0.5 and dive < 0.4:
		var d := p.global_position - global_position
		if absf(d.x) < size().x / 2.0 + 12.0 and d.y > -10.0 and d.y < 40.0:     # its body against the player's legs
			hit_cooldown = 0.6
			p.velocity = Vector2(dir * 560.0, -360.0)
			if p.expedition: p.expedition.hurt()
			canyon.splash_at(global_position)

func _draw() -> void:
	var s := size()
	if dir < 0.0: draw_texture_rect(texture, Rect2(-s / 2.0, s), false)
	else: draw_texture_rect(texture, Rect2(Vector2(s.x / 2.0, -s.y / 2.0), Vector2(-s.x, s.y)), false)
	# a white bow wave curling up at its front, and a churned wake behind it: it stands out from what just floats
	var foam := FloatingDebris.SPLASH
	var front := Vector2(dir * (s.x / 2.0 + 2.0), s.y / 2.0 + 2.0)
	for i in 6:
		var h := 16.0 - i * 2.5 + sin(clock * 14.0 + i) * 2.0
		draw_rect(Rect2(front + Vector2(dir * i * 3.0 - 2.0, -h), Vector2(4, h)), Color(foam, 0.95 - i * 0.1))
	for i in 7:
		var wx := -dir * (s.x / 2.0 + 8.0 + i * 14.0) + fmod(clock * 40.0 * dir, 14.0)
		draw_rect(Rect2(Vector2(wx, s.y / 2.0 + 4.0 - (i % 2) * 2.0), Vector2(8.0 - i * 0.8, 2)), Color(foam, 0.8 - i * 0.1))

## Dives under now (at the end of the canyon, or when the storm stops), with a splash.
func sink_now() -> void:
	if diving: return
	diving = true
	canyon.splash_at(Vector2(global_position.x, canyon.surface_y))
