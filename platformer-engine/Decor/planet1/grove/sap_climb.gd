class_name SapClimb extends GrovePuzzle
## The hollow tree's shaft, dry for ages. Opened, the sap comes up it in surges, and between them it sets to amber for a few breaths:
## then it is a floor, and the only step high enough for some of the ledges. The node is the middle of the shaft's floor.

enum Now {DRY, RISING, SET, EBB}
@export var half := 625.0                                                  ## half the shaft's width
@export var stops: PackedFloat32Array = [170.0, 480.0, 900.0, 1260.0]    ## how high it stands each time it sets
@export var rests: PackedFloat32Array = [2.6, 3.0, 4.6, 0.0]              ## how long; the last time for good
@export var pace := 125.0
@export var root_at := -430.0                                               ## the old root one pulls (x)
@export var plug := Rect2(400, -1440, 50, 250)                            ## dried resin across the way out: it melts when the sap gets to it

@export var ribs: PackedVector2Array = []                                    ## the ledges grow out of ribs in the wood: their tops

var level := 0.0
var now := Now.DRY
var stop := 0
var wait := 0.0
var stuck := 0.0
var melt := 0.0                                 # the resin: 0 whole .. 1 gone
var floor_body: StaticBody2D
var floor_shape: CollisionShape2D
var plug_shape: CollisionShape2D
var door_shape: CollisionShape2D
var sound: AudioStreamPlayer
var tries := 0
var front: Node2D

func set_up() -> void:
	floor_body = StaticBody2D.new()
	add_child(floor_body)
	floor_shape = slab(floor_body, Rect2(-half, 0, half * 2.0, 20), true)
	floor_shape.disabled = true
	var still := StaticBody2D.new()
	add_child(still)
	plug_shape = slab(still, plug)
	door_shape = slab(still, Rect2(-half - 60.0, -170, 40, 170))
	door_shape.disabled = true
	sound = AudioStreamPlayer.new()
	sound.stream = Sfx.looped("underwater")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -60.0
	add_child(sound)
	sound.play()
	front = Node2D.new()                         # a thin skin of it over whoever is in it
	front.z_index = 5
	front.draw.connect(draw_front)
	add_child(front)

func slab(on: Node, r: Rect2, one_way := false) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = one_way
	on.add_child(c)
	return c

func restore() -> void:
	melt = 1.0
	plug_shape.set_deferred("disabled", true)

func in_shaft() -> bool:
	var me := to_local(player.global_position)
	return absf(me.x) < half + 4.0 and me.y < 10.0 and me.y > -1700.0

func work(delta: float) -> void:
	front.queue_redraw()
	var rush := now == Now.RISING
	sound.volume_db = lerpf(sound.volume_db, -13.0 if rush and in_shaft() else -60.0, 1.0 - exp(-delta * 4.0))
	match now:
		Now.DRY:
			if not solved and in_shaft() and absf(player.global_position.x - global_position.x - root_at) < 70.0 and player.global_position.y > global_position.y - 60.0:
				if ask("OPEN THE OLD ROOT", to_global(Vector2(root_at, -190))): begin()
		Now.RISING:
			level = move_toward(level, stops[stop], pace * delta)
			catch(delta)
			if level >= stops[stop]: harden()
		Now.SET:
			wait -= delta
			if wait <= 0.0 and stop < stops.size() - 1:
				stop += 1
				now = Now.RISING
				floor_shape.set_deferred("disabled", true)
				Sfx.play_part(self, "water_splash", -18.0, 0.0, 1.4, 0.5)
		Now.EBB:
			level = move_toward(level, 0.0, 1100.0 * delta)
			if level <= 0.0 and not player.is_dead:
				now = Now.DRY
				if solved: return
				melt = 0.0
				door_shape.set_deferred("disabled", true)
				plug_shape.set_deferred("disabled", false)
	if now in [Now.RISING, Now.SET] and level > -plug.end.y + 16.0 and melt < 1.0:
		if melt == 0.0: Sfx.play_part(self, "stones_falling", -14.0, 0.0, 1.4, 0.8)
		melt = minf(melt + delta / 1.1, 1.0)
		if melt >= 0.7: plug_shape.set_deferred("disabled", true)
	if solved:                                              # out, and down on the far side: it runs off, and the way below is free
		if now == Now.SET and not in_shaft() and to_local(player.global_position).y > -500.0:
			now = Now.EBB
			floor_shape.set_deferred("disabled", true)
	elif now in [Now.RISING, Now.SET]:
		if player.is_dead: give_up()
		elif stop == stops.size() - 1 and to_local(player.global_position).x > plug.end.x + 60.0 and player.is_on_floor() and to_local(player.global_position).y < -1250.0:
			finish()
			set_down()

func begin() -> void:
	now = Now.RISING
	stop = 0
	level = 0.0
	stuck = 0.0
	door_shape.set_deferred("disabled", false)
	Sfx.play_part(self, "tree_fall", -14.0, 0.0, 1.6, 0.7)
	if tries == 0: MiningState.say(self, "That's a lot of sap. Up. Up!")
	tries += 1

func harden() -> void:
	now = Now.SET
	wait = rests[stop]
	stuck = 0.0
	floor_shape.position.y = -level + 10.0
	floor_shape.set_deferred("disabled", false)
	var me := to_local(player.global_position)
	if in_shaft() and me.y > -level - 1.0: player.global_position.y = global_position.y - level - 3.0      # caught in it as it sets: on top of it
	GroveKit.chime(self, -17.0, 0.75)
	if stop == 0 and tries == 1: MiningState.say(self, "It's setting. Hard as stone... for now.")

## In the liquid one sinks, slowly: there is a moment to get out.
func catch(delta: float) -> void:
	var me := to_local(player.global_position)
	if not in_shaft() or me.y < -level + 8.0 or player.is_dead:
		stuck = maxf(stuck - delta, 0.0)
		return
	stuck += delta
	player.velocity.y = minf(player.velocity.y, 40.0)
	player.velocity.x = move_toward(player.velocity.x, 0.0, 900.0 * delta)
	if stuck > 1.0 and player.can_die:
		player.has_flashed_red = true
		player.die()

func give_up() -> void:
	now = Now.EBB
	floor_shape.set_deferred("disabled", true)
	failed()

## Out of it: it sets for good.
func set_down() -> void:
	door_shape.set_deferred("disabled", true)
	if now == Now.RISING: harden()

func sap_top(x: float) -> float:
	return -level + (2.0 * roundf(1.6 * sin(clock * 3.0 + x * 0.021) + 1.2 * sin(clock * 5.0 - x * 0.05)) if now != Now.SET else 0.0)

func _draw() -> void:
	for i in ribs.size():
		for q: Array in [[26.0, Color8(46, 24, 20)], [18.0, Color8(112, 64, 38)], [6.0, Color8(158, 98, 54)]]: GroveKit.cord(self, ribs[i] + Vector2(-4.0 if q[0] < 10.0 else 0.0, 0), Vector2(ribs[i].x + 26.0 * sin(i * 2.1), 6), 0.0, q[1], q[0])
	# the old root one pulls
	var pulled := now != Now.DRY or solved
	for q: Array in [[14.0, Color8(52, 28, 26)], [8.0, Color8(150, 90, 46)], [2.0, Color8(214, 150, 84)]]: GroveKit.cord(self, Vector2(root_at - 60, 4), Vector2(root_at + (26 if pulled else -10), -74 if not pulled else -40), 0.0, q[1], q[0])
	draw_rect(Rect2(root_at + (18 if pulled else -20), -84 if not pulled else -50, 20, 16), Color8(224, 160, 88))
	if level > 0.0:
		var hard := now == Now.SET
		var warm := smoothstep(1.2, 0.0, wait) if hard and stop < stops.size() - 1 else 0.0
		draw_rect(Rect2(-half, -level + 8, half * 2.0, level - 8.0), Color(0.86, 0.5, 0.14, 0.92))
		draw_rect(Rect2(-half, -level + 70, half * 2.0, maxf(level - 70.0, 0.0)), Color(0.72, 0.36, 0.1, 0.5))
		for i in int(half / 4.0):
			var x := -half + i * 8.0
			var y := sap_top(x)
			draw_rect(Rect2(x, y, 8, 14), Color(0.98, 0.72, 0.28).lerp(Color(1.0, 0.86, 0.5), 0.6 if hard else 0.0))
			draw_rect(Rect2(x, y, 8, 4), Color(1.0, 0.95, 0.7) if not hard or i % 5 else Color(1, 1, 0.94))
		if hard:                                               # facets, and cracks of light before it melts
			for i in 22:
				var k := fposmod(sin(i * 12.9 + stop) * 43758.5, 1.0)
				var at := Vector2(-half + k * half * 2.0, -level + 16.0 + fposmod(k * 9173.0, 90.0)).snapped(Vector2(2, 2))
				for j in 5: draw_rect(Rect2(at + Vector2(j * 6, -j * 4 if i % 2 else j * 4), Vector2(6, 2)), Color(1.0, 0.94, 0.7, 0.4 + 0.5 * warm * absf(sin(clock * 14.0 + i))))
		else:
			for i in 26:
				var k := fposmod(sin(i * 7.7) * 43758.5, 1.0)
				var y := fposmod(clock * (60.0 + 60.0 * k) + k * 700.0, minf(level, 320.0))
				if y > 10.0: draw_rect(Rect2(snappedf(-half + fposmod(k * 7919.0, half * 2.0), 2.0), snappedf(-level + minf(level, 320.0) - y + 12.0, 2.0), 4, 4), Color(1.0, 0.92, 0.6, 0.7))
	if melt < 1.0:                                           # the resin
		var r := plug
		r.size.y *= 1.0 - melt
		for i in int(r.size.y / 12.0):
			var y := r.position.y + i * 12.0
			var e := 2.0 * roundf(2.0 * sin(i * 1.7) + (6.0 * melt * sin(clock * 20.0 + i)))
			draw_rect(Rect2(r.position.x - 6 + e, y, r.size.x + 12, 12), Color8(74, 36, 22))
			draw_rect(Rect2(r.position.x - 2 + e, y, r.size.x + 4, 12), Color8(158, 84, 36).lerp(Color(1.0, 0.8, 0.4), melt))
			draw_rect(Rect2(r.position.x + 4 + e, y, 8, 12), Color8(214, 140, 66))

func draw_front() -> void:
	if now == Now.RISING and stuck > 0.0:
		var me := to_local(player.global_position)
		front.draw_rect(Rect2(me.x - 30, -level + 6, 60, maxf(me.y + level, 0.0)), Color(0.93, 0.6, 0.2, 0.55))

func draw_glow() -> void:
	if level > 0.0: for r: Array in [[60.0, 0.05], [28.0, 0.09]]: glow.draw_rect(Rect2(-half, -level - r[0], half * 2.0, r[0]), Color(1.0, 0.72, 0.3, r[1]))
	if now == Now.DRY and not solved: glow.draw_rect(Rect2(root_at - 16, -80, 12, 8), Color(1.0, 0.86, 0.5, 0.5 + 0.4 * sin(clock * 3.0)))
	if now in [Now.RISING, Now.SET] and stop < stops.size() - 1 + int(now == Now.RISING): # where it will stand next
		var y := -stops[stop + int(now == Now.SET)]
		for s: float in [-1.0, 1.0]: for k in 5: glow.draw_rect(Rect2(s * (half - 14.0 - k * 14.0) - 4, y, 8, 4), Color(GroveKit.PALE, 0.8 - k * 0.14))

func eye() -> Dictionary:
	if now == Now.DRY: return {"title": title, "goal": goal, "pieces": [], "steps": [[to_global(Vector2(root_at, -80)), "THIS LETS THE SAP IN. THEN CLIMB"]], "done": 0, "of": stops.size()}
	return {"title": title, "goal": goal, "pieces": [], "steps": [[to_global(Vector2(0, -stops[mini(stop + int(now == Now.SET), stops.size() - 1)])), "IT SETS HERE NEXT. BE ABOVE IT"]], "done": stop, "of": stops.size()}
