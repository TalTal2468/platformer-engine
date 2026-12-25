class_name Player extends CharacterBody2D
#region OnReady
@onready var jump_particles = $"ParticleEffects/JumpParticles"
@onready var wall_slide_particles = $"ParticleEffects/WallSlideParticles"
@onready var dash_particles = $"ParticleEffects/DashParticles"
@onready var camera: Camera2D = get_node_or_null("PlayerCamera")
@onready var player_visuals = $PlayerVisuals
@onready var anim = $PlayerVisuals/AnimatedSprite2D

# Base values captured in _ready so upgrades can be re-applied on top of them.
var base_max_jumps: int = 2
var base_dash_duration: float = 0.1
var base_dash_cooldown: float = 0.5
var base_max_wall_slide_time: float = 1.0
var base_max_coyote_time: float = 0.1
var base_growth_rate: float = 1.5
var base_max_size: float = 2.0
var base_min_size: float = 0.5
var base_inf_wall_jumps := false
var base_aquatic := false
var base_triple_dash := false

# RPG upgrade stats, filled in by apply_upgrades().
var push_power := 1.0
var gravity_multiplier := 1.0
var coin_value_multiplier := 1.0
var magnet_radius := 0.0
var magnet_gloves: Array[Sprite2D] = []
var last_safe_position := Vector2.ZERO

# Slowed by the ground underfoot (deep snow); 1 = not at all.
var terrain_slow := 1.0
var phase_copy: Node2D = null
var original_default_child_y_positions := {}
var default_child_y_positions := {}
var flash_tween: Tween = null
var death_tween: Tween = null
var size_change_tween: Tween = null
## Set by water (SwimWater): swimming instead of walking, and the swim animations.
var in_water := false
var water_top := 0.0                   # the water surface (world y), so a jump near it leaps out
const SWIM_SPEED := 260.0
const SWIM_ACCEL := 1400.0
const SWIM_SINK := 12.0               # nearly weightless: drifting down very slowly when not swimming
const SWIM_PITCH := 1.1               # how far face-down the cadet swims, going across (radians, about 63 degrees)
var land_snap := -1.0                  # the floor snap on land (off while swimming, so the cadet lifts off the bed)

func update_animations() -> void:
	if in_water:
		var moving := velocity.length() > 60.0
		anim.play("swim" if moving else "swim_idle")
		# a diver's pose: pitched face-down toward the floor, pack on top like a tank, legs kicking out behind. Going
		# across the visor looks down and ahead; climbing it comes up to face forward, diving it looks straight down.
		# (Mirrors with facing.) Treading water: nearly upright.
		var tilt := 0.15
		if moving: tilt = clampf(atan2(velocity.y, absf(velocity.x) + 1.0) + SWIM_PITCH, -0.5, 1.5)
		anim.rotation = lerp_angle(anim.rotation, tilt, 0.1)
		return
	anim.rotation = lerp_angle(anim.rotation, 0.0, 0.35)
	if pushing_against_wall_only and not is_on_floor() and (velocity.y * gravity_direction) > 0:
		anim.play("wall_slide")
	elif not is_on_floor():
		if (velocity.y * gravity_direction) < 0:
			anim.play("jump")
		else:
			anim.play("fall")
	else:
		if abs(velocity.x) > 20:
			anim.play("walk")
		else:
			anim.play("idle")




func get_hitbox_height() -> float:
	for child in get_children():
		if child is CollisionShape2D and child.shape:
			var shape = child.shape
			if shape is RectangleShape2D: return shape.size.y
			elif shape is CapsuleShape2D: return shape.height
			elif shape is CircleShape2D: return shape.radius * 2.0
			elif shape is SeparationRayShape2D: return shape.length
	push_warning("CollisionShape2D not found or missing a Shape2D resource!")
	return 50.0

var original_hitbox_height: float
var hitbox_height: float
#endregion
#region Exports
@export_group("Core Settings")
@export var can_move := true
@export var can_die := true
@export var base_zoom := 0.9

@export_group("Basic Movement")
@export var base_speed := 400
@export var gravity := 1800
@export var base_acceleration := 2000
@export var base_max_speedX := 800
@export var base_max_speedY := 1000

@export_group("Advanced Movement")
@export var starting_gravity_normal := true
@export var can_toggle_gravity := true
@export var flip_camera_with_gravity := false
@export var ice_physics := false
@export var base_ice_acceleration := 800

@export_group("Jump Settings")
@export var base_jump_force := 800
@export var can_jump := true
@export var max_jumps := 2

@export_group("Wall Settings")
@export var wall_mechanics_enabled := true
@export_subgroup("Wall Slide")
@export var base_wall_slide_speed := 200
@export var max_wall_slide_time := 1.0
@export var limited_wall_slide := true
@export var no_jumps_slide := true
@export_subgroup("Wall Jump")
@export var base_wall_pushback := 400
@export var free_first_wall_jump := false
@export var allow_zig_zag := true
@export var inf_wall_jumps := false

@export_group("Dash Settings")
@export var can_dash := true
@export var base_dash_speed := 1000
@export var dash_duration := 0.1
@export var dash_cooldown := 0.5
@export var gravity_during_dash := false

@export_group("Size Settings")
@export var can_change_size := true
@export var default_size := 1.0
@export var growth_rate := 1.5
@export var stats_multiplier_weight := 0.25
# Controls how strongly movement stats and camera scale with size
	# 0.0 -> unscaled base stats; 1.0 -> fully size-scaled stats
@export var min_size := 0.5
@export var max_size := 2.0

@export_group("Visual Effects")
@export var particles := true
@export var phase_rotate := false
#endregion
#region Internal Variabless
# Stored Base Variables
var speed = base_speed
var acceleration = base_acceleration
var max_speedX = base_max_speedX
var max_speedY = base_max_speedY
var jump_force = base_jump_force
var ice_acceleration = base_ice_acceleration
var wall_slide_speed = base_wall_slide_speed
var wall_pushback = base_wall_pushback
var dash_speed = base_dash_speed

# Movement & Jump
var jumps: int = 0
var dash_direction := Vector2.ZERO
var last_key_pressed := ""
var stats_multiplier: float = lerp(1.0, scale[0], stats_multiplier_weight)

# Dash
var is_dashing := false
## DEV, temporary: one dash goes three bursts long, and smashes through brush (Thicket). Toggled by DevWarp (Ctrl+T).
var triple_dash := false
## DEV, temporary: the better-aquatics upgrade (no depth limit in water, faster swimming). On in dev builds (DevWarp).
var aquatic := false
var dash_bursts := 0
var can_dash_internal := true

# Wall Mechanics
var pushing_against_wall := false
var pushing_against_wall_only := false
var just_fell_off_wall := false
var just_wall_jumped := false
var corner_jump := false
var last_wall_normal: float = 0.0
var has_wall_jumped_since_ground := false

# Gravity & Rotation
var normal_gravity := true
var gravity_direction := 1.0
var toggling_gravity := false
var last_direction := 1.0
var target_rotation: float = 0.0
var is_rotating := false
var input_disabled_this_frame := false

# Timers & Buffers
var coyote_timer := 0.0
var max_coyote_time := 0.1
var wall_coyote_timer := 0.0
var max_wall_coyote_time := 0.15
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var wall_slide_timer := 0.0
var tap_timer := 0.0

# Death
signal player_death
signal player_respawned
var is_dead := false
var just_respawned := true
var has_flashed_red := false
var active_flash_box: ColorRect = null

# Size Change
var changing_size := false
#endregion
#region Memory Cleanup
# Most of this is just-in-case memory cleanup
func cleanup_phase_copy() -> void:
	if is_instance_valid(phase_copy):
		phase_copy.queue_free()
	phase_copy = null

func cleanup_flash_box() -> void:
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
		flash_tween = null
	if is_instance_valid(active_flash_box):
		active_flash_box.queue_free()
	active_flash_box = null

func cleanup_size_change_tween() -> void:
	if size_change_tween and size_change_tween.is_valid():
		size_change_tween.kill()
		size_change_tween = null
#endregion
#region Engine Callbacks
func _ready() -> void:
	add_to_group("player")
	$PlayerSpawnPoint.global_position = global_position
	original_hitbox_height = get_hitbox_height()
	hitbox_height = get_hitbox_height()
	for child in get_children():
		original_default_child_y_positions[child] = child.position.y
	default_child_y_positions = original_default_child_y_positions
	normal_gravity = starting_gravity_normal
	sync_gravity_state()
	if not starting_gravity_normal:
		global_position.y -= hitbox_height
	player_visuals.rotation = 0.0 if normal_gravity else PI
	if camera: camera.zoom = Vector2(base_zoom, base_zoom)
	setup_magnet_gloves()
	setup_pet_drone()
	capture_base_stats()
	Upgrades.changed.connect(apply_upgrades)
	apply_upgrades()
	initiate_size_change(default_size, 0.1)

func _physics_process(delta: float) -> void:
	_update_magnet_gloves(delta)
	if is_dead or not can_move: return
	input_disabled_this_frame = false
	handle_rotation(delta)
	handle_timers(delta)
	if is_dashing:
		dash(delta)
		return
	var input_direction := 0.0
	if not input_disabled_this_frame:
		input_direction = Input.get_axis("left", "right")
	if flip_camera_with_gravity and not normal_gravity:
		input_direction *= -1
	var is_moving_into_wall: bool = sign(input_direction) == -sign(get_wall_normal().x) and input_direction != 0
	pushing_against_wall = is_on_wall() and is_moving_into_wall
	pushing_against_wall_only = is_on_wall_only() and is_moving_into_wall
	if in_water:
		swim(delta, input_direction)
	else:
		if land_snap >= 0.0:
			floor_snap_length = land_snap
			land_snap = -1.0
		handle_ground_air_state(delta)
		handle_wall_logic(delta)
		handle_jump_input()
		handle_horizontal_movement(delta, input_direction)
	handle_size_change(delta)
	var pre_move_vel_x = velocity.x
	move_and_slide()
	reset_velocity_x(pre_move_vel_x)
	if move_and_collide(Vector2.ZERO, true):
		die()
	push_stuff(delta)
	resize_camera()
	
	update_animations()

	if is_on_floor() and not in_water and can_move:
		last_safe_position = global_position

	if Input.is_action_just_pressed("restart"):
		die()

## In water: swim any way with the arrows / WASD (jump or up to rise, down or S to dive), drifting down slowly
## otherwise. Jump close under the surface to leap out.
func swim(delta: float, input_direction: float) -> void:
	if land_snap < 0.0: land_snap = floor_snap_length
	floor_snap_length = 0.0
	var up := Input.is_action_pressed("jump") or Input.is_action_pressed("ui_up")
	var down := Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S)
	# swim with the same stats the upgrades change: Swift Boots speeds swimming up,
	# Spring Legs lifts the leap out of the water
	var swim_speed: float = SWIM_SPEED * speed / base_speed
	var swim_accel: float = SWIM_ACCEL * acceleration / base_acceleration
	var target_y := SWIM_SINK
	var fins := 1.3 if aquatic else 1.0
	if up: target_y = -swim_speed * fins
	elif down: target_y = swim_speed * fins
	velocity.y = move_toward(velocity.y, target_y, swim_accel * delta)
	velocity.x = move_toward(velocity.x, input_direction * swim_speed * 1.15 * fins, swim_accel * delta)
	if Input.is_action_just_pressed("jump") and global_position.y - 25.0 < water_top + 30.0:
		velocity.y = -jump_force * 0.85
	jumps = max_jumps - 1

func handle_timers(delta: float) -> void:
	dash_cooldown_timer -= delta
	tap_timer -= delta
	wall_coyote_timer -= delta
	
	if not is_dashing and dash_cooldown_timer <= 0 and can_dash and not input_disabled_this_frame:
		if Input.is_action_just_pressed("right"): handle_tap("right")
		elif Input.is_action_just_pressed("left"): handle_tap("left")
#endregion
#region Core Movement
func handle_ground_air_state(delta: float) -> void:
	if just_respawned and not is_on_floor(): jumps = 0
	if is_on_floor() and pushing_against_wall and Input.is_action_pressed("jump"):
		corner_jump = true
	if (velocity.y * gravity_direction) > 0:
		corner_jump = false
		just_wall_jumped = false
		
	if is_on_floor():
		if just_respawned and not Input.is_action_pressed("jump"): just_respawned = false   # respawned standing on the ground: jumping works again
		coyote_timer = max_coyote_time
		jumps = max_jumps - 1
		has_wall_jumped_since_ground = false
		just_fell_off_wall = false
		can_dash_internal = true
		wall_slide_timer = 0.0
		wall_coyote_timer = 0.0
		last_wall_normal = 0.0
	else:
		coyote_timer -= delta
		if (not pushing_against_wall_only or not wall_mechanics_enabled) or corner_jump:
			apply_gravity(delta)
		just_respawned = false

func handle_wall_logic(delta: float) -> void:
	var currently_sliding = false
	if not is_on_floor() and pushing_against_wall_only:
		wall_coyote_timer = max_wall_coyote_time
		
	if not is_on_floor() and (pushing_against_wall_only or wall_coyote_timer > 0) and wall_mechanics_enabled and not corner_jump:
		var is_falling = (velocity.y * gravity_direction) > 0
		if is_falling and (no_jumps_slide or jumps > 0) and (wall_slide_timer < max_wall_slide_time or not limited_wall_slide) and pushing_against_wall_only:
			currently_sliding = true
			wall_slide_timer += delta
			var slide_target = wall_slide_speed * gravity_direction
			velocity.y = move_toward(velocity.y, slide_target, 5000 * delta)
			wall_slide_particles.position.x = 15 if get_wall_normal().x < 0 else -15
		else:
			apply_gravity(delta)
			
		if can_jump and Input.is_action_pressed("jump") and not just_wall_jumped and max_jumps > 1:
			var jump_direction = get_wall_normal().x 
			var is_zig_zag = jump_direction != last_wall_normal and last_wall_normal != 0 and allow_zig_zag
			var is_free_wall_jump = free_first_wall_jump and not has_wall_jumped_since_ground
			
			if (inf_wall_jumps or is_zig_zag or jumps > 0 or is_free_wall_jump) and (not limited_wall_slide or wall_slide_timer < max_wall_slide_time):
				velocity.x = jump_direction * wall_pushback
				velocity.y = -jump_force * gravity_direction
				just_wall_jumped = true
				has_wall_jumped_since_ground = true
				can_dash_internal = true
				last_wall_normal = jump_direction
				wall_coyote_timer = 0
				if particles:
					jump_particles.restart()
					jump_particles.emitting = true
				if not inf_wall_jumps and not is_zig_zag:
					jumps -= 1
					
	wall_slide_particles.emitting = currently_sliding and particles
	if not is_on_wall():
		wall_slide_timer = 0.0
	if is_on_floor():
		last_wall_normal = 0.0

func handle_jump_input() -> void:
	if Input.is_action_just_released("jump"):
		just_wall_jumped = false
		corner_jump = false
	if not is_on_floor() and pushing_against_wall and (velocity.y * gravity_direction) > 0:
		corner_jump = false

	if not just_respawned and can_jump:
		if coyote_timer > 0 and Input.is_action_pressed("jump"):
			velocity.y = -jump_force * gravity_direction
			coyote_timer = 0
			can_dash_internal = true
		elif not is_on_floor() and ((not is_on_wall() or (not pushing_against_wall or (wall_slide_timer > max_wall_slide_time))) or not wall_mechanics_enabled) and Input.is_action_just_pressed("jump") and jumps > 0 and not just_wall_jumped and not corner_jump:
			velocity.y = -jump_force * gravity_direction 
			jumps -= 1
			can_dash_internal = true
			if particles:
				jump_particles.restart()
				jump_particles.emitting = true

func handle_horizontal_movement(delta: float, input_direction: float) -> void:
	var directionX = input_direction
	var local_acceleration = acceleration
	var target_speed = speed * directionX
	if ice_physics:
		local_acceleration = ice_acceleration
		target_speed += velocity.x
	velocity.x = clamp(move_toward(velocity.x, target_speed, local_acceleration * delta), -max_speedX, max_speedX)
#endregion
#region Gravity
func apply_gravity(delta: float) -> void:
	var gravity_step = gravity * gravity_multiplier * delta * gravity_direction
	var max_fall_speed = max_speedY * gravity_direction
	if normal_gravity:
		velocity.y = min(velocity.y + gravity_step, max_fall_speed)
	else:
		velocity.y = max(velocity.y + gravity_step, max_fall_speed)

func handle_rotation(delta: float) -> void:
	var directionX = Input.get_axis("left", "right")
	if directionX != 0:
		last_direction = sign(directionX)
		
	if Input.is_action_just_pressed("toggle gravity") and can_toggle_gravity:
		toggle_gravity()
		
	if toggling_gravity and not is_rotating:
		toggling_gravity = false
		normal_gravity = !normal_gravity
		sync_gravity_state()
		is_rotating = true
		input_disabled_this_frame = true
		tap_timer = 0
		last_key_pressed = ""
		
		cleanup_phase_copy()
		if phase_rotate:
			phase_copy = player_visuals.duplicate()
			add_child(phase_copy)
			phase_copy.position.y = player_visuals.position.y
			
		if Input.is_action_pressed("left"):
			Input.action_release("left")
			Input.action_press("left")
		if Input.is_action_pressed("right"):
			Input.action_release("right")
			Input.action_press("right")
			
		if not normal_gravity:
			target_rotation = player_visuals.rotation + (PI if last_direction < 0 else -PI)
		else:
			target_rotation = player_visuals.rotation + (-PI if last_direction < 0 else PI)

	if is_rotating:
		player_visuals.rotation = lerp(player_visuals.rotation, target_rotation, 15.0 * delta)
		if phase_rotate and phase_copy:
			var flicker = Engine.get_frames_drawn() % 2 == 0
			player_visuals.visible = flicker
			phase_copy.visible = !flicker
			phase_copy.scale = player_visuals.scale
			phase_copy.rotation = target_rotation + angle_difference(player_visuals.rotation, target_rotation)
			
		if abs(player_visuals.rotation - target_rotation) < 0.01:
			player_visuals.rotation = wrapf(target_rotation, -PI, PI)
			is_rotating = false
			player_visuals.visible = true
			cleanup_phase_copy()

	var facing_direction = last_direction
	if not flip_camera_with_gravity and not normal_gravity:
		facing_direction *= -1
	player_visuals.scale.x = facing_direction

func toggle_gravity(type: String = "") -> void:
	if not ((type == "normal" and normal_gravity) or (type == "inverted" and not normal_gravity)):
		toggling_gravity = true

func sync_gravity_state() -> void:
	gravity_direction = 1.0 if normal_gravity else -1.0
	up_direction = Vector2.UP if normal_gravity else Vector2.DOWN
	jump_particles.gravity.y = abs(jump_particles.gravity.y) * gravity_direction
	if not just_respawned and not is_dead:
		if normal_gravity: global_position.y += hitbox_height
		else: global_position.y -= hitbox_height
	if normal_gravity: set_children_y_offset(1)
	else: set_children_y_offset(-1)

func set_children_y_offset(direction: int) -> void:
	for child in get_children():
		if child == $PlayerNodeCenter or child == active_flash_box:
			continue
		if child is CanvasItem and child.top_level:
			continue   # placed in the world (the spawn point): don't drag it back to its first height
		if default_child_y_positions.has(child):
			var default_y: float = default_child_y_positions[child]
			child.position.y = default_y if direction == 1 else default_y + original_hitbox_height
		elif child == phase_copy and is_instance_valid(phase_copy):
			phase_copy.position.y = player_visuals.position.y
#endregion
#region Dash Mechanics
func dash(delta: float) -> void:
	dash_timer -= delta
	velocity.x = dash_direction.x * dash_speed
	
	if gravity_during_dash:
		apply_gravity(delta)
	else:
		if normal_gravity:
			if velocity.y > 0: velocity.y = 0
		else:
			if velocity.y < 0: velocity.y = 0
			
	if can_jump and Input.is_action_just_pressed("jump"):
		if is_on_floor() or coyote_timer > 0 or jumps > 0:
			velocity.y = -jump_force * gravity_direction
			if not is_on_floor() and coyote_timer <= 0:
				jumps -= 1
			coyote_timer = 0
			just_wall_jumped = true
			dash_bursts = 0
			is_dashing = false
			can_dash_internal = true
			stop_dash_effect(0.2)
			if particles:
				jump_particles.restart()
				jump_particles.emitting = true
				
	if dash_timer <= 0 and dash_bursts > 0:
		dash_bursts -= 1
		dash_timer = dash_duration
		if particles: dash_particles.restart()
	if dash_timer <= 0:
		is_dashing = false
		velocity.x = clamp(velocity.x, -max_speedX, max_speedX)
		stop_dash_effect(0.2)
		
	var pre_move_vel_x = velocity.x
	move_and_slide()
	reset_velocity_x(pre_move_vel_x)
	push_stuff(delta)

func start_dash(direction: float) -> void:
	is_dashing = true
	dash_particles.direction.x = -direction
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	dash_bursts = 2 if triple_dash else 0
	dash_direction = Vector2(direction, 0)
	tap_timer = 0
	can_dash_internal = false
	if particles:
		dash_particles.restart()
		dash_particles.emitting = true

func stop_dash_effect(delay: float) -> void:
	if delay > 0:
		await get_tree().create_timer(delay).timeout
	dash_particles.emitting = false

func handle_tap(key: String) -> void:
	if last_key_pressed == key and tap_timer > 0 and can_dash_internal:
		var direction = 1.0 if key == "right" else -1.0
		if flip_camera_with_gravity and not normal_gravity:
			direction *= -1
		start_dash(direction)
	else:
		last_key_pressed = key
		tap_timer = 0.2
#endregion
#region Size Change
func handle_size_change(delta):
	if can_change_size and not changing_size:
		if Input.is_action_just_pressed("revert scale"):
			initiate_size_change(default_size)
		elif Input.is_action_pressed("grow") and scale.x < default_size:
			initiate_size_change(clamp(scale.x+growth_rate*delta, min_size, minf(max_size, default_size)), 0)   # grow back to normal size, never bigger
		elif Input.is_action_pressed("shrink"):
			initiate_size_change(clamp(scale.x-growth_rate*delta, min_size, max_size), 0)

func initiate_size_change(target_scale_multiplier: float, custom_duration: float = -1.0):
	cleanup_size_change_tween()
	var start_scale = scale
	if not start_scale[0] == start_scale[1]:
		push_error("Error: player scale stretched")
		return
	var target_scale = Vector2(target_scale_multiplier, target_scale_multiplier)
	var duration = custom_duration
	if custom_duration < 0:
		var size_difference = abs(target_scale_multiplier - start_scale[0])
		var dynamic_growth_rate = pow(size_difference, (1.0/3.0)) * growth_rate
		var active_growth_rate = max(growth_rate, dynamic_growth_rate)
		duration = size_difference / active_growth_rate / 2
	changing_size = true
	size_change_tween = create_tween()
	size_change_tween.tween_method(
		func(progress): apply_scale_step(progress, start_scale, target_scale), 0.0, 1.0, duration)
	size_change_tween.set_trans(Tween.TRANS_CUBIC)
	size_change_tween.set_ease(Tween.EASE_OUT)
	size_change_tween.tween_callback(func(): changing_size = false)

func apply_scale_step(progress, start_scale, target_scale):
	var next_scale = start_scale.lerp(target_scale, progress)
	if next_scale.x > scale.x and not is_dead:
		$PlayerHitbox.shape.size *= (next_scale / scale)
		var colliding = move_and_collide(Vector2.ZERO, true)
		$PlayerHitbox.shape.size /= (next_scale / scale)
		if colliding:
			_apply_scale(find_max_valid_scale(scale.x, next_scale.x))
			cleanup_size_change_tween()
			changing_size = false
			return
	_apply_scale(next_scale.x)

# This function does a binary search to find a scale in between current and target that doesn't collide
# It only repeats 4 times because more may find a scale slightly too big
func find_max_valid_scale(current_scale: float, target_scale: float) -> float:
	var best_scale = current_scale
	for i in range(4):
		var middle_val = (current_scale + target_scale) / 2
		var test_scale_vector = Vector2(middle_val, middle_val)
		$PlayerHitbox.shape.size *= (test_scale_vector / scale)
		var colliding = move_and_collide(Vector2.ZERO, true)
		$PlayerHitbox.shape.size /= (test_scale_vector / scale)
		if not colliding: best_scale = middle_val; current_scale = middle_val
		else: target_scale = middle_val
	return best_scale

func _apply_scale(new_scale_val: float) -> void:
	scale = Vector2(new_scale_val, new_scale_val)
	hitbox_height = original_hitbox_height * scale[1]
	stats_multiplier = lerp(1.0, scale[0], stats_multiplier_weight)
	update_movement_stats()

func update_movement_stats() -> void:
	var speed_multiplier: float = Upgrades.get_multiplier("move_speed")
	speed = base_speed * stats_multiplier * speed_multiplier * terrain_slow
	acceleration = base_acceleration * stats_multiplier * speed_multiplier
	max_speedX = base_max_speedX * stats_multiplier
	max_speedY = base_max_speedY * stats_multiplier
	jump_force = base_jump_force * stats_multiplier * Upgrades.get_multiplier("jump_height")
	ice_acceleration = base_ice_acceleration * stats_multiplier
	wall_slide_speed = base_wall_slide_speed * stats_multiplier
	wall_pushback = base_wall_pushback * stats_multiplier * Upgrades.get_multiplier("wall_push")
	dash_speed = base_dash_speed * stats_multiplier * Upgrades.get_multiplier("dash_speed")
#endregion
#region Upgrades
func capture_base_stats() -> void:
	base_max_jumps = max_jumps
	base_dash_duration = dash_duration
	base_dash_cooldown = dash_cooldown
	base_max_wall_slide_time = max_wall_slide_time
	base_max_coyote_time = max_coyote_time
	base_growth_rate = growth_rate
	base_max_size = max_size
	base_min_size = min_size
	base_inf_wall_jumps = inf_wall_jumps
	base_aquatic = aquatic
	base_triple_dash = triple_dash

# Re-reads every purchased upgrade from Upgrades. Safe to call any time.
func apply_upgrades() -> void:
	max_jumps = base_max_jumps + Upgrades.get_level("air_jumps")
	dash_duration = base_dash_duration + Upgrades.get_level("dash_reach") * 0.03
	dash_cooldown = base_dash_cooldown * Upgrades.get_multiplier("dash_cooldown")
	max_wall_slide_time = base_max_wall_slide_time + Upgrades.get_level("wall_cling") * 0.25
	max_coyote_time = base_max_coyote_time + Upgrades.get_level("coyote_time") * 0.03
	growth_rate = base_growth_rate * Upgrades.get_multiplier("elasticity")
	max_size = base_max_size
	min_size = maxf(0.2, base_min_size - Upgrades.get_level("elasticity") * 0.08)
	inf_wall_jumps = base_inf_wall_jumps or Upgrades.get_level("wall_master") > 0
	gravity_multiplier = Upgrades.get_multiplier("gravity")
	push_power = Upgrades.get_multiplier("push_power")
	coin_value_multiplier = Upgrades.get_multiplier("greed")
	magnet_radius = Upgrades.get_level("magnet") * 60.0
	aquatic = base_aquatic or Upgrades.get_level("fins") > 0
	triple_dash = base_triple_dash or Upgrades.get_level("phantom_dash") > 0
	update_movement_stats()
#endregion
#region Pushables
func reset_velocity_x(pre_move_vel_x: float) -> void:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is Pushable:
			if is_on_floor(): velocity.x = pre_move_vel_x
			else: velocity.x = pre_move_vel_x * 0.8

func setup_pet_drone() -> void:
	if get_node_or_null("PetDrone") != null:
		return
	var path := "res://Assets/ui/drone.png"
	if not ResourceLoader.exists(path):
		return
	var drone := PetDrone.new()
	drone.name = "PetDrone"
	drone.texture = load(path)
	drone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drone.top_level = true
	drone.z_index = 3
	add_child(drone)


func setup_magnet_gloves() -> void:
	if magnet_gloves.size() > 0:
		return
	var path := "res://Assets/ui/glove.png"
	if not ResourceLoader.exists(path):
		return
	var texture: Texture2D = load(path)
	for i in 2:
		var glove := Sprite2D.new()
		glove.name = "MagnetGlove%d" % (i + 1)
		glove.texture = texture
		glove.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glove.z_index = 2
		glove.visible = false
		add_child(glove)
		magnet_gloves.append(glove)


## The Coin Magnet upgrade's gloves hover in front of the cadet.
func _update_magnet_gloves(_delta: float) -> void:
	if magnet_gloves.is_empty():
		return
	var show: bool = magnet_radius > 0.0 and not is_dead and can_move
	var direction := 1.0
	if is_instance_valid(player_visuals) and player_visuals.scale.x != 0.0:
		direction = signf(player_visuals.scale.x)
	var t := Time.get_ticks_msec() * 0.001
	for i in magnet_gloves.size():
		var glove: Sprite2D = magnet_gloves[i]
		glove.visible = show
		if not show:
			continue
		var bob: float = sin(t * 2.6 + float(i) * 2.1) * 3.0
		glove.position = Vector2(
			direction * (30.0 + float(i) * 12.0),
			-40.0 + float(i) * 14.0 + bob
		)
		glove.scale = Vector2(direction, 1.0)


func push_stuff(delta) -> void:
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var collider := collision.get_collider()
		if collider is Pushable and abs(collision.get_normal().x) == 1.0 and collision.get_normal().y == 0.0:
			var size_ratio = min(scale[0] * push_power / collider.get_effective_scale(), 1.0)
			var velocity_multiplier = lerp(1.0, size_ratio, collider.scale_weight)
			var new_velocity = velocity.x * velocity_multiplier * push_power
			global_position.x += collider.push(new_velocity, delta)
#endregion
#region Camera
func resize_camera() -> void:
	if camera == null: return   # (a scene with the cadet but no PlayerCamera under it, e.g. player.tscn run on its own)
	var delta = get_process_delta_time()
	var target_zoom = base_zoom / stats_multiplier
	var target_zoom_vector = Vector2(target_zoom, target_zoom)
	camera.zoom = camera.zoom.lerp(target_zoom_vector, 5.0 * delta)
	if flip_camera_with_gravity:
		camera.rotation = lerp_angle(camera.rotation, player_visuals.rotation, 10.0 * delta)
	else:
		camera.rotation = lerp_angle(camera.rotation, 0.0, 10.0 * delta)
#endregion
#region Health & Respawn
func die() -> void:
	if is_dead or not can_die: return
	if not has_flashed_red:
		flash_red()
		return
	is_dead = true
	if death_tween and death_tween.is_valid():
		death_tween.kill()
	death_tween = create_tween()
	death_tween.tween_property(self, "modulate:a", 0, 0.4)
	death_tween.chain().tween_callback(func():
		just_respawned = true
		player_death.emit()
		reset_player()
		if Upgrades.get_level("second_wind") > 0 and last_safe_position != Vector2.ZERO:
			global_position = last_safe_position
		else:
			global_position = $PlayerSpawnPoint.global_position
		if not starting_gravity_normal:
			global_position.y -= hitbox_height
	)
	death_tween.set_parallel(true)
	death_tween.tween_property(self, "modulate:a", 1, 0.6)
	death_tween.tween_callback(func(): initiate_size_change(default_size, 0.4))
	await death_tween.finished
	player_respawned.emit()
	has_flashed_red = false
	is_dead = false

func flash_red() -> void:
	cleanup_flash_box()
	has_flashed_red = true
	var was_able_to_move = can_move
	freeze_player()
	
	var collision_node: CollisionShape2D = null
	for child in get_children():
		if child is CollisionShape2D:
			collision_node = child
			break
			
	var hitbox_size := Vector2(50, 50)
	if collision_node and collision_node.shape:
		var shape = collision_node.shape
		if shape is RectangleShape2D:
			hitbox_size = shape.size
		elif shape is CapsuleShape2D:
			hitbox_size = Vector2(shape.radius * 2.0, shape.height)
			
	var red_box := ColorRect.new()
	active_flash_box = red_box
	
	var local_offset = collision_node.position if collision_node else Vector2.ZERO
	red_box.color = Color(1.0, 0.0, 0.0, 0.5)
	red_box.size = hitbox_size
	red_box.position = local_offset - red_box.size / 2.0
	red_box.pivot_offset = red_box.size / 2.0
	red_box.rotation = player_visuals.rotation
	add_child(red_box)
	
	flash_tween = create_tween()
	flash_tween.tween_property(red_box, "modulate:a", 1.0, 0.15)
	flash_tween.tween_property(red_box, "modulate:a", 0.0, 0.15)
	flash_tween.tween_callback(func():
		cleanup_flash_box()
		can_move = was_able_to_move
		die()
	)

func freeze_player() -> void:
	can_move = false
	velocity = Vector2.ZERO
	is_dashing = false
	dash_timer = 0
	dash_particles.emitting = false
	jump_particles.emitting = false
	wall_slide_particles.emitting = false
	is_rotating = false
	player_visuals.visible = true
	cleanup_flash_box()
	cleanup_phase_copy()

func reset_player() -> void:
	jumps = 0
	coyote_timer = 0
	wall_coyote_timer = 0
	just_wall_jumped = false
	has_wall_jumped_since_ground = false
	tap_timer = 0
	last_key_pressed = ""
	dash_cooldown_timer = 0
	normal_gravity = starting_gravity_normal
	target_rotation = 0.0 if normal_gravity else PI
	up_direction = Vector2.UP if normal_gravity else Vector2.DOWN
	cleanup_phase_copy()
	if is_equal_approx(target_rotation, abs(player_visuals.rotation)):
		player_visuals.rotation = abs(player_visuals.rotation)
	else:
		if phase_rotate:
			phase_copy = player_visuals.duplicate()
			add_child(phase_copy)
			phase_copy.position.y = player_visuals.position.y
		is_rotating = true
	sync_gravity_state()
	resize_camera()
#endregion

func collect_coin(amount: int) -> void:
	var gained: int = maxi(1, roundi(amount * coin_value_multiplier))
	# Lucky Coin: a chance for the pickup to pay double
	var luck: float = Upgrades.get_multiplier("crit_coins") - 1.0
	if luck > 0.0 and randf() < luck:
		gained *= 2
	GameState.add_coins(gained)
