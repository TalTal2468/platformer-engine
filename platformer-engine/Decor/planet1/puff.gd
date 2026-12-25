class_name Puff
## One-shot clouds of particles (spray, mist, dust, flying chips) that free themselves: square puffs that grow and
## fade out as they go. Heavy ones (gravity over 100) fall like drops or stones instead of drifting.

static func burst(parent: Node, at: Vector2, extents: Vector2, amount: int, color: Color, life: float, speed: Vector2, spread: float, gravity: float, size: Vector2, alpha: float, dir := Vector2.UP, z := 6) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = amount
	p.lifetime = life
	p.randomness = 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = dir.normalized()
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector2(0, gravity)
	p.damping_min = 20.0 if gravity < 100.0 else 0.0
	p.damping_max = 60.0 if gravity < 100.0 else 0.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 1.0 if gravity > 100.0 else 1.8))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(color, alpha))
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	p.z_index = z
	p.z_as_relative = false
	parent.add_child(p, false, Node.INTERNAL_MODE_FRONT)
	p.global_position = at
	p.emitting = true
	parent.get_tree().create_timer(life + 0.6, false).timeout.connect(p.queue_free)
	return p
